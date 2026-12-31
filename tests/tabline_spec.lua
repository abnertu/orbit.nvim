-- Verify tab line ownership, rendering and real mouse input.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: duplicate-set-field, undefined-field
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local orbit = require("orbit")
local passed = 0
local function check(label, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. label .. "\n" .. tostring(err))
  passed = passed + 1
  print("PASS " .. label)
end

local function rendered()
  local rendered_line =
    vim.api.nvim_eval_statusline(vim.go.tabline, { use_tabline = true, highlights = false })
  return rendered_line.str
end

local directory = vim.fn.tempname() .. " tabline"
local function file(relative)
  local path = directory .. "/" .. relative
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  vim.fn.writefile({ relative }, path)
  return path
end

vim.go.tabline, vim.go.showtabline = "user tabline", 1

check("a pristine unnamed buffer keeps the tab line hidden until edited", function()
  local job = vim.fn.jobstart(
    { vim.v.progpath, "--embed", "--headless", "-i", "NONE", "-u", "NONE" },
    {
      rpc = true,
    }
  )
  assert(job > 0, "cannot start child Neovim")
  local function call(method, ...)
    return vim.rpcrequest(job, method, ...)
  end
  local function visibility(expected, message)
    assert(
      vim.wait(2000, function()
        return call("nvim_get_option_value", "showtabline", {}) == expected
      end),
      message
    )
  end
  local function label()
    local expression = call("nvim_get_option_value", "tabline", {})
    return call("nvim_eval_statusline", expression, { use_tabline = true }).str
  end
  local ok, err = pcall(function()
    call("nvim_ui_attach", 100, 20, { rgb = true })
    call("nvim_exec_lua", "vim.opt.rtp:prepend(...); require('orbit').setup()", { root })
    visibility(0, "a new editing session has no buffer entry")
    call("nvim_input", "iunsaved<Esc>")
    visibility(2, "editing an unnamed buffer must show the tab line")
    assert(label():find("[No Name]", 1, true), label())
    call("nvim_command", "tabnew")
    visibility(0, "a different pristine tab has no entries")
    call("nvim_command", "tabclose")
    visibility(2, "the tab with unsaved contents must show its entry again")
    assert(label():find("[No Name]", 1, true), label())
    call("nvim_command", "silent undo")
    visibility(0, "returning to a pristine unnamed buffer hides the tab line")
  end)
  vim.fn.jobstop(job)
  assert(ok, err)
end)

check("the first file keeps line 1 in view when the tab line appears", function()
  local path = vim.fn.tempname() .. ".txt"
  local lines = {}
  for index = 1, 30 do
    lines[index] = "line " .. index
  end
  vim.fn.writefile(lines, path)
  local job = vim.fn.jobstart(
    { vim.v.progpath, "--embed", "--headless", "-i", "NONE", "-u", "NONE" },
    { rpc = true }
  )
  assert(job > 0, "cannot start child Neovim")
  local function call(method, ...)
    return vim.rpcrequest(job, method, ...)
  end
  local ok, err = pcall(function()
    call("nvim_ui_attach", 100, 20, { rgb = true })
    call("nvim_exec_lua", "vim.opt.rtp:prepend(...); require('orbit').setup()", { root })
    -- A user autocommand on 'splitkeep' must not run for a tab line change.
    call(
      "nvim_exec_lua",
      [[
        _G.splitkeep_events = 0
        vim.api.nvim_create_autocmd("OptionSet", {
          pattern = "splitkeep",
          callback = function()
            _G.splitkeep_events = _G.splitkeep_events + 1
          end,
        })
      ]],
      {}
    )
    call("nvim_command", "edit " .. vim.fn.fnameescape(path))
    assert(
      vim.wait(2000, function()
        return call("nvim_get_option_value", "showtabline", {}) == 2
      end),
      "the first file must show the tab line"
    )
    local state = call(
      "nvim_exec_lua",
      [[return {
        top = vim.fn.line("w0"),
        cursor = vim.api.nvim_win_get_cursor(0)[1],
        splitkeep = vim.o.splitkeep,
        events = _G.splitkeep_events,
      }]],
      {}
    )
    assert(state.top == 1, "top line: " .. state.top)
    assert(state.cursor == 1, "cursor line: " .. state.cursor)
    assert(state.splitkeep == "screen", "splitkeep: " .. state.splitkeep)
    assert(state.events == 0, "OptionSet splitkeep events: " .. state.events)
  end)
  vim.fn.jobstop(job)
  vim.fn.delete(path)
  assert(ok, err)
end)

