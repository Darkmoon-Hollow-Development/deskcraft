-- DeskCraft (OfficeOS): a desktop for office computers in CC: Tweaked.
-- Started by /startup.lua. Run it by hand with:  /office/os.lua
-- Author: Darkmoon Hollow Development

local base = "/" .. fs.getDir(shell.getRunningProgram())
package.path = base .. "/?.lua;" .. package.path

local cfg = dofile(base .. "/config.lua")

-- Set up the monitor first so the UI starts on the right screen.
local display = require("lib.display")
display.setup(cfg.display)

local ui = require("lib.ui")
local auth = require("lib.auth")
local mail = require("lib.mail")
local updater = require("lib.updater")
local settings = require("lib.settings")
local announce = require("lib.announce")
local cal = require("lib.calendar")
local keyboard = require("lib.keyboard")

local apps = {
  mail          = require("apps.mail"),
  notes         = require("apps.notes"),
  calendar      = require("apps.calendar"),
  announcements = require("apps.announcements"),
  files         = require("apps.files"),
  calc          = require("apps.calc"),
  clock         = require("apps.clock"),
  settings      = require("apps.settings"),
}

-- Look and feel: a desk's saved choice wins over config.lua.
ui.setTheme(settings.get("theme", cfg.theme or "classic"), settings.get("wallpaper", cfg.wallpaper or "moon"))
ui.state.keyboard = (cfg.display and cfg.display.keyboard ~= nil) and cfg.display.keyboard or "auto"
cal.setMode(cfg.calendar and cfg.calendar.clock)

math.randomseed(os.epoch("utc"))

local originalPullEvent = os.pullEvent
if cfg.blockTerminate then os.pullEvent = os.pullEventRaw end

------------------------------------------------------------------------
-- First boot
------------------------------------------------------------------------

local function firstRun()
  ui.clear("DeskCraft setup")
  print("Welcome! Let's set up this desk.")
  print("")
  local desk = ui.prompt("Desk name (e.g. Reception):", { default = os.getComputerLabel() })
  if desk then os.setComputerLabel(desk) end
  print("")
  print("Now create the first admin account.")
  local name, pass
  repeat
    name = ui.prompt("Admin username:")
  until name and name:match("^[%w_%-]+$")
  repeat
    pass = ui.prompt("Password:", { mask = "*" })
    local again = ui.prompt("Repeat password:", { mask = "*" })
    if pass ~= again then
      term.setTextColor(ui.theme.err); print("Didn't match, try again."); term.setTextColor(ui.theme.fg)
      pass = nil
    end
  until pass
  auth.create(name, pass, true)
  ui.message("DeskCraft setup", "All set. Log in as " .. name .. " to add staff accounts under Settings.", ui.theme.ok)
end

------------------------------------------------------------------------
-- Login
------------------------------------------------------------------------

