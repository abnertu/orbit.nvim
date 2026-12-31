-- Serve TypeScript and JavaScript through `tsc --lsp`, which needs TypeScript 7.
-- nvim-lspconfig starts `node_modules/.bin/tsc` without its Windows extension and fails there.
local M = {}

local ROOT_MARKERS = {
  "package-lock.json",
  "yarn.lock",
  "pnpm-lock.yaml",
  "bun.lockb",
  "bun.lock",
  ".git",
}

-- TypeScript 7 reports an option (5102) or an option value (5108) that it removed.
local REMOVED_OPTION = { ["5102"] = true, ["5108"] = true }

---@type table<string, string[]> The server command of each project root.
local commands = {}
local warned = false
---@type {identity: string, major: integer}? The last `tsc` on PATH that gave its version.
local probed

---Find the TypeScript that a file resolves to inside its project.
---@param path string
---@param root string
---@return string? directory
---@return integer? major
local function project_typescript(path, root)
  for directory in vim.fs.parents(path) do
    -- Both are parents of one file, so the length compares them without a case rule.
    if #directory < #root then
      return
    end

    local package = vim.fs.joinpath(directory, "node_modules", "typescript")
    local file = io.open(vim.fs.joinpath(package, "package.json"), "rb")
    if file then
      local text = file:read("*a")
      file:close()
      local ok, manifest = pcall(vim.json.decode, text)
      local text_version = ok and type(manifest) == "table" and manifest.version
      local version = type(text_version) == "string" and vim.version.parse(text_version)
      if version then
        return package, version.major
      end
    end
  end
end

---Return the major version of a `tsc`, which starts Node.js. The version stays
---until the file changes. A symlink can move between files with equal times.
---@param command string
---@return integer?
local function command_major(command)
  local real = vim.uv.fs_realpath(command)
  local stat = real and vim.uv.fs_stat(real)
  if not stat then
    return
  end

  local identity = vim.inspect({ real, stat.size, stat.mtime, stat.ctime })
  if probed and probed.identity == identity then
    return probed.major
  end

  local ok, result = pcall(function()
    return vim.system({ command, "--version" }, { text = true, timeout = 10000 }):wait()
  end)
  local version = ok and result.code == 0 and vim.version.parse(result.stdout or "")
  if version then
    probed = { identity = identity, major = version.major }
    return version.major
  end
end

---@param path string
---@param root string
---@return string[]? command
local function select_command(path, root)
  local package, major = project_typescript(path, root)
  if package and major >= 7 and vim.fn.executable("node") == 1 then
    return { "node", vim.fs.joinpath(package, "bin", "tsc"), "--lsp", "--stdio" }
  end

  local global = vim.fn.exepath("tsc")
  if global ~= "" and (command_major(global) or 0) >= 7 then
    return { global, "--lsp", "--stdio" }
  end
end

---Tell whether a file belongs to Deno, by the rule of nvim-lspconfig.
---@param path string
---@param root? string
---@return boolean
local function is_deno(path, root)
  local config = vim.fs.root(path, { { "deno.json", "deno.jsonc" } })
  local lock = vim.fs.root(path, "deno.lock")
  return (config ~= nil and (not root or #config >= #root))
    or (lock ~= nil and (not root or #lock > #root))
end

---@param buffer integer
---@param on_dir fun(root: string)
local function root_dir(buffer, on_dir)
  local path = vim.fs.normalize(vim.api.nvim_buf_get_name(buffer))
  if path == "" then
    return
  end

  local root = vim.fs.root(path, { ROOT_MARKERS })
  if is_deno(path, root) then
    return
  end

  -- A new file can name directories that do not exist yet. The server cannot start in one.
  root = root
    or vim.iter(vim.fs.parents(path)):find(function(directory)
      return vim.fn.isdirectory(directory) == 1
    end)
  -- A failure is not kept, so the next file finds a TypeScript that was installed since.
  commands[root] = commands[root] or select_command(path, root)
  if commands[root] then
    on_dir(root)
  elseif not warned then
    warned = true
    vim.notify(
      "orbit.nvim LSP tsc: no TypeScript 7 runs here. Install Node.js and run :MasonInstall tsc, "
        .. "or turn the server off.",
      vim.log.levels.WARN
    )
  end
end

---Hide the removed options of a project that still compiles with an older TypeScript.
---@param err? lsp.ResponseError
---@param result lsp.PublishDiagnosticsParams
---@param ctx lsp.HandlerContext
local function publish_diagnostics(err, result, ctx)
  local client = vim.lsp.get_client_by_id(ctx.client_id)
  if result and client and client.root_dir then
    local path = vim.fs.normalize(vim.uri_to_fname(result.uri))
    local _, major = project_typescript(path, client.root_dir)
    if major and major < 7 then
      result = vim.tbl_extend("force", result, {
        diagnostics = vim.tbl_filter(function(item)
          return not REMOVED_OPTION[tostring(item.code)]
        end, result.diagnostics),
      })
    end
  end

  return vim.lsp.diagnostic.on_publish_diagnostics(err, result, ctx)
end

---@return vim.lsp.Config
function M.config()
  return {
    -- Orbit detects .jsx files as "jsx", which nvim-lspconfig does not list.
    filetypes = { "typescript", "typescriptreact", "javascript", "javascriptreact", "jsx" },
    root_dir = root_dir,
    cmd = function(dispatchers, config)
      return vim.lsp.rpc.start(commands[config.root_dir], dispatchers, { cwd = config.root_dir })
    end,
    handlers = { ["textDocument/publishDiagnostics"] = publish_diagnostics },
  }
end

return M
