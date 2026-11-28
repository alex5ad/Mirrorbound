extends Node
## Autoload global (Project Settings > Autoload, nume: GameState).
## Ține starea poveștii, progresia etajelor (0 -> 1..50 -> 0 -> 51 -> 52),
## tranzițiile între scene, hitstop, screen shake și efectele sonore CC0.
## NOTĂ: nu are class_name (ar intra în conflict cu numele autoload-ului).

signal hp_changed(hp: int, max_hp: int)
signal floor_changed(floor_num: int)
signal coins_changed(total: int)
signal tips_toggled(enabled: bool)
signal aim_assist_toggled(enabled: bool)

# --- Scene -----------------------------------------------------------------
const SCENE_INTRO := "res://scenes/IntroGates.tscn"
const SCENE_MIRROR := "res://scenes/MirrorRoom.tscn"
const SCENE_MAP := "res://scenes/CastleMap.tscn"
const SCENE_DUNGEON := "res://scenes/DungeonFloor.tscn"
const SCENE_THRONE := "res://scenes/ThroneEnding.tscn"
const SCENE_MENU := "res://scenes/MainMenu.tscn"

# --- Muzică ------------------------------------------------------------------
## Verified CC0 music. Sources, authors, quotes and hashes: assets/audio/music/SOURCE.txt.
## The campaign has one exploration bed per chapter, one boss theme per boss,
## a distinct final-boss theme and a short victory sting.
const MUSIC_DIR := "res://assets/audio/music/"
const MUSIC_PATHS := {
	"menu": MUSIC_DIR + "the_bards_tale.mp3",
	"mirror": MUSIC_DIR + "global_resonance.ogg",
	"trial": MUSIC_DIR + "dark_place.ogg",
	"trial_boss": MUSIC_DIR + "cathedral_forest.ogg",
	"chapter_1": MUSIC_DIR + "crypt_whispers.ogg",
	"chapter_2": MUSIC_DIR + "abandoned_castle.ogg",
	"chapter_3": MUSIC_DIR + "death_waltz.ogg",
	"chapter_4": MUSIC_DIR + "heavy_dungeon.ogg",
	"chapter_5": MUSIC_DIR + "great_labyrinth.ogg",
	"boss_1": MUSIC_DIR + "dark_forces.mp3",
	"boss_2": MUSIC_DIR + "battle_rpg_theme.ogg",
	"boss_3": MUSIC_DIR + "heavy_boss_2.ogg",
	"boss_4": MUSIC_DIR + "heavy_boss_1.ogg",
	"final_boss": MUSIC_DIR + "final_bossfight.mp3",
	"victory": MUSIC_DIR + "victory.mp3",
}

# --- Efecte sonore CC0 (WAV, proveniența în assets/audio/sfx/SOURCE.txt) ------
const SFX_DIR := "res://assets/audio/sfx/"
const SFX_PATHS := {
	"swing": SFX_DIR + "swing.wav",
	"parry": SFX_DIR + "parry.wav",
	"perfect": SFX_DIR + "perfect.wav",
	"bounce": SFX_DIR + "bounce.wav",
	"shoot": SFX_DIR + "shoot.wav",
	"hit": SFX_DIR + "hit.wav",
	"hurt": SFX_DIR + "hurt.wav",
	"die": SFX_DIR + "die.wav",
	"heal": SFX_DIR + "heal.wav",
	"gate": SFX_DIR + "gate.wav",
	"magic": SFX_DIR + "magic.wav",
	"slam": SFX_DIR + "slam.wav",
	"blip": SFX_DIR + "ui_tap.wav",
	"coin": SFX_DIR + "coin.wav",
	"buy": SFX_DIR + "buy.wav",
	"scratch": SFX_DIR + "scratch.wav",
}

# --- Palette (stone, wood, parchment and torchlight) -----------------------
const COL_BG := Color("#100c08")
const COL_EMBER := Color("#c57a3a")   # glowing ember / amber torchlight
const COL_GOLD := Color("#d7ae59")      # worn gold
const COL_FLOOR_A := Color("#3b342b")   # stone tile
const COL_FLOOR_B := Color("#463d31")
const COL_WALL := Color("#221b14")
const COL_STEEL := Color("#a9bca8")     # pale moonlit steel
const COL_RED := Color("#9e352c")       # dried blood
const COL_TEXT := Color("#f0e2bd")      # parchment

