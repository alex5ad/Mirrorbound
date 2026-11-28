class_name Throne
extends Node2D
## Tronul Regal (desenat). Originea = mijlocul șezutului.

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var gold := GameState.COL_GOLD
	var cloth := Color("#6d2420")
	var pulse := 0.5 + 0.5 * sin(_t * 2.0)
	draw_circle(Vector2(0, -60), 110.0, Color(GameState.COL_TORCH, 0.06 + 0.04 * pulse))
	# spătar
	var back := Rect2(-44, -130, 88, 120)
	draw_rect(back, GameState.COL_WOOD_DARK)
	draw_rect(back.grow(-10.0), cloth)
	draw_rect(back, gold, false, 4.0)
	# creasta (coroană) de sus
	var crest_y := back.position.y
	draw_colored_polygon(PackedVector2Array([
		Vector2(-44, crest_y), Vector2(-34, crest_y - 26), Vector2(-18, crest_y - 8), Vector2(0, crest_y - 36),
		Vector2(18, crest_y - 8), Vector2(34, crest_y - 26), Vector2(44, crest_y)]), gold)
	draw_circle(Vector2(0, crest_y - 38), 5.0, GameState.COL_RED)
	# șezut + brațe + picioare
	draw_rect(Rect2(-54, -14, 108, 24), gold)
	draw_rect(Rect2(-50, -10, 100, 14), cloth)
	var left_arm := Rect2(-62, -46, 14, 52)
	var right_arm := Rect2(48, -46, 14, 52)
	draw_rect(left_arm, GameState.COL_WOOD_DARK)
	draw_rect(left_arm, gold, false, 3.0)
	draw_rect(right_arm, GameState.COL_WOOD_DARK)
	draw_rect(right_arm, gold, false, 3.0)
	draw_rect(Rect2(-50, 10, 10, 22), gold)
	draw_rect(Rect2(40, 10, 10, 22), gold)
