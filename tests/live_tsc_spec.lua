-- Run the real TypeScript 7 language server through Orbit's native LSP owner.
-- Requires Git, network, Node.js and npm; missing tools fail the test.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: missing-parameter, need-check-nil, param-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local windows = vim.fn.has("win32") == 1
local lock = dofile(root .. "/tests/support/live_lock.lua")
local modern_version, legacy_version = "7.0.2", "5.9.3"
local workspace = vim.fn.tempname() .. " live tsc with spaces"

local function run(argv, cwd)
  local result = vim.system(argv, { text = true, timeout = 300000, cwd = cwd }):wait()
  assert(
    result.code == 0,
    vim.inspect(argv)
      .. " failed: "
      .. tostring(result.stderr or "")
      .. tostring(result.stdout or "")
  )
end

local function wait(predicate, message)
  assert(vim.wait(60000, predicate, 50), message)
end

---@param lines string[]
---@param ... string
---@return string
local function write(lines, ...)
  local path = vim.fs.joinpath(...)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  assert(vim.fn.writefile(lines, path) == 0)
  return path
end

---Create a workspace whose package alone has TypeScript. Its root has the only lockfile.
---@param name string
---@param version string
---@return string package
local function project(name, version)
  write({ "{}" }, workspace, name, "package-lock.json")
  local package = vim.fs.joinpath(workspace, name, "packages", "app")
  write({ "{}" }, package, "package.json")
  -- TypeScript 7 removed baseUrl (5102) and node resolution (5108).
  -- Both versions report the unknown option, so its error marks a finished report.
  write({
    '{ "compilerOptions": { "strict": true, "allowJs": true, "jsx": "preserve", "types": [],',
    '  "baseUrl": ".", "moduleResolution": "node", "orbitUnknown": true } }',
  }, package, "tsconfig.json")
  write({
    "function add(left: number, right: number) { return left + right; }",
    "const total = add(1, 2);",
    "const wrong: string = total;",
  }, package, "main.ts")
  write({ "export const view = 1;" }, package, "view.jsx")
  -- cmd.exe drops the quotes around npm.cmd when another argument has spaces.
  local npm = windows and "npm.cmd" or "npm"
  run({
    npm,
    "install",
    "--no-audit",
    "--no-fund",
    "--no-package-lock",
    "typescript@" .. version,
  }, package)
  return package
end

---@param file string
---@return integer buffer
---@return vim.lsp.Client client
local function open(file)
  vim.cmd.edit(vim.fn.fnameescape(file))
  local buffer = vim.api.nvim_get_current_buf()
  local client
  wait(function()
    client = vim.lsp.get_clients({ bufnr = buffer, name = "tsc" })[1]
    return client ~= nil and client.initialized
  end, "tsc did not attach to " .. file)
  return buffer, client
end

---Return the error codes of every buffer below a directory, after the project report arrived.
---@param package string
---@return table<string, boolean>
local function project_codes(package)
  local codes
  wait(function()
    codes = {}
    for _, item in ipairs(vim.diagnostic.get()) do
      local name = vim.fs.normalize(vim.api.nvim_buf_get_name(item.bufnr)):lower()
      if vim.startswith(name, vim.fs.normalize(package):lower()) then
        codes[tostring(item.code)] = true
      end
    end

    return codes["5023"]
  end, "tsc did not report the tsconfig.json of " .. package)
  return codes
end

local ok, err = xpcall(function()
  for _, tool in ipairs({ "git", "node", windows and "npm.cmd" or "npm" }) do
    assert(vim.fn.executable(tool) == 1, tool .. " is required on PATH")
  end

  local plugin = vim.fs.joinpath(workspace, "nvim-lspconfig")
  lock.checkout("nvim-lspconfig", "neovim/nvim-lspconfig", plugin)
  vim.opt.rtp:prepend(plugin)
  assert(vim.fn.mkdir(workspace, "p") == 1)
  workspace = vim.fs.normalize(vim.uv.fs_realpath(workspace))
  local modern = project("modern", modern_version)
  local legacy = project("legacy", legacy_version)

  -- An older tsc comes first on PATH, so a global tsc of the host serves no project.
  local separator = windows and ";" or ":"
  local old_bin = vim.fs.joinpath(workspace, "old-bin")
  if windows then
    write({ "@echo Version 5.0.0" }, old_bin, "tsc.cmd")
  else
    assert(vim.uv.fs_chmod(write({ "#!/bin/sh", "echo Version 5.0.0" }, old_bin, "tsc"), 493))
  end

  vim.env.PATH = old_bin .. separator .. vim.env.PATH

  require("orbit").setup()
  local owner = require("orbit.modules.lsp").spec()[1]
  for name in pairs(owner.opts.servers) do
    owner.opts.servers[name] = name == "tsc"
  end

  owner.config(owner, owner.opts)
  vim.cmd("filetype on")

  local buffer, client = open(vim.fs.joinpath(modern, "main.ts"))
  assert(client.server_info.version == modern_version, vim.inspect(client.server_info))
  local jsx, jsx_client = open(vim.fs.joinpath(modern, "view.jsx"))
  assert(vim.bo[jsx].filetype == "jsx", vim.bo[jsx].filetype)
  assert(jsx_client.id == client.id, "the package has two clients")
  print("PASS the TypeScript 7 of a package serves its .ts and .jsx files")

  wait(function()
    return vim.iter(vim.diagnostic.get(buffer)):any(function(item)
      return item.lnum == 2 and tostring(item.code) == "2322"
    end)
  end, "tsc did not report the type error")

  local labels = {}
  wait(function()
    local response = client:request_sync("textDocument/inlayHint", {
      textDocument = vim.lsp.util.make_text_document_params(buffer),
      range = { start = { line = 0, character = 0 }, ["end"] = { line = 3, character = 0 } },
    }, 10000, buffer)
    for _, hint in ipairs(response and response.result or {}) do
      local label = hint.label
      if type(label) == "table" then
        label = vim
          .iter(label)
          :map(function(part)
            return part.value
          end)
          :join("")
      end

      labels[vim.trim(label)] = true
    end

    return next(labels) ~= nil
  end, "tsc returned no inlay hints")
  assert(labels["left:"] and labels["right:"], "missing name hints: " .. vim.inspect(labels))
  print("PASS tsc reports a type error and parameter name hints")

  local codes = project_codes(modern)
  assert(codes["5102"] and codes["5108"], "a TypeScript 7 project hides: " .. vim.inspect(codes))

  vim.env.PATH = vim.fs.joinpath(modern, "node_modules", ".bin") .. separator .. vim.env.PATH
  local _, legacy_client = open(vim.fs.joinpath(legacy, "main.ts"))
  assert(legacy_client.id ~= client.id, "two projects share a client")
  assert(legacy_client.server_info.version == modern_version)
  print("PASS the tsc on PATH serves a project with TypeScript " .. legacy_version)

  codes = project_codes(legacy)
  assert(not codes["5102"] and not codes["5108"], "old project shows: " .. vim.inspect(codes))
  print("PASS only a TypeScript 7 project shows its removed options")
end, debug.traceback)

for _, client in ipairs(vim.lsp.get_clients()) do
  client:stop(true)
end

vim.wait(5000, function()
  return #vim.lsp.get_clients() == 0
end, 50)
vim.fn.delete(workspace, "rf")
assert(ok, tostring(err))
print("Real tsc integration tests passed.")