# Materials used by the procedural scenery.
const COL_STONE := Color("#6a6152")
const COL_STONE_DARK := Color("#2e2a23")
const COL_WOOD := Color("#5b3b22")
const COL_WOOD_DARK := Color("#33210f")
const COL_PARCHMENT := Color("#e6d5ab")
const COL_TORCH := Color("#e59a45")

# --- Straturi de fizică (bitmask, vezi Project Settings > Layer Names) ------
const LAYER_PLAYER := 1        # layer 1
const LAYER_ENEMIES := 2       # layer 2
const LAYER_WALLS := 4         # layer 3
const LAYER_PROJECTILES := 8   # layer 4

# --- Etaje -------------------------------------------------------------------
## Ground 0 -> 50 dungeon chambers (1..50) -> back to 0 -> 51 Royal Gallery -> 52 Throne Room.
const GROUND_FLOOR := 0
const DEEPEST_FLOOR := 50
const TOP_FLOOR := 52
const MIN_FLOOR_STEP := 1
const MAX_FLOOR_STEP := 10
## Separate 25-level section: Mirror Trials. It never changes campaign floor numbers.
const EXTRA_LEVEL_COUNT := 25
## Câți inamici apar la începutul fiecărui capitol (înainte de rampa de dificultate).
const ENEMIES_PER_CHAPTER: Array[int] = [1, 2, 2, 2, 3]
## Non-dungeon floors have fixed names, independent of ZONES.
const FLOOR_NAMES := {
	52: "Throne Room",
	51: "Royal Gallery",
	0: "Mirror Hall",
}
## Cele 5 capitole (câte 10 subsoluri): 9 etaje cu inamicii capitolului + boss-ul la final.
const ZONES: Array[Dictionary] = [
	{"name": "Ghost Crypt", "enemies": "Ghosts", "boss": "Great Crypt Spirit", "boss_hp": 10},
	{"name": "Spirit Catacombs", "enemies": "Spirits", "boss": "Eyeless Oracle", "boss_hp": 13},
	{"name": "Skeleton Ossuary", "enemies": "Skeleton Archers", "boss": "Bone Commander", "boss_hp": 16},
	{"name": "Corrupted Barracks", "enemies": "Phantom Knights", "boss": "Fallen Royal Guard", "boss_hp": 20},
	{"name": "Book Abyss", "enemies": "All Shadows", "boss": "Book's Dark Avatar", "boss_hp": 25},
]

