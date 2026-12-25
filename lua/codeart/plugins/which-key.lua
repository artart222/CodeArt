local which_key = require("codeart.utils").safe_require("which-key")
if not which_key then
  return
end

local is_plugin_installed = require("codeart.utils").is_plugin_installed
local disable_plugins = require("codeart.settings").disable_plugins
-- Find/git/colorscheme/diagnostics pickers go through config.picker.
local picker = require("codeart.picker")
local has_picker = picker.available()

local which_key_config = {
  plugins = {
    marks = false,
    registers = false,
    spelling = {
      enabled = true,
      suggestions = 20,
    },
    presets = {
      operators = true,
      motions = true,
      text_objects = true,
      nav = true,
      z = false,
      g = false,
      windows = false,
    },
  },
  win = {
    border = "single",
    wo = { winblend = 0 },
  },
}

local config = require("codeart.settings").config
if config.which_key then
  which_key_config = vim.tbl_deep_extend("force", which_key_config, config.which_key)
end

which_key.setup(which_key_config)

if is_plugin_installed("lazy.nvim") then
  which_key.add({
    { "<leader>p", group = "Plugins" },
    { "<leader>pc", ":Lazy check<CR>", desc = "Check for plugin updates" },
    { "<leader>pd", ":Lazy debug<CR>", desc = "lazy.nvim debug view" },
    { "<leader>ph", ":Lazy home<CR>", desc = "lazy.nvim home" },
    { "<leader>pi", ":Lazy install<CR>", desc = "Install missing plugins" },
    { "<leader>pl", ":Lazy log<CR>", desc = "Plugin update log" },
    { "<leader>pp", ":Lazy profile<CR>", desc = "Startup profile" },
    { "<leader>pr", ":Lazy clean<CR>", desc = "Remove unused plugins" },
    { "<leader>ps", ":Lazy sync<CR>", desc = "Sync plugins (install, clean, update)" },
    { "<leader>pu", ":Lazy update<CR>", desc = "Update plugins" },
  })
end

local buffer_maps = {
  { "<leader>b", group = "Buffer" },
  { "<leader>bC", ":bdelete! <CR>", desc = "Close the current buffer" },
  { "<leader>be", ":noh<CR>", desc = "Clear search highlights" },
  { "<leader>bn", ":ene <BAR> startinsert<CR>", desc = "New buffer" },
}
if is_plugin_installed("bufferline.nvim") and not disable_plugins.nvim_bufferline then
  table.insert(buffer_maps, { "<leader>bc", ":BufferLinePickClose<CR>", desc = "Pick a buffer to close" })
  table.insert(buffer_maps, { "<leader>bh", ":BufferLineMovePrev<CR>", desc = "Move the buffer left" })
  table.insert(buffer_maps, { "<leader>bl", ":BufferLineMoveNext<CR>", desc = "Move the buffer right" })
end
if is_plugin_installed("snacks.nvim") and not disable_plugins.snacks then
  table.insert(buffer_maps, {
    "<leader>bm",
    function()
      require("snacks").zen.zoom()
    end,
    desc = "Zoom the current buffer",
  })
  table.insert(buffer_maps, {
    "<leader>bz",
    function()
      require("snacks").zen()
    end,
    desc = "Zen mode",
  })
end
which_key.add(buffer_maps)

which_key.add({
  {
    "<leader>r",
    function()
      local use_conform = is_plugin_installed("conform.nvim") and not disable_plugins.conform
      if use_conform then
        require("conform").format({ async = true, lsp_fallback = true })
      else
        vim.lsp.buf.format({ async = true })
      end
    end,
    desc = "Format the buffer",
  },
})

if is_plugin_installed("neo-tree.nvim") and not disable_plugins.neo_tree then
  which_key.add({
    { "<leader>n", group = "Neo-tree" },
    { "<leader>ne", ":Neotree reveal<CR>", desc = "Reveal the current file" },
    { "<leader>nf", ":Neotree focus<CR>", desc = "Focus the file tree" },
    { "<leader>nt", ":Neotree toggle<CR>", desc = "Toggle the file tree" },
  })
end

