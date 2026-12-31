# Changelog

All notable changes to orbit.nvim are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Inside a Herdr pane, `<C-h>`, `<C-j>`, `<C-k>` and `<C-l>` focus the next pane when no window is left in that direction.
- Which-key displays leader group icons separately from key descriptions.
- Each leader mapping has its own which-key icon. The icon is declared next to the mapping in its owning module.
- Context menu items use the same icon as the which-key entry of the key they press. Menu groups use the matching which-key group icons.
- Context menu items take their names from the description of the key they press, so the menu and which-key use the same words. Other menu items use sentence case.
- A `dev` module that installs telemetry.lua `^0.2` through Lazy for the test runner. `:Lazy update` stays within 0.2 releases.
- `<leader>ca` runs a code action and `<leader>cr` renames the symbol.
- Debug keys: `<leader>dq` terminates the session, `<leader>dg` runs to the cursor and `<leader>dB` sets a conditional breakpoint. An empty condition sets no breakpoint.
- Git hunk keys: `]h` and `[h` move between hunks. `<leader>ghs`, `ghr`, `ghp` and `ghb` stage, reset, preview and blame.
- The GPL-3.0-or-later license.
- One README GIF, which shows how Orbit checks a saved setting, and three stills. `doc/assets/demo/record.lua` records them in a temporary session.
- The Hangar registry lists the `json`, `luap`, `query` and `toml` parsers. `:TSInstallAll` installs them.
- `doc/reference/keys.md` lists the commands and keys. `scripts/generate_keys.lua` generates it from the modules. `doc/development.md` describes the CI workflows. The README links both.
- On Neovim older than 0.12, `setup` stops with one line that names the required and the running version. `require("orbit").unsupported()` returns that line, or nil on a supported Neovim.
- Orbit names `:TSInstallAll` once in a session when a file opens without its registry parser. `modules.treesitter_plugins.install_hint = false` turns the hint off.

### Changed

- **Breaking:** Hangar settings moved from `modules.hangar` to `modules.mason.hangar`.
- **Breaking:** Leader keys group by purpose. `fm` → `cf`, `tf` → `cd`, `cL` → `cl`, `us` → `cm`, `ud` → `cn`, `fC` → `fn`, `td`/`tD`/`tL`/`tQ` → `xx`/`xX`/`xl`/`xq`, `h`/`v` → `th`/`tv`, `dR` → `dp`, `wK` → `?`.
- **Breaking:** `<leader>x`, `<leader>wk` and the Snacks pickers `<leader>sd`, `sD`, `sl` and `sq` are removed. Use `<leader>bd`, `<leader>sk` and the Trouble lists under `<leader>x`.
- **Breaking:** `<C-Left>` and `<C-Right>` resize nvim-tree only inside the tree.
- Key descriptions start uppercase. Which-key groups stay lowercase.
- Tokyo Night comments, line numbers, selection, separators, folds and inactive Hangar tabs have higher contrast. Inlay hints follow each colorscheme.
- Tokyo Night uses cyan for information diagnostics.
- The `mason` module owns hangar.nvim `^0.5` and its tool registry. Hangar loads even when Mason is disabled.
- **Breaking:** The TypeScript 7 language server `tsc` replaces typescript-tools. `modules.lsp.servers.tsc` turns it off. The settings `typescript_tools`, `tsserver_path` and `ts_inlay_hints` of `modules.lsp_providers` and the `:TSTools*` commands are removed.
- A project with TypeScript 6, or without TypeScript, uses the `tsc` on `PATH`. `:MasonInstall tsc` installs it, and the Hangar registry lists it.
- A project with TypeScript 5 or older uses typescript-language-server with its own version, so the editor and its compiler show the same errors. `:MasonInstall typescript-language-server` installs it, and `modules.lsp.servers.ts_ls` turns it off. Without it, `tsc` serves the project by the rules of TypeScript 7.
- Hangar 0.5 separates its header rows and exposes heading, context and separator highlight groups.
- Lazy skips unused built-in runtime plugins: gzip, rplugin, spellfile, tar, tutor and zip.
- Prettier replaces `deno_fmt` for CSS, HTML, JavaScript, TypeScript, JSX, JSON and JSONC.
- The tabline and `<Tab>` cycling keep unloaded listed buffers, such as argument, session, `:badd` and `:bunload` buffers. Entering one loads it.

