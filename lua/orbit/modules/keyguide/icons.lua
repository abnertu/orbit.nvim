-- Collect which-key icons from the modules that own each mapping.
-- Lazy key entries carry an `icon` field, and modules that set mappings
-- outside Lazy return their icons from `keyguide()`.
local M = {}

---@alias Orbit.KeyguideIcon {[1]: string, mode?: string|string[], icon: string}

---@param specs LazySpec
---@param entries Orbit.KeyguideIcon[]
local function collect(specs, entries)
  for _, spec in ipairs(type(specs) == "table" and specs or {}) do
    if type(spec) == "table" then
      local keys = spec.keys
      if type(keys) == "table" then
        for _, key in ipairs(keys) do
          if type(key) == "table" then
            ---@cast key Orbit.KeyguideIcon
            if key.icon then
              entries[#entries + 1] = { key[1], mode = key.mode, icon = key.icon }
            end
          end
        end
      end
      collect(spec.dependencies, entries)
      collect(spec, entries)
    end
  end
end

---@return Orbit.KeyguideIcon[]
function M.collect()
  local path = assert(
    vim.api.nvim_get_runtime_file("lua/orbit/modules/manifest.json", false)[1],
    "orbit.nvim module manifest is missing"
  )
  local manifest = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  ---@type Orbit.KeyguideIcon[]
  local entries = {}
  for _, name in ipairs(manifest.order) do
    local module = require("orbit.modules." .. name)
    if type(module.spec) == "function" then
      collect(module.spec(), entries)
    end
    if type(module.keyguide) == "function" then
      vim.list_extend(entries, module.keyguide())
    end
  end
  return entries
end

---Copy Lazy specs without the `icon` fields, which `vim.keymap.set` rejects.
---@param specs LazySpec
---@return LazySpec
function M.strip(specs)
  if type(specs) ~= "table" then
    return specs
  end
  local copy = {}
  for field, value in pairs(specs) do
    if field == "keys" and type(value) == "table" then
      local keys = {}
      for index, key in ipairs(value) do
        if type(key) == "table" and key.icon ~= nil then
          key = vim.tbl_extend("force", {}, key)
          key.icon = nil
        end
        keys[index] = key
      end
      copy[field] = keys
    elseif (type(field) == "number" or field == "dependencies") and type(value) == "table" then
      copy[field] = M.strip(value)
    else
      copy[field] = value
    end
  end
  return copy
end

return M
