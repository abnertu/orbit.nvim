-- File icon colors that do not depend on an icon provider.
-- Each value names an Orbit palette key. Provider adapters and the theme read this table.
local M = {}

---@type table<string, string>
M.extension = {
  c = "blue",
  css = "blue",
  dart = "cyan",
  deb = "cyan",
  html = "baby_pink",
  java = "orange",
  jpeg = "dark_purple",
  jpg = "dark_purple",
  js = "sun",
  jsx = "blue",
  kt = "orange",
  lock = "red",
  lua = "blue",
  md = "blue",
  mp3 = "white",
  mp4 = "white",
  out = "white",
  png = "dark_purple",
  py = "cyan",
  rb = "pink",
  rpm = "orange",
  svelte = "red",
  toml = "blue",
  ts = "teal",
  tsx = "blue",
  ttf = "white",
  vue = "vibrant_green",
  woff = "white",
  woff2 = "white",
  xz = "sun",
  zig = "orange",
}

---@type table<string, string>
M.file = { Dockerfile = "cyan" }

-- Color for files without a specific icon.
M.default = "white"

---@param color string
---@return string
function M.group(color)
  local name = color:gsub("^%l", string.upper):gsub("_(%l)", string.upper)
  return "OrbitFileIcon" .. name
end

---@return string[]
function M.names()
  local seen = { [M.default] = true }
  for _, map in ipairs({ M.extension, M.file }) do
    for _, color in pairs(map) do
      seen[color] = true
    end
  end
  local names = vim.tbl_keys(seen)
  table.sort(names)
  return names
end

return M
