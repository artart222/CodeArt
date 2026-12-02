-- Dart and Flutter: the analysis server from the Dart SDK (`dart
-- language-server`), `dart format`, and the SDK's own debug adapter
-- (`dart debug_adapter`, or `flutter debug_adapter` in a Flutter project).
-- Nothing comes from Mason: install the Dart or Flutter SDK.

local function is_flutter(root)
  local pubspec = root and vim.fs.joinpath(root, "pubspec.yaml")
  local f = pubspec and io.open(pubspec, "r")
  if not f then
    return false
  end
  local text = f:read("*a")
  f:close()
  return text:find("sdk:%s*flutter") ~= nil
end

local function project_root()
  return vim.fs.root(0, { "pubspec.yaml" })
end

return {
  name = "dart",
  description = "Dart and Flutter",
  filetypes = { "dart" },
  lsp = { "dartls" },
  formatters_by_ft = { dart = { "dart_format" } },
  linters_by_ft = {}, -- the analysis server reports the diagnostics
  treesitter = { "dart" },
  dap = function(dap)
    if not dap.adapters.dart then
      dap.adapters.dart = function(cb, config)
        local flutter = config.flutter or is_flutter(config.cwd or project_root())
        local program = flutter and "flutter" or "dart"
        if vim.fn.executable(program) == 0 then
          vim.notify(program .. " is not on PATH", vim.log.levels.WARN)
          return
        end
        cb({ type = "executable", command = program, args = { "debug_adapter" } })
      end
    end
    require("codeart.languages.util").set_configs(dap, { "dart" }, {
      {
        type = "dart",
        request = "launch",
        name = "Launch file (Dart)",
        program = "${file}",
        cwd = "${workspaceFolder}",
      },
      {
        type = "dart",
        request = "launch",
        name = "Launch app (Flutter, lib/main.dart)",
        program = "lib/main.dart",
        cwd = "${workspaceFolder}",
        flutter = true,
      },
    })
  end,
  -- package:test and flutter_test.
  test_plugins = { { "sidlatau/neotest-dart" } },
  test = function()
    -- `flutter test` also runs plain package:test tests.
    return require("codeart.languages.util").neotest_adapter("neotest-dart", {
      command = vim.fn.executable("flutter") == 1 and "flutter" or "dart",
      use_lsp = true,
    })
  end,
  needs = { "dart", "flutter" },
  mason = {},
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). Flutter
  -- projects (pubspec.yaml with `sdk: flutter`) get the flutter ones.
  run = (function()
    local function tool(program, args, tags)
      return {
        name = program .. " " .. table.concat(args, " "),
        root = { "pubspec.yaml" },
        tags = tags,
        cmd = vim.list_extend({ program }, args),
        when = function(ctx)
          return is_flutter(ctx.root) == (program == "flutter")
        end,
      }
    end
    local out = {}
    for _, program in ipairs({ "dart", "flutter" }) do
      vim.list_extend(out, {
        tool(program, { "pub", "get" }, { "BUILD" }),
        tool(program, { "run" }, { "RUN" }),
        tool(program, { "test" }, { "TEST" }),
        tool(program, { "analyze" }),
      })
    end
    out[#out + 1] = {
      name = "dart run $FILE",
      filetypes = { "dart" },
      cmd = { "dart", "run", "$FILE" },
      tags = { "RUN" },
      when = function(ctx)
        return not require("codeart.run_templates").find_root({ "pubspec.yaml" }, ctx.dir)
      end,
    }
    return out
  end)(),
}