# --- Magazin (ecranul de acasă) ---------------------------------------------
## Scuturile „țin mai mult”: fereastra de parry e mai lungă și cooldown-ul la ratare mai scurt.
const SHIELDS: Array[Dictionary] = [
	{"id": "shield_wood", "name": "Wooden Shield", "price": 0, "window": 0.15, "perfect": 0.05,
		"cooldown": 0.5, "color": Color("#b98a3f"), "desc": "Parry 0.15s · cooldown 0.5s"},
	{"id": "shield_iron", "name": "Iron Shield", "price": 120, "window": 0.18, "perfect": 0.055,
		"cooldown": 0.4, "color": Color("#9aa3a0"), "desc": "Parry 0.18s · cooldown 0.4s"},
	{"id": "shield_gold", "name": "Golden Shield", "price": 300, "window": 0.21, "perfect": 0.06,
		"cooldown": 0.32, "color": Color("#d7ae59"), "desc": "Parry 0.21s · cooldown 0.32s · wider PERFECT"},
	{"id": "shield_royal", "name": "King's Shield", "price": 600, "window": 0.25, "perfect": 0.07,
		"cooldown": 0.25, "color": Color("#e8d8a0"), "desc": "Parry 0.25s · cooldown 0.25s · widest PERFECT"},
]
## Armurile schimbă și aspectul, și câteva statistici mici. Cele vechi rămân cosmetice.
const ARMORS: Array[Dictionary] = [
	{"id": "armor_classic", "name": "Classic Armor", "price": 0, "look": "knight", "tint": Color(1, 1, 1),
		"desc": "The armor you arrived in. No trade-offs."},
	{"id": "armor_gold", "name": "Golden Armor", "price": 80, "look": "knight", "tint": Color(1.0, 0.85, 0.35),
		"desc": "Shines like the Royal Treasure. No trade-offs."},
	{"id": "armor_shadow", "name": "Shadow Armor", "price": 80, "look": "knight", "tint": Color(0.62, 0.55, 0.72),
		"desc": "Forged from a defeated shadow. No trade-offs."},
	{"id": "armor_frost", "name": "Frost Armor", "price": 150, "look": "knight", "tint": Color(0.78, 0.86, 0.88),
		"desc": "Cold as the crypt's breath. No trade-offs."},
	{"id": "armor_ember", "name": "Ember Armor", "price": 150, "look": "knight", "tint": Color(1.0, 0.62, 0.28),
		"desc": "Warm as a lit torch. No trade-offs."},
	{"id": "armor_valkyrie", "name": "Valkyrie Armor", "price": 250, "look": "knight_f", "tint": Color(1, 1, 1),
		"desc": "A whole new look, with a red ponytail. No trade-offs."},
	{"id": "armor_duelist", "name": "Duelist's Leathers", "price": 220, "look": "knight", "tint": Color(0.92, 0.72, 0.48),
		"speed_mult": 1.12, "window_add": -0.025,
		"desc": "Move 12% faster, but the shield stays up 0.025s less."},
	{"id": "armor_bulwark", "name": "Bulwark Plate", "price": 280, "look": "knight", "tint": Color(0.72, 0.76, 0.72),
		"speed_mult": 0.88, "window_add": 0.03,
		"desc": "Shield holds 0.03s longer, but you move 12% slower."},
]
## O singură amuletă echipată. Fiecare câștig are un preț.
const CHARMS: Array[Dictionary] = [
	{"id": "charm_empty", "name": "Empty Pouch", "price": 0,
		"desc": "No charm. No bonuses, no penalties."},
	{"id": "charm_greed", "name": "Miser's Coin", "price": 200,
		"coin_mult": 1.25, "cooldown_add": 0.15,
		"desc": "+25% coins, but a missed parry locks the shield 0.15s longer."},
	{"id": "charm_mirror", "name": "Mirror Shard", "price": 260,
		"perfect_add": 0.02, "cooldown_add": 0.1,
		"desc": "Wider PERFECT window (+0.02s), slower recovery after a miss (+0.1s)."},
	{"id": "charm_swift", "name": "Swift Feather", "price": 180,
		"speed_mult": 1.15, "window_add": -0.02,
		"desc": "Move 15% faster, but the shield window shrinks by 0.02s."},
	{"id": "charm_bulwark", "name": "Pilgrim's Token", "price": 320,
		"window_add": 0.03, "speed_mult": 0.9,
		"desc": "Shield holds 0.03s longer, but you move 10% slower."},
]
const DEFAULT_ITEMS: Array[String] = ["shield_wood", "armor_classic", "charm_empty"]
const SAVE_VERSION := 1

## 1 = toate cele 50 de subsoluri pe rând (1, 2, 3 ... 50).
## 5 = „Puțuri Abisale” pentru o sesiune scurtă (1, 5, 10 ... 50).
var floor_step: int = 1

# --- Starea poveștii ---------------------------------------------------------
var player_name: String = "Knight"
var current_floor: int = 0
var target_floor: int = 0
var max_hp: int = 3
var player_hp: int = 3
var mirror_visit: int = 1          # 1 = prima vizită, 2 = întoarcerea cu Poțiunea
var has_potion: bool = false
var has_crown: bool = false
var seen_tips: Array[String] = []   # sfaturile unice ale fantomei deja spuse în această tură

# --- Progres permanent (rămâne între ture) ----------------------------------
var coins: int = 0
var owned_items: Array[String] = ["shield_wood", "armor_classic", "charm_empty"]
var equipped_shield: String = "shield_wood"
var equipped_armor: String = "armor_classic"
var equipped_charm: String = "charm_empty"
var tips_enabled: bool = true
## Optional battle aid: off until the player turns it on in the menu or pause card.
var aim_assist: bool = false

# --- Salvare -------------------------------------------------------------------
## Fișierul de salvare (pe Web: IndexedDB-ul browserului). Testele folosesc alt fișier.
var save_path: String = "user://forbidden_redemption.save"
var run_active: bool = false   # există o tură începută care poate fi continuată
var resume_floor: int = 0      # de unde continuă tura (începutul etajului)

# --- Mirror Trials (25 de niveluri independente) -----------------------------
var extra_mode: bool = false          # true while a trial floor is loaded
var extra_run_active: bool = false    # a trial run can be continued from the menu
var extra_level: int = 1              # 1..EXTRA_LEVEL_COUNT, current trial
var extra_resume_level: int = 1       # saved trial checkpoint
var extra_best: int = 0               # highest cleared trial, 0..EXTRA_LEVEL_COUNT
var extra_run_seed: int = 0           # random per run; keeps retries of one level identical

