class_name UiKit
extends RefCounted
## Stiluri comune pentru UI (butoane din lemn și pergament, panouri, etichete).

const FONT_PATH := "res://assets/fonts/MedievalSharp.ttf"
const PRESS_SFX_META := "ui_press_sfx_bound"
static var _font: Font


static func font() -> Font:
	## Același font pentru etichetele desenate manual și pentru cele din project settings.
	if _font == null:
		_font = load(FONT_PATH) as Font
	return _font


static func bind_press_sfx(btn: Button) -> void:
	## One soft foley click for every real UI button, regardless of how it was built.
	if btn.has_meta(PRESS_SFX_META):
		return
	btn.set_meta(PRESS_SFX_META, true)
	btn.pressed.connect(func(): GameState.play_sfx("blip", false, -14.0))


static func style_button(btn: Button, accent: Color = GameState.COL_EMBER, font_size: int = 20) -> void:
	bind_press_sfx(btn)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", GameState.COL_TEXT)
	btn.add_theme_color_override("font_hover_color", GameState.COL_GOLD)
	btn.add_theme_color_override("font_focus_color", GameState.COL_GOLD)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.51, 0.43))
	btn.add_theme_stylebox_override("normal", _box(Color(0.13, 0.09, 0.05, 0.94), Color(accent, 0.75), 2))
	btn.add_theme_stylebox_override("hover", _box(Color(0.22, 0.14, 0.07, 0.96), GameState.COL_GOLD, 3))
	btn.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), GameState.COL_GOLD, 2))
	btn.add_theme_stylebox_override("pressed", _box(Color(0.30, 0.18, 0.08, 0.96), GameState.COL_PARCHMENT, 3))
	btn.add_theme_stylebox_override("disabled", _box(Color(0.10, 0.08, 0.05, 0.85), Color(0.32, 0.28, 0.22), 2))


static func panel_style(border: Color = GameState.COL_EMBER, bg_alpha: float = 0.95) -> StyleBoxFlat:
	var sb := _box(Color(0.10, 0.07, 0.04, bg_alpha), border, 3)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(border, 0.25)
	sb.shadow_size = 12
	return sb


static func label(text: String, font_size: int, color: Color, outline: int = 5) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Iconița monedei; mouse_filter-ul rămâne la latitudinea apelantului.
static func coin_icon(min_size: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = SpriteLib.texture("oga_icons/I_GoldCoin_16.png")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = min_size
	return tr


static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb
