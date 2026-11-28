extends Node2D
## Scrollable side-view castle map. A CC0 castle illustration repeats behind the keep;
## the 50 basement chambers and the three upper rooms are doors inside that castle.
## The knight travels through them in order. Boss chambers have wider doors.

const CASTLE_TEXTURE_PATH := "res://assets/textures/castle/cc0_castle_side_view.png"
const MAP_TOP := 72.0
const ABOVE_ROW := 72.0
const BASEMENT_GAP := 18.0
const ROOM_ROW := 30.0
const KEEP_LEFT := 296.0
const KEEP_RIGHT := 856.0
const CENTER_X := 576.0
const LANES: Array[float] = [0.0, -78.0, 78.0, -42.0, 42.0]
## Rooms above the basements have fixed names.
const ABOVE_FLOORS := {52: "Throne Room", 51: "Royal Gallery", 0: "Mirror Hall"}
const GROUND_Y := MAP_TOP + 2.5 * ABOVE_ROW

@onready var camera: ShakeCamera = $Camera2D
@onready var icon: Actor = $KnightIcon
@onready var king_icon: Actor = $KingIcon
@onready var trail: CPUParticles2D = $KnightIcon/Trail
@onready var floor_label: Label = $UI/FloorLabel
@onready var title_label: Label = $UI/Title
@onready var banner: Label = $UI/Banner
@onready var hint: Label = $UI/Hint

var _castle_tex: Texture2D
var _from := 0
var _to := 1
var _tween: Tween
var _done := false
var _t := 0.0


func _ready() -> void:
	if ResourceLoader.exists(CASTLE_TEXTURE_PATH):
		_castle_tex = load(CASTLE_TEXTURE_PATH) as Texture2D
	_from = GameState.normalize_floor(GameState.current_floor)
	_to = GameState.normalize_floor(GameState.target_floor)
	if _from == _to:
		_from = 0 if GameState.is_dungeon_floor(_to) else _to
	icon.position = floor_pos(_from)
	king_icon.visible = _to > GameState.DEEPEST_FLOOR and _from >= 0   # The king climbs with the knight.
	king_icon.position = icon.position + Vector2(-26, 0)
	camera.position = Vector2(CENTER_X, _camera_y(icon.position.y))
	banner.modulate.a = 0.0
	title_label.text = "THE CASTLE  ·  50 CHAMBERS"
	hint.text = "Space / K — hurry along"
	_travel()


## Position of a chamber door. Dungeon chambers descend in a slight zigzag inside the keep.
func floor_pos(f: int) -> Vector2:
	if GameState.is_dungeon_floor(f):
		var y := GROUND_Y + BASEMENT_GAP + (f - 1) * ROOM_ROW + ROOM_ROW * 0.5
		return Vector2(CENTER_X + LANES[f % LANES.size()], y)
	if f == GameState.GROUND_FLOOR:
		return Vector2(CENTER_X, GROUND_Y)
	return Vector2(CENTER_X, MAP_TOP + (GameState.TOP_FLOOR - f) * ABOVE_ROW + ABOVE_ROW * 0.5)


## Boss doors are deliberately a little wider than ordinary chamber doors.
func door_rect(f: int) -> Rect2:
	var p := floor_pos(f)
	var size := Vector2(38, 20)
	if GameState.is_boss_floor(f):
		size = Vector2(58, 28)
	elif not GameState.is_dungeon_floor(f):
		size = Vector2(120, 46)
	return Rect2(p - size * 0.5, size)


func _map_bottom() -> float:
	return floor_pos(GameState.DEEPEST_FLOOR).y + ROOM_ROW * 0.5 + 36.0


func _camera_y(y: float) -> float:
	return clampf(y, 324.0, _map_bottom() - 324.0)


