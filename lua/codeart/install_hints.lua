-- Install commands for the programs CodeArt and its language packs use, per
-- package manager. :checkhealth codeart shows the one for the current OS.

local M = {}

-- Package managers in the order they are looked for on Linux.
M.linux_managers = { "apt", "pacman", "dnf", "zypper", "apk" }

-- How each package manager installs a package.
M.commands = {
  brew = "brew install %s",
  apt = "sudo apt install %s",
  pacman = "sudo pacman -S %s",
  dnf = "sudo dnf install %s",
  zypper = "sudo zypper install %s",
  apk = "sudo apk add %s",
  winget = "winget install --id %s -e",
}

-- tool -> package manager -> package name, a full command when it starts
-- with "!" (for tools a package manager does not ship), or advice text when
-- it starts with "?". `any` is the fallback for every manager.
M.packages = {
  neovim = {
    brew = "neovim",
    apt = "?Debian and Ubuntu ship an old Neovim: use the AppImage or tarball from https://github.com/neovim/neovim/releases",
    pacman = "neovim",
    dnf = "neovim",
    zypper = "neovim",
    apk = "neovim",
    winget = "Neovim.Neovim",
  },
  git = { brew = "git", apt = "git", pacman = "git", dnf = "git", zypper = "git", apk = "git", winget = "Git.Git" },
  cc = {
    brew = "!xcode-select --install",
    apt = "build-essential",
    pacman = "base-devel",
    dnf = "gcc make",
    zypper = "gcc make",
    apk = "build-base",
    winget = "zig.zig",
  },
  rg = {
    brew = "ripgrep",
    apt = "ripgrep",
    pacman = "ripgrep",
    dnf = "ripgrep",
    zypper = "ripgrep",
    apk = "ripgrep",
    winget = "BurntSushi.ripgrep.MSVC",
  },
  fd = {
    brew = "fd",
    apt = "fd-find",
    pacman = "fd",
    dnf = "fd-find",
    zypper = "fd",
    apk = "fd",
    winget = "sharkdp.fd",
  },
  ["tree-sitter"] = {
    brew = "tree-sitter-cli",
    pacman = "tree-sitter-cli",
    apk = "tree-sitter-cli",
    any = "!cargo install --locked tree-sitter-cli",
  },
  node = {
    brew = "node",
    apt = "nodejs npm",
    pacman = "nodejs npm",
    dnf = "nodejs npm",
    zypper = "nodejs npm",
    apk = "nodejs npm",
    winget = "OpenJS.NodeJS.LTS",
  },
  python = {
    brew = "python",
    apt = "python3 python3-venv python3-pip",
    pacman = "python python-pip",
    dnf = "python3 python3-pip",
    zypper = "python3 python3-pip",
    apk = "python3 py3-pip",
    winget = "Python.Python.3.13",
  },
  go = {
    brew = "go",
    apt = "golang-go",
    pacman = "go",
    dnf = "golang",
    zypper = "go",
    apk = "go",
    winget = "GoLang.Go",
  },
  cargo = {
    brew = "rustup",
    apt = "cargo",
    pacman = "rust",
    dnf = "cargo",
    zypper = "cargo",
    apk = "cargo",
    winget = "Rustlang.Rustup",
  },
  java = {
    -- Java 25: the current jdtls does not start on older versions.
    brew = "openjdk@25",
    apt = "openjdk-25-jdk",
    pacman = "jdk25-openjdk",
    dnf = "java-25-openjdk-devel",
    zypper = "java-25-openjdk-devel",
    apk = "openjdk25",
    winget = "EclipseAdoptium.Temurin.25.JDK",
  },
  dotnet = {
    brew = "!brew install --cask dotnet-sdk",
    apt = "dotnet-sdk-8.0",
    pacman = "dotnet-sdk",
    dnf = "dotnet-sdk-8.0",
    zypper = "?see https://learn.microsoft.com/dotnet/core/install/linux",
    apk = "dotnet8-sdk",
    winget = "Microsoft.DotNet.SDK.8",
  },
  php = {
    brew = "php",
    apt = "php-cli",
    pacman = "php",
    dnf = "php-cli",
    zypper = "php8",
    apk = "php84",
    winget = "PHP.PHP.8.4",
  },
  ruby = {
    -- With the headers: ruby-lsp builds a native extension when it installs.
    brew = "ruby",
    apt = "ruby-full build-essential",
    pacman = "ruby base-devel",
    dnf = "ruby-devel gcc make",
    zypper = "ruby-devel gcc make",
    apk = "ruby ruby-dev build-base",
    winget = "RubyInstallerTeam.RubyWithDevKit.3.4",
  },
  zig = {
    brew = "zig",
    apt = "?Debian and Ubuntu do not ship a current Zig: download it from https://ziglang.org/download/",
    pacman = "zig",
    dnf = "zig",
    zypper = "zig",
    apk = "zig",
    winget = "zig.zig",
  },
  terraform = {
    -- Homebrew core stopped at Terraform 1.5 (licence change): use HashiCorp's
    -- tap, or OpenTofu (`brew install opentofu`).
    brew = "!brew install hashicorp/tap/terraform (or brew install opentofu)",
    apt = "?Add HashiCorp's apt repository (https://developer.hashicorp.com/terraform/install), or install OpenTofu (https://opentofu.org/docs/intro/install/)",
    pacman = "terraform",
    dnf = "?Add HashiCorp's dnf repository (https://developer.hashicorp.com/terraform/install), or install OpenTofu (https://opentofu.org/docs/intro/install/)",
    zypper = "?Install Terraform from https://developer.hashicorp.com/terraform/install, or OpenTofu from https://opentofu.org/docs/intro/install/",
    apk = "opentofu",
    winget = "Hashicorp.Terraform",
  },
  pwsh = {
    brew = "!brew install --cask powershell",
    pacman = "?Install powershell-bin from the AUR",
    winget = "Microsoft.PowerShell",
    any = "?Install PowerShell 7: https://learn.microsoft.com/powershell/scripting/install/installing-powershell",
  },
  swift = {
    brew = "!xcode-select --install",
    winget = "Swift.Toolchain",
    any = "?Install Swift from https://www.swift.org/install/ (swiftly on Linux)",
  },
  dart = {
    brew = "!brew tap dart-lang/dart && brew install dart",
    pacman = "dart",
    any = "?Install the Dart SDK from https://dart.dev/get-dart (Flutter includes it)",
  },
  latex = {
    brew = "!brew install --cask mactex-no-gui",
    apt = "latexmk texlive-latex-extra",
    pacman = "texlive-binextra texlive-latexextra",
    dnf = "latexmk texlive-scheme-medium",
    winget = "MiKTeX.MiKTeX",
    any = "?Install TeX Live (https://tug.org/texlive/) or Tectonic (https://tectonic-typesetting.github.io/)",
  },
  typst = {
    brew = "typst",
    pacman = "typst",
    apk = "typst",
    winget = "Typst.Typst",
    any = "?Install Typst from https://github.com/typst/typst#installation (tinymist already compiles Typst files in the editor)",
  },
  nix = {
    winget = "?Nix runs on Windows through WSL: install it there from https://nixos.org/download/",
    any = "?Install Nix from https://nixos.org/download/",
  },
  erlang = {
    brew = "erlang",
    apt = "erlang",
    pacman = "erlang",
    dnf = "erlang",
    zypper = "erlang",
    apk = "erlang",
    winget = "Ericsson.ErlangOTP",
  },
  rebar3 = {
    brew = "rebar3",
    apt = "rebar3",
    pacman = "rebar3",
    dnf = "erlang-rebar3",
    zypper = "?Install rebar3 from https://rebar3.org/docs/getting-started/",
    apk = "rebar3",
    winget = "?Install rebar3 from https://rebar3.org/docs/getting-started/ (rebar3.cmd next to the rebar3 escript)",
  },
  elixir = {
    brew = "elixir",
    apt = "elixir erlang-dev",
    pacman = "elixir",
    dnf = "elixir",
    zypper = "elixir",
    apk = "elixir",
    winget = "?Use the Elixir installer from https://elixir-lang.org/install.html#windows",
  },
  clojure = {
    brew = "clojure/tools/clojure",
    apt = "?Install the Clojure CLI with the script from https://clojure.org/guides/install_clojure (and a JDK: openjdk-21-jdk)",
    pacman = "clojure",
    dnf = "?Install the Clojure CLI with the script from https://clojure.org/guides/install_clojure",
    zypper = "?Install the Clojure CLI with the script from https://clojure.org/guides/install_clojure",
    apk = "?Install the Clojure CLI with the script from https://clojure.org/guides/install_clojure",
    winget = "?Use the Clojure CLI for Windows from https://github.com/casselc/clj-msi, or Leiningen",
  },
  lein = {
    brew = "leiningen",
    apt = "leiningen",
    pacman = "leiningen",
    dnf = "?Install Leiningen with the script from https://leiningen.org",
    zypper = "?Install Leiningen with the script from https://leiningen.org",
    apk = "?Install Leiningen with the script from https://leiningen.org",
    winget = "?Install Leiningen from https://leiningen.org (lein.bat)",
  },
  bear = {
    brew = "bear",
    apt = "bear",
    pacman = "bear",
    dnf = "bear",
    zypper = "bear",
    apk = "bear",
    winget = "?Bear does not run on Windows: use compiledb (pip install compiledb)",
  },
  cmake = {
    brew = "cmake",
    apt = "cmake",
    pacman = "cmake",
    dnf = "cmake",
    zypper = "cmake",
    apk = "cmake",
    winget = "Kitware.CMake",
  },
  r = {
    brew = "r",
    apt = "r-base r-base-dev",
    pacman = "r",
    dnf = "R",
    zypper = "R-base R-base-devel",
    apk = "R R-dev",
    winget = "RProject.R",
  },
  clipboard = {
    brew = "?nothing to install: pbcopy and pbpaste are built into macOS",
    apt = "!sudo apt install xclip (X11) or sudo apt install wl-clipboard (Wayland)",
    pacman = "!sudo pacman -S xclip (X11) or sudo pacman -S wl-clipboard (Wayland)",
    dnf = "!sudo dnf install xclip (X11) or sudo dnf install wl-clipboard (Wayland)",
    zypper = "!sudo zypper install xclip (X11) or sudo zypper install wl-clipboard (Wayland)",
    apk = "!sudo apk add xclip (X11) or sudo apk add wl-clipboard (Wayland)",
    winget = "!scoop install win32yank (or put win32yank.exe on PATH)",
  },
  nerd_font = {
    brew = "!brew install --cask font-jetbrains-mono-nerd-font",
    pacman = "ttf-jetbrains-mono-nerd",
    winget = "DEVCOM.JetBrainsMonoNerdFont",
    any = "?download one from https://www.nerdfonts.com/font-downloads and install it",
  },
}

