-- Small helpers shared by the built-in language packs (and usable from
-- your own packs).

local M = {}

---A built-in pack's option: config.language_packs.<pack>.<key> from the
---merged settings, or its default from lua/codeart/defaults.lua when the
---settings are not loaded (yet). Safe to call while the packs load.
---@param pack string e.g. "csharp"
---@param key string e.g. "easy_dotnet"
---@return any
function M.option(pack, key)
  local uc = package.loaded["codeart.user_config"]
  local values = type(uc) == "table" and uc.values or nil
  local packs = type(values) == "table" and type(values.config) == "table" and values.config.language_packs or nil
  local opts = type(packs) == "table" and packs[pack] or nil
  if type(opts) == "table" and opts[key] ~= nil then
    return opts[key]
  end
  local defaults = require("codeart.schema_v3").defaults_v2().config.language_packs[pack]
  return type(defaults) == "table" and defaults[key] or nil
end

---The C# debugger: "netcoredbg" (the default) or "sharpdbg", from
---config.language_packs.csharp.debugger. Anything else counts as netcoredbg
---(the settings check reports it).
---@return "netcoredbg"|"sharpdbg"
function M.csharp_debugger()
  return M.option("csharp", "debugger") == "sharpdbg" and "sharpdbg" or "netcoredbg"
end

---Whether Mason lists CodeArt's registry (lua/codeart/mason_registry) before
---mason-org's. Always: it fixes mason-org's jdtls download.
function M.use_codeart_registry()
  return true
end

---Whether CodeArt's registry replaces netcoredbg with the arm64 build: on
---Apple silicon Macs, unless config.language_packs.csharp.netcoredbg_arm64
---is false.
---@param env? { sysname?: string, machine?: string }
function M.use_arm64_netcoredbg(env)
  local uname = vim.uv.os_uname()
  env = env or {}
  local sysname, machine = env.sysname or uname.sysname, env.machine or uname.machine
  return sysname == "Darwin" and machine == "arm64" and M.option("csharp", "netcoredbg_arm64") ~= false
end

---The CPU of a Mach-O executable: "arm64", "x86_64", "universal" or nil.
---@param path string
---@return string?
function M.macho_arch(path)
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local head = fd:read(8) or ""
  fd:close()
  if #head < 8 then
    return nil
  end
  local magic = head:sub(1, 4)
  if magic == "\202\254\186\190" or magic == "\190\186\254\202" then
    return "universal" -- fat binary (0xcafebabe)
  end
  if magic ~= "\207\250\237\254" then
    return nil -- not a 64-bit little-endian Mach-O (0xfeedfacf)
  end
  local cpu = head:byte(5) + head:byte(6) * 256 + head:byte(7) * 65536 + head:byte(8) * 16777216
  if cpu == 0x0100000C then
    return "arm64"
  elseif cpu == 0x01000007 then
    return "x86_64"
  end
  return nil
end

---Set launch configurations for filetypes that have none yet, so ones from
---mason-nvim-dap or your own config are never replaced.
---@param dap table require("dap")
---@param filetypes string[]
---@param configs table[]
function M.set_configs(dap, filetypes, configs)
  for _, ft in ipairs(filetypes) do
    if not dap.configurations[ft] then
      dap.configurations[ft] = vim.deepcopy(configs)
    end
  end
end

