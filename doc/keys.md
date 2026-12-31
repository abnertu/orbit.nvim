# Commands and keys

The [reference of commands and keys](reference/keys.md) lists each command and each key with its module. `scripts/generate_keys.lua` writes it from the code. This page states the behavior that the reference does not show.

## Commands

- `:OrbitSettings` opens the settings file. It creates the file only when it is missing.
- `:OrbitSettings reload` validates and applies the saved settings.
- `:OrbitSettings info` shows the accepted settings.
- `:PyrightReCreateStub` writes a stub directory under `typings/` again.
- `:ClearShada` exists only on Windows.

Orbit does not register one of its commands over a command that you defined.

## Leader keys

Each module registers its own keys. Some modules have a setting for a key, such as `modules.formatter.key`. Disabling a module restores the mappings that it replaced.
`<leader>?` lists all keys when the keyguide module is enabled.

Which-key shows an icon beside each leader group and mapping.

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
