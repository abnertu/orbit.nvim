local M = {}

---@alias Orbit.TablineSnapshot {owned: boolean, original?: {tabline: string, showtabline: integer}, current: {tabline: string, showtabline: integer}}
local owned = false
---@type {tabline: string, showtabline: integer}?
local original
local group_name = "OrbitTabline"
local expression = "%!v:lua.require'orbit.modules.tabline.render'.render()"

---@class Orbit.TablineOptions # Orbit buffer and tab line.
---@field enabled? boolean @default(true) # Draw the Orbit tab line.

local function options()
  return { tabline = vim.go.tabline, showtabline = vim.go.showtabline }
end

local function refresh_visibility()
  if owned and vim.go.tabline == expression then
    local show = require("orbit.modules.tabline.render").has_entries() and 2 or 0
    if vim.go.showtabline ~= show then
      -- With 'splitkeep' "screen", the row that the tab line takes scrolls the
      -- windows down by one line. Keep the cursor rows for this change only,
      -- and fire no OptionSet event for an option that the user did not set.
      local splitkeep = vim.go.splitkeep
      vim.cmd("noautocmd set splitkeep=cursor")
      vim.go.showtabline = show
      vim.cmd("noautocmd set splitkeep=" .. splitkeep)
    end
  end
end

local function sync(active)
  pcall(vim.api.nvim_del_augroup_by_name, group_name)
  local buffers = require("orbit.buffers")
  if not active then
    buffers.detach("tabline")
    return
  end

  buffers.attach("tabline")
  local group = vim.api.nvim_create_augroup(group_name, { clear = true })
  local events = { "BufAdd", "BufDelete", "BufEnter", "BufFilePost", "BufWipeout", "TabEnter" }
  local function update()
    vim.schedule(refresh_visibility)
  end
  vim.api.nvim_create_autocmd(events, {
    group = group,
    callback = update,
    desc = "Update visibility when the tab's buffer entries change",
  })
  -- Neovim 0.13 replaced BufModifiedSet with OptionSet for 'modified'.
  local modified = vim.fn.exists("##BufModifiedSet") == 1
      and { event = "BufModifiedSet", pattern = "*" }
    or { event = "OptionSet", pattern = "modified" }
  vim.api.nvim_create_autocmd(modified.event, {
    group = group,
    pattern = modified.pattern,
    callback = update,
    desc = "Update visibility when an unnamed buffer gains or loses edits",
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      require("orbit.modules.tabline.render").define_highlights()
    end,
    desc = "Restore Orbit tab line highlight links",
  })
end

---@return Orbit.TablineSnapshot
function M.capture()
  return { owned = owned, original = original and vim.deepcopy(original), current = options() }
end

---@param snapshot Orbit.TablineSnapshot
function M.restore(snapshot)
  owned, original = snapshot.owned, snapshot.original and vim.deepcopy(snapshot.original)
  vim.go.tabline, vim.go.showtabline = snapshot.current.tabline, snapshot.current.showtabline
  sync(owned)
end

---@param opts? Orbit.TablineOptions
function M.setup(opts)
  opts = require("orbit.config").resolve_module("tabline", opts)
  if opts.enabled then
    if not owned then
      original, owned = options(), true
    end

    vim.go.tabline = expression
  elseif owned then
    -- Keep a tab line the user set after Orbit took ownership.
    if vim.go.tabline == expression then
      local saved = assert(original)
      vim.go.tabline, vim.go.showtabline = saved.tabline, saved.showtabline
    end

    owned, original = false, nil
  end

  sync(owned)
  refresh_visibility()
end

return M
