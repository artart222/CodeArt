-- Swift: sourcekit-lsp and `swift format` from the Swift toolchain (Xcode or
-- the Command Line Tools on macOS, swift.org or swiftly elsewhere), and
-- lldb-dap from the toolchain for debugging (codelldb from Mason when the
-- toolchain has none). Nothing but codelldb comes from Mason.

-- sourcekit-lsp on PATH, else through xcrun (an Xcode that is not the
-- selected Command Line Tools).
local function sourcekit_cmd()
  if vim.fn.executable("sourcekit-lsp") == 0 and vim.fn.executable("xcrun") == 1 then
    return { "xcrun", "sourcekit-lsp" }
  end
  return { "sourcekit-lsp" }
end

-- The toolchain's lldb-dap (lldb-vscode before LLVM 18): on PATH, else the
-- one xcrun finds.
local function lldb_dap()
  for _, name in ipairs({ "lldb-dap", "lldb-vscode" }) do
    if vim.fn.executable(name) == 1 then
      return vim.fn.exepath(name)
    end
  end
  if vim.fn.executable("xcrun") == 1 then
    local res = vim.system({ "xcrun", "--find", "lldb-dap" }, { text = true }):wait(5000)
    local path = res.code == 0 and vim.trim(res.stdout or "") or ""
    if path ~= "" then
      return path
    end
  end
end

return {
  name = "swift",
  description = "Swift",
  filetypes = { "swift" },
  -- Only Swift: clangd (the cpp pack) handles C, C++ and Objective-C.
  lsp = { "sourcekit" },
  lsp_config = {
    sourcekit = { cmd = sourcekit_cmd(), filetypes = { "swift" } },
  },
  -- `swift format`, part of the toolchain since Swift 6.
  formatters_by_ft = { swift = { "swift" } },
  linters_by_ft = {}, -- sourcekit-lsp reports the compiler's errors
  treesitter = { "swift" },
  dap = function(dap)
    local util = require("codeart.languages.util")
    local adapter = "codelldb"
    local bin = not dap.adapters["lldb-dap"] and lldb_dap()
    if bin then
      dap.adapters["lldb-dap"] = { type = "executable", command = bin, name = "lldb-dap" }
    end
    if dap.adapters["lldb-dap"] then
      adapter = "lldb-dap"
    else
      util.codelldb(dap)
    end
    local launch = {
      type = adapter,
      request = "launch",
      name = "Launch executable (swift build first)",
      program = function()
        return util.ask_program(".build/debug/")
      end,
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
    }
    if adapter == "codelldb" then
      util.set_configs(dap, { "swift" }, { launch })
      return
    end
    -- mason-nvim-dap may have added its codelldb configuration for Swift
    -- already: put the lldb-dap one first.
    local list = dap.configurations.swift or {}
    for _, c in ipairs(list) do
      if c.type == "lldb-dap" then
        return
      end
    end
    table.insert(list, 1, launch)
    dap.configurations.swift = list
  end,
  needs = "swift",
  mason = { "codelldb" },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = (function()
    local function in_package(ctx)
      return require("codeart.run_templates").find_root({ "Package.swift" }, ctx.dir) ~= nil
    end
    return {
      { name = "swift build", root = { "Package.swift" }, cmd = { "swift", "build" }, tags = { "BUILD" } },
      { name = "swift run", root = { "Package.swift" }, cmd = { "swift", "run" }, tags = { "RUN" } },
      { name = "swift test", root = { "Package.swift" }, cmd = { "swift", "test" }, tags = { "TEST" } },
      {
        name = "swift $FILE",
        filetypes = { "swift" },
        cmd = { "swift", "$FILE" },
        tags = { "RUN" },
        when = function(ctx)
          return not in_package(ctx)
        end,
      },
    }
  end)(),
}