if has_picker then
  which_key.add({
    { "<leader>f", group = "Find" },
    { "<leader>fB", picker.rhs("marks"), desc = "Marks" },
    { "<leader>fb", picker.rhs("buffers"), desc = "Buffers" },
    { "<leader>fd", picker.rhs("find_directories"), desc = "Directories" },
    { "<leader>ff", picker.rhs("find_files"), desc = "Files" },
    { "<leader>fh", picker.rhs("help_tags"), desc = "Help tags" },
    { "<leader>fo", picker.rhs("oldfiles"), desc = "Recent files" },
    { "<leader>fp", "<cmd>CodeArtProjects<CR>", desc = "Projects" },
    { "<leader>fw", picker.rhs("live_grep"), desc = "Live grep" },
  })
end

local has_diffview = require("codeart.extras").enabled("diffview") and is_plugin_installed("diffview-plus.nvim")
if has_picker or is_plugin_installed("gitsigns.nvim") or has_diffview then
  local git_maps = { { "<leader>g", group = "Git" } }
  if has_picker then
    table.insert(git_maps, { "<leader>gC", picker.rhs("git_bcommits"), desc = "Commits of this buffer" })
    table.insert(git_maps, { "<leader>gb", picker.rhs("git_branches"), desc = "Branches" })
    table.insert(git_maps, { "<leader>gc", picker.rhs("git_commits"), desc = "Commit history" })
    table.insert(git_maps, { "<leader>gs", picker.rhs("git_status"), desc = "Status and diff" })
  end
  if is_plugin_installed("gitsigns.nvim") then
    table.insert(git_maps, { "<leader>gR", ":Gitsigns reset_buffer<CR>", desc = "Reset the buffer" })
    table.insert(git_maps, { "<leader>gS", ":Gitsigns stage_hunk<CR>", desc = "Stage the hunk" })
    table.insert(git_maps, { "<leader>gd", ":Gitsigns diffthis<CR>", desc = "Diff this file" })
    table.insert(git_maps, { "<leader>gj", ":Gitsigns next_hunk<CR>", desc = "Next hunk" })
    table.insert(git_maps, { "<leader>gk", ":Gitsigns prev_hunk<CR>", desc = "Previous hunk" })
    table.insert(git_maps, { "<leader>gl", ":Gitsigns blame_line<CR>", desc = "Blame this line" })
    table.insert(git_maps, { "<leader>gp", ":Gitsigns preview_hunk<CR>", desc = "Preview the hunk" })
    table.insert(git_maps, { "<leader>gr", ":Gitsigns reset_hunk<CR>", desc = "Reset the hunk" })
    table.insert(git_maps, { "<leader>gu", ":Gitsigns undo_stage_hunk<CR>", desc = "Undo stage hunk" })
  end
  which_key.add(git_maps)
end

if has_picker or is_plugin_installed("onedark.nvim") then
  local colorscheme_maps = {
    { "<leader>c", group = "Colorscheme" },
  }
  if has_picker then
    table.insert(colorscheme_maps, { "<leader>cf", picker.rhs("colorscheme"), desc = "Pick a colorscheme" })
    table.insert(
      colorscheme_maps,
      { "<leader>cp", picker.rhs("colorscheme_preview"), desc = "Pick a colorscheme with live preview" }
    )
  end
  if is_plugin_installed("onedark.nvim") then
    table.insert(
      colorscheme_maps,
      { "<leader>co", ':lua require("onedark").toggle()<CR>', desc = "Cycle the Onedark style" }
    )
  end
  if is_plugin_installed("catppuccin") and not disable_plugins.catppuccin then
    table.insert(colorscheme_maps, { "<leader>cc", ":colorscheme catppuccin<CR>", desc = "Catppuccin" })
  end
  which_key.add(colorscheme_maps)
end

