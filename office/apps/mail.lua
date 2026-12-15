-- Mail: read your inbox, write to other desks, see who is on the network.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")
local mail = require("lib.mail")
local printer = require("lib.printer")

local function compose(ctx, to, subject)
  ui.clear("New message", "Leave the address blank to cancel")
  print("Your address: " .. ctx.user .. "@" .. mail.desk())
  print("")
  to = ui.prompt("To (user@desk):", { default = to })
  if not to then return end
  subject = ui.prompt("Subject:", { default = subject }) or "(no subject)"
  print("Message - type lines, then a line with just . to send:")
  local lines = {}
  while true do
    term.setTextColor(ui.theme.muted); term.write("> "); term.setTextColor(ui.theme.fg)
    local line = ui.read()
    if line == "." then break end
    lines[#lines + 1] = line
  end
  local body = table.concat(lines, "\n")
  print("")
  if not ui.confirm("Send to " .. to .. "?") then return end
  term.write("Sending... ")
  local ok, err = mail.send(ctx.user, to, subject, body)
  if ok then
    ui.message("Mail", "Delivered to " .. to .. ".", ui.theme.ok)
  else
    ui.message("Mail", "Not delivered: " .. tostring(err), ui.theme.err)
  end
end

local function readMessage(ctx, index)
  local box = mail.inbox(ctx.user)
  local m = box[index]
  if not m then return end
  if not m.read then
    m.read = true
    mail.saveInbox(ctx.user, box)
    ui.state.unread = mail.unread(ctx.user)
  end
  ui.viewText("Mail", m.body ~= "" and m.body or "(empty message)", {
    "From: " .. m.from, "Subject: " .. m.subject, "Sent: " .. m.sent,
  })
  local choice = ui.menu("Mail - " .. m.subject, { "Reply", "Print", "Delete", "Back" })
  if choice == 1 then
    local subj = m.subject:match("^Re:") and m.subject or ("Re: " .. m.subject)
    compose(ctx, m.from, subj)
  elseif choice == 2 then
    local text = "From: " .. m.from .. "\nSent: " .. m.sent .. "\n\n" .. m.body
    local ok, err = printer.printText(m.subject, text)
    ui.message("Print", ok and "Sent to the printer." or err)
  elseif choice == 3 then
    box = mail.inbox(ctx.user)
    table.remove(box, index)
    mail.saveInbox(ctx.user, box)
  end
end

local function inbox(ctx)
  while true do
    local box = mail.inbox(ctx.user)
    local items = {}
    for i, m in ipairs(box) do
      items[i] = { label = (m.read and "  " or "* ") .. m.subject, hint = m.from }
    end
    local choice = ui.menu("Inbox (" .. #box .. ")", items, { empty = "Your inbox is empty." })
    if not choice then return end
    readMessage(ctx, choice)
  end
end

local function directory()
  ui.clear("Directory")
  print("Asking the network who's there...")
  local desks = mail.directory()
  local items = {}
  for _, d in ipairs(desks) do
    for _, u in ipairs(d.users) do
      items[#items + 1] = { label = u .. "@" .. d.desk }
    end
  end
  local choice = ui.menu("Directory", items, {
    subtitle = #desks .. " desk(s) answered. Pick one to write to them.",
    empty = "Nobody answered.",
  })
  if choice then return items[choice].label end
end

return function(ctx)
  while true do
    local unread = mail.unread(ctx.user)
    ui.state.unread = unread
    local choice = ui.menu("Mail", {
      { label = "Inbox", hint = unread > 0 and (unread .. " new") or nil },
      { label = "New message" },
      { label = "Directory" },
    }, {
      subtitle = "You are " .. ctx.user .. "@" .. mail.desk() ..
        (mail.isOnline() and "" or "  (offline: no modem)"),
    })
    if not choice then return end
    if choice == 1 then inbox(ctx)
    elseif choice == 2 then compose(ctx)
    elseif choice == 3 then
      local addr = directory()
      if addr then compose(ctx, addr) end
    end
  end
end
