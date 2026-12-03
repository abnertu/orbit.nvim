-- Check that which-key shows each leader mapping with its own icon from the owning module.
-- This test intentionally uses network and runs outside hermetic suites.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: need-check-nil, param-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local lock = dofile(root .. "/tests/support/live_lock.lua")
local directory = vim.fn.tempname() .. " live which-key with spaces"

---Register stripped Lazy keys the way Lazy does, and fail on fields Neovim rejects.
---@param specs LazySpec
local function register(specs)
  for _, spec in ipairs(type(specs) == "table" and specs or {}) do
    if type(spec) == "table" then
      for _, key in ipairs(type(spec.keys) == "table" and spec.keys or {}) do
        if
          type(key) == "table"
          and type(key[1]) == "string"
          and key[1]:find("<leader>", 1, true)
        then
          local opts = {}
          for field, value in pairs(key) do
            if type(field) ~= "number" and field ~= "mode" and field ~= "ft" and field ~= "id" then
              opts[field] = value
            end
          end
          vim.keymap.set(key.mode or "n", key[1], function() end, opts)
        end
      end
      register(spec.dependencies)
      register(spec)
    end
  end
end

local ok, err = xpcall(function()
  lock.checkout("which-key.nvim", "folke/which-key.nvim", directory)
  vim.opt.rtp:prepend(directory)

  require("orbit").setup()
  register(dofile(root .. "/lua/orbit/plugins/init.lua"))
  -- Hangar sets its mapping when it loads.
  local hangar = require("orbit").get_config().modules.mason.hangar
  vim.keymap.set("n", hangar.key, function() end, { desc = "Open Hangar" })

  local spec = require("orbit.modules.keyguide").spec()[1]
  spec.config(spec, spec.opts)
  -- Let which-key finish its scheduled setup before the checkout is removed.
  vim.wait(200, function()
    return false
  end)

  -- Ignore the built-in which-key rules, so only icons from the owning modules count.
  require("which-key.config").icons.rules = false
  local view = require("which-key.view")
  local leader = vim.g.mapleader
  local checked, missing = 0, {}
  for _, mode in ipairs({ "n", "x" }) do
    local tree = require("which-key.buf").get({ mode = mode }).tree
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      if map.desc and map.lhs:sub(1, #leader) == leader and #map.lhs > #leader then
        local node = assert(tree:find(map.lhs), "which-key has no node for " .. map.lhs)
        local icon = view.icon(node)
        local inherited = node.parent and view.icon(node.parent)
        if not icon or icon == inherited then
          missing[#missing + 1] = string.format("%s %s (%s)", mode, map.lhs, map.desc)
        else
          assert(not icon:find("%s"), "the icon for " .. map.desc .. " adds its own spacing")
        end
        checked = checked + 1
      end
    end
  end
  table.sort(missing)
  assert(checked > 0, "no leader mappings were checked")
  assert(#missing == 0, "leader mappings without their own icon:\n" .. table.concat(missing, "\n"))
  print(string.format("PASS %d leader mappings have their own which-key icon", checked))
end, debug.traceback)

vim.fn.delete(directory, "rf")
assert(ok, tostring(err))
