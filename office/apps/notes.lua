-- Notes: per-user text documents, edited with the built-in editor.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")
local store = require("lib.store")
local printer = require("lib.printer")

return function(ctx)
  local dir = store.ensureDir(store.path("notes", ctx.user))

  local function list()
    local names = fs.list(dir)
    table.sort(names)
    return names
  end

  local function open(name)
    local path = fs.combine(dir, name)
    while true do
      local choice = ui.menu("Notes - " .. name, {
        "Open / edit", "View", "Print", "Rename", "Delete",
      })
      if not choice then return end
      if choice == 1 then
        shell.run("edit", path)
      elseif choice == 2 then
        local f = fs.open(path, "r")
        local text = f.readAll(); f.close()
        ui.viewText(name, text)
      elseif choice == 3 then
        local f = fs.open(path, "r")
        local text = f.readAll(); f.close()
        local ok, err = printer.printText(name, text)
        ui.message("Print", ok and "Sent to the printer." or err)
      elseif choice == 4 then
        ui.clear("Rename note")
        local new = ui.prompt("New name:")
        if new then
          new = new:gsub("[^%w _%-%.]", "")
          if fs.exists(fs.combine(dir, new)) then
            ui.message("Rename", "A note with that name already exists.")
          else
            fs.move(path, fs.combine(dir, new))
            return
          end
        end
      elseif choice == 5 then
        ui.clear("Delete note")
        if ui.confirm("Delete '" .. name .. "'?") then
          fs.delete(path)
          return
        end
      end
    end
  end

  while true do
    local notes = list()
    local items = { { label = "+ New note" } }
    for _, n in ipairs(notes) do
      items[#items + 1] = { label = n, hint = fs.getSize(fs.combine(dir, n)) .. "b" }
    end
    local choice = ui.menu("Notes", items)
    if not choice then return end
    if choice == 1 then
      ui.clear("New note")
      local name = ui.prompt("Note name:")
      if name then
        name = name:gsub("[^%w _%-%.]", "")
        if name ~= "" then shell.run("edit", fs.combine(dir, name)) end
      end
    else
      open(notes[choice - 1])
    end
  end
end
