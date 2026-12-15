-- OfficeOS UI helpers: header bar, menus, prompts, dialogs.
-- Works on basic (greyscale) and advanced (colour) computers.
-- Author: Darkmoon Hollow Development

local ui = {}

ui.theme = {}
local T = ui.theme

-- Colour themes. Basic (greyscale) screens fall back to black and white.
ui.themes = {
  { id = "classic",  name = "Classic Blue",
    bg = colors.black, fg = colors.white, header = colors.blue, accent = colors.cyan,
    sel = colors.lightBlue, selFg = colors.black, muted = colors.lightGray, key = colors.gray, wall = colors.blue },
  { id = "darkmoon", name = "Darkmoon",
    bg = colors.black, fg = colors.white, header = colors.purple, accent = colors.magenta,
    sel = colors.purple, selFg = colors.white, muted = colors.lightGray, key = colors.gray, wall = colors.purple },
  { id = "forest",   name = "Forest",
    bg = colors.black, fg = colors.white, header = colors.green, accent = colors.lime,
    sel = colors.lime, selFg = colors.black, muted = colors.lightGray, key = colors.gray, wall = colors.green },
  { id = "ember",    name = "Ember",
    bg = colors.black, fg = colors.white, header = colors.red, accent = colors.orange,
    sel = colors.orange, selFg = colors.black, muted = colors.lightGray, key = colors.gray, wall = colors.brown },
  { id = "ocean",    name = "Ocean",
    bg = colors.black, fg = colors.white, header = colors.cyan, accent = colors.lightBlue,
    sel = colors.cyan, selFg = colors.black, muted = colors.lightGray, key = colors.gray, wall = colors.blue },
  { id = "paper",    name = "Paper (light)",
    bg = colors.white, fg = colors.black, header = colors.gray, accent = colors.blue,
    sel = colors.lightGray, selFg = colors.black, muted = colors.gray, key = colors.lightGray, wall = colors.lightGray },
}

ui.wallpapers = {
  { id = "moon",    name = "Moon and stars" },
  { id = "dots",    name = "Dots" },
  { id = "grid",    name = "Grid" },
  { id = "stripes", name = "Stripes" },
  { id = "plain",   name = "Plain" },
}

ui.themeId = "classic"
ui.wallpaperId = "moon"

function ui.findTheme(id)
  for _, t in ipairs(ui.themes) do if t.id == id then return t end end
  return ui.themes[1]
end

-- (Re)builds the colour theme for whatever screen is current. Called on
-- every screen clear, so monitor changes and theme changes apply at once.
function ui.refreshTheme()
  local th = ui.findTheme(ui.themeId)
  local light = th.bg == colors.white
  if term.isColor() then
    for k, v in pairs(th) do if type(v) == "number" then T[k] = v end end
    T.headerFg = colors.white
    T.err = colors.red
    T.ok = light and colors.green or colors.lime
  else
    T.bg, T.fg = th.bg, th.fg
    T.header, T.headerFg = colors.gray, colors.white
    T.accent = th.fg
    T.sel = light and colors.lightGray or colors.white
    T.selFg = colors.black
    T.muted = light and colors.gray or colors.lightGray
    T.key = light and colors.lightGray or colors.gray
    T.wall = colors.gray
    T.err, T.ok = th.fg, th.fg
  end
end

function ui.setTheme(id, wallpaper)
  if id then ui.themeId = ui.findTheme(id).id end
  if wallpaper then ui.wallpaperId = wallpaper end
  ui.refreshTheme()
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

-- back = true draws a "<" button at the left; clicking it (x <= 3 on row 1)
-- counts as going back. See ui.isBackClick.
function ui.drawHeader(title, back)
  local w = size()
  term.setCursorPos(1, 1)
  term.setBackgroundColor(T.header)
  term.setTextColor(T.headerFg)
  term.clearLine()
  term.write((back and " < " or " ") .. (title or "DeskCraft"))

  local right = textutils.formatTime(os.time(), false) .. " "
  if ui.state.unread and ui.state.unread > 0 then
    right = "[" .. ui.state.unread .. " mail] " .. right
  end
  if ui.state.notices and ui.state.notices > 0 then
    right = "[! notice] " .. right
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

function ui.clear(title, footer, back)
  ui.refreshTheme()
  term.setBackgroundColor(T.bg)
  term.setTextColor(T.fg)
  term.clear()
  ui.drawHeader(title, back)
  if footer then ui.drawFooter(footer) end
  term.setCursorPos(1, 3)
end

function ui.isBackClick(ev, x, y)
  return ev == "mouse_click" and y == 1 and x <= 3
end

-- Fills a rectangle with a background colour.
function ui.fill(x, y, w, h, colour)
  term.setBackgroundColor(colour)
  local line = string.rep(" ", w)
  for row = y, y + h - 1 do
    term.setCursorPos(x, row)
    term.write(line)
  end
end

