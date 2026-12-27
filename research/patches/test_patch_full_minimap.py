from __future__ import annotations

import importlib.util
from pathlib import Path
import unittest

MODULE_PATH = Path(__file__).with_name("patch_full_minimap.py")
spec = importlib.util.spec_from_file_location("patch_full_minimap", MODULE_PATH)
patcher = importlib.util.module_from_spec(spec)
assert spec and spec.loader
spec.loader.exec_module(patcher)

VALIDATOR_PATH = Path(__file__).with_name("validate_gdscript_patch.py")
validator_spec = importlib.util.spec_from_file_location("validate_gdscript_patch", VALIDATOR_PATH)
validator = importlib.util.module_from_spec(validator_spec)
assert validator_spec and validator_spec.loader
validator_spec.loader.exec_module(validator)

FIXTURE = '''var _secret_hidden: Dictionary = {}
var _secret_opening_cover: Dictionary = {}
var _cracked_walls: Array = []
var _tiles: Array = []

func _is_wall_at(x: int, y: int) -> bool:
\treturn str(_tiles[y][x]) == TILE_WALL

func _is_render_wall_at(x: int, y: int) -> bool:
\treturn _is_wall_at(x, y) or _secret_hidden.has(Vector2i(x, y)) or _secret_opening_cover.has(Vector2i(x, y))

func _architecture_known(tile: Vector2i) -> bool:
\treturn not _is_fogged(tile.x, tile.y) and not _secret_hidden.has(tile) and not _secret_opening_cover.has(tile)

func apply_state() -> void:
\t_secret_hidden = _SecretConcealment.derive(_tiles, _meta_v as Dictionary, _hero_tile)

func get_minimap_snapshot() -> Dictionary:
\tvar height: int = _tiles.size()
\tvar width: int = (_tiles[0] as Array).size() if height > 0 else 0
\tvar sealed: bool = not _secret_hidden.is_empty() or not _secret_opening_cover.is_empty()
\tfor y: int in range(height):
\t\tvar row_width: int = (_tiles[y] as Array).size()
\t\tvar fog_row: Array = _fog[y] if y < _fog.size() else []
\t\tvar fog_width: int = fog_row.size()
\t\tfor x: int in range(width):
\t\t\tif x >= row_width or (x < fog_width and bool(fog_row[x])):
\t\t\t\tcontinue
\t\t\tvar tile: = Vector2i(x, y)
\t\t\tif sealed and (_secret_hidden.has(tile) or _secret_opening_cover.has(tile)):
\t\t\t\tcontinue
\t\t\tvar offset: int = 0
\t\t\tcells[offset] = 255
\t\t\tif sight_ready and _fog_classes[y * width + x] == _FOG_CLASS_CURRENT:
\t\t\t\tcells[offset + 2] = 255
\t\t\tcells[offset + 3] = 255
\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO and _architecture_known(_stairs_tile)
\treturn {
\t\t"stairs": _stairs_tile if stairs_known else Vector2i(-1, -1),
\t\t"suppressed": _opening_floor,
\t}

func get_hero_map_position() -> Vector2:
\treturn _hero_visual_origin
'''


