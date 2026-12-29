-- Inside a Herdr pane, a window key at the edge of Neovim focuses the next pane.
-- Herdr sends the same keys to Neovim, so one set of keys moves through both.
local M = {}

---@alias Orbit.WindowKey "h"|"j"|"k"|"l"
---@type table<Orbit.WindowKey, string>
local directions = { h = "left", j = "down", k = "up", l = "right" }

---@param key Orbit.WindowKey
---@param pane string
local function focus(key, pane)
  local before = vim.api.nvim_get_current_win()
  vim.cmd.wincmd({ args = { key }, count = vim.v.count1 })
  if vim.api.nvim_get_current_win() ~= before then
    return
  end

  -- vim.system raises an error when the command does not exist. The key then
  -- does nothing, as at an edge outside Herdr.
  pcall(vim.system, {
    vim.env.HERDR_BIN_PATH or "herdr",
    "pane",
    "focus",
    "--direction",
    directions[key],
    "--pane",
    pane,
  })
end

---Return the right-hand side of a window key: the plain Vim command outside Herdr.
---@param key Orbit.WindowKey
---@return string|fun()
function M.rhs(key)
  local pane = vim.env.HERDR_PANE_ID
  if not pane or pane == "" then
    return "<C-w>" .. key
  end

  return function()
    focus(key, pane)
  end
end

return M
