-- On-screen keyboard for touch monitors. Drawn along the bottom of the
-- screen while a text box is waiting for input.
-- Author: Darkmoon Hollow Development

local keyboard = {}

local ROWS = {
  "1234567890-",
  "qwertyuiop/",
  "asdfghjkl:_",
  "zxcvbnm,.@?",
}
local SPECIAL = {
  { id = "shift", label = "Shift",         small = "Shf" },
  { id = "space", label = "    Space    ", small = "Space" },
  { id = "del",   label = "Del",           small = "Del" },
  { id = "enter", label = "Enter",         small = "OK" },
}

keyboard.HEIGHT = #ROWS + 1

-- Works out where every key goes for a screen of w x h.
-- Returns { top = firstRow, keys = { {x, y, w, value} ... } }
function keyboard.layout(w, h)
  local kw, gap = 3, 1
  if w < 44 then kw, gap = 2, 0 end
  local rowWidth = #ROWS[1] * (kw + gap) - gap
  local left = math.max(1, math.floor((w - rowWidth) / 2) + 1)
  local top = h - keyboard.HEIGHT -- leaves the footer row free

  local keys = {}
  for r, row in ipairs(ROWS) do
    for i = 1, #row do
      keys[#keys + 1] = {
        x = left + (i - 1) * (kw + gap), y = top + r - 1, w = kw,
        value = row:sub(i, i),
      }
    end
  end
  local x = left
  for _, s in ipairs(SPECIAL) do
    local label = (kw == 2) and s.small or s.label
    keys[#keys + 1] = { x = x, y = top + #ROWS, w = #label + 2, value = s.id, label = label }
    x = x + #label + 2 + gap
  end
  return { top = top, keys = keys, left = left, width = w }
end

function keyboard.draw(layout, theme, shift)
  for _, k in ipairs(layout.keys) do
    local label = k.label or k.value
    if not k.label and shift then label = label:upper() end
    local active = k.value == "shift" and shift
    term.setCursorPos(k.x, k.y)
    term.setBackgroundColor(active and theme.accent or theme.key)
    term.setTextColor(active and colors.black or colors.white)
    local text = k.label and (" " .. label .. " ") or label
    local pad = k.w - #text
    term.write(string.rep(" ", math.floor(pad / 2)) .. text .. string.rep(" ", pad - math.floor(pad / 2)))
  end
  term.setBackgroundColor(theme.bg)
  term.setTextColor(theme.fg)
end

function keyboard.erase(layout, theme)
  term.setBackgroundColor(theme.bg)
  for y = layout.top, layout.top + keyboard.HEIGHT - 1 do
    term.setCursorPos(1, y)
    term.clearLine()
  end
end

-- Returns the key value under a click, or nil.
function keyboard.hit(layout, x, y)
  for _, k in ipairs(layout.keys) do
    if y == k.y and x >= k.x and x < k.x + k.w then return k.value end
  end
  return nil
end

return keyboard
