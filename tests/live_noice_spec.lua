-- Exercise real pinned Noice and NUI through the orbit Lazy config callback.
-- Requires Git and network; this test is separate from hermetic validation.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: missing-fields, missing-parameter, need-check-nil, param-type-mismatch, undefined-field
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)

local lock = dofile(root .. "/tests/support/live_lock.lua")
local dependencies = {
  { name = "nui.nvim", repository = "MunifTanjim/nui.nvim" },
  { name = "noice.nvim", repository = "folke/noice.nvim" },
}
local workspace = vim.fn.tempname() .. " live noice with spaces"

local ok, err = xpcall(function()
  assert(vim.fn.mkdir(workspace, "p") == 1)
  for _, dependency in ipairs(dependencies) do
    local directory = vim.fs.joinpath(workspace, dependency.name)
    lock.checkout(dependency.name, dependency.repository, directory)
    vim.opt.rtp:prepend(directory)
  end

  local orbit = require("orbit")
  local messages = require("orbit.modules.messages")
  orbit.setup({
    modules = {
      messages = {
        cmdline = false,
        messages = false,
        popupmenu = false,
        hover = false,
        signature = false,
        progress = false,
      },
    },
  })
  assert(package.loaded.noice == nil, "normal orbit setup unexpectedly imported Noice")
  local spec = messages.spec()[1]
  spec.config(spec, spec.opts())

  -- The upstream plugin defers setup until VimEnter when loaded early.
  if vim.v.vim_did_enter == 0 then
    vim.api.nvim_exec_autocmds("VimEnter", {})
  end

  assert(
    vim.wait(10000, function()
      return require("noice.config").is_running()
    end, 20),
    "real Noice did not activate after its Lazy config callback"
  )

  local config = require("noice.config").options
  assert(
    config.routes[1].filter.cond({
      opts = { orbit_formatter = true },
    }),
    "real Noice lost the formatter progress route"
  )
  print("PASS real Noice activates through Orbit's config callback")
  -- Formatter routing is based on the presence of the tag, not truthiness.
  -- The contract deliberately accepts an explicit false value.
  local formatter_filter = config.routes[1].filter.cond
  assert(
    not formatter_filter({ opts = {} }),
    "ordinary notification unexpectedly matched formatter progress"
  )
  assert(
    formatter_filter({ opts = { orbit_formatter = false } }),
    "explicit false formatter tag lost its route"
  )
  print("PASS real Noice formatter route preserves explicit false tags")
  print("PASS real Noice merged formatter progress route")

  -- Exercise the real notify -> router -> NUI rendering path, not just
  -- the configured route predicate. The formatter route must display
  -- a floating mini view containing the actual notification text.
  local router = require("noice.message.router")
  local formatter_view = assert(
    router._routes[1] and router._routes[1].view,
    "real formatter progress view was not registered"
  )
  local progress_text = "Orbit live formatter progress"
  vim.notify(progress_text, vim.log.levels.INFO, {
    orbit_formatter = true,
    orbit_formatter_icon = "*",
  })
  router.update()
  local popup = formatter_view.view and formatter_view.view._nui
  assert(
    popup and popup.winid and vim.api.nvim_win_is_valid(popup.winid),
    "formatter progress did not open a real NUI window"
  )
  assert(
    vim.api.nvim_win_get_buf(popup.winid) == popup.bufnr,
    "formatter progress popup did not own its rendered buffer"
  )
  assert(
    vim.api.nvim_win_get_config(popup.winid).relative ~= "",
    "formatter progress rendered in a normal window"
  )
  local rendered = table.concat(vim.api.nvim_buf_get_lines(popup.bufnr, 0, -1, false), "\n")
  assert(
    rendered:find(progress_text, 1, true) and rendered:find("*", 1, true),
    "real formatter progress popup lost its message or icon: " .. vim.inspect(rendered)
  )
  print("PASS real Noice formatter notification renders in a floating NUI popup")

  -- Dismissal must unmount the real popup, not only clear router state.
  local old_window = popup.winid
  router.dismiss()
  assert(
    vim.wait(2000, function()
      return not vim.api.nvim_win_is_valid(old_window)
    end, 20),
    "formatter popup remained open after dismiss"
  )

  -- A later notification must reopen a popup without stale message text.
  local resumed_text = "Orbit live formatter resumed"
  vim.notify(resumed_text, vim.log.levels.INFO, {
    orbit_formatter = true,
    orbit_formatter_icon = "+",
  })
  router.update()
  local reopened = formatter_view.view and formatter_view.view._nui
  assert(
    reopened and reopened.winid and vim.api.nvim_win_is_valid(reopened.winid),
    "formatter progress did not reopen after dismiss"
  )
  local resumed = table.concat(vim.api.nvim_buf_get_lines(reopened.bufnr, 0, -1, false), "\n")
  assert(
    resumed:find(resumed_text, 1, true)
      and resumed:find("+", 1, true)
      and not resumed:find(progress_text, 1, true),
    "reopened formatter popup contains stale or missing content: " .. vim.inspect(resumed)
  )
  print("PASS real Noice formatter popup dismisses and reopens without stale content")

  -- False is an explicit formatter tag. Exercise the actual notify/router/NUI
  -- path to guard the contract, not only the route predicate.
  local resumed_window = reopened.winid
  router.dismiss()
  assert(
    vim.wait(2000, function()
      return not vim.api.nvim_win_is_valid(resumed_window)
    end, 20),
    "resumed formatter popup remained open after dismiss"
  )
  local false_tag_text = "Orbit live formatter false tag"
  vim.notify(false_tag_text, vim.log.levels.INFO, {
    orbit_formatter = false,
    orbit_formatter_icon = "!",
  })
  router.update()
  local false_tag_popup = formatter_view.view and formatter_view.view._nui
  assert(
    false_tag_popup and false_tag_popup.winid and vim.api.nvim_win_is_valid(false_tag_popup.winid),
    "explicit false formatter tag did not open the real NUI popup"
  )
  local false_tag_rendered =
    table.concat(vim.api.nvim_buf_get_lines(false_tag_popup.bufnr, 0, -1, false), "\n")
  assert(
    false_tag_rendered:find(false_tag_text, 1, true)
      and false_tag_rendered:find("!", 1, true)
      and not false_tag_rendered:find(resumed_text, 1, true),
    "false-tag formatter popup lost content or retained stale text: "
      .. vim.inspect(false_tag_rendered)
  )
  print("PASS real Noice false formatter tag renders without stale content")

  router.dismiss()
  require("noice").disable()
end, debug.traceback)

vim.fn.delete(workspace, "rf")
assert(ok, tostring(err))
print("Live Noice integration tests passed.")
