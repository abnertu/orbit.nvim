# The hero GIF: the dashboard, the file picker, a module with Git signs, the leader
# key groups and a terminal split. Run it through record.lua, which supplies the
# output and the session that the hidden line enters.
# Each Wait+Screen names text that only its beat shows. A beat that fails ends the
# tape with an error, and the recorder publishes nothing.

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
Show

# Beat 1: the dashboard.
Type "nvim"
Enter
Wait+Screen /Powered By/
Wait+Screen /Neovim loaded/
# The project has the key 6, so the five recent files are above it.
Wait+Screen /~\/orbit\.nvim\s+6/
Sleep 2s

# Beat 2: the file picker narrows to one module.
Space
Type "ff"
Sleep 500ms
Type "terminal/init"
Sleep 1500ms
Enter

# Beat 3: Tree-sitter colors, the tabline, the statusline and Git signs.
Wait+Screen /main ~2/
Sleep 1500ms

# Beat 4: the leader key alone shows the key groups. Meanwhile the language
# server loads the workspace, so its notices are gone before the hunk beat.
Space
Wait+Screen /diagnostics/
Sleep 2500ms
Escape
Sleep 2500ms

# Beat 5: the hunk jump names the hunk.
Type "]h"
Wait+Screen /Hunk 1 of 2/
Sleep 1500ms

# Beat 6: a terminal split shows the one changed file.
Space
Type "th"
Wait+Screen /TERMINAL/
Sleep 500ms
Type "git status --short"
Enter
Wait+Screen / M lua\/orbit\/modules\/terminal\/init\.lua/
Sleep 3s

Hide
Type "exit"
Enter
Sleep 1s

Hide
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