# --- Statistici (afișate la final) ------------------------------------------
var kills: int = 0
var parries: int = 0
var perfect_parries: int = 0
var bounce_backs: int = 0
var deaths: int = 0
var run_start_msec: int = 0

# --- Intern -------------------------------------------------------------------
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _transitioning := false
var _hitstop_token := 0
var _sfx: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _music_player: AudioStreamPlayer
var _current_music := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_build_fade_layer()
	_build_sfx()
	_build_music()
	run_start_msec = Time.get_ticks_msec()
	load_game()


func _build_music() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player.volume_db = -14.0
	add_child(_music_player)


func play_music(track: String) -> void:
	if track == _current_music or not MUSIC_PATHS.has(track):
		return
	var path: String = MUSIC_PATHS[track]
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("Could not load music: %s" % path)
		return
	var looping := track != "victory"
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = looping
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = looping
	_music_player.stream = stream
	_music_player.play()
	_current_music = track


# =============================================================================
#  Etaje și zone
# =============================================================================
## Old saves used negative depths; convert -1..-50 to the positive numbering.
static func normalize_floor(floor_num: int) -> int:
	return absi(floor_num) if floor_num < 0 else floor_num


func is_dungeon_floor(floor_num: int) -> bool:
	return floor_num > GROUND_FLOOR and floor_num <= DEEPEST_FLOOR


func zone_index(floor_num: int) -> int:
	if not is_dungeon_floor(floor_num):
		return -1
	return clampi(floori((floor_num - 1) / 10.0), 0, ZONES.size() - 1)


func is_boss_floor(floor_num: int) -> bool:
	return is_dungeon_floor(floor_num) and floor_num % 10 == 0


func boss_index(floor_num: int) -> int:
	## 1..5 pentru 10, 20, 30, 40, 50; 0 dacă nu e etaj de boss.
	return zone_index(floor_num) + 1 if is_boss_floor(floor_num) else 0


func next_floor_down(from_floor: int) -> int:
	if from_floor <= GROUND_FLOOR:
		return 1
	if from_floor > DEEPEST_FLOOR:
		return mini(from_floor + 1, TOP_FLOOR)
	var next_depth := (floori(from_floor / float(floor_step)) + 1) * floor_step
	return mini(next_depth, DEEPEST_FLOOR)


func enemy_types_for_floor(floor_num: int) -> Array[int]:
	## 0 Fantomă, 1 Spirit, 2 Schelet Arcaș, 3 Cavaler Fantomă (vezi Enemy.Type).
	var z := zone_index(floor_num)
	var types: Array[int] = []
	if z >= 4:
		types.assign([0, 1, 2, 3])
	else:
		types.append(maxi(z, 0))
	return types


func chapter_number(floor_num: int) -> int:
	## 1..5 (capitolul = zona de 10 subsoluri)
	return zone_index(floor_num) + 1


## Selects the campaign music key for any floor: chapter beds, boss themes,
## a distinct final-boss theme, or the menu theme outside the dungeon.
func campaign_track(floor_num: int) -> String:
	var n := normalize_floor(floor_num)
	if not is_dungeon_floor(n):
		return "menu"
	if n == DEEPEST_FLOOR:
		return "final_boss"
	if is_boss_floor(n):
		return "boss_%d" % boss_index(n)
	return "chapter_%d" % chapter_number(n)


func chapter_floor(floor_num: int) -> int:
	## Al câtelea etaj din capitol: 1..10 (10 = boss).
	if not is_dungeon_floor(floor_num):
		return 1
	return (floor_num - 1) % 10 + 1


func is_chapter_start(floor_num: int) -> bool:
	return is_dungeon_floor(floor_num) and chapter_floor(floor_num) == 1


func enemy_count_for_floor(floor_num: int) -> int:
	## Crește în interiorul capitolului: etajele 1-3 / 4-6 / 7-9.
	if not is_dungeon_floor(floor_num) or floor_num == 1:
		return 1  # primul etaj = tutorial
	var z := zone_index(floor_num)
	var base: int = ENEMIES_PER_CHAPTER[z]
	var ramp := floori((chapter_floor(floor_num) - 1) / 3.0)
	return mini(base + ramp, 5)


