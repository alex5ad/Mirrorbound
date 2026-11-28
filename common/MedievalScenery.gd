class_name MedievalScenery
extends RefCounted
## Procedural stone, wood, torch and banner drawing shared by the castle scenes.
## Everything is plain CanvasItem drawing so it stays cheap on the Web renderer.

const STONE_TILES := preload("res://assets/textures/medieval/stone_tiles.png")


static func stone_wall(canvas: CanvasItem, rect: Rect2, brick_w: float = 48.0, brick_h: float = 24.0,
		base: Color = GameState.COL_STONE) -> void:
	canvas.draw_rect(rect, GameState.COL_STONE_DARK)
	# CC0 tileable castle stone (txturs). Drawn in whole-sheet blocks so the tiling
	# stays seamless; edge blocks are clipped with draw_texture_rect_region.
	var tex := STONE_TILES as Texture2D
	if tex != null:
		var ts := tex.get_size()
		var tx := rect.position.x
		while tx < rect.end.x:
			var ty := rect.position.y
			while ty < rect.end.y:
				var w := mini(ts.x, rect.end.x - tx)
				var h := mini(ts.y, rect.end.y - ty)
				canvas.draw_texture_rect_region(tex, Rect2(tx, ty, w, h), Rect2(0, 0, w, h),
						Color(1.0, 0.95, 0.86))
				ty += ts.y
			tx += ts.x
	var row := 0
	var y := rect.position.y
	while y < rect.end.y:
		var offset := brick_w * 0.5 if row % 2 == 1 else 0.0
		var x := rect.position.x - offset
		var col := 0
		while x < rect.end.x:
			var r := Rect2(x, y, brick_w, brick_h).intersection(rect)
			if r.has_area():
				var variation := absf(sin(float(row * 17 + col * 31))) * 0.14 - 0.07
				canvas.draw_rect(r, Color(base.lightened(variation), 0.18))
				canvas.draw_rect(r, Color(GameState.COL_STONE_DARK, 0.9), false, 1.0)
				canvas.draw_line(Vector2(r.position.x + 2.0, r.position.y + 1.0),
						Vector2(r.end.x - 2.0, r.position.y + 1.0), Color(base.lightened(0.16), 0.45), 1.0)
			x += brick_w
			col += 1
		y += brick_h
		row += 1


static func stone_floor(canvas: CanvasItem, rect: Rect2, tile: float = 32.0,
		base: Color = GameState.COL_STONE) -> void:
	canvas.draw_rect(rect, GameState.COL_STONE_DARK)
	var row := 0
	var y := rect.position.y
	while y < rect.end.y:
		var offset := tile * 0.5 if row % 2 == 1 else 0.0
		var x := rect.position.x - offset
		var col := 0
		while x < rect.end.x:
			var r := Rect2(x + 1.0, y + 1.0, tile - 2.0, tile - 2.0).intersection(rect)
			if r.has_area():
				var variation := absf(sin(float(row * 23 + col * 11))) * 0.1 - 0.05
				canvas.draw_rect(r, base.lightened(variation))
				canvas.draw_line(Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y),
						Color(GameState.COL_STONE_DARK, 0.6), 1.0)
			x += tile
			col += 1
		y += tile
		row += 1


static func wood_planks(canvas: CanvasItem, rect: Rect2, plank_h: float = 24.0,
		base: Color = GameState.COL_WOOD) -> void:
	canvas.draw_rect(rect, GameState.COL_WOOD_DARK)
	var i := 0
	var y := rect.position.y
	while y < rect.end.y:
		var h := mini(plank_h, rect.end.y - y)
		var r := Rect2(rect.position.x, y, rect.size.x, h)
		canvas.draw_rect(r, base.lightened(absf(sin(float(i * 13))) * 0.1 - 0.05))
		canvas.draw_line(Vector2(r.position.x, r.end.y - 1.0), Vector2(r.end.x, r.end.y - 1.0),
				GameState.COL_WOOD_DARK, 2.0)
		canvas.draw_line(Vector2(r.position.x + 6.0, y + h * 0.35), Vector2(r.end.x - 10.0, y + h * 0.35),
				Color(GameState.COL_WOOD_DARK, 0.35), 1.0)
		y += plank_h
		i += 1


