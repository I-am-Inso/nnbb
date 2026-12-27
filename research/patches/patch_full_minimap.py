#!/usr/bin/env python3
"""Create a separate, fail-closed full-layout minimap source variant.

This patch changes only DungeonFloorView.get_minimap_snapshot(). It does not
modify the original source file, world fog, enemy visibility, pathfinding,
procedural generation, or secret-room concealment.
"""
from __future__ import annotations

import argparse
import difflib
import hashlib
from pathlib import Path
import sys

CONSTANT_ANCHOR = "const _MINIMAP_EXIT_STEPS: int = 3\n"
CONSTANT_PATCH = CONSTANT_ANCHOR + "const _MINIMAP_REVEAL_ALL: bool = true\n"
OLD_KNOWN_GUARD = "\t\t\tif not _architecture_known(tile):\n\t\t\t\tcontinue\n"
NEW_KNOWN_GUARD = (
    "\t\t\tif _secret_hidden.has(tile) or _secret_opening_cover.has(tile):\n"
    "\t\t\t\tcontinue\n"
    "\t\t\tif not _MINIMAP_REVEAL_ALL and not _architecture_known(tile):\n"
    "\t\t\t\tcontinue\n"
)
OLD_STAIRS = "\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO and _architecture_known(_stairs_tile)\n"
NEW_STAIRS = (
    "\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO \\\n"
    "\t\tand not _secret_hidden.has(_stairs_tile) \\\n"
    "\t\tand not _secret_opening_cover.has(_stairs_tile) \\\n"
    "\t\tand (_MINIMAP_REVEAL_ALL or _architecture_known(_stairs_tile))\n"
)


def _snapshot_body(source: str) -> str:
    marker = "func get_minimap_snapshot() -> Dictionary:"
    if source.count(marker) != 1:
        raise ValueError("Expected exactly one get_minimap_snapshot() function.")
    start = source.index(marker)
    next_func = source.find("\nfunc ", start + len(marker))
    return source[start:] if next_func < 0 else source[start:next_func]


def patch_source(source: str) -> str:
    if "const _MINIMAP_REVEAL_ALL: bool = true" in source:
        raise ValueError("Source already contains the patch; refusing to patch twice.")

    required_safety = (
        "var _secret_hidden: Dictionary",
        "var _secret_opening_cover: Dictionary",
        "func _is_render_wall_at(x: int, y: int) -> bool:",
        "return _is_wall_at(x, y) or _secret_hidden.has(Vector2i(x, y)) or _secret_opening_cover.has(Vector2i(x, y))",
    )
    missing = [item for item in required_safety if item not in source]
    if missing:
        raise ValueError("Secret-room safety preconditions missing: " + "; ".join(missing))

    body = _snapshot_body(source)
    checks = {
        "minimap constant anchor": source.count(CONSTANT_ANCHOR),
        "snapshot known-cell guard": body.count(OLD_KNOWN_GUARD),
        "stairs visibility guard": body.count(OLD_STAIRS),
    }
    bad = {name: count for name, count in checks.items() if count != 1}
    if bad:
        details = ", ".join(f"{name}={count}" for name, count in bad.items())
        raise ValueError(f"Expected exactly one occurrence of each patch anchor; found {details}.")

    patched = source.replace(CONSTANT_ANCHOR, CONSTANT_PATCH, 1)
    patched = patched.replace(OLD_KNOWN_GUARD, NEW_KNOWN_GUARD, 1)
    patched = patched.replace(OLD_STAIRS, NEW_STAIRS, 1)

    if patched.count("_MINIMAP_REVEAL_ALL") != 3:
        raise ValueError("Patch self-check failed: expected exactly three flag references.")
    if OLD_KNOWN_GUARD in patched or OLD_STAIRS in patched:
        raise ValueError("Patch self-check failed: an original guard remains.")
    patched_body = _snapshot_body(patched)
    if "_secret_hidden.has(tile) or _secret_opening_cover.has(tile)" not in patched_body:
        raise ValueError("Patch self-check failed: secret cells are not excluded from the snapshot.")
    if "not _secret_hidden.has(_stairs_tile)" not in patched_body or "not _secret_opening_cover.has(_stairs_tile)" not in patched_body:
        raise ValueError("Patch self-check failed: secret stair coordinates are not protected.")

    diff = list(difflib.unified_diff(source.splitlines(), patched.splitlines(), lineterm=""))
    changed = [line for line in diff if line.startswith(("+", "-")) and not line.startswith(("+++", "---"))]
    if len(changed) != 10:
        raise ValueError(f"Patch changed an unexpected number of lines: {len(changed)} (expected 10).")
    return patched


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Recovered DungeonFloorView.gd")
    parser.add_argument("destination", type=Path, help="Separate output path; source is never overwritten")
    parser.add_argument("--diff", action="store_true", help="Print unified diff")
    args = parser.parse_args()

    if not args.source.is_file():
        print(f"ERROR: source file does not exist: {args.source}", file=sys.stderr)
        return 2
    if args.source.resolve() == args.destination.resolve():
        print("ERROR: destination must differ from source; original source is protected.", file=sys.stderr)
        return 2

    raw = args.source.read_bytes()
    try:
        original = raw.decode("utf-8-sig")
        patched = patch_source(original)
    except (UnicodeDecodeError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 3

    output = patched.encode("utf-8")
    args.destination.parent.mkdir(parents=True, exist_ok=True)
    args.destination.write_bytes(output)
    print(f"SOURCE_SHA256: {sha256(raw)}")
    print(f"PATCHED_SHA256: {sha256(output)}")
    print(f"PATCHED_SOURCE: {args.destination}")
    print("CHANGES: minimap fog gate bypass; secret-cell and secret-stair exclusions retained.")
    print("UNCHANGED: world fog, enemy visibility, generator, pathfinding, doors, combat, and original source file.")

    if args.diff:
        diff = difflib.unified_diff(
            original.splitlines(), patched.splitlines(),
            fromfile=str(args.source), tofile=str(args.destination), lineterm="",
        )
        print("\n".join(diff))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
