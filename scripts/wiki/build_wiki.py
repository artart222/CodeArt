#!/usr/bin/env python3
"""Build the GitHub wiki pages from docs/ (the single source of truth).

Usage:
    python3 scripts/wiki/build_wiki.py --out DIR [--sha SHA]

Every page in the mkdocs.yml nav (and the Persian pages in the mkdocs-fa.yml
nav) becomes a wiki page. Links between docs pages become wiki links, images
point at the files in the repository, admonitions become blockquotes, content tabs
become bold headings, button classes are dropped, and _Sidebar.md and _Footer.md are generated from the nav. Existing *.md files
in DIR are removed first, so pages deleted from docs/ disappear from the wiki.

Fails if a docs page is missing from the nav, or a link points at a page or
file that doesn't exist. Standard library only (runs on a bare CI runner).
"""

from __future__ import annotations

import argparse
import posixpath
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs"
REPO = "https://github.com/artart222/CodeArt"
RAW = "https://raw.githubusercontent.com/artart222/CodeArt/main/docs/"
SITE = "https://artart222.github.io/CodeArt/"

# docs file -> wiki page name. Kept stable so links to the wiki keep working.
PAGE_NAMES = {
    "index.md": "Home",
    "installation.md": "Installation",
    "setup.md": "Setup-wizard",
    "update.md": "Update",
    "migration.md": "Migrating",
    "coming-from.md": "Coming-from-another-config",
    "configuration.md": "Configuration",
    "keymaps.md": "Key-maps",
    "lsp-treesitter.md": "LSP-and-Treesitter",
    "language-packs.md": "Language-packs",
    "debugging.md": "Debugging",
    "testing.md": "Testing",
    "running.md": "Running-and-building",
    "extras.md": "Extras",
    "notebooks.md": "Notebooks",
    "ai.md": "AI",
    "remote.md": "Remote-and-containers",
    "themes.md": "Themes",
    "plugins.md": "Plugins",
    "troubleshooting.md": "Troubleshooting-and-FAQ",
    "stability.md": "Stability-policy",
    "contributing.md": "Contributing",
    "release-checklist.md": "Release-checklist",
}
FA_PREFIX = "fa-"
# Files in docs/ that are not pages.
NOT_PAGES = {"README.md"}


def fail(msg: str) -> None:
    print(f"build_wiki: {msg}", file=sys.stderr)
    sys.exit(1)


def parse_nav(config: Path) -> list[tuple[str | None, str, str]]:
    """Return (section, title, file) for each page in a mkdocs config's nav.

    Only the simple layout used here is supported: top-level pages and one
    level of sections, written as `- Title: file.md` / `- Section:`.
    """
    lines = config.read_text(encoding="utf-8").splitlines()
    try:
        start = lines.index("nav:")
    except ValueError:
        fail(f"{config.name} has no nav")
    pages = []
    section = None
    for line in lines[start + 1 :]:
        if line and not line.startswith(" "):
            break
        m = re.match(r"^(\s*)- (.+?):\s*(\S+\.md)?\s*$", line)
        if not m:
            continue
        indent, title, file = len(m.group(1)), m.group(2).strip(), m.group(3)
        if file is None:
            section = title
        else:
            pages.append((section if indent > 2 else None, title, file))
    return pages


def convert_admonitions(text: str) -> str:
    """`!!! note "Title"` + indented body -> a GitHub blockquote."""
    out, lines, i = [], text.split("\n"), 0
    while i < len(lines):
        m = re.match(r'^!!! (\w+)(?: "(.*)")?\s*$', lines[i])
        if not m:
            out.append(lines[i])
            i += 1
            continue
        title = m.group(2) or m.group(1).capitalize()
        out.append(f"> **{title}**")
        out.append(">")
        i += 1
        while i < len(lines) and (lines[i].startswith("    ") or lines[i] == ""):
            if lines[i] == "" and (i + 1 >= len(lines) or not lines[i + 1].startswith("    ")):
                break
            out.append("> " + lines[i][4:] if lines[i] else ">")
            i += 1
    return "\n".join(out)


def convert_tabs(text: str) -> str:
    """`=== "Title"` + indented body (pymdownx.tabbed) -> a bold title + the body."""
    out, lines, i = [], text.split("\n"), 0
    while i < len(lines):
        m = re.match(r'^=== "(.*)"\s*$', lines[i])
        if not m:
            out.append(lines[i])
            i += 1
            continue
        out.append(f"**{m.group(1)}**")
        i += 1
        while i < len(lines) and (lines[i].startswith("    ") or lines[i] == ""):
            if lines[i] == "" and (i + 1 >= len(lines) or not lines[i + 1].startswith("    ")):
                break
            out.append(lines[i][4:])
            i += 1
    return "\n".join(out)


# `[Label](target){ .md-button }` (attr_list): GitHub would show the braces.
ATTR_CLASSES = re.compile(r"\)\{\s*\.[^}\n]*\}")


LINK = re.compile(r"(!?)\[([^\]]*)\]\(([^)\s]+)\)")


