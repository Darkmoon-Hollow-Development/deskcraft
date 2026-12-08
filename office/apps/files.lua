-- Files: browse documents. Staff see their own folder, admins see the whole drive.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")
local store = require("lib.store")
local printer = require("lib.printer")

local function fileMenu(path)
  local name = fs.getName(path)
  local choice = ui.menu("File - " .. name, { "Open / edit", "View", "Print", "Copy", "Delete" }, {
    subtitle = "/" .. path .. "  (" .. fs.getSize(path) .. " bytes)",
  })
  if choice == 1 then
    shell.run("edit", "/" .. path)
  elseif choice == 2 or choice == 3 then
    local f = fs.open(path, "r")
    local text = f.readAll(); f.close()
    if choice == 2 then
      ui.viewText(name, text)
    else
      local ok, err = printer.printText(name, text)
      ui.message("Print", ok and "Sent to the printer." or err)
    end
  elseif choice == 4 then
    ui.clear("Copy file")
    local dest = ui.prompt("Copy to (name or path):")
    if dest then
      if not dest:find("/") then dest = fs.combine(fs.getDir(path), dest) end
      if fs.exists(dest) then
        ui.message("Copy", "Something already exists there.")
      else
        fs.copy(path, dest)
      end
    end
  elseif choice == 5 then
    ui.clear("Delete file")
    if ui.confirm("Delete /" .. path .. "?") then fs.delete(path) end
  end
end

return function(ctx)
  local root = ctx.admin and "" or store.ensureDir(store.path("docs", ctx.user))
  local cwd = root

  while true do
    local entries = fs.list(cwd)
    table.sort(entries, function(a, b)
      local da, db = fs.isDir(fs.combine(cwd, a)), fs.isDir(fs.combine(cwd, b))
      if da ~= db then return da end
      return a:lower() < b:lower()
    end)

    local items = { { label = "+ New file" }, { label = "+ New folder" } }
    if cwd ~= root then items[#items + 1] = { label = ".. (up)" } end
    local offset = #items
    for _, e in ipairs(entries) do
      local p = fs.combine(cwd, e)
      if fs.isDir(p) then
        items[#items + 1] = { label = e .. "/", hint = "folder" }
      else
        items[#items + 1] = { label = e, hint = fs.getSize(p) .. "b" }
      end
    end

    local choice = ui.menu("Files", items, { subtitle = "/" .. cwd })
    if not choice then return end

    if choice == 1 or choice == 2 then
      ui.clear(choice == 1 and "New file" or "New folder")
      local name = ui.prompt("Name:")
      if name and not name:find("/") then
        local p = fs.combine(cwd, name)
        if fs.exists(p) then
          ui.message("Files", "That name is taken.")
        elseif choice == 1 then
          shell.run("edit", "/" .. p)
        else
          fs.makeDir(p)
        end
      end
    elseif cwd ~= root and choice == 3 then
      cwd = fs.getDir(cwd)
      if cwd == ".." then cwd = "" end
    else
      local p = fs.combine(cwd, entries[choice - offset])
      if fs.isDir(p) then cwd = p else fileMenu(p) end
    end
  end
end
