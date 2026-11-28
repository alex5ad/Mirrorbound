class_name InkButton
extends Button
## A menu choice drawn as pen-and-ink on parchment.
## There is no button panel: a neat hand-inked frame, one small doodle and the
## label are painted in _draw(). The Button node only supplies focus, keyboard
## activation and the pressed signal.

@export_enum("none", "play", "pause", "home", "new", "shop", "tips") var doodle: String = "none":
	set(v):
		doodle = v
		queue_redraw()
@export var ink_color := Color("#2b1d12")
@export var accent_color := Color("#8c5a2b")
@export var ink_size: int = 20

const DEFAULT_INK := Color("#2b1d12")
const GUTTER := 38.0

var _hovered := false
var _last_state := ""


func _ready() -> void:
	UiKit.bind_press_sfx(self)


static func make(text_value: String, kind: String, accent: Color = GameState.COL_GOLD,
		font_size: int = 20) -> InkButton:
	var b := InkButton.new()
	b.text = text_value
	b.doodle = kind
	b.ink_color = DEFAULT_INK
	b.accent_color = accent
	b.ink_size = font_size
	b.custom_minimum_size = Vector2(300, 46)
	b.focus_mode = Control.FOCUS_ALL
	# Suppress the engine's filled panel and label; _draw() paints everything.
	var blank := StyleBoxEmpty.new()
	for state in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, blank)
	for color_name in ["font_color", "font_hover_color", "font_focus_color",
			"font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(color_name, Color(0, 0, 0, 0))
	b.mouse_entered.connect(func(): b._hovered = true)
	b.mouse_exited.connect(func(): b._hovered = false)
	return b


func _process(_delta: float) -> void:
	# Repaint only when the label or an interaction state actually changes.
	var state := "%s|%d|%d|%d|%d" % [text, int(disabled), int(has_focus()), int(button_pressed), int(_hovered)]
	if state != _last_state:
		_last_state = state
		queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size).grow(-4.0)
	if box.size.x <= 16.0 or box.size.y <= 10.0:
		return
	var fade := 0.42 if disabled else 1.0
	var ink := Color(ink_color)
	ink.a *= fade
	var accent := Color(accent_color)
	accent.a *= fade
	var active := not disabled and (_hovered or has_focus() or button_pressed)

	_draw_frame(box, ink)
	_draw_doodle(box, ink, fade)
	# A small mark in the right gutter balances the doodle on wide menu rows.
	if box.size.x > 120.0:
		draw_line(Vector2(box.end.x - 20.0, box.get_center().y),
				Vector2(box.end.x - 13.0, box.get_center().y), Color(accent, 0.32 * fade), 1.0, true)
	_draw_label(box, ink, accent, active, fade)


func _draw_frame(rect: Rect2, color: Color) -> void:
	## Four straight-ish pen strokes with tiny corner gaps, not a UI panel.
	var seed := float(hash(doodle + text) % 200) * 0.031
	var j := sin(seed) * 0.8
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	draw_line(Vector2(x0 + 4.0, y0), Vector2(x1 - 4.0, y0 + j), color, 1.5, true)
	draw_line(Vector2(x1, y0 + 4.0), Vector2(x1 + j, y1 - 4.0), color, 1.5, true)
	draw_line(Vector2(x1 - 4.0, y1), Vector2(x0 + 4.0, y1 - j), color, 1.5, true)
	draw_line(Vector2(x0, y1 - 4.0), Vector2(x0 - j, y0 + 4.0), color, 1.5, true)


func _draw_doodle(rect: Rect2, ink: Color, fade: float) -> void:
	var c := Vector2(rect.position.x + 19.0, rect.get_center().y)
	match doodle:
		"play":
			draw_polyline(PackedVector2Array([
				c + Vector2(-5, -7), c + Vector2(7, 0),
				c + Vector2(-5, 7), c + Vector2(-5, -7)]), ink, 1.5, true)
		"pause":
			draw_line(c + Vector2(-5, -7), c + Vector2(-5, 7), ink, 2.2, true)
			draw_line(c + Vector2(2, -7), c + Vector2(2, 7), ink, 2.2, true)
		"home":
			draw_polyline(PackedVector2Array([
				c + Vector2(-7, 0), c, c + Vector2(7, 0)]), ink, 1.5, true)
			draw_rect(Rect2(c + Vector2(-5, 0), Vector2(10, 7)), ink, false, 1.5, true)
		"new":
			draw_line(c + Vector2(-6, 6), c + Vector2(5, -6), ink, 1.6, true)
			draw_line(c + Vector2(-3, -6), c + Vector2(5, 6), Color(ink, 0.8 * fade), 1.3, true)
			draw_circle(c + Vector2(-6, 6), 1.4, ink)
		"shop":
			draw_arc(c + Vector2(0, 3), 6.0, 0.0, TAU, 14, ink, 1.4, true)
			draw_arc(c + Vector2(0, -4), 4.5, 0.0, TAU, 12, Color(ink, 0.8 * fade), 1.2, true)
		"tips":
			draw_arc(c + Vector2(0, -4), 4.0, 0.0, TAU, 12, ink, 1.4, true)
			draw_line(c + Vector2(0, 0), c + Vector2(0, 7), ink, 1.4, true)
			draw_line(c + Vector2(-4, 8), c + Vector2(4, 8), ink, 1.4, true)
		_:
			draw_line(c + Vector2(-6, 0), c + Vector2(6, 0), ink, 1.4, true)
			draw_line(c + Vector2(0, -6), c + Vector2(0, 6), ink, 1.4, true)


func _draw_label(box: Rect2, ink: Color, accent: Color, active: bool, fade: float) -> void:
	var font := UiKit.font()
	if font == null or text.is_empty():
		return
	var fsize := ink_size
	var max_width := box.size.x - GUTTER * 2.0
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	if tw > max_width:
		fsize = maxi(11, int(float(fsize) * max_width / tw))
		tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var x := box.position.x + GUTTER + (max_width - tw) * 0.5
	# draw_string() takes a baseline, not a top-left corner. MedievalSharp has a
	# tall ascent and short capitals, so the baseline sits well below centre.
	var y := box.get_center().y + fsize * 0.4
	# Faint bleed into the paper, then the dark nib stroke on top.
	draw_string(font, Vector2(x + 0.6, y + 0.7), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			fsize, Color(ink, 0.20 * fade))
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)
	if active:
		draw_line(Vector2(x, y + 2.0), Vector2(x + tw, y + 2.0),
				Color(accent, 0.7 * fade), 1.2, true)
