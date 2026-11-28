extends Node2D
## ACTUL II – Arena unui subsol (floors 1..50).
## Construiește arena (ziduri + stâlpi pentru ricoșeuri), plasează inamicii capitolului sau boss-ul,
## deschide „Puțul Abisal” după ce camera e curățată. At floor 50: Cufărul Regal + Poțiunea.
## Fantoma Regelui (GhostGuide) îl însoțește pe jucător și reacționează la ce se întâmplă.

const ARENA := Rect2(64, 96, 1024, 480)
const WALL := 16.0
const ENEMY_SCENE := preload("res://entities/Enemy.tscn")
const POTION_TEX := preload("res://assets/sprites/0x72/flask_big_red.png")
const PLAYER_SPAWN := Vector2(576, 520)
const BOSS_SPAWN := Vector2(576, 200)
const EXIT_POS := Vector2(576, 170)
const CHEST_POS := Vector2(576, 210)
const NARRATOR := Color("#e59a45")
## Stâlpii etajelor de boss sunt fixați (dau unghiuri sigure pentru ricoșeu).
const BOSS_PILLARS: Array[Vector2] = [Vector2(256, 340), Vector2(896, 340), Vector2(400, 450), Vector2(752, 450)]
const SAFE_SPOTS: Array[Vector2] = [PLAYER_SPAWN, BOSS_SPAWN, EXIT_POS, CHEST_POS]
const LAYOUT_NAMES: Array[String] = [
	"OPEN CRYPT", "TWIN GATEWAYS", "CHECKER VAULT", "FORTIFIED CORNERS",
	"CATWALK", "SPIRAL KEEP", "PINCER", "BROKEN BRIDGE",
	"COLUMN HALL", "CROSSBOW", "LABYRINTH", "THRONE APPROACH",
]
const BOSS_LAYOUT_NAMES: Array[String] = [
	"", "CRYPT GATE", "ORACLE VAULT", "BONE REDOUBT", "FALLEN GUARD", "BOOK THRONE",
]
const EXTRA_LAYOUT_NAMES: Array[String] = [
	"SHATTERED CRYPT", "MIRROR GRID", "BROKEN LANES", "TRIAL RING", "GAUNTLET",
]


## Fiecare etaj are o configurație proprie, deterministă: același etaj arată la fel
## la fiecare reload, dar două etaje diferite nu au niciodată aceeași hartă.
static func layout_name(floor_num: int) -> String:
	if GameState.is_boss_floor(floor_num):
		var i := clampi(GameState.boss_index(floor_num), 1, 5)
		return BOSS_LAYOUT_NAMES[i]
	var depth := maxi(floor_num, 1)
	return LAYOUT_NAMES[(depth - 1 + depth / 6) % LAYOUT_NAMES.size()]


