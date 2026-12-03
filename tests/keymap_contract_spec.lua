-- Protect the key layout contract across every mapping owner: description
-- casing, declared which-key groups and conflict-free prefixes.
-- LuaLS cannot type these test doubles, fake plugin shapes or values that earlier assertions check.
---@diagnostic disable: missing-parameter, param-type-mismatch
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local orbit = require("orbit")
local passed = 0

local function check(name, fn)
  local ok, err = xpcall(fn, debug.traceback)
  assert(ok, "FAIL " .. name .. "\n" .. tostring(err))
  passed = passed + 1
  print("PASS " .. name)
end

-- Proper nouns that may start a which-key group name in uppercase.
local proper_nouns = {}

local map_modes = { "n", "x", "s", "o", "i", "c", "t" }
local mode_aliases = {
  [""] = { "n", "x", "s", "o" },
  v = { "x", "s" },
  ["!"] = { "i", "c" },
  l = { "i", "c" },
}

---@param mode string|string[]|nil
---@return string[]
local function expand_modes(mode)
  local result = {}
  for _, item in ipairs(type(mode) == "table" and mode or { mode or "n" }) do
    vim.list_extend(result, mode_aliases[item] or { item })
  end
  return result
end

---@param lhs string
---@return string
local function physical(lhs)
  return (lhs:gsub("<[Ll][Ee][Aa][Dd][Ee][Rr]>", vim.g.mapleader or "\\"))
end

