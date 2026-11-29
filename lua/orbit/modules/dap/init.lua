local glyphs = require("orbit.modules.icons.glyphs")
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
        {
          "<leader>dt",
          "<cmd>DapToggleBreakpoint<CR>",
          desc = "Toggle breakpoint",
          icon = glyphs.breakpoint,
        },
        { "<leader>ds", "<cmd>DapNew<CR>", desc = "New session", icon = glyphs.debug_start },
        {
          "<leader>dp",
          function()
            require("dap").repl.toggle()
          end,
          desc = "Toggle REPL",
          icon = glyphs.debug_console,
        },
        {
          "<leader>dq",
          function()
            require("dap").terminate()
          end,
          desc = "Terminate session",
          icon = glyphs.debug_stop,
        },
        {
          "<leader>dg",
          function()
            require("dap").run_to_cursor()
          end,
          desc = "Run to cursor",
          icon = glyphs.run_to_cursor,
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
          icon = glyphs.breakpoint_condition,
        },
        { "<leader>dc", "<cmd>DapContinue<CR>", desc = "Continue", icon = glyphs.debug_continue },
        { "<leader>dl", "<cmd>DapShowLog<CR>", desc = "Show log", icon = glyphs.log },
        { "<leader>dn", "<cmd>DapStepOver<CR>", desc = "Step over", icon = glyphs.step_over },
        { "<leader>di", "<cmd>DapStepInto<CR>", desc = "Step into", icon = glyphs.step_into },
        { "<leader>do", "<cmd>DapStepOut<CR>", desc = "Step out", icon = glyphs.step_out },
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
          icon = glyphs.debug_ui,
        },
        {
          "<leader>dr",
          function()
            require("dap").restart()
          end,
          desc = "Restart",
          icon = glyphs.debug_restart,
        },
        {
          "<leader>dw",
          function()
            -- Without dimensions, DAP UI sizes the floating window to the buffer.
            ---@diagnostic disable-next-line: missing-fields
            require("dapui").float_element("watches", { enter = true })
          end,
          desc = "Watches",
          icon = glyphs.watch,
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
