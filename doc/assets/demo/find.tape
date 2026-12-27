# The pickers: files by name, then a grep with its preview. Run it through
# record.lua, which supplies the output and the session that the hidden line enters.
# The grep query matches one file, because rg returns the matches of several files
# in a random order. The tape types the query in two parts, so this file does not
# match it.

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

# Beat 2: the grep picker lists the matches with their preview.
Space
Type "sg"
Sleep 500ms
Type@20ms "Orbit.BlinkCmdline"
Type@20ms "Events"
Wait+Screen /cmdline\.lua:/
Sleep 2500ms

# Beat 3: the selected match opens.
Enter
Wait+Screen /NORMAL/
Sleep 500ms
# The language server loads the workspace off camera, as in code.tape. So the
# GIF never ends on a progress notice.
Hide
Wait+Screen /lua_ls/
Sleep 15s
Show
Sleep 2500ms

Hide
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
