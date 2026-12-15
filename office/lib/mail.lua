-- Desk-to-desk mail over rednet.
-- Addresses look like  user@desk  (desk = the computer's label).
-- Messages are acknowledged by the receiving desk, so the sender knows
-- whether delivery worked.
-- Author: Darkmoon Hollow Development

local store = require("lib.store")
local auth = require("lib.auth")

local mail = {}
local PROTO = "officeos_mail"
local online = false

function mail.desk()
  return os.getComputerLabel() or ("desk" .. os.getComputerID())
end

local function inboxPath(user)
  return store.path("mail", user .. ".db")
end

function mail.inbox(user)
  return store.load(inboxPath(user), {})
end

function mail.saveInbox(user, list)
  store.save(inboxPath(user), list)
end

function mail.unread(user)
  local n = 0
  for _, m in ipairs(mail.inbox(user)) do if not m.read then n = n + 1 end end
  return n
end

local function stamp()
  return "Day " .. os.day() .. ", " .. textutils.formatTime(os.time(), true)
end
mail.stamp = stamp

local function deliverLocal(msg)
  if not auth.exists(msg.to) then
    return false, "No user '" .. msg.to .. "' at " .. mail.desk() .. "."
  end
  local box = mail.inbox(msg.to)
  table.insert(box, 1, {
    from = msg.from, to = msg.to, subject = msg.subject,
    body = msg.body, sent = msg.sent, read = false,
  })
  mail.saveInbox(msg.to, box)
  os.queueEvent("officeos_mail", msg.to)
  return true
end

function mail.isOnline() return online end

-- Opens every attached modem and registers this desk on the network.
function mail.init(cfg)
  PROTO = (cfg and cfg.mailProtocol) or PROTO
  local opened = false
  peripheral.find("modem", function(name)
    if not rednet.isOpen(name) then rednet.open(name) end
    opened = true
    return false
  end)
  online = opened
  if online then
    rednet.host(PROTO, mail.desk())
  end
  return online
end

local function parseAddress(addr)
  local user, desk = addr:match("^([%w_%-]+)@(.+)$")
  return user, desk
end

-- Send a message. Returns ok, errorMessage.
function mail.send(fromUser, to, subject, body)
  local user, desk = parseAddress(to)
  if not user then return false, "Address must look like user@desk." end

  local msg = {
    type = "mail", from = fromUser .. "@" .. mail.desk(), to = user,
    subject = subject, body = body, sent = stamp(),
  }

  if desk == mail.desk() then
    return deliverLocal(msg)
  end
  if not online then return false, "No modem attached, so this desk is offline." end

  local id = rednet.lookup(PROTO, desk)
  if not id then return false, "Couldn't find desk '" .. desk .. "' on the network." end

  msg.nonce = tostring(math.random(1, 2 ^ 30))
  rednet.send(id, msg, PROTO)

  local deadline = os.clock() + 3
  while os.clock() < deadline do
    local from, reply = rednet.receive(PROTO, deadline - os.clock())
    if from == id and type(reply) == "table" and reply.type == "ack" and reply.nonce == msg.nonce then
      return reply.ok, reply.err
    end
  end
  return false, "Desk '" .. desk .. "' didn't answer. Is it switched on?"
end

-- Broadcast a message table to every desk (no reply expected).
-- Returns ok, errorMessage.
function mail.broadcast(msg)
  if not online then return false, "No modem attached, so this desk is offline." end
  rednet.broadcast(msg, PROTO)
  return true
end

-- Ask every desk on the network who is there. Returns { {desk=, users={}} }
function mail.directory()
  local results = {
    { desk = mail.desk(), users = auth.names() },
  }
  if not online then return results end
  rednet.broadcast({ type = "who" }, PROTO)
  local deadline = os.clock() + 2
  while os.clock() < deadline do
    local _, reply = rednet.receive(PROTO, deadline - os.clock())
    if type(reply) == "table" and reply.type == "here" and reply.desk ~= mail.desk() then
      table.insert(results, { desk = reply.desk, users = reply.users or {} })
    end
  end
  table.sort(results, function(a, b) return a.desk < b.desk end)
  return results
end

-- Background listener. Run it in parallel with the UI; it never draws.
function mail.service()
  if not online then
    while true do os.pullEvent("officeos_never") end
  end
  while true do
    local from, msg = rednet.receive(PROTO)
    if type(msg) == "table" then
      if msg.type == "mail" and type(msg.to) == "string" then
        local ok, err = deliverLocal({
          from = tostring(msg.from), to = msg.to,
          subject = tostring(msg.subject or "(no subject)"),
          body = tostring(msg.body or ""), sent = tostring(msg.sent or stamp()),
        })
        rednet.send(from, { type = "ack", nonce = msg.nonce, ok = ok, err = err }, PROTO)
      elseif msg.type == "announce" then
        require("lib.announce").receive(msg)
      elseif msg.type == "who" then
        rednet.send(from, { type = "here", desk = mail.desk(), users = auth.names() }, PROTO)
      end
    end
  end
end

return mail
