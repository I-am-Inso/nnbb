#!/usr/bin/env python3
"""Build a minimal Godot 4.5 syntax probe for the patched minimap code."""
from __future__ import annotations

import argparse
from pathlib import Path
import sys


def extract_function(source: str, name: str) -> str:
    marker = f"func {name}("
    if source.count(marker) != 1:
        raise ValueError(f"Expected exactly one {name}() function.")
    start = source.index(marker)
    next_func = source.find("\nfunc ", start + len(marker))
    return source[start:] if next_func < 0 else source[start:next_func]


def make_probe(source: str) -> str:
    helper = extract_function(source, "_minimap_secret_boundary")
    snapshot = extract_function(source, "get_minimap_snapshot")

    def require(fragment: str, label: str) -> str:
        if fragment not in snapshot:
            raise ValueError(f"Patched snapshot is missing expected {label} fragment.")
        return fragment

    fog_guard = require("\t\t\tif x >= row_width or (_opening_floor and x < fog_width and bool(fog_row[x])):\n\t\t\t\tcontinue", "tutorial-preserving fog guard")
    secret_guard = require(
        "\t\t\tif sealed and (_secret_hidden.has(tile) or _secret_opening_cover.has(tile) or secret_boundary.has(tile)):\n\t\t\t\tcontinue",
        "secret-cell guard",
    )
    stairs_start = snapshot.find("\tvar stairs_known: bool =")
    if stairs_start < 0:
        raise ValueError("Patched snapshot is missing the stairs guard.")
    stairs_end = snapshot.find("\n\treturn {", stairs_start)
    if stairs_end < 0:
        raise ValueError("Could not find end of stairs guard.")
    stairs_block = snapshot[stairs_start:stairs_end]
    if "not _secret_hidden.has(_stairs_tile)" not in stairs_block or "not secret_boundary.has(_stairs_tile)" not in stairs_block:
        raise ValueError("Stairs guard does not preserve secret-room exclusions.")
    if "_architecture_known(_stairs_tile) if _opening_floor else (" not in stairs_block:
        raise ValueError("Stairs guard does not preserve tutorial-floor behavior.")

    header = '''extends SceneTree

var _secret_hidden: Dictionary = {}
var _secret_opening_cover: Dictionary = {}
var _cracked_walls: Array = []
var _tiles: Array = [["wall", "wall"], ["wall", "wall"]]
var _stairs_tile: Vector2i = Vector2i.ZERO
var _opening_floor: bool = false
var fog_row: Array = []
var fog_width: int = 0

func _architecture_known(tile: Vector2i) -> bool:
\treturn false

func _is_wall_at(x: int, y: int) -> bool:
\tif y < 0 or y >= _tiles.size():
\t\treturn true
\tvar row: Array = _tiles[y]
\tif x < 0 or x >= row.size():
\t\treturn true
\treturn str(row[x]) == "wall"

'''
    probe = '''func _validate_minimap_patch_fragments() -> void:
\tvar height: int = _tiles.size()
\tvar width: int = (_tiles[0] as Array).size() if height > 0 else 0
\tvar sealed: bool = not _secret_hidden.is_empty() or not _secret_opening_cover.is_empty()
\tvar secret_boundary: Dictionary = _minimap_secret_boundary()
\tvar row_width: int = width
\tvar cells: PackedByteArray = PackedByteArray()
\tfor y: int in range(height):
\t\tfor x: int in range(width):
'''
    probe += fog_guard + "\n"
    probe += "\t\t\tvar tile: Vector2i = Vector2i(x, y)\n"
    probe += secret_guard + "\n"
    probe += "\t\t\tpass\n"
    probe += stairs_block + "\n"
    probe += '''
func _initialize() -> void:
\t_validate_minimap_patch_fragments()
\tquit()
'''
    return header + helper + probe


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("patched_source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if not args.patched_source.is_file():
        print(f"ERROR: patched source not found: {args.patched_source}", file=sys.stderr)
        return 2
    try:
        source = args.patched_source.read_text(encoding="utf-8-sig")
        probe = make_probe(source)
    except (UnicodeDecodeError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 3
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(probe, encoding="utf-8", newline="\n")
    print(f"GDSCRIPT_SYNTAX_PROBE: {args.output}")
    print(f"GDSCRIPT_SYNTAX_PROBE_BYTES: {args.output.stat().st_size}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
