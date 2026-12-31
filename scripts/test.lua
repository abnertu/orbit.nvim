-- Run Orbit test groups. Each suite runs in its own Neovim process with
-- private XDG state, data and cache directories, so no test touches the
-- user's real Neovim directories.
-- Usage: nvim --headless -u NONE -l scripts/test.lua test|live|schema [pattern]
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local group, pattern = arg[1], arg[2]
local ci = vim.env.GITHUB_ACTIONS == "true"

-- In a Herdr pane, a window key of a suite would move the user's real focus.
for name in pairs(vim.fn.environ()) do
  if vim.startswith(name, "HERDR_") then
    vim.env[name] = nil
  end
end

---@class Orbit.TestSuite
---@field name string
---@field argv string[]

---@param file string
---@param before? string[] Neovim arguments before -l.
---@param after? string[] Script arguments.
---@return Orbit.TestSuite
local function suite(file, before, after)
  local argv = { vim.v.progpath, "--headless", "-u", "NONE" }
  vim.list_extend(argv, before or {})
  vim.list_extend(argv, { "-l", file })
  vim.list_extend(argv, after or {})
  return { name = file, argv = argv }
end

---@param prefix "live"|"other"
---@return Orbit.TestSuite[]
local function specs(prefix)
  local found = {}
  for name, kind in vim.fs.dir(vim.fs.joinpath(root, "tests")) do
    local live = name:match("^live_.+_spec%.lua$") ~= nil
    if kind == "file" and name:match("_spec%.lua$") and live == (prefix == "live") then
      found[#found + 1] = name
    end
  end

  table.sort(found)
  return vim.tbl_map(function(name)
    return suite("tests/" .. name)
  end, found)
end

---@type table<string, fun(): Orbit.TestSuite[]>
local groups = {
  schema = function()
    return {
      suite("scripts/generate_schema.lua", nil, { "--check" }),
      suite("scripts/generate_keys.lua", nil, { "--check" }),
      suite("tests/schema_spec.lua"),
      suite("tests/settings_spec.lua"),
    }
  end,
  test = function()
    local list = specs("other")
    list[#list + 1] = suite("tests/smoke.lua", { "--cmd", "set rtp^=." })
    return list
  end,
  live = function()
    return specs("live")
  end,
}

assert(groups[group], "usage: scripts/test.lua test|live|schema [pattern]")
local list = groups[group]()
if pattern then
  list = vim.tbl_filter(function(item)
    return item.name:find(pattern, 1, true) ~= nil
  end, list)
end

assert(#list > 0, "no suites match " .. tostring(pattern))

local sandbox = vim.fn.tempname() .. "-orbit-tests"

---@param index integer
---@return table<string, string>
local function private_env(index)
  local home = vim.fs.joinpath(sandbox, tostring(index))
  local env = {}
  for _, name in ipairs({ "state", "data", "cache", "config" }) do
    local directory = vim.fs.joinpath(home, name)
    assert(vim.fn.mkdir(directory, "p") == 1, "cannot create " .. directory)
    env["XDG_" .. name:upper() .. "_HOME"] = directory
  end

  return env
end

-- The dev module installs telemetry.lua through Lazy. Without that
-- checkout, as in CI, the loop below keeps the plain report.
local telemetry_root = vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "telemetry.lua")
if vim.uv.fs_stat(vim.fs.joinpath(telemetry_root, "lua", "telemetry", "init.lua")) then
  vim.opt.rtp:prepend(telemetry_root)
  local telemetry = require("telemetry")
  ---@type Telemetry.Suite[]
  local suites = {}
  for index, item in ipairs(list) do
    suites[index] = {
      name = item.name,
      argv = item.argv,
      cwd = root,
      env = private_env(index),
      timeout = (group == "live" and 1800 or 300) * 1000,
    }
  end

  local result = telemetry.run({ title = group, suites = suites })
  vim.fn.delete(sandbox, "rf")
  telemetry.exit(result)
end

-- Windows reports this code when it cannot initialize a new process.
local WINDOWS_START_FAILURE = 0xC0000142

---Count the live Windows processes by name. This reads them in-process, because
---no other tool can start after this failure.
---@return string
local function windows_processes()
  local ffi = require("ffi")
  ffi.cdef([[
    typedef struct {
      uint32_t size, usage, pid;
      uintptr_t heap;
      uint32_t module, threads, parent;
      int32_t priority;
      uint32_t flags;
      char name[260];
    } OrbitProcessEntry;
    void *CreateToolhelp32Snapshot(uint32_t flags, uint32_t pid);
    int Process32First(void *snapshot, OrbitProcessEntry *entry);
    int Process32Next(void *snapshot, OrbitProcessEntry *entry);
    int CloseHandle(void *handle);
  ]])
  local snapshot = ffi.C.CreateToolhelp32Snapshot(2, 0) -- TH32CS_SNAPPROCESS
  local entry = ffi.new("OrbitProcessEntry")
  entry.size = ffi.sizeof(entry)
  local total, counts = 0, {}
  local more = ffi.C.Process32First(snapshot, entry)
  while more ~= 0 do
    local name = ffi.string(entry.name)
    total, counts[name] = total + 1, (counts[name] or 0) + 1
    more = ffi.C.Process32Next(snapshot, entry)
  end

  ffi.C.CloseHandle(snapshot)
  local names = vim.tbl_keys(counts)
  table.sort(names, function(a, b)
    return counts[a] == counts[b] and a < b or counts[a] > counts[b]
  end)
  return total
    .. " live processes: "
    .. table.concat(
      vim.tbl_map(function(name)
        return name .. "=" .. counts[name]
      end, names),
      " "
    )
end

local failed = {}
local start_failure_reported = false
for index, item in ipairs(list) do
  local env = private_env(index)
  io.stdout:write((ci and "::group::" or "== ") .. item.name .. "\n")
  io.stdout:flush()
  local started = vim.uv.hrtime()
  local result = vim
    .system(item.argv, {
      cwd = root,
      env = env,
      stdout = function(_, data)
        if data then
          io.stdout:write(data)
        end
      end,
      stderr = function(_, data)
        if data then
          io.stderr:write(data)
        end
      end,
    })
    :wait()
  io.stdout:write(
    string.format(
      "%s %s (%.1fs)%s\n",
      result.code == 0 and "ok" or "FAILED",
      item.name,
      (vim.uv.hrtime() - started) / 1e9,
      result.code == 0 and "" or string.format(" exit=%d signal=%d", result.code, result.signal)
    )
  )
  if ci then
    io.stdout:write("::endgroup::\n")
  end

  if result.code == WINDOWS_START_FAILURE and not start_failure_reported then
    start_failure_reported = true
    io.stdout:write(
      (ci and "::error::" or "")
        .. "Windows could not start a process (0xC0000142). "
        .. "The first failure can be in the suite before "
        .. item.name
        .. ". "
        .. windows_processes()
        .. "\n"
    )
  end

  if result.code ~= 0 then
    failed[#failed + 1] = item.name
    if ci then
      io.stdout:write("::error::" .. item.name .. " failed\n")
    end
  end
end

vim.fn.delete(sandbox, "rf")

io.stdout:write(string.format("%d of %d %s suites passed.\n", #list - #failed, #list, group))
if #failed > 0 then
  io.stderr:write("Failed: " .. table.concat(failed, ", ") .. "\n")
  os.exit(1)
end
