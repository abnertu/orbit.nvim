-- Verify that the first file of a session gets the configured options and shows line 1.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local passed = 0
local function check(label, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. label .. "\n" .. tostring(err))
  passed = passed + 1
  print("PASS " .. label)
end

check("the startup file gets the configured window and buffer options", function()
  local path = vim.fn.tempname() .. ".txt"
  vim.fn.writefile({ "text" }, path)
  -- Neovim gives the file argument to buffer 1 before init runs, but loads it later.
  local job = vim.fn.jobstart({
    vim.v.progpath,
    "--embed",
    "--headless",
    "-i",
    "NONE",
    "-u",
    "NONE",
    "--cmd",
    "set rtp^=" .. vim.fn.fnameescape(root),
    "--cmd",
    "lua require('orbit').setup()",
    path,
  }, { rpc = true })
  assert(job > 0, "cannot start child Neovim")
  local ok, err = pcall(function()
    local options = vim.rpcrequest(
      job,
      "nvim_exec_lua",
      [[
        local window, buffer = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
        return {
          name = vim.api.nvim_buf_get_name(buffer),
          number = vim.wo[window].number,
          relativenumber = vim.wo[window].relativenumber,
          signcolumn = vim.wo[window].signcolumn,
          undofile = vim.bo[buffer].undofile,
          smartindent = vim.bo[buffer].smartindent,
        }
      ]],
      {}
    )
    assert(vim.fs.basename(options.name) == vim.fs.basename(path), options.name)
    assert(options.number == true, "number: " .. tostring(options.number))
    assert(options.relativenumber == true, "relativenumber: " .. tostring(options.relativenumber))
    assert(options.signcolumn == "yes", "signcolumn: " .. tostring(options.signcolumn))
    assert(options.undofile == true, "undofile: " .. tostring(options.undofile))
    assert(options.smartindent == true, "smartindent: " .. tostring(options.smartindent))
  end)
  vim.fn.jobstop(job)
  vim.fn.delete(path)
  assert(ok, err)
end)

check("a file opened by :edit shows line 1 with line numbers", function()
  local path = vim.fn.tempname() .. ".txt"
  local lines = {}
  for index = 1, 30 do
    lines[index] = "line " .. index
  end

  vim.fn.writefile(lines, path)
  local edit = "edit " .. vim.fn.fnameescape(path)

  ---@param at_start boolean Give :edit as an argument, or run it in the session.
  local function open(at_start)
    local argv = { vim.v.progpath, "--embed", "-i", "NONE", "-u", "NONE" }
    vim.list_extend(argv, { "--cmd", "set rtp^=" .. vim.fn.fnameescape(root) })
    vim.list_extend(argv, { "--cmd", "lua require('orbit').setup()" })
    if at_start then
      argv[#argv + 1] = "+" .. edit
    end

    local job = vim.fn.jobstart(argv, { rpc = true })
    assert(job > 0, "cannot start child Neovim")
    local ok, err = pcall(function()
      -- Without --headless, Neovim waits for this UI before it reads its arguments.
      vim.rpcrequest(job, "nvim_ui_attach", 100, 20, { rgb = true })
      if not at_start then
        vim.rpcrequest(job, "nvim_command", edit)
      end

      assert(
        vim.wait(2000, function()
          return vim.rpcrequest(job, "nvim_get_option_value", "showtabline", {}) == 2
        end),
        "the file must show the tab line"
      )
      local state = vim.rpcrequest(
        job,
        "nvim_exec_lua",
        [[return {
          name = vim.api.nvim_buf_get_name(0),
          top = vim.fn.line("w0"),
          cursor = vim.api.nvim_win_get_cursor(0)[1],
          number = vim.wo.number,
        }]],
        {}
      )
      local label = at_start and "+edit: " or ":edit: "
      assert(vim.fs.basename(state.name) == vim.fs.basename(path), label .. state.name)
      assert(state.number == true, label .. "number: " .. tostring(state.number))
      assert(state.top == 1, label .. "top line: " .. state.top)
      assert(state.cursor == 1, label .. "cursor line: " .. state.cursor)
    end)
    vim.fn.jobstop(job)
    assert(ok, err)
  end

  open(true)
  open(false)
  vim.fn.delete(path)
end)

print(("%d checks passed"):format(passed))