### Fixed

- `<Tab>` and `<S-Tab>` skip an empty unnamed buffer, which the tab line does not show. Closing a file from the tab line also shows another file first.
- Hangar clears the warnings of a linter when you disable it.
- In `:DotnetManager`, an interactive job keeps the focus on the output panel, and the first `<Esc>` leaves only that panel. `Test` and Test Explorer say when no tests ran, where they reported a success.
- Hangar `^0.6` shows a tool from `PATH` as available without its Mason package, and Space enables it at once.
- Watch and Command Line in `:DotnetManager` no longer show each redraw of the MSBuild terminal logger as a line. The locked dotnet-cli.nvim now supplies the colors of build and test results.
- A language server that Neovim cannot start warns once for an open file. All servers go to Neovim in one call, so it no longer tries each of them again for each server.
- The Git hunk preview and the line blame have a border and open below the cursor line. Longer buffer lines no longer look like a part of them.
- The dashboard header stays in the middle of the menu and the lists beside it, for each number of recent files and projects.
- A long Snacks notice breaks its lines between words, not inside them.
- The notice of a language server that Neovim cannot start begins with the reason, not with a runtime path.
- The Lazy window and the `TEST` todo comment use Nerd Font icons. Their default `✔`, `➜`, `★` and `⏲` showed as boxes in a Nerd Font without a fallback font.
- The key guide separates a key from its label with `→`. Which-key's `➜` showed as a box in FiraCode Nerd Font.
- A finished LSP progress notification shows the Nerd Font check. Noice's `✔` showed as a box in a terminal without an emoji fallback font.
- `nvim <file>` opens the file with the configured line numbers, sign column, smartindent and undofile. A file opened inside Neovim had them already.
- A file opened from the dashboard or the picker shows line 1 at the top. The tab line no longer scrolls the window down by one line when it appears.
- A notice wider than the Snacks notifier limit wraps and shows all its text.
- Hangar no longer marks a language server that runs from `PATH` as not installed with a warning. hangar.nvim 0.5.1 fixes the status.
- An enabled language server without its executable gives one warning in a session. Neovim had dropped it with only a `lsp.log` entry.
- A rejected settings reload shows its reason in one line. `:OrbitSettings`, the settings watcher and `orbit.setup()` no longer add a stack traceback.
- File icons in nvim-tree, the statusline, the tabline and Harpoon use the theme colors again. mini.icons had replaced them with its own palette.
- nvim-tree no longer rescans every expanded directory when you write an existing file or focus the tree on Windows. It reloads after new files, focus changes, terminal and shell commands, Oil changes and tree opens.
- The .NET Run and Watch output no longer shows terminal control characters.
- `<leader>w` saves at once. It no longer waits for the which-key group timeout.
- The context menu Code Action and Rename items work. Its Hangar item follows the configured key.
- Conditional, rejected, log point and stopped DAP signs have distinct colors.
- Hangar 0.5 uses `<C-l>` and `<C-h>` for details navigation, rejects conflicting mappings and reports active LuaDoc injections.
- A multi-select picker confirm shows every selected file in the tabline. New files append in selection order.
- nvim-tree draws a visible right border. A horizontal split next to the tree joins it on a continuous line.
- Floating windows, terminals, and which-key share the editor background. The nvim-tree divider uses the same colors through the tabline.
- The Snacks picker input, border, and title share the editor background.
- Completion menus, Noice popups, context menus, and the Trouble diagnostic preview use the editor background.
- The startup dashboard shows the real startup time on its first render instead of `0ms`.
- The startup dashboard no longer moves down one row when Noice loads.
- Hangar 0.4.2 opens the parser tab without an error and never runs a disabled linter.
- Hangar 0.4.2 installs Mason packages before Mason has a registry and repairs a broken package. An installed server attaches to open buffers.
- On Neovim 0.13 and newer, setup no longer fails with `Invalid 'event': 'BufModifiedSet'`. The tab line follows edits through `OptionSet`.

