-- Specialist LSP providers have independent activation and diagnostics contracts.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: duplicate-set-field, missing-fields, missing-parameter, need-check-nil
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local orbit = require("orbit")
local owner = require("orbit.modules.lsp_providers")
local runtime = require("orbit.modules.lsp_providers.runtime")
local passed = 0
local function check(name, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. name .. "\n" .. tostring(err))
  passed = passed + 1
  print("PASS " .. name)
end

check("provider import is inert and is independent of generic LSP", function()
  assert(#owner.spec() == 0)
  orbit.setup()
  local specs = owner.spec()
  assert(#specs == 1)
  assert(specs[1][1] == "seblyng/roslyn.nvim")
  assert(specs[1].ft[1] == "cs")
  assert(specs[1].event[1] == "BufReadPre *.cs")
  assert(specs[1].opts.filewatching == "roslyn")
  assert(type(specs[1].opts.choose_target) == "function")
end)

check("Roslyn selects one matching solution and rejects ambiguous targets", function()
  local project = vim.fn.tempname()
  vim.fn.mkdir(vim.fs.joinpath(project, ".git"), "p")
  local first = vim.fs.joinpath(project, "First.sln")
  local second = vim.fs.joinpath(project, "Second.sln")
  vim.fn.writefile({ "" }, first)
  assert(runtime.choose_target({ first }) == first)
  assert(runtime.choose_target({ vim.fs.joinpath(project, "Other.sln") }) == nil)
  vim.fn.writefile({ "" }, second)
  assert(runtime.choose_target({ first, second }) == nil)
  vim.fn.delete(project, "rf")
  assert(runtime.choose_target({}) == nil)
end)

check("Roslyn prefers the repository solution in a Git worktree", function()
  local project = vim.fn.tempname()
  vim.fn.mkdir(vim.fs.joinpath(project, "src"), "p")
  vim.fn.writefile({ "gitdir: elsewhere" }, vim.fs.joinpath(project, ".git"))
  local root_solution = vim.fs.joinpath(project, "Root.sln")
  local nested_solution = vim.fs.joinpath(project, "src", "Nested.sln")
  vim.fn.writefile({ "" }, root_solution)
  vim.fn.writefile({ "" }, nested_solution)
  assert(runtime.choose_target({ nested_solution, root_solution }) == root_solution)
  vim.fn.delete(project, "rf")
end)

check("provider options are restart-only and invalid keys are rejected", function()
  local current = orbit.get_config()
  local ok, err = pcall(orbit.setup, {
    modules = {
      lsp_providers = { unsupported = true },
    },
  })
  assert(not ok and tostring(err):find("unsupported", 1, true))
  assert(vim.deep_equal(orbit.get_config(), current))
  orbit.setup({ modules = { lsp_providers = { roslyn = false } } })
  assert(orbit.get_config().modules.lsp_providers.roslyn)
  assert(orbit.get_pending_restart()["orbit.modules.lsp_providers.roslyn"] == false)
end)

print(string.format("%d specialist LSP provider tests passed.", passed))
