class_name StoneWall
extends StaticBody2D
## A StaticBody2D wall on the obstacle layer, drawn as stone blocks with timber trim.
## Reflected projectiles bounce off it (Projectile.gd raycasts LAYER_WALLS).

@export var size := Vector2(32, 32)
@export var stone_color := GameState.COL_STONE
@export var trim_color := GameState.COL_WOOD_DARK


static func create(rect: Rect2) -> StoneWall:
	var w := StoneWall.new()
	w.position = rect.get_center()
	w.size = rect.size
	return w


func _ready() -> void:
	collision_layer = GameState.LAYER_WALLS
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	MedievalScenery.stone_wall(self, r, 16.0, 16.0, stone_color)
	draw_rect(r, trim_color, false, 2.0)
	# Cross timbers break up the long stone runs along the room edges.
	if r.size.x > 40.0:
		var step := 48.0
		var x := r.position.x + step
		while x < r.end.x - 4.0:
			draw_rect(Rect2(x - 2.0, r.position.y, 4.0, r.size.y), Color(trim_color, 0.55))
			x += step
	elif r.size.y > 40.0:
		var step := 48.0
		var y := r.position.y + step
		while y < r.end.y - 4.0:
			draw_rect(Rect2(r.position.x, y - 2.0, r.size.x, 4.0), Color(trim_color, 0.55))
			y += step
