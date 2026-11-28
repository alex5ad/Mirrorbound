# Cleanup candidates

These items are **not removed**. They are things that currently have no gameplay effect, are
only kept for compatibility, or can be simplified. Nothing here blocks the game from running.

## Safe to delete (no code or scene references)

| Item | Why it is a candidate |
|---|---|
| `assets/sprites/0x72/knight_m_*.png` and `knight_f_*.png` | Old knight frames replaced by `assets/sprites/medieval_knights/`; kept as source material |
| `assets/sprites/0x72/necromancer_*.png` | Boss 2 uses the `spirit` look instead |
| `assets/sprites/0x72/ui_heart_half.png` | No code references a half heart |
| `assets/sprites/kenney/tile_0084.png`, `tile_0085.png`, `tile_0108.png`, `tile_0121.png`, `tile_0111.png`, `tile_0112.png` | Old king/ghost/spirit tiles replaced by later CC0 art |
| `assets/textures/medieval/` files other than `stone_tiles.png` | Castle tiles and parchment panels are staged source material only |
| `assets/imported/pvfx-foundry/` | PVFX Foundry is staged; nothing in the game uses it |
| `./.DS_Store`, `assets/.DS_Store`, `assets/sprites/.DS_Store` | macOS metadata, not game files |
| Untracked `assets/audio/*.mp3.import` files | Left untouched because they look like user files; Godot regenerates them |

## Kept for compatibility, not because they matter visually

| Item | Why it is still here | What would be needed |
|---|---|---|
| Valkyrie armour entries and the old `knight_f` look | Cosmetic only; existing tests assert that Valkyrie is cosmetic | Decide whether to keep the variant or update those assertions |
| `armor_classic` / `charm_empty` | Baseline shop entries needed for the stat math and save defaults | Could be implicit, but explicit entries are simpler to audit |

## Source material and documentation (keep unless repository size matters)

| Item | Consideration |
|---|---|
| `resources/*.zip` and `assets/imported/**` archives | Original CC0 packs; useful for provenance and for cutting new frames, but not loaded by the game |
| `assets/textures/menu/source/cc0_large_parchment_1920x1080.png` | Unchanged 12 MB source for the derived 1152x648 menu parchment; `SOURCE.txt` records its hash |
| `TRANSLATIONS.md` | Historical translation log, not used at runtime |
| `docs/ASSET_INVENTORY.md`, `CREDITS.md` | Required for license traceability; not gameplay code |

## Items flagged, not recommended for deletion without a decision

- `icon.svg` is Godot's default icon and a trademark. It can be replaced with an original icon.
- The four `assets/audio/*.mp3` files have no author metadata in the repo. They are no longer
  referenced: the game now uses the documented CC0 tracks in `assets/audio/music/`. They can be
  deleted after you confirm the old loops are not personal work you want to keep.
- `layout_signature()` and `layout_is_passable()` in `DungeonFloor.gd` exist mainly for tests.
  They are cheap and make the "unique room" guarantee verifiable, so they are not dead weight.

No change was made from this list. It is a review checklist only.
