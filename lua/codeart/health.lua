-- :checkhealth codeart
local M = {}

local health = vim.health
local fn = vim.fn

local function short(path)
  return fn.fnamemodify(path, ":~")
end

local function first_executable(names)
  for _, name in ipairs(names) do
    if fn.executable(name) == 1 then
      return name
    end
  end
  return nil
end

local function first_line(cmd)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true }):wait(5000)
  end)
  if not ok or not res or res.code ~= 0 then
    return nil
  end
  return vim.split(vim.trim(res.stdout or ""), "\n")[1]
end

local function check_neovim()
  health.start("Neovim")
  local utils = require("codeart.utils")
  local v = vim.version()
  local have = string.format("%d.%d.%d", v.major, v.minor, v.patch)
  local need = utils.minimum_version_needed:gsub("^nvim%-", "")
  if utils.has_minimum_version() then
    health.ok(string.format("Neovim %s (CodeArt needs %s or newer)", have, need))
    if v.prerelease then
      health.info("This is a development build of Neovim; CodeArt is tested on stable releases and nightly")
    end
  else
    local hint = require("codeart.install_hints").advice("neovim")
    health.error(string.format("Neovim %s is too old (CodeArt needs %s or newer)", have, need), {
      "Upgrade Neovim with your OS package manager or from https://github.com/neovim/neovim/releases",
      hint,
    })
  end
end

---Load a settings file again without notifications.
---@return table|nil settings, string|nil error
local function try_load(path)
  local chunk, err = loadfile(path)
  if not chunk then
    return nil, err
  end
  local ok, result = pcall(chunk)
  if not ok then
    return nil, tostring(result)
  end
  if result == nil then
    return {}, nil
  end
  if type(result) ~= "table" then
    return nil, "must return a table (got " .. type(result) .. ")"
  end
  return result, nil
end