local function loginScreen(lockedUser)
  local failures = 0
  local message, messageColour
  while true do
    ui.clear(cfg.company, lockedUser and "Locked - leave password blank to switch user" or "Welcome", false)
    ui.drawWallpaper()

    -- Login panel, kept above the on-screen keyboard when it's showing.
    local w, h = term.getSize()
    local bottom = h - 1 - (ui.keyboardOn() and keyboard.HEIGHT or 0)
    local pw, ph = math.min(w - 2, 36), 8
    local px = math.floor((w - pw) / 2) + 1
    local py = math.max(2, math.floor((2 + bottom - ph) / 2) + 1)
    local T = ui.theme
    ui.fill(math.max(1, px - 1), py, pw + 2, ph + 1, T.header) -- frame
    ui.fill(px, py, pw, 1, T.header)
    ui.writeAt(px + 1, py, cfg.company:sub(1, pw - 2), T.headerFg, T.header)
    ui.fill(px, py + 1, pw, ph - 1, T.bg)
    ui.writeAt(px + 2, py + 1, ("Desk: " .. mail.desk()):sub(1, pw - 4), T.muted, T.bg)

    local latest = announce.list()[1]
    if latest then
      local line = "Notice: " .. latest.text:gsub("\n", " ")
      ui.writeAt(px + 2, py + 7, line:sub(1, pw - 4), T.accent, T.bg)
    end
    if message then
      ui.writeAt(px + 2, py + 6, message:sub(1, pw - 4), messageColour, T.bg)
      message = nil
    end

    local fieldWidth = pw - 14
    term.setBackgroundColor(T.bg)
    term.setCursorPos(px + 2, py + 3)
    local name = lockedUser
    if name then
      ui.writeAt(px + 2, py + 3, "User:     " .. name, T.accent, T.bg)
    else
      term.setTextColor(T.accent); term.write("Username: ")
      term.setTextColor(T.fg)
      name = ui.read({ width = fieldWidth })
      if name == "" then name = nil end
    end
    local pass
    if name then
      term.setCursorPos(px + 2, py + 4)
      term.setBackgroundColor(T.bg)
      term.setTextColor(T.accent); term.write("Password: ")
      term.setTextColor(T.fg)
      pass = ui.read({ mask = "*", width = fieldWidth })
    end
    if lockedUser and pass == "" then return nil end

    if name and pass and auth.check(name, pass) then
      return name
    end

    if name then
      failures = failures + 1
      if failures >= cfg.maxAttempts then
        for sec = cfg.lockoutSeconds, 1, -1 do
          ui.fill(px, py + 6, pw, 1, T.bg)
          ui.writeAt(px + 2, py + 6, ("Too many attempts. Wait " .. sec .. "s"):sub(1, pw - 4), T.err, T.bg)
          sleep(1)
        end
        failures = 0
      else
        message, messageColour = "Wrong username or password.", T.err
      end
    end
  end
end

------------------------------------------------------------------------
-- Desktop session
------------------------------------------------------------------------

