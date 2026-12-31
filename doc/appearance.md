# Appearance

Orbit keeps orbitvim's default Tokyo Night palette and its active highlight integrations, with higher contrast for the groups in the table below.
Other colorschemes supply their own foreground, background and accent colors.

## Contrast

The Tokyo Night branch of `theme/runtime.lua` sets colors with at least this WCAG contrast against the background:

| Group | Contrast |
| --- | --- |
| `Comment`, `@comment` | 4.0:1 or more |
| `LineNr` | 2.8:1 or more |
| `WinSeparator`, `NvimTreeWinSeparator` | 1.8:1 or more |
| `Visual` background | 1.55:1 or more; text on it stays at 5:1 or more |
| `Folded`, inactive Hangar tabs, on their own background | 3.5:1 or more |

Palette fields stay unchanged, so bars and plugin groups keep their colors.
Inlay hints mix the foreground into their background in every colorscheme.
Each DAP sign state has its own color: set, conditional, rejected, log point and stopped.

`tokyonight-night` and `tokyonight` use cyan for information diagnostics.
Their information virtual text has at least 4.5:1 contrast against its background.
Floating windows, terminals, which-key, and the Snacks picker input use the editor background.
Their borders and titles use the same background.
Completion menus, Noice popups, context menus, and the Trouble diagnostic preview also use the editor background.
The selected completion item keeps a distinct background.
Native Tokyo Night float text and titles have at least 4.5:1 contrast against that background.

## Reference

The comparison used these local revisions:

| Source | Revision |
| --- | --- |
| `orbitvim` | `da6e3b3713e3b6247a05c1b1f4ad5f81a6ad18c1` |
| `Orbit-Lua/nv-base46` | `29fb906a950ba20288c436fe6ec3d7e934f988df` |
| `Orbit-Lua/nv-ui` | `1f96dd253fe7c4d1f4c106209e58c8c12771106e` |

The theme tables contain adapted nv-base46 highlight definitions.
Their license is stored in `lua/orbit/modules/theme/BASE46-LICENSE`.
Runtime rendering does not import nv-base46 or nv-ui.

## Ownership

| Area | Preserved appearance | Owner |
| --- | --- | --- |
| Editor | Current line number, gutters, selection, search, folds, floats and separators | `theme/editor.lua` |
| Syntax | Vim syntax, Tree-sitter captures and Tokyo Night polish | `theme/editor.lua`, `theme/runtime.lua` |
| Diagnostics | Severity colors, virtual backgrounds, inlay hints and terminal-aware underlines | `theme/runtime.lua` |
| Plugin UI | Blink, Git, nvim-tree, Mason, which-key, TODO and icon compatibility groups | `theme/plugins.lua` |
| Custom UI | Hangar, Noice, Snacks, Harpoon and Volt menu colors | `theme/runtime.lua` |
| Statusline | Flat text with a mode color bar and dim dividers; file and symbol paths; Git counts, diagnostics, search and selection counts, and unusual file formats | `statusline/` |
| Tabline | Explorer offset, 21-cell buffer entries, colored icons and separate modified and close colors | `tabline/` |
| Debugger | Breakpoint, condition, rejected, logpoint and stopped signs | `dap/runtime.lua` |

The editor enables `cursorline` with `cursorlineopt=number`.
Option reloads preserve unchanged window overrides.
The tabline shows the explorer offset and the current tab's buffers.
An empty unnamed buffer adds no entry.
Editing an unnamed buffer adds a `[No Name]` entry.
The tabline stays hidden while the current tab has no entries.
The separator uses the editor background from the nvim-tree split through the tabline.
Trouble loads on `LspAttach` and owns symbol requests and refreshes.
The statusline reuses one symbol provider and never loads plugins from its render loop.
The statusline layout in `statusline/render.lua` uses containers and spacers.
A container joins its visible children with its `gap`. A `spacer(n)` adds space between items and collapses beside empty items.
`modules.statusline.gap` is the default width for both.
A `separator()` draws a dim divider and follows the spacer rules.
Narrow status lines drop symbols, LSP names, Git counts, the directory and the branch, in that order.
Terminal, help, list and plugin buffers show a label instead of the file.
File icons keep their own color and use the surrounding bar's background.
`icons/colors.lua` maps file extensions and names to Orbit palette colors, independent of the icon provider.
The theme colors the matching `OrbitFileIcon*` groups. Without the Orbit theme, each group links to the closest `MiniIcons*` group.
`icons/provider.lua` applies the map to mini.icons. Other modules read icons only through this adapter.
Files with their own provider icon, such as `init.lua`, keep the provider color.
Menu opening reapplies owned colors after Volt installs fallback highlights.
Dotnet Manager uses `NormalFloat` and `FloatBorder` for its panels, independent of Volt highlight availability.

## Verification

The migration compared original attributes across 375 active highlight groups.
It corrected two nvim-tree information links from nonexistent `DiagnosticNormal` to `DiagnosticInfo`.
Unused CMP, Telescope, dashboard and cheatsheet integrations remain absent.

Offline tests cover rendered icons, symbol formatting, palette stability, current-line settings, rollback and menu colors.
Live tests exercise locked Trouble symbol requests and real Tokyo Night colorscheme changes.