func _travel() -> void:
	var dist := absi(_to - _from)
	var bounce_back := _from >= GameState.DEEPEST_FLOOR and _to == GameState.GROUND_FLOOR
	var quick := dist == 1 and GameState.is_dungeon_floor(_to)
	var dur := 0.55 if quick else clampf(0.7 + dist * 0.09, 0.9, 2.2)
	await get_tree().create_timer(0.15 if quick else 0.35).timeout
	icon.play("run")
	king_icon.play("run")
	trail.emitting = true
	_tween = create_tween()
	if bounce_back:
		_show_banner("BOUNCE BACK!")
		GameState.play_sfx("perfect", false, -4.0)
		_tween.tween_property(icon, "position", floor_pos(_to), 1.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)
	else:
		GameState.play_sfx("swing", false, -10.0)
		_tween.tween_property(icon, "position", floor_pos(_to), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween.finished
	trail.emitting = false
	icon.play("idle")
	king_icon.play("idle")
	GameState.shake(10.0 if bounce_back else 4.0)
	GameState.play_sfx("bounce", false)
	FX.burst(self, icon.position, GameState.COL_GOLD, 24, 180.0, 0.5, 3.0)
	floor_label.text = GameState.floor_title(_to)
	if GameState.is_chapter_start(_to):
		_show_banner("CHAPTER %d" % GameState.chapter_number(_to))
	elif not bounce_back:
		_show_banner(GameState.floor_short(_to))
	await get_tree().create_timer(0.6 if quick and not GameState.is_chapter_start(_to) else 1.1).timeout
	_done = true
	GameState.arrive()


func _show_banner(text: String) -> void:
	banner.text = text
	banner.scale = Vector2(1.5, 1.5)
	var t := create_tween()
	t.tween_property(banner, "modulate:a", 1.0, 0.12)
	t.parallel().tween_property(banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.9)
	t.tween_property(banner, "modulate:a", 0.0, 0.4)


func _unhandled_input(event: InputEvent) -> void:
	if not _tween or not _tween.is_running():
		return
	var hurry := event.is_action_pressed("ui_accept") or event.is_action_pressed("shield") or event.is_action_pressed("jump")
	if event is InputEventMouseButton:
		hurry = hurry or (event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if hurry:
		_tween.set_speed_scale(4.0)


func _process(delta: float) -> void:
	_t += delta
	king_icon.position = king_icon.position.lerp(icon.position + Vector2(-26, 4), minf(delta * 10.0, 1.0))
	camera.position.y = _camera_y(icon.position.y)
	if not _done:
		floor_label.text = GameState.floor_title(_nearest_floor(icon.position.y))
	queue_redraw()


func _nearest_floor(y: float) -> int:
	var best := GameState.GROUND_FLOOR
	var best_d := INF
	for f in _route_floors():
		var d := absf(floor_pos(f).y - y)
		if d < best_d:
			best_d = d
			best = f
	return best


func _route_floors() -> Array[int]:
	## The knight visits every door in order: 52, 51, 0, then 1..50.
	var route: Array[int] = [GameState.TOP_FLOOR, 51, GameState.GROUND_FLOOR]
	for d in range(1, GameState.DEEPEST_FLOOR + 1):
		route.append(d)
	return route


# -----------------------------------------------------------------------------
#  Castle drawing: CC0 illustration behind a lit keep, 53 doors inside it.
# -----------------------------------------------------------------------------
func _draw() -> void:
	var gold := GameState.COL_GOLD
	var font := UiKit.font()
	var bottom := _map_bottom()
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)

	# The CC0 castle illustration fills the screen and drifts slowly with the camera.
	# It is drawn at its own aspect ratio, slightly taller than the viewport, so parallax
	# never reveals a gap at the top or bottom while scrolling.
	if _castle_tex != null:
		var src := _castle_tex.get_size()
		var art_h := src.y * 1152.0 / maxf(1.0, src.x)
		var scroll := maxf(0.0, camera.position.y - 324.0)
		var view_top := scroll - scroll * 0.08
		draw_texture_rect(_castle_tex, Rect2(0, view_top, 1152, art_h),
				false, Color(0.46, 0.40, 0.32, 0.94))
	else:
		draw_rect(Rect2(0, 0, 1152, bottom), GameState.COL_BG)
		for x: float in [140.0, 268.0, 884.0, 1012.0]:
			draw_rect(Rect2(x, MAP_TOP - 40.0, 84.0, bottom - MAP_TOP + 40.0), GameState.COL_STONE_DARK)
	draw_rect(Rect2(0, 0, 1152, bottom), Color(0.05, 0.04, 0.03, 0.30))

	# Central keep: dim stone courses make the doors readable over any illustration.
	var keep := Rect2(KEEP_LEFT, MAP_TOP - 20.0, KEEP_RIGHT - KEEP_LEFT, bottom - MAP_TOP + 40.0)
	draw_rect(keep, Color(0.08, 0.06, 0.04, 0.78))
	var course_y := keep.position.y
	while course_y < keep.end.y:
		draw_line(Vector2(keep.position.x, course_y), Vector2(keep.end.x, course_y), Color(GameState.COL_STONE, 0.16), 1.0)
		course_y += 24.0
	draw_rect(Rect2(KEEP_LEFT, keep.position.y, 18.0, keep.size.y), Color(GameState.COL_STONE_DARK, 0.95))
	draw_rect(Rect2(KEEP_RIGHT - 18.0, keep.position.y, 18.0, keep.size.y), Color(GameState.COL_STONE_DARK, 0.95))
	var cog_x := KEEP_LEFT
	while cog_x < KEEP_RIGHT - 20.0:
		draw_rect(Rect2(cog_x, MAP_TOP - 42.0, 26.0, 22.0), GameState.COL_STONE_DARK)
		cog_x += 36.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(KEEP_LEFT - 16.0, MAP_TOP - 20.0), Vector2(CENTER_X, MAP_TOP - 78.0),
		Vector2(KEEP_RIGHT + 16.0, MAP_TOP - 20.0)]), GameState.COL_STONE_DARK)
	draw_polyline(PackedVector2Array([
		Vector2(KEEP_LEFT - 16.0, MAP_TOP - 20.0), Vector2(CENTER_X, MAP_TOP - 78.0),
		Vector2(KEEP_RIGHT + 16.0, MAP_TOP - 20.0)]), GameState.COL_STONE, 3.0)

	# The route from one chamber to the next: an unbroken descent, never a random house.
	var route := _route_floors()
	for i in range(1, route.size()):
		var a := floor_pos(route[i - 1])
		var b := floor_pos(route[i])
		draw_line(a, b, Color(gold, 0.28), 3.0)
		draw_line(a, b, Color(GameState.COL_STONE, 0.55), 1.0)

	# Chapter banners hang outside the keep.
	for i in 5:
		var z := GameState.ZONES[i]
		var p := floor_pos(1 + i * 10)
		MedievalScenery.banner(self, KEEP_LEFT - 64.0, p.y - 16.0, 36.0, 46.0,
				Color("#6d2420").lerp(gold, i * 0.05))
		draw_string(font, Vector2(32, p.y + 4.0), z["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
				Color(GameState.COL_TEXT, 0.7))

	# The two upper rooms, the mirror hall, then all 50 dungeon chambers.
	for f: int in [GameState.TOP_FLOOR, 51, GameState.GROUND_FLOOR]:
		_draw_door(f, pulse, font, 0)
	var cleared_depth := 0
	if GameState.is_dungeon_floor(_from):
		cleared_depth = GameState.DEEPEST_FLOOR if _to == GameState.GROUND_FLOOR else _from
	elif _from > GameState.DEEPEST_FLOOR:
		cleared_depth = GameState.DEEPEST_FLOOR
	for d in range(1, GameState.DEEPEST_FLOOR + 1):
		_draw_door(d, pulse, font, cleared_depth)

	# Knight highlight and outer trim.
	draw_circle(icon.position, 17.0, Color(gold, 0.15 + 0.10 * pulse))
	draw_arc(icon.position, 17.0, 0.0, TAU, 24, Color(gold, 0.75), 2.0)
	draw_rect(Rect2(KEEP_LEFT - 6.0, MAP_TOP - 26.0, keep.size.x + 12.0, keep.size.y + 12.0),
			Color(gold, 0.18), false, 2.0)


func _draw_door(f: int, pulse: float, font: Font, cleared_depth: int) -> void:
	var gold := GameState.COL_GOLD
	var r := door_rect(f)
	var boss := GameState.is_boss_floor(f)
	var target := f == _to
	var cleared := GameState.is_dungeon_floor(f) and f <= cleared_depth
	var solid_gold := Color(gold.r, gold.g, gold.b, 1.0)
	var wood := GameState.COL_WOOD_DARK
	var outline := Color(GameState.COL_STONE, 0.9)
	if boss:
		wood = wood.lerp(GameState.COL_RED, 0.35)
		outline = Color(GameState.COL_RED, 0.9)
	if cleared:
		wood = wood.lerp(solid_gold, 0.16)
	if target:
		wood = wood.lerp(solid_gold, 0.30)
		outline = gold
		_draw_arched_shape(r.grow(6.0 + 2.0 * pulse), Color(gold, 0.07 + 0.05 * pulse),
				Color(gold, 0.45), 2.0)
	_draw_timber_door(r, wood, outline, 3.0 if target else 2.0, boss)

	var label: String
	var col := Color(GameState.COL_TEXT, 0.62)
	if not GameState.is_dungeon_floor(f):
		label = ABOVE_FLOORS[f]
	elif boss:
		label = "BOSS  ·  " + String(GameState.ZONES[GameState.zone_index(f)]["boss"])
		col = Color(GameState.COL_RED, 0.95)
	elif GameState.is_chapter_start(f):
		label = String(GameState.ZONES[GameState.zone_index(f)]["name"])
	else:
		label = str(f)
	if cleared:
		col = Color(gold, 0.7)
	if target:
		col = gold
	draw_string(font, Vector2(r.end.x + 10.0, r.position.y + r.size.y * 0.8), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)


## Shared arched outline, used for the stone surround, the door leaf and its glow.
func _draw_arched_shape(rect: Rect2, fill: Color, outline: Color, width: float) -> void:
	var radius := minf(rect.size.x * 0.5, rect.size.y * 0.55)
	var center := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + radius)
	var points := PackedVector2Array()
	points.append(Vector2(rect.position.x, rect.end.y))
	points.append(Vector2(rect.position.x, center.y))
	for i in 15:
		var a := PI + PI * float(i) / 14.0
		points.append(center + Vector2(cos(a), sin(a)) * radius)
	points.append(Vector2(rect.end.x, rect.end.y))
	draw_colored_polygon(points, fill)
	draw_arc(center, radius, PI, TAU, 24, outline, width, true)
	draw_line(Vector2(rect.position.x, center.y), Vector2(rect.position.x, rect.end.y), outline, width, true)
	draw_line(Vector2(rect.end.x, center.y), Vector2(rect.end.x, rect.end.y), outline, width, true)
	draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.end.y), outline, width, true)


