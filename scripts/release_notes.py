#!/usr/bin/env python3
"""Print the GitHub release notes for a version, from CHANGELOG.md.

Usage:
    python3 scripts/release_notes.py v2.9.0 [--changelog PATH]

The notes are the `## [X.Y.Z]` section of the changelog: its `### Highlights`
list first (as a bold "Highlights" heading), then the other subsections, then
a "Full changelog" compare link from the previous version in the changelog.
Relative links (`docs/...`) point at the files in the tagged commit, because
a release page has no repository context. Exits with 1 when the version has no
section. Standard library only (runs on a bare CI runner).
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

REPO = "https://github.com/artart222/CodeArt"
HEADING = re.compile(r"^## \[(\d+\.\d+\.\d+(?:-[0-9A-Za-z.]+)?)\](?: - .*)?\s*$")
LINK = re.compile(r"\]\((?!https?:|mailto:|#)([^)\s]+)\)")


def sections(text: str) -> list[tuple[str, list[str]]]:
    """(version, body lines) for each released version, newest first."""
    out: list[tuple[str, list[str]]] = []
    current: list[str] | None = None
    for line in text.splitlines():
        if line.startswith("## "):
            m = HEADING.match(line)
            current = [] if m else None
            if m:
                out.append((m.group(1), current))
            continue
        if current is not None:
            current.append(line)
    return out


def split_highlights(body: list[str]) -> tuple[list[str], list[str]]:
    """Return (highlights, rest): the `### Highlights` subsection and the others."""
    highlights: list[str] = []
    rest: list[str] = []
    in_highlights = False
    for line in body:
        if line.startswith("### "):
            in_highlights = line.strip().lower() == "### highlights"
            if in_highlights:
                continue
        (highlights if in_highlights else rest).append(line)
    return highlights, rest


def strip_blank(lines: list[str]) -> list[str]:
    while lines and not lines[0].strip():
        lines = lines[1:]
    while lines and not lines[-1].strip():
        lines = lines[:-1]
    return lines


def notes(changelog: str, tag: str) -> str:
    version = tag[1:] if tag.startswith("v") else tag
    all_sections = sections(changelog)
    versions = [v for v, _ in all_sections]
    if version not in versions:
        raise SystemExit(f"release_notes: no '## [{version}]' section in the changelog")
    i = versions.index(version)
    highlights, rest = split_highlights(all_sections[i][1])
    parts: list[str] = []
    highlights = strip_blank(highlights)
    if highlights:
        parts.append("**Highlights**\n\n" + "\n".join(highlights))
    rest = strip_blank(rest)
    if rest:
        parts.append("\n".join(rest))
    if i + 1 < len(versions):
        prev = versions[i + 1]
        parts.append(f"**Full changelog:** {REPO}/compare/v{prev}...v{version}")
    text = "\n\n".join(parts) + "\n"
    return LINK.sub(lambda m: f"]({REPO}/blob/v{version}/{m.group(1)})", text)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("tag", help="the release tag, for example v2.9.0")
    ap.add_argument("--changelog", type=Path, default=Path(__file__).resolve().parents[1] / "CHANGELOG.md")
    args = ap.parse_args()
    sys.stdout.write(notes(args.changelog.read_text(encoding="utf-8"), args.tag))


if __name__ == "__main__":
    main()