func floor_difficulty(floor_num: int) -> float:
	## Multiplicator de ritm pentru inamici: 1.0 la începutul capitolului, ~1.3 la etajul 9.
	if not is_dungeon_floor(floor_num) or is_boss_floor(floor_num):
		return 1.0
	return 1.0 + 0.035 * (chapter_floor(floor_num) - 1)


func floor_short(floor_num: int) -> String:
	if floor_num > GROUND_FLOOR:
		return "FLOOR %d" % floor_num
	return "GROUND FLOOR 0"


func floor_name(floor_num: int) -> String:
	if FLOOR_NAMES.has(floor_num):
		return String(FLOOR_NAMES[floor_num])
	var z := zone_index(floor_num)
	if z < 0:
		return "Castle"
	if is_boss_floor(floor_num):
		return "BOSS: %s" % ZONES[z]["boss"]
	return String(ZONES[z]["name"])


func floor_title(floor_num: int) -> String:
	return "%s  ·  %s" % [floor_short(floor_num), floor_name(floor_num)]


# =============================================================================
#  Mirror Trials — 25 de niveluri separate de poveste
# =============================================================================
func extra_clamp(level: int) -> int:
	return clampi(level, 1, EXTRA_LEVEL_COUNT)


func extra_difficulty_name(level: int) -> String:
	var n := extra_clamp(level)
	if n <= 5:
		return "APPRENTICE"
	if n <= 10:
		return "ADEPT"
	if n <= 15:
		return "VETERAN"
	if n <= 20:
		return "NIGHTMARE"
	return "MIRRORFALL"


func extra_enemy_count(level: int) -> int:
	## 6 shadows in trial 1, up to 18 in trial 25. Campaign counts are unchanged.
	return clampi(6 + floori(extra_clamp(level) / 2.0), 6, 18)


func extra_difficulty(level: int) -> float:
	## Movement, fire rate, telegraphs and projectile speed all use this multiplier.
	return 1.0 + 0.055 * float(extra_clamp(level) - 1)


func extra_enemy_types(level: int) -> Array[int]:
	var n := extra_clamp(level)
	var types: Array[int] = [0, 1]
	if n >= 5:
		types.append(2)
	if n >= 10:
		types.append(3)
	return types


func extra_reward(level: int) -> int:
	var n := extra_clamp(level)
	return 8 + n * 3 + (24 if n % 5 == 0 else 0)


func extra_short(level: int) -> String:
	return "TRIAL %d / %d" % [extra_clamp(level), EXTRA_LEVEL_COUNT]


func extra_title(level: int) -> String:
	return "%s  ·  %s" % [extra_short(level), extra_difficulty_name(level)]


func start_extra_run(from_level: int = 1) -> void:
	## Shared shop/meta stay intact; the campaign run is not touched.
	extra_mode = true
	extra_run_active = true
	extra_level = extra_clamp(from_level)
	extra_resume_level = extra_level
	extra_run_seed = Time.get_ticks_msec() ^ int(randi())
	if extra_run_seed == 0:
		extra_run_seed = 1
	restore_full_hp()
	seen_tips.clear()
	save_game()
	change_scene(SCENE_DUNGEON)


func extra_checkpoint(level: int) -> void:
	## Trial checkpoints live in the extra block; campaign Continue is untouched.
	extra_mode = true
	extra_run_active = true
	extra_level = extra_clamp(level)
	extra_resume_level = extra_level
	save_game()


func continue_extra_run() -> void:
	if not extra_run_active:
		return
	extra_mode = true
	extra_level = extra_clamp(extra_resume_level)
	change_scene(SCENE_DUNGEON)


func retry_extra_run() -> void:
	extra_mode = true
	extra_run_active = true
	extra_level = extra_clamp(extra_level)
	save_game()


func fail_extra_run() -> void:
	## A fatal trial is not offered as Continue; Retry still reloads the same level.
	extra_run_active = false
	save_game()


func complete_extra_level(level: int) -> void:
	extra_level = extra_clamp(level)
	extra_best = maxi(extra_best, extra_level)
	extra_resume_level = extra_clamp(extra_level + 1)
	save_game()


func enter_next_extra_level() -> void:
	extra_mode = true
	extra_level = extra_clamp(extra_resume_level)
	change_scene(SCENE_DUNGEON)


func finish_extra_run() -> void:
	extra_mode = false
	extra_run_active = false
	extra_level = 1
	extra_resume_level = 1
	extra_best = EXTRA_LEVEL_COUNT
	save_game()
	change_scene(SCENE_MENU)


