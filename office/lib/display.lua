-- Monitor support: show OfficeOS on an attached monitor, either mirrored with
-- the computer's own screen or on the monitor alone. Touching an advanced
-- monitor works like clicking with the mouse.
--
-- Load and call display.setup() BEFORE requiring lib.ui, so the UI picks the
-- right colours for the screen it ends up on.
-- Author: Darkmoon Hollow Development

local display = {}

local native = term.native()
local cfg = { monitor = "auto", mode = "mirror", textScale = "auto" }
local monitorName = nil
local lastW, lastH = nil, nil

-- Methods that only read state: answer from the primary screen only.
local GETTERS = {
  getCursorPos = true, getSize = true, isColor = true, isColour = true,
  getTextColor = true, getTextColour = true, getBackgroundColor = true,
  getBackgroundColour = true, getCursorBlink = true, getPaletteColor = true,
  getPaletteColour = true, nativePaletteColor = true, nativePaletteColour = true,
}

-- A terminal that draws on two screens at once. `a` is the primary.
local function mirror(a, b)
  local t = {}
  for name, fn in pairs(a) do
    if type(fn) == "function" then
      if GETTERS[name] or type(b[name]) ~= "function" then
        t[name] = fn
      else
        local other = b[name]
        t[name] = function(...)
          other(...)
          return fn(...)
        end
      end
    end
  end
  t.isColor = function() return a.isColor() and b.isColor() end
  t.isColour = t.isColor
  t.getSize = function()
    local aw, ah = a.getSize()
    local bw, bh = b.getSize()
    return math.min(aw, bw), math.min(ah, bh)
  end
  return t
end

local function findMonitor()
  if cfg.monitor == false or cfg.monitor == nil then return nil end
  if cfg.monitor ~= "auto" then
    if peripheral.getType(cfg.monitor) == "monitor" then return cfg.monitor end
    return nil
  end
  local m = peripheral.find("monitor")
  return m and peripheral.getName(m) or nil
end

-- Picks the biggest text scale that still fits at least minW x minH.
local function fitScale(mon, minW, minH)
  for scale = 5, 0.5, -0.5 do
    mon.setTextScale(scale)
    local w, h = mon.getSize()
    if w >= minW and h >= minH then return scale end
  end
  mon.setTextScale(0.5)
  return 0.5
end

local function attach(name)
  local mon = peripheral.wrap(name)
  if not mon then return false end
  local nw, nh = native.getSize()

  if type(cfg.textScale) == "number" then
    mon.setTextScale(cfg.textScale)
  elseif cfg.mode == "monitor" then
    fitScale(mon, 39, 13)
  else
    fitScale(mon, nw, nh)
  end

  mon.setBackgroundColor(colors.black)
  mon.clear()
  monitorName = name
  lastW, lastH = mon.getSize()

  if cfg.mode == "monitor" then
    native.setBackgroundColor(colors.black)
    native.setTextColor(colors.white)
    native.clear()
    native.setCursorPos(1, 1)
    native.write("OfficeOS is running on monitor '" .. name .. "'.")
    native.setCursorPos(1, 2)
    native.write("Type here, tap or click on the monitor.")
    term.redirect(mon)
  else
    term.redirect(mirror(native, mon))
  end
  return true
end

local function detach()
  if monitorName then
    local mon = peripheral.wrap(monitorName)
    if mon then mon.setBackgroundColor(colors.black); mon.clear() end
  end
  monitorName = nil
  term.redirect(native)
end

function display.monitor() return monitorName end

function display.setup(options)
  for k, v in pairs(options or {}) do cfg[k] = v end
  local name = findMonitor()
  if name then attach(name) end
  return monitorName
end

-- Background service: turns monitor touches into clicks and follows the
-- monitor being plugged in or broken. Run it in parallel with the UI.
function display.service()
  while true do
    local ev, side, x, y = os.pullEvent()
    if ev == "monitor_touch" and side == monitorName then
      os.queueEvent("mouse_click", 1, x, y)
    elseif ev == "peripheral_detach" and side == monitorName then
      detach()
      os.queueEvent("officeos_redraw")
    elseif ev == "peripheral" and not monitorName and cfg.monitor ~= false then
      if peripheral.getType(side) == "monitor" and (cfg.monitor == "auto" or cfg.monitor == side) then
        attach(side)
        os.queueEvent("officeos_redraw")
      end
    elseif ev == "monitor_resize" and side == monitorName then
      -- Changing the text scale fires this too; only react to a real resize.
      local mon = peripheral.wrap(side)
      local w, h = mon.getSize()
      if w ~= lastW or h ~= lastH then
        attach(side)
        os.queueEvent("officeos_redraw")
      end
    end
  end
end

function display.shutdown()
  detach()
end

return display
