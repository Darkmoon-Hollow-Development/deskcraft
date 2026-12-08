-- Tiny persistence helpers built on textutils.serialize.
-- Author: Darkmoon Hollow Development

local store = {}

store.root = "/office/data"

function store.path(...)
  return fs.combine(store.root, table.concat({ ... }, "/"))
end

function store.load(path, default)
  if not fs.exists(path) then return default end
  local f = fs.open(path, "r")
  local raw = f.readAll()
  f.close()
  local ok, data = pcall(textutils.unserialize, raw)
  if ok and data ~= nil then return data end
  return default
end

function store.save(path, data)
  local dir = fs.getDir(path)
  if dir ~= "" and not fs.exists(dir) then fs.makeDir(dir) end
  local tmp = path .. ".tmp"
  local f = fs.open(tmp, "w")
  f.write(textutils.serialize(data))
  f.close()
  if fs.exists(path) then fs.delete(path) end
  fs.move(tmp, path)
end

function store.ensureDir(path)
  if not fs.exists(path) then fs.makeDir(path) end
  return path
end

return store
