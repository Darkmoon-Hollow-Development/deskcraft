-- Announcements: read past notices; admins can send a new one to every desk.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")
local mail = require("lib.mail")
local announce = require("lib.announce")

local function compose(ctx)
  ui.clear("New announcement", nil, false)
  print("This pops up on every desk on the network.")
  print("Type lines, then a line with just . to send.")
  print("")
  local lines = {}
  while true do
    term.setTextColor(ui.theme.muted); term.write("> "); term.setTextColor(ui.theme.fg)
    local line = ui.read()
    if line == "." then break end
    lines[#lines + 1] = line
  end
  local text = table.concat(lines, "\n")
  if text:gsub("%s", "") == "" then return end
  print("")
  if not ui.confirm("Send this to every desk?") then return end

  local ok, err = announce.create(ctx.user .. "@" .. mail.desk(), text, mail.stamp(), mail.broadcast)
  announce.markSeen(ctx.user)
  ui.state.notices = 0
  if ok then
    ui.message("Announcements", "Sent to every desk on the network.", ui.theme.ok)
  else
    ui.message("Announcements", "Shown on this desk only: " .. tostring(err), ui.theme.err)
  end
end

return function(ctx)
  announce.markSeen(ctx.user)
  ui.state.notices = 0
  while true do
    local list = announce.list()
    local items = {}
    if ctx.admin then
      items[#items + 1] = { label = "+ New announcement" }
      if #list > 0 then items[#items + 1] = { label = "x Clear history" } end
    end
    local offset = #items
    for _, a in ipairs(list) do
      local first = a.text:match("^[^\n]*")
      items[#items + 1] = { label = first, hint = a.from }
    end

    local choice = ui.menu("Announcements", items, { empty = "No announcements yet." })
    if not choice then return end
    if ctx.admin and choice == 1 then
      compose(ctx)
    elseif ctx.admin and choice == 2 and #list > 0 and offset == 2 then
      ui.clear("Clear history")
      if ui.confirm("Clear all announcements on this desk?") then announce.clear() end
    else
      local a = list[choice - offset]
      ui.viewText("Announcement", a.text, { "From: " .. a.from, "Sent: " .. a.sent })
    end
  end
end
