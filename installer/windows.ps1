# Install CodeArt system dependencies for Windows.
#
# Uses winget when it is available (Windows 10 1809+ and Windows 11 ship it as
# "App Installer") and falls back to Chocolatey for any package winget cannot
# install, or for everything when winget is missing.
#
#   powershell.exe -ExecutionPolicy Bypass -File installer\windows.ps1
#   ... -PackageManager choco     # Chocolatey only (the pre-2.9 behaviour)
#   ... -PackageManager winget    # winget only, no Chocolatey fallback
#   ... -DryRun                   # print what would be installed, change nothing
#
# The CODEART_PACKAGE_MANAGER environment variable sets the default for
# -PackageManager. Works in Windows PowerShell 5.1 and PowerShell 7.

param(
    [ValidateSet("auto", "winget", "choco")]
    [string]$PackageManager = $(if ($env:CODEART_PACKAGE_MANAGER) { $env:CODEART_PACKAGE_MANAGER } else { "auto" }),
    [switch]$DryRun
)

[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072

# Command name, winget id, Chocolatey package. An empty command means "always
# install" (fonts have no command to look for).
$Packages = @(
    @{ Cmd = "nvim";        Winget = "Neovim.Neovim";                    Choco = "neovim" },
    @{ Cmd = "python";      Winget = "Python.Python.3.13";               Choco = "python" },
    @{ Cmd = "curl";        Winget = "cURL.cURL";                        Choco = "curl" },
    @{ Cmd = "git";         Winget = "Git.Git";                          Choco = "git" },
    @{ Cmd = "7z";          Winget = "7zip.7zip";                        Choco = "7zip" },
    @{ Cmd = "make";        Winget = "ezwinports.make";                  Choco = "make" },
    @{ Cmd = "node";        Winget = "OpenJS.NodeJS.LTS";                Choco = "nodejs" },
    @{ Cmd = "gcc";         Winget = "BrechtSanders.WinLibs.POSIX.UCRT"; Choco = "mingw" },
    @{ Cmd = "rg";          Winget = "BurntSushi.ripgrep.MSVC";          Choco = "ripgrep" },
    @{ Cmd = "fd";          Winget = "sharkdp.fd";                       Choco = "fd" },
    @{ Cmd = "tree-sitter"; Winget = "tree-sitter.tree-sitter-cli";      Choco = "tree-sitter" },
    @{ Cmd = "";            Winget = "DEVCOM.JetBrainsMonoNerdFont";     Choco = "nerd-fonts-JetBrainsMono"; Name = "JetBrainsMono Nerd Font" }
)

function Update-SessionPath {
    if ($env:OS -ne "Windows_NT") { return }
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
}

function Test-Command([string]$Name) {
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

$script:HasWinget = ($PackageManager -ne "choco") -and (Test-Command "winget")
if ($PackageManager -eq "winget" -and -not $script:HasWinget) {
    Write-Error "winget was requested but is not installed. Install App Installer from the Microsoft Store, or run with -PackageManager choco."
    exit 1
}

$script:ChocoReady = $false

function Install-Chocolatey {
    if ($script:ChocoReady -or (Test-Command "choco")) { return $true }
    if ($PackageManager -eq "winget") { return $false }
    Write-Host "Chocolatey is not installed. Installing Chocolatey..."
    if ($DryRun) { Write-Host "[dry run] install Chocolatey"; $script:ChocoReady = $true; return $true }
    Set-ExecutionPolicy Bypass -Scope Process -Force
    Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1')) | Out-Host
    Update-SessionPath
    return (Test-Command "choco")
}

function Install-WithWinget([string]$Id) {
    if ($DryRun) { Write-Host "[dry run] winget install --id $Id"; return $true }
    winget install --id $Id --exact --silent --source winget --accept-source-agreements --accept-package-agreements --disable-interactivity | Out-Host
    # 0x8A15002B: already installed, no newer version.
    return ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq -1978335189)
}

function Install-WithChoco([string]$Package) {
    if (-not (Install-Chocolatey)) { return $false }
    if ($DryRun) { Write-Host "[dry run] choco install $Package -y"; return $true }
    choco install $Package -y | Out-Host
    return ($LASTEXITCODE -eq 0)
}

$script:Failed = @()

function Install-Package($Pkg) {
    $name = if ($Pkg.Name) { $Pkg.Name } else { $Pkg.Cmd }
    if ($Pkg.Cmd -and (Test-Command $Pkg.Cmd)) {
        Write-Host "$name is installed. Checking next dependency..."
        return
    }
    Write-Host "Installing $name..."
    $ok = $false
    if ($script:HasWinget) {
        $ok = Install-WithWinget $Pkg.Winget
        if (-not $ok -and $PackageManager -eq "auto") {
            Write-Host "winget could not install $name; trying Chocolatey."
        }
    }
    if (-not $ok -and $PackageManager -ne "winget") {
        $ok = Install-WithChoco $Pkg.Choco
    }
    if (-not $ok) { $script:Failed += $name }
    Update-SessionPath
}

if ($script:HasWinget) {
    Write-Host "Using winget (Chocolatey as fallback: $($PackageManager -eq 'auto'))."
} else {
    Write-Host "Using Chocolatey."
}

Write-Host "Installing dependencies"
foreach ($p in $Packages) { Install-Package $p }

if (-not $DryRun) {
    if (Test-Command "pip3") {
        pip3 install --user pynvim
    } elseif (Test-Command "pip") {
        pip install --user pynvim
    } else {
        Write-Host "pip/pip3 not found; skip pynvim."
    }

    if (Test-Command "npm") {
        npm install -g neovim
    } else {
        Write-Host "npm not found; skip neovim npm package."
    }
}

Update-SessionPath

if ($script:Failed.Count -gt 0) {
    Write-Host "Could not install: $($script:Failed -join ', '). Install them yourself, then run :checkhealth codeart."
    Write-Host "Installation process finished with errors"
    exit 1
}

Write-Host "Dependencies installed"
Write-Host "Installation process finished"
Write-Host "Open a new terminal so the updated PATH is used."
Write-Host "Next: open nvim, wait for the plugins to install, run :CodeArtSetup, then :checkhealth codeart."
Write-Host "Your settings, plugins and key maps go in the user\ folder of the config (:CodeArtConfig opens user\settings.lua)."