if is_plugin_installed("toggleterm.nvim") then
  require("toggleterm")
  local terminal_maps = {
    { "<leader>t", group = "Terminal" },
    { "<leader>tf", ":ToggleTerm direction=float<CR>", desc = "Floating terminal" },
    { "<leader>th", ":ToggleTerm direction=horizontal<CR>", desc = "Horizontal terminal" },
    { "<leader>tv", ":ToggleTerm direction=vertical<CR>", desc = "Vertical terminal" },
  }
  local exec = vim.fn.executable
  if exec("node") == 1 then
    table.insert(terminal_maps, { "<leader>tn", ":lua NODE_TOGGLE()<CR>", desc = "Node.js REPL" })
  end
  if exec("ncdu") == 1 then
    table.insert(terminal_maps, { "<leader>tN", ":lua NCDU_TOGGLE()<CR>", desc = "ncdu (disk usage)" })
  end
  if exec("htop") == 1 then
    table.insert(terminal_maps, { "<leader>tH", ":lua HTOP_TOGGLE()<CR>", desc = "htop" })
  end
  if exec("python3") == 1 or exec("python") == 1 then
    table.insert(terminal_maps, { "<leader>tp", ":lua PYTHON_TOGGLE()<CR>", desc = "Python REPL" })
  end
  if exec("ranger") == 1 then
    table.insert(terminal_maps, { "<leader>tr", ":lua RANGER_TOGGLE()<CR>", desc = "Ranger" })
  end
  if exec("lazygit") == 1 then
    table.insert(terminal_maps, { "<leader>tl", ":lua LAZYGIT_TOGGLE()<CR>", desc = "LazyGit" })
  end
  which_key.add(terminal_maps)
end

local lsp_maps = {
  { "<leader>l", group = "LSP" },
  { "<leader>ls", ":lua vim.lsp.buf.signature_help()<CR>", desc = "Signature help" },
  { "<leader>lg", group = "Go to" },
  { "<leader>lgD", ":lua vim.lsp.buf.declaration()<CR>", desc = "Declaration" },
  { "<leader>lgd", ":lua vim.lsp.buf.definition()<CR>", desc = "Definition" },
  { "<leader>lgi", ":lua vim.lsp.buf.implementation()<CR>", desc = "Implementation" },
  {
    "<leader>lgt",
    ":lua vim.lsp.buf.type_definition()<CR>",
    desc = "Type definition",
  },
  { "<leader>lw", group = "Workspace folders" },
  { "<leader>lwa", ":lua vim.lsp.buf.add_workspace_folder()<CR>", desc = "Add a workspace folder" },
  {
    "<leader>lwl",
    ":lua print(vim.inspect(vim.lsp.buf.list_workspace_folders()))<CR>",
    desc = "List workspace folders",
  },
  {
    "<leader>lwr",
    ":lua vim.lsp.buf.remove_workspace_folder()<CR>",
    desc = "Remove a workspace folder",
  },
  { "<leader>ll", group = "Lists" },
  { "<leader>lld", ":lua vim.diagnostic.setloclist()<CR>", desc = "Diagnostics in the location list" },
  { "<leader>llr", ":lua vim.lsp.buf.references()<CR>", desc = "References" },
}

if is_plugin_installed("lspsaga.nvim") and not disable_plugins.lspsaga then
  table.insert(lsp_maps, { "<leader>la", ":Lspsaga code_action<CR>", desc = "Code action" })
  table.insert(lsp_maps, { "<leader>ld", ":Lspsaga show_line_diagnostics<CR>", desc = "Line diagnostics" })
  table.insert(lsp_maps, { "<leader>lgj", ":Lspsaga diagnostic_jump_next<CR>", desc = "Next diagnostic" })
  table.insert(lsp_maps, { "<leader>lgk", ":Lspsaga diagnostic_jump_prev<CR>", desc = "Previous diagnostic" })
  table.insert(lsp_maps, { "<leader>lh", ":Lspsaga hover_doc<CR>", desc = "Hover documentation" })
  table.insert(lsp_maps, { "<leader>lr", ":Lspsaga rename<CR>", desc = "Rename" })
else
  table.insert(lsp_maps, { "<leader>la", ":lua vim.lsp.buf.code_action()<CR>", desc = "Code action" })
  table.insert(lsp_maps, { "<leader>ld", ":lua vim.diagnostic.open_float()<CR>", desc = "Line diagnostics" })
  table.insert(lsp_maps, {
    "<leader>lgj",
    ":lua vim.diagnostic.jump({ count = 1, float = true })<CR>",
    desc = "Next diagnostic",
  })
  table.insert(lsp_maps, {
    "<leader>lgk",
    ":lua vim.diagnostic.jump({ count = -1, float = true })<CR>",
    desc = "Previous diagnostic",
  })
  table.insert(lsp_maps, { "<leader>lh", ":lua vim.lsp.buf.hover()<CR>", desc = "Hover documentation" })
  table.insert(lsp_maps, { "<leader>lr", ":lua vim.lsp.buf.rename()<CR>", desc = "Rename" })
