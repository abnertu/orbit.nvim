# Take the three README screenshots: the dashboard, a file with Git signs and the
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
Sleep 1s
Screenshot dashboard.png
Sleep 500ms

# The picker shows the count of its matches.
Space
Type "ff"
Wait+Screen /3\/3/
Type "greet"
Wait+Screen /1\/3/
Enter
Wait+Screen /main ~2/
Type "]h"
Wait+Screen /Hunk 1 of 2/
# The hunk message goes away, and the status line shows the mode again.
Sleep 5s
Escape
Wait+Screen /NORMAL/
Screenshot editing.png
Sleep 500ms

Type ":Hangar"
Enter
Wait+Screen /mason package not found/
Sleep 1s
Screenshot hangar.png
Sleep 500ms

Hide
Type "q"
Sleep 500ms
Type ":qa!"
Enter
Wait
Type "exit"
Enter
Sleep 500ms
