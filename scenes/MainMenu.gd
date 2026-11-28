extends Node2D
## Home screen: CONTINUE (saved run), NEW GAME, MIRROR TRIALS, SHOP,
## AIM ASSIST and KING'S TIPS on/off.
## Progress is saved automatically at the start of each floor (GameState.checkpoint).

const PARCHMENT_BG := preload("res://assets/textures/menu/menu_parchment_bg.png")
const PARCHMENT_PANEL := preload("res://assets/textures/menu/cc0_old_parchment_alpha.png")
const STONE_TEX := preload("res://assets/textures/menu/cc0_handpainted_stone.png")
const WOOD_TRIM := preload("res://assets/textures/menu/cc0_synthetic_wood_trim_512.png")
const TITLE_PLAQUE := Rect2(300, 24, 552, 150)
const MENU_PLAQUE := Rect2(70, 236, 352, 396)
const COIN_PLAQUE := Rect2(944, 10, 190, 50)

@onready var knight: Actor = $Knight
@onready var ghost: Actor = $KingGhost
@onready var ui: CanvasLayer = $UI
@onready var coins_label: Label = $UI/Coins/Amount

var _continue_btn: InkButton
var _continue_info: Label
var _new_btn: InkButton
var _trials_btn: InkButton
var _trials_info: Label
var _shop_btn: InkButton
var _assist_btn: InkButton
var _tips_btn: InkButton
var _shop: ShopPanel
var _confirm_new := false
var _t := 0.0
var _stars := PackedVector2Array()


func _ready() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	GameState.play_music("menu")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 80:
		_stars.append(Vector2(rng.randf_range(0, 1152), rng.randf_range(0, 470)))
	_build_menu()
	_shop = ShopPanel.new()
	ui.add_child(_shop)
	_shop.closed.connect(_on_shop_closed)
	_shop.equipped_changed.connect(_refresh_knight)
	GameState.coins_changed.connect(func(_c: int): _refresh())
	GameState.aim_assist_toggled.connect(func(_on: bool): _refresh())
	_refresh()
	_refresh_knight()
	(_continue_btn if not _continue_btn.disabled else _new_btn).grab_focus()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _build_menu() -> void:
	# The card lives on the UI layer so the dungeon floor cannot paint over it.
	var card := PaperPlaque.new()
	card.position = MENU_PLAQUE.position
	card.size = MENU_PLAQUE.size
	card.rule_y = 72.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(card)

	# Fixed rows, equal heights and equal gaps: nothing shifts when labels change.
	var box := VBoxContainer.new()
	box.position = Vector2(96, 278)
	box.custom_minimum_size = Vector2(304, 0)
	box.add_theme_constant_override("separation", 7)
	ui.add_child(box)

	var heading := UiKit.label("CHOOSE YOUR PATH", 18, Color("#4a2f1c"), 0)
	heading.custom_minimum_size = Vector2(304, 24)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)

	_continue_btn = _menu_button("CONTINUE", "play", GameState.COL_GOLD, 20)
	_continue_btn.pressed.connect(_on_continue)
	box.add_child(_continue_btn)

	_new_btn = _menu_button("NEW GAME", "new", GameState.COL_EMBER, 20)
	_new_btn.pressed.connect(_on_new_game)
	box.add_child(_new_btn)

	_trials_btn = _menu_button("MIRROR TRIALS", "play", GameState.COL_GOLD, 16)
	_trials_btn.pressed.connect(_on_trials)
	box.add_child(_trials_btn)

	_shop_btn = _menu_button("SHOP", "shop", GameState.COL_EMBER, 20)
	_shop_btn.pressed.connect(_on_shop)
	box.add_child(_shop_btn)

	_assist_btn = _menu_button("", "tips", GameState.COL_EMBER, 18)
	_assist_btn.pressed.connect(_on_aim_assist)
	box.add_child(_assist_btn)

	_tips_btn = _menu_button("", "tips", GameState.COL_EMBER, 18)
	_tips_btn.pressed.connect(_on_tips)
	box.add_child(_tips_btn)

	# The resume notes live outside the button stack so their text cannot reflow it.
	_continue_info = UiKit.label("", 12, Color(0.29, 0.20, 0.12, 0.85), 0)
	_continue_info.position = Vector2(96, 574)
	_continue_info.size = Vector2(304, 18)
	_continue_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(_continue_info)
	_trials_info = UiKit.label("", 12, Color(0.29, 0.20, 0.12, 0.85), 0)
	_trials_info.position = Vector2(96, 594)
	_trials_info.size = Vector2(304, 18)
	_trials_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(_trials_info)


