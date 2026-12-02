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
