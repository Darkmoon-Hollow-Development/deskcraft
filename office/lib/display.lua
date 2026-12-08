-- Monitor support: shows the full PC screen on attached monitors, scaled as
-- big as it fits and centred with a frame around it. Touching an advanced
-- monitor works like clicking with the mouse.
--
-- Modes:
--   "mirror"  - the computer's screen and every monitor show the desktop.
--   "monitor" - the desktop moves to the monitor(s); the computer's own
--               screen just says where it went.
--
-- Load and call display.setup() BEFORE requiring lib.ui.
-- Author: Darkmoon Hollow Development

local display = {}

local native = term.native()
local cfg = { monitor = "auto", mode = "mirror", textScale = "auto" }

-- name -> { mon, win, x, y, w, h, monW, monH }
local screens = {}
local order = {}

-- Methods that only read state: answer from the primary screen only.
local GETTERS = {
  getCursorPos = true, getSize = true, isColor = true, isColour = true,
  getTextColor = true, getTextColour = true, getBackgroundColor = true,
  getBackgroundColour = true, getCursorBlink = true, getPaletteColor = true,
  getPaletteColour = true, nativePaletteColor = true, nativePaletteColour = true,
}

-- A terminal that draws on several screens at once. targets[1] is primary.
local function mirror(targets)
  local primary = targets[1]
  local t = {}
  for name, fn in pairs(primary) do
    if type(fn) == "function" then
      if GETTERS[name] then
        t[name] = fn
      else
        t[name] = function(...)
          for i = 2, #targets do
            local other = targets[i][name]
            if type(other) == "function" then other(...) end
          end
          return fn(...)
        end
      end
    end
  end
  t.isColor = function()
    for _, target in ipairs(targets) do
      if not target.isColor() then return false end
    end
    return true
  end
  t.isColour = t.isColor
  t.getSize = function()
    local w, h = primary.getSize()
    for i = 2, #targets do
      local ow, oh = targets[i].getSize()
      w, h = math.min(w, ow), math.min(h, oh)
    end
    return w, h
  end
  return t
end

local function monitorNames()
  if cfg.monitor == false or cfg.monitor == nil then return {} end
  local wanted = cfg.monitor
  if type(wanted) == "string" and wanted ~= "auto" then wanted = { wanted } end

  local names = {}
  if wanted == "auto" then
    peripheral.find("monitor", function(name)
      names[#names + 1] = name
      return false
    end)
  else
    for _, name in ipairs(wanted) do
      if peripheral.getType(name) == "monitor" then names[#names + 1] = name end
    end
  end
  table.sort(names)
  return names
end

-- Biggest text scale at which the monitor still fits w x h. nil if none does.
local function fitScale(mon, w, h)
  for scale = 5, 0.5, -0.5 do
    mon.setTextScale(scale)
    local mw, mh = mon.getSize()
    if mw >= w and mh >= h then return scale end
  end
  return nil
end

-- Sets up one monitor as a "PC screen": a w x h window centred on it.
local function buildScreen(name, w, h)
  local mon = peripheral.wrap(name)
  if not mon then return nil end

  if type(cfg.textScale) == "number" then
    mon.setTextScale(cfg.textScale)
  elseif not fitScale(mon, w, h) then
    mon.setTextScale(0.5) -- too small for a full PC view: use all of it
  end

  local mw, mh = mon.getSize()
  local ww, wh = math.min(w, mw), math.min(h, mh)
  local x = math.floor((mw - ww) / 2) + 1
  local y = math.floor((mh - wh) / 2) + 1

  -- Frame around the screen, like a PC bezel.
  mon.setBackgroundColor(colors.black)
  mon.clear()
  if mw > ww or mh > wh then
    local frame = mon.isColor() and colors.gray or colors.lightGray
    mon.setBackgroundColor(frame)
    for row = math.max(1, y - 1), math.min(mh, y + wh) do
      mon.setCursorPos(math.max(1, x - 1), row)
      mon.write(string.rep(" ", math.min(mw, x + ww) - math.max(1, x - 1) + 1))
    end
    mon.setBackgroundColor(colors.black)
  end

  local win = window.create(mon, x, y, ww, wh, true)
  win.setBackgroundColor(colors.black)
  win.clear()
  return { mon = mon, win = win, x = x, y = y, w = ww, h = wh, monW = mw, monH = mh }
end

local function clearMonitors()
  for _, s in pairs(screens) do
    pcall(function()
      s.mon.setBackgroundColor(colors.black)
      s.mon.clear()
    end)
  end
  screens, order = {}, {}
end

-- (Re)builds every screen from scratch and redirects the terminal.
local function rebuild()
  clearMonitors()
  local nw, nh = native.getSize()
  for _, name in ipairs(monitorNames()) do
    local s = buildScreen(name, nw, nh)
    if s then
      screens[name] = s
      order[#order + 1] = name
    end
  end

  if #order == 0 then
    term.redirect(native)
    return
  end

  local targets = {}
  if cfg.mode == "monitor" then
    native.setBackgroundColor(colors.black)
    native.setTextColor(colors.white)
    native.clear()
    native.setCursorPos(1, 1)
    native.write("DeskCraft is on the monitor (" .. table.concat(order, ", ") .. ").")
    native.setCursorPos(1, 2)
    native.write("Type here; tap or click on the monitor.")
  else
    targets[1] = native
  end
  for _, name in ipairs(order) do targets[#targets + 1] = screens[name].win end

  term.redirect(#targets == 1 and targets[1] or mirror(targets))
end

function display.monitor()
  if #order == 0 then return nil end
  return table.concat(order, ", ")
end

function display.setup(options)
  for k, v in pairs(options or {}) do cfg[k] = v end
  rebuild()
  return display.monitor()
end

local function isOurs(name)
  if cfg.monitor == false or cfg.monitor == nil then return false end
  if cfg.monitor == "auto" then return true end
  if type(cfg.monitor) == "string" then return cfg.monitor == name end
  for _, n in ipairs(cfg.monitor) do if n == name then return true end end
  return false
end

-- Background service: turns monitor touches into clicks and follows
-- monitors being added, broken or resized. Run it in parallel with the UI.
function display.service()
  while true do
    local ev, side, x, y = os.pullEvent()
    local s = screens[side]
    if ev == "monitor_touch" and s then
      local cx, cy = x - s.x + 1, y - s.y + 1
      if cx >= 1 and cy >= 1 and cx <= s.w and cy <= s.h then
        os.queueEvent("mouse_click", 1, cx, cy)
      end
    elseif ev == "peripheral_detach" and s then
      screens[side] = nil
      rebuild()
      os.queueEvent("officeos_redraw")
    elseif ev == "peripheral" and peripheral.getType(side) == "monitor" and isOurs(side) then
      rebuild()
      os.queueEvent("officeos_redraw")
    elseif ev == "monitor_resize" and s then
      -- Changing the text scale fires this too; only react to a real resize.
      local mw, mh = s.mon.getSize()
      if mw ~= s.monW or mh ~= s.monH then
        rebuild()
        os.queueEvent("officeos_redraw")
      end
    end
  end
end

function display.shutdown()
  clearMonitors()
  term.redirect(native)
end

return display
