-- User accounts: salted SHA-256 password hashes stored on the computer.
-- Author: Darkmoon Hollow Development

local sha256 = require("lib.sha256")
local store = require("lib.store")

local auth = {}
local DB = store.path("users.db")

local function makeSalt()
  local t = {}
  for i = 1, 16 do t[i] = string.format("%02x", math.random(0, 255)) end
  return table.concat(t)
end

local function hash(salt, password)
  return sha256.hex(salt .. ":" .. password)
end

function auth.all()
  return store.load(DB, {})
end

local function saveAll(users)
  store.save(DB, users)
end

function auth.hasUsers()
  return next(auth.all()) ~= nil
end

function auth.exists(name)
  return auth.all()[name] ~= nil
end

function auth.create(name, password, isAdmin)
  local users = auth.all()
  if users[name] then return false, "That user already exists." end
  if not name:match("^[%w_%-]+$") then
    return false, "Usernames can only use letters, numbers, _ and -."
  end
  local salt = makeSalt()
  users[name] = { salt = salt, hash = hash(salt, password), admin = isAdmin and true or false }
  saveAll(users)
  return true
end

function auth.check(name, password)
  local u = auth.all()[name]
  if not u then return false end
  return hash(u.salt, password) == u.hash
end

function auth.isAdmin(name)
  local u = auth.all()[name]
  return u ~= nil and u.admin == true
end

function auth.setPassword(name, password)
  local users = auth.all()
  local u = users[name]
  if not u then return false end
  u.salt = makeSalt()
  u.hash = hash(u.salt, password)
  saveAll(users)
  return true
end

function auth.setAdmin(name, isAdmin)
  local users = auth.all()
  if not users[name] then return false end
  users[name].admin = isAdmin
  saveAll(users)
  return true
end

function auth.remove(name)
  local users = auth.all()
  users[name] = nil
  saveAll(users)
end

function auth.adminCount()
  local n = 0
  for _, u in pairs(auth.all()) do if u.admin then n = n + 1 end end
  return n
end

function auth.names()
  local list = {}
  for name in pairs(auth.all()) do list[#list + 1] = name end
  table.sort(list)
  return list
end

return auth
