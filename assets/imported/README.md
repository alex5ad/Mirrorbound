# Imported itch.io assets (staged, not integrated)

Each folder holds a source archive plus `SOURCE.txt` and license information. PVFX Foundry's
archive was filtered down to the files its publisher dedicated under CC0; see its `SOURCE.txt`.
Nothing here is referenced by `project.godot`, any scene, or any script. See
`docs/ASSET_INVENTORY.md` for the full categorized inventory, the CC0 license audit, and
candidates that were checked but deliberately not bundled.

| Folder | Pack | License status |
|---|---|---|
| `pvfx-foundry/` | PVFX Foundry v1.2 (nerijs) | CC0 1.0 for the shipped sprite sheets/metadata — `LICENSE.txt` |

Two initially staged packs were removed because their terms forbid the redistribution that
CC0 grants: Pixel Crawler Free (Anokolisa) and Tiny Swords (Pixel Frog). CC0 source packs
already in `resources/` cover dungeon tiles, characters and weapons.

To actually use PVFX Foundry, extract only the effects you need into
`assets/sprites/pvfx-foundry/` and wire them into the relevant scene or UI code. Keep the
archive and its source/license files here for attribution.
