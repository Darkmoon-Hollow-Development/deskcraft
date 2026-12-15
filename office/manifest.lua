-- DeskCraft release manifest. Bump `version` whenever you push changes so
-- desks know to update. Every file the installer/updater downloads is listed.
-- Author: Darkmoon Hollow Development
return {
  version = "1.3.0",
  files = {
    "startup.lua",
    "office/os.lua",
    "office/config.lua",
    "office/manifest.lua",
    "office/lib/ui.lua",
    "office/lib/sha256.lua",
    "office/lib/store.lua",
    "office/lib/auth.lua",
    "office/lib/mail.lua",
    "office/lib/printer.lua",
    "office/lib/display.lua",
    "office/lib/updater.lua",
    "office/lib/settings.lua",
    "office/lib/keyboard.lua",
    "office/lib/announce.lua",
    "office/lib/calendar.lua",
    "office/apps/mail.lua",
    "office/apps/notes.lua",
    "office/apps/calendar.lua",
    "office/apps/announcements.lua",
    "office/apps/files.lua",
    "office/apps/calc.lua",
    "office/apps/clock.lua",
    "office/apps/settings.lua",
  },
  -- Files that hold a desk's own settings: downloaded only if missing.
  keep = {
    ["office/config.lua"] = true,
  },
}
