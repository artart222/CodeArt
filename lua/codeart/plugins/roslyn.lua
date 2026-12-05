-- Razor and Blazor (csharp.razor = true) need roslyn-language-server
-- 5.12.0-1.26453.19 or newer (roslyn.nvim's requirement); Mason's package
-- is often older. When a Razor buffer opens and the server CodeArt will start
-- is older, show one red error with the fix (once per session). C# files
-- work with either server, so nothing is shown for them.

local M = {}

M.min_version = "5.12.0-1.26453.19"

local PACKAGE = "roslyn-language-server"
local INSTALL = "dotnet tool %s -g roslyn-language-server --prerelease --source "
  .. "https://pkgs.dev.azure.com/azure-public/vside/_packaging/vs-impl/nuget/v3/index.json"

---The server installed with `dotnet tool install -g`, or nil.
---@return string?
function M.dotnet_tool()
  local win = vim.fn.has("win32") == 1
  local home = vim.env.DOTNET_CLI_HOME or vim.uv.os_homedir()
  local path = vim.fs.joinpath(home, ".dotnet", "tools", PACKAGE .. (win and ".exe" or ""))
  return vim.uv.fs_stat(path) and path or nil
end

---The server roslyn.nvim starts: CodeArt's dotnet tool first (see
---languages/csharp.lua), then Mason's, then whatever is on PATH.
---@return string?
function M.server_path()
  local tool = M.dotnet_tool()
  if tool then
    return tool
  end
  local win = vim.fn.has("win32") == 1
  local mason = vim.env.MASON
  if not mason or mason == "" then
    mason = vim.fs.joinpath(vim.fn.stdpath("data"), "mason")
  end
  local bin = vim.fs.joinpath(mason, "bin", PACKAGE .. (win and ".cmd" or ""))
  if vim.fn.executable(bin) == 1 then
    return bin
  end
  local found = vim.fn.exepath(PACKAGE)
  return found ~= "" and found or nil
end

---The version of a server installed as a .NET tool (`dotnet tool install`,
---and so Mason's nuget packages). The launcher is a link into, or sits next
---to, the tool's `.store/<package>/<version>` folder. For Mason's launcher in
---`bin` (a .cmd file on Windows) the folder is in the package. nil when the
---version cannot be told.
---@param path string the launcher, e.g. ~/.dotnet/tools/roslyn-language-server
---@return vim.Version?
function M.server_version(path)
  local real = vim.uv.fs_realpath(path) or path
  local from_link = real:match("[/\\]%.store[/\\]" .. vim.pesc(PACKAGE) .. "[/\\]([^/\\]+)")
  local version = from_link and vim.version.parse(from_link)
  if version then
    return version
  end
  local dir = vim.fs.dirname(path)
  local stores = {
    vim.fs.joinpath(dir, ".store", PACKAGE),
    vim.fs.joinpath(vim.fs.dirname(dir), "packages", PACKAGE, ".store", PACKAGE),
  }
  local best
  for _, store in ipairs(stores) do
    for name, kind in vim.fs.dir(store) do
      version = kind == "directory" and vim.version.parse(name) or nil
      if version and (not best or vim.version.gt(version, best)) then
        best = version
      end
    end
    if best then
      break
    end
  end
  return best
end

---Whether the server at `path` (default: the one that will start) is older
---than Razor needs. false when there is no server or its version is unknown.
---@param path? string
---@return boolean outdated
---@return string? version
---@return string? path
function M.outdated(path)
  path = path or M.server_path()
  local version = path and M.server_version(path)
  if not version then
    return false
  end
  local min = assert(vim.version.parse(M.min_version))
  return vim.version.lt(version, min), tostring(version), path
end

---The message shown for an outdated server.
---@param version string
---@param path string
---@return string
function M.message(version, path)
  local verb = M.dotnet_tool() and "update" or "install"
  return table.concat({
    string.format(
      "Razor and Blazor need roslyn-language-server %s or newer (roslyn.nvim's requirement), but %s is %s. "
        .. "Completion and diagnostics in Razor files may be missing until it is updated.",
      M.min_version,
      path,
      version
    ),
    "Install the current build as a .NET tool (CodeArt then uses it instead of Mason's) and restart Neovim:",
    "  " .. string.format(INSTALL, verb),
    "C# files work with the older server.",
  }, "\n")
end

local shown = false

---Show the error, at most once per session.
---@return boolean shown
function M.check()
  if shown then
    return false
  end
  local outdated, version, path = M.outdated()
  if not outdated then
    return false
  end
  shown = true
  vim.notify(M.message(version, path), vim.log.levels.ERROR, { title = "CodeArt" })
  return true
end

---Check when the first Razor (.razor, .cshtml) buffer opens.
function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("codeart_razor_check", { clear = true }),
    pattern = "razor",
    desc = "CodeArt: error when the Roslyn server is too old for Razor",
    callback = function()
      -- After the buffer is shown, so the error is not hidden by the redraw.
      vim.schedule(M.check)
    end,
  })
end

return M
