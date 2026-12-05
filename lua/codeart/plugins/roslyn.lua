-- Razor and Blazor (csharp.razor = true) need roslyn-language-server
-- 5.12.0-1.26453.19 or newer (roslyn.nvim's requirement); Mason's package
-- is often older. When a Razor buffer opens and the server CodeArt will start
-- is older, show one red error with the fix (once per session). C# files
-- work with either server, so nothing is shown for them.
-- :CodeArtRazorSetup installs or updates the server as a .NET tool.

local M = {}

M.min_version = "5.12.0-1.26453.19"

local PACKAGE = "roslyn-language-server"
local SOURCE = "https://pkgs.dev.azure.com/azure-public/vside/_packaging/vs-impl/nuget/v3/index.json"
local INSTALL = "dotnet tool %s -g roslyn-language-server --prerelease --source " .. SOURCE

---The `dotnet tool install|update` command line.
---@param verb "install"|"update"
---@return string[]
function M.install_cmd(verb)
  return { "dotnet", "tool", verb, "-g", PACKAGE, "--prerelease", "--source", SOURCE }
end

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
    "Run :CodeArtRazorSetup to install the current build as a .NET tool (CodeArt then uses it instead of Mason's), "
      .. "or run this yourself, then restart Neovim:",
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

local NOTIFY = { title = "CodeArt: Razor setup", id = "codeart_razor_setup" }
local running

---:CodeArtRazorSetup: install (or update) roslyn-language-server as a .NET
---tool in the background, show its progress, then check the version again.
---@param opts? { on_done?: fun(result: { ok: boolean, version?: string, path?: string, message: string }) }
---@return vim.SystemObj?
function M.setup_tool(opts)
  opts = opts or {}
  local function done(ok, msg, level, version, path)
    running = nil
    vim.notify(msg, level, NOTIFY)
    if opts.on_done then
      opts.on_done({ ok = ok, version = version, path = path, message = msg })
    end
  end
  if running then
    vim.notify("roslyn-language-server is already being installed", vim.log.levels.WARN, NOTIFY)
    return nil
  end
  if vim.fn.executable("dotnet") == 0 then
    done(
      false,
      "dotnet is not on PATH: install the .NET SDK first (https://dotnet.microsoft.com/download)",
      vim.log.levels.ERROR
    )
    return nil
  end
  local verb = M.dotnet_tool() and "update" or "install"
  local cmd = M.install_cmd(verb)
  vim.notify(
    string.format(
      "%s roslyn-language-server (a minute or two)...\n%s",
      verb == "update" and "Updating" or "Installing",
      table.concat(cmd, " ")
    ),
    vim.log.levels.INFO,
    NOTIFY
  )
  local lines = {}
  local function on_output(_, data)
    if not data then
      return
    end
    for line in data:gmatch("[^\r\n]+") do
      lines[#lines + 1] = line
      if #lines > 20 then
        table.remove(lines, 1)
      end
    end
  end
  local ok, obj = pcall(vim.system, cmd, { text = true, stdout = on_output, stderr = on_output }, function(res)
    vim.schedule(function()
      if res.code ~= 0 then
        done(
          false,
          string.format("`%s` failed (exit %d):\n%s", table.concat(cmd, " "), res.code, table.concat(lines, "\n")),
          vim.log.levels.ERROR
        )
        return
      end
      local tool = M.dotnet_tool()
      if not tool then
        done(
          false,
          "dotnet finished, but roslyn-language-server is not in the .NET tools folder:\n" .. table.concat(lines, "\n"),
          vim.log.levels.ERROR
        )
        return
      end
      local outdated, version = M.outdated(tool)
      if outdated then
        done(
          false,
          string.format(
            "roslyn-language-server %s is installed (%s) but is still older than %s, which Razor needs.",
            version,
            tool,
            M.min_version
          ),
          vim.log.levels.WARN,
          version,
          tool
        )
        return
      end
      shown = false
      done(
        true,
        string.format(
          "roslyn-language-server %s is installed (%s). Restart Neovim to use it for C# and Razor files.",
          version or "(version unknown)",
          tool
        ),
        vim.log.levels.INFO,
        version,
        tool
      )
    end)
  end)
  if not ok then
    done(false, "could not start dotnet: " .. tostring(obj), vim.log.levels.ERROR)
    return nil
  end
  running = obj
  return obj
end

---Check when the first Razor (.razor, .cshtml) buffer opens.
function M.setup()
  vim.api.nvim_create_user_command("CodeArtRazorSetup", function()
    M.setup_tool()
  end, { desc = "Install or update roslyn-language-server (a .NET tool) for Razor and Blazor" })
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
