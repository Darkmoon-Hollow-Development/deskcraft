-- DeskCraft (OfficeOS) installer.
-- Author: Darkmoon Hollow Development
-- On the in-game computer:
--   wget run https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/install.lua
-- Or pass a different base URL (e.g. a fork):
--   install https://raw.githubusercontent.com/YOUR_NAME/deskcraft/main/

local BASE = ...
BASE = BASE or "https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/"
if BASE:sub(-1) ~= "/" then BASE = BASE .. "/" end

if not http then
  printError("HTTP is disabled on this server. Ask an admin to enable it in the CC: Tweaked config.")
  return
end

local function get(path)
  local res, err = http.get(BASE .. path .. "?t=" .. os.epoch("utc"))
  if not res then return nil, err end
  local body = res.readAll()
  res.close()
  return body
end

print("Installing DeskCraft from " .. BASE)

local src, err = get("office/manifest.lua")
if not src then
  printError("Couldn't download the manifest (" .. tostring(err) .. ")")
  return
end
local manifest = load(src, "manifest", "t", {})()
local keep = manifest.keep or {}
print("Version " .. manifest.version)

for _, file in ipairs(manifest.files) do
  if keep[file] and fs.exists("/" .. file) then
    print("  keep   " .. file)
  else
    local body, ferr = get(file)
    if not body then
      printError("  failed " .. file .. " (" .. tostring(ferr) .. ")")
      return
    end
    local dir = fs.getDir(file)
    if dir ~= "" and not fs.exists(dir) then fs.makeDir(dir) end
    local f = fs.open("/" .. file, "w")
    f.write(body)
    f.close()
    print("  got    " .. file)
  end
end

print("")
print("Done! Restarting in 3 seconds...")
sleep(3)
os.reboot()