-- Programs a language pack's `needs` can name -> the M.packages key.
M.runtime_tool = {
  npm = "node",
  node = "node",
  python = "python",
  python3 = "python",
  go = "go",
  cargo = "cargo",
  java = "java",
  dotnet = "dotnet",
  php = "php",
  ruby = "ruby",
  gem = "ruby",
  zig = "zig",
  terraform = "terraform",
  tofu = "terraform",
  pwsh = "pwsh",
  powershell = "pwsh",
  dart = "dart",
  flutter = "dart",
  swift = "swift",
  latexmk = "latex",
  tectonic = "latex",
  typst = "typst",
  nix = "nix",
  elixir = "elixir",
  mix = "elixir",
  erl = "erlang",
  erlc = "erlang",
  escript = "erlang",
  rebar3 = "rebar3",
  clojure = "clojure",
  clj = "clojure",
  lein = "lein",
  cmake = "cmake",
  ctest = "cmake",
  R = "r",
  Rscript = "r",
}

---The package manager to suggest on this machine: "brew", "winget", a Linux
---manager from M.linux_managers, or nil.
---@param env? { os?: string, executable?: fun(name: string): boolean }
---@return string?
function M.package_manager(env)
  env = env or {}
  local sysname = env.os or vim.uv.os_uname().sysname
  local executable = env.executable or function(name)
    return vim.fn.executable(name) == 1
  end
  if sysname == "Darwin" then
    return "brew"
  elseif sysname:match("Windows") then
    return "winget"
  end
  for _, pm in ipairs(M.linux_managers) do
    local bin = pm == "apt" and "apt-get" or pm
    if executable(bin) then
      return pm
    end
  end
  if executable("brew") then
    return "brew"
  end
  return nil
end

---The command (or advice) that installs `tool` with package manager `pm`.
---@param tool string key of M.packages
---@param pm? string package manager (default: M.package_manager())
---@return string? command, boolean? prose true when it is advice text, not a command
function M.command(tool, pm)
  pm = pm or M.package_manager()
  local entry = M.packages[tool]
  if not entry then
    return nil
  end
  local pkg = (pm and entry[pm]) or entry.any
  if not pkg then
    return nil
  end
  local mark = pkg:sub(1, 1)
  if mark == "!" or mark == "?" then
    return pkg:sub(2), mark == "?"
  end
  return (pm and M.commands[pm] or "install %s"):format(pkg)
end

---A health advice line: "Install it: <command>", or nil without a command.
---@param tool string
---@param pm? string
---@return string?
function M.advice(tool, pm)
  local cmd, prose = M.command(tool, pm)
  if not cmd then
    return nil
  end
  return prose and (cmd:sub(1, 1):upper() .. cmd:sub(2)) or ("Install: " .. cmd)
end

return M
