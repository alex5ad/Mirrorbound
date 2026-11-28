# Mirrorbound

A top-down action game built around the Bounce Back: parry enemy shots and send them back at their owners. You are a knight with a sword and a shield; reflected shots can bounce once off a wall, and a perfect parry hits harder. Landing one at one hit point gives you a life back.

Godot 4.7, Compatibility renderer, 1152x648. It exports to Web as a plain HTML folder.

## Running it

Open the project in Godot 4.7 and press F5. The starting scene is `scenes/MainMenu.tscn`. Running `DungeonFloor.tscn` on its own starts at floor 1.

For a web build, export to Web into an empty folder and zip the contents with `index.html` at the root. The single-thread export does not need SharedArrayBuffer.

## Controls

| Key | Action |
| --- | --- |
| WASD | Move |
| Mouse | Aim reflected shots and the sword; it does not attack |
| J | Swing the sword toward the cursor |
| K | Raise the shield. Reflected shots travel toward the cursor. |
| Space | Dodge jump, briefly invulnerable |
| R | Retry the floor after dying |
| Esc | Pause |
| X | Show or hide the king's tips |

Mouse aiming is unchanged by default. An optional aim assist is off until you enable it on the title screen or in the pause card; when on, it acquires an enemy near the cursor, makes sword swings target it with a small reach bonus, and sends reflected shots straight at it.

## The run

Enter the castle, descend through 50 basement floors in five chapters, then climb back to the throne room. Each chapter ends with a boss. Every floor has its own deterministic room layout: twelve obstacle archetypes are mirrored and offset per floor, and a path check keeps at least one route from the spawn to the exit. Enemies pursue you instead of wandering, fire sooner as chapters progress, and close the distance faster when they are far away. From chapter two on, bosses summon helpers during their second phase. At floor 50 there is a chest and a potion; the potion changes what happens when you return to the mirror.

Progress is saved at the start of each floor and after clearing a room. Coins carry over between runs and buy shields, armour and charms in the shop. Shields set the parry timing; newer armour and charms trade parry length, movement speed, recovery after a miss and coin gain. One charm can be worn at a time, and the shop shows the resulting stats. The shop fits inside one screen and its three catalogs scroll independently. The save file is `user://forbidden_redemption.save`; the old name was kept so existing saves still load.

The opening follows a knight whose betrothed was taken by the castle's mirror. The ending follows what he does when he finally has the chance to answer for it. The king's ghost follows you in the dungeon and comments on what happens; X turns the tips off.

Story details and the full floor list are in [docs/STORY_AND_GDD.md](docs/STORY_AND_GDD.md).

## Mirror Trials

The main menu has a separate MIRROR TRIALS section with 25 levels. It does not change the campaign floors or its 50-floor map. Each trial starts from a fresh run seed, so the room layout is reshuffled every time you begin; a retry of the same level keeps that layout. The banners name the room pattern and the difficulty tier: Apprentice (1-5), Adept (6-10), Veteran (11-15), Nightmare (16-20) and Mirrorfall (21-25).

Waves grow from 6 enemies in trial 1 to 18 in trial 25. Ghosts and spirits are joined by skeleton archers at trial 5 and phantom knights at trial 10. Movement speed, attack rate, telegraph length and projectile speed all increase with the trial number. Every fifth level adds elite enemies with extra health and a larger silhouette; trial 25 ends the run and returns to the menu. Coins, equipment, aim assist and tips are shared with the campaign, but the trial checkpoint, best level and run seed live in their own block in the same save file.

## Music

The game uses fifteen verified CC0 tracks from OpenGameArt. Each of the five chapters has its own exploration theme for its nine ordinary floors. Boss floors 10, 20, 30 and 40 switch to four different boss themes; floor 50 uses a separate final-boss theme. Defeating a boss plays a short victory sting. The menu, mirror room and Mirror Trials have their own themes. Sources, authors, license quotes and hashes are in `assets/audio/music/SOURCE.txt`, with the per-track list in [CREDITS.md](CREDITS.md).

## Screenshots

Batch 14 was captured from the visual smoke runner at 1152x648 with `--step=5`. The PNGs are kept in `docs/screenshots/batch14/`.

| Title screen | Royal shop | Castle gates |
| --- | --- | --- |
| ![Title screen](docs/screenshots/batch14/00_menu.png) | ![Royal shop](docs/screenshots/batch14/00b_shop.png) | ![Castle gates](docs/screenshots/batch14/01_intro.png) |

| The mirror | Castle map | Floor 1 |
| --- | --- | --- |
| ![The mirror](docs/screenshots/batch14/03_mirror_king.png) | ![Castle map](docs/screenshots/batch14/04_map.png) | ![Floor 1](docs/screenshots/batch14/05_floor_1.png) |

| Pause card | Boss 1 | Spirits |
| --- | --- | --- |
| ![Pause card](docs/screenshots/batch14/05d_pause.png) | ![Boss 1](docs/screenshots/batch14/06_boss1.png) | ![Spirits](docs/screenshots/batch14/07_spirits.png) |

| Boss 2 | Phantom knights | Boss 4 |
| --- | --- | --- |
| ![Boss 2](docs/screenshots/batch14/08_boss2.png) | ![Phantom knights](docs/screenshots/batch14/09_phantoms.png) | ![Boss 4](docs/screenshots/batch14/10_boss4.png) |

| Boss 5 | Bounce-back map | Throne room |
| --- | --- | --- |
| ![Boss 5](docs/screenshots/batch14/11_boss5.png) | ![Bounce-back map](docs/screenshots/batch14/12_bounce_back.png) | ![Throne room](docs/screenshots/batch14/13_throne.png) |

| Book of Darkness | Ending | |
| --- | --- | --- |
| ![Book of Darkness](docs/screenshots/batch14/13b_book.png) | ![Ending](docs/screenshots/batch14/14_end.png) | |

## Tests

```bash
godot --headless --path . res://tests/MechanicsTest.tscn
godot --headless --path . res://tests/SmokeTest.tscn
```

The first checks the parry rules, floor progression, save migration, aim assist, boss abilities, the ghost guide, the Mirror Trials layouts and save block, and the music map with its per-floor track selection. The second plays through the whole campaign and ends with `SMOKE OK`. `SmokeTest` accepts `--step=5` for a short run, or `--extra` to traverse all 25 Mirror Trials and end with `SMOKE OK (extra)`.

## Assets and license

The code and most assets are CC0 1.0 Universal. The main menu layers verified CC0 parchment, hand-painted stone and wood textures, and its choices are drawn as pen strokes on that paper; their source URLs, authors, license quotes and hashes are in `assets/textures/menu/SOURCE.txt`. The combat and interface sounds are CC0 foley from "Fantasy Sound Effects (Tinysized SFX)" by Vehicle; the source URLs, per-file hashes and license text are in `assets/audio/sfx/SOURCE.txt`. The title, mirror-room, Mirror Trials and campaign music are fifteen verified CC0 tracks credited in `assets/audio/music/SOURCE.txt`. See [CREDITS.md](CREDITS.md) and [docs/ASSET_INVENTORY.md](docs/ASSET_INVENTORY.md) for the full inventory. The bundled MedievalSharp font is under the SIL Open Font License 1.1, in `assets/fonts/`.
