#!/usr/bin/env python3
"""Create an experimental full-layout minimap variant of DungeonFloorView.gd.

Only the minimap snapshot is changed. World fog, enemy visibility, pathfinding,
door rules, and secret-room concealment are left untouched.
"""
from __future__ import annotations

import argparse
import difflib
from pathlib import Path
import sys

CONSTANT_ANCHOR = "const _MINIMAP_EXIT_STEPS: int = 3\n"
CONSTANT_PATCH = CONSTANT_ANCHOR + "const _MINIMAP_REVEAL_ALL: bool = true\n"
OLD_KNOWN_GUARD = "\t\t\tif not _architecture_known(tile):\n\t\t\t\tcontinue\n"
NEW_KNOWN_GUARD = "\t\t\tif _secret_hidden.has(tile) or _secret_opening_cover.has(tile):\n\t\t\t\tcontinue\n\t\t\tif not _MINIMAP_REVEAL_ALL and not _architecture_known(tile):\n\t\t\t\tcontinue\n"
OLD_STAIRS = "\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO and _architecture_known(_stairs_tile)\n"
NEW_STAIRS = "\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO and (_MINIMAP_REVEAL_ALL or _architecture_known(_stairs_tile))\n"


def patch_source(source: str) -> str:
    if "const _MINIMAP_REVEAL_ALL: bool = true" in source:
        raise ValueError("Source already contains the full-minimap patch; refusing to patch twice.")

    checks = {
        "minimap constant anchor": source.count(CONSTANT_ANCHOR),
        "snapshot known-cell guard": source.count(OLD_KNOWN_GUARD),
        "stairs visibility guard": source.count(OLD_STAIRS),
    }
    bad = {name: count for name, count in checks.items() if count != 1}
    if bad:
        details = ", ".join(f"{name}={count}" for name, count in bad.items())
        raise ValueError(f"Expected exactly one occurrence of each patch anchor; found {details}.")

    patched = source.replace(CONSTANT_ANCHOR, CONSTANT_PATCH, 1)
    patched = patched.replace(OLD_KNOWN_GUARD, NEW_KNOWN_GUARD, 1)
    patched = patched.replace(OLD_STAIRS, NEW_STAIRS, 1)

    if patched.count("_MINIMAP_REVEAL_ALL") != 3:
        raise ValueError("Patch self-check failed: expected exactly three uses of _MINIMAP_REVEAL_ALL.")
    if patched.count(OLD_KNOWN_GUARD) or patched.count(OLD_STAIRS):
        raise ValueError("Patch self-check failed: an original guard remains.")
    return patched


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Recovered DungeonFloorView.gd")
    parser.add_argument("destination", type=Path, help="Output path for patched source")
    parser.add_argument("--diff", action="store_true", help="Print unified diff after writing")
    args = parser.parse_args()

    if not args.source.is_file():
        print(f"ERROR: source file does not exist: {args.source}", file=sys.stderr)
        return 2

    original = args.source.read_text(encoding="utf-8-sig")
    try:
        patched = patch_source(original)
    except ValueError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 3

    args.destination.parent.mkdir(parents=True, exist_ok=True)
    args.destination.write_text(patched, encoding="utf-8", newline="\n")
    print(f"PATCHED: {args.destination}")
    print("Changed only: minimap reveal flag, snapshot fog gate, stairs marker visibility.")

    if args.diff:
        diff = difflib.unified_diff(
            original.splitlines(), patched.splitlines(),
            fromfile=str(args.source), tofile=str(args.destination), lineterm="",
        )
        print("\n".join(diff))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