-- Login-screen wallpaper, drawn between the header and footer rows.
function ui.drawWallpaper(style)
  style = style or ui.wallpaperId
  local w, h = size()
  local wall = T.wall
  term.setBackgroundColor(T.bg)
  if style == "plain" then return end

  if style == "dots" or style == "grid" or style == "stripes" then
    term.setTextColor(wall)
    for y = 2, h - 1 do
      term.setCursorPos(1, y)
      local row = {}
      for x = 1, w do
        local ch = " "
        if style == "dots" then
          if (x + y * 3) % 6 == 0 then ch = "." end
        elseif style == "grid" then
          if y % 4 == 0 and x % 8 == 0 then ch = "+"
          elseif y % 4 == 0 then ch = "-"
          elseif x % 8 == 0 then ch = "|" end
        else
          if (x + y) % 6 < 2 then ch = "/" end
        end
        row[x] = ch
      end
      term.write(table.concat(row))
    end
    return
  end

  -- "moon": a crescent moon and a scatter of stars.
  term.setTextColor(T.muted)
  for i = 1, 40 do
    local x = (i * 37 + 11) % w + 1
    local y = (i * 23 + 5) % (h - 3) + 2
    term.setCursorPos(x, y)
    term.write(i % 3 == 0 and "*" or ".")
  end
  local cx, cy, r = w - math.floor(w / 5), math.floor(h / 3) + 1, math.max(3, math.floor(h / 4))
  local moon = term.isColor() and (T.bg == colors.white and colors.lightGray or colors.yellow) or colors.lightGray
  for y = cy - r, cy + r do
    for x = cx - r * 2, cx + r * 2 do
      local dx, dy = (x - cx) / 2, y - cy
      local ox, oy = (x - cx - math.max(2, r * 0.75)) / 2, y - cy
      if dx * dx + dy * dy <= r * r and ox * ox + oy * oy > r * r * 0.9
         and x >= 1 and x <= w and y >= 2 and y <= h - 1 then
        term.setCursorPos(x, y)
        term.setBackgroundColor(moon)
        term.write(" ")
      end
    end
  end
  term.setBackgroundColor(T.bg)
end

-- A centred box with a title bar. Returns x, y, w, h of its inside.
function ui.box(title, width, height)
  local w, h = size()
  width = math.min(width, w - 2)
  height = math.min(height, h - 2)
  local x = math.floor((w - width) / 2) + 1
  local y = math.floor((h - height) / 2) + 1
  ui.fill(x, y, width, 1, T.header)
  ui.writeAt(x + 1, y, (title or ""):sub(1, width - 2), T.headerFg, T.header)
  ui.fill(x, y + 1, width, height - 1, T.bg)
  term.setTextColor(T.fg)
  return x, y + 1, width, height - 1
end

