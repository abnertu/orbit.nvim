-- Verify that the file given on the command line gets the configured options.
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

print(("%d checks passed"):format(passed))
