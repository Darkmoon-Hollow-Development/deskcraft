-- Prints text across as many pages as it needs on an attached printer.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")

local printer = {}

function printer.available()
  return peripheral.find("printer") ~= nil
end

function printer.printText(title, text)
  local p = peripheral.find("printer")
  if not p then return false, "No printer is attached to this desk." end

  local lines
  local page = 0
  local function newPage()
    if not p.newPage() then
      return false, "The printer needs paper and ink (black dye)."
    end
    page = page + 1
    p.setPageTitle(page == 1 and title or (title .. " (" .. page .. ")"))
    return true
  end

  local ok, err = newPage()
  if not ok then return false, err end
  local w, h = p.getPageSize()
  lines = ui.wrap(text, w)

  local y = 1
  for _, line in ipairs(lines) do
    if y > h then
      if not p.endPage() then return false, "The printer's output tray is full." end
      ok, err = newPage()
      if not ok then return false, err end
      y = 1
    end
    p.setCursorPos(1, y)
    p.write(line)
    y = y + 1
  end
  if not p.endPage() then return false, "The printer's output tray is full." end
  return true, page
end

return printer
