-- Refuse an unsupported Neovim through every public setup entry point.
-- LuaLS cannot type the vim.fn.has double.
---@diagnostic disable: duplicate-set-field
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)

local orbit = require("orbit")

local function check(label, callback)
  local ok, err = xpcall(callback, debug.traceback)
  assert(ok, "FAIL " .. label .. ": " .. tostring(err))
  print("PASS " .. label)
end

check("a supported Neovim has no unsupported message", function()
  assert(orbit.unsupported() == nil, "this Neovim must be supported")
end)

check("an unsupported Neovim is refused with one line and no activation", function()
  local has = vim.fn.has
  vim.fn.has = function(feature)
    if feature == "nvim-0.12" then
      return 0
    end
    return has(feature)
  end

  local ok, err = xpcall(function()
    local message = orbit.unsupported()
    assert(type(message) == "string", "unsupported() must return a message")
    assert(not message:find("\n", 1, true), "the message must be one line")
    local version = vim.version()
    local running = string.format("%d.%d.%d", version.major, version.minor, version.patch)
    local start, finish = message:find(running, 1, true)
    assert(start, "the message must name the running version: " .. message)
    local rest = message:sub(1, start - 1) .. message:sub(finish + 1)
    assert(rest:find("0.12", 1, true), "the message must name the required version: " .. message)

    local applied, failure = pcall(orbit.setup)
    assert(
      not applied and failure == message,
      "setup must raise the message: " .. tostring(failure)
    )
    assert(orbit.get_config() == nil, "a refused setup must not activate")

    -- An unreadable settings file proves the refusal comes before the read.
    local settings = vim.fn.tempname() .. ".json"
    vim.fn.writefile({ "{ not json" }, settings)
    local loaded, reason = orbit.setup_from_file(settings)
    vim.fn.delete(settings)
    assert(
      loaded == false and reason == message,
      "setup_from_file must refuse before it reads settings: " .. tostring(reason)
    )
    assert(orbit.get_config() == nil, "a refused setup_from_file must not activate")
  end, debug.traceback)
  vim.fn.has = has
  assert(ok, err)

  orbit.setup()
  assert(orbit.get_config() ~= nil, "setup must work again on a supported Neovim")
end)
