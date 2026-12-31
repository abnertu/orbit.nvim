# orbit.nvim

Modular Neovim configuration for Linux and Windows. Each module validates its settings, and a JSON Schema generated from the code describes the options.

[![Validate](https://github.com/abnertu/orbit.nvim/actions/workflows/validate.yml/badge.svg?branch=main)](https://github.com/abnertu/orbit.nvim/actions/workflows/validate.yml?query=branch%3Amain) [![Neovim](https://img.shields.io/badge/Neovim-0.12%2B-57A143?logo=neovim&logoColor=white)](https://neovim.io/)

![orbit.nvim on its own source: the dashboard, the file picker, a module with Git signs, the leader key groups and a terminal split](doc/assets/demo.gif)

## What it does

- Native editor defaults, key mappings, terminals, a statusline, a tabline and color previews need no plugin.
- Optional plugins load through Lazy, and `lazy-lock.json` pins their commits: Snacks, Blink, LuaSnip, Noice, Oil, nvim-tree, Harpoon, Trouble, Edgy and more.
- Language tools cover native LSP, Roslyn, TypeScript, Conform, nvim-lint, SQLFluff, Tree-sitter, and nvim-dap with debugpy and CoreCLR.
- Mason installs external tools. Hangar turns each tool on or off and orders them.
- Orbit can read settings from a JSON file. It checks the file before it applies a value, and it can reload the file when you save it in Neovim.

## Tour

The file picker narrows by path, and the grep picker previews each match.

![The file picker and the grep picker on the orbit.nvim source, each with a preview](doc/assets/find.gif)

The Lua language server gives hover, completion with live diagnostics, and go to definition.

![Hover, completion with a live diagnostic, and go to definition in an Orbit module](doc/assets/code.gif)

Git signs mark each changed hunk, hunk keys move between hunks and preview them, and the status picker shows the diff.

![Git signs, hunk jumps, a hunk preview and the Git status picker](doc/assets/git.gif)

The JSON language server checks saved settings against the generated schema, and a reload rejects an invalid value but applies a valid one.

![A saved settings file with a schema diagnostic, a rejected reload and an accepted reload](doc/assets/settings.gif)

The leader key opens the key guide with the leader groups.

![The key guide with the leader groups](doc/assets/keys.png)

Hangar lists the tools of the current filetype with their state, here the Lua language server from `PATH` without a Mason package.

![The Hangar tool view for a Lua file](doc/assets/hangar.png)

The dashboard opens when Neovim starts without a file.

![The dashboard with its menu, the recent files and the project](doc/assets/dashboard.png)

## Install

orbit.nvim needs these tools:

- Neovim 0.12 or newer.
- Git, to install orbit.nvim and optional plugins.
- External tools only for the features that use them, for example `dotnet` for Roslyn or `node` for the TypeScript language servers. Run `:MasonInstall tsc typescript-language-server` to serve projects without their own TypeScript 7. typescript-language-server serves TypeScript 5 or older and needs Node.js 22.22.2 or newer.
- For `:TSInstallAll`: `tree-sitter-cli` 0.26.1 or later, a C compiler, `curl` and `tar`. Install `tree-sitter-cli` with your package manager, not with npm.

On an older Neovim, setup stops with a message that names the required version. The configuration-directory install shows that message as one line. In your own `init.lua`, Neovim shows it inside its own error report. `require("orbit").unsupported()` returns the message, or nil on a supported Neovim.

### As your configuration directory

Clone the repository as your Neovim configuration:

```sh
git clone https://github.com/abnertu/orbit.nvim ~/.config/nvim
```

On Windows, clone it into `~/AppData/Local/nvim`. The bundled `init.lua` turns on plugin loading. On the first start, Orbit clones Lazy and Lazy installs the plugins.

Then run `:TSInstallAll` to install the Tree-sitter parsers. Neovim bundles parsers only for C, Lua, Markdown, queries, Vim script and help files. Orbit names the command once in a session when a file opens without its parser. Set `modules.treesitter_plugins.install_hint = false` to turn this hint off.

### As a package

1. In Neovim, run `:echo stdpath('data')` to find the data directory.
2. Clone this repository into `<data-dir>/site/pack/orbit/start/orbit.nvim`.
3. Add these lines to `init.lua` in `stdpath('config')`:

```lua
-- Load the package before you call its Lua API in init.lua.
vim.cmd.packadd("orbit.nvim")
require("orbit").setup({
  modules = {
    plugins = {
      enabled = true,
      bootstrap = true,
      path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim",
    },
  },
})
```

4. Restart Neovim. Then run `:checkhealth lazy` and `:OrbitSettings info`.

`:packadd` loads Orbit's plugin and `after` files before `setup()` runs, not only its Lua modules.

### A release

orbit.nvim follows [Semantic Versioning](https://semver.org/). Tags are bare versions, such as `1.1.0`. [CHANGELOG](CHANGELOG.md) lists the changes for each release.

To install a release, check out its tag in the package directory:

```sh
git -C <data-dir>/site/pack/orbit/start/orbit.nvim checkout 1.1.0
```

### Without an installation

To try orbit.nvim without changing your configuration, run this command in the repository:

```sh
nvim --clean --cmd "set rtp^=." -c "lua require('orbit').setup()"
```

## Configure

### Plugins

Most features load through Lazy. Both install methods above enable it.

- `require("orbit").setup()` without `modules.plugins.enabled = true` loads only native features and downloads nothing.
- Lazy starts on the first demand event, for example the first file read.
- `bootstrap = true` clones Lazy on first demand when the checkout is missing. It uses the `lazy.nvim` commit from `lazy-lock.json` when that file exists.
- The repository tracks `lazy-lock.json`. Run `:Lazy restore` to install the locked plugin commits.
- After `:Lazy update` or `:Lazy sync`, commit `lazy-lock.json` to keep the new versions.
- `import` selects the module that lists the plugins for Lazy. The default is `orbit.plugins`, which collects the plugins of the enabled modules.
- Plugin options apply only after a restart.

### Modules

Pass options for each module under `modules`:

```lua
require("orbit").setup({
  modules = {
    editor = { number = true, relativenumber = false, shiftwidth = 4 },
    keymaps = { leader = " ", save = "<leader>w" },
    terminal = { horizontal_size = 30, vertical_size = 20, startinsert = true },
    theme = { colorscheme = "tokyonight-night" },
    markdown = { vault = "~/notes" },
  },
})
```

- Omitted options use their defaults.
- Set `enabled = false` to skip a module.
- Invalid options stop setup and keep the previous configuration.
- `settings.schema.json` lists every module, option, default and bound.

Use `---@type Orbit.Config` for Lua settings. Plugin options use upstream types, such as `snacks.Config` and `blink.cmp.Config`.
LazyDev resolves installed plugin types from annotations without activating the plugins.

### Saved settings

Orbit can read options from a JSON file. The default path is `stdpath("data") .. "/settings.json"`.

```lua
local ok, err = require("orbit").setup_from_file()
if not ok then
  vim.notify(err, vim.log.levels.ERROR)
end
```

- Reading never creates or changes the file.
- A missing file uses the defaults.
- Invalid input keeps the configuration that is active.
- `reload_from_file(path)` applies only the changed fields, so buffer and window overrides stay.
- `watch_settings(path)` reloads the file when you save it in Neovim. `unwatch_settings()` stops it.
- Fields marked restart-only apply after a restart. `get_pending_restart()` lists them.

`:OrbitSettings` opens the file, and `:OrbitSettings reload` validates and applies it.
Add `"$schema": "<orbit.nvim>/settings.schema.json"` to the file for editor completion. See [saved settings](doc/settings.md) for the merge rules.

## Documentation

| Document | Content |
| --- | --- |
| [Commands and keys](doc/keys.md) | The settings command, the LSP keys and the terminal shell rules. |
| [Reference of commands and keys](doc/reference/keys.md) | Each command and each key with its module, generated from the code. |
| [Saved settings](doc/settings.md) | Validation, reload, the file watcher, writes and restart-only fields. |
| [Appearance](doc/appearance.md) | The minimum contrast, the statusline, the tabline and the module that sets each highlight. |
| [Architecture](doc/architecture.md) | The module contract, ownership, plugin loading and startup events. |
| [Development](doc/development.md) | The `just` recipes, schema generation and continuous integration. |
| [Startup and performance](doc/performance.md) | The startup test and its limits. |
| [Product requirements](doc/product.md) | The behaviors that a complete product must have. |

## License

Copyright (C) 2026 abner.

orbit.nvim is free software under the GNU General Public License, version 3 or (at your option) any later version (GPL-3.0-or-later). See [LICENSE](LICENSE).

The bundled theme data keeps its own MIT notice in [BASE46-LICENSE](lua/orbit/modules/theme/BASE46-LICENSE).
The [Markdown highlights query](lua/orbit/modules/markdown/highlights.scm) comes from Neovim and nvim-treesitter. It keeps its Apache-2.0 license in [APACHE-2.0-LICENSE](lua/orbit/modules/markdown/APACHE-2.0-LICENSE).
