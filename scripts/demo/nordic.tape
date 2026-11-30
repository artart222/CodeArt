# Screenshot of the nordic theme for the README. Run from the repo root after
# ./scripts/demo/setup.sh:
#   vhs scripts/demo/nordic.tape
#   cp "$(ls /tmp/codeart-demo/nordic-frames/*.png | sort | tail -1)" utils/media/Screenshot7.png

Output "/tmp/codeart-demo/nordic-frames/"

Require nvim

Set Shell "bash"
Set FontFamily "JetBrainsMono Nerd Font"
Set FontSize 16
Set Width 1280
Set Height 720
Set Padding 10
Set Theme "Builtin Dark"

Hide
Type "source /tmp/codeart-demo/env.sh && cd /tmp/codeart-demo/project && clear" Enter
Sleep 500ms
Type "nvim src/greet.lua" Enter
Sleep 3s
Type ":colorscheme nordic" Enter
Sleep 500ms
Type " nt" Sleep 1s
Type "j" Sleep 300ms Enter Sleep 1s
Type ":wincmd l" Enter
Type ":echo" Enter
Sleep 2s
Show
Sleep 500ms
