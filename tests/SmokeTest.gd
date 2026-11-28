extends Node
## Test automat (temporar): parcurge tot jocul headless și raportează.

var _t := 0.0
var _scene_t := 0.0
var _last_scene := ""
var _accept_t := 0.0
var _visited: Array[String] = []
var _floors: Array[int] = []
var _died_once := false
var _death_test_armed := false
var _kills_spawned := 0.0
var _end_seen := -1.0
var _shots_dir := ""
var _taken: Dictionary = {}
var _extra_mode := false
var _extra_seen := false
var _extra_finish_t := -1.0
var _last_extra_floor := -1
var _extra_scene_t := 0.0
## Only the small set of frames shown in README.md is captured.
## [scene, floor (-99 = any), seconds in scene, file name]
const SHOTS := [
	["MirrorRoom", 0, 4.0, "03_mirror_king"],
	["CastleMap", 1, 1.0, "04_map"],
	["DungeonFloor", 15, 2.3, "07_spirits"],
	["DungeonFloor", 50, 2.4, "11_boss5"],
]

## Mirror Trials are captured in a second --extra run. Floors are extra levels.
const EXTRA_SHOTS := [
	["MainMenu", -99, 0.6, "15_trials_menu"],
	["DungeonFloor", 5, 1.0, "15b_trial_5_elites"],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_isolate_save()
	GameState.floor_step = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots_dir = a.substr(8)
		elif a.begins_with("--step="):
			GameState.floor_step = int(a.substr(7))
		elif a == "--extra":
			_extra_mode = true
	(func():
		# rămânem copil al root-ului (ca un autoload), iar jocul pornește ca scenă curentă
		get_tree().current_scene = null
		get_tree().change_scene_to_file(GameState.SCENE_MENU)
	).call_deferred()


func _process(delta: float) -> void:
	_t += delta
	if Engine.time_scale == 1.0:
		Engine.time_scale = 2.5
	if _t > 1600.0:
		print("SMOKE FAIL: timeout. visited=", _visited, " floors=", _floors)
		get_tree().quit(1)
		return
	var scene := get_tree().current_scene
	if scene == null or scene == self:
		return
	var sname := scene.name
	if sname != _last_scene:
		_last_scene = sname
		_scene_t = 0.0
		_visited.append(sname)
		print("[smoke] scene: ", sname, "  floor=", GameState.current_floor, "  t=", snappedf(_t, 0.1))
		if sname == "DungeonFloor":
			_floors.append(GameState.current_floor)
			if GameState.extra_mode:
				_extra_seen = true
	_scene_t += delta
	_accept_t += delta
	if sname == "DungeonFloor" and GameState.extra_mode:
		if GameState.extra_level != _last_extra_floor:
			_last_extra_floor = GameState.extra_level
			_extra_scene_t = 0.0
			_floors.append(_last_extra_floor)
		_extra_scene_t += delta
	_maybe_shot(sname)
	match sname:
		"MainMenu":
			if _extra_mode and _extra_seen:
				_check_extra_finish()
			else:
				if _extra_mode and _scene_t > 0.8:
					scene.call("_on_trials")
				else:
					_drive_menu(scene)
		"IntroGates", "CastleMap":
			_press_accept_every(0.4)
		"MirrorRoom":
			var panel: PanelContainer = scene.get("_name_panel")
			if panel and panel.visible:
				var edit: LineEdit = scene.get("_name_edit")
				edit.text = "Tester"
				scene.call("_confirm_name")
			_press_accept_every(0.15)
		"DungeonFloor":
			_drive_dungeon(scene)
		"ThroneEnding":
			var book: DarkBook = scene.get("book")
			if book and book.title_progress > 0.55 and not _taken.has("13b_book"):
				_taken["13b_book"] = true
				_save_shot("13b_book")
			var panel: PanelContainer = scene.get("end_panel")
			if panel and not panel.visible:
				_press_accept_every(0.15)  # do not press PLAY AGAIN after it takes focus
			if panel and panel.visible and _end_seen < 0.0:
				_end_seen = _scene_t
			if panel and panel.visible and _scene_t - _end_seen > 0.8:
				if GameState.run_active or GameState.coins <= 0:
					print("SMOKE FAIL: run_active=", GameState.run_active, " coins=", GameState.coins)
					get_tree().quit(1)
					return
				print("SMOKE OK: coins=", GameState.coins, " visited=", _visited, " floors=", _floors, " kills=", GameState.kills,
						" parries=", GameState.parries, " deaths=", GameState.deaths, " name=", GameState.player_name)
				DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
				get_tree().quit(0)


func _check_extra_finish() -> void:
	if _extra_finish_t < 0.0:
		_extra_finish_t = _scene_t
	if _scene_t - _extra_finish_t < 0.8:
		return
	if GameState.extra_run_active or GameState.extra_best < GameState.EXTRA_LEVEL_COUNT or GameState.coins <= 0:
		print("SMOKE FAIL (extra): active=", GameState.extra_run_active,
				" best=", GameState.extra_best, " coins=", GameState.coins)
		get_tree().quit(1)
		return
	print("SMOKE OK (extra): 25 trials completed, best=", GameState.extra_best,
			" coins=", GameState.coins, " visited=", _floors.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit(0)


func _maybe_shot(sname: String) -> void:
	if _shots_dir == "":
		return
	if _extra_mode:
		_maybe_extra_shot(sname)
		return
	for s in SHOTS:
		var key: String = s[3]
		if _taken.has(key) or s[0] != sname or _scene_t < float(s[2]):
			continue
		var fl: int = s[1]
		var cur := GameState.target_floor if sname == "CastleMap" else GameState.current_floor
		if fl != -99 and fl != cur:
			continue
		_taken[key] = true
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shots_dir + "/" + key + ".png")
		print("[smoke] shot ", key)


func _maybe_extra_shot(sname: String) -> void:
	for s in EXTRA_SHOTS:
		var key: String = s[3]
		var t := _scene_t if sname == "MainMenu" else _extra_scene_t
		if _taken.has(key) or s[0] != sname or t < float(s[2]):
			continue
		var fl: int = s[1]
		var cur := GameState.extra_level if sname == "DungeonFloor" else -99
		if fl != -99 and fl != cur:
			continue
		_taken[key] = true
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shots_dir + "/" + key + ".png")
		print("[smoke] shot ", key)