class PatchTests(unittest.TestCase):
    def test_patch_removes_only_minimap_fog_gate(self):
        patched = patcher.patch_source(FIXTURE)
        body = patcher._snapshot_body(patched)
        self.assertIn("if x >= row_width or (_opening_floor and x < fog_width and bool(fog_row[x])):", body)
        self.assertNotIn("if x >= row_width or (x < fog_width and bool(fog_row[x])):", body)
        self.assertIn("if sight_ready and _fog_classes[y * width + x] == _FOG_CLASS_CURRENT:", body)
        self.assertIn("cells[offset + 2] = 255", body)
        self.assertIn("cells[offset + 3] = 255", body)
        self.assertIn("return not _is_fogged(tile.x, tile.y)", patched)

    def test_secret_interior_and_boundary_are_protected(self):
        patched = patcher.patch_source(FIXTURE)
        body = patcher._snapshot_body(patched)
        self.assertIn("var secret_boundary: Dictionary = _minimap_secret_boundary()", body)
        self.assertIn("secret_boundary.has(tile)", body)
        helper = patched[patched.index("func _minimap_secret_boundary") : patched.index("func get_minimap_snapshot")]
        self.assertIn("_secret_hidden.has(seal + direction)", helper)
        self.assertIn("secret_seals.has(boundary)", helper)
        self.assertIn("if _is_wall_at(boundary.x, boundary.y):", helper)
        self.assertIn("_secret_hidden.has(tile) or _secret_opening_cover.has(tile)", patched)

    def test_secret_entrance_seal_is_not_added_to_boundary_mask(self):
        patched = patcher.patch_source(FIXTURE)
        helper = patched[patched.index("func _minimap_secret_boundary") : patched.index("func get_minimap_snapshot")]
        self.assertLess(helper.index("if secret_seals.has(boundary):"), helper.index("if _is_wall_at(boundary.x, boundary.y):"))

    def test_stairs_visible_without_revealing_secret_stairs(self):
        body = patcher._snapshot_body(patcher.patch_source(FIXTURE))
        self.assertIn("not _secret_hidden.has(_stairs_tile)", body)
        self.assertIn("not _secret_opening_cover.has(_stairs_tile)", body)
        self.assertIn("not secret_boundary.has(_stairs_tile)", body)
        self.assertIn("_architecture_known(_stairs_tile) if _opening_floor else (", body)

    def test_tutorial_suppression_is_preserved_by_default(self):
        body = patcher._snapshot_body(patcher.patch_source(FIXTURE))
        self.assertIn('"suppressed": _opening_floor', body)
        self.assertIn("_opening_floor and x < fog_width", body)

    def test_optional_tutorial_enable(self):
        patched = patcher.patch_source(FIXTURE, include_opening_tutorial=True)
        body = patcher._snapshot_body(patched)
        self.assertIn('"suppressed": false', body)
        without_helper = patched.replace(patcher.SECRET_BOUNDARY_HELPER, "", 1)
        start = FIXTURE.index(patcher.SNAPSHOT)
        next_func = FIXTURE.find("\nfunc ", start + len(patcher.SNAPSHOT))
        end = len(FIXTURE) if next_func < 0 else next_func
        pstart = without_helper.index(patcher.SNAPSHOT)
        pnext = without_helper.find("\nfunc ", pstart + len(patcher.SNAPSHOT))
        pend = len(without_helper) if pnext < 0 else pnext
        self.assertEqual(FIXTURE[:start], without_helper[:pstart])
        self.assertEqual(FIXTURE[end:], without_helper[pend:])

    def test_changes_are_confined_to_snapshot_and_new_secret_mask_helper(self):
        patched = patcher.patch_source(FIXTURE)
        without_helper = patched.replace(patcher.SECRET_BOUNDARY_HELPER, "", 1)
        start = FIXTURE.index(patcher.SNAPSHOT)
        next_func = FIXTURE.find("\nfunc ", start + len(patcher.SNAPSHOT))
        end = len(FIXTURE) if next_func < 0 else next_func
        pstart = without_helper.index(patcher.SNAPSHOT)
        pnext = without_helper.find("\nfunc ", pstart + len(patcher.SNAPSHOT))
        pend = len(without_helper) if pnext < 0 else pnext
        self.assertEqual(FIXTURE[:start], without_helper[:pstart])
        self.assertEqual(FIXTURE[end:], without_helper[pend:])
        self.assertIn("func _architecture_known(tile: Vector2i) -> bool:", without_helper)
        self.assertIn("return not _is_fogged(tile.x, tile.y)", without_helper)

    def test_builds_godot_syntax_probe(self):
        patched = patcher.patch_source(FIXTURE)
        probe = validator.make_probe(patched)
        self.assertIn("func _minimap_secret_boundary() -> Dictionary:", probe)
        self.assertIn("if x >= row_width or (_opening_floor and x < fog_width and bool(fog_row[x])):", probe)
        self.assertIn("secret_boundary.has(tile)", probe)
        self.assertIn("not secret_boundary.has(_stairs_tile)", probe)

    def test_refuses_double_patch(self):
        patched = patcher.patch_source(FIXTURE)
        with self.assertRaises(ValueError):
            patcher.patch_source(patched)

    def test_refuses_missing_secret_protection(self):
        source = FIXTURE.replace("_secret_hidden.has(Vector2i(x, y)) or _secret_opening_cover.has(Vector2i(x, y))", "false")
        with self.assertRaises(ValueError):
            patcher.patch_source(source)

    def test_refuses_missing_or_ambiguous_fresh_anchors(self):
        with self.assertRaises(ValueError):
            patcher.patch_source(FIXTURE.replace(patcher.FOG_GUARD, patcher.FOG_GUARD.replace("bool(fog_row[x])", "false")))
        duplicated = FIXTURE.replace(patcher.FOG_GUARD, patcher.FOG_GUARD + patcher.FOG_GUARD)
        with self.assertRaises(ValueError):
            patcher.patch_source(duplicated)


if __name__ == "__main__":
    unittest.main(verbosity=2)
