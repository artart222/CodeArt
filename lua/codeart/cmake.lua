-- CMake projects in the cpp pack (config.language_packs.cpp.cmake):
-- cmake-tools.nvim loads when a C, C++ or CMake file opens and the working
-- directory has a CMakeLists.txt. It reads CMakePresets.json /
-- CMakeUserPresets.json, picks build and launch targets, builds through
-- overseer (the task list, <leader>Rl) and debugs targets with codelldb.
-- Keys under <leader>m in those buffers. Options: config.cmake_tools.
local M = {}

M.filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "cmake" }

-- Commands that load cmake-tools.nvim from anywhere (lazy.nvim cmd).
M.commands = {
  "CMakeGenerate",
  "CMakeBuild",
  "CMakeBuildCurrentFile",
  "CMakeRun",
  "CMakeRunCurrentFile",
  "CMakeDebug",
  "CMakeDebugCurrentFile",
  "CMakeQuickBuild",
  "CMakeQuickRun",
  "CMakeQuickDebug",
  "CMakeQuickStart",
  "CMakeRunTest",
  "CMakeClean",
  "CMakeInstall",
  "CMakeLaunchArgs",
  "CMakeOpenCache",
  "CMakeSelectBuildType",
  "CMakeSelectBuildTarget",
  "CMakeSelectLaunchTarget",
  "CMakeSelectConfigurePreset",
  "CMakeSelectBuildPreset",
  "CMakeSelectTestPreset",
  "CMakeSelectKit",
  "CMakeSelectCwd",
  "CMakeSelectBuildDir",
  "CMakeSettings",
  "CMakeTargetSettings",
  "CMakeStopExecutor",
  "CMakeStopRunner",
  "CMakeOpenExecutor",
  "CMakeOpenRunner",
  "CMakeCloseExecutor",
  "CMakeCloseRunner",
}

-- <leader>m + key, command, description.
M.keys = {
  { "g", "CMakeGenerate", "Configure (generate)" },
  { "b", "CMakeBuild", "Build the build target" },
  { "r", "CMakeRun", "Run the launch target" },
  { "d", "CMakeDebug", "Debug the launch target" },
  { "t", "CMakeSelectBuildTarget", "Pick the build target" },
  { "l", "CMakeSelectLaunchTarget", "Pick the launch target" },
  { "p", "CMakeSelectConfigurePreset", "Pick the configure preset" },
  { "P", "CMakeSelectBuildPreset", "Pick the build preset" },
  { "y", "CMakeSelectBuildType", "Pick the build type" },
  { "k", "CMakeSelectKit", "Pick a kit (compiler)" },
  { "T", "CMakeRunTest", "Run tests (CTest)" },
  { "c", "CMakeClean", "Clean" },
  { "s", "CMakeTargetSettings", "Launch target settings (args, env)" },
  { "x", "CMakeStopExecutor", "Stop the build" },
}

---Is the working directory a CMake project (cmake-tools works on it)?
function M.is_project()
  return vim.uv.fs_stat(vim.fs.joinpath(vim.fn.getcwd(), "CMakeLists.txt")) ~= nil
end

---The <leader>m keys and their which-key group in `bufnr`.
function M.attach(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.b[bufnr].codeart_cmake then
    return
  end
  vim.b[bufnr].codeart_cmake = true
  for _, k in ipairs(M.keys) do
    vim.keymap.set("n", "<leader>m" .. k[1], "<Cmd>" .. k[2] .. "<CR>", { buffer = bufnr, desc = k[3], silent = true })
  end
  local ok, wk = pcall(require, "which-key")
  if ok and wk.add then
    wk.add({ { "<leader>m", group = "CMake", buffer = bufnr } })
  end
end

local function load_and_attach(bufnr)
  if not M.is_project() or vim.fn.executable("cmake") == 0 then
    return
  end
  if not package.loaded["cmake-tools"] then
    local ok, lazy = pcall(require, "lazy")
    if not ok then
      return
    end
    lazy.load({ plugins = { "cmake-tools.nvim" } })
  end
  if package.loaded["cmake-tools"] then
    M.attach(bufnr)
  end
end

---At startup (the plugin spec's init): load cmake-tools.nvim for C, C++ and
---CMake files in a CMake project.
function M.init()
  local group = vim.api.nvim_create_augroup("CodeArtCMake", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = M.filetypes,
    callback = function(ev)
      load_and_attach(ev.buf)
    end,
  })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      local buf = vim.api.nvim_get_current_buf()
      if vim.tbl_contains(M.filetypes, vim.bo[buf].filetype) then
        load_and_attach(buf)
      end
    end,
  })
end

---cmake-tools.nvim options: config.cmake_tools over these.
function M.opts()
  local overseer = require("codeart.run").enabled()
  local defaults = {
    -- build/, as the cmake templates in <leader>R use; a preset's binaryDir
    -- wins. compile_commands.json is linked into the project folder for
    -- clangd (cmake-tools' default).
    cmake_build_directory = "build",
    cmake_generate_options = { "-DCMAKE_EXPORT_COMPILE_COMMANDS=1" },
    -- Configure and build run as overseer tasks (in <leader>Rl); programs
    -- run in a terminal so they can read input.
    cmake_executor = { name = overseer and "overseer" or "quickfix" },
    cmake_runner = { name = "terminal" },
    -- codelldb, the cpp pack's debugger. The program runs in the DAP UI's
    -- console.
    cmake_dap_configuration = {
      name = "CMake: launch target",
      type = "codelldb",
      request = "launch",
      stopOnEntry = false,
      runInTerminal = true,
      console = "integratedTerminal",
    },
  }
  local user = require("codeart.settings").config.cmake_tools
  return vim.tbl_deep_extend("force", defaults, type(user) == "table" and user or {})
end

return M
