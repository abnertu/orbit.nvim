-- Register standard native LSP configs at the Lazy config boundary.
-- Once activated, server state requires a fresh Neovim process to change.
local M = {}

---@alias Orbit.LspActivation {already_started?: boolean, activated: string[], failures: table<string, string>}
local started = false

function M.client_capabilities()
  local overrides = {
    textDocument = { diagnostic = { dynamicRegistration = true } },
    window = { workDoneProgress = true },
  }
  local ok, blink = pcall(require, "blink.cmp")
  if ok and type(blink.get_lsp_capabilities) == "function" then
    return blink.get_lsp_capabilities(overrides, true)
  end

  return vim.tbl_deep_extend("force", vim.lsp.protocol.make_client_capabilities(), overrides)
end

local function set_diagnostics(opts)
  local severity = vim.diagnostic.severity
  vim.diagnostic.config({
    underline = opts.underline,
    update_in_insert = opts.update_in_insert,
    severity_sort = opts.severity_sort,
    virtual_text = opts.virtual_text and {
      spacing = 4,
      source = "if_many",
      prefix = "●",
      severity = { min = severity.WARN },
    } or false,
    signs = {
      text = {
        [severity.ERROR] = " ",
        [severity.WARN] = " ",
        [severity.HINT] = " ",
        [severity.INFO] = " ",
      },
    },
    float = { border = opts.float_border },
  })
end

-- Neovim drops an enabled config whose cmd executable is missing and writes only to lsp.log.
-- Mirror its start conditions, so each activated server warns once in a session.
---@param activated string[]
local function warn_missing_executables(activated)
  local warned = {}

  ---@param buffer integer
  local function inspect(buffer)
    local buftype = vim.bo[buffer].buftype
    local filetype = vim.bo[buffer].filetype
    if (buftype ~= "" and buftype ~= "help") or filetype == "" then
      return
    end

    for _, name in ipairs(activated) do
      if not warned[name] and vim.lsp.is_enabled(name) then
        -- A config that fails to resolve is Neovim's error to report, not this notice.
        local resolved, config = pcall(function()
          return vim.lsp.config[name]
        end)
        config = resolved and config or nil
        local cmd = config and config.cmd
        local filetypes = config and config.filetypes
        if
          (type(filetypes) ~= "table" or vim.tbl_contains(filetypes, filetype))
          and type(cmd) == "table"
          and type(cmd[1]) == "string"
          and vim.fn.executable(cmd[1]) == 0
        then
          warned[name] = true
          local reason = "executable %s is missing. Install it, or turn the server off."
          vim.notify(("orbit.nvim LSP %s: " .. reason):format(name, cmd[1]), vim.log.levels.WARN)
        end
      end
    end
  end

  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("OrbitLspMissingExecutable", { clear = true }),
    desc = "Warn once for an enabled language server without its executable",
    callback = function(event)
      inspect(event.buf)
    end,
  })

  -- The owner activates at VeryLazy, after the startup buffers have their filetype.
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buffer) then
      inspect(buffer)
    end
  end
end

---@param opts Orbit.LspOptions
---@return Orbit.LspActivation
function M.setup(opts)
  if started then
    return { already_started = true, activated = {}, failures = {} }
  end

  local capabilities = M.client_capabilities()
  local configs = require("orbit.modules.lsp.servers")
  local activated, failures = {}, {}
  set_diagnostics(opts.diagnostics)
  local names = vim.tbl_keys(opts.servers)
  table.sort(names)
  for _, name in ipairs(names) do
    if opts.servers[name] then
      local config = vim.tbl_deep_extend("force", {
        capabilities = vim.deepcopy(capabilities),
        on_init = function(client)
          if not opts.semantic_tokens then
            client.server_capabilities.semanticTokensProvider = nil
          end
        end,
      }, configs.get(name))
      local registered, failure = pcall(function()
        vim.lsp.config(name, config)
      end)
      if registered then
        activated[#activated + 1] = name
      else
        failures[name] = tostring(failure)
      end
    end
  end

  -- Each call starts every enabled server in the open buffers, so one call takes
  -- all names. It enables none when one config is invalid. Then each name goes
  -- alone, and the valid servers still start.
  if not pcall(vim.lsp.enable, activated) then
    activated = vim.tbl_filter(function(name)
      local enabled, reason = pcall(vim.lsp.enable, name)
      failures[name] = not enabled and tostring(reason) or nil
      return enabled
    end, activated)
  end

  for _, name in ipairs(names) do
    if failures[name] then
      vim.notify("orbit.nvim LSP " .. name .. ": " .. failures[name], vim.log.levels.WARN)
    end
  end

  warn_missing_executables(activated)
  started = true
  return { activated = activated, failures = failures }
end

return M
