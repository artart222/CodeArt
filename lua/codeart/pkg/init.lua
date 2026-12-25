-- Plugin manager backend dispatcher (lazy.nvim default, experimental vim.pack opt-in).
local M = {}

M.VALID_BACKENDS = { "lazy", "vim_pack" }

M.state = {
  backend = "lazy",
  skipped_fields = {},
}

local function notify_switch_once(backend)
  local marker = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "notices", "pkg-backend-" .. backend)
  if vim.uv.fs_stat(marker) then
    return
  end
  vim.fn.mkdir(vim.fs.dirname(marker), "p")
  local fd = io.open(marker, "w")
  if fd then
    fd:write(os.date("%Y-%m-%d %H:%M:%S") .. "\n")
    fd:close()
  end
  if backend == "vim_pack" and #vim.api.nvim_list_uis() > 0 then
    vim.notify(
      "Using experimental vim.pack backend.\n"
        .. "lazy-lock.json and nvim-pack-lock.json are independent and never sync.\n"
        .. "See :checkhealth codeart for active backend details.",
      vim.log.levels.WARN,
      { title = "CodeArt" }
    )
  end
end

function M.backend(settings)
  settings = settings or require("codeart.settings")
  local env = vim.env.CODEART_PLUGINS_BACKEND
  local raw = (env and env ~= "") and env
    or (settings and settings.config and settings.config.plugins_backend)
    or "lazy"
  if vim.tbl_contains(M.VALID_BACKENDS, raw) then
    return raw
  end
  vim.notify(
    string.format("Unknown plugin backend %q (expected 'lazy' or 'vim_pack'). Falling back to 'lazy'.", tostring(raw)),
    vim.log.levels.WARN,
    { title = "CodeArt" }
  )
  return "lazy"
end

function M.setup(plugins, opts)
  opts = opts or {}
  local backend = M.backend(opts.settings)
  M.state.backend = backend
  M.state.skipped_fields = {}
  notify_switch_once(backend)

  if backend == "vim_pack" then
    return require("codeart.pkg.vim_pack").setup(plugins, M.state)
  end
  return require("codeart.pkg.lazy").setup(plugins, opts)
end

return M
