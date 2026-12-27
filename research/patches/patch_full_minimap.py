#!/usr/bin/env python3
"""Create an isolated minimap-only patch for the fresh No Name Below source.

The original source is never overwritten. The patch removes only the fog gate
from the minimap snapshot, preserves secret-room interiors, masks secret-room
perimeter walls while keeping cracked entrance seals visible, and optionally
removes the tutorial-floor minimap suppression.
"""
from __future__ import annotations

import argparse
import difflib
import hashlib
from pathlib import Path
import re
import sys

SNAPSHOT = "func get_minimap_snapshot() -> Dictionary:\n"
FOG_GUARD = "\t\t\tif x >= row_width or (x < fog_width and bool(fog_row[x])):\n\t\t\t\tcontinue\n"
FOG_GUARD_PATCHED = "\t\t\tif x >= row_width or (_opening_floor and x < fog_width and bool(fog_row[x])):\n\t\t\t\tcontinue\n"
SECRET_GUARD = "\t\t\tif sealed and (_secret_hidden.has(tile) or _secret_opening_cover.has(tile)):\n\t\t\t\tcontinue\n"
SECRET_GUARD_PATCHED = "\t\t\tif sealed and (_secret_hidden.has(tile) or _secret_opening_cover.has(tile) or secret_boundary.has(tile)):\n\t\t\t\tcontinue\n"
STAIRS_GUARD = "\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO and _architecture_known(_stairs_tile)\n"
STAIRS_GUARD_PATCHED = (
    "\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO and (_architecture_known(_stairs_tile) if _opening_floor else (_stairs_tile.y >= 0 and _stairs_tile.y < height and _stairs_tile.x >= 0 and _stairs_tile.x < (_tiles[_stairs_tile.y] as Array).size() and not _secret_hidden.has(_stairs_tile) and not _secret_opening_cover.has(_stairs_tile) and not secret_boundary.has(_stairs_tile)))\n"
)
SEALED_LINE = "\tvar sealed: bool = not _secret_hidden.is_empty() or not _secret_opening_cover.is_empty()\n"
SEALED_LINE_PATCHED = SEALED_LINE + "\tvar secret_boundary: Dictionary = _minimap_secret_boundary()\n"
SUPPRESSED_RE = re.compile(r'(?m)^\t\t"suppressed": _opening_floor,[ \t]*$')

SECRET_BOUNDARY_HELPER = '''func _minimap_secret_boundary() -> Dictionary:
\tvar hidden_boundary: Dictionary = {}
\tif _secret_hidden.is_empty():
\t\treturn hidden_boundary
\tvar secret_seals: Dictionary = {}
\tvar directions: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
\tfor entry: Variant in _cracked_walls:
\t\tif not entry is Array or (entry as Array).size() < 2:
\t\t\tcontinue
\t\tvar pair: Array = entry as Array
\t\tvar seal: Vector2i = Vector2i(int(pair[0]), int(pair[1]))
\t\tfor direction: Vector2i in directions:
\t\t\tif _secret_hidden.has(seal + direction):
\t\t\t\tsecret_seals[seal] = true
\t\t\t\tbreak
\tfor secret_tile: Vector2i in _secret_hidden:
\t\tfor direction: Vector2i in directions:
\t\t\tvar boundary: Vector2i = secret_tile + direction
\t\t\tif boundary.y < 0 or boundary.y >= _tiles.size():
\t\t\t\tcontinue
\t\t\tif boundary.x < 0 or boundary.x >= (_tiles[boundary.y] as Array).size():
\t\t\t\tcontinue
\t\t\tif secret_seals.has(boundary):
\t\t\t\tcontinue
\t\t\tif _is_wall_at(boundary.x, boundary.y):
\t\t\t\thidden_boundary[boundary] = true
\treturn hidden_boundary


'''


def _snapshot_body(source: str) -> str:
    if source.count(SNAPSHOT) != 1:
        raise ValueError("Expected exactly one get_minimap_snapshot() function.")
    start = source.index(SNAPSHOT)
    next_func = source.find("\nfunc ", start + len(SNAPSHOT))
    return source[start:] if next_func < 0 else source[start:next_func]


def _replace_in_snapshot(source: str, old: str, new: str) -> str:
    start = source.index(SNAPSHOT)
    next_func = source.find("\nfunc ", start + len(SNAPSHOT))
    end = len(source) if next_func < 0 else next_func
    body = source[start:end]
    if body.count(old) != 1:
        raise ValueError("Snapshot-local replacement anchor is missing or ambiguous.")
    body = body.replace(old, new, 1)
    return source[:start] + body + source[end:]


def _replace_tutorial_suppression_in_snapshot(source: str) -> str:
    start = source.index(SNAPSHOT)
    next_func = source.find("\nfunc ", start + len(SNAPSHOT))
    end = len(source) if next_func < 0 else next_func
    body = source[start:end]
    body, count = SUPPRESSED_RE.subn('\t\t"suppressed": false,', body, count=1)
    if count != 1:
        raise ValueError("Tutorial suppression replacement failed.")
    return source[:start] + body + source[end:]


