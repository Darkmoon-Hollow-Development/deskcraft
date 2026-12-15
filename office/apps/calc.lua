-- Calculator: type an expression, get an answer. "ans" holds the last result.
-- Author: Darkmoon Hollow Development

local ui = require("lib.ui")

return function()
  ui.clear("Calculator", "Blank line or 'q' to close")
  print("Examples:  12*4+3   (ans/2)^2   sqrt(144)   floor(9.7)")
  print("")
  local env = setmetatable({ ans = 0, pi = math.pi }, { __index = math })
  local history = {}
  while true do
    term.setTextColor(ui.theme.accent); term.write("= "); term.setTextColor(ui.theme.fg)
    local expr = ui.read({ history = history })
    if expr == "" or expr == "q" then return end
    table.insert(history, expr)
    local fn, err = load("return " .. expr, "calc", "t", env)
    if fn then
      local ok, result = pcall(fn)
      if ok and type(result) == "number" then
        env.ans = result
        term.setTextColor(ui.theme.ok)
        print("  " .. (result % 1 == 0 and math.abs(result) < 1e15 and string.format("%d", result) or tostring(result)))
      else
        term.setTextColor(ui.theme.err)
        print("  Error: " .. tostring(ok and "not a number" or result):gsub("^calc:%d+: ", ""))
      end
    else
      term.setTextColor(ui.theme.err)
      print("  Error: " .. tostring(err):gsub("^%[string \"calc\"%]:%d+: ", ""))
    end
    term.setTextColor(ui.theme.fg)
  end
end
