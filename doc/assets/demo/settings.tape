# Saved settings: the JSON language server reads the generated schema and marks an
# invalid value. The reload rejects it, and applies the valid value. Run it through
# record.lua, which supplies the output and the session that the hidden line enters.

Set Shell bash
Set FontSize 15
Set LetterSpacing 0
Set FontFamily "FiraCode Nerd Font"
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

Type "nvim"
Enter
Wait+Screen /Neovim loaded/
# The project has the key 6, so the five recent files are above it.
Wait+Screen /~\/orbit\.nvim\s+6/
Sleep 500ms

# Beat 1: the settings file with its schema.
Type ":OrbitSettings"
Enter
Wait+Screen /\$schema/
Sleep 1s

# Beat 2: the JSON language server marks the invalid value.
Type "jA,"
Escape
Type `o"modules": { "editor": { "relativenumber": "no" } }`
Escape
Wait+Screen /Expected "boolean"/
Sleep 2500ms

# Beat 3: the reload rejects the value in one line.
Type ":w"
Enter
Type ":OrbitSettings reload"
Enter
Wait+Screen /orbit\.nvim settings/
Sleep 3s

# Beat 4: the valid value applies. With absolute line numbers, the last line has
# the number 4.
Type `:s/"no"/false/`
Enter
Sleep 500ms
Type ":w"
Enter
Type ":OrbitSettings reload"
Enter
Wait+Screen / 4\s+\}/
Sleep 3s

Hide
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
