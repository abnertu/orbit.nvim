-- Check file icon colors through the real mini.icons adapter and nvim-tree.
-- Names with their own provider icon, such as init.lua, keep the provider color.
-- This test intentionally uses network and runs outside hermetic suites.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: param-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local lock = dofile(root .. "/tests/support/live_lock.lua")
local directory = vim.fn.tempname() .. " live icons with spaces"
local plugins = {
  ["mini.icons"] = "nvim-mini/mini.icons",
  ["tokyonight.nvim"] = "folke/tokyonight.nvim",
  ["nvim-tree.lua"] = "nvim-tree/nvim-tree.lua",
}

---@param group string
---@return integer?
local function fg(group)
  return vim.api.nvim_get_hl(0, { name = group, link = false }).fg
end

local ok, err = xpcall(function()
  for name, origin in pairs(plugins) do
    local path = vim.fs.joinpath(directory, name)
    lock.checkout(name, origin, path)
    vim.opt.rtp:prepend(path)
  end
  vim.o.termguicolors = true
  local orbit = require("orbit")
  orbit.setup()
  for _, owner in ipairs({ "theme", "icons" }) do
    local spec = require("orbit.modules." .. owner).spec()[1]
    spec.config(spec, spec.opts)
  end

  local colors = require("orbit.modules.icons.colors")
  local devicons = require("nvim-web-devicons")
  ---@type table<string, string>
  local files = { ["no-icon.orbitprobe"] = colors.default }
  for extension, color in pairs(colors.extension) do
    files["probe." .. extension] = color
  end
  for name, color in pairs(colors.file) do
    files[name] = color
  end

  ---@param label string
  ---@param expected fun(color: string, group: string): integer?
  local function check(label, expected)
    for name, color in pairs(files) do
      local _, group = devicons.get_icon(name, nil, { default = true })
      local want = colors.group(color)
      assert(
        group == want,
        string.format("%s: %s uses %s, not %s", label, name, tostring(group), want)
      )
      local value = expected(color, group)
      assert(value and fg(group) == value, string.format("%s: %s has the wrong color", label, name))
    end
    print(string.format("PASS %s colors %d file icons", label, vim.tbl_count(files)))
  end

  local theme = require("orbit.modules.theme.runtime")
  local function from_palette(color)
    return theme.palette()[color]
  end
  check("Tokyo Night", from_palette)
  vim.cmd.colorscheme("habamax")
  check("another scheme", from_palette)

  orbit.setup({ modules = { theme = { highlights = false } } })
  vim.cmd.colorscheme("tokyonight-night")
  check("the scheme without the Orbit theme", function(_, group)
    local link = vim.api.nvim_get_hl(0, { name = group }).link
    return link and link:match("^MiniIcons") and fg(link) or nil
  end)

  orbit.setup()
  vim.cmd.colorscheme("tokyonight-night")
  local project = vim.fs.joinpath(directory, "project")
  vim.fn.mkdir(project, "p")
  vim.fn.writefile({ "return {}" }, vim.fs.joinpath(project, "module.lua"))
  vim.cmd.cd(vim.fn.fnameescape(project))
  for _, spec in ipairs(require("orbit.modules.navigation").spec()) do
    if spec[1] == "nvim-tree/nvim-tree.lua" then
      spec.config(spec, spec.opts)
    end
  end
  require("nvim-tree.api").tree.open()
  local buffer = vim.api.nvim_get_current_buf()
  local want = colors.group(colors.extension.lua)
  local found = false
  for row, line in ipairs(vim.api.nvim_buf_get_lines(buffer, 0, -1, false)) do
    if line:find("module.lua", 1, true) then
      for _, mark in
        ipairs(
          vim.api.nvim_buf_get_extmarks(
            buffer,
            -1,
            { row - 1, 0 },
            { row - 1, -1 },
            { details = true }
          )
        )
      do
        local group = mark[4].hl_group
        found = found or group == want or (type(group) == "table" and vim.tbl_contains(group, want))
      end
    end
  end
  assert(found, "nvim-tree does not draw module.lua with " .. want)
  require("nvim-tree.api").tree.close()
  -- Let nvim-tree finish scheduled work before the checkout is removed.
  vim.wait(200, function()
    return false
  end)
  print("PASS nvim-tree draws the file icon with the Orbit color")
end, debug.traceback)

vim.fn.delete(directory, "rf")
assert(ok, tostring(err))
