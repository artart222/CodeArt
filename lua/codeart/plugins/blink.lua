local blink_config = {
  keymap = {
    preset = "default",
    ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
    ["<C-e>"] = { "hide", "hide_documentation" },
    ["<CR>"] = { "accept", "fallback" },
    ["<Tab>"] = { "snippet_forward", "select_next", "fallback" },
    ["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
    ["<C-d>"] = { "scroll_documentation_down", "fallback" },
    ["<C-f>"] = { "scroll_documentation_up", "fallback" },
  },
  appearance = {
    nerd_font_variant = "mono",
    kind_icons = {
      Text = "",
      Method = "",
      Function = "",
      Constructor = "",
      Field = "",
      Variable = "",
      Class = "",
      Interface = "",
      Module = "",
      Property = "",
      Unit = "",
      Value = "",
      Enum = "",
      Keyword = "",
      Snippet = "",
      Color = "",
      File = "",
      Reference = "",
      Folder = "",
      EnumMember = "",
      Constant = "",
      Struct = "",
      Event = "",
      Operator = "",
      TypeParameter = "",
    },
  },
  completion = {
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
    },
    ghost_text = { enabled = true },
    menu = {
      border = "single",
    },
  },
  sources = {
    default = { "lsp", "path", "snippets", "buffer" },
  },
  snippets = { preset = "luasnip" },
  fuzzy = { implementation = "prefer_rust" },
  -- Floating signature help (replaces lsp_signature.nvim). <C-k> toggles it
  -- in insert mode (this takes over i_CTRL-K digraphs while blink is on).
  signature = {
    enabled = true,
    window = {
      show_documentation = true,
      border = "single",
    },
  },
}

-- sidekick.nvim (config.extras.sidekick): <Tab> jumps to or applies a next edit
-- suggestion first, then does what it did before.
if require("codeart.extras").enabled("sidekick") then
  blink_config.keymap["<Tab>"] = {
    "snippet_forward",
    function()
      return require("sidekick").nes_jump_or_apply()
    end,
    "select_next",
    "fallback",
  }
end

local config = require("codeart.settings").config
if config.blink then
  blink_config = vim.tbl_deep_extend("force", blink_config, config.blink)
end

return blink_config
