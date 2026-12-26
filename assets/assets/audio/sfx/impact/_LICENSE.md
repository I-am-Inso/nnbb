# Combat Impact SFX — License + Attribution

All files in this directory are sourced from the **Sonniss GDC 2026 Bundle**
(`D:/sonniss_2026/`). Per `License - GDC Game Audio.pdf` shipped in the
bundle root: **fully royalty-free for commercial use, no attribution
required, may not be re-sold raw**. Authoring credit table below is
informational only — the project's published binaries do not need it.

**S1.2 update (2026-05-04)**: replaced the original 17 hand-picked WAVs with
automated selection + onset-aligned trim + −3 dBFS normalize via the
`tools/auto_select_combat_sfx.py` + `tools/trim_and_fade_combat_sfx.py`
pipeline. Source compilation files are isolated to a single transient via
onset detection; small-variant cap = 600 ms, crit-variant cap = 1200 ms,
ui_click cap = 400 ms. Total committed audio dropped from 41.59 MB to
~5.09 MB. Audit page: `docs/vfx_qa/sfx_audit_s1_2.html`.

| Filename | Source vendor folder | Source file (truncated) | Trimmed / score |
|---|---|---|---|
| `mus_finale_chamber.ogg` | (user upload) | `mus_finale_chamber.wav` | 174120 ms / 999 |
| `finale_music_died.wav` | (user upload) | `592f58a2c3b9_music_boss_intro_stinger (1).wav` | 0 ms / 999 |
| `finale_music_coma.wav` | (user upload) | `76a52448ee24_music_boss_intro_stinger (2).wav` | 0 ms / 999 |
| `finale_music_already_below.wav` | (user upload) | `13bb0e029d50_finale_music_already_below.wav` | 0 ms / 999 |
| `finale_music_refusal.wav` | (user upload) | `ea711183a38e_finale_music_refusal.wav` | 0 ms / 999 |

Plus, in `engine/idle-game-engine/assets/audio/ui/`:

| Filename | Source vendor folder | Source file | Notes |
|---|---|---|---|
| `ui_click.wav` | Cinematic Sound Design - Interface & Infographics | `Interface Accept Glassy Snap.wav` | Preserved S0 proof-of-life pick — re-trimmed to 400 ms. |

## Notes on selection (S1.2 pass — automated picker)

* **Selector**: `tools/auto_select_combat_sfx.py` walks per-damage-type vendor
  folders from `docs/design/sonniss_2026_inventory.md`, fingerprints each
  candidate (duration, onset peak, spectral centroid via FFT, ZCR, last-30%
  mean) and scores per (damage_type, variant) with a weighted feature
  function. Filename-prefix bias (e.g. FIRE+6 / WATR-8 for fire) prevents the
  bubbling-WAV-as-fire mismatches the original S1.1 pass shipped with.
* **Trim**: `tools/trim_and_fade_combat_sfx.py` runs argmax(|s|) on the first
  1.0 s to find the transient peak, keeps 30 ms pre-roll, caps to 600 ms
  (small) / 1200 ms (crit) / 400 ms (ui), 60 ms linear fade-out, normalizes
  peak to −3 dBFS.
* **Audit**: `tools/build_sfx_audit_html.py` emits
  `docs/vfx_qa/sfx_audit_s1_2.html` with HTML5 inline audio so the
  reviewer can play each trimmed WAV in browser + see the rejected
  alternatives ranked below the chosen pick.
* **No layering** in S1 — each id is a single isolated transient. Layered
  re-mix (transient + body + tail) is V1.5 polish, not S1 scope.
* **Pitch jitter** (±8% by default per S1 spec) is applied at runtime by
  `AudioManager.play_sfx`, so identical WAVs never play identically twice
  in a row.
* **Weak picks** that the audit HTML flags for human review:
  - `magic_crit` (score 8) — fell back to "Water Deep Submerge Bubble" after
    the magic-themed Kopeikin "Emotion and Magic" candidates were too
    long-tailed for an impact transient. Listenable, but consider swapping
    to a Kopeikin "magic, action gesture, evil presence" file via DAW trim
    in a follow-up.
  - `lightning_small` (score 10) — fell back to "METL Slow Whoosh" because
    the obvious ELEC alternative was already chosen by `lightning_crit` and
    the dedup penalty pushed it to alt-rank. Acceptable as a "lighter"
    crackle; user can swap via the audit HTML.
  - `holy_*` — relies on antique-metal chime proxies; richer church-bell
    samples are 25-40 MB (long tail, unsuitable). Acceptable until S5
    provides a DAW-trimmed proper church bell.

## License chain of custody

* Source: `D:/sonniss_2026/` (~7.5 GB), extracted from the public
  Sonniss GDC 2026 sample bundle distributed at GDC and via Sonniss.com.
* Bundle license: `D:/sonniss_2026/License - GDC Game Audio.pdf`.
* Re-distribution clause: bundle does not allow raw re-sale, but in-game
  use (mixed/processed inside a game build) is unrestricted. This
  project ships these WAVs imported and resolved through `AudioManager`,
  not as standalone re-sellable files.
* Originals (pre-S1.2 selection) are kept locally at
  `engine/idle-game-engine/assets/audio/sfx/impact/_originals/` and are
  gitignored.