check("named buffers appear in order and pristine placeholders stay hidden", function()
  orbit.setup()
  vim.cmd.edit(vim.fn.fnameescape(file("alpha.txt")))
  vim.cmd.edit(vim.fn.fnameescape(file("beta.txt")))
  local scratch = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_current_buf(scratch)
  assert(vim.wait(1000, function()
    return vim.go.showtabline == 2
  end))
  local text = rendered()
  assert(not text:find("[No Name]", 1, true), text)
  local alpha, beta = text:find("alpha.txt", 1, true), text:find("beta.txt", 1, true)
  assert(alpha and beta and alpha < beta, text)
end)

check("duplicate names show their parent directory", function()
  vim.cmd.edit(vim.fn.fnameescape(file("one/same.txt")))
  vim.cmd.edit(vim.fn.fnameescape(file("two/same.txt")))
  local text = rendered()
  assert(text:find("one/same.txt", 1, true) and text:find("two/same.txt", 1, true), text)
end)

check("other tabs keep their own buffers without extra tab buttons", function()
  vim.cmd.tabnew()
  vim.cmd.edit(vim.fn.fnameescape(file("gamma.txt")))
  local text = rendered()
  assert(text:find("gamma.txt", 1, true) and not text:find("alpha.txt", 1, true), text)
  assert(not text:find(" 1  2 ", 1, true), text)
  vim.cmd.tabclose()
end)

check("the current buffer stays visible when labels overflow", function()
  local columns = vim.o.columns
  vim.o.columns = 40
  vim.cmd.edit(vim.fn.fnameescape(file("one/same.txt")))
  local text = rendered()
  assert(text:find("one/same.txt", 1, true), text)
  assert(vim.api.nvim_strwidth(text) <= 40, text)
  vim.o.columns = columns
end)

check("file icons retain their color on active and inactive backgrounds", function()
  local previous = package.loaded["mini.icons"]
  package.loaded["mini.icons"] = {
    get = function()
      return "λ", "OrbitTestIcon"
    end,
  }
  vim.cmd.edit(vim.fn.fnameescape(file("icon-one.lua")))
  vim.cmd.edit(vim.fn.fnameescape(file("icon-two.lua")))
  for _, colors in ipairs({ { 0x12ab34, 0x101010, 0x202020 }, { 0x56cd78, 0x303030, 0x404040 } }) do
    vim.api.nvim_set_hl(0, "OrbitTestIcon", { fg = colors[1] })
    vim.api.nvim_set_hl(0, "OrbitTbActive", { bg = colors[2] })
    vim.api.nvim_set_hl(0, "OrbitTbInactive", { bg = colors[3] })
    local result =
      vim.api.nvim_eval_statusline(vim.go.tabline, { use_tabline = true, highlights = true })
    local seen = {}
    for _, span in ipairs(result.highlights) do
      for _, group in ipairs(span.groups) do
        for index, base in ipairs({ "OrbitTbActive", "OrbitTbInactive" }) do
          if group == "OrbitIcon_" .. base .. "_OrbitTestIcon" then
            local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
            assert(hl.fg == colors[1] and hl.bg == colors[index + 1], vim.inspect(hl))
            seen[base] = true
          end
        end
      end
    end

    assert(
      seen.OrbitTbActive and seen.OrbitTbInactive,
      "both icon colors must reach the rendered row"
    )
  end

  package.loaded["mini.icons"] = previous
end)

