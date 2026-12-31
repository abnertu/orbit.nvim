# A saved setting is checked before it applies. The line numbers of the upper window
# show the value in use: relative at first, still relative after the refused reload,
# and absolute after the accepted one. Run it through record.lua, which supplies the
# output and the session that the hidden line enters.

Set Shell bash
Set FontSize 20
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

# Open a source file above and the settings file below. The file holds the default
# value, so the first frame shows what the setting does.
Type "nvim justfile"
Enter
Wait+Screen /NORMAL/
Type "12G"
Type ":belowright split"
Enter
Type ":OrbitSettings"
Enter
Wait+Screen /\$schema/
Type@5ms `:call setline(2, getline(2) .. ",")`
Enter
Type@5ms `:call append(2, ['  "modules": {', '    "editor": {', '      "relativenumber": true', '    }', '  }'])`
Enter
Type ":w"
Enter
Type "5G$b"
Sleep 5s
Show

# Beat 1: relative line numbers, and the saved value that sets them.
Sleep 2500ms

# Beat 2: a value of the wrong type. The JSON language server reads the schema and
# marks it.
Type `:s/true/"no"/`
Enter
Wait+Screen /Expected "boolean"/
Sleep 2500ms

# Beat 3: the reload refuses the value and names its path. The line numbers stay.
Type ":w"
Enter
Type ":OrbitSettings reload"
Sleep 500ms
Enter
Wait+Screen /orbit\.nvim settings/
Sleep 3500ms

# Beat 4: a valid value.
Type `:s/"no"/false/`
Enter
Sleep 1s
Type ":w"
Enter
Type ":OrbitSettings reload"
Sleep 500ms
Enter

# Proof: the upper window shows absolute line numbers.
Wait+Screen / 7\s+@just --list/
Sleep 3500ms

Hide
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
