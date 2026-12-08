-- OfficeOS: a desktop for office computers in CC: Tweaked.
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

local apps = {
  mail     = require("apps.mail"),
  notes    = require("apps.notes"),
  files    = require("apps.files"),
  calc     = require("apps.calc"),
  clock    = require("apps.clock"),
  settings = require("apps.settings"),
}

math.randomseed(os.epoch("utc"))

local originalPullEvent = os.pullEvent
if cfg.blockTerminate then os.pullEvent = os.pullEventRaw end

------------------------------------------------------------------------
-- First boot
------------------------------------------------------------------------

local function firstRun()
  ui.clear("OfficeOS setup")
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
  ui.message("OfficeOS setup", "All set. Log in as " .. name .. " to add staff accounts under Settings.", ui.theme.ok)
end

------------------------------------------------------------------------
-- Login
------------------------------------------------------------------------

local function loginScreen(lockedUser)
  local failures = 0
  while true do
    ui.clear(cfg.company, lockedUser and "Locked - leave password blank to switch user" or "Welcome")
    local _, h = term.getSize()
    local y = math.max(3, math.floor(h / 2) - 3)
    ui.center(y, cfg.company, ui.theme.accent)
    ui.center(y + 1, "Desk: " .. mail.desk(), ui.theme.muted)
    term.setCursorPos(3, y + 3)

    local name = lockedUser
    if name then
      print("User: " .. name)
      term.setCursorPos(3, y + 4)
    else
      name = ui.prompt("Username:")
      term.setCursorPos(3, y + 4)
    end
    local pass = name and ui.prompt("Password:", { mask = "*", allowEmpty = true })
    if lockedUser and pass == "" then return nil end

    if name and pass and auth.check(name, pass) then
      return name
    end

    failures = failures + 1
    term.setCursorPos(3, y + 6)
    term.setTextColor(ui.theme.err)
    if failures >= cfg.maxAttempts then
      for s = cfg.lockoutSeconds, 1, -1 do
        term.setCursorPos(3, y + 6); term.clearLine()
        term.write("Too many attempts. Try again in " .. s .. "s")
        sleep(1)
      end
      failures = 0
    else
      term.write("Wrong username or password.")
      sleep(1.5)
    end
    term.setTextColor(ui.theme.fg)
  end
end

------------------------------------------------------------------------
-- Desktop session
------------------------------------------------------------------------

local function desktop(ctx)
  while true do
    ui.state.unread = mail.unread(ctx.user)
    local items = {
      { id = "mail",     label = "Mail",       hint = ui.state.unread > 0 and (ui.state.unread .. " new") or nil },
      { id = "notes",    label = "Notes" },
      { id = "files",    label = "Files" },
      { id = "calc",     label = "Calculator" },
      { id = "clock",    label = "Clock" },
      { id = "settings", label = "Settings" },
      { id = "lock",     label = "Lock screen" },
      { id = "logoff",   label = "Log off" },
      { id = "reboot",   label = "Restart" },
      { id = "shutdown", label = "Shut down" },
    }
    if ctx.admin then items[#items + 1] = { id = "shell", label = "Exit to shell", hint = "admin" } end

    local choice = ui.menu(cfg.company, items, {
      subtitle = "Signed in as " .. ctx.user .. (ctx.admin and " (admin)" or "") .. " at " .. mail.desk(),
      footer = "Enter/click to open, arrows to move",
    })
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

local function mailWatcher(ctx)
  while true do
    local _, who = os.pullEvent("officeos_mail")
    if who == ctx.user then
      ui.state.unread = mail.unread(ctx.user)
      local speaker = peripheral.find("speaker")
      if speaker then speaker.playNote("chime", 1, 18) end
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
      function() mailWatcher(ctx) end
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
  printError("OfficeOS crashed: " .. tostring(err))
  print("Press any key to restart.")
  os.pullEvent("key")
  os.reboot()
end
print("OfficeOS closed. Type /office/os.lua to start it again.")
