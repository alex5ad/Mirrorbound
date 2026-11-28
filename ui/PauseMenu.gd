class_name PauseMenu
extends CanvasLayer
## Pause overlay: a small parchment note pinned inside the dungeon, not a copy of
## the title screen. PLAY resumes, AIM ASSIST and KING'S TIPS toggle settings,
## HOME goes to the menu.

const INK := Color("#4a2f1c")

var _pause_btn: InkButton
var _overlay: Control
var _play_btn: InkButton
var _assist_btn: InkButton
var _tips_btn: InkButton
var _floor_label: Label


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_overlay.visible = false
	GameState.tips_toggled.connect(func(_on: bool): _refresh())
	GameState.aim_assist_toggled.connect(func(_on: bool): _refresh())


func is_open() -> bool:
	return _overlay.visible


func toggle() -> void:
	if _overlay.visible:
		resume()
	else:
		pause()


func pause() -> void:
	if get_tree().paused or GameState.is_transitioning():
		return
	get_tree().paused = true
	_refresh()
	_overlay.visible = true
	_play_btn.grab_focus()


func resume() -> void:
	_overlay.visible = false
	get_tree().paused = false
	_pause_btn.release_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		GameState.play_sfx("blip", false, -10.0)
		toggle()


func _refresh() -> void:
	_assist_btn.text = "AIM ASSIST: %s" % ("ON" if GameState.aim_assist else "OFF")
	_tips_btn.text = "KING'S TIPS: %s" % ("ON" if GameState.tips_enabled else "OFF")
	_floor_label.text = GameState.floor_title(GameState.current_floor)


func _build() -> void:
	# Corner toggle: ink on its own small scrap of paper.
	var patch := PaperCard.new()
	patch.position = Vector2(1098, 9)
	patch.size = Vector2(46, 44)
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(patch)
	_pause_btn = InkButton.make("", "pause", GameState.COL_GOLD, 16)
	_pause_btn.position = Vector2(1098, 9)
	_pause_btn.custom_minimum_size = Vector2(46, 44)
	_pause_btn.size = Vector2(46, 44)
	_pause_btn.tooltip_text = "Pause (Esc)"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.pressed.connect(toggle)
	add_child(_pause_btn)

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The overlay must not swallow clicks aimed at the corner pause button that
	# sits behind it; the card and its buttons still receive their own clicks.
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(dim)

	var card := PaperCard.new()
	card.position = Vector2(396, 130)
	card.size = Vector2(360, 420)
	card.rule_y = 66.0
	_overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.position = Vector2(30, 22)
	vb.size = Vector2(300, 376)
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var title := UiKit.label("PAUSED", 30, INK, 0)
	title.custom_minimum_size = Vector2(300, 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_floor_label = UiKit.label("", 15, Color(INK, 0.85), 0)
	_floor_label.custom_minimum_size = Vector2(300, 20)
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_floor_label)

	_play_btn = _note_button("PLAY", "play", GameState.COL_GOLD, 21)
	_play_btn.pressed.connect(resume)
	vb.add_child(_play_btn)

	_assist_btn = _note_button("", "tips", GameState.COL_EMBER, 18)
	_assist_btn.pressed.connect(GameState.toggle_aim_assist)
	vb.add_child(_assist_btn)

	_tips_btn = _note_button("", "tips", GameState.COL_EMBER, 18)
	_tips_btn.pressed.connect(func(): GameState.set_tips_enabled(not GameState.tips_enabled))
	vb.add_child(_tips_btn)

	var home := _note_button("HOME", "home", GameState.COL_EMBER, 20)
	home.pressed.connect(func():
		_overlay.visible = false
		GameState.go_home()
	)
	vb.add_child(home)

	var note := UiKit.label("Your journey is saved at the start of every floor.", 12,
			Color(INK, 0.75), 0)
	note.custom_minimum_size = Vector2(300, 34)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(note)


func _note_button(label_text: String, kind: String, accent: Color, fsize: int) -> InkButton:
	var b := InkButton.make(label_text, kind, accent, fsize)
	b.custom_minimum_size = Vector2(300, 46)
	b.size = Vector2(300, 46)
	return b


## Verified CC0 wood trim and torn parchment, drawn as one paper card.
class PaperCard extends Control:
	const WOOD_TRIM := preload("res://assets/textures/menu/cc0_synthetic_wood_trim_512.png")
	const PARCHMENT := preload("res://assets/textures/menu/cc0_old_parchment_alpha.png")
	const INK := Color("#4a2f1c")

	var rule_y := -1.0

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_texture_rect_region(WOOD_TRIM, rect.grow(8.0), Rect2(0, 0, 512, 512),
				Color(0.62, 0.50, 0.34))
		draw_rect(rect.grow(8.0), GameState.COL_WOOD_DARK, false, 3.0)
		draw_texture_rect_region(PARCHMENT, rect, Rect2(0, 0, 640, 480), Color(1, 1, 1))
		draw_rect(rect, Color(GameState.COL_GOLD, 0.55), false, 2.0)
		if rule_y > 0.0:
			draw_line(Vector2(36.0, rule_y), Vector2(size.x - 36.0, rule_y + 0.8),
					Color(INK, 0.6), 1.2, true)
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y),
				Vector2(rect.position.x, rect.end.y), rect.end]:
			draw_circle(corner, 3.5, GameState.COL_GOLD)
			draw_circle(corner, 1.8, GameState.COL_WOOD_DARK)
