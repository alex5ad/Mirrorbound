# Story and Game Design: Mirrorbound

**Core idea:** Bounce Back
**Genre:** 2D top-down parry action / narrative dungeon crawler

## 1. Synopsis

The old king dug beneath his palace for a lost royal treasure and opened the Book of
Darkness. The mirror on the ground floor took his kingdom's people first: villagers,
guards and knights became ghosts, spirits, skeletons and phantom knights. The king died,
and his soul was trapped in the glass.

Mara, the woman a village knight was to marry, was the mirror's first price. He comes to
the gates with her brass bell to beg, is turned away, and makes a wish instead: every
room of the castle will answer for what it swallowed. He descends through the 50 basement
chambers, turns the shadows' own attacks against them, and reaches the treasure.

The potion in the royal chest can give eternal youth. The knight gives it to the king so
he will live long enough to answer for what he did. At the throne, the knight has the
chance to take the life he came for. The king takes the Crown from his own head, the
Cursed Book is sealed, and the stolen people return. Among them is Mara, still holding
the bell. He came to break a crown; he stays to keep the gates.

## 2. Visual direction

- Medieval stone and wood: gates, mirror room, arena floors, throne room.
- CC0 engraving of a castle landscape behind the map; the 50 chamber doors are drawn
  inside that illustration, with wider doors for the five bosses.
- Warm torchlight, worn gold and parchment text. `COL_EMBER` and `COL_STEEL` name the
  amber and pale-steel highlights used by the HUD, projectiles and scenery.
- Pixel-art characters from CC0 packs; stone textures tiled by `common/MedievalScenery.gd`.

## 3. Controls

| Input | Action |
| --- | --- |
| WASD | Move |
| Mouse | Aim reflected shots and the sword; it never attacks |
| J | Swing the sword toward the cursor |
| K | Raise the shield just before a shot lands; reflected shots fly toward the cursor |
| Space | Dodge jump, briefly invulnerable |
| R | Retry after death |
| Esc | Pause |
| X | Show or hide the king's tips |

Keyboard combat keeps the mouse for aiming only. `project.godot` maps J to `attack` and
K to `shield`; the right-click context-menu suppression was removed.

Aim assist is a saved setting, off by default, toggled from the title screen or pause card.
When on, the player acquires the nearest live enemy whose position is near the cursor and
in the forward half-plane; a wide cone and a generous cursor radius keep that enemy
acquired even when the mouse is clearly off target. The acquired enemy becomes the sword
target (with a small reach bonus over a normal swing) and the reflected shot flies straight
at it, then steers toward it until the shot uses its one wall bounce. Saves made with the
old negative floor numbers are converted to the positive numbering on load.

## 4. Scene flow

### Act I - The gates and the mirror (floor 0)

1. `IntroGates.tscn`: the knight kneels outside the ruined gates with Mara's brass bell.
   Five narration beats build the revenge wish. Click or Enter opens the gates; a warm
   beam rises and the camera zooms into the palace.
2. `MirrorRoom.tscn`: the king's spirit appears in the broken mirror. The player enters a
   name, learns J / K / Space, and the trapdoor to floor 1 opens.

### Act II - The descent (floors 1 to 50)

3. `CastleMap.tscn`: a scrollable side-view castle. A CC0 illustration fills the screen;
   a lit keep holds three upper-room doors and 50 basement doors in sequence. The knight
   icon travels from one door to the next, never to a random house. Boss doors at 10,
   20, 30, 40 and 50 are wider and barred in red.
4. `DungeonFloor.tscn`: combat arenas. `floor_step` allows jumping several floors in one
   fight so all five chapters fit into a short session. Each floor uses a deterministic
   layout: twelve obstacle archetypes (open crypt, gateways, checker vault, fortified
   corners, catwalk, spiral keep, pincer, broken bridge, column hall, crossbow, labyrinth,
   throne approach) are mirrored and offset from a floor-specific seed. A grid search
   removes obstacles until a path from spawn to exit remains, and the on-screen floor
   banner names the room. Boss floors use five larger, fixed patterns.
5. Enemies actively close the distance instead of wandering. Movement speed and fire rate
   rise with chapter progress, telegraphs are shorter but still readable, and distant
   targets are pursued 25% faster. Archers keep their distance; bosses speed up in each phase.

| Floors | Zone | Enemies | Boss |
| --- | --- | --- | --- |
| 1 .. 9 | Ghost Crypt | Ghosts | Great Crypt Spirit (10) |
| 11 .. 19 | Spirit Catacombs | Spirits | Eyeless Oracle (20) |
| 21 .. 29 | Skeleton Ossuary | Skeleton archers | Bone Commander (30) |
| 31 .. 39 | Corrupted Barracks | Phantom knights | Fallen Royal Guard (40) |
| 41 .. 49 | Book Abyss | All shadows | Book's Dark Avatar (50) |

