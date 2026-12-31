-- Specialist providers own their own registration; no generic vim.lsp.enable().
local M = {}

---Select only a unique solution belonging to the known Roslyn targets.
---@param targets string[]
---@return string?
function M.choose_target(targets)
  if type(targets) ~= "table" or #targets == 0 then
    return
  end

  local root = vim.fs.root(targets[1], ".git")
  if not root then
    return
  end

  local match
  for name, kind in vim.fs.dir(root) do
    if kind == "file" and name:match("%.sln$") then
      if match then
        return
      end

      match = vim.fs.normalize(vim.fs.joinpath(root, name))
    end
  end

  if not match then
    return
  end

  for _, target in ipairs(targets) do
    if vim.fs.normalize(target) == match then
      return target
    end
  end
end

return M
