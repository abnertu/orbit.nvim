# Git hunks in a changed module: hunk jumps, a hunk preview and the status picker.
# Run it through record.lua, which supplies the output and the session that the
# hidden line enters.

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
# The language server loads the workspace, so its notices go away first.
Sleep 15s
Show

# Beat 1: the file shows two Git signs.
Sleep 1500ms
Type "]h"
Wait+Screen /Hunk 1 of 2/
Sleep 1s

# Beat 2: the hunk preview shows the old and the new line.
Space
Type "ghp"
Wait+Screen /if accepted and accepted\.enabled/
Sleep 2500ms

# Beat 3: the next hunk.
Type "]h"
Wait+Screen /Hunk 2 of 2/
Sleep 1500ms

# Beat 4: the Git status picker lists the changed file with its diff.
Space
Type "gs"
Wait+Screen /Find Git Status/
Sleep 3s

Hide
# The picker input is in insert mode.
Escape
Escape
Sleep 300ms
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
