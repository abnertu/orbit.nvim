-- Verify that the pinned Snacks notifier shows all the text of a long notice
-- and breaks its lines between words.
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

  ---Show a notice and read its rows from the screen.
  ---@param message string
  ---@param needle string Text that only this notice holds.
  ---@return string[] rows
  local function shown(message, needle)
    Snacks.notify(message)
    local window
    assert(
      vim.wait(5000, function()
        for _, candidate in ipairs(vim.api.nvim_list_wins()) do
          local buffer = vim.api.nvim_win_get_buf(candidate)
          local text = table.concat(vim.api.nvim_buf_get_lines(buffer, 0, -1, false), "\n")
          if
            vim.api.nvim_win_get_config(candidate).relative ~= "" and text:find(needle, 1, true)
          then
            window = candidate
            return true
          end
        end

        return false
      end, 20),
      "the notice was not displayed"
    )
    vim.cmd.redraw()
    local position = vim.fn.win_screenpos(window)
    local rows = {}
    -- The window position includes the border.
    for row = 1, vim.api.nvim_win_get_height(window) do
      local cells = {}
      for column = 1, vim.api.nvim_win_get_width(window) do
        cells[column] = vim.fn.screenstring(position[1] + row, position[2] + column)
      end

      rows[row] = vim.trim(table.concat(cells))
    end

    Snacks.notifier.hide()
    vim.wait(100)
    return rows
  end

  -- The notifier limits the width to 0.4 of the columns: 40 cells here.
  local message = "orbit.modules.editor.relativenumber: expected a boolean value, got string"
  local rows = shown(message, "relativenumber")
  assert(#rows >= 2, "a message of 73 cells needs more than one row")
  assert(table.concat(rows, " ") == message, "words are cut: " .. vim.inspect(rows))

  -- A word that is wider than the window has no other place to break.
  local path = "/" .. ("directory/"):rep(7) .. "settings.json"
  rows = shown("cannot read " .. path, "cannot read")
  assert(rows[1] == "cannot read", "the path starts on its own row: " .. vim.inspect(rows))
  assert(table.concat(rows, "", 2) == path, "text is missing: " .. vim.inspect(rows))
  result = "PASS real Snacks notifier shows a long notice without a cut word"
end, debug.traceback)

vim.fn.delete(directory, "rf")
if result then
  print(result)
end
assert(ok, tostring(err))