static func generate_layout(floor_num: int) -> Array[Rect2]:
	var depth := maxi(floor_num, 1)
	var boss_floor := GameState.is_boss_floor(floor_num)
	var boss_idx := GameState.boss_index(floor_num)
	var rng := RandomNumberGenerator.new()
	rng.seed = depth * 104729 + boss_idx * 131 + 17
	var pillars: Array[Rect2] = []
	var mirror := rng.randi_range(0, 1) == 1
	var shift_x := rng.randf_range(-12.0, 12.0)
	var shift_y := rng.randf_range(-14.0, 14.0)
	var add := func(cx: float, cy: float, w: float, h: float) -> void:
		var x := cx + shift_x
		var y := cy + shift_y
		if mirror:
			x = ARENA.position.x + ARENA.size.x - x
		var r := Rect2(x - w * 0.5, y - h * 0.5, w, h)
		if _pillar_allowed(r, pillars, boss_floor):
			pillars.append(r)

	if boss_floor:
		match boss_idx:
			1:
				for c: Vector2 in BOSS_PILLARS:
					add.call(c.x, c.y, 40, 40)
				add.call(576, 430, 70, 24)
				add.call(320, 290, 44, 44)
				add.call(832, 290, 44, 44)
			2:
				add.call(256, 320, 44, 44)
				add.call(896, 320, 44, 44)
				add.call(400, 380, 44, 44)
				add.call(752, 380, 44, 44)
				add.call(576, 430, 100, 24)
				if depth >= 40:
					add.call(180, 400, 26, 110)
					add.call(972, 400, 26, 110)
			3:
				add.call(230, 340, 26, 180)
				add.call(922, 340, 26, 180)
				add.call(430, 300, 120, 22)
				add.call(722, 300, 120, 22)
				add.call(440, 460, 120, 22)
				add.call(712, 460, 120, 22)
			4:
				for c: Vector2 in BOSS_PILLARS:
					add.call(c.x, c.y, 40, 40)
				add.call(576, 430, 70, 24)
				add.call(320, 250, 44, 44)
				add.call(832, 250, 44, 44)
				add.call(576, 300, 80, 22)
			5:
				for c: Vector2 in BOSS_PILLARS:
					add.call(c.x, c.y, 40, 40)
				add.call(576, 430, 70, 24)
				add.call(320, 250, 44, 44)
				add.call(832, 250, 44, 44)
				add.call(576, 300, 80, 22)
				add.call(160, 360, 26, 120)
				add.call(992, 360, 26, 120)
	else:
		var style := (depth - 1 + depth / 6) % LAYOUT_NAMES.size()
		match style:
			0:  # OPEN CRYPT: răsfirat, dar mai dens la adâncime
				var sizes: Array[Vector2] = [Vector2(32, 32), Vector2(48, 32), Vector2(32, 48), Vector2(48, 48), Vector2(64, 24)]
				var wanted := clampi(4 + depth / 9, 4, 8)
				var attempts := 0
				while pillars.size() < wanted and attempts < 160:
					attempts += 1
					var s: Vector2 = sizes[rng.randi_range(0, sizes.size() - 1)]
					add.call(rng.randf_range(180.0, 972.0), rng.randf_range(290.0, 460.0), s.x, s.y)
			1:  # TWIN GATEWAYS: culoar central, aripi laterale
				add.call(360, 350, 28, 170)
				add.call(792, 350, 28, 170)
				add.call(220, 440, 110, 24)
				add.call(936, 440, 110, 24)
				var extra := clampi(1 + depth / 14, 1, 3)
				for c: Vector2 in [Vector2(576, 350), Vector2(470, 450), Vector2(682, 450)]:
					if extra <= 0:
						break
					var before := pillars.size()
					add.call(c.x, c.y, 36, 36)
					if pillars.size() > before:
						extra -= 1
				if depth >= 18:
					add.call(576, 290, 70, 22)
			2:  # CHECKER VAULT: șah cu unghiuri de ricoșeu
				var rows: Array[float] = [320.0, 430.0]
				var cols: Array[float] = [200.0, 340.0, 480.0, 620.0, 760.0, 900.0, 1000.0]
				for r_i in rows.size():
					for c_i in range(r_i, cols.size(), 2):
						add.call(cols[c_i], rows[r_i], 38, 38)
				if depth >= 25:
					add.call(576, 290, 64, 22)
			3:  # FORTIFIED CORNERS: colțuri închise + stâlpi centrali
				for sign: float in [-1.0, 1.0]:
					var x := 576.0 + sign * 330.0
					add.call(x, 320, 150, 24)
					add.call(x + sign * 62.0, 382, 24, 118)
				add.call(470, 450, 48, 48)
				add.call(682, 450, 48, 48)
				if depth >= 30:
					add.call(576, 300, 64, 22)
			4:  # CATWALK: pasarele staggered, fără linie dreaptă spre ieșire
				add.call(300, 300, 220, 22)
				add.call(852, 300, 220, 22)
				add.call(576, 370, 180, 22)
				add.call(360, 455, 150, 22)
				add.call(792, 455, 150, 22)
				if depth >= 20:
					add.call(576, 290, 110, 22)
					add.call(180, 400, 24, 90)
					add.call(972, 400, 24, 90)
			5:  # SPIRAL KEEP: inel de stâlpi, centrul rămâne periculos
				for i in 8:
					var ang := TAU * float(i) / 8.0 + rng.randf_range(-0.12, 0.12)
					var rad := 250.0 + float(i % 2) * 45.0
					add.call(576.0 + cos(ang) * rad, 360.0 + sin(ang) * rad * 0.55, 44, 44)
				add.call(576, 290, 90, 22)
			6:  # PINCER: dinți oblici care împing jucătorul spre margini
				for side: float in [-1.0, 1.0]:
					for i in 4:
						add.call(576.0 + side * (210.0 - i * 40.0), 290.0 + i * 52.0, 92, 22)
				if depth >= 22:
					add.call(420, 470, 110, 22)
					add.call(732, 470, 110, 22)
			7:  # BROKEN BRIDGE: două poduri rupte și stâlpi verticali
				add.call(300, 330, 300, 24)
				add.call(852, 330, 300, 24)
				add.call(300, 440, 240, 24)
				add.call(852, 440, 240, 24)
				add.call(450, 385, 28, 80)
				add.call(702, 385, 28, 80)
				if depth >= 28:
					add.call(576, 290, 80, 22)
			8:  # COLUMN HALL: coloane cu înălțimi diferite
				for i in 6:
					var x := 200.0 + float(i) * 150.0
					var h := 96.0 + float(i % 3) * 36.0
					add.call(x, 330.0 + float(i % 2) * 16.0, 26, h)
				add.call(430, 470, 120, 22)
				add.call(722, 470, 120, 22)
			9:  # CROSSBOW: brațe perpendiculare și butoase laterale
				add.call(360, 300, 150, 24)
				add.call(792, 300, 150, 24)
				add.call(460, 370, 28, 120)
				add.call(692, 370, 28, 120)
				add.call(576, 430, 120, 24)
				if depth >= 20:
					add.call(576, 290, 90, 22)
			10:  # LABYRINTH: segmente decalate, fără coridoare drepte
				add.call(220, 280, 180, 22)
				add.call(420, 280, 22, 110)
				add.call(700, 280, 180, 22)
				add.call(936, 280, 22, 110)
				add.call(300, 420, 180, 22)
				add.call(560, 420, 22, 110)
				add.call(760, 420, 180, 22)
				if depth >= 30:
					add.call(576, 330, 90, 22)
			_:  # THRONE APPROACH: îngustare spre tron
				for side: float in [-1.0, 1.0]:
					add.call(576.0 + side * 180.0, 290, 120, 22)
					add.call(576.0 + side * 300.0, 370, 22, 120)
					add.call(576.0 + side * 150.0, 440, 110, 22)
				if depth >= 20:
					add.call(576, 350, 90, 22)
	# Fiecare cameră trebuie să aibă destule obstacole; completează cu stâlpi laterali
	# care nu pot închide culoarul central.
	var fillers: Array[Vector2] = [
		Vector2(240, 380), Vector2(912, 380), Vector2(360, 300), Vector2(792, 300),
		Vector2(200, 470), Vector2(976, 470), Vector2(440, 330), Vector2(712, 330),
	]
	var attempts := 0
	while pillars.size() < 5 and attempts < fillers.size() * 3:
		var f: Vector2 = fillers[(attempts + depth) % fillers.size()]
		add.call(f.x, f.y, 44, 44)
		attempts += 1
	# Siguranță: elimină ultimii stâlpi până rămâne o rută liberă spre ieșire.
	while not pillars.is_empty() and not _has_path(pillars):
		pillars.pop_back()
	return pillars


