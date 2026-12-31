-- Run the real TypeScript servers through Orbit's native LSP owner: `tsc` of
-- TypeScript 7, and typescript-language-server for TypeScript 5.
-- Requires Git, network, Node.js and npm; missing tools fail the test.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: missing-parameter, need-check-nil, param-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local windows = vim.fn.has("win32") == 1
local lock = dofile(root .. "/tests/support/live_lock.lua")
local workspace = vim.fn.tempname() .. " live tsc with spaces"

---@param argvs string[][]
---@param directories string[]
local function run_all(argvs, directories)
  local jobs = {}
  for index, argv in ipairs(argvs) do
    jobs[index] = vim.system(argv, { text = true, timeout = 300000, cwd = directories[index] })
  end

  for index, job in ipairs(jobs) do
    local result = job:wait()
    local output = (result.stderr or "") .. (result.stdout or "")
    assert(result.code == 0, vim.inspect(argvs[index]) .. " failed: " .. output)
  end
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

---@param packages table<string, string> The npm package of each directory.
local function install(packages)
  local argvs, directories = {}, {}
  for directory, name in pairs(packages) do
    write({ "{}" }, directory, "package.json")
    directories[#directories + 1] = directory
    -- cmd.exe drops the quotes around npm.cmd when another argument has spaces.
    argvs[#argvs + 1] = {
      windows and "npm.cmd" or "npm",
      "install",
      "--no-audit",
      "--no-fund",
      "--no-package-lock",
      name,
    }
  end

  run_all(argvs, directories)
end

local SOURCE = {
  "function add(left: number, right: number) { return left + right; }",
  "const total = add(1, 2);",
  "const wrong: string = total;",
}

---@param file string
---@param server "tsc"|"ts_ls"
---@return integer buffer
---@return vim.lsp.Client client
local function open(file, server)
  vim.cmd.edit(vim.fn.fnameescape(file))
  local buffer = vim.api.nvim_get_current_buf()
  wait(function()
    local client = vim.lsp.get_clients({ bufnr = buffer })[1]
    return client ~= nil and client.initialized
  end, "no server attached to " .. file)
  local clients = vim.lsp.get_clients({ bufnr = buffer })
  assert(#clients == 1 and clients[1].name == server, file .. " has " .. clients[1].name)
  return buffer, clients[1]
end

---Return the error codes of every buffer below a directory, after one code arrived.
---@param directory string
---@param expected string
---@return string[]
local function error_codes(directory, expected)
  local codes
  wait(function()
    codes = {}
    for _, item in ipairs(vim.diagnostic.get(nil, { severity = vim.diagnostic.severity.ERROR })) do
      local name = vim.fs.normalize(vim.api.nvim_buf_get_name(item.bufnr)):lower()
      if vim.startswith(name, vim.fs.normalize(directory):lower() .. "/") then
        codes[#codes + 1] = tostring(item.code)
      end
    end

    return vim.list_contains(codes, expected)
  end, "no error " .. expected .. " below " .. directory)
  table.sort(codes)
  return codes
end

---Check the parameter names that the server hints in SOURCE.
---@param client vim.lsp.Client
---@param buffer integer
local function check_hints(client, buffer)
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
  end, client.name .. " returned no inlay hints")
  assert(labels["left:"] and labels["right:"], "missing name hints: " .. vim.inspect(labels))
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

  local modern = vim.fs.joinpath(workspace, "mixed", "packages", "modern")
  local old = vim.fs.joinpath(workspace, "mixed", "packages", "old")
  local bridge = vim.fs.joinpath(workspace, "bridge")
  local legacy = vim.fs.joinpath(workspace, "legacy")
  local older = vim.fs.joinpath(workspace, "older")
  local server = vim.fs.joinpath(workspace, "server")
  install({
    [modern] = "typescript@7.0.2",
    [old] = "typescript@5.9.3",
    [bridge] = "typescript@6.0.3",
    [legacy] = "typescript@5.9.3",
    [older] = "typescript@5.8.3",
    [server] = "typescript-language-server@6.1.0",
  })
  -- The packages of the mixed workspace share the lockfile of its root.
  for _, name in ipairs({ "mixed", "bridge", "legacy", "older" }) do
    write({ "{}" }, workspace, name, "package-lock.json")
  end

  -- TypeScript 7 removed baseUrl (5102) and node resolution (5108).
  -- Each version reports the unknown option, so its error marks a finished report.
  for _, package in ipairs({ modern, bridge }) do
    write({
      '{ "compilerOptions": { "strict": true, "allowJs": true, "jsx": "preserve", "types": [],',
      '  "baseUrl": ".", "moduleResolution": "node", "orbitUnknown": true } }',
    }, package, "tsconfig.json")
  end

  write({
    '{ "compilerOptions": { "strict": true, "allowJs": true, "jsx": "preserve",',
    '  "module": "esnext", "moduleResolution": "bundler", "types": [] } }',
  }, old, "tsconfig.json")
  for _, package in ipairs({ modern, old, bridge, older }) do
    write(SOURCE, package, "main.ts")
    write({ "export const orbitView = 1;" }, package, "view.jsx")
  end

  -- TypeScript 7 rejects each option, the import and the null of this project.
  write({
    '{ "compilerOptions": { "target": "es5", "module": "commonjs",',
    '  "moduleResolution": "node", "baseUrl": "." } }',
  }, legacy, "tsconfig.json")
  write({ "export function greet(name) { return name; }" }, legacy, "lib", "util.ts")
  write({
    'import { greet } from "lib/util";',
    "let text: string = null;",
    "export const result = greet(text);",
    'export const wrong: number = "text";',
  }, legacy, "src", "main.ts")

  -- An older tsc comes first on PATH, so a global tsc of the host serves no project.
  local separator = windows and ";" or ":"
  local old_bin = vim.fs.joinpath(workspace, "old-bin")
  if windows then
    write({ "@echo Version 5.0.0" }, old_bin, "tsc.cmd")
  else
    assert(vim.uv.fs_chmod(write({ "#!/bin/sh", "echo Version 5.0.0" }, old_bin, "tsc"), 493))
  end

  local function prepend_path(directory)
    vim.env.PATH = directory .. separator .. vim.env.PATH
  end

  prepend_path(old_bin)
  prepend_path(vim.fs.joinpath(server, "node_modules", ".bin"))

  ---@type table<integer, string>
  local versions = {}
  vim.lsp.handlers["$/typescriptVersion"] = function(_, result, context)
    versions[context.client_id] = result.version
  end

  require("orbit").setup()
  local owner = require("orbit.modules.lsp").spec()[1]
  for name in pairs(owner.opts.servers) do
    owner.opts.servers[name] = name == "tsc" or name == "ts_ls"
  end

  owner.config(owner, owner.opts)
  vim.cmd("filetype on")

  local buffer, client = open(vim.fs.joinpath(modern, "main.ts"), "tsc")
  assert(client.server_info.version == "7.0.2", vim.inspect(client.server_info))
  local jsx, jsx_client = open(vim.fs.joinpath(modern, "view.jsx"), "tsc")
  assert(vim.bo[jsx].filetype == "jsx", vim.bo[jsx].filetype)
  assert(jsx_client.id == client.id, "the package has two clients")
  error_codes(modern, "2322")
  check_hints(client, buffer)
  print("PASS the TypeScript 7 of a package serves its .ts and .jsx files")

  local codes = error_codes(modern, "5023")
  assert(
    vim.list_contains(codes, "5102") and vim.list_contains(codes, "5108"),
    "a TypeScript 7 project hides its removed options: " .. vim.inspect(codes)
  )
  prepend_path(vim.fs.joinpath(modern, "node_modules", ".bin"))
  local _, bridge_client = open(vim.fs.joinpath(bridge, "main.ts"), "tsc")
  assert(bridge_client.id ~= client.id, "two projects share a client")
  assert(bridge_client.server_info.version == "7.0.2")
  codes = error_codes(bridge, "5023")
  assert(
    not vim.list_contains(codes, "5102") and not vim.list_contains(codes, "5108"),
    "a TypeScript 6 project shows removed options: " .. vim.inspect(codes)
  )
  print("PASS the tsc on PATH serves TypeScript 6 without its removed options")

  local old_buffer, old_client = open(vim.fs.joinpath(old, "main.ts"), "ts_ls")
  -- A type error marks a loaded project. Before that, a syntax server answers.
  error_codes(old, "2322")
  assert(versions[old_client.id] == "5.9.3", vim.inspect(versions))
  check_hints(old_client, old_buffer)
  local _, old_jsx_client = open(vim.fs.joinpath(old, "view.jsx"), "ts_ls")
  assert(old_jsx_client.id == old_client.id, "the TypeScript 5 package has two clients")
  vim.api.nvim_buf_set_lines(old_buffer, -1, -1, false, { "orbitVi" })
  local item
  wait(function()
    local response = old_client:request_sync("textDocument/completion", {
      textDocument = vim.lsp.util.make_text_document_params(old_buffer),
      position = { line = #SOURCE, character = 7 },
    }, 10000, old_buffer)
    local list = response and response.result or {}
    item = vim.iter(list.items or list):find(function(candidate)
      return candidate.label == "orbitView"
    end)
    return item ~= nil
  end, "ts_ls did not offer the export of another file")
  local resolved = old_client:request_sync("completionItem/resolve", item, 10000, old_buffer)
  local edits = resolved.result.additionalTextEdits
  assert(edits and edits[1].newText:find("import", 1, true), vim.inspect(resolved))
  print("PASS TypeScript 5 beside TypeScript 7 has its own server, hints and auto-imports")

  open(vim.fs.joinpath(legacy, "src", "main.ts"), "ts_ls")
  codes = error_codes(legacy, "2322")
  assert(vim.deep_equal(codes, { "2322" }), "errors of another version: " .. vim.inspect(codes))
  print("PASS a TypeScript 5 project shows only the error of its own compiler")

  local _, older_client = open(vim.fs.joinpath(older, "main.ts"), "ts_ls")
  error_codes(older, "2322")
  assert(versions[older_client.id] == "5.8.3", vim.inspect(versions))
  print("PASS each TypeScript 5 project uses its own version")
end, debug.traceback)

for _, client in ipairs(vim.lsp.get_clients()) do
  client:stop(true)
end

vim.wait(5000, function()
  return #vim.lsp.get_clients() == 0
end, 50)
vim.fn.delete(workspace, "rf")
assert(ok, tostring(err))
print("Real TypeScript server integration tests passed.")
