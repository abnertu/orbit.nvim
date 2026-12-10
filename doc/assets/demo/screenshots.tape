# Take the three README stills: the dashboard, the leader key groups and the
# Hangar tool view. Run it through record.lua, which supplies the output and the
# session that the hidden line enters.
# VHS writes a screenshot with its next frame. So each Screenshot has a Sleep after
# it: the next key then cannot change the picture, and a hidden tape has no frame.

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
Wait+Screen /Powered By/
Wait+Screen /Neovim loaded/
# The project has the key 6, so the five recent files are above it.
Wait+Screen /~\/orbit\.nvim\s+6/
Sleep 1s
Screenshot dashboard.png
Sleep 500ms

# The leader key alone opens the key guide with the leader groups.
Space
Wait+Screen /diagnostics/
Sleep 1s
Screenshot keys.png
Sleep 500ms
Escape
Sleep 300ms

# Hangar lists the tools of the current filetype, so open a Lua file first.
# The language server loads the workspace first, so its notices are gone.
Type ":edit lua/orbit/init.lua"
Enter
Wait+Screen /NORMAL/
Sleep 15s
Type ":Hangar"
Enter
Wait+Screen /Installation:/
Sleep 1s
Screenshot hangar.png
Sleep 500ms

Hide
Type "q"
Sleep 500ms

Hide
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
