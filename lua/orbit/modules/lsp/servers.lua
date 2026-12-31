-- Specialized standard-server defaults. Roslyn is a separate plugin owner
-- and is intentionally not registered here.
local M = {}

local function json_settings()
  local path = require("orbit.settings").path()
  if vim.fn.has("win32") == 1 then
    path = path:gsub("^%a:", string.lower)
  end

  local schema = assert(
    vim.api.nvim_get_runtime_file("settings.schema.json", false)[1],
    "orbit.nvim settings schema is missing"
  )
  return {
    settings = {
      json = {
        validate = { enable = true },
        schemas = { { fileMatch = { path }, url = vim.uri_from_fname(schema) } },
      },
    },
  }
end

---@param name string
---@return vim.lsp.Config
function M.get(name)
  if name == "ruff" then
    return {
      init_options = { settings = { configurationPreference = "filesystemFirst" } },
      on_attach = function(client)
        client.server_capabilities.hoverProvider = false
      end,
    }
  elseif name == "pyright" then
    return {
      settings = {
        pyright = { disableOrganizeImports = true, reportMissingTypeStubs = false },
        python = {
          analysis = {
            autoSearchPaths = true,
            diagnosticMode = "workspace",
            useLibraryCodeForTypes = true,
            typeCheckingMode = "standard",
          },
        },
      },
    }
  elseif name == "lua_ls" then
    return {
      settings = {
        Lua = {
          codeLens = { enable = true },
          -- Conform runs this pass before StyLua; StyLua keeps the blank lines.
          -- Tabs and alignment padding make StyLua measure wider lines and expand them.
          format = {
            defaultConfig = {
              indent_style = "space",
              indent_size = "2",
              align_array_table = "false",
              align_call_args = "false",
              align_chain_expr = "false",
              align_continuous_assign_statement = "false",
              align_continuous_inline_comment = "false",
              align_continuous_rect_table_field = "false",
              align_continuous_similar_call_args = "false",
              align_function_params = "false",
              align_if_branch = "false",
              line_space_after_do_statement = "min(2)",
              line_space_after_for_statement = "min(2)",
              line_space_after_function_statement = "min(2)",
              line_space_after_if_statement = "min(2)",
              line_space_after_repeat_statement = "min(2)",
              line_space_after_while_statement = "min(2)",
            },
          },
          hint = {
            enable = true,
            paramName = "Literal",
            paramType = true,
            setType = true,
            arrayIndex = "Auto",
            await = true,
            semicolon = "Disable",
          },
          runtime = { version = "LuaJIT" },
          workspace = {
            library = {
              vim.fn.expand("$VIMRUNTIME/lua"),
              "$" .. "{3rd}/luv/library",
            },
          },
        },
      },
    }
  elseif name == "tsc" then
    return require("orbit.modules.lsp.typescript").tsc()
  elseif name == "ts_ls" then
    return require("orbit.modules.lsp.typescript").ts_ls()
  elseif name == "jsonls" then
    return json_settings()
  elseif name == "yamlls" then
    return {
      settings = {
        yaml = {
          validate = true,
          completion = true,
          hover = true,
          schemaStore = { enable = false, url = "" },
        },
      },
    }
  elseif name == "powershell_es" then
    return {
      bundle_path = vim.fs.joinpath(
        vim.fn.stdpath("data"),
        "mason",
        "packages",
        "powershell-editor-services"
      ),
      shell = vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell",
    }
  end

  return {}
end

return M