static func layout_signature(floor_num: int) -> String:
	var parts: Array[String] = []
	for r: Rect2 in generate_layout(floor_num):
		parts.append("%d,%d,%d,%d" % [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)])
	return "|".join(parts)


static func layout_is_passable(floor_num: int) -> bool:
	return _has_path(generate_layout(floor_num))


# --- Mirror Trials: randomized, per-run layouts -----------------------------
## The campaign generator above stays deterministic. Trials use the run seed so
## a new run reshuffles the rooms, while a retry of one trial repeats its map.
static func _extra_rng(level: int, run_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = (run_seed if run_seed != 0 else 1) ^ (GameState.extra_clamp(level) * 104729) ^ 0x5f3759df
	return rng


static func extra_layout_name(level: int, run_seed: int) -> String:
	var rng := _extra_rng(level, run_seed)
	return EXTRA_LAYOUT_NAMES[rng.randi_range(0, EXTRA_LAYOUT_NAMES.size() - 1)]


static func generate_extra_layout(level: int, run_seed: int) -> Array[Rect2]:
	var n := GameState.extra_clamp(level)
	var rng := _extra_rng(n, run_seed)
	var style := rng.randi_range(0, EXTRA_LAYOUT_NAMES.size() - 1)
	var mirror := rng.randi_range(0, 1) == 1
	var shift_x := rng.randf_range(-14.0, 14.0)
	var shift_y := rng.randf_range(-12.0, 12.0)
	var pillars: Array[Rect2] = []
	var add := func(cx: float, cy: float, w: float, h: float) -> void:
		var x := cx + shift_x
		var y := cy + shift_y
		if mirror:
			x = ARENA.position.x + ARENA.size.x - x
		var r := Rect2(x - w * 0.5, y - h * 0.5, w, h)
		if _pillar_allowed(r, pillars, false):
			pillars.append(r)

	match style:
		0:  # SHATTERED CRYPT: scattered stones of random size
			var wanted := clampi(7 + n / 4, 7, 12)
			var tries := 0
			while pillars.size() < wanted and tries < 260:
				add.call(rng.randf_range(150.0, 1002.0), rng.randf_range(280.0, 470.0),
						rng.randf_range(28.0, 64.0), rng.randf_range(28.0, 58.0))
				tries += 1
		1:  # MIRROR GRID: three jittered rows, offset on alternate levels
			var rows: Array[float] = [300.0, 390.0, 470.0]
			var cols := clampi(6 + n / 8, 6, 9)
			for ri in rows.size():
				var offset := rng.randf_range(-26.0, 26.0) * (1.0 if ri % 2 == 0 else -1.0)
				for ci in cols:
					var x := 170.0 + float(ci) * (820.0 / float(cols - 1)) + offset
					add.call(x, rows[ri] + rng.randf_range(-12.0, 12.0),
							rng.randf_range(24.0, 40.0), rng.randf_range(30.0, 52.0))
		2:  # BROKEN LANES: side walls with gaps and low crossbeams
			for side: float in [-1.0, 1.0]:
				var x := 576.0 + side * rng.randf_range(240.0, 380.0)
				for i in 4:
					add.call(x + side * rng.randf_range(-30.0, 30.0), 270.0 + float(i) * 60.0,
							26.0, rng.randf_range(38.0, 64.0))
			for i in 4:
				add.call(rng.randf_range(220.0, 932.0), 300.0 + float(i) * 44.0,
						rng.randf_range(60.0, 130.0), 20.0)
		3:  # TRIAL RING: uneven circle of pillars around the middle
			var count := clampi(8 + n / 4, 8, 13)
			for i in count:
				var ang := TAU * float(i) / float(count) + rng.randf_range(-0.18, 0.18)
				var rad := rng.randf_range(220.0, 300.0)
				add.call(576.0 + cos(ang) * rad, 365.0 + sin(ang) * rad * 0.55,
						rng.randf_range(30.0, 52.0), rng.randf_range(30.0, 52.0))
			add.call(576.0, 460.0, 90.0, 22.0)
		4:  # GAUNTLET: alternating steps force a zig-zag toward the exit
			for i in 7:
				var y := 250.0 + float(i) * 34.0
				var x := 576.0 + (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(120.0, 330.0)
				add.call(x, y, rng.randf_range(90.0, 150.0), 22.0)
			for side: float in [-1.0, 1.0]:
				add.call(576.0 + side * 430.0, 330.0, 26.0, rng.randf_range(80.0, 140.0))
	# Keep enough cover even when the safe-spot rules rejected a few placements.
	var fill_tries := 0
	while pillars.size() < 6 and fill_tries < 240:
		add.call(rng.randf_range(160.0, 992.0), rng.randf_range(280.0, 470.0),
				rng.randf_range(28.0, 54.0), rng.randf_range(28.0, 54.0))
		fill_tries += 1
	while not pillars.is_empty() and not _has_path(pillars):
		pillars.pop_back()
	return pillars


static func extra_layout_signature(level: int, run_seed: int) -> String:
	var parts: Array[String] = []
	for r: Rect2 in generate_extra_layout(level, run_seed):
		parts.append("%d,%d,%d,%d" % [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)])
	return "|".join(parts)


static func extra_layout_is_passable(level: int, run_seed: int) -> bool:
	return _has_path(generate_extra_layout(level, run_seed))


static func _pillar_allowed(r: Rect2, pillars: Array[Rect2], boss_floor: bool) -> bool:
	if r.position.x < ARENA.position.x + 48.0 or r.end.x > ARENA.end.x - 48.0:
		return false
	if r.position.y < ARENA.position.y + 88.0 or r.end.y > ARENA.end.y - 32.0:
		return false
	for safe: Vector2 in SAFE_SPOTS:
		if r.grow(56.0).has_point(safe):
			return false
	for other: Rect2 in pillars:
		if other.grow(18.0).intersects(r):
			return false
	# Bossul are nevoie de spațiu pentru șarjă și pentru ajutoare.
	if boss_floor and r.grow(12.0).has_point(BOSS_SPAWN):
		return false
	return true


static func _has_path(pillars: Array[Rect2]) -> bool:
	## BFS pe o grilă grosieră: garantează că spawn-ul poate ajunge la ieșire.
	var cell := 20.0
	var start := Vector2i(int(PLAYER_SPAWN.x / cell), int(PLAYER_SPAWN.y / cell))
	var goal := Vector2i(int(EXIT_POS.x / cell), int(EXIT_POS.y / cell))
	var visited: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var steps := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == goal:
			return true
		for d: Vector2i in steps:
			var next_cell := cur + d
			if visited.has(next_cell):
				continue
			var p := Vector2(float(next_cell.x) * cell + cell * 0.5, float(next_cell.y) * cell + cell * 0.5)
			if p.x < ARENA.position.x + 24.0 or p.x > ARENA.end.x - 24.0:
				continue
			if p.y < ARENA.position.y + 24.0 or p.y > ARENA.end.y - 24.0:
				continue
			var blocked := false
			for r: Rect2 in pillars:
				if r.grow(10.0).has_point(p):
					blocked = true
					break
			if blocked:
				continue
			visited[next_cell] = true
			queue.append(next_cell)
	return false

@onready var camera: ShakeCamera = $Camera2D
@onready var floor_rect: CheckerFloor = $Floor
@onready var walls: Node2D = $Walls
@onready var enemies: Node2D = $Enemies
@onready var projectiles: Node2D = $Projectiles
@onready var player: Player = $Player
@onready var guide: GhostGuide = $Guide
@onready var exit_door: Trapdoor = $Exit
@onready var hud: HUD = $HUD
@onready var dialog: DialogBox = $DialogBox

var floor_num := 1
var _alive := 0
var _cleared := false
var _game_over := false
var _leaving := false
var _boss: Enemy
var _pillars: Array[Rect2] = []
var _chest: Actor
var _chest_ready := false
var _miss_streak := 0
var _perfects_this_floor := 0
var _low_hp_warned := false
var _phase_warned := false
var _bounce_backs_at_start := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if GameState.extra_mode:
		floor_num = GameState.extra_clamp(GameState.extra_level)
		GameState.current_floor = floor_num
		GameState.play_music("trial_boss" if floor_num % 5 == 0 else "trial")
		_rng.seed = GameState.extra_run_seed ^ (floor_num * 7919) ^ 17
	else:
		floor_num = GameState.normalize_floor(GameState.current_floor)
		if not GameState.is_dungeon_floor(floor_num):  # rulare directă a scenei din editor (F6)
			floor_num = 1
			GameState.current_floor = 1
		GameState.play_music(GameState.campaign_track(floor_num))
		_rng.seed = floor_num * 7919 + 17
	floor_rect.position = ARENA.position
	floor_rect.size = ARENA.size
	_build_walls()
	player.position = PLAYER_SPAWN
	player.died.connect(_on_player_died)
	player.hurt.connect(_on_player_hurt)
	player.parried.connect(_on_player_parried)
	player.parry_missed.connect(_on_parry_missed)
	guide.target = player
	projectiles.child_entered_tree.connect(_on_projectile_added)
	exit_door.visible = false
	exit_door.entered.connect(_on_exit_entered)
	hud.retry_pressed.connect(_retry)
	hud.set_floor(floor_num)
	_bounce_backs_at_start = GameState.bounce_backs
	# checkpoint: „Continue” de pe ecranul de acasă pornește de la începutul acestui etaj
	if GameState.extra_mode:
		GameState.extra_checkpoint(floor_num)
	else:
		GameState.checkpoint(floor_num)
	_spawn_enemies()
	_intro()


func _intro() -> void:
	if GameState.extra_mode:
		_intro_extra()
		return
	var z := GameState.zone_index(floor_num)
	var tip := ""
	var prio := 0
	if GameState.is_boss_floor(floor_num):
		hud.show_banner(GameState.ZONES[z]["boss"], GameState.COL_EMBER, 1.6)
		GameState.play_sfx("magic", false, -4.0)
		GameState.shake(8.0)
		tip = GhostGuide.BOSS_TIPS[z]
		prio = 2
	elif GameState.is_chapter_start(floor_num):
		hud.show_banner("CHAPTER %d\n%s" % [GameState.chapter_number(floor_num), GameState.ZONES[z]["name"]],
				GameState.COL_GOLD, 1.8)
		GameState.play_sfx("magic", false, -8.0)
		tip = GhostGuide.CHAPTER_TIPS[z]
		prio = 2
	else:
		hud.show_banner("%s\n%s" % [GameState.floor_short(floor_num), layout_name(floor_num)],
				GameState.COL_GOLD, 1.2)
		tip = guide.general_tip(floor_num)
	# fantoma vorbește după ce bannerul dispare, ca să nu se suprapună
	await get_tree().create_timer(1.4 if prio > 0 else 0.6).timeout
	if not is_inside_tree() or _game_over:
		return
	if floor_num == 1:
		guide.tip_once("first_floor", 3, 5.0)
	guide.say(tip, prio, 7.0 if prio > 0 else 5.5)


func _intro_extra() -> void:
	var tier := GameState.extra_difficulty_name(floor_num)
	var room := extra_layout_name(floor_num, GameState.extra_run_seed)
	hud.show_banner("MIRROR TRIAL %d\n%s" % [floor_num, tier], GameState.COL_GOLD, 1.5)
	GameState.play_sfx("magic", false, -8.0)
	if floor_num % 5 == 0:
		GameState.shake(6.0)
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree() or _game_over:
		return
	guide.say("Trial %d: %s. %d shadows, no mercy. Read the red line." % [
			floor_num, room, GameState.extra_enemy_count(floor_num)], 2, 5.5)


# =============================================================================
#  Arena
# =============================================================================
func _draw() -> void:
	## Fundal de piatră în afara arenei; podeaua ColorRect acoperă zona de joc.
	MedievalScenery.stone_wall(self, Rect2(0, 0, 1152, 648), 64.0, 32.0, GameState.COL_STONE_DARK)
	draw_rect(Rect2(0, 0, 1152, 648), Color(GameState.COL_BG, 0.26))
	MedievalScenery.wood_beam(self, Rect2(0, ARENA.position.y - 30.0, 1152, 12.0))
	MedievalScenery.wood_beam(self, Rect2(0, ARENA.end.y + 18.0, 1152, 12.0))
	for x: float in [26.0, 1126.0]:
		MedievalScenery.torch(self, Vector2(x, 190.0), 0.0, 0.7)
		MedievalScenery.torch(self, Vector2(x, 500.0), 1.6, 0.7)
	MedievalScenery.banner(self, 116.0, 12.0, 40.0, 62.0, Color("#6d2420"))
	MedievalScenery.banner(self, 996.0, 12.0, 40.0, 62.0, Color("#6d2420"))


func _build_walls() -> void:
	var a := ARENA
	# marginile camerei
	walls.add_child(StoneWall.create(Rect2(a.position.x - WALL, a.position.y - WALL, a.size.x + WALL * 2.0, WALL)))
	walls.add_child(StoneWall.create(Rect2(a.position.x - WALL, a.end.y, a.size.x + WALL * 2.0, WALL)))
	walls.add_child(StoneWall.create(Rect2(a.position.x - WALL, a.position.y, WALL, a.size.y)))
	walls.add_child(StoneWall.create(Rect2(a.end.x, a.position.y, WALL, a.size.y)))
	# Stâlpii sunt și obstacole, și suprafețe de ricoșeu. Campania rămâne deterministă;
	# probele folosesc o hartă aleatorie per tură, dar identică la retry.
	var layout := generate_extra_layout(floor_num, GameState.extra_run_seed) if GameState.extra_mode \
			else generate_layout(floor_num)
	for r: Rect2 in layout:
		_pillars.append(r)
		walls.add_child(StoneWall.create(r))


func _spot_blocked(p: Vector2, pad: float) -> bool:
	for r: Rect2 in _pillars:
		if r.grow(pad).has_point(p):
			return true
	return false


func _enemy_spot(base_x: float, placed: Array[Vector2], spacing := 84.0, tries := 24) -> Vector2:
	for i in tries:
		var p := Vector2(base_x + _rng.randf_range(-70.0, 70.0), _rng.randf_range(150.0, 400.0))
		if _spot_blocked(p, 26.0):
			continue
		var too_close := false
		for q: Vector2 in placed:
			if p.distance_to(q) < spacing:
				too_close = true
				break
		if too_close:
			continue
		return p
	return Vector2(base_x, 190.0)


func _spawn_enemies() -> void:
	if GameState.extra_mode:
		_spawn_extra_enemies()
		return
	if GameState.is_boss_floor(floor_num):
		_boss = ENEMY_SCENE.instantiate() as Enemy
		_boss.is_boss = true
		_boss.boss_index = GameState.boss_index(floor_num)
		_boss.position = BOSS_SPAWN
		_add_enemy(_boss)
		hud.show_boss_bar(_boss.display_name, _boss.max_hp)
		_boss.hp_changed.connect(hud.update_boss_bar)
		_boss.summon_requested.connect(_on_summon_requested)
		_boss.special_used.connect(_on_boss_special)
		return
	var types := GameState.enemy_types_for_floor(floor_num)
	types.shuffle()
	var count := GameState.enemy_count_for_floor(floor_num)
	var difficulty := GameState.floor_difficulty(floor_num)
	var placed: Array[Vector2] = []
	for i in count:
		var e := ENEMY_SCENE.instantiate() as Enemy
		e.enemy_type = types[i % types.size()] as Enemy.Type
		e.difficulty = difficulty
		var base_x := 576.0
		if count > 1:
			base_x = lerpf(ARENA.position.x + 140.0, ARENA.end.x - 140.0, float(i) / float(count - 1))
		e.position = _enemy_spot(base_x, placed)
		placed.append(e.position)
		_add_enemy(e)


func _spawn_extra_enemies() -> void:
	## Dense waves: 6..18 enemies, four types unlocked over the run, and an
	## elite every sixth shadow on milestone trials (levels 5, 10, 15, 20, 25).
	var types := GameState.extra_enemy_types(floor_num)
	types.shuffle()
	var count := GameState.extra_enemy_count(floor_num)
	var difficulty := GameState.extra_difficulty(floor_num)
	var milestone := floor_num % 5 == 0
	var placed: Array[Vector2] = []
	for i in count:
		var e := ENEMY_SCENE.instantiate() as Enemy
		e.enemy_type = types[i % types.size()] as Enemy.Type
		e.difficulty = difficulty
		if milestone and i % 6 == 0:
			e.is_elite = true
			e.max_hp = 2 + floor_num / 10
		var base_x := lerpf(ARENA.position.x + 110.0, ARENA.end.x - 110.0,
				float(i) / float(maxi(count - 1, 1)))
		e.position = _enemy_spot(base_x, placed, 52.0, 56)
		placed.append(e.position)
		_add_enemy(e)


func _add_enemy(e: Enemy) -> void:
	e.arena_rect = ARENA.grow(-40.0)
	e.projectile_parent = projectiles
	e.died.connect(_on_enemy_died)
	enemies.add_child(e)
	_alive += 1


# =============================================================================
#  Ajutoarele boss-ului
# =============================================================================
func _on_summon_requested(enemy_type: int, at: Vector2) -> void:
	# poate veni din callback-ul fizicii -> adăugăm corpul nou amânat
	_spawn_minion.call_deferred(enemy_type, at)


func _spawn_minion(enemy_type: int, at: Vector2) -> void:
	if _cleared or _game_over or _boss == null or _boss.is_dead():
		return
	var e := ENEMY_SCENE.instantiate() as Enemy
	e.enemy_type = clampi(enemy_type, 0, 3) as Enemy.Type
	e.is_minion = true
	e.position = _free_spot_near(at)
	_add_enemy(e)
	FX.burst(self, e.position, GameState.COL_EMBER, 24, 180.0, 0.5, 3.0)


func _free_spot_near(at: Vector2) -> Vector2:
	var area := Rect2(ARENA.position.x + 60.0, ARENA.position.y + 40.0, ARENA.size.x - 120.0, ARENA.size.y * 0.45)
	var p := at.clamp(area.position, area.end)
	for i in 12:
		if not _spot_blocked(p, 28.0) and p.distance_to(player.global_position) > 140.0:
			return p
		p = Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
	return p


func _on_boss_special(kind: String) -> void:
	match kind:
		"phase":
			if not _phase_warned:
				_phase_warned = true
				guide.tip_event("boss_phase", 2, 3.5)
		"summon":
			guide.tip_once("summon", 2)
		"charge":
			guide.tip_once("charge", 3, 3.0)
		"blink":
			guide.tip_once("blink", 2, 3.5)


# =============================================================================
#  Reacțiile fantomei la jucător
# =============================================================================
func _on_player_hurt(hp: int) -> void:
	guide.tip_once("first_hit", 2)
	if hp == 1 and not _low_hp_warned:
		_low_hp_warned = true
		guide.tip_event("low_hp", 3, 4.0)


func _on_player_parried(perfect: bool) -> void:
	_miss_streak = 0
	if perfect:
		_perfects_this_floor += 1
		guide.tip_once("first_perfect", 1, 3.5)
	if GameState.bounce_backs > _bounce_backs_at_start:
		_bounce_backs_at_start = GameState.bounce_backs
		_low_hp_warned = false
		guide.tip_once("bounce_back", 3, 4.0)


func _on_parry_missed() -> void:
	_miss_streak += 1
	if _miss_streak >= 3:
		_miss_streak = 0
		guide.tip_once("too_early", 2)


func _on_projectile_added(node: Node) -> void:
	if node is Projectile and (node as Projectile).unparryable:
		guide.tip_once("first_spear", 3, 4.0)


# =============================================================================
#  Progres
# =============================================================================
func _on_enemy_died(e: Enemy) -> void:
	_alive -= 1
	if e.is_boss:
		# ajutoarele dispar odată cu boss-ul
		for m in get_tree().get_nodes_in_group("minions"):
			if m is Enemy:
				(m as Enemy).dissolve.call_deferred()
	if _alive <= 0 and not _cleared:
		_cleared = true
		# suntem în callback-ul fizicii -> amânăm (adăugăm Area2D-uri noi)
		_on_room_cleared.call_deferred()


func _on_room_cleared() -> void:
	for p in projectiles.get_children():
		if p is Projectile and (p as Projectile).is_hostile():
			(p as Projectile).vanish()
	if GameState.extra_mode:
		_finish_extra_room()
		return
	var boss_floor := GameState.is_boss_floor(floor_num)
	if boss_floor:
		GameState.play_music("victory")
		GameState.restore_full_hp()
		GameState.play_sfx("heal", false)
		hud.show_banner("BOSS DEFEATED!", GameState.COL_EMBER, 1.4)
		FX.popup(self, player.global_position + Vector2(0, -50), "HEALTH RESTORED", GameState.COL_GOLD, 22)
		if floor_num < GameState.DEEPEST_FLOOR:
			guide.tip_event("boss_down", 2, 4.0)
	else:
		hud.show_banner("ROOM CLEARED", GameState.COL_GOLD, 1.0)
	_give_coins()
	if floor_num >= GameState.DEEPEST_FLOOR:
		await get_tree().create_timer(1.2).timeout
		_spawn_treasure()
		return
	await get_tree().create_timer(0.8).timeout
	var next := GameState.next_floor_down(floor_num)
	exit_door.position = EXIT_POS
	exit_door.caption = "ABYSSAL PIT  ->  %s" % GameState.floor_short(next)
	exit_door.open_door()
	guide.tip_once("first_clear", 2)
	# etajul e câștigat: „Continue” pornește direct de la următorul
	GameState.checkpoint(next)


func _give_coins() -> void:
	## Monede pentru camera curățată (+1 pentru fiecare PERFECT, max. 10) -> magazinul de acasă.
	var reward := GameState.floor_reward(floor_num) + mini(_perfects_this_floor, 10)
	GameState.add_coins(reward)
	GameState.play_sfx("coin", false, -6.0)
	FX.popup(self, player.global_position + Vector2(0, -80), "+%d COINS" % reward, GameState.COL_GOLD, 24)
	FX.burst(self, player.global_position + Vector2(0, -40), GameState.COL_GOLD, 20, 160.0, 0.6, 3.0)


func _finish_extra_room() -> void:
	_give_extra_coins()
	GameState.complete_extra_level(floor_num)
	if floor_num >= GameState.EXTRA_LEVEL_COUNT:
		hud.show_banner("MIRROR TRIALS COMPLETE", GameState.COL_EMBER, 2.2)
		GameState.play_sfx("heal", false)
		GameState.shake(8.0)
		FX.burst(self, player.global_position, GameState.COL_GOLD, 60, 300.0, 1.0, 4.0)
		await get_tree().create_timer(2.0).timeout
		if is_inside_tree() and not _game_over:
			GameState.finish_extra_run()
		return
	hud.show_banner("TRIAL %d CLEARED" % floor_num, GameState.COL_GOLD, 1.0)
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree() or _game_over:
		return
	exit_door.position = EXIT_POS
	exit_door.caption = "MIRROR GATE  ->  TRIAL %d" % (floor_num + 1)
	exit_door.open_door()
	guide.tip_once("first_clear", 2)


func _give_extra_coins() -> void:
	var reward := GameState.extra_reward(floor_num) + mini(_perfects_this_floor, 10)
	GameState.add_coins(reward)
	GameState.play_sfx("coin", false, -6.0)
	FX.popup(self, player.global_position + Vector2(0, -80), "+%d COINS" % reward, GameState.COL_GOLD, 24)
	FX.burst(self, player.global_position + Vector2(0, -40), GameState.COL_GOLD, 20, 160.0, 0.6, 3.0)


func _on_exit_entered() -> void:
	if _leaving or _game_over:
		return
	_leaving = true
	player.controllable = false
	GameState.play_sfx("swing", false)
	var t := create_tween()
	t.tween_property(player, "global_position", exit_door.global_position, 0.25)
	t.tween_property(player.sprite, "scale", Vector2(0.2, 0.2), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await t.finished
	if GameState.extra_mode:
		GameState.enter_next_extra_level()
	else:
		GameState.travel_to(GameState.next_floor_down(floor_num))


func _on_player_died() -> void:
	_game_over = true
	guide.hush()
	if GameState.extra_mode:
		GameState.fail_extra_run()
	await get_tree().create_timer(0.9).timeout
	if is_inside_tree():
		hud.show_game_over(floor_num, guide.general_tip(randi()))


func _retry() -> void:
	if GameState.is_transitioning():
		return
	GameState.restore_full_hp()
	if GameState.extra_mode:
		GameState.retry_extra_run()
	GameState.change_scene(GameState.SCENE_DUNGEON)


func _unhandled_input(event: InputEvent) -> void:
	if _game_over and event.is_action_pressed("retry"):
		_retry()


# =============================================================================
#  Floor 50: Cufărul Regal, Coroana și Poțiunea Vieții Veșnice
# =============================================================================
func _spawn_treasure() -> void:
	var beam := LightShaft.new()
	beam.beam_color = GameState.COL_GOLD
	beam.intensity = 0.0
	beam.position = Vector2(CHEST_POS.x - 60.0, ARENA.position.y)
	beam.size = Vector2(120, CHEST_POS.y - ARENA.position.y + 20.0)
	enemies.add_child(beam)
	create_tween().tween_property(beam, "intensity", 0.9, 0.8)
	_chest = Actor.new()
	_chest.character_id = "chest"
	_chest.sprite_scale = 4.0
	_chest.position = CHEST_POS
	enemies.add_child(_chest)
	FX.burst(self, CHEST_POS, GameState.COL_GOLD, 40, 240.0, 0.8, 4.0)
	GameState.play_sfx("magic", false)
	GameState.shake(8.0)
	hud.show_banner("ROYAL CHEST", GameState.COL_GOLD, 1.4)
	guide.say("My treasure! Open the chest, %s!" % GameState.player_name, 3, 6.0)
	_chest_ready = true


func _physics_process(_delta: float) -> void:
	if _chest_ready and not _game_over and player.global_position.distance_to(CHEST_POS) < 80.0:
		_chest_ready = false
		_open_treasure()


func _open_treasure() -> void:
	player.controllable = false
	guide.hush()
	_chest.play("open")
	GameState.play_sfx("perfect", false, -4.0)
	await get_tree().create_timer(0.5).timeout
	FX.burst(self, CHEST_POS + Vector2(0, -20), GameState.COL_GOLD, 60, 300.0, 1.0, 4.0)
	# Coroana și Poțiunea se ridică din cufăr
	var crown := Crown.new()
	crown.pixel = 4.0
	crown.position = CHEST_POS
	crown.z_index = 10
	add_child(crown)
	var potion := Sprite2D.new()
	potion.texture = POTION_TEX
	potion.scale = Vector2(3, 3)
	potion.position = CHEST_POS
	potion.z_index = 10
	add_child(potion)
	var t := create_tween().set_parallel()
	t.tween_property(crown, "position", CHEST_POS + Vector2(-50, -70), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(potion, "position", CHEST_POS + Vector2(50, -70), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	await dialog.say("", "The Royal Chest opens. Enough gold to fill a hall, with the Crown resting on top.", NARRATOR)
	await dialog.say("", "At the bottom, a red vial pulses: the Potion of Eternal Life. Centuries in a bottle, and the knight thinks of Mara.", NARRATOR)
	await dialog.say(GameState.player_name, "I won't spend it on myself. Let the King live long enough to answer for her.", Color.WHITE)
	await dialog.say("", "With the potion and the Crown, the knight races back up to the Ground Floor.", GameState.COL_GOLD)
	dialog.close()
	GameState.collect_treasure()
	GameState.add_coins(100)
	GameState.play_sfx("coin", false)
	FX.popup(self, player.global_position + Vector2(0, -80), "+100 COINS", GameState.COL_GOLD, 28)
	GameState.restore_full_hp()
	# Commit the reward before leaving the floor; otherwise quitting during the
	# chest dialogs/tween loses the potion, crown, coins and restored HP.
	GameState.checkpoint(0)
	var up := create_tween().set_parallel()
	up.tween_property(crown, "position", player.global_position + Vector2(-16, -40), 0.4)
	up.tween_property(potion, "position", player.global_position + Vector2(16, -40), 0.4)
	await up.finished
	GameState.travel_to(0)
