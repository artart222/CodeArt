-- Running tests with neotest: the <leader>T keys and :CodeArtTest.
--
-- The language packs bring the adapters (the `test` field, see
-- lua/codeart/languages/init.lua); config.neotest is merged over the options
-- in lua/codeart/plugins/neotest.lua. Nothing here loads neotest until a key
-- or the command is used.

local M = {}

local function neotest()
  return require("neotest")
end

local function file()
  return vim.fn.expand("%:p")
end

-- :CodeArtTest <action>, in the order shown by completion.
M.order = { "nearest", "file", "project", "last", "debug", "summary", "output", "panel", "watch", "stop" }

M.actions = {
  nearest = function()
    neotest().run.run()
  end,
  file = function()
    neotest().run.run(file())
  end,
  project = function()
    neotest().run.run(vim.uv.cwd())
  end,
  last = function()
    neotest().run.run_last()
  end,
  debug = function()
    local disable = require("codeart.settings").disable_plugins
    if disable.nvim_dap or not require("codeart.utils").is_plugin_installed("nvim-dap") then
      vim.notify(
        "Debugging a test needs nvim-dap (disable_plugins.nvim_dap = false).",
        vim.log.levels.WARN,
        { title = "CodeArt" }
      )
      return
    end
    -- The pack's debug adapter (debugpy, delve, codelldb, ...) must be set
    -- up, which happens when nvim-dap loads.
    require("dap")
    neotest().run.run({ strategy = "dap" })
  end,
  summary = function()
    neotest().summary.toggle()
  end,
  output = function()
    neotest().output.open({ enter = true, auto_close = true })
  end,
  panel = function()
    neotest().output_panel.toggle()
  end,
  watch = function()
    neotest().watch.toggle(file())
  end,
  stop = function()
    neotest().run.stop()
  end,
}

-- <leader>T keys (lazy.nvim `keys` of the neotest spec).
M.maps = {
  { "<leader>Tn", "nearest", "Run the nearest test" },
  { "<leader>Tf", "file", "Run the tests in this file" },
  { "<leader>Ta", "project", "Run all tests in the project" },
  { "<leader>Tl", "last", "Run the last test again" },
  { "<leader>Td", "debug", "Debug the nearest test" },
  { "<leader>Ts", "summary", "Toggle the test summary" },
  { "<leader>To", "output", "Show the test output" },
  { "<leader>TO", "panel", "Toggle the test output panel" },
  { "<leader>Tw", "watch", "Watch this file and rerun its tests" },
  { "<leader>TS", "stop", "Stop the running tests" },
}

---lazy.nvim key specs for the neotest plugin.
function M.keys()
  local keys = {}
  for _, m in ipairs(M.maps) do
    local action = m[2]
    keys[#keys + 1] = {
      m[1],
      function()
        M.run(action)
      end,
      desc = m[3],
    }
  end
  return keys
end

---Run one action by name.
---@param action string
function M.run(action)
  action = vim.trim(action or "")
  if action == "" then
    action = "nearest"
  end
  local fn = M.actions[action]
  if not fn then
    vim.notify(
      string.format("Unknown :CodeArtTest action %q. Use one of: %s.", action, table.concat(M.order, ", ")),
      vim.log.levels.WARN,
      { title = "CodeArt" }
    )
    return
  end
  fn()
end

---Create :CodeArtTest (from the neotest spec's init, so it exists before
---neotest loads).
function M.create_command()
  vim.api.nvim_create_user_command("CodeArtTest", function(opts)
    M.run(opts.args)
  end, {
    nargs = "?",
    complete = function(lead)
      return vim.tbl_filter(function(a)
        return a:find(lead, 1, true) == 1
      end, M.order)
    end,
    desc = "Run tests with neotest: " .. table.concat(M.order, ", "),
  })
end

return M