func _menu_button(label_text: String, kind: String, accent: Color, fsize: int) -> InkButton:
	var b := InkButton.make(label_text, kind, accent, fsize)
	b.custom_minimum_size = Vector2(304, 38)
	b.size = Vector2(304, 38)
	return b


func _refresh() -> void:
	coins_label.text = str(GameState.coins)
	var has_run := GameState.run_active
	_continue_btn.disabled = not has_run
	if has_run:
		_continue_info.text = "Resume: %s" % GameState.floor_title(GameState.resume_floor)
	else:
		_continue_info.text = "No saved journey yet"
	if GameState.extra_run_active:
		_trials_btn.text = "TRIALS  ·  CONTINUE %d" % GameState.extra_resume_level
		_trials_info.text = "Best trial: %d/%d" % [GameState.extra_best, GameState.EXTRA_LEVEL_COUNT]
	elif GameState.extra_best > 0:
		_trials_btn.text = "MIRROR TRIALS"
		_trials_info.text = "Best trial: %d/%d  ·  start from 1" % [
			GameState.extra_best, GameState.EXTRA_LEVEL_COUNT]
	else:
		_trials_btn.text = "MIRROR TRIALS"
		_trials_info.text = "25 levels  ·  new rooms each run"
	_assist_btn.text = "AIM ASSIST: %s" % ("ON" if GameState.aim_assist else "OFF")
	_tips_btn.text = "KING'S TIPS: %s" % ("ON" if GameState.tips_enabled else "OFF")


func _refresh_knight() -> void:
	knight.set_character("knight")


func _on_continue() -> void:
	if not GameState.run_active:
		return
	GameState.play_sfx("magic", false, -8.0)
	GameState.continue_run()


func _on_new_game() -> void:
	if GameState.run_active and not _confirm_new:
		# confirmare: tura salvată se pierde (monedele și obiectele rămân)
		_confirm_new = true
		_new_btn.text = "START OVER? CLICK AGAIN"
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(_new_btn):
				_confirm_new = false
				_new_btn.text = "NEW GAME"
		)
		return
	GameState.play_sfx("gate", false, -8.0)
	GameState.new_run()


func _on_trials() -> void:
	GameState.play_sfx("magic", false, -8.0)
	if GameState.extra_run_active:
		GameState.continue_extra_run()
	else:
		GameState.start_extra_run()


func _on_shop() -> void:
	_shop.open()


func _on_shop_closed() -> void:
	_refresh()
	_shop_btn.grab_focus()


func _on_tips() -> void:
	GameState.set_tips_enabled(not GameState.tips_enabled)
	_refresh()


func _on_aim_assist() -> void:
	GameState.toggle_aim_assist()
	_refresh()