---A neotest adapter from `module`, called with `opts` merged with
---config.neotest.adapter_options[module] (the user's options win). Adapters
---that are plain tables (no options) are returned as they are.
---@param module string e.g. "neotest-python"
---@param opts? table the pack's defaults
---@param call? "setup" the adapter is made with require(module).setup(opts)
function M.neotest_adapter(module, opts, call)
  local adapter = require(module)
  local cfg = require("codeart.settings").config.neotest
  local user = type(cfg) == "table" and type(cfg.adapter_options) == "table" and cfg.adapter_options[module] or nil
  opts = vim.tbl_deep_extend("force", opts or {}, user or {})
  if call == "setup" then
    return adapter.setup(opts)
  end
  local mt = getmetatable(adapter)
  local callable = type(adapter) == "function" or (mt and mt.__call)
  if callable and (next(opts) ~= nil or type(adapter) == "function") then
    return adapter(opts)
  end
  return adapter
end

---Ask for the program to debug (relative to the working directory).
function M.ask_program(default)
  return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/" .. (default or ""), "file")
end

---The codelldb adapter (rust and cpp packs), when Mason installed codelldb.
function M.codelldb(dap)
  if dap.adapters.codelldb then
    return
  end
  local bin = require("codeart.languages.install").bin("codelldb")
  if bin then
    dap.adapters.codelldb = {
      type = "server",
      port = "${port}",
      executable = {
        command = bin,
        args = { "--port", "${port}" },
        detached = vim.fn.has("win32") == 0,
      },
    }
  end
end

---The folders of config.language_packs.python.extra_roots as absolute paths
---(`~` expanded, relative ones from the working directory), folders that do
---not exist left out.
---@param with_cwd? boolean put the working directory first
---@return string[]
function M.python_roots(with_cwd)
  local roots = {}
  local seen = {}
  local function add(dir)
    dir = vim.fs.normalize(vim.fn.fnamemodify(vim.fn.expand(dir), ":p"))
    dir = dir:gsub("(.)/$", "%1")
    if not seen[dir] and vim.fn.isdirectory(dir) == 1 then
      seen[dir] = true
      roots[#roots + 1] = dir
    end
  end
  if with_cwd then
    add(vim.fn.getcwd())
  end
  local extra = M.option("python", "extra_roots")
  for _, dir in ipairs(type(extra) == "table" and extra or {}) do
    if type(dir) == "string" and dir ~= "" then
      add(dir)
    end
  end
  return roots
end

-- Run templates (the `run` pack field, see lua/codeart/run_templates.lua).

---The project's Python: `.venv` or `venv` in `root`, then $VIRTUAL_ENV or
---$CONDA_PREFIX, then python3 (python on Windows).
---@param root? string
---@return string
function M.python(root)
  local win = vim.fn.has("win32") == 1
  local rel = win and { "Scripts", "python.exe" } or { "bin", "python" }
  local candidates = {}
  for _, dir in ipairs({ ".venv", "venv" }) do
    if root then
      candidates[#candidates + 1] = vim.fs.joinpath(root, dir, unpack(rel))
    end
  end
  for _, venv in ipairs({ vim.env.VIRTUAL_ENV, vim.env.CONDA_PREFIX }) do
    if venv and venv ~= "" then
      candidates[#candidates + 1] = vim.fs.joinpath(venv, unpack(rel))
    end
  end
  for _, path in ipairs(candidates) do
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  if not win and vim.fn.executable("python3") == 1 then
    return "python3"
  end
  return "python"
end

---A project's wrapper script (./gradlew, ./mvnw) when `root` has one, else
---the program on PATH.
---@param root string
---@param wrapper string e.g. "gradlew"
---@param program string e.g. "gradle"
---@return string
function M.wrapper(root, wrapper, program)
  local win = vim.fn.has("win32") == 1
  local path = vim.fs.joinpath(root, win and (wrapper .. (wrapper == "mvnw" and ".cmd" or ".bat")) or wrapper)
  if vim.uv.fs_stat(path) then
    return path
  end
  return program
end

---Which kind of shell 'shell' is: "pwsh" (PowerShell 7), "powershell"
---(Windows PowerShell 5.1, which has no &&), "cmd" or "sh".
---@param shell? string defaults to vim.o.shell
---@return "pwsh"|"powershell"|"cmd"|"sh"
function M.shell_kind(shell)
  local name = ((shell or vim.o.shell):match("([^/\\]+)$") or ""):lower():gsub("%.exe$", "")
  if name == "pwsh" or name == "powershell" or name == "cmd" then
    return name
  end
  return "sh"
end

local function ps_quote(s)
  return "'" .. s:gsub("'", "''") .. "'"
end

---A shell command line that runs each command in turn and stops at the
---first one that fails, for the shell that runs tasks ('shell'): `a && b`,
---or `a; if ($?) { b }` in Windows PowerShell. PowerShell commands get the
---call operator, so a quoted program path runs instead of printing.
---@param cmds string[][] commands as argument lists
---@param shell? string defaults to vim.o.shell
---@return string
function M.chain(cmds, shell)
  local kind = M.shell_kind(shell)
  local lines = {}
  for _, argv in ipairs(cmds) do
    if kind == "pwsh" or kind == "powershell" then
      lines[#lines + 1] = "& " .. table.concat(vim.tbl_map(ps_quote, argv), " ")
    elseif kind == "cmd" then
      lines[#lines + 1] = table.concat(
        vim.tbl_map(function(a)
          return a:find('[%s"&|<>^]') and ('"' .. a:gsub('"', '""') .. '"') or a
        end, argv),
        " "
      )
    else
      lines[#lines + 1] = table.concat(vim.tbl_map(vim.fn.shellescape, argv), " ")
    end
  end
  if kind == "powershell" then
    local out = lines[#lines]
    for i = #lines - 1, 1, -1 do
      out = lines[i] .. "; if ($?) { " .. out .. " }"
    end
    return out
  end
  return table.concat(lines, " && ")
end

---A shell command that compiles `file` with `compiler` and runs the result
---(single-file programs: C, C++, Rust).
---@param compiler string[] compiler and flags; the output flag is added
---@param file string
---@return string
function M.build_and_run(compiler, file)
  local win = vim.fn.has("win32") == 1
  local out = vim.fn.fnamemodify(file, ":r") .. (win and ".exe" or "")
  local build = vim.list_extend(vim.deepcopy(compiler), { file, "-o", out })
  return M.chain({ build, { out } })
end

return M
