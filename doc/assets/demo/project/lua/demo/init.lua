local greet = require("demo.greet")

local M = {}

---@type string[]
local crew = { "Ada", "Grace", "Linus" }

---Print one line that greets each person.
---@param names? string[] People to greet. The default is the crew.
function M.run(names)
  print(greet.line(names or crew))
end

return M
