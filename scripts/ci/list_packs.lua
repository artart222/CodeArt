-- Prints the built-in language packs as a Lua list body ("bash", "cpp", ...)
-- for the startup smoke test in .github/workflows/ci.yml.
--   nvim --clean -l scripts/ci/list_packs.lua
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local names = {}
for name, kind in vim.fs.dir(vim.fs.joinpath(root, "lua", "codeart", "languages")) do
  local pack = name:match("^(.+)%.lua$")
  if kind == "file" and pack and pack ~= "init" and pack ~= "install" and pack ~= "util" and pack ~= "intellij" then
    names[#names + 1] = string.format("%q", pack)
  end
end
table.sort(names)
io.stdout:write(table.concat(names, ", "))