check("closing from the tab line keeps the window and refuses edits", function()
  local layout = #vim.api.nvim_tabpage_list_wins(0)
  local target = vim.fn.bufnr(file("beta.txt"))
  vim.api.nvim_set_current_buf(target)
  require("orbit.modules.tabline.render").close(target)
  assert(not vim.api.nvim_buf_is_valid(target) or not vim.bo[target].buflisted)
  assert(#vim.api.nvim_tabpage_list_wins(0) == layout, "close must keep the window")
  assert(vim.api.nvim_buf_get_name(0) ~= "", "the window must show a neighbouring buffer")
  local current = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(current, 0, -1, false, { "edited" })
  local notify, warned = vim.notify, nil
  vim.notify = function(message)
    warned = message
  end
  require("orbit.modules.tabline.render").close(current)
  vim.notify = notify
  assert(warned and warned:find("unsaved", 1, true) and vim.api.nvim_buf_is_valid(current))
  vim.bo[current].modified = false
end)

check("closing from the tab line prefers a file over an empty buffer", function()
  vim.cmd("tabnew")
  local placeholder = vim.api.nvim_get_current_buf()
  local first = vim.fn.bufadd(vim.fn.tempname() .. "-close-first")
  vim.bo[first].buflisted = true
  local empty = vim.api.nvim_create_buf(true, false)
  local second = vim.fn.bufadd(vim.fn.tempname() .. "-close-second")
  vim.bo[second].buflisted = true
  vim.api.nvim_set_current_buf(first)

  require("orbit.modules.tabline.render").close(first)
  assert(vim.api.nvim_get_current_buf() == second, "close showed an empty buffer")
  vim.cmd("tabclose!")
  for _, buffer in ipairs({ placeholder, empty, second }) do
    vim.api.nvim_buf_delete(buffer, { force = true })
  end
end)

check("disabling restores the prior tab line and detaches buffer order", function()
  orbit.setup({ modules = { tabline = { enabled = false } } })
  assert(vim.go.tabline == "user tabline" and vim.go.showtabline == 1)
  assert(not require("orbit.buffers").attached("tabline"))
  assert(
    pcall(vim.api.nvim_get_autocmds, { group = "OrbitBufferOrder" }),
    "corekeys still owns the buffer order"
  )
  orbit.setup({ modules = { tabline = { enabled = false }, corekeys = { enabled = false } } })
  assert(
    not pcall(vim.api.nvim_get_autocmds, { group = "OrbitBufferOrder" }),
    "the last owner must remove the buffer-order group"
  )
end)

check("real mouse clicks select and close buffers", function()
  local init = directory .. "/child init.lua"
  vim.fn.writefile({
    "vim.opt.rtp:prepend(" .. vim.inspect(root) .. ")",
    "vim.o.mouse = 'a'",
    "require('orbit').setup()",
    "vim.cmd.edit(vim.fn.fnameescape(" .. vim.inspect(file("left.txt")) .. "))",
    "vim.cmd.edit(vim.fn.fnameescape(" .. vim.inspect(file("right.txt")) .. "))",
  }, init)
  local job = vim.fn.jobstart(
    { vim.v.progpath, "--embed", "--headless", "-i", "NONE", "-u", init },
    { rpc = true }
  )
  assert(job > 0, "cannot start child Neovim")
  local ok, err = pcall(function()
    vim.rpcrequest(job, "nvim_ui_attach", 100, 20, { rgb = true })
    local function column(label)
      return vim.rpcrequest(
        job,
        "nvim_exec_lua",
        [[
        local text = vim.api.nvim_eval_statusline(vim.go.tabline,
          { use_tabline = true, highlights = false }).str
        local start = text:find(..., 1, true)
        return start and vim.fn.strdisplaywidth(text:sub(1, start - 1)) or -1
      ]],
        { label }
      )
    end
    local function current()
      return vim.rpcrequest(
        job,
        "nvim_exec_lua",
        "return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':t')",
        {}
      )
    end
    local function click(col)
      vim.rpcrequest(job, "nvim_input_mouse", "left", "press", "", 0, 0, col)
      vim.rpcrequest(job, "nvim_input_mouse", "left", "release", "", 0, 0, col)
    end
    local function wait(predicate, message)
      assert(vim.wait(5000, predicate, 20), message)
    end
    local left = column("left.txt")
    assert(left >= 0 and current() == "right.txt")
    click(left + 1)
    wait(function()
      return current() == "left.txt"
    end, "click did not select the buffer")
    local close = vim.rpcrequest(
      job,
      "nvim_exec_lua",
      [[
      local text = vim.api.nvim_eval_statusline(vim.go.tabline, { use_tabline = true }).str
      local label = assert(text:find("right.txt", 1, true))
      local marker = assert(text:find("󰅖", label, true))
      return vim.fn.strdisplaywidth(text:sub(1, marker - 1))
    ]],
      {}
    )
    click(close)
    wait(function()
      return column("right.txt") == -1
    end, "close click left the buffer")
    assert(current() == "left.txt")

    vim.rpcrequest(job, "nvim_command", "enew")
    vim.rpcrequest(job, "nvim_input", "iunsaved<Esc>")
    wait(function()
      return column("[No Name]") >= 0
    end, "the edited unnamed buffer needs an entry")
    local unnamed = vim.rpcrequest(job, "nvim_get_current_buf")
    click(column("left.txt") + 1)
    wait(function()
      return current() == "left.txt"
    end, "click did not leave the unnamed buffer")
    click(column("[No Name]") + 1)
    wait(function()
      return vim.rpcrequest(job, "nvim_get_current_buf") == unnamed
    end, "click did not select the unnamed buffer")
  end)
  vim.fn.jobstop(job)
  assert(ok, err)
end)

vim.fn.delete(directory, "rf")
print(string.format("%d tabline tests passed.", passed))
