local M = {}
local configured
local pending_restart = {}
local minimum = "0.12"

local function read_manifest()
  local files = vim.api.nvim_get_runtime_file("lua/orbit/modules/manifest.json", false)
  local path = assert(files[1], "orbit.nvim: module manifest is missing")
  return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
end

---Return why this Neovim cannot run Orbit, or nil when it can.
---@return string?
function M.unsupported()
  if vim.fn.has("nvim-" .. minimum) == 1 then
    return nil
  end

  local version = vim.version()
  return string.format(
    "orbit.nvim: Neovim %s or newer is required. This is Neovim %d.%d.%d.",
    minimum,
    version.major,
    version.minor,
    version.patch
  )
end

---Configure modules as one transaction. Failed activation restores affected module state.
---@param opts? Orbit.Config
function M.setup(opts)
  local unsupported = M.unsupported()
  if unsupported then
    error(unsupported, 0)
  end

  local requested = require("orbit.config").resolve(opts)
  local config, deferred = require("orbit.config").defer_restart(configured, requested)
  local manifest = read_manifest()
  local prepared = {}
  local seen = {}

  -- Load and capture all modules before the first runtime modification.
  for _, name in ipairs(manifest.order) do
    assert(not seen[name], "duplicate orbit module: " .. name)
    seen[name] = true

    local options = assert(config.modules[name], "missing module options: " .. name)
    local module = require("orbit.modules." .. name)
    assert(type(module.capture) == "function", "missing capture contract: " .. name)
    assert(type(module.restore) == "function", "missing restore contract: " .. name)

    -- Unchanged options must not reset buffer/window-local user overrides.
    local before = configured and configured.modules[name]
    if not before or not vim.deep_equal(before, options) then
      prepared[#prepared + 1] = {
        name = name,
        module = module,
        options = options,
        previous_config = before,
        previous = module.capture(options),
      }
    end
  end

  for index, item in ipairs(prepared) do
    -- Catch without a traceback handler: the error stays one line with its position.
    local applied, apply_error = pcall(item.module.setup, item.options, item.previous_config)

    if not applied then
      local rollback_errors = {}
      for undo = index, 1, -1 do
        local previous = prepared[undo]
        local restored, restore_error = pcall(previous.module.restore, previous.previous)
        if not restored then
          rollback_errors[#rollback_errors + 1] = previous.name .. ": " .. tostring(restore_error)
        end
      end

      local message = "orbit.setup: " .. item.name .. ": " .. tostring(apply_error)
      if #rollback_errors > 0 then
        message = message
          .. "; rollback failed ("
          .. table.concat(rollback_errors, "; ")
          .. "); restart required"
      end

      error(message, 0)
    end
  end

  configured = vim.deepcopy(config)
  pending_restart = deferred
end

---Load, validate and apply saved JSON settings on explicit request.
---A failed read or activation does not replace the accepted configuration.
---@param path? string
---@return boolean, string?
function M.setup_from_file(path)
  local unsupported = M.unsupported()
  if unsupported then
    return false, unsupported
  end

  local settings = require("orbit.settings")
  local options, err, source = settings.read(path)
  if not options then
    return false, err
  end

  -- Keep the selected file as the command target across reloads. A path
  -- explicitly declared inside that file has higher precedence.
  local modules = source and source.modules
  local command_values = modules and modules.commands
  if not command_values or command_values.path == nil then
    options.modules.commands.path = settings.path(path)
  end

  local ok, failure = pcall(M.setup, options)
  if not ok then
    return false, tostring(failure)
  end

  return true
end

---Explicitly reload saved settings using transactional setup.
---Unchanged module settings do not reset current local editor overrides.
---@param path? string
---@return boolean, string?
function M.reload_from_file(path)
  return M.setup_from_file(path)
end

---Start observing only the selected settings file on buffer writes.
---@param path? string
---@return string
function M.watch_settings(path)
  return require("orbit.settings").watch(path)
end

---Remove the settings observer without modifying saved settings.
function M.unwatch_settings()
  require("orbit.settings").unwatch()
end

---@return Orbit.Config?
function M.get_config()
  return configured and vim.deepcopy(configured) or nil
end

---Return requested restart-only values not yet applied to the current process.
---@return table<string, any>
function M.get_pending_restart()
  return vim.deepcopy(pending_restart)
end

return M
