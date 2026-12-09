-- Runs the neotest fixtures in scripts/ci/fixtures/ through CodeArt's
-- language packs and checks that each reports one passed and one failed
-- test.
--
--   nvim -l scripts/ci/neotest_fixtures.lua               # every fixture
--   nvim -l scripts/ci/neotest_fixtures.lua python go     # some of them
--
-- Each fixture is copied to a temporary directory and run in a child Neovim
-- with a copy of this checkout as its config and only that fixture's pack
-- in `languages`. Plugins, Mason packages and parsers come from the current
-- data dir (like scripts/ci/settings_test.lua). A fixture whose programs
-- are missing is skipped; set CODEART_FIXTURES_STRICT=1 to fail instead.

local uv = vim.uv
local ROOT = vim.env.CODEART_ROOT or vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local FIXTURES = vim.fs.joinpath(ROOT, "scripts", "ci", "fixtures")
local CHECK = vim.fs.joinpath(ROOT, "scripts", "ci", "neotest_check.lua")
local APPNAME = (vim.env.NVIM_APPNAME and vim.env.NVIM_APPNAME ~= "") and vim.env.NVIM_APPNAME or "nvim"
local CONFIG_PATHS = { "init.lua", "lua", "colors", "user_settings.example.lua", "lazy-lock.json", ".gitignore" }
local STRICT = vim.env.CODEART_FIXTURES_STRICT == "1"
local IS_WIN = vim.fn.has("win32") == 1

-- name: fixture dir; pack: language pack; file: test file in the fixture;
-- needs: programs that must be on PATH (a Mason package name works too);
-- parsers: treesitter parsers to install; prepare: commands run in the
-- fixture first; attempts: how often to run the check before it counts as
-- failed (default 1).
local FIXTURE_LIST = {
  { name = "lua", pack = "lua", file = "tests/mathx_spec.lua" },
  { name = "python", pack = "python", file = "tests/test_math.py", needs = { "python3" }, parsers = { "python" } },
  { name = "go", pack = "go", file = "math_test.go", needs = { "go" }, parsers = { "go" } },
  {
    name = "web-jest",
    pack = "web",
    file = "math.test.js",
    needs = { "npm" },
    parsers = { "javascript" },
    prepare = { { "npm", "install", "--no-audit", "--no-fund", "--loglevel=error" } },
  },
  {
    name = "web-vitest",
    pack = "web",
    file = "math.test.js",
    needs = { "npm" },
    parsers = { "javascript" },
    prepare = { { "npm", "install", "--no-audit", "--no-fund", "--loglevel=error" } },
  },
  {
    name = "rust",
    pack = "rust",
    file = "src/lib.rs",
    needs = { "cargo", "rust-analyzer" },
    parsers = { "rust" },
    -- rustaceanvim finds the tests through rust-analyzer.
    lsp_method = "experimental/runnables",
    -- rustaceanvim reads each test's result from the output file neotest
    -- writes, and neotest writes the chunks of that file concurrently, so
    -- they can land out of order ("test adds ... " and "ok" swapped, or a
    -- panic message between them): about one run in ten reads the passing
    -- test as skipped or failed. A real failure repeats; this one does not.
    attempts = 3,
    prepare = { { "cargo", "build", "--tests", "--quiet" } },
  },
  {
    name = "cpp",
    pack = "cpp",
    file = "math_test.cpp",
    needs = { "cmake", "c++" },
    parsers = { "cpp" },
    prepare = {
      { "cmake", "-S", ".", "-B", "build", "-DCMAKE_BUILD_TYPE=Debug" },
      { "cmake", "--build", "build", "-j", "4" },
    },
  },
  {
    name = "java",
    pack = "java",
    file = "src/test/java/fixture/MathTest.java",
    needs = { "java", "jdtls" },
    parsers = { "java" },
    -- neotest-java runs JUnit's console launcher, downloaded once.
    setup_cmd = "NeotestJava setup",
  },
  {
    name = "kotlin",
    pack = "kotlin",
    file = "src/test/kotlin/fixture/MathTest.kt",
    needs = { "java", "gradle" },
    parsers = { "kotlin" },
  },
  {
    name = "csharp",
    pack = "csharp",
    file = "MathTests.cs",
    needs = { "dotnet" },
    parsers = { "c_sharp" },
    prepare = { { "dotnet", "build", "--nologo", "-v", "q" } },
  },
  {
    name = "php",
    pack = "php",
    file = "tests/MathTest.php",
    needs = { "php", "composer" },
    parsers = { "php" },
    prepare = { { "composer", "install", "--no-interaction", "--no-progress", "--quiet" } },
  },
  {
    name = "ruby",
    pack = "ruby",
    file = "spec/math_spec.rb",
    needs = { "ruby", "bundle" },
    parsers = { "ruby" },
    prepare = {
      { "bundle", "config", "set", "--local", "path", "vendor/bundle" },
      { "bundle", "install", "--quiet" },
    },
  },
  {
    name = "dart",
    pack = "dart",
    file = "test/math_test.dart",
    needs = { "dart" },
    parsers = { "dart" },
    prepare = { { "dart", "pub", "get" } },
  },
  {
    name = "elixir",
    pack = "elixir",
    file = "test/math_test.exs",
    needs = { "mix" },
    parsers = { "elixir" },
    prepare = { { "mix", "compile" } },
  },
}

