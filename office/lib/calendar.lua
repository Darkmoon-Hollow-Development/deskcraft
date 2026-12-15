-- Calendar storage and date maths for the schedule app.
--
-- Two clocks are supported (config calendar.clock):
--   "real" - the server's real date and time (good for RP shifts)
--   "game" - Minecraft days and in-game time
-- Every entry gets a sortable number `at` = minutes since the clock's start.
-- Author: Darkmoon Hollow Development

local store = require("lib.store")

local cal = {}
local PATH = store.path("calendar.db")
local mode = "real"

local DAY_NAMES = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

function cal.setMode(m)
  mode = (m == "game") and "game" or "real"
end

function cal.mode() return mode end

-- Days since 1970-01-01 for a civil date (proleptic Gregorian).
local function daysFromCivil(y, m, d)
  y = (m <= 2) and (y - 1) or y
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local mp = (m + 9) % 12
  local doy = math.floor((153 * mp + 2) / 5) + d - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

local function civilFromDays(z)
  z = z + 719468
  local era = math.floor(z / 146097)
  local doe = z - era * 146097
  local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
  local y = yoe + era * 400
  local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
  local mp = math.floor((5 * doy + 2) / 153)
  local d = doy - math.floor((153 * mp + 2) / 5) + 1
  local m = (mp < 10) and (mp + 3) or (mp - 9)
  if m <= 2 then y = y + 1 end
  return y, m, d
end

-- Today as a day number, and the time now in minutes.
function cal.now()
  if mode == "game" then
    return os.day(), math.floor(os.time() * 60)
  end
  local t = os.date("*t")
  return daysFromCivil(t.year, t.month, t.day), t.hour * 60 + t.min
end

function cal.nowAt()
  local day, minutes = cal.now()
  return day * 1440 + minutes
end

-- Parses a day: today, tomorrow, +3, and for real time 2026-12-20 or 12/20,
-- for game time a day number. Returns a day number or nil.
function cal.parseDay(text)
  text = (text or ""):lower():gsub("%s", "")
  local today = cal.now()
  if text == "" or text == "today" then return today end
  if text == "tomorrow" then return today + 1 end
  local plus = text:match("^%+(%d+)$")
  if plus then return today + tonumber(plus) end
  if mode == "game" then
    local n = text:match("^day(%d+)$") or text:match("^(%d+)$")
    return n and tonumber(n) or nil
  end
  local y, m, d = text:match("^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
  if not y then
    m, d = text:match("^(%d%d?)/(%d%d?)$")
    y = os.date("*t").year
  end
  y, m, d = tonumber(y), tonumber(m), tonumber(d)
  if not (y and m and d) or m < 1 or m > 12 or d < 1 or d > 31 then return nil end
  local day = daysFromCivil(y, m, d)
  local cy, cm, cd = civilFromDays(day)
  if cy ~= y or cm ~= m or cd ~= d then return nil end -- e.g. Feb 30
  return day
end

-- Parses a time: 14:30, 9:00, 2pm, 2:30pm, noon. Returns minutes or nil.
function cal.parseTime(text)
  text = (text or ""):lower():gsub("%s", "")
  if text == "noon" then return 12 * 60 end
  if text == "midnight" then return 0 end
  local h, m, ampm = text:match("^(%d%d?):?(%d?%d?)([ap]?m?)$")
  if not h then return nil end
  h, m = tonumber(h), tonumber(m ~= "" and m or "0")
  if ampm == "pm" or ampm == "p" then
    if h < 12 then h = h + 12 end
  elseif ampm == "am" or ampm == "a" then
    if h == 12 then h = 0 end
  end
  if h > 23 or m > 59 then return nil end
  return h * 60 + m
end

function cal.formatDay(day)
  if mode == "game" then return "Day " .. day end
  local y, m, d = civilFromDays(day)
  return DAY_NAMES[(day + 4) % 7 + 1] .. " " .. MONTHS[m] .. " " .. d
end

function cal.formatTime(minutes)
  return string.format("%02d:%02d", math.floor(minutes / 60), minutes % 60)
end

function cal.format(at)
  local day, minutes = math.floor(at / 1440), at % 1440
  local today = cal.now()
  local label
  if day == today then label = "Today"
  elseif day == today + 1 then label = "Tomorrow"
  else label = cal.formatDay(day) end
  return label .. " " .. cal.formatTime(minutes)
end

-- Entries for the current clock, sorted by time.
function cal.entries()
  local all = store.load(PATH, {})
  local out = {}
  for _, e in ipairs(all) do
    if (e.clock or "real") == mode then out[#out + 1] = e end
  end
  table.sort(out, function(a, b) return a.at < b.at end)
  return out
end

-- Upcoming entries: everything from the start of today onwards.
function cal.upcoming()
  local today = cal.now()
  local out = {}
  for _, e in ipairs(cal.entries()) do
    if e.at >= today * 1440 then out[#out + 1] = e end
  end
  return out
end

function cal.add(entry)
  local all = store.load(PATH, {})
  entry.id = tostring(os.epoch("utc")) .. "-" .. math.random(1, 99999)
  entry.clock = mode
  all[#all + 1] = entry
  -- Drop anything more than a week old so the file stays small.
  local cutoff = (cal.now() - 7) * 1440
  local kept = {}
  for _, e in ipairs(all) do
    if (e.clock or "real") ~= mode or e.at >= cutoff then kept[#kept + 1] = e end
  end
  store.save(PATH, kept)
end

function cal.remove(id)
  local all = store.load(PATH, {})
  for i, e in ipairs(all) do
    if e.id == id then table.remove(all, i); break end
  end
  store.save(PATH, all)
end

-- Today's entries count and the next entry still to come.
function cal.summary()
  local today, minutes = cal.now()
  local nowAt = today * 1440 + minutes
  local count, nextEntry = 0, nil
  for _, e in ipairs(cal.entries()) do
    if math.floor(e.at / 1440) == today then count = count + 1 end
    if e.at >= nowAt and not nextEntry then nextEntry = e end
  end
  return count, nextEntry
end

return cal
