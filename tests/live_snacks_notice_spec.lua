-- Verify that the pinned Snacks notifier shows all the text of a long notice.
-- This test intentionally uses network and runs outside hermetic suites.
---@diagnostic disable: need-check-nil
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local lock = dofile(root .. "/tests/support/live_lock.lua")
local directory = vim.fn.tempname() .. " live Snacks notice"
-- Messages printed while floats are open can abort headless Neovim.
-- Keep the result and print it after the float has closed.
local result

local ok, err = xpcall(function()
  lock.checkout("snacks.nvim", "folke/snacks.nvim", directory)
  vim.opt.rtp:prepend(directory)
  vim.o.columns = 100

  -- Headless Neovim 0.12 can abort in au_cleanup when a tab line is shown
  -- while Snacks opens floating windows. The tab line has its own tests.
  require("orbit").setup({ modules = { tabline = { enabled = false } } })
  local spec = require("orbit.modules.snacks").spec()[1]
  spec.config(spec, spec.opts)

  -- The notifier limits the width to 0.4 of the columns: 40 cells here.
  local message = "orbit.modules.editor.relativenumber: expected boolean values"
  assert(vim.api.nvim_strwidth(message) == 60)
  Snacks.notify(message)
  local window
  assert(
    vim.wait(5000, function()
      for _, candidate in ipairs(vim.api.nvim_list_wins()) do
        local buffer = vim.api.nvim_win_get_buf(candidate)
        local text = table.concat(vim.api.nvim_buf_get_lines(buffer, 0, -1, false), "\n")
        if
          vim.api.nvim_win_get_config(candidate).relative ~= "" and text:find(message, 1, true)
        then
          window = candidate
          return true
        end
      end
      return false
    end, 20),
    "the notice was not displayed"
  )
  local height = vim.api.nvim_win_get_height(window)
  local text_height = vim.api.nvim_win_text_height(window, {}).all
  Snacks.notifier.hide()
  vim.wait(100)
  assert(height >= 2, "notice height " .. height .. " cuts a 60-cell message")
  assert(
    text_height <= height,
    ("notice text needs %d rows, window has %d"):format(text_height, height)
  )
  result = "PASS real Snacks notifier shows all the text of a long notice"
end, debug.traceback)

vim.fn.delete(directory, "rf")
if result then
  print(result)
end
assert(ok, tostring(err))
