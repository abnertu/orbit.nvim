local M = {}

---@alias Orbit.EditorOptionValue string|number|boolean
---@alias Orbit.EditorOptionSnapshot {global: Orbit.EditorOptionValue, buffers: table<integer, Orbit.EditorOptionValue>, windows: table<integer, Orbit.EditorOptionValue>}
---@alias Orbit.EditorSnapshot table<string, Orbit.EditorOptionSnapshot>

---@class Orbit.EditorOptions # Core editor options applied on startup.
---@field autoread? boolean @default(true) # Detect changes made to files outside Neovim.
---@field clipboard? string @default("unnamedplus") # Use the system clipboard as unnamed register.
---@field cursorline? boolean @default(true) # Enable highlighting selected by cursorlineopt.
---@field cursorlineopt? 'line'|'screenline'|'number'|'both' @default("number") # Highlight the cursor line number.
---@field enabled? boolean @default(true) # Apply configured editor options.
---@field expandtab? boolean @default(true) # Insert spaces instead of tab characters.
---@field fileformats? string @default("unix,dos") # Accept Unix and DOS file endings.
---@field laststatus? integer @default(3) @minimum(0) @maximum(3) # Use one global status line.
---@field mouse? ''|'a'|'n'|'v' @default("a") # Enable mouse input across modes.
---@field number? boolean @default(true) # Show absolute line numbers.
---@field numberwidth? integer @default(2) @minimum(1) @maximum(20) # Set minimum line number width.
---@field relativenumber? boolean @default(true) # Show relative line numbers.
---@field ruler? boolean @default(false) # Show the cursor position in the command line.
---@field shiftwidth? integer @default(2) @minimum(0) @maximum(16) # Number of spaces used for indentation.
---@field showmode? boolean @default(false) # Show the mode in the command line.
---@field signcolumn? 'yes'|'no'|'auto' @default("yes") # Keep the sign column visible.
---@field smartindent? boolean @default(true) # Enable automatic indentation.
---@field splitkeep? 'screen'|'cursor'|'topline' @default("screen") # Preserve screen text while splitting.
---@field tabstop? integer @default(2) @minimum(1) @maximum(16) # Display width of a tab character.
---@field undofile? boolean @default(true) # Persist undo history between sessions.

local options = {
  "number",
  "relativenumber",
  "expandtab",
  "shiftwidth",
  "tabstop",
  "autoread",
  "clipboard",
  "cursorline",
  "cursorlineopt",
  "fileformats",
  "laststatus",
  "mouse",
  "numberwidth",
  "ruler",
  "showmode",
  "signcolumn",
  "smartindent",
  "splitkeep",
  "undofile",
}

-- Include unloaded buffers: Neovim gives the startup file to buffer 1 before
-- init runs and loads it later, without copying the global values again.
local function normal_buffer(buffer)
  return vim.api.nvim_buf_is_valid(buffer) and vim.bo[buffer].buftype == ""
end

local function normal_window(window)
  if not vim.api.nvim_win_is_valid(window) then
    return false
  end

  local buffer = vim.api.nvim_win_get_buf(window)
  return normal_buffer(buffer) and vim.api.nvim_win_get_config(window).relative == ""
end

-- Global defaults do not update an existing buffer or window's local option.
local function apply_option(name, value)
  vim.api.nvim_set_option_value(name, value, { scope = "global" })

  local scope = vim.api.nvim_get_option_info2(name, {}).scope
  if scope == "buf" then
    for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
      if normal_buffer(buffer) then
        vim.api.nvim_set_option_value(name, value, { buf = buffer })
      end
    end
  elseif scope == "win" then
    for _, window in ipairs(vim.api.nvim_list_wins()) do
      if normal_window(window) then
        vim.api.nvim_set_option_value(name, value, { win = window })
      end
    end
  end
end

-- nvim_create_buf buffers take the global 'fileformat', while :enew takes the
-- first 'fileformats' entry. Keep the two equal. Loaded buffers keep their own
-- value, because it decides the line endings that a write produces.
---@param fileformats string
local function apply_fileformat(fileformats)
  local first = vim.split(fileformats, ",", { plain = true })[1]
  if first and first ~= "" then
    vim.api.nvim_set_option_value("fileformat", first, { scope = "global" })
  end
end

---Capture the actual values, including existing local overrides.
---@return Orbit.EditorSnapshot
function M.capture()
  local snapshot = {}
  for _, name in ipairs(options) do
    local previous = {
      global = vim.api.nvim_get_option_value(name, { scope = "global" }),
      buffers = {},
      windows = {},
    }
    local scope = vim.api.nvim_get_option_info2(name, {}).scope
    if scope == "buf" then
      for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
        if normal_buffer(buffer) then
          previous.buffers[buffer] = vim.api.nvim_get_option_value(name, { buf = buffer })
        end
      end
    elseif scope == "win" then
      for _, window in ipairs(vim.api.nvim_list_wins()) do
        if normal_window(window) then
          previous.windows[window] = vim.api.nvim_get_option_value(name, { win = window })
        end
      end
    end

    snapshot[name] = previous
  end

  -- Setup changes only the global 'fileformat'.
  snapshot.fileformat = {
    global = vim.api.nvim_get_option_value("fileformat", { scope = "global" }),
    buffers = {},
    windows = {},
  }
  return snapshot
end

---Restore global defaults first, then each captured local override.
---@param snapshot Orbit.EditorSnapshot
function M.restore(snapshot)
  for _, name in ipairs(options) do
    local previous = assert(snapshot[name], "missing editor option snapshot: " .. name)
    vim.api.nvim_set_option_value(name, previous.global, { scope = "global" })
    for buffer, value in pairs(previous.buffers) do
      if normal_buffer(buffer) then
        vim.api.nvim_set_option_value(name, value, { buf = buffer })
      end
    end

    for window, value in pairs(previous.windows) do
      if normal_window(window) then
        vim.api.nvim_set_option_value(name, value, { win = window })
      end
    end
  end

  local fileformat = assert(snapshot.fileformat, "missing editor option snapshot: fileformat")
  vim.api.nvim_set_option_value("fileformat", fileformat.global, { scope = "global" })
end

---@param opts? Orbit.EditorOptions
---@param previous? Orbit.EditorOptions
function M.setup(opts, previous)
  opts = require("orbit.config").resolve_module("editor", opts)
  if not opts.enabled then
    return
  end

  for _, name in ipairs(options) do
    -- After the first application, update only fields that changed.
    if not previous or not previous.enabled or previous[name] ~= opts[name] then
      apply_option(name, opts[name])
      if name == "fileformats" then
        apply_fileformat(opts[name])
      end
    end
  end
end

return M
