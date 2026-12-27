from __future__ import annotations

import importlib.util
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).with_name("patch_full_minimap.py")
spec = importlib.util.spec_from_file_location("patch_full_minimap", MODULE_PATH)
patcher = importlib.util.module_from_spec(spec)
assert spec and spec.loader
spec.loader.exec_module(patcher)

FIXTURE = '''var _secret_hidden: Dictionary = {}
var _secret_opening_cover: Dictionary = {}
const _MINIMAP_EXIT_STEPS: int = 3
const _MINIMAP_SKETCH_ALPHA: int = 110

func get_minimap_snapshot() -> Dictionary:
\tfor y: int in range(height):
\t\tfor x: int in range(width):
\t\t\tvar tile: = Vector2i(x, y)
\t\t\tif not _architecture_known(tile):
\t\t\t\tcontinue
\tvar stairs_known: bool = _stairs_tile != Vector2i.ZERO and _architecture_known(_stairs_tile)
\treturn {"stairs": _stairs_tile if stairs_known else Vector2i(-1, -1)}

func _is_render_wall_at(x: int, y: int) -> bool:
\treturn _is_wall_at(x, y) or _secret_hidden.has(Vector2i(x, y)) or _secret_opening_cover.has(Vector2i(x, y))

func _architecture_known(tile: Vector2i) -> bool:
\treturn not _is_fogged(tile.x, tile.y) and not _secret_hidden.has(tile) and not _secret_opening_cover.has(tile)
'''


class PatchTests(unittest.TestCase):
    def test_patch_preserves_secret_exclusions(self):
        patched = patcher.patch_source(FIXTURE)
        self.assertIn("if _secret_hidden.has(tile) or _secret_opening_cover.has(tile):", patched)
        self.assertIn("and not _secret_hidden.has(_stairs_tile)", patched)
        self.assertIn("and not _secret_opening_cover.has(_stairs_tile)", patched)

    def test_patch_only_changes_expected_three_locations(self):
        patched = patcher.patch_source(FIXTURE)
        self.assertEqual(patched.count("_MINIMAP_REVEAL_ALL"), 3)
        self.assertIn("func _architecture_known(tile: Vector2i) -> bool:", patched)
        self.assertIn("return not _is_fogged(tile.x, tile.y)", patched)
        self.assertIn("func _is_render_wall_at(x: int, y: int) -> bool:", patched)

    def test_refuses_double_patch(self):
        patched = patcher.patch_source(FIXTURE)
        with self.assertRaises(ValueError):
            patcher.patch_source(patched)

    def test_refuses_missing_secret_protection(self):
        source = FIXTURE.replace("_secret_hidden.has(Vector2i(x, y)) or _secret_opening_cover.has(Vector2i(x, y))", "false")
        with self.assertRaises(ValueError):
            patcher.patch_source(source)

    def test_refuses_missing_or_ambiguous_anchor(self):
        with self.assertRaises(ValueError):
            patcher.patch_source(FIXTURE.replace("_MINIMAP_EXIT_STEPS", "_OTHER_STEPS"))
        with self.assertRaises(ValueError):
            patcher.patch_source(FIXTURE.replace("const _MINIMAP_EXIT_STEPS: int = 3", "const _MINIMAP_EXIT_STEPS: int = 3\nconst _MINIMAP_EXIT_STEPS: int = 3"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
