class_name ShopPanel
extends PanelContainer
## Magazinul Regal (de pe ecranul de acasă).
##  - SCUTURI: țin ridicate mai mult (fereastră de parry mai lungă, cooldown mai scurt)
##  - ARMURI: doar cosmetice
## Monedele se câștigă după fiecare etaj curățat (GameState.floor_reward).

signal closed
signal equipped_changed

var _coins_label: Label
var _stats_label: Label
var _rows: Dictionary = {}   # id -> Button


func _ready() -> void:
	var view := get_viewport_rect().size
	position = Vector2(24, 20)
	size = Vector2(view.x - 48.0, view.y - 40.0)
	custom_minimum_size = size
	add_theme_stylebox_override("panel", UiKit.panel_style(GameState.COL_GOLD, 0.97))
	_build()
	visible = false
	GameState.coins_changed.connect(func(_c: int): _refresh())


func open() -> void:
	_refresh()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	var first: Button = _rows.get(GameState.equipped_shield)
	if first:
		first.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := UiKit.label("ROYAL SHOP", 30, GameState.COL_GOLD, 7)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_coin_icon())
	_coins_label = UiKit.label("0", 26, GameState.COL_GOLD, 6)
	header.add_child(_coins_label)

	var sub := UiKit.label("Clear a floor to earn coins. Shields hold longer; armor and charms trade speed, safety and coin gain.",
			14, Color(GameState.COL_TEXT, 0.8), 3)
	root.add_child(sub)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)
	cols.add_child(_column_scroll("SHIELDS  ·  hold longer", GameState.SHIELDS, "shield"))
	cols.add_child(_column_scroll("ARMORS  ·  look and trade-offs", GameState.ARMORS, "armor"))
	cols.add_child(_column_scroll("CHARMS  ·  one at a time", GameState.CHARMS, "charm"))

	_stats_label = UiKit.label("", 14, GameState.COL_GOLD, 4)
	root.add_child(_stats_label)

	var back := IconButton.make("BACK", "home", GameState.COL_EMBER, 18)
	back.custom_minimum_size = Vector2(180, 44)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.pressed.connect(close)
	root.add_child(back)


func _column_scroll(title: String, items: Array[Dictionary], kind: String) -> ScrollContainer:
	## Long catalogs stay inside the panel; each column scrolls on its own.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 80)
	scroll.add_child(_column(title, items, kind))
	return scroll


func _column(title: String, items: Array[Dictionary], kind: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	col.add_child(UiKit.label(title, 17, GameState.COL_EMBER, 4))
	for it in items:
		col.add_child(_row(it, kind))
	return col


func _row(it: Dictionary, kind: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size = Vector2(0, 42)
	# previzualizare
	var preview: Control
	if kind == "shield":
		var si := ShieldIcon.new()
		si.color = it["color"]
		preview = si
	else:
		var tr := TextureRect.new()
		var look := String(it.get("look", "coin"))
		var frames := SpriteLib.frames(look)
		tr.texture = frames.get_frame_texture("idle", 0)
		tr.self_modulate = it.get("tint", GameState.COL_GOLD)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview = tr
	preview.custom_minimum_size = Vector2(34, 44)
	row.add_child(preview)
	# nume + descriere
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	info.add_child(UiKit.label(String(it["name"]), 16, GameState.COL_TEXT, 3))
	var desc := UiKit.label(String(it["desc"]), 12, Color(GameState.COL_TEXT, 0.65), 2)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	row.add_child(info)
	# buton: BUY / EQUIP / EQUIPPED
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(112, 36)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiKit.style_button(btn, GameState.COL_GOLD, 15)
	var id := String(it["id"])
	btn.pressed.connect(_on_item_pressed.bind(id))
	row.add_child(btn)
	_rows[id] = btn
	return row


func _on_item_pressed(id: String) -> void:
	if GameState.owns(id):
		GameState.equip(id)
	elif not GameState.buy(id):
		GameState.play_sfx("hit", false, -12.0)
		return
	_refresh()
	equipped_changed.emit()


func _refresh() -> void:
	_coins_label.text = str(GameState.coins)
	var s := GameState.combat_stats()
	_stats_label.text = "CURRENT: parry %.3fs  ·  perfect %.3fs  ·  recover %.2fs  ·  speed %d%%  ·  coins %d%%" % [
		float(s["window"]), float(s["perfect"]), float(s["cooldown"]),
		roundi(float(s["speed_mult"]) * 100.0), roundi(float(s["coin_mult"]) * 100.0)]
	for id: String in _rows:
		var btn: Button = _rows[id]
		var it := GameState.item_data(id)
		if GameState.is_equipped(id):
			btn.text = "EQUIPPED"
			btn.disabled = true
		elif GameState.owns(id):
			btn.text = "EQUIP"
			btn.disabled = false
		else:
			var price := int(it["price"])
			btn.text = "BUY  %d" % price
			btn.disabled = GameState.coins < price


func _coin_icon() -> TextureRect:
	return UiKit.coin_icon(Vector2(32, 32))


## Iconiță de scut desenată (culoarea scutului din catalog).
class ShieldIcon extends Control:
	var color := Color.WHITE

	func _draw() -> void:
		var c := size * 0.5
		var w := 30.0
		var h := 38.0
		var pts := PackedVector2Array([
			c + Vector2(-w * 0.5, -h * 0.5), c + Vector2(w * 0.5, -h * 0.5),
			c + Vector2(w * 0.5, h * 0.05), c + Vector2(0, h * 0.5), c + Vector2(-w * 0.5, h * 0.05)])
		draw_colored_polygon(pts, color.darkened(0.35))
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.72)
		draw_colored_polygon(inner, color)
		pts.append(pts[0])
		draw_polyline(pts, Color.BLACK, 2.0)
		draw_rect(Rect2(c + Vector2(-2, -h * 0.32), Vector2(4, h * 0.6)), color.darkened(0.5))
