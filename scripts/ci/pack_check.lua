-- Language pack conformance, used by .github/workflows/packs.yml after
-- scripts/ci/install_check.lua installed the pack's tools. For each active
-- pack with a fixture in scripts/ci/fixtures/packs/<pack>/ it checks that
--   1. its treesitter parsers load, with a highlight query;
--   2. its language servers attach to the fixture's files;
--   3. formatting `fmt.*` gives `fmt.expected.*` (conform, or the server);
--   4. its run templates are offered for the fixture, and the ones marked
--      `exec` run and exit 0;
--   5. its debug adapter and launch configurations are registered.
-- What each fixture expects is in CHECKS below. Checks whose program is not
-- on PATH are skipped (CODEART_PACK_STRICT=1 fails instead).
--
-- Run from the config directory, before init.lua is sourced:
--   nvim --headless --cmd "luafile scripts/ci/pack_check.lua"
-- Exits 0 when clean, 1 otherwise.

local ROOT = vim.env.CODEART_ROOT or vim.fn.getcwd()
local FIXTURES = vim.fs.joinpath(ROOT, "scripts", "ci", "fixtures", "packs")
local STRICT = vim.env.CODEART_PACK_STRICT == "1"

-- Per pack: lsp = { file = { servers } } (servers default to pack.lsp);
-- format = { file, ... } (fmt.x -> fmt.expected.x); run = { file =
-- { template names } }; exec = { template names to run (in the first
-- `run` file) }; dap = { filetype = adapter }; needs = { check = { programs } }.
local CHECKS = {
  sql = {
    lsp = { ["query.sql"] = { "sqls", "sqruff" } },
    format = { "fmt.sql" },
    run = { ["query.sql"] = { "sqlite3 :memory: < query.sql", "sqruff lint query.sql" } },
    exec = { "sqlite3 :memory: < query.sql" },
    needs = { lsp = { "go" } },
  },
  php = {
    lsp = { ["src/Hello.php"] = { "phpactor" } },
    format = { "fmt.php" },
    run = { ["src/Hello.php"] = { "php Hello.php", "composer install" } },
    exec = { "php Hello.php" },
    dap = { php = "php" },
    needs = { lsp = { "php" }, format = { "php" }, run = { "php" } },
  },
  ruby = {
    lsp = { ["hello.rb"] = { "ruby_lsp" } },
    run = { ["hello.rb"] = { "ruby hello.rb" } },
    exec = { "ruby hello.rb" },
    dap = { ruby = "ruby" },
    needs = { lsp = { "ruby" }, run = { "ruby" } },
  },
  kotlin = {
    lsp = { ["src/main/kotlin/App.kt"] = { "kotlin_lsp" } },
    run = { ["src/main/kotlin/App.kt"] = { "gradle build", "gradle run", "gradle test", "gradle clean" } },
    dap = { kotlin = "kotlin" },
    needs = { lsp = { "java" }, run = { "gradle" } },
  },
  terraform = {
    lsp = { ["main.tf"] = { "terraformls", "tflint" } },
    format = { "fmt/fmt.tf" },
    run = {
      ["main.tf"] = { "terraform init", "terraform validate", "terraform plan", "terraform fmt -check -recursive" },
    },
    exec = { "terraform init", "terraform validate" },
    needs = { format = { "terraform" }, run = { "terraform" } },
  },
  zig = {
    lsp = { ["hello.zig"] = { "zls" } },
    format = { "fmt.zig" },
    run = { ["hello.zig"] = { "zig run hello.zig", "zig test hello.zig" } },
    exec = { "zig test hello.zig" },
    dap = { zig = "codelldb" },
    needs = { lsp = { "zig" }, format = { "zig" }, run = { "zig" } },
  },
  powershell = {
    lsp = { ["hello.ps1"] = { "powershell_es" } },
    format = { "fmt.ps1" },
    run = { ["hello.ps1"] = { "pwsh hello.ps1" } },
    exec = { "pwsh hello.ps1" },
    dap = { ps1 = "ps1" },
    needs = { lsp = { "pwsh" }, format = { "pwsh" }, run = { "pwsh" } },
  },
  swift = {
    lsp = { ["hello.swift"] = { "sourcekit" } },
    run = { ["hello.swift"] = { "swift hello.swift" } },
    exec = { "swift hello.swift" },
    needs = { lsp = { "sourcekit-lsp" }, run = { "swift" } },
  },
  yaml = {
    lsp = { ["config.yaml"] = { "yamlls" }, ["chart/templates/deployment.yaml"] = { "helm_ls" } },
    run = { ["chart/Chart.yaml"] = { "helm lint", "helm template" } },
    exec = { "helm lint" },
    needs = { run = { "helm" } },
  },
  vue = {
    lsp = { ["src/App.vue"] = { "vue_ls", "vtsls" } },
    format = { "fmt.vue" },
    needs = { lsp = { "node" }, format = { "node" } },
  },
  dart = {
    lsp = { ["bin/fixture.dart"] = { "dartls" } },
    format = { "fmt.dart" },
    run = { ["bin/fixture.dart"] = { "dart pub get", "dart run", "dart test", "dart analyze" } },
    exec = { "dart run" },
    dap = { dart = "dart" },
    needs = { lsp = { "dart" }, format = { "dart" }, run = { "dart" } },
  },
  tex = {
    lsp = { ["doc.tex"] = { "texlab" }, ["doc.typ"] = { "tinymist" } },
    format = { "fmt.typ" },
    run = { ["doc.tex"] = { "latexmk -pdf doc.tex", "latexmk -c" } },
    exec = { "latexmk -pdf doc.tex" },
    needs = { run = { "latexmk" } },
  },
  nix = {
    lsp = { ["flake.nix"] = { "nil_ls" } },
    format = { "fmt.nix" },
    run = { ["flake.nix"] = { "nix build", "nix run", "nix flake check", "nix flake update", "nix eval flake.nix" } },
    needs = { lsp = { "nil" }, format = { "nixfmt" }, run = { "nix" } },
  },
  cpp = {
    lsp = { ["main.cpp"] = { "clangd" }, ["CMakeLists.txt"] = { "neocmake" } },
    run = { ["main.cpp"] = { "cmake build", "ctest" } },
    exec = { "cmake build" },
    dap = { cpp = "codelldb" },
    needs = { run = { "cmake" } },
  },
  r = {
    lsp = { ["hello.R"] = { "r_language_server" } },
    format = { "fmt.R" },
    run = { ["hello.R"] = { "Rscript hello.R" } },
    exec = { "Rscript hello.R" },
    needs = { lsp = { "R" }, format = { "air" }, run = { "Rscript" } },
  },
  elixir = {
    lsp = { ["lib/hello.ex"] = { "elixirls" } },
    format = { "lib/fmt.ex" },
    run = { ["hello.exs"] = { "elixir hello.exs" } },
    exec = { "elixir hello.exs" },
    dap = { elixir = "mix_task" },
    needs = { lsp = { "elixir" }, format = { "mix" }, run = { "elixir" } },
  },
  -- A Spring Boot project; packs.yml turns java.spring on for it, so the
  -- Spring Boot language server must attach to application.yml.
  java = {
    lsp = {
      ["src/main/java/com/example/demo/DemoApplication.java"] = { "jdtls" },
      ["src/main/resources/application.yml"] = { "spring-boot" },
    },
    run = {
      ["src/main/java/com/example/demo/DemoApplication.java"] = {
        "mvn spring-boot:run",
        "mvn spring-boot:test-run",
        "mvn compile",
        "mvn test",
      },
    },
    dap = { java = "java" },
    needs = { lsp = { "java" }, run = { "mvn" } },
  },
  -- A rebar3 project. packs.yml runs this once with the default server (ELP)
  -- and once with erlang.server = "erlangls"; only Erlang LS formats.
  erlang = {
    lsp = { ["src/hello.erl"] = false },
    format = { "src/fmt.erl" },
    run = {
      ["hello.escript"] = {
        "escript hello.escript",
        "rebar3 compile",
        "rebar3 shell",
        "rebar3 eunit",
        "rebar3 ct",
        "rebar3 dialyzer",
      },
    },
    exec = { "escript hello.escript" },
    needs = { lsp = { "erl" }, format = { "erl" }, run = { "escript", "rebar3" } },
  },
  clojure = {
    lsp = { ["src/hello/core.clj"] = { "clojure_lsp" } },
    format = { "fmt.clj" },
    run = { ["hello.clj"] = { "clojure nREPL", "clojure -M hello.clj" } },
    exec = { "clojure -M hello.clj" },
    needs = { run = { "clojure" } },
  },
}