def patch_source(source: str, include_opening_tutorial: bool = False) -> str:
    if "func _minimap_secret_boundary() -> Dictionary:" in source:
        raise ValueError("Source already contains the patch; refusing to patch twice.")
    required = (
        "var _secret_hidden: Dictionary = {}",
        "var _secret_opening_cover: Dictionary = {}",
        "var _cracked_walls: Array = []",
        "func _is_wall_at(x: int, y: int) -> bool:",
        "func _is_render_wall_at(x: int, y: int) -> bool:",
        "return _is_wall_at(x, y) or _secret_hidden.has(Vector2i(x, y)) or _secret_opening_cover.has(Vector2i(x, y))",
        "_secret_hidden = _SecretConcealment.derive(_tiles, _meta_v as Dictionary, _hero_tile)",
    )
    missing = [item for item in required if item not in source]
    if missing:
        raise ValueError("Fresh-source safety preconditions missing: " + "; ".join(missing))

    body = _snapshot_body(source)
    anchors = {
        "fog filter": body.count(FOG_GUARD),
        "secret-cell guard": body.count(SECRET_GUARD),
        "stairs guard": body.count(STAIRS_GUARD),
        "secret-boundary insertion": body.count(SEALED_LINE),
    }
    bad = {name: count for name, count in anchors.items() if count != 1}
    if bad:
        raise ValueError("Expected exactly one fresh-source anchor each: " + ", ".join(f"{k}={v}" for k, v in bad.items()))
    if include_opening_tutorial and len(SUPPRESSED_RE.findall(body)) != 1:
        raise ValueError("Tutorial suppression anchor is missing or ambiguous.")

    patched = source.replace(SNAPSHOT, SECRET_BOUNDARY_HELPER + SNAPSHOT, 1)
    patched = _replace_in_snapshot(patched, FOG_GUARD, FOG_GUARD_PATCHED)
    patched = _replace_in_snapshot(patched, SECRET_GUARD, SECRET_GUARD_PATCHED)
    patched = _replace_in_snapshot(patched, STAIRS_GUARD, STAIRS_GUARD_PATCHED)
    patched = _replace_in_snapshot(patched, SEALED_LINE, SEALED_LINE_PATCHED)
    if include_opening_tutorial:
        patched = _replace_tutorial_suppression_in_snapshot(patched)

    pbody = _snapshot_body(patched)
    required_patched = (
        "if x >= row_width or (_opening_floor and x < fog_width and bool(fog_row[x])):",
        "var secret_boundary: Dictionary = _minimap_secret_boundary()",
        "secret_boundary.has(tile)",
        "not _secret_hidden.has(_stairs_tile)",
        "not _secret_opening_cover.has(_stairs_tile)",
        "not secret_boundary.has(_stairs_tile)",
        '"suppressed": false,' if include_opening_tutorial else '"suppressed": _opening_floor,',
    )
    absent = [item for item in required_patched if item not in pbody]
    if absent:
        raise ValueError("Patch self-check failed: " + "; ".join(absent))
    if "_opening_floor and x < fog_width and bool(fog_row[x])" not in pbody:
        raise ValueError("Patch self-check failed: tutorial-floor fog behavior is not preserved.")
    if "_architecture_known(_stairs_tile) if _opening_floor else (" not in pbody:
        raise ValueError("Patch self-check failed: tutorial-floor stairs behavior is not preserved.")
    if "cells[offset + 2] = 255" not in pbody:
        raise ValueError("Patch self-check failed: current-sight channel was unexpectedly changed.")
    if "cells[offset + 3] = 255" not in pbody:
        raise ValueError("Patch self-check failed: known-geometry alpha was unexpectedly changed.")
    if patched.count("func _minimap_secret_boundary() -> Dictionary:") != 1:
        raise ValueError("Patch self-check failed: secret-boundary helper count is not one.")
    return patched


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--diff", action="store_true")
    parser.add_argument("--include-opening-tutorial", action="store_true")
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
        patched = patch_source(original, args.include_opening_tutorial)
    except (UnicodeDecodeError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 3
    output = patched.encode("utf-8")
    args.destination.parent.mkdir(parents=True, exist_ok=True)
    args.destination.write_bytes(output)
    print(f"SOURCE_SHA256: {sha256(raw)}")
    print(f"PATCHED_SHA256: {sha256(output)}")
    print(f"PATCHED_SOURCE: {args.destination}")
    print("CHANGES: minimap-only fog bypass; secret interiors and perimeter walls concealed; secret entrance seals remain walls; normal stairs visible.")
    print("UNCHANGED: world fog, live visibility, enemy/chest markers, dungeon generation, pathfinding, movement, doors, combat, and original source.")
    print(f"OPENING_TUTORIAL_MINIMAP: {'enabled' if args.include_opening_tutorial else 'preserved as original'}")
    if args.diff:
        diff = difflib.unified_diff(original.splitlines(), patched.splitlines(), fromfile=str(args.source), tofile=str(args.destination), lineterm="")
        print("\n".join(diff))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
