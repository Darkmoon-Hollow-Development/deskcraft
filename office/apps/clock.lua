-- Clock: in-game day and time, plus real-world UTC time.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")

return function()
  local timer = os.startTimer(0)
  while true do
    local ev, a = os.pullEvent()
    if ev == "timer" and a == timer then
      local w, h = term.getSize()
      ui.clear("Clock", "Any key to close")
      local mid = math.floor(h / 2) - 1
      ui.center(mid, "Day " .. os.day(), ui.theme.muted)
      ui.center(mid + 2, textutils.formatTime(os.time(), false), ui.theme.accent)
      ui.center(mid + 4, "Real time: " .. os.date("!%H:%M:%S") .. " UTC", ui.theme.muted)
      timer = os.startTimer(1)
    elseif ev == "key" or ev == "mouse_click" then
      ui.flush()
      return
    end
  end
end
