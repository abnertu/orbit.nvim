-- Write doc/reference/keys.md from the commands and keys that the modules register.
-- Usage: nvim --headless -u NONE -l scripts/generate_keys.lua [--check]
local script = debug.getinfo(1, "S").source:sub(2)
local root = vim.fn.fnamemodify(script, ":p:h:h")
vim.opt.rtp:prepend(root)
vim.g.mapleader = " "

local command = arg[1]
assert(
  (command == nil or command == "--check") and arg[2] == nil,
  "usage: generate_keys.lua [--check]"
)

local path = vim.fs.joinpath(root, "doc", "reference", "keys.md")
local lines = vim.split(require("orbit.tooling.keys").generate(root), "\n", { plain = true })
lines[#lines] = nil

if command == "--check" then
  local ok, current = pcall(vim.fn.readfile, path)
  assert(
    ok and vim.deep_equal(current, lines),
    "doc/reference/keys.md is stale; run scripts/generate_keys.lua"
  )
  print("The reference of commands and keys is current.")
else
  assert(vim.fn.writefile(lines, path) == 0, "cannot write " .. path)
  print("Generated doc/reference/keys.md.")
end
