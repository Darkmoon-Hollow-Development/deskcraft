-- OfficeOS UI helpers: header bar, menus, prompts, dialogs.
-- Works on basic (greyscale) and advanced (colour) computers.
-- Author: Darkmoon Hollow Development

local ui = {}

ui.theme = {}
local T = ui.theme

-- (Re)builds the colour theme for whatever screen is current. Called again
-- when a monitor is plugged in or removed.
function ui.refreshTheme()
  local isColor = term.isColor()
  local function c(colour, fallback)
    if isColor then return colour end
    return fallback or colors.white
  end
  T.bg       = colors.black
  T.fg       = colors.white
  T.header   = c(colors.blue, colors.gray)
  T.headerFg = colors.white
  T.accent   = c(colors.cyan, colors.white)
  T.sel      = c(colors.lightBlue, colors.white)
  T.selFg    = colors.black
  T.muted    = colors.lightGray
  T.err      = c(colors.red, colors.white)
  T.ok       = c(colors.lime, colors.white)
end
ui.refreshTheme()

-- Shared state the header reads (set by os.lua / services).
ui.state = { user = nil, unread = 0, desk = nil }

local function size() return term.getSize() end

function ui.writeAt(x, y, text, fg, bg)
  term.setCursorPos(x, y)
  if fg then term.setTextColor(fg) end
  if bg then term.setBackgroundColor(bg) end
  term.write(text)
end

