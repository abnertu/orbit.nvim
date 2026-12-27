-- Verify gitsigns Lazy declaration and marker compatibility without plugins.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)

local orbit = require("orbit")
local git = require("orbit.modules.git")
local count = 0

local function check(label, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. label .. "\n" .. tostring(err))
  count = count + 1
  print("PASS " .. label)
end

check("importing module does not initialize plugin code", function()
  assert(#git.spec() == 0)
  assert(not package.loaded.gitsigns)
end)

check("module defaults keep the sign marker values", function()
  local defaults = require("orbit.config").resolve_module("git", {})
  assert(defaults.marks.add == "▎")
  assert(defaults.marks.delete == "")
  assert(defaults.staged.add == " ")
  assert(defaults.staged.change == " ")
  assert(defaults.staged.delete == " ")
end)

check("feature accepts nested LuaDoc options on initial setup", function()
  orbit.setup({
    modules = {
      git = { marks = { change = "X" }, staged = { add = "+" } },
    },
  })
  local spec = git.spec()
  assert(#spec == 1 and spec[1][1] == "lewis6991/gitsigns.nvim")
  assert(spec[1].event == "User FilePost")
  assert(spec[1].opts.signs.change.text == "X")
  assert(spec[1].opts.signs.add.text == "▎")
  assert(spec[1].opts.signs.delete.text == "")
  assert(spec[1].opts.signs_staged.add.text == "+")
  assert(spec[1].opts.signs_staged.change.text == " ")
  assert(package.loaded.gitsigns == nil)
end)

check("the hunk preview has a frame and leaves the cursor line visible", function()
  local job = vim.fn.jobstart(
    { vim.v.progpath, "--embed", "--headless", "-i", "NONE", "-u", "NONE" },
    { rpc = true }
  )
  assert(job > 0, "cannot start child Neovim")
  -- Floats reach the screen only while a UI is attached.
  local ok, err = pcall(function()
    vim.rpcrequest(job, "nvim_ui_attach", 60, 12, { rgb = true })
    local rows = vim.rpcrequest(
      job,
      "nvim_exec_lua",
      [[
        local options, long = ...
        vim.api.nvim_buf_set_lines(0, 0, -1, false, { long, long, long, long, long })
        vim.cmd.redraw()
        local popup = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_buf_set_lines(popup, 0, -1, false, { "+ new" })
        -- gitsigns opens the preview with these values below the Orbit options.
        local config = { style = "minimal", relative = "cursor", row = 0, col = 1 }
        config = vim.tbl_extend("force", config, { width = 6, height = 1 }, options)
        vim.api.nvim_open_win(popup, false, config)
        vim.cmd.redraw()
        local rows = {}
        for row = 1, 5 do
          local cells = {}
          for column = 1, #long do
            cells[column] = vim.fn.screenstring(row, column)
          end

          rows[row] = table.concat(cells)
        end

        return rows
      ]],
      { git.spec()[1].opts.preview_config or vim.empty_dict(), ("x"):rep(20) }
    )
    local screen = table.concat(rows, "\n")
    assert(rows[1] == ("x"):rep(20), "the preview covers the cursor line:\n" .. screen)
    assert(screen:find("│+ new │x", 1, true), "buffer text touches the preview:\n" .. screen)
  end)
  vim.fn.jobstop(job)
  assert(ok, err)
end)

check("manifest-backed import includes icons and gitsigns without a second inventory", function()
  local specs = require("orbit.plugins")
  local named = {}
  for _, spec in ipairs(specs) do
    named[spec[1]] = (named[spec[1]] or 0) + 1
  end

  assert(named["nvim-mini/mini.icons"] == 1)
  assert(named["lewis6991/gitsigns.nvim"] == 1)
  assert(named["folke/which-key.nvim"] == 1)
end)

check("disabling direct module setup removes its feature spec", function()
  local original = git.capture()
  git.setup({ enabled = false })
  assert(#git.spec() == 0)
  git.restore(original)
  assert(#git.spec() == 1)
end)

check("changes after root setup are held for restart", function()
  orbit.setup({ modules = { git = { enabled = false } } })
  assert(orbit.get_config().modules.git.enabled == true)
  assert(orbit.get_pending_restart()["orbit.modules.git.enabled"] == false)
end)

print(string.format("%d gitsigns spec tests passed.", count))