## A closed timber door: stone jamb, inset planks, iron straps, studs and a ring handle.
func _draw_timber_door(r: Rect2, wood: Color, outline: Color, width: float, boss: bool) -> void:
	_draw_arched_shape(r.grow(3.0), Color(GameState.COL_STONE_DARK, 0.95),
			Color(GameState.COL_STONE, 0.55), 1.0)
	_draw_arched_shape(r.grow(1.0), Color(GameState.COL_WOOD_DARK, 0.95), outline, width)
	var leaf := r.grow(-maxf(2.0, r.size.x * 0.07))
	_draw_arched_shape(leaf, wood, Color(outline, 0.8), maxf(1.0, width - 1.0))

	# Stone threshold under the door.
	var sill := Rect2(r.position.x - 4.0, r.end.y - 1.0, r.size.x + 8.0, 4.0)
	draw_rect(sill, GameState.COL_STONE_DARK)
	draw_line(Vector2(sill.position.x, sill.position.y), Vector2(sill.end.x, sill.position.y),
			Color(GameState.COL_STONE, 0.75), 1.0, true)

	# Vertical plank seams; two seams on wide doors, one on small chambers.
	var plank_count := 3 if r.size.x >= 52.0 else 2
	var seam_top := leaf.position.y + maxf(3.0, leaf.size.y * 0.25)
	for i in range(1, plank_count):
		var x := leaf.position.x + leaf.size.x * float(i) / float(plank_count)
		draw_line(Vector2(x, seam_top), Vector2(x + 0.8, leaf.end.y - 1.0),
				Color(GameState.COL_WOOD_DARK, 0.8), 1.0, true)

	# Iron straps with rivets; boss doors get an amber strap and a second hinge.
	var strap_col := Color(GameState.COL_STEEL, 0.85)
	if boss:
		strap_col = Color(GameState.COL_EMBER, 0.9)
	var strap_count := 2 if r.size.y >= 26.0 else 1
	for i in strap_count:
		var sy := leaf.position.y + leaf.size.y * (0.34 + 0.34 * float(i))
		var strap := Rect2(leaf.position.x + 1.0, sy, leaf.size.x - 2.0,
				maxf(2.0, leaf.size.y * 0.11))
		draw_rect(strap, Color(GameState.COL_WOOD_DARK, 0.9))
		var mid_y := strap.get_center().y
		draw_line(Vector2(strap.position.x, mid_y), Vector2(strap.end.x, mid_y),
				strap_col, 1.0, true)
		var stud_r := maxf(1.0, leaf.size.y * 0.06)
		draw_circle(Vector2(leaf.position.x + 4.0, mid_y), stud_r, strap_col)
		draw_circle(Vector2(leaf.end.x - 4.0, mid_y), stud_r, strap_col)

	# Ring handle on the latch side.
	var handle_r := maxf(2.2, leaf.size.y * 0.13)
	var handle := Vector2(leaf.end.x - maxf(5.0, leaf.size.x * 0.18),
			leaf.position.y + leaf.size.y * 0.66)
	draw_circle(handle, handle_r, Color(outline, 0.95))
	draw_circle(handle, maxf(0.9, handle_r * 0.42), Color(GameState.COL_WOOD_DARK, 0.95))

	# Keystone makes the arch read as masonry rather than a free-floating semicircle.
	var cx := r.position.x + r.size.x * 0.5
	var keystone := PackedVector2Array([
		Vector2(cx - 4.0, r.position.y - 1.0), Vector2(cx + 4.0, r.position.y - 1.0),
		Vector2(cx + 3.0, r.position.y + 5.0), Vector2(cx - 3.0, r.position.y + 5.0)])
	draw_colored_polygon(keystone, Color(GameState.COL_STONE, 0.9))
	var outline_points := keystone.duplicate()
	outline_points.append(keystone[0])
	draw_polyline(outline_points, Color(GameState.COL_STONE_DARK, 0.85), 1.0, true)