-- Pop-up message with an OK button. Any key or a click closes it.
function ui.popup(title, text)
  local w, h = size()
  local width = math.min(w - 4, 44)
  local lines = ui.wrap(text, width - 4)
  local height = math.min(#lines + 4, h - 2)
  local x, y, bw, bh = ui.box(title, width, height)
  for i = 1, bh - 2 do
    if lines[i] then ui.writeAt(x + 2, y + i - 1, lines[i], T.fg, T.bg) end
  end
  local ok = "[ OK ]"
  ui.writeAt(x + math.floor((bw - #ok) / 2), y + bh - 1, ok, T.selFg, T.sel)
  term.setBackgroundColor(T.bg)
  while true do
    local ev = os.pullEvent()
    if ev == "key" or ev == "mouse_click" then ui.flush(); return end
  end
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
-- returns selected index, or nil if the user backed out (Q / Backspace / <).
-- opts.wake = { eventName = true }: return nil, "wake" when one fires.
-- opts.back = false hides the "<" button (e.g. on the desktop).
function ui.menu(title, items, opts)
  opts = opts or {}
  local sel = opts.selected or 1
  local scroll = 0
  local footer = opts.footer or "Up/Down + Enter or tap to pick, Q or < to go back"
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

    ui.clear(title, footer, opts.back ~= false)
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
    elseif ui.isBackClick(ev, b, cc) and opts.back ~= false then
      ui.flush(); return nil
    elseif opts.wake and opts.wake[ev] then
      return nil, "wake"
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

-- Is the on-screen keyboard wanted right now? ui.state.keyboard is set by
-- os.lua from config: "auto" (only while a monitor is attached), true, false.
function ui.keyboardOn()
  local mode = ui.state.keyboard
  if mode == nil then mode = "auto" end
  if mode == true then return true end
  if mode == false then return false end
  local ok, display = pcall(require, "lib.display")
  return ok and display.monitor() ~= nil
end

-- Line input that works with a real keyboard, paste, and the on-screen
-- keyboard. Replaces CraftOS read() everywhere in DeskCraft.
-- opts: { mask = "*", default = "", history = { ... }, width = n }
function ui.read(opts)
  opts = opts or {}
  local keyboard = require("lib.keyboard")
  local text = opts.default or ""
  local history = opts.history
  local histPos = history and (#history + 1) or nil
  local w, h = size()
  local x0, y0 = term.getCursorPos()
  local bg = term.getBackgroundColor()
  local fg = term.getTextColor()

  local kb, shift
  if ui.keyboardOn() then
    kb = keyboard.layout(w, h)
    -- Keep the text box above the keyboard.
    if y0 > kb.top - 2 then
      local by = y0 - (kb.top - 2)
      term.scroll(by)
      y0 = y0 - by
    end
    keyboard.draw(kb, T, false)
  end

  local function redraw()
    local avail = opts.width and math.min(opts.width, w - x0) or (w - x0)
    local shown = opts.mask and string.rep(opts.mask, #text) or text
    if #shown > avail then shown = shown:sub(#shown - avail + 1) end
    term.setBackgroundColor(bg)
    term.setTextColor(fg)
    term.setCursorPos(x0, y0)
    term.write(shown .. string.rep(" ", avail - #shown + 1))
    term.setCursorPos(x0 + #shown, y0)
  end

  term.setCursorBlink(true)
  redraw()
  while true do
    local ev, a, b, c = os.pullEvent()
    local done = false
    if ev == "char" then
      text = text .. a
    elseif ev == "paste" then
      text = text .. a
    elseif ev == "key" then
      if a == keys.enter or a == keys.numPadEnter then
        done = true
      elseif a == keys.backspace then
        text = text:sub(1, -2)
      elseif history and a == keys.up and histPos > 1 then
        histPos = histPos - 1
        text = history[histPos]
      elseif history and a == keys.down and histPos <= #history then
        histPos = histPos + 1
        text = history[histPos] or ""
      end
    elseif ev == "mouse_click" and kb then
      local key = keyboard.hit(kb, b, c)
      if key == "enter" then done = true
      elseif key == "del" then text = text:sub(1, -2)
      elseif key == "space" then text = text .. " "
      elseif key == "shift" then
        shift = not shift
        keyboard.draw(kb, T, shift)
      elseif key then
        text = text .. (shift and key:upper() or key)
        if shift then
          shift = false
          keyboard.draw(kb, T, false)
        end
      end
    end
    if done then break end
    redraw()
  end

  term.setCursorBlink(false)
  if kb then keyboard.erase(kb, T) end
  term.setBackgroundColor(bg)
  term.setTextColor(fg)
  term.setCursorPos(1, y0 + 1)
  return text
end

-- Single-line input. opts: { mask = "*", default = "", allowEmpty = bool }
function ui.prompt(label, opts)
  opts = opts or {}
  term.setTextColor(T.accent)
  term.write(label .. " ")
  term.setTextColor(T.fg)
  local value = ui.read({ mask = opts.mask, default = opts.default })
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

    ui.clear(title, "Scroll or tap top/bottom half to read, Q or < to close", true)
    if header then
      for i, hl in ipairs(header) do ui.writeAt(2, 2 + i, hl:sub(1, w - 2), T.accent) end
    end
    for row = 1, rows do
      local line = lines[scroll + row]
      if not line then break end
      ui.writeAt(2, top + row - 1, line, T.fg)
    end

    local ev, a, b, c = os.pullEvent()
    if ev == "key" then
      if a == keys.up then scroll = scroll - 1
      elseif a == keys.down then scroll = scroll + 1
      elseif a == keys.pageUp then scroll = scroll - rows
      elseif a == keys.pageDown then scroll = scroll + rows
      elseif a == keys.q or a == keys.backspace or a == keys.enter then ui.flush(); return end
    elseif ev == "mouse_scroll" then
      scroll = scroll + a
    elseif ui.isBackClick(ev, b, c) then
      ui.flush(); return
    elseif ev == "mouse_click" and c > 1 then
      if c < top + rows / 2 then scroll = scroll - (rows - 1) else scroll = scroll + (rows - 1) end
    end
  end
end

-- Yes/No question. Press Y or N, or click a button.
function ui.confirm(question)
  local w = size()
  local _, y = term.getCursorPos()
  local lines = ui.wrap(question, w - 1)
  for i, line in ipairs(lines) do ui.writeAt(1, y + i - 1, line, T.accent) end
  local by = y + #lines
  local yes, no = "[ Yes ]", "[ No ]"
  ui.writeAt(2, by, yes, T.selFg, T.sel)
  ui.writeAt(2 + #yes + 2, by, no, T.selFg, T.sel)
  term.setBackgroundColor(T.bg)
  term.setTextColor(T.fg)
  local answer
  while answer == nil do
    local ev, a, b, c = os.pullEvent()
    if ev == "char" then
      a = a:lower()
      if a == "y" then answer = true elseif a == "n" then answer = false end
    elseif ev == "mouse_click" and c == by then
      if b >= 2 and b < 2 + #yes then answer = true
      elseif b >= 2 + #yes + 2 and b < 2 + #yes + 2 + #no then answer = false end
    end
  end
  term.setCursorPos(1, by + 1)
  return answer
end

return ui
