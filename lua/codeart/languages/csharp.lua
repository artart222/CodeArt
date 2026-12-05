-- C#: roslyn-language-server (the server behind VS Code's C# extension),
-- CSharpier for formatting and netcoredbg for debugging (set up by
-- mason-nvim-dap). Needs the .NET SDK (dotnet) on PATH.
--
-- Options (config.language_packs.csharp, docs/language-packs.md#csharp):
--   razor        Razor and Blazor (.razor, .cshtml) through roslyn.nvim,
--                which then starts Roslyn instead of CodeArt (cohosting:
--                one server for C# and Razor, the html server for markup).
--   easy_dotnet  easy-dotnet.nvim: :Dotnet for solutions, projects, run,
--                watch, tests, NuGet packages, new items and secrets.
--                CodeArt's language server and debugger stay in charge.

local util = require("codeart.languages.util")
local razor = util.option("csharp", "razor") == true
local easy_dotnet = util.option("csharp", "easy_dotnet") == true

-- A roslyn-language-server installed with `dotnet tool install -g`: newer
-- than Mason's, which Razor cohosting may need. nil when there is none.
local function dotnet_tool()
  return require("codeart.plugins.roslyn").dotnet_tool()
end

local lsp_config = {}
if razor then
  -- roslyn.nvim forwards the HTML parts of Razor files to this server.
  lsp_config.html = { filetypes = { "html", "templ", "razor" } }
  if dotnet_tool() then
    -- roslyn.nvim's own command line, with the dotnet tool's server.
    lsp_config.roslyn = {
      cmd = function(dispatchers, config)
        local file = vim.api.nvim_get_runtime_file("lsp/roslyn.lua", false)[1]
        local ok, base = pcall(dofile, file)
        local cmd = ok and type(base) == "table" and type(base.cmd) == "table" and vim.deepcopy(base.cmd)
          or { "roslyn-language-server", "--stdio" }
        cmd[1] = dotnet_tool() or cmd[1]
        return vim.lsp.rpc.start(cmd, dispatchers, {
          cwd = config.cmd_cwd,
          env = config.cmd_env,
          detached = config.detached,
        })
      end,
    }
  end
end

local mason = {
  { "roslyn-language-server", needs = "dotnet" },
  { "csharpier", needs = "dotnet" },
  "netcoredbg",
}
if razor then
  mason[#mason + 1] = { "html-lsp", needs = "npm" }
end

return {
  name = "csharp",
  description = "C#, Razor and Blazor",
  filetypes = { "cs", "razor" },
  lsp = razor and { "html" } or { "roslyn_ls" },
  lsp_config = lsp_config,
  -- With razor on, roslyn.nvim starts Roslyn (as "roslyn") for .cs and
  -- Razor files.
  lsp_managed = razor and { roslyn_ls = "roslyn.nvim" } or nil,
  formatters_by_ft = { cs = { "csharpier" } },
  linters_by_ft = {}, -- the language server reports analyzer diagnostics
  treesitter = { "c_sharp", "razor" },
  plugins = {
    {
      "seblyng/roslyn.nvim",
      enabled = razor,
      ft = { "cs", "razor" },
      -- An error (once) when a Razor file opens and the server is too old.
      init = function()
        require("codeart.plugins.roslyn").setup()
      end,
      opts = function()
        local user = require("codeart.settings").config.roslyn
        return vim.tbl_deep_extend("force", {}, type(user) == "table" and user or {})
      end,
    },
    {
      "GustavEikaas/easy-dotnet.nvim",
      enabled = easy_dotnet,
      -- It starts dotnet tools as soon as it loads.
      cond = function()
        return vim.fn.executable("dotnet") == 1
      end,
      -- mise/asdf shims hide the SDK from easy-dotnet's server unless
      -- DOTNET_ROOT is set; do this before the plugin starts it.
      init = function()
        require("codeart.dotnet").ensure_root()
      end,
      ft = { "cs", "razor", "fsharp" },
      cmd = "Dotnet",
      dependencies = { "nvim-lua/plenary.nvim" },
      opts = function()
        local settings = require("codeart.settings")
        local user = settings.config.easy_dotnet
        return vim.tbl_deep_extend("force", {
          -- Keep CodeArt's Roslyn (roslyn_ls, or roslyn.nvim with razor):
          -- two servers would report everything twice.
          lsp = { enabled = false },
          -- neotest-vstest runs the tests (<leader>T); easy-dotnet's own
          -- runner is still on :Dotnet testrunner.
          test_runner = { auto_start_testrunner = false, neotest_integration = true },
          picker = require("codeart.picker").backend(),
        }, type(user) == "table" and user or {})
      end,
    },
  },
  -- neotest-vstest (the successor neotest-dotnet points to): any test
  -- framework through the dotnet SDK's test platform. Options go in
  -- vim.g.neotest_vstest.
  test_plugins = { { "Nsidorenco/neotest-vstest" } },
  test = function()
    -- mason-nvim-dap registers netcoredbg as the "coreclr" adapter;
    -- neotest-vstest looks for "netcoredbg" unless told otherwise.
    vim.g.neotest_vstest = vim.tbl_deep_extend("keep", vim.g.neotest_vstest or {}, {
      dap_settings = { type = "coreclr" },
    })
    return require("codeart.languages.util").neotest_adapter("neotest-vstest")
  end,
  mason = mason,
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    {
      name = "dotnet build",
      root = { "*.sln", "*.slnx", "*.csproj" },
      cmd = { "dotnet", "build" },
      tags = { "BUILD" },
    },
    {
      name = "dotnet run",
      root = { "*.csproj" },
      cmd = { "dotnet", "run" },
      tags = { "RUN" },
    },
    {
      name = "dotnet watch",
      root = { "*.csproj" },
      cmd = { "dotnet", "watch" },
      desc = "Run and reload on changes (Blazor and ASP.NET hot reload)",
    },
    {
      name = "dotnet test",
      root = { "*.sln", "*.slnx", "*.csproj" },
      cmd = { "dotnet", "test" },
      tags = { "TEST" },
    },
    {
      name = "dotnet clean",
      root = { "*.sln", "*.slnx", "*.csproj" },
      cmd = { "dotnet", "clean" },
      tags = { "CLEAN" },
    },
  },
}
