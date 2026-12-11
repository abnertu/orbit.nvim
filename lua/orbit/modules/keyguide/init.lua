-- Which-key owns discoverability, without importing the plugin at root setup.
local glyphs = require("orbit.modules.icons.glyphs")
local M = {}
---@type Orbit.KeyguideOptions?
local accepted

---@class Orbit.KeyguideOptions # Discoverable leader-key groups through which-key.
---@field enabled? boolean @default(true) @restart(true) # Contribute the which-key Lazy specification.
---@field preset? 'classic'|'modern'|'helix' @default("helix") @restart(true) # Which-key popup layout.
---@field border? 'none'|'single'|'double'|'rounded'|'solid'|'shadow' @default("rounded") @restart(true) # Popup window border.

local groups = {
  { "<leader>b", group = "buffer", icon = glyphs.buffer },
  { "<leader>c", group = "code", icon = glyphs.code },
  { "<leader>d", group = "debug", icon = glyphs.debug },
  { "<leader>f", group = "file/find", icon = glyphs.files },
  { "<leader>g", group = "git", icon = glyphs.git },
  { "<leader>gh", group = "hunk", icon = glyphs.hunk },
  { "<leader>m", group = "markdown", icon = glyphs.markdown },
  { "<leader>s", group = "search", icon = glyphs.search },
  { "<leader>t", group = "terminal", icon = glyphs.terminal },
  { "<leader>u", group = "ui", icon = glyphs.ui },
  { "<leader>x", group = "diagnostics", icon = glyphs.diagnostics },
}

---@return Orbit.KeyguideOptions?
function M.capture()
  return accepted and vim.deepcopy(accepted) or nil
end

---@param snapshot Orbit.KeyguideOptions?
function M.restore(snapshot)
  accepted = snapshot and vim.deepcopy(snapshot) or nil
end

---@param opts? Orbit.KeyguideOptions
function M.setup(opts)
  accepted = require("orbit.config").resolve_module("keyguide", opts)
end

---@return LazySpec
function M.spec()
  if not accepted or not accepted.enabled then
    return {}
  end

  local opts = vim.deepcopy(accepted)
  return {
    {
      "folke/which-key.nvim",
      event = "VeryLazy",
      cmd = "WhichKey",
      keys = {
        { "<leader>?", "<cmd>WhichKey<cr>", desc = "Show all keymaps", icon = glyphs.keymaps },
      },
      ---@type wk.Opts
      opts = {
        preset = opts.preset,
        win = { border = opts.border },
        -- Which-key separates a key from its label with U+279C, which FiraCode lacks.
        icons = { separator = "→" },
        spec = vim.deepcopy(groups),
      },
      ---@param _ LazyPlugin
      ---@param options wk.Opts
      config = function(_, options)
        -- Collect at activation, after every module accepted its settings.
        options = vim.tbl_extend("force", {}, options)
        options.spec = vim.list_extend(
          vim.deepcopy(options.spec),
          require("orbit.modules.keyguide.icons").collect()
        )
        require("which-key").setup(options)
      end,
    },
  }
end

return M