## [1.1.0] - 2026-11-02

### Added

- An independent terminal module with validated dimensions, input mode and enablement settings.
- LuaLS acceptance checks for upstream types, aliases, class members and every module's settings on Linux and Windows.

### Changed

- Terminal actions delegate from keymaps to the terminal owner. Settings changes and rollback preserve saved sessions.
- Plugin options and callbacks use upstream LuaDoc types. Orbit settings keep their separate JSON validation contracts.

### Fixed

- Horizontal terminals open below, and vertical terminals open right, regardless of editor split preferences.
- Default Windows terminals select pwsh or Windows PowerShell, load profiles and suppress startup banners.
- Shell startup preserves quoted executable paths, paths containing spaces and explicit arguments.
- `<leader>x` shares Snacks buffer deletion with `<leader>bd`. Native buffer deletion also preserves split windows.
- LazyDev resolves `LazySpec` and annotation-only plugin types. Project configuration no longer overrides its library discovery.
- Lua settings completion includes all modules. Callback aliases and generic annotations use valid LuaDoc syntax.
- Roslyn defers executable resolution until Mason exposes its installed server.

## [1.0.0] - 2026-11-02

The first stable release. It completes the modular Lua rewrite tracked in [#1](https://github.com/abnertu/orbit.nvim/issues/1).

### Added

- Modules with LuaDoc settings, transactional setup, rollback and a generated `settings.schema.json`.
- Saved JSON settings with validation, reload, an opt-in watcher and the `:OrbitSettings` command.
- Native editor defaults, core keys, leader actions, terminals, statusline, tabline and color previews.
- Opt-in Lazy loading with a locked first-demand bootstrap and a spec import built from the module manifest.
- Plugin owners for Snacks, Blink, LuaSnip, Noice, Oil, nvim-tree, Harpoon, Trouble, Edgy, which-key, menus, tokyonight, gitsigns, todo-comments, vim-matchup and indent-blankline.
- Language owners for native LSP, Roslyn, TypeScript tools, Conform, nvim-lint, SQLFluff, Tree-sitter, Markdown preview, Obsidian, Mason and Hangar.
- Debugging with nvim-dap, debugpy launch and attach, DAP UI and CoreCLR through dotnet-cli.
- Live suites against real plugins and tools on Linux and Windows, including Roslyn, tsserver, debugpy, netcoredbg, SQLFluff, Mason and a headless browser.
- The bundled `init.lua` enables plugins and bootstraps Lazy, so a clone into the configuration directory works without extra setup.
- A `justfile` and `scripts/test.lua` that run every suite with private XDG directories.
- A release workflow for version tags.

### Changed

- **Breaking:** the default `plugins.import` is now `orbit.plugins`. `require("plugins")` no longer returns Orbit specs. Set `modules.plugins.import` to keep a custom module.
- `:ClearShada` scans only the current ShaDa directory under `stdpath("state")`.

### Removed

- The `lua/plugins/init.lua` import shim.
- The legacy name scanner, the migration notes and the review records.

### Fixed

- Mason-managed servers resolve before the Mason UI loads.
- LSP hover and navigation keys use native handlers and restore complete prior buffer mappings.
- The first semicolon opens the commandline UI, and first-demand startup completes dashboard timing.
- Opening a file releases an unused startup buffer while preserving user scratch buffers.
- Theme, statusline, tabline and debugger visuals preserve their configured colors and symbols.
- Dotnet Manager colors remain independent of context menus.
- Color previews stay cleared when the owner or hex previews disable before a queued refresh.
- Split windows share one color swatch for each visible hex code.
- DAP UI closes when an attach session ends.
- The Markdown preview build records the installed release, so a successful install no longer reports a failure.
- The Orbit-Lua nvim-dap fork converts breakpoint paths to backslashes only on Windows.

[Unreleased]: https://github.com/abnertu/orbit.nvim/compare/1.1.0...HEAD
[1.1.0]: https://github.com/abnertu/orbit.nvim/compare/1.0.0...1.1.0
[1.0.0]: https://github.com/abnertu/orbit.nvim/releases/tag/1.0.0
