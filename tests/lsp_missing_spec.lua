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

vim.fn.delete(fixtures, "rf")
print(string.format("%d missing LSP executable tests passed.", passed))