static func wood_beam(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, GameState.COL_WOOD)
	canvas.draw_rect(rect, GameState.COL_WOOD_DARK, false, 2.0)
	canvas.draw_line(rect.position + Vector2(2.0, 2.0), Vector2(rect.end.x - 2.0, rect.position.y + 2.0),
			Color(GameState.COL_PARCHMENT, 0.12), 1.0)


static func torch(canvas: CanvasItem, pos: Vector2, t: float = 0.0, scale: float = 1.0) -> void:
	var flicker := 0.85 + 0.15 * sin(t * 9.0 + pos.x)
	canvas.draw_circle(pos + Vector2(0.0, -6.0 * scale), 22.0 * scale, Color(GameState.COL_TORCH, 0.05 * flicker))
	canvas.draw_circle(pos + Vector2(0.0, -6.0 * scale), 12.0 * scale, Color(GameState.COL_TORCH, 0.1 * flicker))
	canvas.draw_rect(Rect2(pos.x - 3.0 * scale, pos.y, 6.0 * scale, 16.0 * scale), GameState.COL_WOOD_DARK)
	canvas.draw_rect(Rect2(pos.x - 5.0 * scale, pos.y + 13.0 * scale, 10.0 * scale, 3.0 * scale), GameState.COL_STONE_DARK)
	var tip := pos.y - 16.0 * scale - 3.0 * scale * sin(t * 11.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(pos.x - 5.0 * scale, pos.y - 2.0 * scale),
		Vector2(pos.x - 3.0 * scale, tip + 6.0 * scale),
		Vector2(pos.x, tip),
		Vector2(pos.x + 3.0 * scale, tip + 6.0 * scale),
		Vector2(pos.x + 5.0 * scale, pos.y - 2.0 * scale),
	]), Color(GameState.COL_TORCH, 0.95))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(pos.x - 2.0 * scale, pos.y - 3.0 * scale),
		Vector2(pos.x, tip + 5.0 * scale),
		Vector2(pos.x + 2.0 * scale, pos.y - 3.0 * scale),
	]), Color(GameState.COL_GOLD, 0.9))


static func banner(canvas: CanvasItem, x: float, y: float, width: float, height: float,
		cloth: Color = Color("#7a2b26")) -> void:
	var r := Rect2(x, y, width, height)
	canvas.draw_rect(r, cloth)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(x, r.end.y), Vector2(x + width * 0.5, r.end.y + width * 0.35),
		Vector2(x + width, r.end.y),
	]), cloth)
	canvas.draw_rect(Rect2(x - 4.0, y - 4.0, width + 8.0, 6.0), GameState.COL_WOOD_DARK)
	canvas.draw_rect(r.grow(1.0), Color(GameState.COL_GOLD, 0.6), false, 2.0)
	canvas.draw_rect(Rect2(x + width * 0.5 - 3.0, y + 12.0, 6.0, height - 24.0), Color(GameState.COL_GOLD, 0.45))
	canvas.draw_rect(Rect2(x + width * 0.5 - 14.0, y + 24.0, 28.0, 6.0), Color(GameState.COL_GOLD, 0.45))


static func arched_window(canvas: CanvasItem, rect: Rect2, lit: bool = true, t: float = 0.0) -> void:
	canvas.draw_rect(rect, GameState.COL_STONE_DARK)
	canvas.draw_rect(rect, Color(GameState.COL_STEEL, 0.06 if lit else 0.02))
	var glass := rect.grow(-6.0)
	canvas.draw_rect(glass, Color("#151d1c"))
	if lit:
		canvas.draw_rect(glass, Color(GameState.COL_TORCH, 0.12 + 0.04 * sin(t * 2.0)))
	canvas.draw_rect(glass, GameState.COL_STONE, false, 3.0)
	canvas.draw_line(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 4.0),
			Vector2(rect.position.x + rect.size.x * 0.5, rect.end.y - 4.0), GameState.COL_STONE, 3.0)
	canvas.draw_line(Vector2(rect.position.x + 4.0, rect.position.y + rect.size.y * 0.45),
			Vector2(rect.end.x - 4.0, rect.position.y + rect.size.y * 0.45), GameState.COL_STONE, 3.0)
	canvas.draw_rect(rect, GameState.COL_STONE_DARK, false, 2.0)
