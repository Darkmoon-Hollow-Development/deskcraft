-- Calendar: shifts and appointments for this desk.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")
local cal = require("lib.calendar")
local printer = require("lib.printer")

local function addEntry(ctx)
  ui.clear("New entry", nil, false)
  if cal.mode() == "game" then
    print("Day: today, tomorrow, +3 or a day number (today is Day " .. cal.now() .. ")")
  else
    print("Day: today, tomorrow, +3, 12/20 or 2026-12-20")
  end
  print("Time: 14:30, 9am, 2:30pm or noon")
  print("")

  local day
  repeat
    local text = ui.prompt("Day (blank = today):", { allowEmpty = true })
    day = cal.parseDay(text)
    if not day then
      term.setTextColor(ui.theme.err); print("Didn't understand that day."); term.setTextColor(ui.theme.fg)
    end
  until day

  local minutes
  repeat
    local text = ui.prompt("Time:")
    if not text then return end
    minutes = cal.parseTime(text)
    if not minutes then
      term.setTextColor(ui.theme.err); print("Didn't understand that time."); term.setTextColor(ui.theme.fg)
    end
  until minutes

  local title = ui.prompt("What:")
  if not title then return end
  local who = ui.prompt("Who (optional):", { allowEmpty = true }) or ""

  cal.add({ at = day * 1440 + minutes, title = title, who = who, by = ctx.user })
  ui.message("Calendar", "Added: " .. cal.format(day * 1440 + minutes) .. "  " .. title, ui.theme.ok)
end

local function showEntry(ctx, e)
  local details = {
    "When: " .. cal.format(e.at),
    "Who: " .. (e.who ~= "" and e.who or "-"),
    "Added by: " .. e.by,
  }
  while true do
    local items = { "Print" }
    local canDelete = ctx.admin or e.by == ctx.user
    if canDelete then items[#items + 1] = "Delete" end
    local choice = ui.menu(e.title, items, { subtitle = details[1] .. "   " .. details[2] })
    if not choice then return end
    if choice == 1 then
      local text = e.title .. "\n" .. table.concat(details, "\n")
      local ok, err = printer.printText(e.title, text)
      ui.message("Print", ok and "Sent to the printer." or err)
    elseif choice == 2 then
      ui.clear("Delete entry", nil, false)
      if ui.confirm("Delete '" .. e.title .. "'?") then
        cal.remove(e.id)
        return
      end
    end
  end
end

local function printSchedule(entries)
  local lines = {}
  for _, e in ipairs(entries) do
    lines[#lines + 1] = cal.format(e.at) .. "  " .. e.title .. (e.who ~= "" and (" (" .. e.who .. ")") or "")
  end
  local ok, err = printer.printText("Schedule", table.concat(lines, "\n"))
  ui.message("Print", ok and "Schedule sent to the printer." or err)
end

return function(ctx)
  cal.setMode(ctx.cfg.calendar and ctx.cfg.calendar.clock)
  while true do
    local entries = cal.upcoming()
    local items = { { label = "+ Add entry" }, { label = "  Print schedule" } }
    for _, e in ipairs(entries) do
      local label = cal.format(e.at) .. "  " .. e.title
      items[#items + 1] = { label = label, hint = e.who ~= "" and e.who or nil }
    end
    local today = cal.now()
    local choice = ui.menu("Calendar", items, {
      subtitle = (cal.mode() == "game" and ("Day " .. today) or cal.formatDay(today)) ..
        "  -  " .. #entries .. " upcoming",
      empty = "Nothing scheduled.",
    })
    if not choice then return end
    if choice == 1 then
      addEntry(ctx)
    elseif choice == 2 then
      printSchedule(entries)
    else
      showEntry(ctx, entries[choice - 2])
    end
  end
end