local function read(path)
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local s = fd:read("*a")
  fd:close()
  return s
end

local function write(path, content)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local fd = assert(io.open(path, "wb"))
  fd:write(content)
  fd:close()
end

local function copy_tree(from, to)
  local stat = uv.fs_stat(from)
  if stat and stat.type == "file" then
    write(to, read(from))
    return
  end
  for name, kind in vim.fs.dir(from, { depth = 20 }) do
    if kind == "file" then
      write(vim.fs.joinpath(to, name), read(vim.fs.joinpath(from, name)))
    end
  end
end

local function mason_bin(name)
  local data = vim.fn.stdpath("data")
  for _, n in ipairs(IS_WIN and { name .. ".cmd", name .. ".exe", name } or { name }) do
    local p = vim.fs.joinpath(data, "mason", "bin", n)
    if uv.fs_stat(p) then
      return p
    end
  end
end

-- rustup puts a rust-analyzer proxy on PATH even when the component is not
-- installed; it only fails when run, so try it.
local PROBE = { ["rust-analyzer"] = true }

local function have(program)
  if mason_bin(program) then
    return true
  end
  if vim.fn.executable(program) ~= 1 then
    return false
  end
  return not PROBE[program] or vim.system({ program, "--version" }):wait().code == 0
end

local wanted = {}
for _, a in ipairs(_G.arg or {}) do
  wanted[a] = true
end

local TMP = vim.fn.tempname()
local passed, failed, skipped = 0, 0, 0
local mason_path = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "bin")

for _, fx in ipairs(FIXTURE_LIST) do
  if next(wanted) == nil or wanted[fx.name] then
    local missing = vim.tbl_filter(function(p)
      return not have(p)
    end, fx.needs or {})
    if #missing > 0 then
      if STRICT then
        failed = failed + 1
        print(string.format("FAIL  %s (missing %s)", fx.name, table.concat(missing, ", ")))
      else
        skipped = skipped + 1
        print(string.format("skip  %s (missing %s)", fx.name, table.concat(missing, ", ")))
      end
    else
      local dir = vim.fs.joinpath(TMP, fx.name)
      local work = vim.fs.joinpath(dir, "project")
      local config = vim.fs.joinpath(dir, "config", APPNAME)
      copy_tree(vim.fs.joinpath(FIXTURES, fx.name), work)
      for _, rel in ipairs(CONFIG_PATHS) do
        if uv.fs_stat(vim.fs.joinpath(ROOT, rel)) then
          copy_tree(vim.fs.joinpath(ROOT, rel), vim.fs.joinpath(config, rel))
        end
      end
      write(
        vim.fs.joinpath(config, "user", "settings.lua"),
        string.format(
          "return { languages = { %q }, config = { language_packs = { auto_install = false } } }\n",
          fx.pack
        )
      )
      local env = {
        XDG_CONFIG_HOME = vim.fs.joinpath(dir, "config"),
        XDG_STATE_HOME = vim.fs.joinpath(dir, "state"),
        XDG_CACHE_HOME = vim.fs.joinpath(dir, "cache"),
        NVIM_APPNAME = APPNAME,
        PATH = mason_path .. (IS_WIN and ";" or ":") .. vim.env.PATH,
        CODEART_TEST_FILE = fx.file,
        CODEART_TEST_EXPECT = "1,1",
        CODEART_TEST_PARSERS = table.concat(fx.parsers or {}, ","),
        CODEART_TEST_SETUP_CMD = fx.setup_cmd,
        CODEART_TEST_LSP_METHOD = fx.lsp_method,
        CODEART_TEST_TIMEOUT = vim.env.CODEART_TEST_TIMEOUT,
      }
      local ok, why = true, nil
      for _, cmd in ipairs(fx.prepare or {}) do
        local res = vim.system(cmd, { cwd = work, text = true, env = { PATH = env.PATH } }):wait(900000)
        if res.code ~= 0 then
          ok, why = false, table.concat(cmd, " ") .. " failed:\n" .. (res.stdout or "") .. (res.stderr or "")
          break
        end
      end
      local start = uv.hrtime()
      local out = ""
      local attempt = 0
      if ok then
        for n = 1, fx.attempts or 1 do
          attempt = n
          local res = vim
            .system({ vim.v.progpath, "--headless", "-c", "luafile " .. CHECK }, { cwd = work, text = true, env = env })
            :wait(600000)
          out = (res.stdout or "") .. (res.stderr or "")
          ok = res.code == 0
          why = not ok and out or nil
          if ok then
            break
          end
          if n < (fx.attempts or 1) then
            print(string.format("retry %s (attempt %d failed):\n%s", fx.name, n, out))
          end
        end
      end
      local secs = (uv.hrtime() - start) / 1e9
      if ok then
        passed = passed + 1
        print(
          string.format(
            "ok    %s (%.1fs%s) %s",
            fx.name,
            secs,
            attempt > 1 and (", attempt " .. attempt) or "",
            (out:match("ok%s+[^\n]*") or ""):gsub("^ok%s+", "")
          )
        )
      else
        failed = failed + 1
        print(string.format("FAIL  %s (%.1fs)\n%s", fx.name, secs, tostring(why)))
      end
    end
  end
end

vim.fn.delete(TMP, "rf")
print(string.format("\n%d passed, %d failed, %d skipped", passed, failed, skipped))
os.exit(failed == 0 and 0 or 1)