### Act III - The treasure and Bounce Back (50 to 0)

At 50 the royal chest contains gold, the Crown and the Potion of Eternal Life. The
knight refuses immortality for himself and carries the potion back to the king so he can
face what the mirror took. On the map he sprints from 50 to 0: the Bounce Back moment. A
perfect parry at 1 HP also gives one heart back during combat.

### Act IV - The throne room (52)

The king wears the Crown for one last moment, then leaves it on the empty throne. The
vortex pulls the darkness into the Cursed Book; the book slams shut and is engraved with
MIRRORBOUND. Ghosts and skeletons become people again and phantom knights regain human
form. Mara steps forward with the brass bell. The king offers the knight a place at the
gates he once begged at; he accepts instead of taking the crown.

### Mirror Trials - separate 25-level section

The menu's MIRROR TRIALS button enters a separate run that never renumbers the campaign
floors. It reuses the arena in `DungeonFloor.tscn` but not the CastleMap, the floor-50
chest, the chapter bosses or the throne ending. A fresh run picks a random `extra_run_seed`;
the seed plus the trial number selects one of five room patterns (shattered crypt, mirror
grid, broken lanes, trial ring, gauntlet) and randomises its mirrored offsets and obstacle
sizes. Every room is checked with the same grid search as the campaign, so spawn and exit
stay connected. Retrying a trial repeats its layout; starting a new run reshuffles all 25.

| Trial | Tier | Enemies | Extra pressure |
| --- | --- | --- | --- |
| 1 .. 5 | Apprentice | 6 .. 8 | Ghosts and spirits; archers join at 5 |
| 6 .. 10 | Adept | 9 .. 11 | Phantom knights join at 10 |
| 11 .. 15 | Veteran | 11 .. 13 | Faster cooldowns and projectiles |
| 16 .. 20 | Nightmare | 14 .. 16 | Shorter telegraphs, denser rooms |
| 21 .. 25 | Mirrorfall | 16 .. 18 | Elites with extra HP every fifth level |

`GameState.extra_difficulty()` multiplies enemy movement, fire rate and projectile speed;
every fifth trial adds elite shadows with more health and a larger silhouette. Trial 25
shows a completion banner and returns to the menu. Coins and equipment are shared with the
campaign, but the trial checkpoint, best level and seed are stored in a separate `extra`
block in the same save file, so campaign Continue is never overwritten.

### Campaign music

`GameState.campaign_track(floor)` maps every dungeon floor to one of the verified CC0 tracks
in `assets/audio/music/`. Five exploration beds cover floors 1-9, 11-19, 21-29, 31-39 and
41-49: an ethereal crypt loop, a spooky abandoned castle, a slow 3/4 castle waltz, an
organ-and-drum dungeon theme for the corrupted barracks, and a sad, powerful orchestral
labyrinth for the Book Abyss. Boss floors 10, 20, 30 and 40 each switch to their own battle
theme, matched to the crypt spirit, oracle, bone commander and fallen royal guard. Floor 50
uses a separate longer fight theme for the Book's Dark Avatar, so the finale does not reuse
an earlier boss track. Clearing any boss plays a short medieval victory sting. The menu and
mirror room keep their own themes. Sources, authors, quotes and hashes are recorded in
`assets/audio/music/SOURCE.txt`.

## 5. Shop and progression

Coins are awarded after every cleared floor and carry between runs. The shop sells:

- **Shields** - set the base parry window, perfect window and recovery after a miss.
- **Armor** - older sets are cosmetic; Duelist's Leathers and Bulwark Plate trade movement
  speed against parry length.
- **Charms** - one at a time. Miser's Coin trades recovery for coin gain; Mirror Shard
  widens PERFECT at the cost of recovery; Swift Feather and Pilgrim's Token trade speed
  against parry length.

`GameState.combat_stats()` combines the equipped shield, armor and charm. The shop shows
the resulting parry, perfect, recovery, speed and coin values. Progress is saved at the
start of each floor and after clearing a room in `user://forbidden_redemption.save`; the
old filename was kept so existing saves load.

## 6. Verification

```bash
godot --headless --path . res://tests/MechanicsTest.tscn
godot --headless --path . res://tests/SmokeTest.tscn
```

`MechanicsTest` covers parry rules, floor progression, save migration, aim assist,
shop trade-offs, save/load and the randomized Mirror Trial layouts and save block.
`SmokeTest` plays through all 50 floors to the ending and prints `SMOKE OK`; with `--extra`
it traverses all 25 trials and prints `SMOKE OK (extra)`.
