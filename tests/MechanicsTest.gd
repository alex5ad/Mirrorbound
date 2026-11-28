extends Node2D
## Test automat (temporar) pentru regulile de parry din spec.

const PLAYER_SCENE := preload("res://entities/Player.tscn")
const PROJ_SCENE := preload("res://entities/Projectile.tscn")
const ENEMY_SCENE := preload("res://entities/Enemy.tscn")

var _fails := 0
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print(("  PASS  " if cond else "  FAIL  ") + label)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Wait for simulated game time, not wall-clock time. A wall-clock timer can
## expire before enough physics steps ran under load, which made several checks
## flaky. get_physics_process_delta_time() already accounts for time_scale.
func _wait_game(seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()


func _new_player() -> void:
	if player:
		player.queue_free()
		await _frames(2)
	GameState.max_hp = 3
	GameState.player_hp = 3
	player = PLAYER_SCENE.instantiate() as Player
	player.controllable = false
	player.position = Vector2(576, 400)
	add_child(player)
	await _frames(2)


func _boss(index: int, pos: Vector2) -> Enemy:
	var b := ENEMY_SCENE.instantiate() as Enemy
	b.is_boss = true
	b.boss_index = index
	b.position = pos
	add_child(b)
	b._timer = 999.0  # fără atacuri obișnuite în test
	return b


func _spawn(offset: Vector2, kind: Projectile.Kind, spd: float, unparryable := false) -> Projectile:
	var p := PROJ_SCENE.instantiate() as Projectile
	p.setup(kind, -offset, spd, unparryable)
	p.position = player.global_position + Vector2(0, -4) + offset
	add_child(p)
	return p


func _run() -> void:
	Engine.time_scale = 1.0
	# testul nu atinge salvarea reală a jucătorului și pornește cu scutul de bază
	GameState.save_path = "user://mechanics_test.save"
	GameState.owned_items.assign(GameState.DEFAULT_ITEMS)
	GameState.equipped_shield = "shield_wood"
	GameState.equipped_armor = "armor_classic"
	GameState.equipped_charm = "charm_empty"
	GameState.tips_enabled = true
	GameState.set_aim_assist(false)
	_check(not GameState.aim_assist, "aim assist is off by default")
	# zid în dreapta pentru testul de ricoșeu
	add_child(StoneWall.create(Rect2(900, 100, 32, 600)))

	print("[1] Perfect parry (proiectil deja în rază la apăsare)")
	await _new_player()
	var p := _spawn(Vector2(0, -25), Projectile.Kind.GLOB, 150.0)
	await _frames(1)
	player.parry()
	await _frames(1)
	_check(p.reflected, "reflectat")
	_check(p.perfect and p.piercing, "perfect -> piercing")
	_check(is_equal_approx(p.speed, 150.0 * 1.8), "viteză x1.8 (%.1f)" % p.speed)
	_check(p.bounces_left == 1, "bounces_left = 1")
	_check(GameState.player_hp == 3, "fără damage")
	p.queue_free()

	print("[2] Normal parry (intră în rază după 0.05s)")
	await _new_player()
	p = _spawn(Vector2(0, -70), Projectile.Kind.ARROW, 340.0)
	player.parry()
	for i in 20:
		await _frames(1)
		if p.reflected:
			break
	_check(p.reflected, "reflectat")
	_check(not p.perfect and not p.piercing, "normal -> fără piercing")
	_check(is_equal_approx(p.speed, 340.0 * 1.2), "viteză x1.2 (%.1f)" % p.speed)
	p.queue_free()

	print("[3] Ratare -> cooldown 0.5s")
	await _new_player()
	player.parry()
	await _wait_game(0.25)
	_check(not player.parry_active, "fereastra s-a închis după 0.15s")
	player.parry()
	_check(not player.parry_active, "parry blocat în cooldown")
	await _wait_game(0.45)
	player.parry()
	_check(player.parry_active, "parry disponibil după cooldown")

	print("[4] Bounce Back from death: perfect parry la 1 HP -> +1 HP")
	await _new_player()
	GameState.player_hp = 1
	p = _spawn(Vector2(0, -25), Projectile.Kind.GLOB, 150.0)
	await _frames(1)
	player.parry()
	await _frames(1)
	_check(GameState.player_hp == 2, "HP 1 -> 2 (are %d)" % GameState.player_hp)
	p.queue_free()

	print("[5] Suliță roșie NEREFLECTABILĂ")
	await _new_player()
	p = _spawn(Vector2(0, -40), Projectile.Kind.SPEAR, 300.0, true)
	player.parry()
	for i in 20:
		await _frames(1)
		if not is_instance_valid(p):
			break
	_check(not is_instance_valid(p) or not p.reflected, "nu se reflectă")
	_check(GameState.player_hp == 2, "jucătorul ia damage (HP %d)" % GameState.player_hp)

	print("[6] Ricoșeu din zid (velocity.bounce)")
	await _new_player()
	var b := PROJ_SCENE.instantiate() as Projectile
	b.setup(Projectile.Kind.ORB, Vector2.RIGHT, 300.0)
	b.position = Vector2(700, 200)
	add_child(b)
	await _frames(1)
	b.reflect(Vector2(1000, 200), false)
	for i in 90:
		await _frames(1)
		if not is_instance_valid(b) or b.velocity.x < 0.0:
			break
	_check(is_instance_valid(b) and b.velocity.x < 0.0 and b.bounces_left == 0, "a ricoșat o dată")
	if is_instance_valid(b):
		for i in 120:
			await _frames(1)
			if not is_instance_valid(b) or b.velocity.x > 0.0:
				break
	_check(not is_instance_valid(b) or b.velocity.x < 0.0, "nu ricoșează a doua oară")

	print("[7] Piercing străpunge doi inamici; normal se oprește la primul")
	await _new_player()
	var e1 := ENEMY_SCENE.instantiate() as Enemy
	var e2 := ENEMY_SCENE.instantiate() as Enemy
	e1.position = Vector2(300, 300)
	e2.position = Vector2(200, 300)
	for e: Enemy in [e1, e2]:
		e.max_hp = 3
		e.arena_rect = Rect2(e.position - Vector2.ONE, Vector2(2, 2))
	add_child(e1)
	add_child(e2)
	await _frames(2)
	var pp := PROJ_SCENE.instantiate() as Projectile
	pp.setup(Projectile.Kind.ORB, Vector2.LEFT, 200.0)
	pp.position = Vector2(400, 300)
	add_child(pp)
	await _frames(1)
	pp.reflect(Vector2(0, 300), true)
	await _wait_game(0.8)
	_check(e1.hp == 2 and e2.hp == 2, "perfect: ambii loviți (%d, %d)" % [e1.hp, e2.hp])
	var pn := PROJ_SCENE.instantiate() as Projectile
	pn.setup(Projectile.Kind.ORB, Vector2.LEFT, 200.0)
	pn.position = Vector2(400, 300)
	add_child(pn)
	await _frames(1)
	pn.reflect(Vector2(0, 300), false)
	await _wait_game(0.8)
	_check(e1.hp == 1 and e2.hp == 2, "normal: doar primul lovit (%d, %d)" % [e1.hp, e2.hp])

	print("[8] Progresie etaje (floor_step 5)")
	GameState.floor_step = 5
	var seq: Array[int] = []
	var f := 0
	while f < GameState.DEEPEST_FLOOR:
		f = GameState.next_floor_down(f)
		seq.append(f)
	_check(seq == [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50], "secvență %s" % str(seq))
	_check(GameState.boss_index(10) == 1 and GameState.boss_index(50) == 5 and GameState.boss_index(15) == 0, "boss_index")
	_check(GameState.zone_index(9) == 0 and GameState.zone_index(11) == 1 and GameState.zone_index(49) == 4, "zone_index")
	GameState.floor_step = 1
	_check(GameState.next_floor_down(7) == 8, "floor_step 1 -> etaj cu etaj")
	_check(GameState.normalize_floor(-7) == 7 and GameState.normalize_floor(51) == 51, "old negative floors migrate")
	_check(GameState.is_dungeon_floor(1) and GameState.is_dungeon_floor(50)
			and not GameState.is_dungeon_floor(0) and not GameState.is_dungeon_floor(51), "positive dungeon range")


	print("[9] 50 de etaje: capitole, număr de inamici, ritm")
	GameState.floor_step = 1
	_check(GameState.chapter_number(12) == 2 and GameState.chapter_floor(12) == 2, "capitolul 2, etajul 2/10")
	_check(GameState.is_chapter_start(21) and not GameState.is_chapter_start(22), "începutul capitolului 3")
	var counts: Array[int] = []
	for d in range(1, 10):
		counts.append(GameState.enemy_count_for_floor(d))
	_check(counts == [1, 1, 1, 2, 2, 2, 3, 3, 3], "capitolul 1: %s" % str(counts))
	_check(GameState.enemy_count_for_floor(49) == 5, "abisul: 5 inamici la 49")
	_check(GameState.floor_difficulty(31) == 1.0 and GameState.floor_difficulty(39) > 1.25, "ritmul crește în capitol")
	_check(GameState.enemy_types_for_floor(35) == [3], "Cazarma: Cavaleri Fantomă")

	print("[10] Boss 4: șarjă cu damage la contact, evitată prin salt")
	await _new_player()
	var b4 := _boss(4, Vector2(576, 250))
	await _frames(2)
	b4._start_charge()
	await _wait_game(0.6)
	_check(GameState.player_hp == 2, "șarja lovește (HP %d)" % GameState.player_hp)
	b4.queue_free()
	await _new_player()
	b4 = _boss(4, Vector2(576, 250))
	await _frames(2)
	player.jump()
	b4._start_charge()
	await _wait_game(0.6)
	_check(GameState.player_hp == 3, "saltul evită șarja (HP %d)" % GameState.player_hp)
	b4.queue_free()

	print("[11] Boss 1: teleport; faza 2 cheamă ajutoare; ajutoarele dispar")
	await _new_player()
	var b1 := _boss(1, Vector2(576, 200))
	await _frames(2)
	var before := b1.global_position
	b1._blink()
	await _wait_game(0.6)
	_check(b1.global_position.distance_to(before) > 1.0, "s-a teleportat")
	var summons: Array[int] = []
	b1.summon_requested.connect(func(t: int, _at: Vector2): summons.append(t))
	for i in 5:
		b1.take_hit(1)
	await _frames(2)
	_check(b1._phase == 2, "faza 2 la jumătate de HP")
	_check(summons == [0, 0], "a chemat 2 fantome (%s)" % str(summons))
	var minion := ENEMY_SCENE.instantiate() as Enemy
	minion.is_minion = true
	minion.position = Vector2(300, 200)
	add_child(minion)
	await _frames(1)
	_check(minion.is_in_group("minions"), "ajutorul e în grupul minions")
	var kills_before := GameState.kills
	minion.dissolve()
	_check(minion.is_dead() and GameState.kills == kills_before, "dissolve() fără kill")
	b1.queue_free()

	print("[12] Fantoma Regelui: sfaturi unice și prioritate")
	var guide := GhostGuide.new()
	guide.target = player
	add_child(guide)
	await _frames(1)
	GameState.seen_tips.clear()
	guide.tip_once("first_hit")
	guide.tip_once("first_hit")
	_check(GameState.seen_tips.count("first_hit") == 1, "sfatul unic e spus o singură dată")
	_check(guide._bubble.visible and guide._text.text == String(GhostGuide.EVENT_TIPS["first_hit"]), "balonul arată sfatul")
	guide.say("normal", 1)
	guide.say("urgent", 5)
	_check(guide._text.text == "urgent", "prioritatea mare întrerupe")
	_check(guide._queue.size() == 1, "sfatul normal așteaptă la rând")
	guide.queue_free()


	print("[13] Coins and shop: shields, armor and charm trade-offs")
	GameState.coins = 0
	GameState.owned_items.assign(GameState.DEFAULT_ITEMS)
	GameState.equipped_shield = "shield_wood"
	GameState.equipped_armor = "armor_classic"
	GameState.equipped_charm = "charm_empty"
	_check(GameState.floor_reward(3) == 5 and GameState.floor_reward(23) == 9, "recompensă etaj (cap. 1: 5, cap. 3: 9)")
	_check(GameState.floor_reward(10) == 25 and GameState.floor_reward(50) == 65, "recompensă boss (25 / 65)")
	_check(not GameState.buy("shield_iron"), "fără bani nu cumperi")
	GameState.add_coins(130)
	_check(GameState.buy("shield_iron") and GameState.coins == 10, "cumpără Iron Shield (rămân 10)")
	_check(GameState.equipped_shield == "shield_iron", "scutul cumpărat e echipat")
	_check(not GameState.buy("shield_iron"), "nu îl cumperi de două ori")
	await _new_player()
	_check(is_equal_approx(player.parry_window, 0.18) and is_equal_approx(player.miss_cooldown, 0.4), "Iron Shield: parry 0.18s, cooldown 0.4s")
	player.parry()
	# Parry timers run on physics frames; a wall-clock timer can drift past the
	# 0.18s window under load. Nine frames are a deterministic 0.15s.
	await _frames(9)
	_check(player.parry_active and player._parry_time < player.parry_window,
			"Iron Shield still holds at 0.15s")
	GameState.equip("shield_wood")
	GameState.add_coins(250)
	_check(GameState.buy("armor_valkyrie"), "cumpără Valkyrie Armor")
	await _new_player()
	_check(is_equal_approx(player.parry_window, 0.15), "armura veche nu schimbă lupta")
	_check(player.sprite.sprite_frames == SpriteLib.frames("knight_f"), "armura schimbă aspectul")

	# Noile obiecte chiar schimbă lupta: viteză vs. fereastră de scut, respectively coin gain vs. recovery.
	GameState.add_coins(1000)
	_check(GameState.buy("armor_duelist"), "cumpără Duelist's Leathers")
	var s := GameState.combat_stats()
	_check(is_equal_approx(float(s["speed_mult"]), 1.12) and is_equal_approx(float(s["window"]), 0.125),
			"Duelist: +12% speed, -0.025s parry")
	await _new_player()
	_check(is_equal_approx(player.speed_mult, 1.12), "jucătorul folosește speed_mult")
	_check(GameState.buy("armor_bulwark"), "cumpără Bulwark Plate")
	s = GameState.combat_stats()
	_check(is_equal_approx(float(s["speed_mult"]), 0.88) and is_equal_approx(float(s["window"]), 0.18),
			"Bulwark: -12% speed, +0.03s parry")
	_check(GameState.buy("charm_greed"), "cumpără Miser's Coin")
	s = GameState.combat_stats()
	_check(is_equal_approx(float(s["coin_mult"]), 1.25) and is_equal_approx(float(s["cooldown"]), 0.65),
			"Miser's Coin: +25% coins, +0.15s recovery")
	_check(GameState.floor_reward(3) == 6, "recompensă cu amuleta: 5 -> 6")
	_check(GameState.equipped_charm == "charm_greed", "amuleta e echipată")

	print("[14] Salvare și continuare")
	GameState.save_path = "user://mechanics_test.save"
	GameState.coins = 77
	GameState.run_active = true
	GameState.resume_floor = -12  # old save format: negative depth
	GameState.player_hp = 2
	GameState.player_name = "Tester"
	GameState.tips_enabled = false
	GameState.aim_assist = true
	GameState.equip("armor_valkyrie")
	GameState.equip("charm_greed")
	GameState.save_game()
	GameState.coins = 0
	GameState.resume_floor = 0
	GameState.player_name = "X"
	GameState.tips_enabled = true
	GameState.aim_assist = false
	_check(GameState.load_game(), "load_game() reușește")
	_check(GameState.coins == 77 and GameState.resume_floor == 12 and GameState.player_hp == 2, "monede, etaj migrat și HP restaurate")
	_check(GameState.player_name == "Tester" and not GameState.tips_enabled and GameState.aim_assist,
			"nume, sfaturi și aim assist restaurate")
	_check(GameState.owns("armor_valkyrie") and GameState.equipped_armor == "armor_valkyrie", "obiectele cumpărate rămân")
	_check(GameState.equipped_charm == "charm_greed" and GameState.combat_stats()["coin_mult"] == 1.25,
			"amuleta și bonusul ei persistă")
	_check(GameState.continue_scene() == GameState.SCENE_DUNGEON, "Continue -> subsolul salvat")
	GameState.resume_floor = 0
	GameState.mirror_visit = 2
	_check(GameState.continue_scene() == GameState.SCENE_MIRROR, "Continue -> Oglinda (vizita 2)")
	GameState.mirror_visit = 1
	GameState.run_active = true
	GameState.player_hp = 0
	GameState.save_game()
	_check(GameState.load_game() and not GameState.run_active, "dead run is not offered as Continue")
	GameState.tips_enabled = true
	GameState.set_aim_assist(false)
	GameState.reset_run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))

	print("[15] Cartea: titlul încape pe copertă și se scrijelește")
	var book := DarkBook.new()
	book.position = Vector2(576, 300)
	book.open_amount = 0.0
	add_child(book)
	await _frames(1)
	var inner := book.cover_rect().grow(-20.0)
	_check(inner.encloses(book.title_rect()), "titlul în interiorul copertei (font %d)" % book.title_font_size)
	await book.engrave(0.4).finished
	_check(is_equal_approx(book.title_progress, 1.0), "scrijelirea se termină")
	book.queue_free()

	print("[16] Fantoma: nu blochează vederea, X ascunde sfaturile")
	var g2 := GhostGuide.new()
	g2.target = player
	add_child(g2)
	await _frames(2)
	GameState.set_tips_enabled(false)
	g2.say("nu trebuie să apară", 5)
	_check(not g2._bubble.visible, "cu sfaturile oprite nu apare nimic")
	GameState.set_tips_enabled(true)
	await _frames(1)
	_check(g2._bubble.visible, "pornite la loc -> mesaj de confirmare")
	var corner: Vector2 = g2.PERCHES[g2._perch]
	_check(corner.distance_to(player.global_position) > 300.0, "fantoma stă într-un colț departe de Cavaler")
	await _frames(3)
	# un inamic sub balon -> balonul devine aproape transparent
	var under := ENEMY_SCENE.instantiate() as Enemy
	under.position = g2.bubble_rect().get_center()
	under.arena_rect = Rect2(under.position - Vector2.ONE, Vector2(2, 2))
	add_child(under)
	under._timer = 999.0
	await _wait_game(0.4)
	_check(g2._bubble.modulate.a < 0.5, "balonul devine transparent peste acțiune (%.2f)" % g2._bubble.modulate.a)
	under.queue_free()
	# Cavalerul se apropie de colțul fantomei -> fantoma se mută în alt colț
	var old_perch: int = g2._perch
	player.global_position = g2.PERCHES[old_perch] + Vector2(60, 60)
	await _frames(2)
	_check(g2._perch != old_perch, "fantoma se mută când vine Cavalerul")
	g2.queue_free()
	player.global_position = Vector2(576, 400)

	print("[17] Pauză: PLAY / HOME")
	var pm := PauseMenu.new()
	add_child(pm)
	await _frames(1)
	_check(pm.get("_pause_btn") is InkButton and pm.get("_play_btn") is InkButton
			and pm.get("_assist_btn") is InkButton,
			"pause menu uses ink-drawn paper choices and an aim-assist row")
	pm.pause()
	_check(get_tree().paused and pm.is_open(), "pauza oprește jocul")
	GameState.set_aim_assist(false)
	(pm.get("_assist_btn") as InkButton).pressed.emit()
	_check(GameState.aim_assist, "pause card toggles aim assist on")
	GameState.set_aim_assist(false)
	pm.resume()
	_check(not get_tree().paused and not pm.is_open(), "PLAY continuă jocul")
	pm.queue_free()
	await get_tree().create_timer(0.3, true, false, true).timeout
	_check(Engine.time_scale == 1.0, "time_scale revine la 1.0 după hitstop (%.2f)" % Engine.time_scale)

	print("[18] Castle map: 50 chambers in order, wider boss doors, CC0 backdrop")
	var map_script: GDScript = load("res://scenes/CastleMap.gd") as GDScript
	_check(map_script != null and map_script.can_instantiate(), "CastleMap.gd loads")
	if map_script == null or not map_script.can_instantiate():
		print("MECHANICS FAIL (%d eșecuri)" % _fails)
		get_tree().quit(1)
		return
	var map = map_script.new()
	_check(ResourceLoader.exists("res://assets/textures/castle/cc0_castle_side_view.png"),
			"CC0 castle illustration is imported")
	_check(map.call("floor_pos", 51).y < map.call("floor_pos", 0).y, "upper rooms sit above the ground floor")
	var prev: Vector2 = map.call("floor_pos", 1)
	var ordered := true
	for d in range(2, 51):
		var cur: Vector2 = map.call("floor_pos", d)
		if cur.y <= prev.y:
			ordered = false
		prev = cur
	_check(ordered, "chamber doors descend in order from 1 to 50")
	var all_boss_doors_wider := true
	for d: int in [10, 20, 30, 40, 50]:
		var boss: Rect2 = map.call("door_rect", d)
		var normal: Rect2 = map.call("door_rect", d - 1)
		if boss.size.x <= normal.size.x or boss.size.y <= normal.size.y:
			all_boss_doors_wider = false
	_check(all_boss_doors_wider, "boss doors are slightly wider than normal chamber doors")
	map.free()

	print("[19] Unique passable room layouts, faster aggressive enemies")
	var floor_script: GDScript = load("res://scenes/DungeonFloor.gd") as GDScript
	_check(floor_script != null, "DungeonFloor.gd loads")
	if floor_script == null:
		print("MECHANICS FAIL (%d eșecuri)" % _fails)
		get_tree().quit(1)
		return
	var signatures: Dictionary = {}
	var all_unique := true
	var all_passable := true
	var min_pillars := 99
	for d in range(1, 51):
		var sig: String = String(floor_script.call("layout_signature", d))
		if signatures.has(sig):
			all_unique = false
			print("  duplicate layout at %d" % d)
		signatures[sig] = true
		if not bool(floor_script.call("layout_is_passable", d)):
			all_passable = false
			print("  blocked room at %d" % d)
		var rects: Array = floor_script.call("generate_layout", d)
		min_pillars = mini(min_pillars, rects.size())
	_check(all_unique, "50 unique room layouts (%d distinct)" % signatures.size())
	_check(all_passable, "every room keeps a path from spawn to exit")
	_check(min_pillars >= 4, "every room has at least 4 obstacles (min %d)" % min_pillars)
	_check(float(Enemy.TYPE_DATA[Enemy.Type.GHOST]["move"]) >= 50.0,
			"ghosts pursue at higher speed")
	_check(Enemy.TELEGRAPH_TIME < 0.6 and Enemy.DANGER_TELEGRAPH_TIME < 0.8,
			"attack telegraphs shortened but still readable")
	var archer_cd: Vector2 = Enemy.TYPE_DATA[Enemy.Type.SKELETON_ARCHER]["cooldown"]
	_check(archer_cd.y < 2.0, "archers attack more often")

	print("[20] Shop fits the screen; menu choices are drawn in ink")
	var shop := ShopPanel.new()
	add_child(shop)
	await _frames(2)
	var view := get_viewport_rect()
	_check(shop.position.x >= 0.0 and shop.position.y >= 0.0
			and shop.position.x + shop.size.x <= view.size.x
			and shop.position.y + shop.size.y <= view.size.y,
			"shop panel stays inside the viewport")
	var shop_root := shop.get_child(0) as Control
	var needed := shop_root.get_combined_minimum_size()
	_check(needed.x <= shop.size.x and needed.y <= shop.size.y,
			"shop content fits inside the panel (%.0fx%.0f of %.0fx%.0f)" % [
				needed.x, needed.y, shop.size.x, shop.size.y])
	shop.queue_free()
	await _frames(2)
	var ink_script: GDScript = load("res://ui/InkButton.gd") as GDScript
	_check(ink_script != null and ink_script.can_instantiate(), "InkButton.gd loads")
	var ink_btn := InkButton.new()
	var icon_btn := IconButton.new()
	var styled_btn := Button.new()
	UiKit.style_button(styled_btn)
	add_child(ink_btn)
	add_child(icon_btn)
	await _frames(1)
	_check(ink_btn.has_meta(UiKit.PRESS_SFX_META), "ink menu buttons have a press sound")
	_check(icon_btn.has_meta(UiKit.PRESS_SFX_META), "icon buttons have a press sound")
	_check(styled_btn.has_meta(UiKit.PRESS_SFX_META), "styled shop and end buttons have a press sound")
	ink_btn.queue_free()
	icon_btn.queue_free()
	styled_btn.queue_free()

	print("[21] CC0 sound effects are real WAV streams")
	var paths: Dictionary = GameState.SFX_PATHS
	var streams: Dictionary = GameState.get("_sfx")
	_check(streams.size() == paths.size(),
			"all mapped sounds loaded (%d/%d)" % [streams.size(), paths.size()])
	for sfx_name: String in paths:
		var path: String = paths[sfx_name]
		_check(ResourceLoader.exists(path), "%s file exists" % sfx_name)
		var stream := streams.get(sfx_name) as AudioStreamWAV
		_check(stream != null and stream.get_length() > 0.0,
				"%s is a playable WAV stream" % sfx_name)

	print("[22] Medieval wall and light-shaft effects are in place")
	_check(ResourceLoader.exists("res://common/StoneWall.gd"), "StoneWall.gd is available")
	_check(ResourceLoader.exists("res://common/LightShaft.gd"), "LightShaft.gd is available")
	_check(ResourceLoader.exists("res://shaders/light_shaft.gdshader"),
			"light_shaft.gdshader is available")
	var wall := StoneWall.create(Rect2(0, 0, 32, 32))
	add_child(wall)
	await _frames(1)
	_check(wall.collision_layer == GameState.LAYER_WALLS,
			"stone walls still bounce reflected shots")
	wall.queue_free()

	print("[23] Aim assist: off by default, widened acquisition, assisted sword and shot")
	GameState.set_aim_assist(false)
	await _new_player()
	# The enemy sits just outside the ordinary sword reach; the cursor is off by
	# a realistic amount instead of being placed exactly on the enemy.
	var near := ENEMY_SCENE.instantiate() as Enemy
	near.position = player.global_position + Vector2(68, 0)
	near.max_hp = 3
	near.arena_rect = Rect2(near.position - Vector2.ONE, Vector2(2, 2))
	near._timer = 999.0
	add_child(near)
	var far := ENEMY_SCENE.instantiate() as Enemy
	far.position = player.global_position + Vector2(0, -300)
	far.max_hp = 3
	far.arena_rect = Rect2(far.position - Vector2.ONE, Vector2(2, 2))
	far._timer = 999.0
	add_child(far)
	await _frames(2)
	var loose_mouse := player.global_position + Vector2(68, 35)
	_check(player.aim_point_from(loose_mouse) == loose_mouse, "assist off -> raw mouse point")

	var hp_before := near.hp
	player.attack_toward(loose_mouse)
	_check(near.hp == hp_before, "assist off -> loose cursor misses at 68px")

	GameState.set_aim_assist(true)
	_check(player.aim_point_from(loose_mouse) == near.global_position,
			"assist on -> leans to the enemy near the cursor")
	_check(player.aim_point_from(player.global_position + Vector2(0, -300)) == far.global_position,
			"a valid enemy farther from the first one can be aimed at")
	# The old 40 degree cone and 110px cursor radius rejected both of these.
	var wide_cone := player.global_position + Vector2(60, 55)
	_check(player.aim_point_from(wide_cone) == near.global_position,
			"wide forward cone accepts an off-axis cursor")
	var wide_radius := player.global_position + Vector2(68, 140)
	_check(player.aim_point_from(wide_radius) == near.global_position,
			"wider cursor radius accepts a larger miss")
	var outside := player.global_position + Vector2(700, 0)
	_check(player.aim_point_from(outside) == outside, "enemies beyond assist range are ignored")
	var behind := player.global_position + Vector2(-100, 0)
	_check(player.aim_point_from(behind) == behind, "enemies behind the player are ignored")

	await _new_player()
	hp_before = near.hp
	player.attack_toward(loose_mouse)
	_check(near.hp == hp_before - 1, "assist on -> loose cursor swing hits the 68px enemy")

	# A parry resolved through the same cursor point hands the acquired enemy to
	# the reflected shot; no manual assist_target assignment is needed.
	await _new_player()
	var parried_shot := PROJ_SCENE.instantiate() as Projectile
	parried_shot.setup(Projectile.Kind.ORB, Vector2.RIGHT, 200.0)
	parried_shot.position = player.global_position + Vector2(-70, 0)
	add_child(parried_shot)
	await _frames(1)
	player.parry()
	_check(player.try_parry_toward(parried_shot, loose_mouse), "hostile shot parried")
	_check(parried_shot.assist_target == near, "reflected shot inherits the acquired target")
	var launch_dir := (near.global_position - parried_shot.global_position).normalized()
	_check(parried_shot.velocity.normalized().dot(launch_dir) > 0.98,
			"reflected shot launches straight at the assist target")
	parried_shot.queue_free()
	# The perfect parry briefly slows time; let it finish before the steering check.
	await get_tree().create_timer(0.08, true, false, true).timeout

	var shot := PROJ_SCENE.instantiate() as Projectile
	shot.setup(Projectile.Kind.ORB, Vector2.RIGHT, 200.0)
	shot.position = player.global_position + Vector2(-100, -100)
	add_child(shot)
	await _frames(1)
	shot.reflect(shot.global_position + Vector2(200, 0), false, player.aim_target_from(loose_mouse))
	_check(shot.assist_target == near, "reflect() keeps the target passed by the player")
	await _wait_game(0.2)
	_check(shot.velocity.y > 5.0, "reflected shot steers toward assisted target (%.1f)" % shot.velocity.y)
	shot.queue_free()
	near.queue_free()
	far.queue_free()
	GameState.set_aim_assist(false)

	print("[24] Mirror Trials: 25 levels, randomized rooms and separate saves")
	_check(GameState.EXTRA_LEVEL_COUNT == 25, "25 Mirror Trials are registered")
	_check(GameState.extra_clamp(0) == 1 and GameState.extra_clamp(99) == 25,
			"trial levels clamp to 1..25")
	_check(GameState.extra_enemy_count(1) == 6 and GameState.extra_enemy_count(25) == 18,
			"waves grow from 6 to 18 enemies")
	var counts_rise := true
	for lv in range(1, 25):
		if GameState.extra_enemy_count(lv) > GameState.extra_enemy_count(lv + 1):
			counts_rise = false
	_check(counts_rise, "enemy count never drops as trials get harder")
	_check(GameState.extra_difficulty(25) > GameState.extra_difficulty(1)
			and GameState.extra_enemy_types(1).size() == 2
			and GameState.extra_enemy_types(10).has(3),
			"difficulty, enemy types and speed all scale")
	_check(GameState.extra_short(7) == "TRIAL 7 / 25", "trial HUD label is distinct")

	var trial_sigs: Dictionary = {}
	var trial_unique := true
	var trial_passable := true
	var trial_min_pillars := 99
	var seed_a := 424242
	for lv in range(1, 26):
		var sig: String = String(floor_script.call("extra_layout_signature", lv, seed_a))
		if trial_sigs.has(sig):
			trial_unique = false
		trial_sigs[sig] = true
		if not bool(floor_script.call("extra_layout_is_passable", lv, seed_a)):
			trial_passable = false
		var trial_rects: Array = floor_script.call("generate_extra_layout", lv, seed_a)
		trial_min_pillars = mini(trial_min_pillars, trial_rects.size())
	_check(trial_unique, "25 randomized trial rooms are unique (%d distinct)" % trial_sigs.size())
	_check(trial_passable, "every trial keeps a path from spawn to exit")
	_check(trial_min_pillars >= 4, "trial rooms keep at least 4 obstacles (min %d)" % trial_min_pillars)
	var sig_7: String = String(floor_script.call("extra_layout_signature", 7, seed_a))
	_check(sig_7 != String(floor_script.call("extra_layout_signature", 7, seed_a + 1)),
			"a new run reshuffles the same trial")
	_check(sig_7 == String(floor_script.call("extra_layout_signature", 7, seed_a)),
			"a retry repeats the same trial layout")

	GameState.run_active = true
	GameState.resume_floor = 12
	GameState.extra_run_active = true
	GameState.extra_resume_level = 19
	GameState.extra_best = 7
	GameState.extra_run_seed = seed_a
	GameState.player_hp = 2
	GameState.save_game()
	GameState.run_active = false
	GameState.resume_floor = 0
	GameState.extra_run_active = false
	GameState.extra_resume_level = 1
	GameState.extra_best = 0
	GameState.extra_run_seed = 0
	_check(GameState.load_game(), "save file loads the extra block")
	_check(GameState.run_active and GameState.resume_floor == 12,
			"campaign Continue is not overwritten by trials")
	_check(GameState.extra_run_active and GameState.extra_resume_level == 19
			and GameState.extra_best == 7 and GameState.extra_run_seed == seed_a,
			"trial Continue, best level and run seed persist")
	_check(not GameState.extra_mode, "trial mode is not restored while on the menu")
	GameState.complete_extra_level(9)
	_check(GameState.extra_best == 9 and GameState.extra_resume_level == 10,
			"clearing trial 9 unlocks trial 10")
	GameState.player_hp = 0
	GameState.fail_extra_run()
	_check(GameState.load_game() and not GameState.extra_run_active,
			"a fatal trial is not offered as Continue")
	GameState.run_active = false
	GameState.extra_run_active = false
	GameState.player_hp = GameState.max_hp

	print("[25] Campaign soundtrack: chapter beds, boss themes, final boss")
	var expected_tracks := {
		1: "chapter_1", 9: "chapter_1", 10: "boss_1",
		11: "chapter_2", 19: "chapter_2", 20: "boss_2",
		21: "chapter_3", 29: "chapter_3", 30: "boss_3",
		31: "chapter_4", 39: "chapter_4", 40: "boss_4",
		41: "chapter_5", 49: "chapter_5", 50: "final_boss",
	}
	var selections_ok := true
	for floor_key in expected_tracks.keys():
		var got: String = GameState.campaign_track(int(floor_key))
		if got != expected_tracks[floor_key]:
			selections_ok = false
			print("  wrong track at floor %d: %s" % [int(floor_key), got])
	_check(selections_ok, "every chapter, boss and the final floor select their own track")
	_check(GameState.campaign_track(0) == "menu" and GameState.campaign_track(51) == "menu",
			"non-dungeon floors fall back to the menu theme")
	var music_keys: Array = GameState.MUSIC_PATHS.keys()
	_check(music_keys.size() == 15, "15 verified CC0 music tracks are registered (%d)" % music_keys.size())
	var music_loads := true
	var legacy_referenced := false
	for key in music_keys:
		var path: String = GameState.MUSIC_PATHS[key]
		if path.begins_with("res://assets/audio/") and not path.begins_with("res://assets/audio/music/"):
			legacy_referenced = true
		var stream := load(path) as AudioStream
		if stream == null:
			music_loads = false
			print("  music failed to load: %s" % path)
	_check(music_loads, "all campaign and menu music files are playable streams")
	_check(not legacy_referenced, "undocumented legacy MP3 loops are no longer used")
	_check(GameState.MUSIC_PATHS["final_boss"] != GameState.MUSIC_PATHS["boss_4"],
			"the final boss has a distinct soundtrack")

	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	print("MECHANICS %s (%d eșecuri)" % ["OK" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