end

if is_plugin_installed("Mason") or is_plugin_installed("mason.nvim") then
  table.insert(lsp_maps, { "<leader>lI", ":Mason<CR>", desc = "Mason" })
end
table.insert(lsp_maps, { "<leader>li", ":checkhealth vim.lsp<CR>", desc = "LSP info (checkhealth)" })
table.insert(lsp_maps, {
  "<leader>lH",
  '<Cmd>lua require("codeart.plugins.lsp.hints").toggle_inlay_hints()<CR>',
  desc = "Toggle inlay hints",
})
table.insert(lsp_maps, {
  "<leader>lc",
  '<Cmd>lua require("codeart.plugins.lsp.hints").run_codelens()<CR>',
  desc = "Run the code lens on this line",
})
table.insert(lsp_maps, {
  "<leader>lC",
  '<Cmd>lua require("codeart.plugins.lsp.hints").toggle_codelens()<CR>',
  desc = "Toggle code lens",
})
table.insert(lsp_maps, {
  "<leader>lO",
  '<Cmd>lua require("codeart.plugins.lsp.actions").organize_imports()<CR>',
  desc = "Organize imports",
})

if is_plugin_installed("trouble.nvim") and not disable_plugins.trouble then
  table.insert(lsp_maps, { "<leader>llD", ":Trouble diagnostics<CR>", desc = "Diagnostics (Trouble)" })
elseif has_picker then
  table.insert(lsp_maps, {
    "<leader>llD",
    picker.rhs("diagnostics"),
    desc = picker.backend() == "snacks" and "Diagnostics (Snacks)" or "Diagnostics (Telescope)",
  })
end

if is_plugin_installed("outline.nvim") and not disable_plugins.outline then
  table.insert(lsp_maps, { "<leader>lo", ":Outline<CR>", desc = "Symbol outline" })
end

which_key.add(lsp_maps)

local has_dap = is_plugin_installed("nvim-dap") and not disable_plugins.nvim_dap
local debug_ui = require("codeart.debug").ui()
local has_dapui = is_plugin_installed(debug_ui == "dap-view" and "nvim-dap-view" or "nvim-dap-ui")
  and not disable_plugins.nvim_dap_ui
