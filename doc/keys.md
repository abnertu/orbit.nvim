# Commands and keys

## Commands

| Command | Owner | Action |
| --- | --- | --- |
| `:OrbitSettings` | commands | Open the settings file. It creates the file only when missing. |
| `:OrbitSettings reload` | commands | Validate and apply the saved settings. |
| `:OrbitSettings info` | commands | Show the accepted settings. |
| `:TSInstallAll` | treesitter_plugins | Install every parser in the Hangar registry. |
| `:ClearShada` | system | On Windows, remove stale ShaDa `*.tmp` files. |
| `:PyrightReCreateStub` | python_tools | Regenerate a stub directory under `typings/`. |
| `:Hangar` | mason | Enable, disable and order managed tools. |

Orbit never replaces a user-defined command.

## Leader keys

Each module defines its keys in its LuaDoc settings. Disabling a module restores the mappings that it replaced.
`<leader>?` lists all keys when the keyguide module is enabled.

Which-key displays an icon beside each leader group and mapping, with one space before the text. Mapping descriptions use plain text.

Leader keys group by purpose:

| Prefix | Group | Examples |
| --- | --- | --- |
| `<leader>b` | buffer | `bb` find, `bd` close, `bD` close others, `bn` new, `ba` add to Harpoon |
| `<leader>c` | code | `ca` code action, `cr` rename, `cd` line diagnostics, `cf` format, `cs` symbols, `cl` references, `cm` Hangar, `cn` .NET manager |
| `<leader>d` | debug | `dt` breakpoint, `dB` conditional breakpoint, `dc` continue, `dg` run to cursor, `dq` terminate, `dp` REPL |
| `<leader>f` | file/find | `ff` files, `fg` Git files, `fr` recent, `fe` focus tree, `fn` new file in tree, `fd` project root |
| `<leader>g` | git | `gs` status, `gl` log, `gg` Lazygit; `gh` hunk: `ghs` stage, `ghr` reset, `ghp` preview, `ghb` blame line |
| `<leader>s` | search | `sg` grep, `sk` keymaps, `st` TODO |
| `<leader>t` | terminal | `th` horizontal, `tv` vertical |
| `<leader>u` | ui | `ut` colorscheme, `uc` settings, `ue` side panels |
| `<leader>x` | diagnostics | `xx` diagnostics, `xX` buffer diagnostics, `xl` location list, `xq` quickfix list (Trouble) |

`<leader>bd` uses Snacks buffer deletion when Snacks is active. Native buffer deletion also preserves split windows.

## Other keys

`<C-h>`, `<C-j>`, `<C-k>` and `<C-l>` focus the window in that direction. Inside a [Herdr](https://herdr.dev/) pane, they focus the next pane when no window is left.
To return with the same keys, bind them in Herdr and let it send them to Neovim.

`]h` and `[h` go to the next and previous Git hunk. `<C-Left>` and `<C-Right>` resize nvim-tree only inside the tree.

With an attached LSP, `gd`, `gD`, `gI`, `gy`, and `gR` navigate definitions, declarations, implementations, types, and references.
Orbit restores prior buffer mappings after the last client detaches.

## Terminal shell

Set `modules.terminal.enabled = false` to disable terminal actions without stopping saved sessions.

- Without an explicit `shell` on Windows, the terminal owner selects pwsh when available, then Windows PowerShell.
- Interactive PowerShell loads profiles and suppresses its startup banner.
- Explicit shell choices and flags take priority.
- External PowerShell commands skip profiles and use UTF-8 capture.
- `:make` collects diagnostics without live console output.
- Explicit command options take priority.
- Disabling the terminal owner restores its shell options and preserves later user changes.