-- Pops up any announcements this user hasn't seen (newest three).
local function showNotices(ctx)
  local unseen = announce.unseen(ctx.user)
  for i = math.min(#unseen, 3), 1, -1 do
    local a = unseen[i]
    ui.clear(cfg.company, nil, false)
    ui.popup("Announcement - " .. a.from, a.text)
  end
  if #unseen > 0 then announce.markSeen(ctx.user) end
  ui.state.notices = 0
end

local function desktop(ctx)
  local lastChoice = 1
  while true do
    showNotices(ctx)
    ui.state.unread = mail.unread(ctx.user)
    local todayCount, nextEntry = cal.summary()
    local items = {
      { id = "mail",          label = "Mail",          hint = ui.state.unread > 0 and (ui.state.unread .. " new") or nil },
      { id = "notes",         label = "Notes" },
      { id = "calendar",      label = "Calendar",      hint = todayCount > 0 and (todayCount .. " today") or nil },
      { id = "announcements", label = "Announcements" },
      { id = "files",         label = "Files" },
      { id = "calc",          label = "Calculator" },
      { id = "clock",         label = "Clock" },
      { id = "settings",      label = "Settings" },
      { id = "lock",          label = "Lock screen" },
      { id = "logoff",        label = "Log off" },
      { id = "reboot",        label = "Restart" },
      { id = "shutdown",      label = "Shut down" },
    }
    if ctx.admin then items[#items + 1] = { id = "shell", label = "Exit to shell", hint = "admin" } end

    local subtitle = ctx.user .. (ctx.admin and " (admin)" or "") .. " at " .. mail.desk()
    if nextEntry then
      subtitle = subtitle .. "  |  Next: " .. cal.format(nextEntry.at) .. " " .. nextEntry.title
    end
    local choice = ui.menu(cfg.company, items, {
      subtitle = subtitle,
      footer = "Enter or tap to open, arrows to move",
      back = false,
      wake = { officeos_announce = true },
      selected = lastChoice,
    })
    lastChoice = choice or lastChoice
    local id = choice and items[choice].id

    if id and apps[id] then
      local ok, err = pcall(apps[id], ctx)
      if not ok then ui.message("Error", "That app crashed:\n" .. tostring(err), ui.theme.err) end
    elseif id == "lock" then
      return "lock"
    elseif id == "logoff" or id == "reboot" or id == "shutdown" or id == "shell" then
      return id
    end
  end
end

local INPUT = { key = true, char = true, mouse_click = true, mouse_scroll = true, mouse_drag = true, paste = true }

local function idleWatcher()
  if not cfg.idleLock or cfg.idleLock <= 0 then
    while true do os.pullEvent("officeos_never") end
  end
  local last = os.clock()
  local t = os.startTimer(5)
  while true do
    local ev, a = os.pullEvent()
    if INPUT[ev] then
      last = os.clock()
    elseif ev == "timer" and a == t then
      if os.clock() - last >= cfg.idleLock then return end
      t = os.startTimer(5)
    end
  end
end

-- Keeps the header's mail and notice badges up to date.
local function watcher(ctx)
  while true do
    local ev, who = os.pullEvent()
    if ev == "officeos_mail" and who == ctx.user then
      ui.state.unread = mail.unread(ctx.user)
      local speaker = peripheral.find("speaker")
      if speaker then speaker.playNote("chime", 1, 18) end
    elseif ev == "officeos_announce" then
      ui.state.notices = #announce.unseen(ctx.user)
    end
  end
end

local function runSession(user)
  local ctx = { user = user, admin = auth.isAdmin(user), cfg = cfg }
  ui.state.user = user
  while true do
    local result = "idle"
    parallel.waitForAny(
      function() result = desktop(ctx) end,
      idleWatcher,
      function() watcher(ctx) end
    )
    if result == "lock" or result == "idle" then
      -- Idle and lock both keep the user signed in behind a password prompt.
      if loginScreen(user) ~= user then return "logoff" end
    else
      ui.state.user = nil
      return result
    end
  end
end

------------------------------------------------------------------------
-- Main
------------------------------------------------------------------------

------------------------------------------------------------------------
-- Auto update (runs once at boot)
------------------------------------------------------------------------

local function bootUpdate()
  if not updater.enabled(cfg) or not http then return end
  ui.clear("DeskCraft")
  local _, h = term.getSize()
  local mid = math.floor(h / 2)
  ui.center(mid, "Checking for updates...", ui.theme.muted)
  local remote = updater.check(cfg)
  local current = updater.currentVersion()
  if not remote or not updater.isNewer(remote.version, current) then return end

  ui.clear("DeskCraft")
  ui.center(mid - 1, "Updating " .. current .. " -> " .. remote.version, ui.theme.accent)
  local ok, err = updater.install(cfg, remote, function(i, total)
    term.setCursorPos(1, mid + 1); term.clearLine()
    ui.center(mid + 1, i .. " / " .. total, ui.theme.muted)
  end)
  if ok then
    ui.center(mid + 3, "Done. Restarting...", ui.theme.ok)
    sleep(1.5)
    os.reboot()
  else
    ui.center(mid + 3, "Update failed: " .. tostring(err), ui.theme.err)
    sleep(3)
  end
end

local function main()
  mail.init(cfg)
  bootUpdate()
  if not auth.hasUsers() then firstRun() end
  while true do
    local user = loginScreen()
    local result = runSession(user)
    if result == "reboot" then os.reboot()
    elseif result == "shutdown" then os.shutdown()
    elseif result == "shell" then return
    end
  end
end

local ok, err = pcall(parallel.waitForAny, main, mail.service, display.service)

os.pullEvent = originalPullEvent
display.shutdown()
term.setBackgroundColor(colors.black)
term.setTextColor(colors.white)
term.clear()
term.setCursorPos(1, 1)

if not ok then
  printError("DeskCraft crashed: " .. tostring(err))
  print("Press any key to restart.")
  os.pullEvent("key")
  os.reboot()
end
print("DeskCraft closed. Type /office/os.lua to start it again.")
