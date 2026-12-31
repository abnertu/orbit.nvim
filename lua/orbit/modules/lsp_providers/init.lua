local M = {}
---@type Orbit.LspProvidersOptions?
local accepted

---@class Orbit.LspProvidersOptions # Specialist Roslyn LSP provider.
---@field enabled? boolean @default(true) @restart(true) # Contribute specialist LSP providers.
---@field roslyn? boolean @default(true) @restart(true) # Enable the .NET Roslyn provider.
---@field roslyn_filewatching? string @default("roslyn") @minLength(1) @restart(true) # Roslyn file-watching policy.

---@return Orbit.LspProvidersOptions?
function M.capture()
  return accepted and vim.deepcopy(accepted) or nil
end

---@param snapshot Orbit.LspProvidersOptions?
function M.restore(snapshot)
  accepted = snapshot and vim.deepcopy(snapshot) or nil
end

---@param opts? Orbit.LspProvidersOptions
function M.setup(opts)
  accepted = require("orbit.config").resolve_module("lsp_providers", opts)
end

---@return LazySpec
function M.spec()
  if not accepted or not accepted.enabled then
    return {}
  end

  local c = vim.deepcopy(accepted)
  ---@type LazySpec
  local result = {}
  if c.roslyn then
    result[#result + 1] = {
      "seblyng/roslyn.nvim",
      event = { "BufReadPre *.cs", "BufNewFile *.cs" },
      ft = { "cs" },
      ---@type RoslynNvimConfig
      opts = {
        filewatching = c.roslyn_filewatching,
        silent = true,
        choose_target = require("orbit.modules.lsp_providers.runtime").choose_target,
      },
    }
  end

  return result
end

return M
