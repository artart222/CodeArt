## What does this PR do?

<!-- A short description of the change and why it is needed. Link issues with "Fixes #123". -->

## Type of change

- [ ] Bug fix
- [ ] New feature or plugin
- [ ] Plugin removal or replacement
- [ ] Documentation
- [ ] CI / tooling

## Breaking change?

- [ ] Yes (describe what users must change, and add it to `CHANGELOG.md`)
- [ ] No

## Checklist

- [ ] `stylua --check .` passes
- [ ] Neovim starts without errors: `nvim --headless -c "Lazy! sync" -c qa`
- [ ] I did not edit `lua/user_settings.lua` (it must stay unchanged until v3.0; defaults live in `lua/codeart/defaults.lua`)
- [ ] New user options have a default in `lua/codeart/defaults.lua` and a commented example in `user_settings.example.lua`
- [ ] Docs (`README.md`, `docs/`) and `CHANGELOG.md` are updated if behavior changed
- [ ] Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/)
