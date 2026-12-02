-- Terraform and OpenTofu: terraform-ls (HashiCorp's server) and tflint (as a
-- language server) for diagnostics, `terraform fmt` (or `tofu fmt`) for
-- formatting. Needs terraform or tofu on PATH for formatting and the run
-- templates; the servers install without it.

local function tf()
  if vim.fn.executable("terraform") == 1 then
    return "terraform"
  end
  return vim.fn.executable("tofu") == 1 and "tofu" or "terraform"
end

return {
  name = "terraform",
  description = "Terraform and OpenTofu (HCL)",
  filetypes = { "terraform", "terraform-vars", "hcl" },
  lsp = { "terraformls", "tflint" },
  formatters_by_ft = {
    terraform = { "terraform_fmt" },
    ["terraform-vars"] = { "terraform_fmt" },
  },
  -- `tofu fmt` when only OpenTofu is installed.
  formatters = {
    terraform_fmt = {
      command = function()
        return tf()
      end,
    },
  },
  linters_by_ft = {}, -- tflint runs as a language server
  treesitter = { "terraform", "hcl" },
  needs = { "terraform", "tofu" },
  mason = { "terraform-ls", "tflint" },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md), in the folder
  -- of the current .tf file. `terraform` is replaced by `tofu` when only
  -- OpenTofu is installed.
  run = (function()
    local function task(args, tags, desc)
      return {
        name = "terraform " .. table.concat(args, " "),
        root = { "*.tf" },
        needs = {},
        tags = tags,
        desc = desc,
        cmd = function()
          local program = tf()
          if vim.fn.executable(program) == 0 then
            return nil
          end
          return vim.list_extend({ program }, args)
        end,
      }
    end
    return {
      task({ "init" }, nil, "Download providers and modules"),
      task({ "validate" }, { "BUILD" }),
      task({ "plan" }, { "RUN" }),
      task({ "fmt", "-check", "-recursive" }),
    }
  end)(),
}
