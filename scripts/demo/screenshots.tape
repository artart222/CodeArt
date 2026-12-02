# Screenshots for the README and the docs. Run from the repo root after
# ./scripts/demo/setup.sh:
#   vhs scripts/demo/screenshots.tape     # raw PNGs in /tmp/codeart-demo/shots/
#   ./scripts/demo/optimize.sh            # compressed copies in docs/assets/screenshots/
# Needs vhs (https://github.com/charmbracelet/vhs) and JetBrainsMono Nerd Font.

Output "/tmp/codeart-demo/shots/recording.gif"

Require nvim

Set Shell "bash"
Set FontFamily "JetBrainsMono Nerd Font"
Set FontSize 16
Set Width 1440
Set Height 860
Set Padding 12
Set Framerate 10
Set TypingSpeed 40ms
Set Theme "Builtin Dark"

# Default settings, a clean project.
Hide
Type "source /tmp/codeart-demo/env.sh && cd /tmp/codeart-demo/project && git checkout -q -- . && rm -rf $XDG_CONFIG_HOME/nvim/user && clear" Enter
Sleep 500ms
Show

# 1. Dashboard (default theme: Enfocado)
Type "nvim" Enter
Sleep 3s
Screenshot "/tmp/codeart-demo/shots/dashboard.png"
Type ":qa!" Enter
Sleep 500ms

# 2. LSP completion with documentation, and a diagnostic (wrong argument type)
Hide
Type `printf 'local n = util.clamp("ten", 0, 10)\n' >> main.lua && clear` Enter
Sleep 300ms
Show
Type "nvim main.lua" Enter
Sleep 5s
Type "Go" Sleep 300ms
Type "local value = util." Sleep 3s
Screenshot "/tmp/codeart-demo/shots/lsp-completion.png"
Escape Sleep 300ms
Type ":qa!" Enter
Sleep 500ms
Hide
Type "git checkout -q -- . && clear" Enter
Sleep 300ms
Show

# 3. Telescope file search with preview (Tokyonight)
Type "nvim main.lua" Enter
Sleep 3s
Type ":colorscheme tokyonight" Enter
Type ":echo" Enter
Sleep 500ms
Type " ff" Sleep 1s
Type "gree" Sleep 2s
Screenshot "/tmp/codeart-demo/shots/picker-telescope.png"
Escape Escape Sleep 500ms
Type ":qa!" Enter
Sleep 500ms

# 4. The snacks.nvim picker (config.picker = "snacks", Onedark)
Hide
Type `mkdir -p $XDG_CONFIG_HOME/nvim/user && printf 'return { config = { picker = "snacks" } }\n' > $XDG_CONFIG_HOME/nvim/user/settings.lua && clear` Enter
Sleep 300ms
Show
Type "nvim main.lua" Enter
Sleep 3s
Type ":colorscheme onedark" Enter
Type ":echo" Enter
Sleep 500ms
Type " ff" Sleep 1s
Type "gree" Sleep 2s
Screenshot "/tmp/codeart-demo/shots/picker-snacks.png"
Escape Escape Sleep 500ms
Type ":qa!" Enter
Sleep 500ms
Hide
Type "rm -rf $XDG_CONFIG_HOME/nvim/user && clear" Enter
Sleep 300ms
Show

# 5. File tree, git signs, bufferline and statusline (Nordic)
Hide
Type `perl -0pi -e 's/\nreturn M\n\z/\nfunction M.shout(name)\n  return M.greet(name, true):upper()\nend\n\nreturn M\n/' src/greet.lua && clear` Enter
Sleep 300ms
Show
Type "nvim src/util.lua src/greet.lua" Enter
Sleep 3s
Type ":colorscheme nordic" Enter
Type ":echo" Enter
Sleep 500ms
Type ":bnext" Enter
Sleep 300ms
Type " nt" Sleep 1.5s
Type ":wincmd l" Enter
Type ":16" Enter
Type ":echo" Enter
Sleep 2s
Screenshot "/tmp/codeart-demo/shots/file-tree.png"
Type ":qa!" Enter
Sleep 500ms
Hide
Type "git checkout -q -- . && clear" Enter
Sleep 300ms
Show

# 6. which-key after pressing <leader>l (Nightfly)
Type "nvim main.lua" Enter
Sleep 3s
Type ":colorscheme nightfly" Enter
Type ":echo" Enter
Sleep 500ms
Type " l" Sleep 2.5s
Screenshot "/tmp/codeart-demo/shots/which-key.png"
Escape Sleep 300ms
Type ":qa!" Enter
Sleep 500ms
