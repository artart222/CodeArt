#!/usr/bin/env python3
"""Tests for scripts/release_notes.py: python3 scripts/ci/release_notes_test.py"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import release_notes as rn  # noqa: E402

CHANGELOG = """# Changelog

## [Unreleased]

### Added

- Not released yet.

## [2.1.0] - 2026-01-02

### Highlights

- **Big thing.**

### Added

- A feature, see [Docs](docs/x.md#y) and [site](https://example.com) and [top](#added).

## [2.0.0] - 2026-01-01

### Fixed

- A fix.
"""

failures = 0


def check(cond: bool, msg: str) -> None:
    global failures
    print(("ok    " if cond else "FAIL  ") + msg)
    if not cond:
        failures += 1


out = rn.notes(CHANGELOG, "v2.1.0")
check(out.startswith("**Highlights**\n\n- **Big thing.**\n\n### Added"), "highlights come first, under a bold title")
check("### Highlights" not in out, "the Highlights heading is not repeated")
check("Not released yet" not in out, "Unreleased is not included")
check("A fix." not in out, "older versions are not included")
check("](https://github.com/artart222/CodeArt/blob/v2.1.0/docs/x.md#y)" in out, "relative links point at the tag")
check("](https://example.com)" in out and "](#added)" in out, "absolute and anchor links are kept")
check(out.rstrip().endswith("compare/v2.0.0...v2.1.0"), "compare link from the previous version")

old = rn.notes(CHANGELOG, "2.0.0")
check(old.startswith("### Fixed"), "a version without Highlights starts with its sections")
check("compare" not in old, "the oldest version has no compare link")

try:
    rn.notes(CHANGELOG, "v9.9.9")
    check(False, "a missing version fails")
except SystemExit as e:
    check("no '## [9.9.9]'" in str(e), "a missing version fails with a message")

real = (Path(__file__).resolve().parents[2] / "CHANGELOG.md").read_text(encoding="utf-8")
newest = rn.sections(real)[0][0]
check(bool(rn.notes(real, "v" + newest).strip()), f"the newest released version ({newest}) has notes")

print(f"\n{failures} failed" if failures else "\nall passed")
sys.exit(1 if failures else 0)
