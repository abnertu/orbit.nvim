-- Verify manifest-owned which-key behavior without importing upstream plugins.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: assign-type-mismatch, need-check-nil, param-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local orbit = require("orbit")
local guide = require("orbit.modules.keyguide")
local passed = 0

local function check(name, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. name .. "\n" .. tostring(err))
  passed = passed + 1
  print("PASS " .. name)
end

check("manifest setup does not import which-key", function()
  assert(#guide.spec() == 0)
  orbit.setup()
  assert(package.loaded["which-key"] == nil)
  local spec = guide.spec()[1]
  assert(spec and spec[1] == "folke/which-key.nvim")
  assert(spec.event == "VeryLazy" and spec.cmd == "WhichKey")
  assert(spec.opts.preset == "helix")
  assert(spec.opts.win.border == "rounded")
end)

check("configuration callback is the only external import boundary", function()
  local calls = 0
  package.preload["which-key"] = function()
    return {
      setup = function(opts)
        calls = calls + 1
        assert(opts.preset == "helix")
        assert(opts.win.border == "rounded")
        local declared = guide.spec()[1].opts.spec
        for index, group in ipairs(declared) do
          assert(vim.deep_equal(opts.spec[index], group))
        end
        -- Mapping icons from the owning modules follow the groups.
        assert(#opts.spec > #declared)
      end,
    }
  end
  local spec = guide.spec()[1]
  spec.config(nil, spec.opts)
  assert(calls == 1)
  package.loaded["which-key"] = nil
  package.preload["which-key"] = nil
end)

check("disabled owner and snapshot restore preserve specification", function()
  local snapshot = guide.capture()
  guide.setup({ enabled = false })
  assert(#guide.spec() == 0)
  guide.restore(snapshot)
  assert(#guide.spec() == 1)
  assert(guide.spec()[1].opts.preset == "helix")
end)

check("invalid owner metadata is rejected", function()
  local ok, err = pcall(guide.setup, { preset = "invalid" })
  assert(not ok and tostring(err):find("preset", 1, true), tostring(err))
  assert(#guide.spec() == 1)
end)

print(string.format("%d which-key guide tests passed.", passed))
