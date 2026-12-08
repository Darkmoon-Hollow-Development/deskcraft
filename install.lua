-- OfficeOS installer.
-- On the in-game computer:
--   wget run https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/install.lua
-- Or pass a different base URL:
--   install https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/

local BASE = ...
BASE = BASE or "https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/"
if BASE:sub(-1) ~= "/" then BASE = BASE .. "/" end

local FILES = {
  "startup.lua",
  "office/os.lua",
  "office/config.lua",
  "office/lib/ui.lua",
  "office/lib/sha256.lua",
  "office/lib/store.lua",
  "office/lib/auth.lua",
  "office/lib/mail.lua",
  "office/lib/printer.lua",
  "office/lib/display.lua",
  "office/apps/mail.lua",
  "office/apps/notes.lua",
  "office/apps/files.lua",
  "office/apps/calc.lua",
  "office/apps/clock.lua",
  "office/apps/settings.lua",
}

-- Files that hold your own settings are kept if they already exist.
local KEEP = { ["office/config.lua"] = true }

if not http then
  printError("HTTP is disabled on this server. Ask an admin to enable it in the CC: Tweaked config.")
  return
end

print("Installing OfficeOS from " .. BASE)
for _, file in ipairs(FILES) do
  if KEEP[file] and fs.exists("/" .. file) then
    print("  keep   " .. file)
  else
    local res, err = http.get(BASE .. file)
    if not res then
      printError("  failed " .. file .. " (" .. tostring(err) .. ")")
      return
    end
    local body = res.readAll()
    res.close()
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
