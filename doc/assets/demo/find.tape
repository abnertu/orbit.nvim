# The pickers: files by name, then a grep with its preview. Run it through
# record.lua, which supplies the output and the session that the hidden line enters.
# The grep query matches only files under lua/orbit/, so no test file shows. The
# tape types the query in two parts, so this file does not match it.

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

Type "nvim"
Enter
Wait+Screen /Neovim loaded/
Sleep 1s

# Beat 1: the file picker with its preview.
Space
Type "ff"
Sleep 500ms
Type@20ms "statusline/"
Wait+Screen /render\.lua/
Sleep 1500ms
Escape
Sleep 300ms

# Beat 2: the grep picker lists matches in several files.
Space
Type "sg"
Sleep 500ms
Type@20ms "Orbit.Colors"
Type@20ms "Options"
Wait+Screen /runtime\.lua:/
Sleep 2500ms

# Beat 3: the selected match opens.
Enter
Wait+Screen /NORMAL/
Sleep 2500ms

Hide
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
