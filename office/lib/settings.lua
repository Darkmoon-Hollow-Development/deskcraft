-- Per-desk settings chosen in the Settings app (theme, wallpaper...).
-- A saved desk setting wins over config.lua, which wins over the default.
-- Author: Darkmoon Hollow Development

local store = require("lib.store")

local settings = {}
local PATH = store.path("settings.db")
local cache

local function load()
  if not cache then cache = store.load(PATH, {}) end
  return cache
end

function settings.get(key, fallback)
  local v = load()[key]
  if v == nil then return fallback end
  return v
end

function settings.set(key, value)
  load()[key] = value
  store.save(PATH, cache)
end

return settings
