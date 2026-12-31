-- Verify the warning for an enabled server whose executable is missing, through the real vim.lsp.
-- Fixture configs in a temporary runtime directory name executables that do not exist.
-- With the argument "startup", the suite checks a buffer that is open before activation.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: duplicate-set-field
local script = debug.getinfo(1, "S").source:sub(2)
local root = vim.fn.fnamemodify(script, ":p:h:h")
vim.opt.rtp:prepend(root)
local startup = arg[1] == "startup"
local fixtures = vim.fn.tempname()
local passed = 0

local function check(name, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. name .. "\n" .. tostring(err))
  passed = passed + 1
  print("PASS " .. name)
end

---@param name string
---@param filetypes? string[]
---@param cmd? string[]
local function fixture(name, filetypes, cmd)
  local fields = { "cmd = " .. vim.inspect(cmd or { "orbit-missing-" .. name }) }
  if filetypes then
    fields[#fields + 1] = "filetypes = " .. vim.inspect(filetypes)
  end
  local path = vim.fs.joinpath(fixtures, "lsp", name .. ".lua")
  assert(vim.fn.writefile({ "return { " .. table.concat(fields, ", ") .. " }" }, path) == 0)
end

assert(vim.fn.mkdir(vim.fs.joinpath(fixtures, "lsp"), "p") == 1)
fixture("lua_ls", { "orbitlua" })
fixture("bashls")
fixture("clangd", { "orbithelp" })
-- An executable that exists. If Neovim starts it, it exits at once.
fixture("dockerls", { "orbitok" }, { vim.v.progpath, "--headless", "--clean", "+qa!" })
fixture("gopls", { "orbitgo" })
fixture("marksman", { "orbitmd" })
vim.opt.rtp:prepend(fixtures)

---@type {message: string, level: integer}[]
local notices = {}
vim.notify = function(message, level)
  notices[#notices + 1] = { message = message, level = level }
end

---@param name string
---@return {message: string, level: integer}[]
local function warnings(name)
  return vim.tbl_filter(function(item)
    return vim.startswith(item.message, "orbit.nvim LSP " .. name .. ": ")
  end, notices)
end

---@param filetype string
---@param buftype? string
local function open(filetype, buftype)
  vim.cmd.enew()
  if buftype then
    vim.bo.buftype = buftype
  end
  vim.bo.filetype = filetype
end

local function activate()
  require("orbit").setup({ modules = { lsp = { servers = { marksman = false } } } })
  local item = require("orbit.modules.lsp").spec()[1]
  item.config(nil, item.opts)
end

if startup then
  -- As `nvim file.lua` does: the buffer has its filetype before the owner activates.
  open("orbitlua")
  activate()
  check("a buffer open before activation warns", function()
    assert(#warnings("lua_ls") == 1, "expected one lua_ls warning, got " .. vim.inspect(notices))
  end)
  vim.fn.delete(fixtures, "rf")
  return
end

activate()

-- No earlier case opens a file buffer, so this buffer gives the warning itself.
check("a server without filetypes warns for any filetype", function()
  assert(#warnings("bashls") == 0, "bashls warned early: " .. vim.inspect(notices))
  open("orbitany")
  assert(#warnings("bashls") == 1, "expected one bashls warning, got " .. vim.inspect(notices))
end)

check("a help buffer warns", function()
  open("orbithelp", "help")
  assert(#warnings("clangd") == 1, "help buffer did not warn: " .. vim.inspect(notices))
end)

check("a buffer that is not a file gives no warning", function()
  open("orbitlua", "nofile")
  assert(#warnings("lua_ls") == 0, "nofile buffer warned: " .. vim.inspect(notices))
  open("orbitlua")
  assert(#warnings("lua_ls") == 1, "normal buffer did not warn: " .. vim.inspect(notices))
end)

check("a missing executable warns once for each server", function()
  open("orbitlua")
  open("orbitlua")
  local found = warnings("lua_ls")
  assert(#found == 1, "expected one lua_ls warning, got " .. vim.inspect(notices))
  assert(found[1].level == vim.log.levels.WARN)
  assert(found[1].message:find("orbit-missing-lua_ls", 1, true), found[1].message)
  assert(not found[1].message:find("\n", 1, true), found[1].message)
end)

check("a server whose executable exists gives no warning", function()
  open("orbitok")
  assert(#warnings("dockerls") == 0, "dockerls warned: " .. vim.inspect(notices))
end)

check("a server disabled after registration gives no warning", function()
  vim.lsp.enable("gopls", false)
  open("orbitgo")
  assert(#warnings("gopls") == 0, "disabled gopls warned: " .. vim.inspect(notices))
end)

check("a server that Orbit did not activate gives no warning", function()
  -- Another owner enables the server that the Orbit flag turns off.
  vim.lsp.enable("marksman")
  open("orbitmd")
  assert(#warnings("marksman") == 0, "marksman warned: " .. vim.inspect(notices))
end)

check("the startup case passes in a fresh process", function()
  local argv = { vim.v.progpath, "--headless", "-u", "NONE", "-l", script, "startup" }
  local result = vim.system(argv, { text = true }):wait()
  local output = (result.stdout or "") .. (result.stderr or "")
  assert(result.code == 0, output)
  assert(output:find("PASS a buffer open before activation warns", 1, true), output)
end)

check("a server that a function starts is tried once for an open file", function()
  local path = vim.fs.joinpath(fixtures, "lsp", "jsonls.lua")
  local source = [[return {
    filetypes = { "orbitjson" },
    cmd = function(dispatchers)
      return vim.lsp.rpc.start({ "orbit-missing-jsonls" }, dispatchers)
    end,
  }]]
  assert(vim.fn.writefile(vim.split(source, "\n"), path) == 0)
  -- Neovim attaches enabled servers to open buffers only after VimEnter.
  local argv = { vim.v.progpath, "--embed", "--headless", "-i", "NONE", "-u", "NONE" }
  local job = vim.fn.jobstart(argv, { rpc = true })
  assert(job > 0, "cannot start child Neovim")
  local ok, messages = pcall(
    vim.rpcrequest,
    job,
    "nvim_exec_lua",
    [[
      vim.opt.rtp:prepend(...)
      local messages = {}
      vim.notify = function(message)
        table.insert(messages, message)
      end
      vim.bo.filetype = "orbitjson"
      require("orbit").setup()
      local item = require("orbit.modules.lsp").spec()[1]
      item.config(nil, item.opts)
      return messages
    ]],
    { { root, fixtures } }
  )
  vim.fn.jobstop(job)
  assert(ok, messages)
  local found = vim.tbl_filter(function(message)
    return message:find("orbit-missing-jsonls", 1, true) ~= nil
  end, messages)
  assert(#found == 1, "expected one jsonls warning, got " .. #found)
end)

---Write a `tsc` launcher of one version and return its directory.
---@param version string
---@return string
local function fake_tsc(version)
  local bin = vim.fs.joinpath(fixtures, "tsc-" .. version)
  assert(vim.fn.mkdir(bin, "p") == 1)
  local server = vim.fs.joinpath(root, "tests", "support", "fake_tsc.lua")
  local command = ('"%s" --headless -u NONE -l "%s" %s'):format(vim.v.progpath, server, version)
  if vim.fn.has("win32") == 1 then
    vim.fn.writefile({ "@" .. command .. " %*" }, vim.fs.joinpath(bin, "tsc.cmd"))
  else
    local path = vim.fs.joinpath(bin, "tsc")
    vim.fn.writefile({ "#!/bin/sh", "exec " .. command .. ' "$@"' }, path)
    assert(vim.uv.fs_chmod(path, 493))
  end

  return bin
end

---Run Lua in a child Neovim that has only the `tsc` server and the given PATH.
---@param path string
---@param source string It can call open(file) and warnings().
---@param ... any
local function with_tsc(path, source, ...)
  local argv = { vim.v.progpath, "--embed", "--headless", "-i", "NONE", "-u", "NONE" }
  local job = vim.fn.jobstart(argv, { rpc = true, env = { PATH = path } })
  assert(job > 0, "cannot start child Neovim")
  local prelude = [[
    local root = ...
    vim.opt.rtp:prepend(root)
    local messages = {}
    vim.notify = function(message)
      table.insert(messages, message)
    end
    local function warnings()
      return vim.tbl_filter(function(message)
        return vim.startswith(message, "orbit.nvim LSP tsc: ")
      end, messages)
    end
    local function open(file)
      vim.cmd.edit(vim.fn.fnameescape(file))
      vim.bo.filetype = "typescript"
      return vim.api.nvim_get_current_buf()
    end
    local function attached(buffer)
      return vim.wait(20000, function()
        local client = vim.lsp.get_clients({ bufnr = buffer, name = "tsc" })[1]
        return client ~= nil and client.initialized
      end, 20)
    end
    require("orbit").setup()
    local item = require("orbit.modules.lsp").spec()[1]
    for name in pairs(item.opts.servers) do
      item.opts.servers[name] = name == "tsc"
    end
    item.config(nil, item.opts)
  ]]
  local ok, failure = pcall(vim.rpcrequest, job, "nvim_exec_lua", prelude .. source, { root, ... })
  vim.fn.jobstop(job)
  assert(ok, failure)
end

---@param ... string Path below the fixture directory.
---@return string
local function project_file(...)
  local path = vim.fs.joinpath(fixtures, ...)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  assert(vim.fn.writefile({ "" }, path) == 0)
  return path
end

check("a missing TypeScript 7 warns once, and an install works without a restart", function()
  local first = project_file("plain", "first.ts")
  local second = project_file("plain", "second.ts")
  with_tsc(
    vim.fs.joinpath(fixtures, "empty"),
    [[
      local _, first, second, old, new = ...
      open(first)
      assert(#warnings() == 1, vim.inspect(messages))
      assert(warnings()[1]:find(":MasonInstall tsc", 1, true), warnings()[1])
      vim.env.PATH = old
      local buffer = open(second)
      assert(#warnings() == 1, vim.inspect(messages))
      vim.env.PATH = new
      vim.lsp.enable("tsc")
      assert(attached(buffer), "the open file got no client after the install")
      -- A client starts late, so its version tells whether TypeScript 6 was selected.
      local client = vim.lsp.get_clients({ bufnr = buffer, name = "tsc" })[1]
      assert(client.server_info.version == "7.0.2", vim.inspect(client.server_info))
    ]],
    first,
    second,
    fake_tsc("6.0.3"),
    fake_tsc("7.0.2")
  )
end)

check("a Deno project gets no tsc", function()
  project_file("mixed", "package-lock.json")
  project_file("mixed", "deno", "deno.json")
  with_tsc(
    fake_tsc("7.0.2"),
    [[
      local _, deno, node = ...
      local deno_buffer = open(deno)
      local node_buffer = open(node)
      assert(attached(node_buffer), "the sibling outside Deno got no client")
      assert(#vim.lsp.get_clients({ bufnr = deno_buffer }) == 0, "tsc serves the Deno file")
      assert(#warnings() == 0, vim.inspect(messages))
    ]],
    project_file("mixed", "deno", "main.ts"),
    project_file("mixed", "main.ts")
  )
end)

vim.fn.delete(fixtures, "rf")
print(string.format("%d missing LSP executable tests passed.", passed))
