-- Auto updater: compares this desk's version with the one on GitHub and
-- downloads the new files. Desk data (users, mail, notes) and config.lua
-- are never touched.
-- Author: Darkmoon Hollow Development

local updater = {}

local DEFAULT_URL = "https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/"
local LOCAL_MANIFEST = "/office/manifest.lua"
local STAGING = "/office/.update"

local function baseUrl(cfg)
  local url = (cfg and cfg.update and cfg.update.url) or DEFAULT_URL
  if url:sub(-1) ~= "/" then url = url .. "/" end
  return url
end

-- GET with a timeout so a slow or blocked GitHub never hangs the desk.
local function fetch(url, timeout)
  if not http then return nil, "HTTP is disabled on this server." end
  -- Cache-buster so GitHub's CDN doesn't hand back a stale copy.
  local full = url .. (url:find("?", 1, true) and "&" or "?") .. "t=" .. os.epoch("utc")
  local ok, err = pcall(http.request, full)
  if not ok then return nil, tostring(err) end
  local timer = os.startTimer(timeout or 8)
  while true do
    local ev, a, b = os.pullEvent()
    if ev == "http_success" and a == full then
      local body = b.readAll()
      b.close()
      return body
    elseif ev == "http_failure" and a == full then
      if b then b.close() end
      return nil, "Download failed: " .. url
    elseif ev == "timer" and a == timer then
      return nil, "Timed out reaching GitHub."
    end
  end
end

local function parseManifest(src)
  if not src then return nil end
  local fn = load(src, "manifest", "t", {})
  if not fn then return nil end
  local ok, m = pcall(fn)
  if ok and type(m) == "table" and type(m.version) == "string" and type(m.files) == "table" then
    return m
  end
  return nil
end

local function versionParts(v)
  local parts = {}
  for n in tostring(v):gmatch("%d+") do parts[#parts + 1] = tonumber(n) end
  return parts
end

-- true if version a is newer than version b
function updater.isNewer(a, b)
  local pa, pb = versionParts(a), versionParts(b)
  for i = 1, math.max(#pa, #pb) do
    local x, y = pa[i] or 0, pb[i] or 0
    if x ~= y then return x > y end
  end
  return false
end

function updater.currentVersion()
  if not fs.exists(LOCAL_MANIFEST) then return "0.0.0" end
  local f = fs.open(LOCAL_MANIFEST, "r")
  local m = parseManifest(f.readAll())
  f.close()
  return m and m.version or "0.0.0"
end

-- Returns: remoteManifest (or nil), errorMessage
function updater.check(cfg)
  local body, err = fetch(baseUrl(cfg) .. "office/manifest.lua")
  if not body then return nil, err end
  local m = parseManifest(body)
  if not m then return nil, "The manifest on GitHub couldn't be read." end
  return m
end

-- Downloads every file first, then swaps them in, so a failed download
-- never leaves the desk half updated. onProgress(i, total, file) is optional.
function updater.install(cfg, manifest, onProgress)
  local base = baseUrl(cfg)
  local keep = manifest.keep or {}
  if fs.exists(STAGING) then fs.delete(STAGING) end

  local todo = {}
  for i, file in ipairs(manifest.files) do
    if onProgress then onProgress(i, #manifest.files, file) end
    if not (keep[file] and fs.exists("/" .. file)) then
      local body, err = fetch(base .. file, 15)
      if not body then
        fs.delete(STAGING)
        return false, err
      end
      local tmp = fs.combine(STAGING, file)
      local f = fs.open(tmp, "w")
      f.write(body)
      f.close()
      todo[#todo + 1] = file
    end
  end

  -- Swap the manifest in last, so the version only changes once all else is in.
  table.sort(todo, function(a, b)
    if a == "office/manifest.lua" then return false end
    if b == "office/manifest.lua" then return true end
    return a < b
  end)
  for _, file in ipairs(todo) do
    local dest = "/" .. file
    if fs.exists(dest) then fs.delete(dest) end
    fs.move(fs.combine(STAGING, file), dest)
  end
  fs.delete(STAGING)
  return true
end

function updater.enabled(cfg)
  return not (cfg and cfg.update and cfg.update.auto == false)
end

return updater
