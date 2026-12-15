-- Announcements: an admin sends a notice that pops up on every desk on the
-- network. Each desk keeps the latest 30, and remembers which ones each user
-- has already seen.
-- Author: Darkmoon Hollow Development

local store = require("lib.store")

local announce = {}
local LIST = store.path("announcements.db")
local SEEN = store.path("announcements_seen.db")
local MAX = 30

function announce.list()
  return store.load(LIST, {})
end

-- Saves an announcement if this desk doesn't have it yet. Returns true if new.
function announce.receive(item)
  if type(item) ~= "table" or type(item.id) ~= "string" or type(item.text) ~= "string" then
    return false
  end
  local list = announce.list()
  for _, a in ipairs(list) do
    if a.id == item.id then return false end
  end
  table.insert(list, 1, {
    id = item.id,
    time = tonumber(item.time) or os.epoch("utc"),
    from = tostring(item.from or "unknown"),
    sent = tostring(item.sent or ""),
    text = item.text,
  })
  while #list > MAX do table.remove(list) end
  store.save(LIST, list)
  os.queueEvent("officeos_announce")
  local speaker = peripheral.find("speaker")
  if speaker then
    speaker.playNote("bell", 1, 12)
  end
  return true
end

-- Builds a new announcement, keeps it here, and broadcasts it.
-- `send` is the network function: send(message) (from lib.mail).
function announce.create(fromAddress, text, stamp, send)
  local item = {
    type = "announce",
    id = tostring(os.epoch("utc")) .. "-" .. tostring(math.random(1, 2 ^ 30)),
    time = os.epoch("utc"),
    from = fromAddress,
    sent = stamp,
    text = text,
  }
  announce.receive(item)
  if send then return send(item) end
  return true
end

function announce.unseen(user)
  local seen = store.load(SEEN, {})
  local last = seen[user] or 0
  local out = {}
  for _, a in ipairs(announce.list()) do
    if a.time > last then out[#out + 1] = a end
  end
  return out
end

function announce.markSeen(user)
  local newest = 0
  for _, a in ipairs(announce.list()) do
    if a.time > newest then newest = a.time end
  end
  local seen = store.load(SEEN, {})
  seen[user] = newest
  store.save(SEEN, seen)
end

function announce.clear()
  store.save(LIST, {})
end

return announce
