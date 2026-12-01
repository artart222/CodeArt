# Contributing and donating

## Contributing

Bug reports, ideas, docs fixes and pull requests are welcome.

- Read [CONTRIBUTING.md](https://github.com/artart222/CodeArt/blob/main/CONTRIBUTING.md) for the development setup (an isolated `NVIM_APPNAME` copy), where things live, StyLua, how to test and the commit style.
- Use the [issue templates](https://github.com/artart222/CodeArt/issues/new/choose) for bugs and feature requests.
- Questions and chat: [Discord](https://discord.gg/mhy9aK9Qzp).

### Editing these docs

The docs are Markdown files in `docs/` and are built with [MkDocs](https://www.mkdocs.org/) and [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/). To preview locally:

```bash
python3 -m venv .venv
.venv/bin/pip install -r docs/requirements.txt
.venv/bin/mkdocs serve        # http://127.0.0.1:8000
.venv/bin/mkdocs build --strict
.venv/bin/mkdocs build --strict -f mkdocs-fa.yml   # Persian pages (docs/fa/)
```

Pushing to `main` publishes the site to GitHub Pages (`.github/workflows/docs.yml`) and rebuilds the whole [GitHub wiki](https://github.com/artart222/CodeArt/wiki) from the same files (`scripts/sync-wiki.sh`, `.github/workflows/sync-wiki.yml`): every page in the `nav` of `mkdocs.yml` and `mkdocs-fa.yml` becomes a wiki page, with a generated sidebar and footer. A new page needs a wiki name in `PAGE_NAMES` in `scripts/wiki/build_wiki.py`. Preview the wiki pages with `./scripts/sync-wiki.sh --build-only /tmp/wiki`. Don't edit the wiki directly; the next sync overwrites it.

### Releases

Releases are made by hand; the steps are in the [Release checklist](release-checklist.md).

### Re-recording the demo GIF and screenshots

The README GIF and the screenshots in `docs/assets/screenshots/` are recorded with [vhs](https://github.com/charmbracelet/vhs) in an isolated sandbox, so they never touch your own config:

```bash
./scripts/demo/setup.sh              # builds /tmp/codeart-demo
vhs scripts/demo/demo.tape           # writes docs/assets/demo.gif
vhs scripts/demo/screenshots.tape    # raw PNGs in /tmp/codeart-demo/shots/
./scripts/demo/optimize.sh           # compressed PNGs in docs/assets/screenshots/
```

It needs JetBrainsMono Nerd Font, and ImageMagick for `optimize.sh`.

## Donate

If CodeArt is useful to you, you can support its development with a crypto donation (USDT on TRC20, BTC or ETH). GitHub Sponsors is not available to developers in Iran, so the addresses are in [DONATE.md](https://github.com/artart222/CodeArt/blob/main/DONATE.md). Starring the repo and sharing it helps a lot too.