# -----------------------------------------------------------------------------
#  Decor: CC0 parchment, stone and wood, torchlight, and a stone castle.
# -----------------------------------------------------------------------------
func _draw() -> void:
	var base_y := 522.0
	# Verified CC0 textures: dark masonry over warm aged parchment.
	_draw_tiled(STONE_TEX, Rect2(0, 0, 1152, base_y), 320.0, Color(0.48, 0.40, 0.32, 0.55))
	draw_texture_rect(PARCHMENT_BG, Rect2(0, 0, 1152, base_y), false, Color(0.52, 0.45, 0.36, 0.48))
	draw_rect(Rect2(0, 0, 1152, base_y), Color(GameState.COL_BG, 0.55))
	# Embers drifting in front of the wall.
	for i in _stars.size():
		var tw := 0.4 + 0.6 * absf(sin(_t * 1.2 + i))
		draw_rect(Rect2(_stars[i], Vector2(2, 2)), Color(GameState.COL_TORCH, 0.3 * tw))
	draw_circle(Vector2(1040, 112), 34.0, Color(GameState.COL_PARCHMENT, 0.14))
	draw_circle(Vector2(1040, 112), 24.0, Color(GameState.COL_PARCHMENT, 0.32))
	# The castle: crenellated keep and two towers.
	var keep := Rect2(780, 330, 260, base_y - 330)
	var left_tower := Rect2(758, 274, 62, base_y - 274)
	var right_tower := Rect2(1000, 292, 62, base_y - 292)
	for r: Rect2 in [keep, left_tower, right_tower]:
		MedievalScenery.stone_wall(self, r, 32.0, 16.0, GameState.COL_STONE_DARK)
		draw_rect(r, GameState.COL_STONE_DARK, false, 2.0)
	var x := 776.0
	while x < 1040.0:
		draw_rect(Rect2(x, keep.position.y - 16.0, 20.0, 16.0), GameState.COL_STONE)
		x += 30.0
	for w: Vector2 in [Vector2(778, 300), Vector2(862, 300), Vector2(946, 300), Vector2(1020, 320)]:
		MedievalScenery.arched_window(self, Rect2(w, Vector2(24, 38)), true, _t)
	draw_rect(Rect2(884, 440, 52, 82), GameState.COL_WOOD_DARK)
	draw_rect(Rect2(884, 440, 52, 82), GameState.COL_GOLD, false, 2.0)
	MedievalScenery.torch(self, Vector2(864, 458), _t, 0.8)
	MedievalScenery.torch(self, Vector2(956, 458), _t + 1.3, 0.8)
	# Hero dais and the plaques that sit above the stone floor.
	MedievalScenery.stone_floor(self, Rect2(470, 506, 360, 48), 24.0, GameState.COL_STONE_DARK)
	_draw_plaque(TITLE_PLAQUE)
	_draw_plaque(COIN_PLAQUE, Color(0.90, 0.82, 0.68))
	MedievalScenery.wood_beam(self, Rect2(312, 196, 528, 24))
	MedievalScenery.wood_beam(self, Rect2(0, base_y - 8.0, 1152, 10.0))
	draw_line(Vector2(0, base_y), Vector2(1152, base_y), GameState.COL_GOLD, 2.0)


func _draw_tiled(tex: Texture2D, rect: Rect2, tile: float, tint: Color) -> void:
	var x := rect.position.x
	while x < rect.end.x:
		var y := rect.position.y
		while y < rect.end.y:
			var w := mini(tile, rect.end.x - x)
			var h := mini(tile, rect.end.y - y)
			draw_texture_rect_region(tex, Rect2(x, y, w, h), Rect2(0, 0, w, h), tint)
			y += tile
		x += tile


func _draw_plaque(rect: Rect2, tint: Color = Color(1, 1, 1)) -> void:
	## Wood trim with a torn CC0 parchment sheet and brass corner studs.
	draw_texture_rect_region(WOOD_TRIM, rect.grow(8.0), Rect2(0, 0, 512, 512),
			Color(0.62, 0.50, 0.34))
	draw_rect(rect.grow(8.0), GameState.COL_WOOD_DARK, false, 3.0)
	draw_texture_rect_region(PARCHMENT_PANEL, rect, Rect2(0, 0, 640, 480), tint)
	draw_rect(rect, Color(GameState.COL_GOLD, 0.55), false, 2.0)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y),
			Vector2(rect.position.x, rect.end.y), rect.end]:
		draw_circle(corner, 4.0, GameState.COL_GOLD)
		draw_circle(corner, 2.0, GameState.COL_WOOD_DARK)


## The menu card is a UI-layer Control so it stays above the dungeon floor.
class PaperPlaque extends Control:
	const WOOD := preload("res://assets/textures/menu/cc0_synthetic_wood_trim_512.png")
	const PAPER := preload("res://assets/textures/menu/cc0_old_parchment_alpha.png")

	var rule_y := -1.0

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_texture_rect_region(WOOD, rect.grow(8.0), Rect2(0, 0, 512, 512),
				Color(0.62, 0.50, 0.34))
		draw_rect(rect.grow(8.0), GameState.COL_WOOD_DARK, false, 3.0)
		draw_texture_rect_region(PAPER, rect, Rect2(0, 0, 640, 480))
		draw_rect(rect, Color(GameState.COL_GOLD, 0.55), false, 2.0)
		if rule_y > 0.0:
			draw_line(Vector2(46.0, rule_y), Vector2(size.x - 46.0, rule_y + 0.8),
					Color(0.29, 0.20, 0.12, 0.55), 1.2, true)
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y),
				Vector2(rect.position.x, rect.end.y), rect.end]:
			draw_circle(corner, 4.0, GameState.COL_GOLD)
			draw_circle(corner, 2.0, GameState.COL_WOOD_DARK)
