# Notebooks

The notebooks extra lets you work on Jupyter notebooks in Neovim: open a `.ipynb` file as readable code, run its cells in a Jupyter kernel with the output right under the cell, and get language-server features (completion, diagnostics, hover) inside code cells. It is **off by default**. With it off, nothing about it is installed or loaded.

| Plugin | What it does |
|--------|--------------|
| [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) | Opens `.ipynb` files as text (with the `jupytext` command) and writes them back when you save |
| [molten-nvim](https://github.com/benlubas/molten-nvim) | Runs code in a Jupyter kernel and shows the output below the cell (as text, or as images when your terminal can show them) |
| [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) and [otter.nvim](https://github.com/jmbuhr/otter.nvim) | LSP, completion and diagnostics inside the code cells of Markdown and Quarto files |

## Set it up

You need Python 3.10 or newer. Put the notebook tools in a virtual environment, so they stay apart from your system Python:

```bash
python3 -m venv ~/.venvs/neovim
~/.venvs/neovim/bin/pip install pynvim jupyter_client ipykernel jupytext
```

Then turn the extra on and point CodeArt at that Python:

```lua
-- user/settings.lua
M.config = {
  extras = { notebooks = true },
  notebooks = { python = "~/.venvs/neovim/bin/python" },
}
```

Two more things:

- The `jupytext` command must be on your `PATH` (it is a program, not just a Python package). Either add `~/.venvs/neovim/bin` to your `PATH` or install it on its own with `pipx install jupytext`.
- molten-nvim is a *remote plugin*: Neovim learns about it once, when it is installed (`:UpdateRemotePlugins`, which CodeArt runs for you). If pynvim was not there at that point, CodeArt runs it the first time you press a notebook key and asks you to restart Neovim.

`:CodeArtSetup` can turn the extra on as well. Run `:checkhealth codeart`: the "Notebooks extra" section checks Python, `pynvim`, `jupyter_client`, `ipykernel`, the `jupytext` command and the image backend, and tells you what to install for each one that is missing. A missing piece is a warning, never an error at startup. `:checkhealth molten jupytext` runs those plugins' own checks.

Other languages need their own Jupyter kernel, for example IRkernel for R or IJulia for Julia. `jupyter kernelspec list` shows what is installed.

## Opening a notebook

Open a `.ipynb` file as you open any file. jupytext converts it to text, and saving converts it back into the same notebook (outputs and metadata are kept).

`config.notebooks.format` picks the text form:

| Format | You see | Cells are |
|--------|---------|-----------|
| `"percent"` (default) | A script in the notebook's language | `# %%` lines (`# %% [markdown]` for text cells) |
| `"markdown"` | Markdown | Fenced code blocks |
| `"quarto"` | Quarto Markdown (`.qmd`) | `{python}` chunks. jupytext needs the `quarto` command for this |

```lua
M.config = {
  extras = { notebooks = true },
  notebooks = { format = "markdown" },
}
```

If you need more control, `config.jupytext` is passed to jupytext.nvim's `setup()` and wins over the format (for example `style = "light"`).

Good to know:

- jupytext writes the text version next to the notebook while it is open (`analysis.py` beside `analysis.ipynb`) and removes it when you close the buffer. A file with that name that was already there is read as the text version, so do not keep an unrelated `analysis.py` beside `analysis.ipynb`.
- If the `jupytext` command is missing, or it cannot convert the file, the notebook opens as **read-only JSON** with a warning, so a save can never overwrite it with an empty file.
- Notebooks without kernel information, and in languages jupytext.nvim does not know, open as Python or by their `language_info` instead of failing.

## Running cells

The keys all start with `<leader>j` (Space, then `j`; which-key shows the group as "Notebook").

| Keys | Mode | What it does |
|------|------|--------------|
| `<leader>ji` | normal | Start a kernel for this buffer. It picks the one for the buffer's language (`python3`, `ir`, `julia`) and asks when there is no obvious one |
| `<leader>jr` | normal | Run the cell under the cursor |
| `<leader>jr` | visual | Run the selection |
| `<leader>jl` | normal | Run the current line |
| `<leader>ja` | normal | Run all cells, top to bottom (start a kernel first) |
| `<leader>jR` | normal | Run the cell again with its code as it is now |
| `<leader>jo` | normal | Show the cell's output in a window and move into it |
| `<leader>jh` | normal | Hide the output window |
| `<leader>jd` | normal | Delete the output of the cell under the cursor |
| `<leader>jk` | normal | Interrupt the kernel |
| `<leader>jn` / `<leader>jp` | normal | Jump to the next / previous cell |

What counts as a cell:

- In scripts, everything between two `# %%` lines (`// %%`, `-- %%` and `% %%` work for other languages). `# %% [markdown]` and `# %% [raw]` cells are text and are never run. A script with no markers is one cell.
- In Markdown and Quarto files, a fenced code block with a language (` ```python `, ` ```{python} `, `~~~r`). Run all runs the blocks in the language of the cell under the cursor (or the first one), so an R chunk does not go to a Python kernel.

The output appears as virtual text under the cell and stays until you run the cell again or delete it. The first run in a buffer asks which kernel to start if you did not press `<leader>ji`. Variables live in the kernel, so cells can use what earlier cells defined.

All of molten's own commands work too (`:MoltenInit`, `:MoltenInterrupt`, `:MoltenRestart`, `:MoltenSave`, `:MoltenExportOutput`, ...); see [its README](https://github.com/benlubas/molten-nvim#usage).

### Images

Plots are shown as images when an image backend is available, and as text otherwise:

- the [snacks.nvim](https://github.com/folke/snacks.nvim) image viewer, which CodeArt already ships, when your terminal supports the kitty graphics protocol (kitty, Ghostty, WezTerm, and others). ImageMagick (`magick`) helps it with some formats;
- [image.nvim](https://github.com/3rd/image.nvim) when you have added it as your own plugin (see [Extra plugins](configuration.md#extra-plugins)).

Set `config.molten = { image_provider = "none" }` to keep text output. `:checkhealth codeart` says which backend is in use.

## Markdown and Quarto files

In `.qmd` files, and in Markdown files that contain `python`, `r` or `julia` code blocks, the code in each cell gets completion, diagnostics, hover and go to definition from the language servers of those languages (through otter.nvim). Install the servers with the language packs (for example the `python` pack). Markdown files without such blocks are left alone, and `config.notebooks.markdown = false` turns the Markdown part off.

`:QuartoPreview` previews a Quarto document and needs the [`quarto`](https://quarto.org/docs/get-started/) command. `:QuartoActivate` turns the cell features on by hand in the current buffer.

## Options

```lua
M.config = {
  extras = { notebooks = true },
  notebooks = {
    format = "percent",   -- "percent", "markdown" or "quarto"
    markdown = true,      -- LSP in code cells of Markdown files
    python = "",          -- Python with pynvim and jupyter_client; "" = Neovim's own
  },
  -- molten options: the molten_* variables without the prefix
  molten = { output_win_max_height = 30, virt_text_output = false },
  -- plugin options
  jupytext = {},
  quarto = {},
  otter = {},
}
```

CodeArt sets `auto_open_output = false`, `virt_text_output = true`, `wrap_output = true`, `output_win_max_height = 20` and `use_border_highlights = true` for molten; anything in `config.molten` wins. `config.notebooks.python` sets `vim.g.python3_host_prog`, which every Python plugin in Neovim uses. If you set `vim.g.python3_host_prog` yourself, that wins.

To keep the extra on but drop one plugin: `M.disable_plugins = { molten = true }`. The flags are `jupytext`, `molten` and `quarto` (quarto-nvim and otter.nvim). Without molten there are no `<leader>j` keys.

## Troubleshooting

- **"molten-nvim needs pynvim and jupyter_client, and ... does not have them"**: the Python that CodeArt found does not have them. Set `config.notebooks.python` to the virtual environment's `python`, as above.
- **"was not registered with Neovim yet"**: restart Neovim once, then press the key again.
- **The notebook opens as JSON**: install the `jupytext` command and put it on your `PATH`, then open the file again. `jupytext --to py:percent file.ipynb` in a terminal shows why a conversion fails.
- **"Could not initialize kernel named ..."**: there is no kernel for the language. `jupyter kernelspec list` shows the installed ones; for Python, `pip install ipykernel` in the same environment as `jupyter_client`.
- **No images**: see [Images](#images). `:checkhealth codeart` shows the backend.
