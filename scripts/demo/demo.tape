# CodeArt README demo. Run from the repo root after ./scripts/demo/setup.sh:
#   vhs scripts/demo/demo.tape
# Needs vhs (https://github.com/charmbracelet/vhs) and JetBrainsMono Nerd Font.

Output docs/assets/demo.gif

Require nvim

Set Shell "bash"
Set FontFamily "JetBrainsMono Nerd Font"
Set FontSize 16
Set Width 1280
Set Height 720
Set Padding 10
Set Framerate 24
Set TypingSpeed 60ms
Set Theme "Builtin Dark"

Hide
Type "source /tmp/codeart-demo/env.sh && cd /tmp/codeart-demo/project && clear" Enter
Sleep 500ms
Show

# Dashboard
Type "nvim" Sleep 300ms Enter
Sleep 3s

# Fuzzy finding (Telescope): <leader>ff
Type " ff" Sleep 800ms
Type "main" Sleep 1s Enter
Sleep 1.5s

# File tree (neo-tree): <leader>nt, open src/, close again
Type " nt" Sleep 1s
Type "kk" Sleep 400ms Enter Sleep 1.5s
Type " nt" Sleep 800ms

# LSP completion (blink.cmp), signature popup and end-of-line parameter hint
Type "Go" Sleep 300ms
Type "print(greet.gr" Sleep 1.5s
Type "eet(" Sleep 2s
Type '"Artin", ' Sleep 2.5s
Type "true" Sleep 800ms
Escape Sleep 800ms

# Theme picker with live preview: <leader>cp
Type " cp" Sleep 800ms
Type "nordic" Sleep 1.5s Enter
Sleep 2s

# Zen mode (snacks.nvim): <leader>bz, toggle again to leave
Type " bz" Sleep 2s
Type " bz" Sleep 1s

Type ":qa!" Enter
Sleep 500ms
