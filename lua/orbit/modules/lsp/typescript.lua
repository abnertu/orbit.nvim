-- Select the TypeScript server of each file. `tsc --lsp` needs TypeScript 7 and
-- applies its rules, so a project with TypeScript 5 or older gets `ts_ls`, which
-- runs the tsserver of the project. TypeScript 6 has the defaults of 7.
-- nvim-lspconfig starts `node_modules/.bin` shims without their Windows extension.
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

-- Orbit detects .jsx files as "jsx", which nvim-lspconfig does not list.
local FILETYPES = { "typescript", "typescriptreact", "javascript", "javascriptreact", "jsx" }

---@alias Orbit.TypescriptServer "tsc"|"ts_ls"

---@class Orbit.TypescriptChoice
---@field server Orbit.TypescriptServer
---@field command string[]
---@field library? string The directory of tsserver.js for ts_ls.

---@type table<string, Orbit.TypescriptChoice> By TypeScript package, or by root without one.
local choices = {}
---@type table<Orbit.TypescriptServer, table<string, Orbit.TypescriptChoice>> By project root.
local launches = { tsc = {}, ts_ls = {} }
---@type table<Orbit.TypescriptServer, true>
local warned = {}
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

---@param server Orbit.TypescriptServer
---@param reason string
local function warn(server, reason)
  if not warned[server] then
    warned[server] = true
    vim.notify(("orbit.nvim LSP %s: %s"):format(server, reason), vim.log.levels.WARN)
  end
end

---@param package? string
---@param major? integer
---@return Orbit.TypescriptChoice?
local function select_server(package, major)
  local node = vim.fn.executable("node") == 1
  local missing_launcher = false
  if package and major < 6 and node and vim.lsp.is_enabled("ts_ls") then
    local library = vim.fs.joinpath(package, "lib")
    if vim.uv.fs_stat(vim.fs.joinpath(library, "tsserver.js")) then
      local launcher = vim.fn.exepath("typescript-language-server")
      if launcher ~= "" then
        return { server = "ts_ls", command = { launcher, "--stdio" }, library = library }
      end

      missing_launcher = true
      warn(
        "ts_ls",
        "this project has TypeScript "
          .. major
          .. ". Run :MasonInstall typescript-language-server and restart Neovim "
          .. "to check it with that version."
      )
    end
  end

  if not vim.lsp.is_enabled("tsc") then
    return
  end

  if package and major >= 7 and node then
    local command = { "node", vim.fs.joinpath(package, "bin", "tsc"), "--lsp", "--stdio" }
    return { server = "tsc", command = command }
  end

  local global = vim.fn.exepath("tsc")
  if global ~= "" and (command_major(global) or 0) >= 7 then
    return { server = "tsc", command = { global, "--lsp", "--stdio" } }
  end

  if not missing_launcher then
    warn(
      "tsc",
      "no TypeScript 7 runs here. Install Node.js and run :MasonInstall tsc, "
        .. "or turn the server off."
    )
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

---Tell whether a server is attached to a buffer. An install in the session can
---change the choice, and Neovim would then attach a second server.
---@param buffer integer
---@return Orbit.TypescriptServer?
local function attached_server(buffer)
  for server in pairs(launches) do
    if vim.lsp.get_clients({ bufnr = buffer, name = server })[1] then
      return server
    end
  end
end

---@param server Orbit.TypescriptServer
---@return fun(buffer: integer, on_dir: fun(root: string))
local function root_dir(server)
  return function(buffer, on_dir)
    local name = vim.api.nvim_buf_get_name(buffer)
    local attached = attached_server(buffer)
    -- A plugin can name a buffer by a URI, such as a file in an archive.
    if name == "" or name:find("^%a[%w+.-]+://") or (attached and attached ~= server) then
      return
    end

    local path = vim.fs.normalize(name)
    local root = vim.fs.root(path, { ROOT_MARKERS })
    if is_deno(path, root) then
      return
    end

    -- A new file can name directories that do not exist yet. The server cannot start in one.
    root = root
      or vim.iter(vim.fs.parents(path)):find(function(directory)
        return vim.fn.isdirectory(directory) == 1
      end)
    -- The drive or the share of the file can be offline.
    if not root then
      return
    end

    local package, major = project_typescript(path, root)
    local key = package or root
    local choice = choices[key]
    if not choice or not vim.lsp.is_enabled(choice.server) then
      -- A failure is not kept, so the next file finds a server that was installed since.
      choice = select_server(package, major)
      choices[key] = choice
    end

    if choice and choice.server == server then
      launches[server][root] = choice
      on_dir(root)
    end
  end
end

---@param server Orbit.TypescriptServer
---@return fun(dispatchers: vim.lsp.rpc.Dispatchers, config: vim.lsp.ClientConfig): vim.lsp.rpc.PublicClient
local function start(server)
  return function(dispatchers, config)
    local root = config.root_dir
    return vim.lsp.rpc.start(launches[server][root].command, dispatchers, { cwd = root })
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
function M.tsc()
  return {
    filetypes = FILETYPES,
    root_dir = root_dir("tsc"),
    cmd = start("tsc"),
    handlers = { ["textDocument/publishDiagnostics"] = publish_diagnostics },
  }
end

---@return vim.lsp.Config
function M.ts_ls()
  return {
    filetypes = FILETYPES,
    root_dir = root_dir("ts_ls"),
    cmd = start("ts_ls"),
    before_init = function(params, config)
      params.initializationOptions =
        vim.tbl_deep_extend("force", params.initializationOptions or {}, {
          tsserver = { path = launches.ts_ls[config.root_dir].library },
        })
    end,
    init_options = {
      preferences = {
        includeInlayParameterNameHints = "literals",
        includeInlayParameterNameHintsWhenArgumentMatchesName = true,
        includeInlayFunctionParameterTypeHints = true,
        includeInlayPropertyDeclarationTypeHints = true,
        includeInlayEnumMemberValueHints = true,
        includeInlayVariableTypeHints = true,
        includeInlayVariableTypeHintsWhenTypeMatchesName = true,
        includeInlayFunctionLikeReturnTypeHints = true,
      },
    },
  }
end

return M
