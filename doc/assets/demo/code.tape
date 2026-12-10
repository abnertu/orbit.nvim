# The Lua language server on Orbit's own source: hover, completion with a live
# diagnostic, and go to definition. Run it through record.lua, which supplies the
# output and the session that the hidden line enters.
# The hidden part starts Neovim and waits until the server attached and loaded the
# workspace, so the GIF shows no still screen.

Set Shell bash
Set FontSize 15
Set LetterSpacing 0
Set FontFamily "JetBrainsMono Nerd Font"
Set Width 1280
Set Height 720
Set Padding 24
Set Theme "TokyoNight"
Set TypingSpeed 60ms
Set WaitPattern /^\$\s*$/
Set WaitTimeout 30s

Hide
Type 'source "$ORBIT_DEMO_ENTER"'
Enter
Wait
Type "clear"
Enter
Wait
# A file argument starts without line numbers, so the file opens from the dashboard.
Type "nvim"
Enter
Wait+Screen /Neovim loaded/
Type ":edit lua/orbit/modules/terminal/init.lua"
Enter
Wait+Screen /main ~2/
# The statusline names the server once it attached. The workspace load follows;
# it takes about 7 s on the recording host, so the tape waits twice that.
Wait+Screen /lua_ls/
Sleep 15s
Type "/deepcopy"
Enter
Type ":nohlsearch"
Enter
# The search notices go away.
Sleep 4s
Show

# Beat 1: the loaded file without a diagnostic.
Sleep 1s

# Beat 2: hover shows the signature.
Type "K"
Wait+Screen /Returns a deep copy/
Sleep 2500ms
Escape
Sleep 300ms

# Beat 3: completion while typing, then a diagnostic for the incomplete line.
Type "o"
Type "vim.tbl_"
Wait+Screen /tbl_extend/
Sleep 1500ms
Escape
Wait+Screen /Miss symbol/
Sleep 2s

# Beat 4: undo removes the line and its diagnostic.
Type "u"
Sleep 1500ms

# Beat 5: go to the definition in another module.
Type "/setup(options"
Enter
Sleep 500ms
Type "gd"
Wait+Screen /shell\.lua/
Sleep 3s

Hide
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