function ui.center(y, text, fg, bg)
  local w = size()
  ui.writeAt(math.max(1, math.floor((w - #text) / 2) + 1), y, text, fg, bg)
end

function ui.drawHeader(title)
  local w = size()
  term.setCursorPos(1, 1)
  term.setBackgroundColor(T.header)
  term.setTextColor(T.headerFg)
  term.clearLine()
  term.write(" " .. (title or "OfficeOS"))

  local right = textutils.formatTime(os.time(), false) .. " "
  if ui.state.unread and ui.state.unread > 0 then
    right = "[" .. ui.state.unread .. " mail] " .. right
  end
  term.setCursorPos(w - #right + 1, 1)
  term.write(right)
  term.setBackgroundColor(T.bg)
  term.setTextColor(T.fg)
end

function ui.drawFooter(text)
  local w, h = size()
  term.setCursorPos(1, h)
  term.setBackgroundColor(T.bg)
  term.setTextColor(T.muted)
  term.clearLine()
  term.write((text or ""):sub(1, w))
  term.setTextColor(T.fg)
end

function ui.clear(title, footer)
  ui.refreshTheme()
  term.setBackgroundColor(T.bg)
  term.setTextColor(T.fg)
  term.clear()
  ui.drawHeader(title)
  if footer then ui.drawFooter(footer) end
  term.setCursorPos(1, 3)
end

-- Word-wrap a string to a width. Returns a list of lines.
function ui.wrap(text, width)
  local lines = {}
  for para in (tostring(text) .. "\n"):gmatch("(.-)\n") do
    local line = ""
    for w in para:gmatch("%S+") do
      local word = w
      while #word > width do
        if #line > 0 then table.insert(lines, line); line = "" end
        table.insert(lines, word:sub(1, width))
        word = word:sub(width + 1)
      end
      if #line == 0 then
        line = word
      elseif #line + 1 + #word <= width then
        line = line .. " " .. word
      else
        table.insert(lines, line)
        line = word
      end
    end
    table.insert(lines, line)
  end
  return lines
end

-- Scrollable selection menu.
-- items: list of strings or { label = "...", hint = "..." }
-- returns selected index, or nil if the user backed out (Q / Backspace).
function ui.menu(title, items, opts)
  opts = opts or {}
  local sel = opts.selected or 1
  local scroll = 0
  local footer = opts.footer or "Up/Down + Enter, click to pick, Q to go back"
  local timer = os.startTimer(1)

  local function label(i)
    local it = items[i]
    if type(it) == "table" then return it.label, it.hint end
    return it, nil
  end

  while true do
    local w, h = size()
    local top = opts.subtitle and 4 or 3
    local rows = h - top - 1
    if sel < 1 then sel = 1 end
    if sel > #items then sel = #items end
    if sel <= scroll then scroll = sel - 1 end
    if sel > scroll + rows then scroll = sel - rows end

    ui.clear(title, footer)
    if opts.subtitle then
      ui.writeAt(2, 2 + 1, opts.subtitle:sub(1, w - 2), T.muted)
    end
    if #items == 0 then
      ui.writeAt(2, top, opts.empty or "(nothing here)", T.muted)
    end
    for row = 1, rows do
      local i = scroll + row
      if i > #items then break end
      local text, hint = label(i)
      local y = top + row - 1
      term.setCursorPos(1, y)
      if i == sel then
        term.setBackgroundColor(T.sel); term.setTextColor(T.selFg)
        term.clearLine()
        term.write(" > " .. text)
      else
        term.setBackgroundColor(T.bg); term.setTextColor(T.fg)
        term.write("   " .. text)
      end
      if hint then
        local hx = w - #hint
        if hx > #text + 5 then
          term.setCursorPos(hx, y)
          if i ~= sel then term.setTextColor(T.muted) end
          term.write(hint)
        end
      end
      term.setBackgroundColor(T.bg); term.setTextColor(T.fg)
    end

    local ev, a, b, cc = os.pullEvent()
    if ev == "key" then
      if a == keys.up then sel = sel - 1
      elseif a == keys.down then sel = sel + 1
      elseif a == keys.pageUp then sel = sel - rows
      elseif a == keys.pageDown then sel = sel + rows
      elseif a == keys.home then sel = 1
      elseif a == keys["end"] then sel = #items
      elseif (a == keys.enter or a == keys.numPadEnter) and #items > 0 then ui.flush(); return sel
      elseif a == keys.q or a == keys.backspace then ui.flush(); return nil
      end
    elseif ev == "mouse_scroll" then
      sel = sel + a
    elseif ev == "mouse_click" then
      local i = scroll + (cc - top + 1)
      if cc >= top and i >= 1 and i <= #items then
        if i == sel then ui.flush(); return sel end
        sel = i
      end
    elseif ev == "timer" and a == timer then
      timer = os.startTimer(1)
    end
  end
end

-- Single-line input. opts: { mask = "*", default = "", allowEmpty = bool }
function ui.prompt(label, opts)
  opts = opts or {}
  local _, y = term.getCursorPos()
  term.setTextColor(T.accent)
  term.write(label .. " ")
  term.setTextColor(T.fg)
  local value = read(opts.mask, nil, nil, opts.default)
  term.setCursorPos(1, y + 1)
  if value == "" and opts.default then value = opts.default end
  if value == "" and not opts.allowEmpty then return nil end
  return value
end

-- Drop any queued char/key events so they don't leak into the next read().
function ui.flush()
  os.queueEvent("ui_flush")
  repeat local ev = os.pullEvent() until ev == "ui_flush"
end

function ui.waitKey(text)
  ui.drawFooter(text or "Press any key to continue")
  while true do
    local ev = os.pullEvent()
    if ev == "key" or ev == "mouse_click" then
      ui.flush()
      return
    end
  end
end

function ui.message(title, text, colour)
  ui.clear(title)
  local w = size()
  local y = 3
  for _, line in ipairs(ui.wrap(text, w - 2)) do
    ui.writeAt(2, y, line, colour or T.fg)
    y = y + 1
  end
  ui.waitKey()
end

-- Scrollable read-only text viewer.
function ui.viewText(title, text, header)
  local scroll = 0
  while true do
    local w, h = size()
    local lines = ui.wrap(text, w - 2)
    local top = 3
    if header then top = 3 + #header + 1 end
    local rows = h - top
    local maxScroll = math.max(0, #lines - rows)
    if scroll > maxScroll then scroll = maxScroll end
    if scroll < 0 then scroll = 0 end

    ui.clear(title, "Up/Down/scroll to read, Q to close")
    if header then
      for i, hl in ipairs(header) do ui.writeAt(2, 2 + i, hl:sub(1, w - 2), T.accent) end
    end
    for row = 1, rows do
      local line = lines[scroll + row]
      if not line then break end
      ui.writeAt(2, top + row - 1, line, T.fg)
    end

    local ev, a = os.pullEvent()
    if ev == "key" then
      if a == keys.up then scroll = scroll - 1
      elseif a == keys.down then scroll = scroll + 1
      elseif a == keys.pageUp then scroll = scroll - rows
      elseif a == keys.pageDown then scroll = scroll + rows
      elseif a == keys.q or a == keys.backspace or a == keys.enter then ui.flush(); return end
    elseif ev == "mouse_scroll" then
      scroll = scroll + a
    end
  end
end

function ui.confirm(question)
  local _, y = term.getCursorPos()
  ui.writeAt(1, y, question .. " (y/n) ", T.accent)
  term.setTextColor(T.fg)
  while true do
    local _, ch = os.pullEvent("char")
    ch = ch:lower()
    if ch == "y" or ch == "n" then
      term.setCursorPos(1, y + 1)
      return ch == "y"
    end
  end
end

return ui
