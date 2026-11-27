local M = {}
---@type Orbit.DapOptions?
local accepted

---@class Orbit.DapOptions # Debug adapters and DAP UI integrations.
---@field enabled? boolean @default(true) @restart(true) # Enable debug plugins.
---@field python? boolean @default(true) @restart(true) # Enable Python debugpy adapter.
---@field coreclr? boolean @default(true) @restart(true) # Enable dotnet-cli debug adapter.
---@field ui? boolean @default(true) @restart(true) # Enable DAP UI.
---@field python_host? string @default("127.0.0.1") @minLength(1) @restart(true) # Python attach host.
---@field python_port? string @default("8001") @minLength(1) @restart(true) # Python attach port.

---@return Orbit.DapOptions?
function M.capture()
  return accepted and vim.deepcopy(accepted) or nil
end

---@param snapshot Orbit.DapOptions?
function M.restore(snapshot)
  accepted = snapshot and vim.deepcopy(snapshot) or nil
end

---@param opts? Orbit.DapOptions
function M.setup(opts)
  accepted = require("orbit.config").resolve_module("dap", opts)
end

---@return LazySpec
function M.spec()
  if not accepted or not accepted.enabled then
    return {}
  end

  local opts = vim.deepcopy(accepted)
  ---@type LazySpec
  local specs = {
    {
      "Orbit-Lua/nvim-dap",
      keys = {
        { "<leader>dt", "<cmd>DapToggleBreakpoint<CR>", desc = "Toggle breakpoint" },
        { "<leader>ds", "<cmd>DapNew<CR>", desc = "New session" },
        {
          "<leader>dp",
          function()
            require("dap").repl.toggle()
          end,
          desc = "Toggle REPL",
        },
        {
          "<leader>dq",
          function()
            require("dap").terminate()
          end,
          desc = "Terminate session",
        },
        {
          "<leader>dg",
          function()
            require("dap").run_to_cursor()
          end,
          desc = "Run to cursor",
        },
        {
          "<leader>dB",
          function()
            -- An empty or cancelled prompt must not leave a plain breakpoint.
            local ok, condition = pcall(vim.fn.input, "Breakpoint condition: ")
            if ok and condition ~= "" then
              require("dap").set_breakpoint(condition)
            end
          end,
          desc = "Conditional breakpoint",
        },
        { "<leader>dc", "<cmd>DapContinue<CR>", desc = "Continue" },
        { "<leader>dl", "<cmd>DapShowLog<CR>", desc = "Show log" },
        { "<leader>dn", "<cmd>DapStepOver<CR>", desc = "Step over" },
        { "<leader>di", "<cmd>DapStepInto<CR>", desc = "Step into" },
        { "<leader>do", "<cmd>DapStepOut<CR>", desc = "Step out" },
      },
      config = function()
        require("orbit.modules.dap.runtime").setup(
          require("dap"),
          require("orbit.modules.dap.definitions").build(opts)
        )
      end,
    },
  }
  if opts.ui then
    specs[#specs + 1] = {
      "rcarriga/nvim-dap-ui",
      dependencies = { "Orbit-Lua/nvim-dap", "nvim-neotest/nvim-nio" },
      keys = {
        {
          "<leader>du",
          function()
            require("dapui").toggle()
          end,
          desc = "Toggle UI",
        },
        {
          "<leader>dr",
          function()
            require("dap").restart()
          end,
          desc = "Restart",
        },
        {
          "<leader>dw",
          function()
            require("dapui").float_element("watches", { enter = true })
          end,
          desc = "Watches",
        },
      },
      ---@param _ LazyPlugin
      ---@param ui_opts dapui.Config
      config = function(_, ui_opts)
        require("orbit.modules.dap.runtime").setup_ui(ui_opts)
      end,
    }
  end

  return specs
end

return M