local problems, skipped = {}, {}
local function out(line)
  -- Start on a new line: servers print messages without one.
  io.stdout:write("\n" .. line .. "\n")
end
local function fail(msg)
  problems[#problems + 1] = msg
  out("FAIL  " .. msg)
end
local function ok(msg)
  out("ok    " .. msg)
end

local function have(programs)
  local install = require("codeart.languages.install")
  for _, p in ipairs(programs or {}) do
    if not install.bin(p) then
      return false, p
    end
  end
  return true
end

-- false (with a skip line) when a check's programs are missing.
local function can(pack, check)
  local c = CHECKS[pack]
  local yes, missing = have(c.needs and c.needs[check])
  if not yes then
    local msg = string.format("%s %s: %s is not on PATH", pack, check, missing)
    if STRICT then
      fail(msg)
    else
      skipped[#skipped + 1] = msg
      out("skip  " .. msg)
    end
  end
  return yes
end

local function read(path)
  local fd = assert(io.open(path, "rb"))
  local s = fd:read("*a")
  fd:close()
  return s
end

local function copy_tree(from, to)
  for name, kind in vim.fs.dir(from, { depth = 20 }) do
    if kind == "file" then
      local dst = vim.fs.joinpath(to, name)
      vim.fn.mkdir(vim.fs.dirname(dst), "p")
      local fd = assert(io.open(dst, "wb"))
      fd:write(read(vim.fs.joinpath(from, name)))
      fd:close()
    end
  end
end

local function check_parsers(name, pack)
  for _, lang in ipairs(pack.treesitter or {}) do
    local okl, err = pcall(vim.treesitter.language.add, lang)
    local query = okl and vim.treesitter.query.get(lang, "highlights")
    if okl and query then
      ok(string.format("%s parser %s loads with highlights", name, lang))
    else
      fail(string.format("%s parser %s: %s", name, lang, okl and "no highlights query" or tostring(err)))
    end
  end
end

local function check_lsp(name, work, files)
  for file, servers in pairs(files) do
    vim.cmd.edit(vim.fn.fnameescape(vim.fs.joinpath(work, file)))
    local buf = vim.api.nvim_get_current_buf()
    local function got()
      local g = {}
      for _, c in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
        g[c.name] = true
      end
      return g
    end
    local done = vim.wait(180000, function()
      local g = got()
      for _, s in ipairs(servers) do
        if not g[s] then
          return false
        end
      end
      return true
    end, 500)
    local names = vim.tbl_keys(got())
    table.sort(names)
    if done then
      ok(string.format("%s lsp %s: %s attached", name, file, table.concat(names, ", ")))
    else
      fail(
        string.format(
          "%s lsp %s: expected %s, got {%s}",
          name,
          file,
          table.concat(servers, ", "),
          table.concat(names, ", ")
        )
      )
    end
  end
end

local function check_format(name, work, files)
  for _, file in ipairs(files) do
    local path = vim.fs.joinpath(work, file)
    local expected = path:gsub("fmt%.([%w]+)$", "fmt.expected.%1")
    vim.cmd.edit(vim.fn.fnameescape(path))
    local buf = vim.api.nvim_get_current_buf()
    -- Without a conform formatter the server formats: wait until it says
    -- it can (servers register formatting after they start).
    local conform = require("conform")
    if #conform.list_formatters_to_run(buf) == 0 then
      vim.wait(120000, function()
        for _, cl in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
          if cl.initialized and cl:supports_method("textDocument/formatting", buf) then
            return true
          end
        end
        return false
      end, 250)
      vim.wait(2000)
    end
    local okf, err = pcall(function()
      require("conform").format({ bufnr = buf, timeout_ms = 60000, lsp_format = "fallback", async = false })
    end)
    local got = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
    local want = read(expected):gsub("\r\n", "\n")
    if okf and got == want then
      ok(string.format("%s format %s", name, file))
    else
      fail(
        string.format("%s format %s: %s\n--- got\n%s--- want\n%s", name, file, tostring(err or "differs"), got, want)
      )
    end
  end
end

local function templates_for(path)
  local rt = require("codeart.run_templates")
  vim.cmd.edit(vim.fn.fnameescape(path))
  local found = {}
  for _, t in ipairs(rt.generate({ dir = vim.fs.dirname(path), filetype = vim.bo.filetype, codeart_file = path })) do
    found[t.name] = t
  end
  return found
end

local function check_run(name, work, files, exec)
  local first
  for file, want in pairs(files) do
    local path = vim.fs.joinpath(work, file)
    local found = templates_for(path)
    first = first or found
    local missing = vim.tbl_filter(function(n)
      return not found[n]
    end, want)
    if #missing == 0 then
      ok(string.format("%s run %s: %s", name, file, table.concat(want, ", ")))
    else
      fail(
        string.format(
          "%s run %s: missing %s (offered: %s)",
          name,
          file,
          table.concat(missing, ", "),
          table.concat(vim.tbl_keys(found), ", ")
        )
      )
    end
    for _, tname in ipairs(exec or {}) do
      local t = found[tname]
      if t then
        local def = t.builder()
        local cmd = def.cmd
        local res = vim
          .system(type(cmd) == "table" and cmd or { vim.o.shell, vim.o.shellcmdflag, cmd }, { cwd = def.cwd, text = true })
          :wait(600000)
        if res.code == 0 then
          ok(string.format("%s exec %s", name, tname))
        else
          fail(string.format("%s exec %s: exit %d\n%s%s", name, tname, res.code, res.stdout or "", res.stderr or ""))
        end
      end
    end
  end
end

local function check_dap(name, adapters)
  require("lazy").load({ plugins = { "nvim-dap" } })
  local dap = require("dap")
  for ft, adapter in pairs(adapters) do
    local a = dap.adapters[adapter]
    local configs = dap.configurations[ft] or {}
    if a and #configs > 0 then
      ok(string.format("%s dap %s: adapter %s, %d configurations", name, ft, adapter, #configs))
    else
      fail(
        string.format(
          "%s dap %s: adapter %s %s, %d configurations",
          name,
          ft,
          adapter,
          a and "set" or "missing",
          #configs
        )
      )
    end
  end
end

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.schedule(function()
      local languages = require("codeart.languages")
      local checked = 0
      for _, pack in ipairs(languages.packs) do
        local name = pack.name
        local c = CHECKS[name]
        local src = vim.fs.joinpath(FIXTURES, name)
        if c and vim.uv.fs_stat(src) then
          if name == "java" and require("codeart.languages.util").option("java", "spring") ~= true then
            -- Without java.spring nothing starts for application.yml.
            c.lsp["src/main/resources/application.yml"] = nil
          end
          if name == "erlang" then
            c.lsp["src/hello.erl"] = { pack.lsp[1] }
            if pack.lsp[1] ~= "erlangls" then
              -- ELP does not format (and erlfmt has no Mason package).
              c.format = nil
            end
          end
          checked = checked + 1
          out("== " .. name)
          local work = vim.fs.joinpath(vim.fn.tempname(), name)
          copy_tree(src, work)
          vim.cmd.cd(vim.fn.fnameescape(work))
          check_parsers(name, pack)
          if c.lsp and can(name, "lsp") then
            check_lsp(name, work, c.lsp)
          end
          if c.format and can(name, "format") then
            check_format(name, work, c.format)
          end
          if c.run and can(name, "run") then
            check_run(name, work, c.run, c.exec)
          end
          if c.dap then
            check_dap(name, c.dap)
          end
        end
      end
      if checked == 0 then
        -- Not every pack has a fixture yet: nothing to check is a skip.
        skipped[#skipped + 1] = "no active pack has a fixture"
        out("skip  no active pack has a fixture in scripts/ci/fixtures/packs/")
      end
      out(string.format("\n%d problem(s), %d skipped", #problems, #skipped))
      vim.cmd(#problems > 0 and "cquit 1" or "qa!")
    end)
  end,
})
