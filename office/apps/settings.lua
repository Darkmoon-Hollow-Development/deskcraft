-- Settings: your password, plus desk name and staff accounts for admins.

local ui = require("lib.ui")
local auth = require("lib.auth")
local mail = require("lib.mail")
local updater = require("lib.updater")

local ctxCompany

local function askNewPassword()
  local p1 = ui.prompt("New password:", { mask = "*" })
  if not p1 then return nil end
  local p2 = ui.prompt("Repeat it:", { mask = "*" })
  if p1 ~= p2 then
    ui.message("Password", "Those didn't match. Nothing changed.", ui.theme.err)
    return nil
  end
  return p1
end

local function changePassword(ctx)
  ui.clear("Change password")
  local old = ui.prompt("Current password:", { mask = "*" })
  if not old or not auth.check(ctx.user, old) then
    ui.message("Password", "That isn't your current password.", ui.theme.err)
    return
  end
  local new = askNewPassword()
  if new then
    auth.setPassword(ctx.user, new)
    ui.message("Password", "Password changed.", ui.theme.ok)
  end
end

local function renameDesk(ctx)
  ui.clear("Desk name")
  print("Other desks send mail to user@" .. mail.desk())
  print("")
  local name = ui.prompt("New desk name:", { default = mail.desk() })
  if name and name ~= mail.desk() then
    os.setComputerLabel(name)
    mail.init(ctx.cfg)
    ui.message("Desk name", "This desk is now '" .. name .. "'. Restart it so the network picks up the change.")
  end
end

local function manageUser(ctx, name)
  while true do
    local isAdmin = auth.isAdmin(name)
    local choice = ui.menu("Staff - " .. name, {
      "Reset password",
      isAdmin and "Remove admin rights" or "Make admin",
      "Delete account",
    }, { subtitle = isAdmin and "Admin" or "Staff" })
    if not choice then return end
    if choice == 1 then
      ui.clear("Reset password for " .. name)
      local new = askNewPassword()
      if new then
        auth.setPassword(name, new)
        ui.message("Staff", "Password reset for " .. name .. ".", ui.theme.ok)
      end
    elseif choice == 2 then
      if isAdmin and auth.adminCount() <= 1 then
        ui.message("Staff", "There has to be at least one admin.", ui.theme.err)
      else
        auth.setAdmin(name, not isAdmin)
      end
    elseif choice == 3 then
      if name == ctx.user then
        ui.message("Staff", "You can't delete the account you're logged in with.", ui.theme.err)
      elseif isAdmin and auth.adminCount() <= 1 then
        ui.message("Staff", "There has to be at least one admin.", ui.theme.err)
      else
        ui.clear("Delete account")
        if ui.confirm("Delete " .. name .. "? Their notes and mail stay on disk.") then
          auth.remove(name)
          return
        end
      end
    end
  end
end

