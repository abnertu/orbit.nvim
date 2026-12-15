-- Entry point for using this repository as the Neovim configuration directory.
-- Plugins load through Lazy, which is cloned on first use when missing.
local unsupported = require("orbit").unsupported()
if unsupported then
  -- An ERROR notify during init.lua adds an "Error detected while processing" line.
  vim.api.nvim_echo({ { unsupported, "ErrorMsg" } }, true, {})
  return
end

require("orbit").setup({
  modules = {
    plugins = {
      enabled = true,
      bootstrap = true,
      path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim",
    },
  },
})