---Split a key sequence into key tokens, keeping <...> notation together.
---@param lhs string
---@return string[]
local function tokens(lhs)
  local result, index = {}, 1
  while index <= #lhs do
    local special = lhs:match("^<[^<>]+>", index)
    local token = special or lhs:sub(index, index)
    index = index + #token
    if special then
      token = ({ ["<space>"] = " ", ["<lt>"] = "<", ["<bslash>"] = "\\" })[special:lower()]
        or special:lower()
    end
    result[#result + 1] = token
  end
  return result
end

---@return table<string, string>
local function global_maps()
  local result = {}
  for _, mode in ipairs(map_modes) do
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      local identity = mode .. ":" .. map.lhs
      result[identity] = tostring(map.rhs) .. tostring(map.callback) .. tostring(map.desc)
    end
  end
  return result
end

-- Neovim's own mappings before any Orbit setup; Orbit's mappings are the difference.
local baseline = global_maps()

---@class Orbit.ContractKey
---@field mode string
---@field lhs string
---@field desc? string
---@field source string
---@field global boolean

---@type string?
local hangar_lhs

-- Run Hangar's Lazy config with a stand-in plugin, so its real key mapping
-- joins the inventory. A fresh owner models a fresh startup per inventory.
local function start_hangar()
  if hangar_lhs then
    pcall(vim.keymap.del, "n", hangar_lhs)
    hangar_lhs = nil
  end
  pcall(vim.api.nvim_del_user_command, "Hangar")
  package.loaded["orbit.modules.mason.hangar"] = nil
  package.loaded.hangar = { setup = function() end, open = function() end }
  for _, spec in ipairs(require("orbit.modules.mason").spec()) do
    if spec[1] == "Orbit-Lua/hangar.nvim" then
      spec.config()
      hangar_lhs = physical(assert(orbit.get_config()).modules.mason.hangar.key)
    end
  end
end

---@param opts? table
---@return {keys: Orbit.ContractKey[], groups: {lhs: string, name: string}[]}
local function inventory(opts)
  orbit.setup(opts)
  start_hangar()
  local keys = {}
  local function add(mode, lhs, desc, source, global)
    for _, item in ipairs(expand_modes(mode)) do
      keys[#keys + 1] =
        { mode = item, lhs = physical(lhs), desc = desc, source = source, global = global }
    end
  end

  for _, mode in ipairs(map_modes) do
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      local identity = mode .. ":" .. map.lhs
      local value = tostring(map.rhs) .. tostring(map.callback) .. tostring(map.desc)
      if baseline[identity] ~= value then
        add(mode, vim.fn.keytrans(map.lhsraw or map.lhs), map.desc, "setup", true)
      end
    end
  end

  local groups = {}
  local manifest =
    vim.json.decode(table.concat(vim.fn.readfile(root .. "/lua/orbit/modules/manifest.json"), "\n"))
  for _, name in ipairs(manifest.order) do
    local module = require("orbit.modules." .. name)
    if type(module.spec) == "function" then
      for _, spec in ipairs(module.spec()) do
        for _, key in ipairs(type(spec) == "table" and spec.keys or {}) do
          add(key.mode, key[1], key.desc, name .. " " .. spec[1], true)
        end
        local options = type(spec) == "table" and type(spec.opts) == "table" and spec.opts or {}
        for lhs, value in pairs(type(options.keymaps) == "table" and options.keymaps or {}) do
          if type(value) == "table" then
            add(value.mode, lhs, value.desc, name .. " " .. spec[1] .. " buffer", false)
          end
        end
        if spec[1] == "folke/which-key.nvim" then
          for _, group in ipairs(options.spec or {}) do
            groups[#groups + 1] = { lhs = physical(group[1]), name = group.group }
          end
        end
      end
    end
  end

  return { keys = keys, groups = groups }
end

---@param text string
---@return string?
local function first_letter(text)
  return text:match("%a")
end

check("leaf descriptions start with an uppercase letter", function()
  local failures = {}
  for _, key in ipairs(inventory().keys) do
    local letter = key.desc and first_letter(key.desc)
    if not letter or letter ~= letter:upper() then
      failures[#failures + 1] =
        string.format("%s %q (%s): %s", key.mode, key.lhs, key.source, tostring(key.desc))
    end
  end
  assert(#failures == 0, "invalid leaf descriptions:\n" .. table.concat(failures, "\n"))
end)

check("group names are lowercase unless they are proper nouns", function()
  local failures = {}
  for _, group in ipairs(inventory().groups) do
    local letter = first_letter(group.name)
    if not letter or (letter ~= letter:lower() and not proper_nouns[group.name]) then
      failures[#failures + 1] = string.format("%q: %s", group.lhs, group.name)
    end
  end
  assert(#failures == 0, "invalid group names:\n" .. table.concat(failures, "\n"))
end)

check("every leader prefix with children is a declared group", function()
  local result = inventory()
  local leader = tokens(vim.g.mapleader)[1]
  local declared = {}
  for _, group in ipairs(result.groups) do
    declared[table.concat(tokens(group.lhs))] = true
  end
  local failures, seen = {}, {}
  for _, key in ipairs(result.keys) do
    local list = tokens(key.lhs)
    if key.global and list[1] == leader and #list > 2 then
      for length = 2, #list - 1 do
        local prefix = table.concat(list, "", 1, length)
        if not declared[prefix] and not seen[prefix] then
          seen[prefix] = true
          failures[#failures + 1] = string.format("%q (from %q)", prefix, key.lhs)
        end
      end
    end
  end
  assert(#failures == 0, "undeclared leader groups:\n" .. table.concat(failures, "\n"))
end)

check("no global mapping is a strict prefix of another in the same mode", function()
  local by_mode = {}
  for _, key in ipairs(inventory().keys) do
    if key.global then
      by_mode[key.mode] = by_mode[key.mode] or {}
      by_mode[key.mode][table.concat(tokens(key.lhs), "\0") .. "\0"] = key.lhs
    end
  end
  local failures = {}
  for mode, sequences in pairs(by_mode) do
    for short, short_lhs in pairs(sequences) do
      for long, long_lhs in pairs(sequences) do
        if #long > #short and long:sub(1, #short) == short then
          failures[#failures + 1] = string.format("%s %q shadows %q", mode, short_lhs, long_lhs)
        end
      end
    end
  end
  table.sort(failures)
  assert(#failures == 0, "prefix conflicts:\n" .. table.concat(failures, "\n"))
end)

---@param items table[]
---@param found? string[]
---@return string[]
local function menu_leader_keys(items, found)
  found = found or {}
  for _, item in ipairs(items) do
    if type(item.rtxt) == "string" and item.rtxt:lower():find("^<leader>") then
      found[#found + 1] = item.rtxt
    end
    menu_leader_keys(item.items or {}, found)
  end
  return found
end

for _, case in ipairs({
  { name = "default keys" },
  {
    name = "custom keys",
    opts = {
      modules = { formatter = { key = "<leader>cF" }, mason = { hangar = { key = "<leader>cM" } } },
    },
  },
}) do
  check("context menu leader items name declared mappings with " .. case.name, function()
    local declared = {}
    for _, key in ipairs(inventory(case.opts).keys) do
      if key.global and key.mode == "n" then
        declared[table.concat(tokens(key.lhs))] = true
      end
    end
    local source = { win = vim.api.nvim_get_current_win(), buf = vim.api.nvim_get_current_buf() }
    local failures = {}
    for _, lhs in ipairs(menu_leader_keys(require("orbit.modules.menu.items").general(source))) do
      if not declared[table.concat(tokens(physical(lhs)))] then
        failures[#failures + 1] = lhs
      end
    end
    assert(#failures == 0, "menu items send unmapped keys:\n" .. table.concat(failures, "\n"))
  end)
end

print(string.format("%d key layout contract tests passed.", passed))