# =============================================================================
#  Fluxul poveștii
# =============================================================================
func travel_to(target: int) -> void:
	## Trece prin harta castelului (CastleMap) spre etajul țintă.
	target_floor = normalize_floor(target)
	change_scene(SCENE_MAP)


func arrive() -> void:
	## Apelată de CastleMap la finalul animației: intră în scena etajului.
	current_floor = target_floor
	floor_changed.emit(current_floor)
	if is_dungeon_floor(current_floor):
		change_scene(SCENE_DUNGEON)
	elif current_floor == GROUND_FLOOR:
		change_scene(SCENE_MIRROR)
	else:
		change_scene(SCENE_THRONE)


func collect_treasure() -> void:
	has_potion = true
	has_crown = true
	mirror_visit = 2


# =============================================================================
#  Ture: joc nou / continuă / checkpoint (ecranul de acasă + salvare)
# =============================================================================
func new_run() -> void:
	extra_mode = false
	reset_run()
	run_active = true
	resume_floor = 0
	save_game()
	change_scene(SCENE_INTRO)


func continue_scene() -> String:
	## Scena din care continuă tura salvată.
	if is_dungeon_floor(resume_floor):
		return SCENE_DUNGEON
	if resume_floor == GROUND_FLOOR:
		return SCENE_MIRROR
	return SCENE_THRONE


func continue_run() -> void:
	extra_mode = false
	current_floor = normalize_floor(resume_floor)
	target_floor = current_floor
	hp_changed.emit(player_hp, max_hp)
	change_scene(continue_scene())


func checkpoint(floor_num: int) -> void:
	## Salvează tura: „Continue” va porni de la începutul acestui etaj.
	run_active = true
	resume_floor = normalize_floor(floor_num)
	save_game()


func finish_run() -> void:
	run_active = false
	resume_floor = 0
	save_game()


func go_home() -> void:
	get_tree().paused = false
	extra_mode = false
	change_scene(SCENE_MENU)


# =============================================================================
#  Monede și magazin
# =============================================================================
func floor_reward(floor_num: int) -> int:
	## Monede pentru o cameră curățată: cresc cu fiecare capitol; boșii dau mult mai mult.
	var chapter := maxi(chapter_number(floor_num), 1)
	var base := 5 + 2 * (chapter - 1)
	if is_boss_floor(floor_num):
		base = 25 + 10 * (chapter - 1)
	return roundi(float(base) * combat_stats()["coin_mult"])


func add_coins(amount: int) -> void:
	coins = maxi(coins + amount, 0)
	coins_changed.emit(coins)


func _find_item(items: Array[Dictionary], id: String) -> Dictionary:
	for it in items:
		if it["id"] == id:
			return it
	return {}


func item_data(id: String) -> Dictionary:
	for catalog: Array[Dictionary] in [SHIELDS, ARMORS, CHARMS]:
		var it := _find_item(catalog, id)
		if not it.is_empty():
			return it
	return {}


func is_shield(id: String) -> bool:
	return id.begins_with("shield_")


func is_charm(id: String) -> bool:
	return id.begins_with("charm_")


func owns(id: String) -> bool:
	return owned_items.has(id)


func is_equipped(id: String) -> bool:
	return id == equipped_shield or id == equipped_armor or id == equipped_charm


func buy(id: String) -> bool:
	var it := item_data(id)
	if it.is_empty() or owns(id) or coins < int(it["price"]):
		return false
	coins -= int(it["price"])
	owned_items.append(id)
	coins_changed.emit(coins)
	play_sfx("buy", false)
	equip(id)
	return true


func equip(id: String) -> void:
	if not owns(id):
		return
	if is_shield(id):
		equipped_shield = id
	elif is_charm(id):
		equipped_charm = id
	else:
		equipped_armor = id
	save_game()


func shield_stats() -> Dictionary:
	var it := item_data(equipped_shield)
	return it if not it.is_empty() else SHIELDS[0]


func armor_data() -> Dictionary:
	var it := item_data(equipped_armor)
	return it if not it.is_empty() else ARMORS[0]


func charm_data() -> Dictionary:
	var it := item_data(equipped_charm)
	return it if not it.is_empty() else CHARMS[0]


