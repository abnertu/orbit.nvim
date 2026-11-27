-- Reuse loaded icon providers without activating a plugin from a render loop.
local M = {}

---@param path string
---@param background string
---@return string glyph
---@return string highlight
function M.file(path, background)
  local fallback = require("orbit.modules.icons.colors")
  fallback = fallback.group(fallback.default)
  local glyph, source = "󰈚", fallback
  local icon, group = require("orbit.modules.icons.provider").file(vim.fn.fnamemodify(path, ":t"))
  if icon then
    glyph, source = icon, group or source
  end

  local fg = vim.api.nvim_get_hl(0, { name = source, link = false }).fg
    or vim.api.nvim_get_hl(0, { name = fallback, link = false }).fg
    or vim.api.nvim_get_hl(0, { name = "Normal", link = false }).fg
  local bg = vim.api.nvim_get_hl(0, { name = background, link = false }).bg
  local name = "OrbitIcon_" .. background .. "_" .. source:gsub("[^%w_]", "_")
  local spec = { fg = fg, bg = bg }
  if not vim.deep_equal(vim.api.nvim_get_hl(0, { name = name, link = false }), spec) then
    vim.api.nvim_set_hl(0, name, spec)
  end

  return glyph, name
end

return M
