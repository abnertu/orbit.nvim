-- Exercise the actual Hangar + NUI floating interface on Linux and Windows.
-- A real upstream UI is rendered; the Neovim buffer/window APIs remain native.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: missing-parameter
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)

local lock = dofile(root .. "/tests/support/live_lock.lua")
local dependencies = {
  { name = "hangar.nvim", repository = "Orbit-Lua/hangar.nvim" },
  { name = "nui.nvim", repository = "MunifTanjim/nui.nvim" },
}
local base = vim.fn.tempname() .. " orbit live Hangar UI with spaces"
local original_columns, original_lines = vim.o.columns, vim.o.lines

local function hangar_body()
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if
      vim.api.nvim_buf_is_loaded(buffer)
      and vim.api.nvim_get_option_value("filetype", { buf = buffer }) == "Hangar"
      and vim.fn.bufwinid(buffer) ~= -1
    then
      return buffer, vim.fn.bufwinid(buffer)
    end
  end
end

local function lines(buffer)
  return table.concat(vim.api.nvim_buf_get_lines(buffer, 0, -1, false), "\n")
end

local function key(buffer, value)
  local mapping = vim.api.nvim_buf_call(buffer, function()
    return vim.fn.maparg(value, "n", false, true)
  end)
  assert(type(mapping.callback) == "function", "real NUI Hangar key is unbound: " .. value)
  mapping.callback()
end

local ok, err = xpcall(function()
  assert(vim.fn.mkdir(base, "p") == 1)
  for _, dependency in ipairs(dependencies) do
    local dir = vim.fs.joinpath(base, dependency.name)
    lock.checkout(dependency.name, dependency.repository, dir)
    vim.opt.rtp:prepend(dir)
  end

  vim.o.columns = 165
  vim.o.lines = 52
  local source = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_current_buf(source)
  vim.api.nvim_buf_set_name(source, vim.fn.tempname() .. ".lua")
  vim.api.nvim_set_option_value("filetype", "lua", { buf = source })
  vim.api.nvim_buf_set_lines(source, 0, -1, false, { "local answer = 42" })

  local state_path = vim.fs.joinpath(base, "state", "tools.json")
  local orbit = require("orbit")
  orbit.setup({ modules = { mason = { hangar = { state_file = state_path } } } })
  assert(
    package.loaded.hangar == nil and package.loaded["nui.popup"] == nil,
    "root setup must not eagerly import upstream UI"
  )
  require("orbit.modules.mason").spec()[3].config()
  assert(package.loaded.hangar ~= nil)
  assert(
    package.loaded["nui.popup"] == nil,
    "Hangar state setup must not open or import its NUI view"
  )
  print("PASS real Hangar and NUI stay lazy until opening their UI")

  vim.cmd("Hangar")
  local buffer, win = hangar_body()
  assert(
    buffer and win and vim.api.nvim_win_is_valid(win),
    "real :Hangar did not mount its NUI floating window"
  )
  assert(vim.api.nvim_get_current_win() == win, "real Hangar did not focus its body window")
  assert(
    lines(buffer):find("lua_ls", 1, true),
    "Hangar did not render Lua language server state: " .. lines(buffer):sub(1, 1300)
  )
  local view_group = "HangarView" .. buffer
  assert(#vim.api.nvim_get_autocmds({ group = view_group }) > 0)
  assert(
    vim.fn.filereadable(state_path) == 0,
    "opening Hangar's read-only view unexpectedly wrote persistent state"
  )
  print("PASS real :Hangar renders language tools and installs UI observers")

  -- Exercise the same global Orbit window bindings as a normal session.
  -- Hangar's local bindings must select its floating panes instead.
  local function input(value)
    vim.api.nvim_feedkeys(vim.keycode(value), "xt", false)
  end
  input("<C-l>")
  assert(vim.bo.filetype == "HangarDetails", "Orbit right-window key missed Hangar details")
  input("<C-h>")
  assert(vim.api.nvim_get_current_win() == win, "Orbit left-window key missed Hangar list")
  local header
  for _, candidate in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[candidate].filetype == "HangarNavigation" then
      header = vim.api.nvim_buf_get_lines(candidate, 0, -1, false)
    end
  end

  assert(header and header[2]:match("^%s*$") and header[4]:match("^%s*$"))
  assert(header[3]:find("Buffer", 1, true) and header[5]:find("Tool", 1, true))
  print("PASS real Orbit keys navigate floating Hangar panes with separated headers")

  vim.cmd("Hangar")
  local again_buf, again_win = hangar_body()
  assert(
    again_buf == buffer and again_win == win,
    "reopening Hangar must focus, not duplicate its floating view"
  )
  -- The initial view is scoped to the Lua buffer, so no Python adapter
  -- belongs there. Switch to all-tool scope before testing DAP navigation.
  key(buffer, "s")
  key(buffer, "<Tab>")
  assert(
    lines(buffer):find("python", 1, true),
    "all-tool NUI category switch did not render Python debug adapter"
  )
  key(buffer, "<S-Tab>")
  assert(
    lines(buffer):find("lua_ls", 1, true),
    "reverse NUI category switch did not return to Lua LSP"
  )
  print("PASS real Hangar view reuse and bidirectional category mappings")

  key(buffer, "q")
  assert(
    not vim.api.nvim_win_is_valid(win),
    "real Hangar close mapping left a floating body window"
  )
  local group_left = pcall(vim.api.nvim_get_autocmds, { group = view_group })
  assert(not group_left, "real Hangar close leaked its view autocmd group")
  require("hangar").close()
  assert(
    vim.fn.filereadable(state_path) == 0,
    "opening and closing the UI must not persist implicit tool choices"
  )
  print("PASS real Hangar close removes windows and owned observers")

  vim.cmd("Hangar")
  local reopened, second = hangar_body()
  assert(reopened and second and vim.api.nvim_win_is_valid(second))
  require("hangar").close()
  assert(not vim.api.nvim_win_is_valid(second))
  print("PASS real Hangar view can be reopened safely after cleanup")
end, debug.traceback)

vim.o.columns, vim.o.lines = original_columns, original_lines
vim.fn.delete(base, "rf")
assert(ok, tostring(err))
print("Pinned real Hangar/NUI lifecycle integration passed.")