## Statisticile finale: scutul dă baza, armura și amuleta adaugă mici compromisuri.
func combat_stats() -> Dictionary:
	var sh := shield_stats()
	var ar := armor_data()
	var ch := charm_data()
	var window := maxf(0.05, float(sh.get("window", 0.15)) + float(ar.get("window_add", 0.0))
			+ float(ch.get("window_add", 0.0)))
	var perfect := maxf(0.02, float(sh.get("perfect", 0.05)) + float(ar.get("perfect_add", 0.0))
			+ float(ch.get("perfect_add", 0.0)))
	return {
		"window": window,
		"perfect": mini(perfect, window * 0.9),
		"cooldown": maxf(0.1, float(sh.get("cooldown", 0.5)) + float(ar.get("cooldown_add", 0.0))
				+ float(ch.get("cooldown_add", 0.0))),
		"speed_mult": clampf(float(ar.get("speed_mult", 1.0)) * float(ch.get("speed_mult", 1.0)), 0.7, 1.3),
		"coin_mult": maxf(1.0, float(ar.get("coin_mult", 1.0)) * float(ch.get("coin_mult", 1.0))),
	}


func set_tips_enabled(enabled: bool) -> void:
	tips_enabled = enabled
	tips_toggled.emit(enabled)
	save_game()


## Battle aid, off by default. When on, sword swings and reflected shots lean
## toward the enemy nearest the cursor instead of following the raw mouse point.
func set_aim_assist(enabled: bool) -> void:
	if aim_assist == enabled:
		return
	aim_assist = enabled
	aim_assist_toggled.emit(enabled)
	save_game()


func toggle_aim_assist() -> void:
	set_aim_assist(not aim_assist)


# =============================================================================
#  Salvare / încărcare (JSON în user://)
# =============================================================================
func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"meta": {
			"coins": coins, "owned": owned_items, "shield": equipped_shield,
			"armor": equipped_armor, "charm": equipped_charm, "tips": tips_enabled,
			"aim_assist": aim_assist,
		},
		"run": {
			# A run that ended in death must not become a 1 HP Continue on load.
			"active": run_active and player_hp > 0,
			"name": player_name, "floor": resume_floor, "hp": player_hp,
			"mirror_visit": mirror_visit, "potion": has_potion, "crown": has_crown,
			"floor_step": floor_step, "seen_tips": seen_tips,
			"kills": kills, "parries": parries, "perfect": perfect_parries,
			"bounce_backs": bounce_backs, "deaths": deaths,
			"time_ms": Time.get_ticks_msec() - run_start_msec,
		},
		"extra": {
			# Mirror Trials share coins/items but keep their own run and best level.
			"active": extra_run_active and player_hp > 0,
			"level": extra_resume_level, "best": extra_best, "seed": extra_run_seed,
		},
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("GameState: nu pot salva în %s" % save_path)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	var meta: Dictionary = d.get("meta", {})
	coins = int(meta.get("coins", 0))
	owned_items.clear()
	for id: Variant in meta.get("owned", []):
		if not item_data(String(id)).is_empty() and not owned_items.has(String(id)):
			owned_items.append(String(id))
	for id in DEFAULT_ITEMS:
		if not owned_items.has(id):
			owned_items.append(id)
	equipped_shield = String(meta.get("shield", "shield_wood"))
	equipped_armor = String(meta.get("armor", "armor_classic"))
	equipped_charm = String(meta.get("charm", "charm_empty"))
	if not owns(equipped_shield):
		equipped_shield = "shield_wood"
	if not owns(equipped_armor):
		equipped_armor = "armor_classic"
	if not owns(equipped_charm):
		equipped_charm = "charm_empty"
	tips_enabled = bool(meta.get("tips", true))
	aim_assist = bool(meta.get("aim_assist", false))
	var run: Dictionary = d.get("run", {})
	run_active = bool(run.get("active", false))
	player_name = String(run.get("name", player_name))
	resume_floor = clampi(normalize_floor(int(run.get("floor", 0))), GROUND_FLOOR, TOP_FLOOR)
	player_hp = clampi(int(run.get("hp", max_hp)), 1, max_hp)
	mirror_visit = int(run.get("mirror_visit", 1))
	has_potion = bool(run.get("potion", false))
	has_crown = bool(run.get("crown", false))
	floor_step = clampi(int(run.get("floor_step", floor_step)), MIN_FLOOR_STEP, MAX_FLOOR_STEP)
	seen_tips.clear()
	for t: Variant in run.get("seen_tips", []):
		seen_tips.append(String(t))
	kills = int(run.get("kills", 0))
	parries = int(run.get("parries", 0))
	perfect_parries = int(run.get("perfect", 0))
	bounce_backs = int(run.get("bounce_backs", 0))
	deaths = int(run.get("deaths", 0))
	run_start_msec = Time.get_ticks_msec() - int(run.get("time_ms", 0))
	# Older saves have no extra block; their trial state simply starts empty.
	var extra: Dictionary = d.get("extra", {})
	extra_mode = false
	extra_resume_level = clampi(int(extra.get("level", 1)), 1, EXTRA_LEVEL_COUNT)
	extra_best = clampi(int(extra.get("best", 0)), 0, EXTRA_LEVEL_COUNT)
	extra_run_seed = int(extra.get("seed", 0))
	if extra_run_seed == 0:
		extra_run_seed = 1
	# A fatal trial must not become a Continue with 1 HP.
	extra_run_active = bool(extra.get("active", false)) and player_hp > 0
	return true


