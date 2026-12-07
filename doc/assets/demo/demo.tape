# Show the dashboard, the picker, a file with Git signs, the key guide, the saved
# settings and a terminal split. Run it through record.lua, which supplies the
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
Sleep 2500ms

# Beat 2: the file picker. It shows the count of its matches.
Space
Type "ff"
Wait+Screen /3\/3/
Sleep 1s
Type "greet"
Wait+Screen /1\/3/
Sleep 1200ms
Enter

# Beat 3: Tree-sitter colors, the tabline, the status line and Git signs.
Wait+Screen /main ~2/
Sleep 1500ms
Type "]h"
Wait+Screen /Hunk 1 of 2/
Sleep 2s

# Beat 4: the key guide.
Space
Type "?"
Wait+Screen /Start of line/
Sleep 3s
Escape
Sleep 300ms

# Beat 5: the saved settings. The JSON language server reads the generated schema
# and marks the invalid value. The reload rejects it, and applies the valid value.
Type ":OrbitSettings"
Enter
Wait+Screen /\$schema/
Sleep 1s
Type "jA,"
Escape
Type `o"modules": { "editor": { "relativenumber": "no" } }`
Escape
Wait+Screen /Expected "boolean"/
Sleep 2500ms
Type ":w"
Enter
Type ":OrbitSettings reload"
Enter
Wait+Screen /orbit\.nvim settings/
Sleep 3s
Type `:s/"no"/false/`
Enter
Sleep 500ms
Type ":w"
Enter
Type ":OrbitSettings reload"
Enter
# With absolute line numbers, the last line has the number 4.
Wait+Screen / 4\s+\}/
Sleep 3s

# Beat 6: a terminal split.
Space
Type "th"
Wait+Screen /TERMINAL/
Sleep 500ms
Type "git status --short"
Enter
Wait+Screen /M lua\/demo\/greet\.lua/
Sleep 3s

Hide
Type "exit"
Enter
Sleep 1s
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