local function check_settings()
  health.start("Settings")
  local uc = require("codeart.user_config")
  local exists = function(p)
    return vim.uv.fs_stat(p) ~= nil
  end

  if not exists(uc.example_file) then
    health.warn(
      short(uc.example_file) .. " is missing; user/settings.lua cannot be created from it",
      { "Restore it with `git checkout -- user_settings.example.lua` in the config folder" }
    )
  end

  local user
  if exists(uc.user_file) then
    local loaded, err = try_load(uc.user_file)
    if loaded then
      user = loaded
      health.ok(short(uc.user_file) .. " exists and loads")
      if uc.load_error and uc.source == uc.user_file then
        health.info("It failed to load at startup and has been fixed since; restart Neovim to use it")
      end
    else
      health.error(short(uc.user_file) .. " does not load, so CodeArt uses its defaults: " .. err, {
        "Fix the error, or move the file away and restart to get a fresh copy of the example",
      })
    end
  elseif uc.source == uc.legacy_file then
    health.info("user/settings.lua does not exist yet; the edited lua/user_settings.lua is used for now")
  else
    health.warn(short(uc.user_file) .. " does not exist; CodeArt uses its defaults", {
      "Run :CodeArtConfig to create it from user_settings.example.lua",
    })
  end

  local legacy = uc.legacy_status()
  local declined = exists(uc.declined_marker)
  if legacy == "modified" then
    if not exists(uc.user_file) and not declined then
      health.warn("lua/user_settings.lua has edits and the move to user/settings.lua is pending", {
        "Run :CodeArtMigrateSettings (or :CodeArtConfig) to copy your edits into user/settings.lua",
        "Then restore the tracked file: git -C " .. short(uc.root) .. " checkout -- lua/user_settings.lua",
      })
      local loaded = try_load(uc.legacy_file)
      user = user or loaded
    else
      health.info(
        "lua/user_settings.lua has edits that CodeArt no longer reads"
          .. (declined and " (you chose to start from the example)" or "")
          .. ". Restore it with `git -C "
          .. short(uc.root)
          .. " checkout -- lua/user_settings.lua` so updates fast-forward, "
          .. "or run :CodeArtMigrateSettings to copy the edits first"
      )
    end
  elseif legacy == "unchanged" then
    health.ok("lua/user_settings.lua is unchanged (nothing to migrate)")
  else
    health.warn("lua/user_settings.lua is missing", {
      "It stays in the repo until v3.0 so `git pull` works; restore it with `git checkout -- lua/user_settings.lua`",
    })
  end

  if user then
    local ver = require("codeart.schema_v3").is_v3(user) and 3 or 2
    health.info("Schema version: v" .. ver .. (ver == 3 and " (dual-read preview)" or ""))
    local schema = require("codeart.schema")
    local issues = schema.check(user)
    if #issues == 0 then
      health.ok("No unknown settings")
    else
      for _, issue in ipairs(issues) do
        health.warn(issue.message)
      end
    end
    local wrong = schema.types(user)
    if #wrong == 0 then
      health.ok("Every setting has the right type")
    else
      for _, issue in ipairs(wrong) do
        health.error(issue.message, { "Fix it in " .. short(uc.user_file) .. " (see the configuration docs)" })
      end
    end
    local old_names = {}
    for section, names in pairs(schema.compat) do
      local tbl = user[section]
      if type(tbl) == "table" then
        for old, new in pairs(names) do
          if tbl[old] ~= nil then
            old_names[#old_names + 1] = new and string.format("%s.%s → %s", section, old, new)
              or string.format("%s.%s (no longer used)", section, old)
          end
        end
      end
    end
    if #old_names > 0 then
      table.sort(old_names)
      health.info("Old setting names CodeArt still reads (one-time notice each): " .. table.concat(old_names, ", "))
    end
  end
end

local function check_user_dir()
  health.start("Your files (user/)")
  local uc = require("codeart.user_config")
  local uv = vim.uv
  local function rel(p)
    return p:sub(#uc.root + 2)
  end

  if uc.migration_error then
    health.error("Moving your settings into user/ failed at startup: " .. uc.migration_error, {
      "Fix the cause (permissions, a file named user), then run :CodeArtMigrateSettings",
    })
  elseif uc.migration then
    health.info("Moved into user/ at this start: " .. table.concat(uc.migration.moved, "; "))
  end
  local left = {}
  for _, p in ipairs({ uc.old_user_file, uc.old_languages_dir }) do
    if uv.fs_lstat(p) then
      left[#left + 1] = rel(p)
    end
  end
  if #left > 0 then
    health.warn(table.concat(left, " and ") .. " (CodeArt 2.7 and older) not moved into user/ yet", {
      "Run :CodeArtMigrateSettings (it moves them and keeps the originals in user/backup/)",
    })
  end

  if uv.fs_stat(uc.user_dir) then
    local root = vim.fs.root(uc.root, ".git")
    if root == uc.root and fn.executable("git") == 1 then
      local res = vim.system({ "git", "-C", uc.root, "check-ignore", "-q", "user/settings.lua" }):wait(5000)
      if res.code == 0 then
        health.ok("user/ is ignored by git, so :CodeArtUpdate never touches it")
      else
        health.warn("user/ is not ignored by git", { "Add the line /user/ to " .. short(uc.root) .. "/.gitignore" })
      end
    end
  end

  local plugin_count = 0
  if uv.fs_stat(uc.plugins_dir) then
    for name in vim.fs.dir(uc.plugins_dir) do
      if name:match("%.lua$") then
        plugin_count = plugin_count + 1
      end
    end
  end
  if plugin_count > 0 then
    health.ok(string.format("user/plugins/: %d file(s), %d loaded", plugin_count, #uc.plugin_files))
  else
    health.info("user/plugins/: no plugin specs (add <name>.lua files that return lazy.nvim specs)")
  end

  local langs = vim.tbl_keys(require("codeart.languages").user_files or {})
  table.sort(langs)
  if #langs > 0 then
    health.ok("user/languages/: " .. table.concat(langs, ", "))
  end
  for _, p in ipairs({ uc.keymaps_file, uc.autocmds_file }) do
    if uv.fs_stat(p) then
      if not uc.file_errors[p] then
        health.ok(rel(p) .. " loaded")
      end
    end
  end
  local errors = vim.tbl_keys(uc.file_errors)
  table.sort(errors)
  for _, p in ipairs(errors) do
    health.error(rel(p) .. ": " .. uc.file_errors[p], { "Fix it, then restart Neovim" })
  end
end

local function check_picker()
  local picker = require("codeart.picker")
  if picker.invalid then
    health.warn(picker.invalid)
  end
  local backend, plugin = picker.backend(), picker.plugin_name()
  if picker.available() then
    health.ok(string.format('Picker: "%s" (%s)', backend, plugin))
  else
    health.warn(
      string.format('Picker: "%s", but %s is disabled or not installed, so the find maps are off', backend, plugin),
      {
        "Run :Lazy sync, enable the plugin in disable_plugins, or set config.picker to the other picker",
      }
    )
  end
end

local hints = require("codeart.install_hints")

---Advice list for a missing tool: why it is needed, then how to install it.
local function advice(why, tool)
  local list = { why }
  local cmd = hints.advice(tool)
  if cmd then
    list[#list + 1] = cmd
  end
  return list
end

local function check_tools()
  health.start("External tools")
  local pm = hints.package_manager()
  health.info("Install hints below are for " .. (pm or "your OS (no known package manager found)"))

  local git = first_line({ "git", "--version" })
  if git then
    health.ok(git)
  else
    health.error("git not found", advice("lazy.nvim, :CodeArtUpdate and gitsigns/fugitive need git on PATH", "git"))
  end

  local cc = first_executable({ "cc", "gcc", "clang", "zig", "cl" })
  if cc then
    health.ok("C compiler found (" .. cc .. ")")
  else
    health.warn(
      "No C compiler found (cc, gcc, clang, zig)",
      advice("Treesitter parsers and telescope-fzf-native are compiled: install a C toolchain", "cc")
    )
  end

  if fn.executable("rg") == 1 then
    health.ok("ripgrep (rg) found")
  else
    health.warn("ripgrep (rg) not found", advice("Live grep and TODO search need it", "rg"))
  end

  local fd = first_executable({ "fd", "fdfind" })
  if fd then
    health.ok(fd .. " found")
  else
    health.warn("fd not found", advice("Finding files falls back to a slower finder without it", "fd"))
  end

  local ts = first_line({ "tree-sitter", "--version" })
  if ts then
    local version = ts:match("(%d+%.%d+%.%d+)")
    local parsed = version and vim.version.parse(version)
    if parsed and vim.version.lt(parsed, { 0, 26, 1 }) then
      health.warn(
        ts .. " is older than 0.26.1",
        advice("nvim-treesitter (main) needs tree-sitter-cli 0.26.1 or newer", "tree-sitter")
      )
    else
      health.ok(ts)
    end
  else
    health.warn(
      "tree-sitter CLI not found",
      advice("nvim-treesitter (main) builds parsers with tree-sitter-cli 0.26.1+ (not the npm package)", "tree-sitter")
    )
  end
end

---Programs the active language packs need, grouped: { program = { packs } }.
---@return table<string, string[]>, string[] needs, sorted program names
function M.pack_runtimes()
  local languages = require("codeart.languages")
  local by_need, order = {}, {}
  for _, name in ipairs(languages.names or {}) do
    local pack = languages.get(name)
    local entries = vim.list_extend({}, pack and pack.mason or {})
    if pack and pack.needs then
      -- The pack-level `needs`: a runtime its tools use (a server that comes
      -- with an SDK, a compiler the formatter calls).
      entries[#entries + 1] = { pack.name or name, needs = pack.needs }
    end
    for _, entry in ipairs(entries) do
      local e = languages.mason_entry(entry)
      if #e.needs > 0 then
        local key = table.concat(e.needs, " or ")
        if not by_need[key] then
          by_need[key] = {}
          order[#order + 1] = key
        end
        if not vim.tbl_contains(by_need[key], name) then
          table.insert(by_need[key], name)
        end
      end
    end
  end
  table.sort(order)
  return by_need, order
end

---Major Java version from `java -version` (prints to stderr), or nil.
local function java_major()
  local ok, res = pcall(function()
    return vim.system({ "java", "-version" }, { text = true }):wait(5000)
  end)
  if not ok or not res then
    return nil
  end
  local text = (res.stderr or "") .. (res.stdout or "")
  local v = text:match('version "(%d+)')
  v = tonumber(v)
  if v == 1 then
    v = tonumber(text:match('version "1%.(%d+)'))
  end
  return v
end

local function check_runtimes()
  health.start("Runtimes for your language packs")
  local by_need, order = M.pack_runtimes()
  if #order == 0 then
    health.ok("Your language packs need no extra runtime (Node.js, Python, Go, ...)")
    return
  end
  for _, key in ipairs(order) do
    local progs = vim.split(key, " or ", { plain = true })
    local found = first_executable(progs)
    local packs = table.concat(by_need[key], ", ")
    if found then
      health.ok(string.format("%s found (used by: %s)", found, packs))
      if found == "java" then
        local major = java_major()
        if
          major
          and major < 25
          and vim.tbl_contains(require("codeart.languages").names, "java")
          and not require("codeart.languages.intellij").uses("java")
        then
          health.warn(
            string.format(
              "Java %d is installed, but jdtls (java pack) needs Java 25 or newer (the current jdtls release)",
              major
            ),
            { hints.advice("java") }
          )
        end
      end
    else
      local tool = hints.runtime_tool[progs[1]] or progs[1]
      health.warn(
        string.format("%s not found: the %s pack tools that need it are skipped", key, packs),
        advice("Install it, then run :CodeArtLanguages install", tool)
      )
    end
  end
end

local function check_clipboard()
  health.start("Clipboard")
  local ok, provider = pcall(fn["provider#clipboard#Executable"])
  if ok and provider ~= nil and provider ~= "" then
    health.ok("Clipboard provider: " .. provider)
    return
  end
  if vim.env.SSH_TTY or vim.env.SSH_CONNECTION then
    health.info("No clipboard tool found; over SSH Neovim copies with OSC 52 if your terminal supports it")
    return
  end
  health.warn(
    "No clipboard tool found, so yanks do not reach the system clipboard",
    advice("CodeArt uses clipboard=unnamedplus, which needs a clipboard tool", "clipboard")
  )
end

---Names of installed Nerd Fonts from fc-list, or nil when fc-list is missing.
local function nerd_fonts()
  if fn.executable("fc-list") ~= 1 then
    return nil
  end
  local ok, res = pcall(function()
    return vim.system({ "fc-list", ":", "family" }, { text = true }):wait(5000)
  end)
  if not ok or not res or res.code ~= 0 then
    return nil
  end
  local found = {}
  for line in (res.stdout or ""):gmatch("[^\n]+") do
    if line:find("Nerd Font", 1, true) or line:find("NerdFont", 1, true) then
      local family = vim.trim(vim.split(line, ",")[1])
      if not vim.tbl_contains(found, family) then
        found[#found + 1] = family
      end
    end
  end
  return found
end

local function check_font()
  health.start("Icons (Nerd Font)")
  local remote = vim.env.SSH_TTY or vim.env.SSH_CONNECTION
  local fonts = not remote and nerd_fonts() or nil
  if fonts and #fonts > 0 then
    table.sort(fonts)
    health.ok(
      "Nerd Font installed: "
        .. table.concat(vim.list_slice(fonts, 1, 3), ", ")
        .. (#fonts > 3 and ", ..." or "")
        .. ". Select it in your terminal's settings if icons show as boxes"
    )
  elseif fonts then
    health.warn("No Nerd Font found, so icons may show as boxes or question marks", {
      hints.advice("nerd_font"),
      "Then select it as your terminal's font",
    })
  else
    health.info(
      "Icons need a Nerd Font in your terminal"
        .. (remote and " on the computer you connect from" or "")
        .. " (https://www.nerdfonts.com/). If you see boxes or question marks, "
        .. (hints.command("nerd_font") or "install one")
        .. ", then select it in the terminal's settings"
    )
  end
end

local function check_update()
  health.start("Updates (:CodeArtUpdate)")
  local root = fn.stdpath("config")
  if fn.executable("git") ~= 1 then
    return health.warn("git not found, so :CodeArtUpdate cannot run")
  end
  local inside = first_line({ "git", "-C", root, "rev-parse", "--is-inside-work-tree" })
  if inside ~= "true" then
    return health.warn(short(root) .. " is not a git clone, so :CodeArtUpdate cannot update it", {
      "Reinstall CodeArt with git clone (see the installation docs)",
    })
  end
  local upstream = first_line({ "git", "-C", root, "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}" })
  if upstream then
    health.ok("Git clone tracking " .. upstream)
  else
    health.warn(
      "The current branch has no upstream branch",
      { "Switch back to main: git -C " .. short(root) .. " switch main" }
    )
  end
  local files = require("codeart.update").changed_files(root)
  if #files > 0 then
    health.warn("Local changes to tracked files: " .. table.concat(files, ", "), {
      ":CodeArtUpdate stops before changing them. Move your customizations to user/settings.lua and "
        .. "restore the files (git -C "
        .. short(root)
        .. " checkout -- <file>)",
      "Or run :CodeArtUpdate stash: it backs them up to "
        .. short(require("codeart.update").backup_dir)
        .. ", updates, and puts them back",
    })
  else
    health.ok("No local changes to tracked files")
  end
  local snaps = require("codeart.update").snapshots()
  if #snaps > 0 then
    health.ok(
      string.format(
        "Rollback: %d snapshot%s, the latest %s (:CodeArtUpdate rollback; refused on a dirty tree)",
        #snaps,
        #snaps == 1 and "" or "s",
        require("codeart.update").describe_snapshot(snaps[1])
      )
    )
  else
    health.info("Rollback: no snapshot yet (each :CodeArtUpdate that updates the config saves one)")
  end
end

local function check_languages()
  health.start("Language packs")
  local languages = require("codeart.languages")
  local install = require("codeart.languages.install")
  local msg = languages.message(languages.unknown, languages.invalid)
  if msg then
    health.warn(msg)
  end
  for name, err in pairs(languages.errors or {}) do
    health.warn(err, { "Fix the file, or remove `" .. name .. "` from `languages`" })
  end
  if #languages.names == 0 then
    health.info("No language packs (`languages = {}`)")
    return
  end
  local m = install.missing()
  health.ok("Active: " .. table.concat(languages.names, ", "))
  if #m.install > 0 or #m.parsers > 0 then
    health.warn(
      "Not installed yet: " .. table.concat(vim.list_extend(vim.deepcopy(m.install), m.parsers), ", "),
      { "Run :CodeArtLanguages install (or wait for the background install after startup)" }
    )
  end
  if #m.skipped > 0 then
    local names = vim.tbl_map(function(e)
      return e.name
    end, m.skipped)
    health.warn(
      "Skipped because a runtime is missing: " .. table.concat(names, ", "),
      { 'See "Runtimes for your language packs" below for what to install' }
    )
  end
  if #m.install == 0 and #m.parsers == 0 and #m.skipped == 0 then
    health.ok("Every pack tool and parser is installed")
  end
  if vim.tbl_contains(languages.names, "lua") then
    -- (A value other than "lua_ls" / "emmylua_ls" is reported with the
    -- settings types and means "lua_ls".)
    local emmylua = require("codeart.languages.util").option("lua", "lsp") == "emmylua_ls"
    health.ok(
      emmylua
          and 'lua: language server emmylua_ls (language_packs.lua.lsp = "lua_ls" switches back to lua-language-server)'
        or 'lua: language server lua_ls (language_packs.lua.lsp = "emmylua_ls" switches to EmmyLuaLs)'
    )
  end
  if vim.tbl_contains(languages.names, "web") then
    if require("codeart.settings").disable_plugins.schemastore then
      health.info("SchemaStore.nvim is disabled (disable_plugins.schemastore = true)")
    elseif not require("codeart.utils").is_plugin_installed("SchemaStore.nvim") then
      health.warn("SchemaStore.nvim is not installed", { "Run :Lazy install" })
    else
      health.ok("SchemaStore.nvim provides JSON schemas for jsonls")
    end
  end
  -- Apple silicon: an Intel netcoredbg (Mason's package before 2.11) cannot
  -- debug programs of an arm64 .NET SDK.
  local sharpdbg = vim.tbl_contains(languages.names, "csharp")
    and require("codeart.languages.util").csharp_debugger() == "sharpdbg"
  if sharpdbg then
    -- sharpdbg 0.1.18 and later need the .NET 11 runtime; Mason has an
    -- older version (docs/debugging.md#net).
    local install = require("codeart.languages.install")
    local bin = install.bin("sharpdbg")
    -- Not installed: the pack tools check above says so.
    if bin then
      local version
      local dir = install.package_path("sharpdbg")
      local receipt = dir and vim.fs.joinpath(dir, "mason-receipt.json")
      local fd = receipt and io.open(receipt, "r")
      if fd then
        local ok, data = pcall(vim.json.decode, fd:read("*a"))
        fd:close()
        local src = ok and type(data) == "table" and (data.source or data.primary_source) or nil
        local id = type(src) == "table" and src.id
        version = type(id) == "string" and id:match("@([%w%.%-]+)$") or nil
      end
      health.ok("csharp: sharpdbg " .. (version or "") .. " is the .NET debugger")
      local minor = version and tonumber(version:match("^0%.1%.(%d+)"))
      -- Tested on macOS: 0.1.13 (Mason's) attaches to the test host of
      -- <leader>Td but never stops at a breakpoint or finishes; 0.1.22 does.
      if minor and minor < 22 then
        health.warn(
          "csharp: sharpdbg " .. version .. " does not stop in tests debugged with <leader>Td (neotest-vstest)",
          { "Install 0.1.22 or later (it needs the .NET 11 runtime): :MasonInstall sharpdbg@0.1.22" }
        )
      end
      if minor and minor >= 18 and fn.executable("dotnet") == 1 then
        local runtimes = fn.system({ "dotnet", "--list-runtimes" })
        if not runtimes:find("Microsoft.NETCore.App 11%.") then
          health.warn(
            "csharp: sharpdbg " .. version .. " needs the .NET 11 runtime, which `dotnet --list-runtimes` does not list",
            {
              "Install .NET 11 (https://dotnet.microsoft.com/download), or install an older sharpdbg: :MasonInstall sharpdbg@0.1.13",
            }
          )
        end
      end
    end
  end
  if
    not sharpdbg
    and vim.tbl_contains(languages.names, "csharp")
    and vim.uv.os_uname().machine == "arm64"
    and fn.has("mac") == 1
  then
    local util = require("codeart.languages.util")
    local bin = require("codeart.languages.install").bin("netcoredbg")
    local real = bin and (vim.uv.fs_realpath(bin) or bin)
    -- Mason's exec wrapper: the program it starts.
    local fd = real and io.open(real, "r")
    if fd then
      local head = fd:read(512) or ""
      fd:close()
      real = head:match('^#!.-\nexec "([^"]+)"') or head:match('\nexec "([^"]+)"') or real
    end
    local arch = real and util.macho_arch(real)
    if arch == "x86_64" then
      health.warn(
        "csharp: netcoredbg is the Intel build (" .. real .. "), which cannot debug arm64 .NET programs",
        util.use_arm64_netcoredbg()
            and { "Reinstall it to get the arm64 build: :MasonUninstall netcoredbg, then :MasonInstall netcoredbg" }
          or { "Install an arm64 netcoredbg (https://github.com/Samsung/netcoredbg/releases) and put it on PATH" }
      )
    elseif arch == "arm64" or arch == "universal" then
      health.ok("csharp: netcoredbg is an arm64 build")
    end
  end
  if vim.tbl_contains(languages.names, "cpp") and require("codeart.languages.util").option("cpp", "cmake") ~= false then
    if fn.executable("cmake") == 1 then
      health.ok("cpp: cmake is there for cmake-tools.nvim (<leader>m in CMake projects)")
    else
      local cmd = hints.advice("cmake")
      health.info(
        "cpp: cmake-tools.nvim needs cmake on PATH; it stays off in CMake projects until then"
          .. (cmd and (" (" .. cmd .. ")") or "")
      )
    end
  end
  if
    vim.tbl_contains(languages.names, "java") and require("codeart.languages.util").option("java", "spring") == true
  then
    -- spring-boot.nvim starts the server from Mason's vscode-spring-boot-tools
    -- (or a VS Code extension, or config.spring_boot.ls_path).
    local root = install.package_path("vscode-spring-boot-tools")
    local jar = root
      and fn.glob(vim.fs.joinpath(root, "extension", "language-server", "spring-boot-language-server*.jar"), true, true)[1]
    local user = require("codeart.settings").config.spring_boot
    local ls_path = type(user) == "table" and type(user.ls_path) == "string" and user.ls_path or nil
    if jar then
      health.ok("java: the Spring Boot language server is installed (" .. short(jar) .. ")")
    elseif ls_path and vim.uv.fs_stat(ls_path) then
      health.ok("java: the Spring Boot language server is config.spring_boot.ls_path (" .. short(ls_path) .. ")")
    else
      health.warn(
        "java: java.spring is on, but the Spring Boot language server (Mason's vscode-spring-boot-tools) is not installed",
        { "Run :CodeArtLanguages install (or :MasonInstall vscode-spring-boot-tools)" }
      )
    end
  end
  local intellij = require("codeart.languages.intellij")
  local ij_packs = intellij.packs()
  if #ij_packs > 0 then
    local who = table.concat(ij_packs, " and ")
    local installed = require("codeart.utils").is_plugin_installed(intellij.plugin)
    if installed then
      health.ok(
        who
          .. ": JetBrains' intellij-lsp.nvim is the language server (filetypes "
          .. table.concat(intellij.filetypes(), ", ")
          .. "); jdtls / kotlin_lsp are not started for them"
      )
    else
      health.warn(who .. ": intellij-lsp.nvim is not installed", { "Run :Lazy install" })
    end
    if intellij.accept_eula() then
      health.ok(who .. ": intellij_accept_eula = true, so the intellij-server bundle's EULA is accepted in setup()")
    else
      health.warn(
        who
          .. ": intellij_accept_eula is not true, so intellij-lsp.nvim asks you to accept the intellij-server"
          .. " bundle's EULA on first start (without a UI it starts no server)",
        {
          "Read EULA.txt in the downloaded bundle. To accept it in your settings, set intellij_accept_eula = true"
            .. " in config.language_packs."
            .. ij_packs[1],
        }
      )
    end
    if vim.tbl_contains(ij_packs, "java") and require("codeart.languages.util").option("java", "spring") == true then
      health.warn('java: java.spring works through jdtls (spring-boot.nvim), so it is off while java.lsp = "intellij"')
    end
    if require("codeart.settings").disable_plugins.nvim_dap then
      health.info(who .. ": nvim-dap is disabled, so intellij-lsp.nvim's run and debug are off")
    else
      health.info(
        who
          .. ": run and debug go through intellij-lsp.nvim's nvim-dap adapter (its Run / Debug lenses,"
          .. " :IntellijLspRun, :IntellijLspTest)"
      )
    end
    health.info(who .. ": :checkhealth intellij-lsp shows the server, its license and the consent it started with")
  end
  if vim.tbl_contains(languages.names, "cpp") then
    local tool = require("codeart.compile_commands").tool()
    if tool then
      health.ok("cpp: " .. tool .. " is there for :CodeArtCompileCommands (compile_commands.json without CMake)")
    else
      local cmd = hints.advice("bear")
      health.info(
        "cpp: :CodeArtCompileCommands needs bear or compiledb to write compile_commands.json in projects without CMake"
          .. " ("
          .. (cmd and (cmd .. ", or ") or "")
          .. "pip install compiledb)"
      )
    end
  end
  if vim.tbl_contains(languages.names, "erlang") then
    -- ELP needs erl at run time; Mason builds Erlang LS with rebar3, and
    -- rebar3 projects need it for builds and ELP's project model.
    -- (A value other than "elp" / "erlangls" is reported with the settings
    -- types and means "elp".)
    local server = require("codeart.languages.util").option("erlang", "server") == "erlangls" and "erlangls" or "elp"
    health.ok(
      server == "elp"
          and 'erlang: language server ELP (language_packs.erlang.server = "erlangls" switches to Erlang LS)'
        or 'erlang: language server Erlang LS (archived upstream; language_packs.erlang.server = "elp" switches to ELP)'
    )
    if fn.executable("erl") == 1 then
      health.ok("erlang: erl is on PATH")
    else
      local cmd = hints.advice("erlang")
      health.warn("erlang: no erl on PATH; the language server and the run templates need Erlang/OTP", { cmd })
    end
    if fn.executable("rebar3") == 1 then
      health.ok("erlang: rebar3 is on PATH")
    else
      local cmd = hints.advice("rebar3")
      local why = server == "erlangls" and "Mason needs it to build Erlang LS, and rebar3 projects need it to build"
        or "rebar3 projects need it to build, and ELP to read their structure"
      local msg = "erlang: no rebar3 on PATH; " .. why
      if server == "erlangls" then
        health.warn(msg, { cmd })
      else
        health.info(msg .. (cmd and (" (" .. cmd .. ")") or ""))
      end
    end
  end
  if vim.tbl_contains(languages.names, "clojure") then
    -- clojure-lsp is a native program; the REPL and the run templates need
    -- the Clojure CLI or Leiningen (both need a JDK).
    if fn.executable("clojure") == 1 or fn.executable("lein") == 1 then
      health.ok("clojure: the Clojure CLI or Leiningen is there for the REPL (Conjure) and the run templates")
    else
      local cmd = hints.advice("clojure")
      health.info(
        "clojure: no clojure or lein on PATH, so Conjure has no REPL to start and <leader>R has no Clojure tasks"
          .. (cmd and (" (" .. cmd .. ")") or "")
      )
    end
  end
  if vim.tbl_contains(languages.names, "r") and require("codeart.languages.util").option("r", "r_nvim") ~= false then
    -- R.nvim compiles its helpers (rnvimserver, and the nvimcom R package)
    -- the first time it starts R.
    if fn.has("win32") == 1 then
      health.info(
        "r: R.nvim builds its helpers with Rtools the first time it starts R (https://cran.r-project.org/bin/windows/Rtools/)"
      )
    elseif fn.executable("make") == 1 and first_executable({ "cc", "gcc", "clang" }) then
      health.ok("r: make and a C compiler are there for R.nvim's helpers")
    else
      health.warn(
        "r: R.nvim needs make and a C compiler to build its helpers (rnvimserver, nvimcom), so the R console will not start",
        advice("Install a C toolchain", "cc")
      )
    end
  end
end

-- Test runner programs per pack (any one is enough); the adapter runs them.
M.test_runners = {
  python = { "pytest", "python3", "python" },
  go = { "go" },
  web = { "npx", "npm" },
  rust = { "cargo" },
  cpp = { "ctest" },
  java = { "java" },
  kotlin = { "gradle", "mvn" },
  csharp = { "dotnet" },
  php = { "php" },
  ruby = { "ruby" },
  dart = { "flutter", "dart" },
  elixir = { "mix" },
}

local function check_testing()
  health.start("Testing (neotest)")
  local settings = require("codeart.settings")
  if settings.disable_plugins.neotest then
    health.info("neotest is disabled (disable_plugins.neotest = true)")
    return
  end
  local utils = require("codeart.utils")
  if not utils.is_plugin_installed("neotest") then
    health.warn("neotest is not installed", { "Run :Lazy install" })
    return
  end
  local tools = require("codeart.languages").get_tools()
  if #tools.test == 0 then
    health.info("None of your language packs has a test adapter")
    return
  end
  for _, entry in ipairs(tools.test) do
    local pack = require("codeart.languages").get(entry.name) or {}
    local missing = {}
    for _, spec in ipairs(pack.test_plugins or {}) do
      local name = spec.name or spec[1]:match("[^/]+$")
      if not utils.is_plugin_installed(name) then
        missing[#missing + 1] = name
      end
    end
    local runners = M.test_runners[entry.name]
    local runner = runners and first_executable(runners)
    if #missing > 0 then
      health.warn(
        string.format("%s: adapter plugin not installed: %s", entry.name, table.concat(missing, ", ")),
        { "Run :Lazy install" }
      )
    elseif runners and not runner then
      health.warn(
        string.format("%s: test adapter ready, but %s is not on PATH", entry.name, table.concat(runners, " or ")),
        { "Install it to run the tests" }
      )
    else
      health.ok(string.format("%s: test adapter ready%s", entry.name, runner and (" (" .. runner .. ")") or ""))
    end
  end
  if require("codeart.languages").get("java") and vim.tbl_contains(require("codeart.languages").names, "java") then
    health.info("java: run :NeotestJava setup once to download the JUnit console launcher")
  end
  if vim.tbl_contains(require("codeart.languages").names, "cpp") then
    health.info("cpp: neotest-ctest runs tests CMake registers; build them first (cmake --build)")
  end
end

local function check_debug()
  health.start("Debugging (nvim-dap)")
  local settings = require("codeart.settings")
  if settings.disable_plugins.nvim_dap then
    health.info("Debugging is off (disable_plugins.nvim_dap = true)")
    return
  end
  local dbg = require("codeart.debug")
  local want = vim.tbl_get(settings, "config", "debug", "ui")
  if want ~= nil and not vim.tbl_contains(dbg.uis, want) then
    health.warn(
      string.format("config.debug.ui = %s is not a debug UI, so nvim-dap-ui is used", vim.inspect(want)),
      { 'Use "dap-ui" (nvim-dap-ui, the default) or "dap-view" (nvim-dap-view)' }
    )
  end
  local ui = dbg.ui()
  local plugin = ui == "dap-view" and "nvim-dap-view" or "nvim-dap-ui"
  if settings.disable_plugins.nvim_dap_ui then
    health.info("The debug UI is off (disable_plugins.nvim_dap_ui = true); debug with the REPL and the keys")
  elseif not require("codeart.utils").is_plugin_installed(plugin) then
    health.warn(plugin .. " is not installed, so there is no debug UI", { "Run :Lazy install" })
  else
    health.ok(string.format("Debug UI: %s (config.debug.ui = %q); <leader>du toggles it", plugin, ui))
  end
end

local function check_sessions()
  health.start("Sessions")
  local sessions = require("codeart.sessions")
  if not sessions.enabled() then
    health.info("Sessions are off (config.sessions = { enabled = true } saves them when you quit)")
    return
  end
  if not require("codeart.utils").is_plugin_installed("resession.nvim") then
    health.warn("config.sessions.enabled is true but resession.nvim is not installed", { "Run :Lazy install" })
    return
  end
  health.ok("Sessions are saved per folder when you quit; load one with :CodeArtSession load (<leader>sl)")
end

local function check_multicursor()
  health.start("Multicursor")
  local mc = require("codeart.multicursor")
  local opts = mc.options()
  if not opts then
    health.info(
      "Multicursor keys are off (config.multicursor = { enabled = true } adds VS Code style keys on Neovim 0.13 or later)"
    )
    return
  end
  if not mc.supported() then
    health.warn("config.multicursor.enabled is true but Neovim 0.13 or later is needed; the keys are not mapped", {
      "Update Neovim to 0.13 or later (it adds the built-in multicursor)",
    })
    return
  end
  local keys = opts.keys or {}
  local parts = {}
  if keys.next then
    parts[#parts + 1] = keys.next .. " selects the word / adds the next match"
  end
  if keys.all then
    parts[#parts + 1] = keys.all .. " adds every match"
  end
  health.ok(
    "Multicursor keys are on (Neovim's built-in multicursor): "
      .. (#parts > 0 and table.concat(parts, ", ") or "no keys set")
      .. (opts.statusline ~= false and "; the status line shows the number of cursors" or "")
  )
end

local function check_run()
  health.start("Running and building (overseer)")
  local run = require("codeart.run")
  if not run.enabled() then
    health.info("Run and build are off (disable_plugins.overseer = true)")
    return
  end
  if not require("codeart.utils").is_plugin_installed("overseer.nvim") then
    health.warn("overseer.nvim is not installed, so :CodeArtRun and <leader>R do nothing", { "Run :Lazy install" })
    return
  end
  health.ok(":CodeArtRun, :CodeArtBuild and <leader>R are ready (overseer loads on first use)")
  if run.last then
    health.info("Last task: " .. run.last.name .. " in " .. short(run.last.dir))
  end
  -- List the tasks only when overseer is already loaded: loading it here
  -- would slow :checkhealth down and start every template provider.
  if package.loaded["overseer"] then
    local done, found = false, nil
    run.templates(run.search_dir(), function(t)
      found, done = t, true
    end)
    vim.wait(3000, function()
      return done
    end)
    if found and #found > 0 then
      local names = vim.tbl_map(function(t)
        return t.name
      end, found)
      if #names > 8 then
        names = vim.list_slice(names, 1, 8)
        names[#names + 1] = "..."
      end
      health.ok(string.format("%d task(s) here: %s", #found, table.concat(names, ", ")))
    elseif found then
      health.info("No tasks found in " .. short(run.search_dir()))
    end
  end
end

local function check_extras()
  health.start("Extras (config.extras)")
  local extras = require("codeart.extras")
  local is_installed = require("codeart.utils").is_plugin_installed
  local disable = require("codeart.settings").disable_plugins
  for _, group in ipairs(extras.order) do
    if not extras.on(group) then
      health.info(string.format("%s: off (config.extras.%s = true turns it on)", group, group))
    elseif #extras.groups[group] == 0 then
      health.ok(string.format("%s: on", group))
    else
      local parts, missing = {}, {}
      for _, flag in ipairs(extras.groups[group]) do
        local name = extras.plugin_names[flag]
        if disable[flag] then
          parts[#parts + 1] = name .. " (off: disable_plugins." .. flag .. ")"
        elseif is_installed(name) then
          parts[#parts + 1] = name
        else
          parts[#parts + 1] = name .. " (not installed)"
          missing[#missing + 1] = name
        end
      end
      local msg = string.format("%s: on: %s", group, table.concat(parts, ", "))
      if #missing > 0 then
        health.warn(msg, { "Run :Lazy install" })
      else
        health.ok(msg)
      end
      if group == "ai" and not disable.codecompanion then
        local adapter = extras.ai_adapter()
        if adapter then
          health.ok("ai: chat uses the " .. adapter .. " adapter")
        else
          health.warn("ai: no adapter set in config.codecompanion, so CodeCompanion uses GitHub Copilot", {
            "Set config.codecompanion.interactions.chat.adapter (and inline.adapter), for example "
              .. '"anthropic", "openai" or { name = "ollama", model = "qwen3:8b" }. See docs/ai.md',
          })
        end
      end
      if group == "sidekick" and not disable.sidekick then
        -- Next edit suggestions come from Copilot's language server, enabled
        -- with vim.lsp.enable (nvim-lspconfig has its config). The CLI
        -- terminal works without it.
        local copilot = false
        for name in pairs(vim.lsp._enabled_configs or {}) do
          if name:find("copilot", 1, true) then
            copilot = true
          end
        end
        for _, client in ipairs(vim.lsp.get_clients()) do
          if client.name:find("copilot", 1, true) then
            copilot = true
          end
        end
        if copilot then
          health.ok("sidekick: a Copilot language server is enabled (next edit suggestions)")
        else
          health.info(
            "sidekick: no Copilot language server is enabled, so there are no next edit suggestions;"
              .. " the AI CLI terminal works without it (:checkhealth sidekick)"
          )
        end
      end
    end
  end
  -- Python, pynvim, jupyter_client, the jupytext command and images.
  if extras.on("notebooks") then
    require("codeart.notebooks").health()
  end
  -- The SDK, adb, the emulator, a JDK and the project.
  if extras.on("android") then
    require("codeart.android").health()
  end
end

local function check_lsp_ui()
  health.start("LSP inlay hints and code lens")
  local config = require("codeart.settings").config
  local function on(name)
    return type(config[name]) == "table" and config[name].enabled ~= false
  end
  health.ok(
    string.format(
      "Inlay hints: %s; code lens: %s",
      on("inlay_hints") and "on (<leader>lH toggles)" or "off (config.inlay_hints)",
      on("code_lens") and "on (<leader>lC toggles, <leader>lc runs)" or "off (config.code_lens)"
    )
  )
  local managed = require("codeart.languages").get_tools().lsp_managed
  for server, plugin in pairs(managed) do
    local name = plugin
    if require("codeart.utils").is_plugin_installed(name) then
      health.ok(string.format("%s is started by %s", server, plugin))
    else
      health.warn(string.format("%s should be started by %s, which is not installed", server, plugin), {
        "Run :Lazy install",
      })
    end
  end
end

local function check_removals()
  local dep = require("codeart.deprecations")
  health.start("Removed in CodeArt " .. dep.REMOVAL .. " (docs/stability.md)")
  local affected = dep.affected()
  local hit = {}
  for _, a in ipairs(affected) do
    hit[a.item.id] = true
    health.warn(a.item.what .. ": " .. a.reason, { a.item.instead })
  end
  for _, item in ipairs(dep.items) do
    if not hit[item.id] then
      health.ok("Not used: " .. item.what)
    end
  end
end

local function check_plugin_backend()
  health.start("Plugin backend")
  local pkg = require("codeart.pkg")
  local backend = pkg.backend()
  local has_packspec = vim.fn.has("nvim-0.13") == 1
  if backend == "vim_pack" then
    health.info(
      "Active backend: vim_pack (experimental)"
        .. (has_packspec and " — Neovim 0.13+ packspec available" or " — Neovim 0.12 flat dependency mode")
    )
    health.info("Lockfile: nvim-pack-lock.json (independent of lazy-lock.json)")
    local skipped = pkg.state.skipped_fields or {}
    if #skipped > 0 then
      health.warn(string.format("%d lazy-only spec field(s) skipped under vim_pack", #skipped), {
        table.concat(skipped, ", "),
      })
    else
      health.ok("No unsupported lazy-only fields encountered")
    end
  else
    health.ok("Active backend: lazy (default, lazy-lock.json)")
    health.info(
      "Experimental vim.pack backend available via plugins.backend = 'vim_pack' or CODEART_PLUGINS_BACKEND=vim_pack"
    )
  end
end

function M.check()
  check_neovim()
  check_settings()
  check_plugin_backend()
  check_picker()
  check_user_dir()
  check_languages()
  check_runtimes()
  check_testing()
  check_debug()
  check_lsp_ui()
  check_sessions()
  check_multicursor()
  check_run()
  check_extras()
  check_tools()
  check_clipboard()
  check_font()
  check_update()
  check_removals()
end

return M