func reset_run() -> void:
	current_floor = 0
	target_floor = 0
	player_hp = max_hp
	mirror_visit = 1
	has_potion = false
	has_crown = false
	seen_tips.clear()
	kills = 0
	parries = 0
	perfect_parries = 0
	bounce_backs = 0
	deaths = 0
	run_start_msec = Time.get_ticks_msec()
	hp_changed.emit(player_hp, max_hp)


@warning_ignore("integer_division")
func run_time_text() -> String:
	var secs := (Time.get_ticks_msec() - run_start_msec) / 1000
	return "%02d:%02d" % [secs / 60, secs % 60]


# =============================================================================
#  Viața jucătorului (sursa unică de adevăr, persistă între etaje)
# =============================================================================
func damage_player(amount: int) -> void:
	player_hp = maxi(player_hp - amount, 0)
	hp_changed.emit(player_hp, max_hp)


func heal_player(amount: int) -> void:
	player_hp = mini(player_hp + amount, max_hp)
	hp_changed.emit(player_hp, max_hp)


func restore_full_hp() -> void:
	player_hp = max_hp
	hp_changed.emit(player_hp, max_hp)


# =============================================================================
#  Juice: hitstop + screen shake
# =============================================================================
func hitstop(duration: float, time_scale: float = 0.05) -> void:
	# Token: doar ultimul hitstop pornit readuce timpul la normal (hitstop-uri suprapuse).
	_hitstop_token += 1
	var token := _hitstop_token
	Engine.time_scale = time_scale
	# ignore_time_scale = true -> timerul curge în timp real
	await get_tree().create_timer(duration, true, false, true).timeout
	if token == _hitstop_token:
		Engine.time_scale = 1.0


func shake(amount: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("shake"):
		cam.call("shake", amount)


# =============================================================================
#  Tranziții între scene (fade negru, peste el rămân scanline-urile CRT)
# =============================================================================
func change_scene(path: String, fade_time: float = 0.35) -> void:
	if _transitioning:
		return
	_transitioning = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade_rect, "color:a", 1.0, fade_time)
	await t.finished
	_hitstop_token += 1
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_property(_fade_rect, "color:a", 0.0, fade_time)
	await t2.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transitioning = false


func is_transitioning() -> bool:
	return _transitioning


func _build_fade_layer() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 90
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(COL_BG, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)


# =============================================================================
#  Efecte sonore CC0: fișiere WAV încărcate o singură dată, redate rotativ
# =============================================================================
func play_sfx(sfx_name: String, pitch_variation: bool = true, volume_db: float = -8.0) -> void:
	if not _sfx.has(sfx_name) or _sfx_players.is_empty():
		return
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = _sfx[sfx_name]
	p.pitch_scale = randf_range(0.9, 1.2) if pitch_variation else 1.0
	p.volume_db = volume_db
	p.play()


func _build_sfx() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	for sfx_name: String in SFX_PATHS:
		var path: String = SFX_PATHS[sfx_name]
		var stream := load(path) as AudioStreamWAV
		if stream == null:
			push_warning("Could not load sound effect: %s" % path)
			continue
		_sfx[sfx_name] = stream


func _exit_tree() -> void:
	# Eliberează playback-urile înainte de închiderea AudioServer-ului.
	for p in _sfx_players:
		p.stream = null
		p.stop()
	_sfx.clear()
	_music_player.stop()
	_music_player.stream = null
