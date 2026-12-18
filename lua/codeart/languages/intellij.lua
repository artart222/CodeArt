-- JetBrains' intellij-lsp.nvim as an opt-in language server for the java and
-- kotlin packs (config.language_packs.java.lsp / .kotlin.lsp = "intellij").
--
-- The plugin runs one IntelliJ language server for Java and Kotlin, starts it
-- itself (also from a build file, with no source file open, so it must load
-- at startup) and registers its own nvim-dap adapter "intellij_jvm" for run
-- and debug. Before its first server starts it asks you to accept the
-- server bundle's EULA; CodeArt never accepts it for you. Only
-- intellij_accept_eula = true in the pack that uses it passes
-- accept_eula = true on.
--
-- Options for the plugin go in config.intellij_lsp (docs/language-packs.md#intellij-lsp).

local util = require("codeart.languages.util")

local M = {}

M.plugin = "intellij-lsp.nvim"

-- Note: the pack modules are loaded while lazy.nvim reads the plugin list,
-- before lua/codeart/languages/init.lua records the active packs, so the
-- plugin specs only look at the option. plugin_specs() turns a spec off when
-- its pack is not active, and a pack that is off starts nothing.

---True when `pack` ("java" or "kotlin") picks intellij-lsp.nvim.
function M.wants(pack)
  return util.option(pack, "lsp") == "intellij"
end

---True when `pack` is on and picks intellij-lsp.nvim.
function M.uses(pack)
  local languages = require("codeart.languages")
  return vim.tbl_contains(languages.names or {}, pack) and M.wants(pack)
end

---The active packs that use intellij-lsp.nvim, in order.
function M.packs()
  local out = {}
  for _, pack in ipairs({ "java", "kotlin" }) do
    if M.uses(pack) then
      out[#out + 1] = pack
    end
  end
  return out
end

---The filetypes the plugin serves: only those of the active packs that picked it,
---so the other pack keeps jdtls or kotlin_lsp.
function M.filetypes()
  local fts = {}
  return M.packs()
end

---True when an active pack that uses the plugin sets intellij_accept_eula = true.
function M.accept_eula()
  for _, pack in ipairs(M.packs()) do
    if util.option(pack, "intellij_accept_eula") == true then
      return true
    end
  end
  return false
end

---The options passed to require("intellij-lsp").setup().
function M.opts()
  local opts = {
    -- CodeArt applies the colorscheme; the plugin's islands-dark would take
    -- over when setup runs before it.
    colorscheme = false,
    -- The plugin's <leader> maps (<leader>b breakpoint, <leader>dt, <leader>ts,
    -- <leader>dc, ...) are buffer-local and would hide CodeArt's <leader>b
    -- (Buffer), <leader>d (Debugging) and <leader>t (Terminal) groups in Java
    -- and Kotlin files. Its commands (:IntellijLsp...) work either way.
    keymaps = false,
  }
  local user = require("codeart.settings").config.intellij_lsp
  if type(user) == "table" then
    opts = vim.tbl_deep_extend("force", opts, user)
  end
  opts.filetypes = M.filetypes()
  -- The EULA is accepted only through intellij_accept_eula = true of a pack
  -- that uses the plugin, never by CodeArt and not through config.intellij_lsp.
  opts.accept_eula = M.accept_eula() and true or nil
  return opts
end

---The lazy.nvim spec, listed by the java and kotlin packs. `pack` is the pack
---that lists it; plugin_specs() turns it off when that pack is not active.
---@param pack "java"|"kotlin"
function M.spec(pack)
  return {
    "JetBrains/" .. M.plugin,
    -- Not lazy-loaded: the server starts from the build file at startup.
    lazy = false,
    config = function()
      require("intellij-lsp").setup(M.opts())
    end,
    enabled = M.wants(pack),
  }
end

return M
