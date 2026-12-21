-- One formatting operation per buffer; asynchronous completion owns cleanup.
local glyphs = require("orbit.modules.icons.glyphs")
local M = {}
local pending = {}

-- Conform's asynchronous LSP path reports a `null` formatting reply with this
-- message (conform/lsp_format.lua). The LSP specification allows `null` for
-- "no edits", and Conform's synchronous path already treats it that way.
local null_lsp_result = "No result returned from LSP formatter"
local done_icon = "\u{f00c}"

---@alias Orbit.FormatterLspOrder 'none'|'only'|'first'|'last'

---@class Orbit.FormatterPlan
---@field names string[] CLI formatters Conform runs for the buffer.
---@field lsp_order Orbit.FormatterLspOrder When the LSP formatter runs.
---@field clients string[] LSP clients that can format the buffer.

function M.is_formatting(buf)
  return pending[buf] ~= nil
end

---@param buf integer
---@return Orbit.FormatterPlan
local function plan(buf)
  local conform = require("conform")
  local result = { names = {}, lsp_order = "none", clients = {} }
  if type(conform.list_formatters_to_run) ~= "function" then
    return result
  end

  local ok, formatters, lsp = pcall(conform.list_formatters_to_run, buf)
  if not ok then
    return result
  end
  for _, formatter in ipairs(formatters or {}) do
    result.names[#result.names + 1] = formatter.name
  end
  if not lsp then
    return result
  end

  local clients = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/formatting" })
  for _, client in ipairs(clients) do
    result.clients[#result.clients + 1] = client.name
  end
  if #result.names == 0 then
    result.lsp_order = "only"
    return result
  end

  local by_ft = conform.formatters_by_ft and conform.formatters_by_ft[vim.bo[buf].filetype]
  if type(by_ft) == "function" then
    local resolved, value = pcall(by_ft, buf)
    by_ft = resolved and value or nil
  end
  local mode = type(by_ft) == "table" and by_ft.lsp_format
    or (conform.default_format_opts or {}).lsp_format
  result.lsp_order = mode == "first" and "first" or "last"
  return result
end

---@param p Orbit.FormatterPlan
---@return string
local function label(p)
  local names = vim.list_extend(vim.list_slice(p.names), p.clients)
  return table.concat(names, ", ")
end

-- Report through the route that the messages module styles like LSP progress.
-- `keep` holds a running report on screen until its operation completes.
---@param message string
---@param icon string
---@param client string
---@param keep? fun(): boolean
local function progress(message, icon, client, keep)
  vim.notify(message, vim.log.levels.INFO, {
    orbit_formatter = true,
    orbit_formatter_icon = icon,
    orbit_formatter_client = client,
    keep = keep,
  })
end

---@param buf? integer
---@return boolean
function M.format(buf)
  buf = buf and buf ~= 0 and buf or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end

  if pending[buf] then
    vim.notify("This buffer is already being formatted", vim.log.levels.WARN)
    return false
  end

  local cleanup
  local autocmd = vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      if cleanup then
        cleanup()
      end
    end,
  })
  pending[buf] = autocmd

  cleanup = function()
    if pending[buf] ~= autocmd then
      return
    end

    pending[buf] = nil
    pcall(vim.api.nvim_del_autocmd, autocmd)
  end

  local finished = false
  local p ---@type Orbit.FormatterPlan

  ---@param failure? string
  ---@param did_edit? boolean
  local function finish(failure, did_edit)
    if pending[buf] ~= autocmd then
      return
    end

    finished = true
    cleanup()
    if failure then
      vim.notify("Formatting failed: " .. tostring(failure), vim.log.levels.ERROR)
    elseif p then
      progress(did_edit and "Formatted" or "Already formatted", done_icon, label(p))
    end
  end

  ---@param failure? string
  ---@param did_edit? boolean
  local function complete(failure, did_edit)
    if failure ~= null_lsp_result or not p then
      return finish(failure, did_edit)
    end

    -- The LSP formatter returned no edits. With `lsp_format = "first"`,
    -- Conform stops before its CLI formatters, so run them now.
    if p.lsp_order ~= "first" or pending[buf] ~= autocmd then
      return finish(nil, did_edit)
    end
    local ok, started = pcall(require("conform").format, {
      async = true,
      bufnr = buf,
      quiet = true,
      formatters = p.names,
      lsp_format = "never",
    }, finish)
    if not ok then
      finish(tostring(started))
    elseif started == false then
      finish(nil, did_edit)
    end
  end

  local ok, started = pcall(function()
    p = plan(buf)
    return require("conform").format({
      async = true,
      bufnr = buf,
      quiet = true,
    }, complete)
  end)
  if not ok then
    cleanup()
    vim.notify("Formatting failed: " .. tostring(started), vim.log.levels.ERROR)
    return false
  end

  -- Conform returns false (and may call back synchronously) when no formatter
  -- is available. Do not report that a formatting request was accepted.
  if started == false then
    cleanup()
    return false
  end

  if not finished then
    progress("Formatting", glyphs.format, label(p), function()
      return pending[buf] == autocmd
    end)
  end
  return true
end

return M
