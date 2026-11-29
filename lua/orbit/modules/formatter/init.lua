local glyphs = require("orbit.modules.icons.glyphs")
local M = {}
---@type Orbit.FormatterOptions?
local accepted

---@class Orbit.FormatterOptions # Conform formatting integration.
---@field enabled? boolean @default(true) @restart(true) # Enable Conform formatting.
---@field key? string @default("<leader>cf") @minLength(1) @restart(true) # Manual format mapping.
---@field format_on_save? boolean @default(false) @restart(true) # Format automatically when writing.
---@field timeout_ms? integer @default(5000) @minimum(100) @maximum(60000) @restart(true) # Formatter timeout in milliseconds.
---@field lsp_format? 'fallback'|'never'|'first'|'last' @default("fallback") @restart(true) # LSP formatting fallback strategy.

---@return Orbit.FormatterOptions?
function M.capture()
  return accepted and vim.deepcopy(accepted) or nil
end

---@param snapshot Orbit.FormatterOptions?
function M.restore(snapshot)
  accepted = snapshot and vim.deepcopy(snapshot) or nil
end

---@param opts? Orbit.FormatterOptions
function M.setup(opts)
  accepted = require("orbit.config").resolve_module("formatter", opts)
end

---@return table<string, conform.FiletypeFormatter>
local function default_filetypes()
  return {
    lua = { "stylua", lsp_format = "first" },
    python = { "ruff_fix", "ruff_organize_imports", "ruff_format" },
    sh = { "shfmt" },
    css = { "prettier" },
    html = { "prettier" },
    typescript = { "prettier", "eslint_d" },
    javascript = { "prettier", "eslint_d" },
    typescriptreact = { "prettier", "eslint_d" },
    javascriptreact = { "prettier", "eslint_d" },
    jsx = { "prettier", "eslint_d" },
    json = { "prettier" },
    jsonc = { "prettier" },
    toml = { "tombi" },
    prisma = { "prisma_fmt" },
    cs = { "csharpier" },
    markdown = { "markdownlint-cli2", "markdown-toc" },
    ["markdown.mdx"] = { "markdownlint-cli2", "markdown-toc" },
    yaml = { "yamlfmt" },
    sql = { "sqlfluff" },
    mysql = { "sqlfluff" },
    plsql = { "sqlfluff" },
  }
end

---@return LazySpec
function M.spec()
  if not accepted or not accepted.enabled then
    return {}
  end

  local c = vim.deepcopy(accepted)
  return {
    {
      "stevearc/conform.nvim",
      event = { "BufWritePost", "BufReadPost", "InsertLeave" },
      keys = {
        {
          c.key,
          function()
            require("orbit.modules.formatter.runtime").format()
          end,
          desc = "Format",
          icon = glyphs.format,
          mode = { "n", "x" },
        },
      },
      ---@type conform.setupOpts
      opts = {
        default_format_opts = {
          timeout_ms = c.timeout_ms,
          quiet = false,
          lsp_format = c.lsp_format,
        },
        formatters_by_ft = default_filetypes(),
        formatters = {
          sqlfluff = {
            command = "sqlfluff",
            env = { PYTHONUTF8 = "1" },
            stdin = true,
            require_cwd = true,
            args = function(_, ctx)
              return require("orbit.sqlfluff").format_args(ctx.filename)
            end,
            cwd = function(_, ctx)
              return require("orbit.sqlfluff").cwd(ctx.filename)
            end,
          },
        },
        -- Conform accepts a boolean to disable its format-on-save hooks.
        ---@diagnostic disable-next-line: assign-type-mismatch
        format_on_save = c.format_on_save and {
          timeout_ms = c.timeout_ms,
        } or false,
      },
      ---@param _ LazyPlugin
      ---@param opts conform.setupOpts
      config = function(_, opts)
        require("conform").setup(opts)
      end,
    },
  }
end

return M
