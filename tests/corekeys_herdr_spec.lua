-- The window keys leave Neovim at its edge inside a Herdr pane, and only there.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)

local orbit = require("orbit")
local windows = vim.fn.has("win32") == 1
local directory = vim.fn.tempname()
assert(vim.fn.mkdir(directory, "p") == 1)
local calls = vim.fs.joinpath(directory, "calls")
local herdr = vim.fs.joinpath(directory, windows and "herdr.cmd" or "herdr")
vim.fn.writefile(
  windows and { "@echo %*>>" .. '"%~dp0calls"' }
    or { "#!/bin/sh", 'echo "$*" >>"$(dirname "$0")/calls"' },
  herdr
)
assert(windows or vim.fn.setfperm(herdr, "rwx------") == 1)

---@param keys string
local function press(keys)
  vim.api.nvim_feedkeys(vim.keycode(keys), "mx", false)
end

---@return string[]
local function recorded()
  return vim.fn.filereadable(calls) == 1 and vim.tbl_map(vim.trim, vim.fn.readfile(calls)) or {}
end

---@param pane? string
---@param binary? string
local function start(pane, binary)
  orbit.setup({ modules = { corekeys = { enabled = false } } })
  vim.env.HERDR_PANE_ID = pane
  vim.env.HERDR_BIN_PATH = binary
  orbit.setup()
  vim.cmd("silent! only")
  vim.cmd("vsplit | vsplit")
  vim.cmd("1wincmd w")
end

-- Inside a pane, the keys move between windows first and take a count.
start("w1:p1", herdr)
press("<C-l>")
assert(vim.fn.winnr() == 2)
press("<C-h>")
press("2<C-l>")
assert(vim.fn.winnr() == 3, "a count must move across windows")
press("9<C-h>")
assert(vim.fn.winnr() == 1, "a count past the edge must stop at the last window")

vim.wait(200)
assert(#recorded() == 0, "a move between windows called Herdr")

for key, direction in pairs({ ["<C-h>"] = "left", ["<C-j>"] = "down", ["<C-k>"] = "up" }) do
  vim.fn.delete(calls)
  press(key)
  assert(
    vim.wait(5000, function()
      return #recorded() > 0
    end, 10),
    "no call at the edge for " .. key
  )
  assert(
    vim.deep_equal(recorded(), { "pane focus --direction " .. direction .. " --current" }),
    vim.inspect(recorded())
  )
end

vim.cmd("3wincmd w")
vim.fn.delete(calls)
press("<C-l>")
assert(vim.wait(5000, function()
  return #recorded() > 0
end, 10))
assert(recorded()[1] == "pane focus --direction right --current", vim.inspect(recorded()))

-- An upgrade can remove the path that Herdr gave to the pane. Windows starts
-- a bare name only as an .exe file, so the fake .cmd cannot prove it there.
local path = vim.env.PATH
vim.env.PATH = directory .. (windows and ";" or ":") .. path
start("w1:p1", vim.fs.joinpath(directory, "missing"))
vim.fn.delete(calls)
press("<C-h>")
assert(windows or vim.wait(5000, function()
  return #recorded() > 0
end, 10), "no call through PATH")
vim.env.PATH = directory .. "-empty"

-- A Herdr that cannot start raises no error and moves nothing.
start("w1:p1", vim.fs.joinpath(directory, "missing"))
vim.v.errmsg = ""
press("<C-h>")
assert(vim.v.errmsg == "" and vim.fn.winnr() == 1, vim.v.errmsg)
vim.env.PATH = path

-- Outside Herdr, an edge stays an edge.
vim.fn.delete(calls)
start(nil, herdr)
press("<C-h>")
press("<C-l>")
assert(vim.fn.winnr() == 2)
vim.wait(200)
assert(#recorded() == 0, "Orbit called Herdr outside a pane")

vim.fn.delete(directory, "rf")
print("PASS window keys hand over to Herdr at the edge")