func _isolate_save() -> void:
	## Testul nu are voie să strice salvarea reală a jucătorului.
	GameState.save_path = "user://smoke_test.save"
	if FileAccess.file_exists(GameState.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.coins = 0
	GameState.owned_items.assign(GameState.DEFAULT_ITEMS)
	GameState.equipped_shield = "shield_wood"
	GameState.equipped_armor = "armor_classic"
	GameState.equipped_charm = "charm_empty"
	GameState.tips_enabled = true
	GameState.set_aim_assist(false)
	GameState.run_active = false
	GameState.extra_mode = false
	GameState.extra_run_active = false
	GameState.extra_level = 1
	GameState.extra_resume_level = 1
	GameState.extra_best = 0
	GameState.extra_run_seed = 0


var _menu_step := 0


func _drive_menu(scene: Node) -> void:
	## Ecranul de acasă -> magazin (cumpără o armură) -> NEW GAME.
	match _menu_step:
		0:
			if _scene_t > 0.8:
				_save_shot("00_menu")
				GameState.add_coins(400)
				scene.call("_on_shop")
				_menu_step = 1
		1:
			if _scene_t > 1.6:
				var shop: ShopPanel = scene.get("_shop")
				shop.call("_on_item_pressed", "shield_iron")
				shop.call("_on_item_pressed", "armor_ember")
				_save_shot("00b_shop")
				shop.close()
				_menu_step = 2
		2:
			if _scene_t > 2.2:
				_menu_step = 3
				scene.call("_on_new_game")


func _save_shot(key: String) -> void:
	if _shots_dir == "":
		return
	get_viewport().get_texture().get_image().save_png(_shots_dir + "/" + key + ".png")
	print("[smoke] shot ", key)


func _press_accept_every(interval: float) -> void:
	if _accept_t < interval:
		return
	_accept_t = 0.0
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()
	up.action = "ui_accept"
	up.pressed = false
	Input.parse_input_event(up)


func _drive_extra_dungeon(scene: Node) -> void:
	var player: Player = scene.get("player")
	if player == null:
		return
	GameState.player_hp = GameState.max_hp
	if _extra_scene_t < 1.2:
		return
	var enemies: Node = scene.get("enemies")
	for e in enemies.get_children():
		if e is Enemy and not (e as Enemy).is_dead():
			(e as Enemy).take_hit(99)
	var exit_door: Trapdoor = scene.get("exit_door")
	if exit_door and exit_door.active:
		player.global_position = exit_door.global_position


func _drive_dungeon(scene: Node) -> void:
	if GameState.extra_mode:
		_drive_extra_dungeon(scene)
		return
	var player: Player = scene.get("player")
	var dialog: DialogBox = scene.get("dialog")
	if dialog and dialog.is_open():
		_press_accept_every(0.15)
		return
	if player == null:
		return
	# Testul de moarte + retry, o singură dată, la 5
	if GameState.current_floor == 5 and not _died_once:
		if _scene_t > 1.5 and not _death_test_armed:
			_death_test_armed = true
			GameState.player_hp = 1
			player.take_damage(1)
		if player.is_dead() and _scene_t > 3.0:
			_died_once = true
			var ev := InputEventAction.new()
			ev.action = "retry"
			ev.pressed = true
			Input.parse_input_event(ev)
		return
	# Pauza (PLAY / HOME / AIM ASSIST) la etajul 1
	if GameState.current_floor == 1 and not _taken.has("05d_pause") and _scene_t > 3.2:
		var pm: PauseMenu = scene.get_node("PauseMenu")
		pm.pause()
		_taken["05d_pause"] = true
		await get_tree().process_frame
		await get_tree().process_frame
		_save_shot("05d_pause")
		if not get_tree().paused:
			print("SMOKE FAIL: pauza nu a oprit jocul")
			get_tree().quit(1)
		var was_assist := GameState.aim_assist
		var assist_btn := pm.get("_assist_btn") as InkButton
		assist_btn.pressed.emit()
		var expected := "AIM ASSIST: %s" % ("ON" if GameState.aim_assist else "OFF")
		if GameState.aim_assist == was_assist or assist_btn.text != expected:
			print("SMOKE FAIL: aim assist toggle/label desync")
			get_tree().quit(1)
		GameState.set_aim_assist(was_assist)
		pm.resume()
		return
	# Jucătorul nu moare în restul testului
	GameState.player_hp = GameState.max_hp
	# lasă inamicii să tragă puțin, încearcă parry-uri
	if _scene_t < 2.5:
		if int(_scene_t * 10.0) % 4 == 0:
			player.parry()
		return
	var enemies: Node = scene.get("enemies")
	var projectiles: Node = scene.get("projectiles")
	_kills_spawned += get_process_delta_time()
	if _kills_spawned > 0.35:
		_kills_spawned = 0.0
		for e in enemies.get_children():
			if e is Enemy and not (e as Enemy).is_dead():
				var p := (Enemy.PROJECTILE_SCENE.instantiate() as Projectile)
				var from := (e as Enemy).global_position + Vector2(0, 70)
				p.setup(Projectile.Kind.ORB, Vector2.UP, 150.0)
				p.position = from
				projectiles.add_child(p)
				p.reflect((e as Enemy).global_position, randf() < 0.5)
	# Faster enemies can dodge the injected projectiles; clear the room directly so the
	# traversal test always reaches the exit. Combat itself is covered by MechanicsTest.
	if _scene_t > 3.5:
		for e in enemies.get_children():
			if e is Enemy and not (e as Enemy).is_dead():
				(e as Enemy).take_hit(99)
	var exit_door: Trapdoor = scene.get("exit_door")
	if exit_door and exit_door.active:
		player.global_position = exit_door.global_position
	if bool(scene.get("_chest_ready")):
		player.global_position = Vector2(576, 270)