local function staff(ctx)
  while true do
    local names = auth.names()
    local items = { { label = "+ Add staff account" } }
    for _, n in ipairs(names) do
      items[#items + 1] = { label = n, hint = auth.isAdmin(n) and "admin" or "staff" }
    end
    local choice = ui.menu("Staff accounts", items)
    if not choice then return end
    if choice == 1 then
      ui.clear("Add staff account")
      local name = ui.prompt("Username:")
      if name then
        local pass = askNewPassword()
        if pass then
          local admin = ui.confirm("Give " .. name .. " admin rights?")
          local ok, err = auth.create(name, pass, admin)
          ui.message("Staff", ok and ("Created " .. name .. ".") or err, ok and ui.theme.ok or ui.theme.err)
        end
      end
    else
      manageUser(ctx, names[choice - 1])
    end
  end
end

local function updates(ctx)
  ui.clear("Updates")
  print("Installed version: " .. updater.currentVersion())
  print("Auto update on start: " .. (updater.enabled(ctx.cfg) and "on" or "off"))
  print("")
  print("Checking GitHub...")
  local remote, err = updater.check(ctx.cfg)
  if not remote then
    ui.message("Updates", "Couldn't check for updates: " .. tostring(err), ui.theme.err)
    return
  end
  if not updater.isNewer(remote.version, updater.currentVersion()) then
    ui.message("Updates", "You're up to date (" .. remote.version .. ").", ui.theme.ok)
    return
  end
  print("Version " .. remote.version .. " is available.")
  print("")
  if not ui.confirm("Install it now? The desk restarts afterwards.") then return end
  local ok, ierr = updater.install(ctx.cfg, remote, function(i, total, file)
    local _, y = term.getCursorPos()
    term.setCursorPos(1, y); term.clearLine()
    term.write(i .. "/" .. total .. " " .. file)
  end)
  if ok then
    ui.message("Updates", "Updated to " .. remote.version .. ". Restarting.", ui.theme.ok)
    os.reboot()
  else
    ui.message("Updates", "Update failed, nothing was changed: " .. tostring(ierr), ui.theme.err)
  end
end

local function about(ctx)
  local text = table.concat({
    "DeskCraft (OfficeOS) " .. updater.currentVersion(),
    "Author: Darkmoon Hollow Development",
    "",
    "Desk: " .. mail.desk() .. "  (computer #" .. os.getComputerID() .. ")",
    "Network: " .. (mail.isOnline() and "online" or "offline - attach a modem for mail"),
    "Printer: " .. (peripheral.find("printer") and "attached" or "none"),
    "Monitor: " .. (require("lib.display").monitor() or "none"),
    "Free space: " .. math.floor(fs.getFreeSpace("/") / 1024) .. " KB",
    "Running on: " .. (_HOST or "unknown"),
  }, "\n")
  ui.viewText("About this desk", text)
end

local function lookAndFeel()
  local settings = require("lib.settings")
  while true do
    local th = ui.findTheme(ui.themeId)
    local wpName = ui.wallpaperId
    for _, wp in ipairs(ui.wallpapers) do if wp.id == ui.wallpaperId then wpName = wp.name end end
    local choice = ui.menu("Look & feel", {
      { label = "Colour theme", hint = th.name },
      { label = "Login wallpaper", hint = wpName },
      { label = "Preview login screen" },
    }, { subtitle = "Applies to everyone on this desk." })
    if not choice then return end
    if choice == 1 then
      local items = {}
      for i, t in ipairs(ui.themes) do
        items[i] = { label = t.name, hint = t.id == ui.themeId and "current" or nil }
      end
      local pick = ui.menu("Colour theme", items)
      if pick then
        ui.setTheme(ui.themes[pick].id)
        settings.set("theme", ui.themes[pick].id)
      end
    elseif choice == 2 then
      local items = {}
      for i, wp in ipairs(ui.wallpapers) do
        items[i] = { label = wp.name, hint = wp.id == ui.wallpaperId and "current" or nil }
      end
      local pick = ui.menu("Login wallpaper", items)
      if pick then
        ui.setTheme(nil, ui.wallpapers[pick].id)
        settings.set("wallpaper", ui.wallpapers[pick].id)
      end
    elseif choice == 3 then
      ui.clear(ctxCompany or "DeskCraft", "Preview - press any key or tap", false)
      ui.drawWallpaper()
      ui.waitKey("Preview - press any key or tap")
    end
  end
end

return function(ctx)
  ctxCompany = ctx.cfg.company
  while true do
    local items = {
      { id = "password", label = "Change my password" },
      { id = "about",    label = "About this desk" },
    }
    if ctx.admin then
      items[#items + 1] = { id = "look",    label = "Look & feel" }
      items[#items + 1] = { id = "desk",    label = "Desk name" }
      items[#items + 1] = { id = "staff",   label = "Staff accounts" }
      items[#items + 1] = { id = "updates", label = "Updates" }
    end
    local choice = ui.menu("Settings", items)
    if not choice then return end
    local id = items[choice].id
    if id == "password" then changePassword(ctx)
    elseif id == "about" then about(ctx)
    elseif id == "look" then lookAndFeel()
    elseif id == "desk" then renameDesk(ctx)
    elseif id == "staff" then staff(ctx)
    elseif id == "updates" then updates(ctx)
    end
  end
end