def rewrite_links(text: str, src: str, names: dict[str, str]) -> str:
    """Rewrite relative links in docs file `src` (path relative to docs/)."""
    base = posixpath.dirname(src)

    def repl(m: re.Match) -> str:
        bang, label, target = m.groups()
        if re.match(r"^[a-z]+:", target) or target.startswith("#"):
            return m.group(0)
        path, _, anchor = target.partition("#")
        resolved = posixpath.normpath(posixpath.join(base, path))
        if resolved.startswith(".."):
            fail(f"{src}: link outside docs/: {target}")
        if path.endswith(".md"):
            if resolved not in names:
                fail(f"{src}: link to {target}, which is not a wiki page")
            new = names[resolved] + (f"#{anchor}" if anchor else "")
        else:
            if not (DOCS / resolved).exists():
                fail(f"{src}: link to missing file {target}")
            new = RAW + resolved
        return f"{bang}[{label}]({new})"

    return LINK.sub(repl, text)


def page(src: str, names: dict[str, str], rtl: bool) -> str:
    text = (DOCS / src).read_text(encoding="utf-8")
    text = convert_admonitions(text)
    text = convert_tabs(text)
    text = ATTR_CLASSES.sub(")", text)
    text = rewrite_links(text, src, names)
    header = (
        f"<!-- Generated from docs/{src} in {REPO} by scripts/wiki/build_wiki.py. "
        "Edit that file; changes made here are overwritten. -->\n\n"
    )
    if rtl:
        text = f'<div dir="rtl">\n\n{text.rstrip()}\n\n</div>\n'
    return header + text


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", required=True, type=Path, help="wiki checkout or output folder")
    ap.add_argument("--sha", default="", help="commit shown in the footer")
    args = ap.parse_args()

    en = parse_nav(ROOT / "mkdocs.yml")
    fa = parse_nav(ROOT / "mkdocs-fa.yml") if (ROOT / "mkdocs-fa.yml").exists() else []

    # Every docs page must be in a nav, and every nav page needs a wiki name.
    en_files = {f for _, _, f in en}
    fa_files = {f for _, _, f in fa}
    for p in sorted(DOCS.glob("*.md")):
        if p.name not in NOT_PAGES and p.name not in en_files:
            fail(f"docs/{p.name} is not in the mkdocs.yml nav")
    for p in sorted((DOCS / "fa").glob("*.md")):
        if p.name not in fa_files:
            fail(f"docs/fa/{p.name} is not in the mkdocs-fa.yml nav")
    for f in en_files | fa_files:
        if f not in PAGE_NAMES:
            fail(f"no wiki page name for {f}; add it to PAGE_NAMES in {Path(__file__).name}")

    names = {f: PAGE_NAMES[f] for f in en_files}
    names.update({f"fa/{f}": FA_PREFIX + PAGE_NAMES[f] for f in fa_files})

    out: Path = args.out
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.md"):
        old.unlink()

    for _, _, f in en:
        (out / f"{names[f]}.md").write_text(page(f, names, rtl=False), encoding="utf-8")
    for _, _, f in fa:
        (out / f"{names['fa/' + f]}.md").write_text(page(f"fa/{f}", names, rtl=True), encoding="utf-8")

    # Sidebar: the site's nav, then the Persian pages and a few links.
    side = ["**[CodeArt wiki](Home)**", ""]
    current = object()
    for section, title, f in en:
        if f == "index.md":
            continue
        if section != current:
            side += ["", f"**{section}**" if section else "", ""]
            current = section
        side.append(f"- [{title}]({names[f]})")
    if fa:
        side += ["", "**فارسی (Persian)**", ""]
        side += [f"- [{title}]({names['fa/' + f]})" for _, title, f in fa]
    side += [
        "",
        "**Links**",
        "",
        f"- [Docs website]({SITE})",
        f"- [README]({REPO}#readme)",
        f"- [Changelog]({REPO}/blob/main/CHANGELOG.md)",
        f"- [Releases]({REPO}/releases)",
        "- [Discord](https://discord.gg/mhy9aK9Qzp)",
        f"- [Donate]({REPO}/blob/main/DONATE.md)",
    ]
    sidebar = re.sub(r"\n{3,}", "\n\n", "\n".join(side)).strip() + "\n"
    (out / "_Sidebar.md").write_text(sidebar, encoding="utf-8")

    at = f" at commit [`{args.sha}`]({REPO}/commit/{args.sha})" if args.sha else ""
    footer = (
        f"This wiki is generated from [`docs/`]({REPO}/tree/main/docs){at}; "
        "edit the files there, changes made here are overwritten. "
        f"Also on the [docs website]({SITE}) · [Report a problem]({REPO}/issues/new/choose)\n"
    )
    (out / "_Footer.md").write_text(footer, encoding="utf-8")

    count = len(en) + len(fa)
    print(f"Built {count} wiki pages, _Sidebar.md and _Footer.md in {out}")


if __name__ == "__main__":
    main()
