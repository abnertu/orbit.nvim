-- Adapt the provider-independent file icon colors to mini.icons.
-- Other modules call this adapter instead of the provider, so a provider change stays here.
local colors = require("orbit.modules.icons.colors")
local M = {}

-- The closest mini.icons palette group for each color, used without the Orbit theme.
---@type table<string, string>
local nearest = {
  baby_pink = "MiniIconsRed",
  blue = "MiniIconsBlue",
  cyan = "MiniIconsCyan",
  dark_purple = "MiniIconsPurple",
  orange = "MiniIconsOrange",
  pink = "MiniIconsRed",
  red = "MiniIconsRed",
  sun = "MiniIconsYellow",
  teal = "MiniIconsCyan",
  vibrant_green = "MiniIconsGreen",
  white = "MiniIconsGrey",
}

---@alias Orbit.MiniIconsEntry {hl: string}
---@alias Orbit.MiniIconsOptions {default: table<string, Orbit.MiniIconsEntry>, extension: table<string, Orbit.MiniIconsEntry>, file: table<string, Orbit.MiniIconsEntry>}

---Point mini.icons at the Orbit color groups and keep its own glyphs.
---@return Orbit.MiniIconsOptions
function M.options()
  ---@type Orbit.MiniIconsOptions
  local options =
    { default = { file = { hl = colors.group(colors.default) } }, extension = {}, file = {} }
  for extension, color in pairs(colors.extension) do
    options.extension[extension] = { hl = colors.group(color) }
  end
  for name, color in pairs(colors.file) do
    options.file[name] = { hl = colors.group(color) }
  end
  return options
end

---Link undefined Orbit color groups to mini.icons, so icons keep the scheme colors without the Orbit theme.
function M.link_defaults()
  for _, color in ipairs(colors.names()) do
    local target = assert(nearest[color], "no mini.icons group for icon color " .. color)
    vim.api.nvim_set_hl(0, colors.group(color), { link = target, default = true })
  end
end

---Return a loaded provider's icon for a file name. Never load the provider.
---@param name string
---@return string? glyph
---@return string? highlight
function M.file(name)
  local icons = package.loaded["mini.icons"]
  if not icons or name == "" then
    return nil
  end
  local ok, glyph, group = pcall(icons.get, "file", name)
  if ok and type(glyph) == "string" and glyph ~= "" then
    return glyph, group
  end
end

return M
