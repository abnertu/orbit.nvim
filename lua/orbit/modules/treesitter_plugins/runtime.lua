-- Start parser highlighting in normal buffers without breaking unparsed files.
local M = {}
local group
local pending = {}
local hinted = false

---Name the install command once, for a parser that it installs and Neovim lacks.
---@param filetype string
---@param options Orbit.TreesitterPluginsOptions?
local function hint(filetype, options)
  if hinted or not options or not options.install_hint or not options.install_all then
    return
  end

  local language = vim.treesitter.language.get_lang(filetype)
  if not language or not require("orbit.modules.mason.registry").parser[language] then
    return
  end

  -- add() raises for a parser file that does not load. That parser is not absent.
  local loads, present = pcall(vim.treesitter.language.add, language)
  if not loads or present then
    return
  end

  hinted = true
  local message = "The %s parser is not installed. Run :TSInstallAll to install all parsers."
  -- A file argument opens before the notifier can draw.
  vim.schedule(function()
    vim.notify(message:format(language), vim.log.levels.INFO, { title = "orbit.nvim Tree-sitter" })
  end)
end

local function start(buffer)
  if
    not vim.api.nvim_buf_is_valid(buffer)
    or vim.api.nvim_get_option_value("buftype", { buf = buffer }) ~= ""
  then
    pending[buffer] = nil
    return
  end

  local filetype = vim.api.nvim_get_option_value("filetype", { buf = buffer })
  if filetype == "" or filetype == "bigfile" then
    pending[buffer] = nil
    return
  end

  local ok = pcall(vim.treesitter.start, buffer)
  pending[buffer] = not ok or nil
  local options = require("orbit.modules.treesitter_plugins").current_options()
  if not ok then
    hint(filetype, options)
  end

  if options and options.sql_syntax_fallback then
    local syntax = require("orbit.modules.treesitter_plugins.sql_syntax")
    local current_filetype = vim.api.nvim_get_option_value("filetype", { buf = buffer })
    if syntax.apply(buffer, options) then
      vim.schedule(function()
        if
          vim.api.nvim_buf_is_valid(buffer)
          and vim.api.nvim_get_option_value("filetype", { buf = buffer }) == current_filetype
        then
          syntax.apply(buffer, options)
        end
      end)
    end
  end
end

function M.setup()
  if group then
    return
  end

  local options = require("orbit.modules.treesitter_plugins").current_options()
  if options then
    require("orbit.modules.treesitter_plugins.predicates").setup(options)
  end

  group = vim.api.nvim_create_augroup("OrbitTreesitterStart", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(event)
      start(event.buf)
    end,
    desc = "Start Tree-sitter for normal filetype buffers",
  })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function(event)
      if pending[event.buf] then
        start(event.buf)
      end
    end,
    desc = "Retry Tree-sitter after a parser becomes available",
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(event)
      pending[event.buf] = nil
    end,
    desc = "Discard Tree-sitter retry state for wiped buffers",
  })
end

return M