if has_dap or has_dapui then
  local debug_maps = {
    { "<leader>d", group = "Debugging" },
  }
  if has_dap then
    table.insert(debug_maps, { "<leader>dc", ':lua require("dap").continue()<CR>', desc = "Continue" })
    table.insert(debug_maps, { "<leader>dd", ':lua require("dap").repl.open()<CR>', desc = "Open the debug console" })
    table.insert(
      debug_maps,
      { "<leader>dl", ':lua require("dap").run_last()<CR>', desc = "Run the last configuration" }
    )
    table.insert(debug_maps, { "<leader>dt", ':lua require("dap").terminate()<CR>', desc = "Terminate" })
    table.insert(debug_maps, { "<leader>db", group = "Breakpoints" })
    table.insert(debug_maps, {
      "<leader>dbc",
      ':lua require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))<CR>',
      desc = "Conditional breakpoint",
    })
    table.insert(debug_maps, {
      "<leader>dbl",
      ':lua require("dap").set_breakpoint(nil, nil, vim.fn.input("Log point message: "))<CR>',
      desc = "Log point",
    })
    table.insert(
      debug_maps,
      { "<leader>dbt", ':lua require("dap").toggle_breakpoint()<CR>', desc = "Toggle breakpoint" }
    )
    table.insert(debug_maps, { "<leader>ds", group = "Step" })
    table.insert(
      debug_maps,
      { "<leader>dbx", ':lua require("dap").clear_breakpoints()<CR>', desc = "Clear all breakpoints" }
    )
    table.insert(debug_maps, { "<leader>dp", ':lua require("dap").pause()<CR>', desc = "Pause" })
    table.insert(debug_maps, { "<leader>ds", group = "Step" })
    table.insert(debug_maps, { "<leader>dsi", ':lua require("dap").step_into()<CR>', desc = "Step into" })
    table.insert(debug_maps, { "<leader>dsb", ':lua require("dap").step_back()<CR>', desc = "Step back" })
    table.insert(debug_maps, { "<leader>dsc", ':lua require("dap").run_to_cursor()<CR>', desc = "Run to cursor" })
    table.insert(debug_maps, { "<leader>dsO", ':lua require("dap").step_out()<CR>', desc = "Step out" })
    table.insert(debug_maps, { "<leader>dso", ':lua require("dap").step_over()<CR>', desc = "Step over" })
    -- The usual IDE function keys.
    table.insert(debug_maps, { "<F5>", '<Cmd>lua require("dap").continue()<CR>', desc = "Debug: continue" })
    table.insert(debug_maps, { "<F9>", '<Cmd>lua require("dap").toggle_breakpoint()<CR>', desc = "Debug: breakpoint" })
    table.insert(debug_maps, { "<F10>", '<Cmd>lua require("dap").step_over()<CR>', desc = "Debug: step over" })
    table.insert(debug_maps, { "<F11>", '<Cmd>lua require("dap").step_into()<CR>', desc = "Debug: step into" })
    table.insert(debug_maps, { "<S-F11>", '<Cmd>lua require("dap").step_out()<CR>', desc = "Debug: step out" })
  end
  if has_dapui and debug_ui == "dap-view" then
    -- nvim-dap-view (config.debug.ui): the same keys as with nvim-dap-ui.
    table.insert(debug_maps, { "<leader>du", ':lua require("dap-view").toggle()<CR>', desc = "Toggle the DAP UI" })
    table.insert(debug_maps, {
      "<leader>de",
      '<Cmd>lua require("dap-view").hover()<CR>',
      desc = "Evaluate expression",
      mode = { "n", "x" },
    })
  elseif has_dapui then
    table.insert(debug_maps, { "<leader>du", ':lua require("dapui").toggle()<CR>', desc = "Toggle the DAP UI" })
    table.insert(debug_maps, {
      "<leader>de",
      '<Cmd>lua require("dapui").eval()<CR>',
      desc = "Evaluate expression",
      mode = { "n", "x" },
    })
  end
  which_key.add(debug_maps)
end

-- AI extra; the maps are codecompanion's lazy keys.
if require("codeart.extras").enabled("codecompanion") and is_plugin_installed("codecompanion.nvim") then
  which_key.add({ { "<leader>a", group = "AI", mode = { "n", "x" } } })
end

-- Minimap extra; the maps are xmap.nvim's lazy keys (lua/codeart/extras.lua).
if require("codeart.extras").enabled("xmap") and is_plugin_installed("xmap.nvim") then
  which_key.add({ { require("codeart.extras").minimap_prefix, group = "Minimap" } })
end

-- Android extra; the maps are set in lua/codeart/android.lua.
if require("codeart.extras").on("android") then
  which_key.add({ { require("codeart.android").prefix, group = "Android" } })
end

-- Notebooks extra; the maps are molten's lazy keys (lua/codeart/notebooks.lua).
if require("codeart.extras").enabled("molten") and is_plugin_installed("molten-nvim") then
  which_key.add({ { require("codeart.notebooks").prefix, group = "Notebook", mode = { "n", "x" } } })
end

-- Sessions (config.sessions.enabled); the maps are resession's lazy keys.
if require("codeart.sessions").enabled() and is_plugin_installed("resession.nvim") then
  which_key.add({ { "<leader>s", group = "Session" } })
end

-- Tests (neotest). The maps themselves are the neotest spec's lazy.nvim keys
-- (lua/codeart/testing.lua), so pressing one loads neotest.
if is_plugin_installed("neotest") and not disable_plugins.neotest then
  which_key.add({ { "<leader>T", group = "Test" } })
end

-- Run and build tasks (overseer.nvim); the maps are the overseer spec's
-- lazy.nvim keys (lua/codeart/run.lua).
if require("codeart.run").enabled() and is_plugin_installed("overseer.nvim") then
  which_key.add({ { "<leader>R", group = "Run" } })
end

if require("codeart.settings").extra_which_keys then
  for _, v in ipairs(require("codeart.settings").extra_which_keys) do
    which_key.add(v[1], v[2])
  end
end
