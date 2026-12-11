local glyphs = require("orbit.modules.icons.glyphs")
local M = {}
---@type Orbit.DiagnosticsPluginsOptions?
local accepted

---@class Orbit.DiagnosticsPluginsOptions # Trouble and todo-comments integrations.
---@field enabled? boolean @default(true) @restart(true) # Contribute diagnostic plugin specifications.
---@field trouble? boolean @default(true) @restart(true) # Enable Trouble diagnostics views.
---@field todo? boolean @default(true) @restart(true) # Enable todo-comments integration.
---@field preview_border? 'rounded'|'single'|'double'|'solid'|'shadow'|'none' @default("rounded") @restart(true) # Diagnostic preview border.
---@field preview_width_percent? integer @default(30) @minimum(1) @maximum(100) @restart(true) # Diagnostic preview width percentage.
---@field preview_height_percent? integer @default(30) @minimum(1) @maximum(100) @restart(true) # Diagnostic preview height percentage.
---@field todo_icon? string @default(" ") @minLength(1) @restart(true) # WORKAROUND marker icon.

---@return Orbit.DiagnosticsPluginsOptions?
function M.capture()
  return accepted and vim.deepcopy(accepted) or nil
end

---@param snapshot Orbit.DiagnosticsPluginsOptions?
function M.restore(snapshot)
  accepted = snapshot and vim.deepcopy(snapshot) or nil
end

---@param opts? Orbit.DiagnosticsPluginsOptions
function M.setup(opts)
  opts = require("orbit.config").resolve_module("diagnostics_plugins", opts)
  accepted = vim.deepcopy(opts)
end

---Reopen the LSP view to avoid stale syntax highlighting.
function M.open_lsp_references()
  local trouble = require("trouble")
  -- Trouble accepts a mode filter without a source.
  ---@diagnostic disable-next-line: missing-fields
  trouble.close({ mode = "lsp" })
  trouble.open({
    mode = "lsp",
    auto_refresh = false,
    win = { position = "right" },
    focus = false,
  })
end

local function todo_picker(keywords)
  -- Snacks owns this picker as a separate feature.
  -- todo-comments registers this Snacks picker dynamically.
  local picker = require("snacks").picker
  ---@cast picker {todo_comments: fun(opts?: {keywords: string[]})}
  if keywords then
    picker.todo_comments({ keywords = keywords })
  else
    picker.todo_comments()
  end
end

---@return LazySpec
function M.spec()
  if not accepted or not accepted.enabled then
    return {}
  end

  local c = vim.deepcopy(accepted)
  ---@type LazySpec
  local specs = {}
  if c.trouble then
    specs[#specs + 1] = {
      "folke/trouble.nvim",
      cmd = "Trouble",
      event = "LspAttach",
      ---@type trouble.Config
      opts = {
        modes = {
          diagnostic_preview_float = {
            mode = "diagnostics",
            preview = {
              type = "float",
              relative = "editor",
              border = c.preview_border,
              title = " Preview ",
              title_pos = "center",
              wo = {
                winhighlight = "Normal:NormalFloat,NormalNC:NormalFloat,EndOfBuffer:NormalFloat",
              },
              position = { 0, -2 },
              size = {
                width = c.preview_width_percent / 100,
                height = c.preview_height_percent / 100,
              },
              zindex = 200,
            },
          },
        },
      },
      keys = {
        {
          "<leader>xx",
          "<cmd>Trouble diagnostic_preview_float toggle win.position=bottom<cr>",
          desc = "Diagnostics (Trouble)",
          icon = glyphs.workspace_diagnostics,
        },
        {
          "<leader>xX",
          "<cmd>Trouble diagnostic_preview_float toggle filter.buf=0 win.position=bottom<cr>",
          desc = "Buffer diagnostics (Trouble)",
          icon = glyphs.buffer_diagnostics,
        },
        {
          "<leader>cs",
          "<cmd>Trouble symbols toggle focus=false win.position=right<cr>",
          desc = "Symbols (Trouble)",
          icon = glyphs.symbols,
        },
        {
          "<leader>cl",
          M.open_lsp_references,
          desc = "LSP references (Trouble)",
          icon = glyphs.references,
        },
        {
          "<leader>xl",
          "<cmd>Trouble loclist toggle win.position=bottom<cr>",
          desc = "Location list (Trouble)",
          icon = glyphs.location_list,
        },
        {
          "<leader>xq",
          "<cmd>Trouble qflist toggle win.position=bottom<cr>",
          desc = "Quickfix list (Trouble)",
          icon = glyphs.quickfix,
        },
      },
    }
  end

  if c.todo then
    specs[#specs + 1] = {
      "folke/todo-comments.nvim",
      event = "User FilePost",
      dependencies = { "nvim-lua/plenary.nvim" },
      keys = {
        {
          "<leader>st",
          function()
            todo_picker()
          end,
          desc = "Todo",
          icon = glyphs.todo,
        },
        {
          "<leader>sT",
          function()
            todo_picker({ "TODO", "FIX", "FIXME", "WORKAROUND" })
          end,
          desc = "Todo/Fix/Fixme/Workaround",
          icon = glyphs.todo_all,
        },
      },
      ---@type TodoOptions
      opts = {
        keywords = {
          WORKAROUND = { icon = c.todo_icon, color = "warning" },
          -- The default TEST icon is U+23F2, which Nerd Fonts lack.
          TEST = { icon = "\u{f0c3} " },
        },
      },
      ---@param _ LazyPlugin
      ---@param opts TodoOptions
      config = function(_, opts)
        require("todo-comments").setup(opts)
      end,
    }
  end

  return specs
end

return M
