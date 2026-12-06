local npairs = require("codeart.utils").safe_require("nvim-autopairs")
if not npairs then
  return
end

npairs.setup({
  check_ts = true,
  disable_filetype = { "TelescopePrompt", "snacks_picker_input" },
})

-- Lisps use ' and ` to quote code, not as string delimiters: no pairs there.
local lisps = { "clojure", "fennel", "lisp", "scheme", "janet", "racket" }
for _, char in ipairs({ "'", "`" }) do
  for _, rule in ipairs(npairs.get_rules(char)) do
    if rule.start_pair == char then
      rule.not_filetypes = vim.list_extend(rule.not_filetypes or {}, lisps)
    end
  end
end
