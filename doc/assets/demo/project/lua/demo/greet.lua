local M = {}

---Greet one person.
---@param name string
---@return string
function M.greet(name)
  return "Hi, " .. name
end

---Greet each person of a list.
---@param names string[]
---@return string[]
function M.all(names)
  local greetings = {}
  for _, name in ipairs(names) do
    greetings[#greetings + 1] = M.greet(name)
  end

  return greetings
end

---Join the greetings of a list into one line.
---@param names string[]
---@return string
function M.line(names)
  return table.concat(M.all(names), "; ")
end

return M
