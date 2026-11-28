class_name Player
extends CharacterBody2D
## Cavalerul: atac cu sabia (J), scut/parry (K) și salt eschivant (Space). Mouse-ul numai țintește.
##  - fereastră activă 0.15s; primele 0.05s = PERFECT
##  - ratare -> cooldown 0.5s
##  - Perfect Parry la 1 HP (din 3) -> +1 HP („Bounce Back from death”)
## Viața este ținută în GameState ca să persiste între etaje.

signal parried(perfect: bool)
signal parry_missed
signal hurt(hp: int)
signal died

const SPEED := 220.0
# Valorile scutului de bază; scutul echipat din magazin le înlocuiește (vezi _apply_shield).
const PARRY_ACTIVE_TIME := 0.15
const PERFECT_WINDOW := 0.05
const MISS_COOLDOWN := 0.5
const PERFECT_HITSTOP := 0.05
const INVULN_TIME := 0.9
const PARRY_RADIUS := 34.0
const ATTACK_RANGE := 58.0
const ATTACK_COOLDOWN := 0.32
const JUMP_TIME := 0.42
const JUMP_COOLDOWN := 0.8
const JUMP_HEIGHT := 28.0
## Durata efectelor vizuale (folosită și la calculul alfa-ului în _draw).
const ATTACK_FLASH_TIME := 0.16
const PARRY_FLASH_TIME := 0.18
## Optional aim assist: enemies near the cursor, in the forward half-plane,
## can pull a swing or a reflected shot toward them. The cone is wide on purpose:
## a narrow cone only picked enemies the raw mouse was already aiming at.
const ASSIST_RANGE := 520.0
const ASSIST_CURSOR_RADIUS := 170.0
const ASSIST_CONE_DOT := 0.0
## A tiny reach bonus lets the assisted swing catch a target the cursor is near
## but that sits just outside the normal sword range.
const ASSIST_ATTACK_RANGE := 74.0

@export var controllable := true

## Statisticile scutului echipat (GameState.SHIELDS): „țin mai mult” = fereastră mai lungă.
var parry_window := PARRY_ACTIVE_TIME
var perfect_window := PERFECT_WINDOW
var miss_cooldown := MISS_COOLDOWN
var shield_color := Color("#b98a3f")
var speed_mult := 1.0

var parry_active := false
var _parry_time := 0.0
var _parry_success := false
var _cooldown := 0.0
var _invuln := 0.0
var _dead := false
var _parry_flash := 0.0
var _attack_cooldown := 0.0
var _attack_flash := 0.0
var _jump_time := 0.0
var _jump_cooldown := 0.0
var _sprite_base_position := Vector2(0, -10)

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var parry_area: Area2D = $ParryArea2D
@onready var parry_sparks: CPUParticles2D = $ParrySparks


func _ready() -> void:
	add_to_group("player")
	_apply_armor()
	_apply_shield()
	sprite.play("idle")
	_sprite_base_position = sprite.position
	parry_area.area_entered.connect(_on_parry_area_entered)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_tick_timers(delta)
	if controllable:
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = dir * SPEED * speed_mult
		if Input.is_action_just_pressed("shield"):
			parry()
		if Input.is_action_just_pressed("attack"):
			attack()
		if Input.is_action_just_pressed("jump"):
			jump()
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	if parry_active:
		_scan_parry_area()
	_update_visuals()
	queue_redraw()


func _apply_armor() -> void:
	## Armura schimbă sprite-ul/culoarea; nicio statistică nu se aplică aici (vezi _apply_shield).
	var armor := GameState.armor_data()
	sprite.sprite_frames = SpriteLib.frames(String(armor["look"]))
	sprite.self_modulate = armor["tint"]


func _apply_shield() -> void:
	## Scutul dă valorile de bază; armura și amuleta le ajustează prin combat_stats().
	var stats := GameState.combat_stats()
	parry_window = float(stats["window"])
	perfect_window = float(stats["perfect"])
	miss_cooldown = float(stats["cooldown"])
	speed_mult = float(stats["speed_mult"])
	shield_color = GameState.shield_stats()["color"]


# -----------------------------------------------------------------------------
#  PARRY
# -----------------------------------------------------------------------------
func parry() -> void:
	if parry_active or _cooldown > 0.0 or _dead:
		return
	parry_active = true
	_parry_time = 0.0
	_parry_success = false
	GameState.play_sfx("swing", true, -14.0)
	# Proiectilele aflate deja în rază sunt prinse instant (perfect).
	_scan_parry_area()


func attack() -> void:
	attack_toward(get_global_mouse_position())


## Separate from input so the assisted aim can be exercised without a real mouse.
func attack_toward(mouse_point: Vector2) -> void:
	if _dead or _attack_cooldown > 0.0:
		return
	_attack_cooldown = ATTACK_COOLDOWN
	_attack_flash = ATTACK_FLASH_TIME
	var aim := (aim_point_from(mouse_point) - global_position).normalized()
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	sprite.flip_h = aim.x < 0.0
	GameState.play_sfx("swing", true, -10.0)
	# With assist on, the acquired enemy is the swing's target even when the raw
	# cursor sits a little to the side. Without it the sword keeps its old arc.
	var target := _assist_attack_target(mouse_point)
	if target == null:
		target = _find_attack_target(aim)
	if target:
		target.take_hit(1, (target.global_position - global_position).normalized())
		GameState.shake(2.0)
		FX.burst(get_parent(), target.global_position, GameState.COL_GOLD, 8, 110.0, 0.22, 2.5)


func _aim_direction() -> Vector2:
	## Direcția spre punctul de țintire (cursor, sau inamic apropiat când assist-ul e pornit).
	return (_aim_target_point() - global_position).normalized()


func _aim_target_point() -> Vector2:
	return aim_point_from(get_global_mouse_position())


## With aim assist off this is exactly the mouse point. With it on, the point leans
## toward the nearest valid enemy near the cursor. Kept separate from input so it
## can be checked without moving a real mouse in the tests.
func aim_point_from(mouse_point: Vector2) -> Vector2:
	var target := aim_target_from(mouse_point)
	return target.global_position if target != null else mouse_point


## The single enemy the assist would pick for a given cursor position, or null.
## Sharing this between the sword, the reflected shot and the lock-on ring keeps
## all three in agreement about what is being aimed at.
func aim_target_from(mouse_point: Vector2) -> Enemy:
	if not GameState.aim_assist:
		return null
	var to_cursor := mouse_point - global_position
	if to_cursor.length() < 4.0:
		return null
	return _assist_target_from(to_cursor.normalized(), mouse_point)


func _assist_target() -> Enemy:
	return aim_target_from(get_global_mouse_position())


## Only enemies we can actually reach with one assisted swing become sword targets.
## Normal swings still use the strict ATTACK_RANGE arc in _find_attack_target().
func _assist_attack_target(mouse_point: Vector2) -> Enemy:
	var target := aim_target_from(mouse_point)
	if target == null:
		return null
	if target.global_position.distance_to(global_position) > ASSIST_ATTACK_RANGE:
		return null
	return target


func _assist_target_from(cursor_dir: Vector2, mouse_point: Vector2) -> Enemy:
	var target: Enemy
	var best_score := INF
	for node in get_tree().get_nodes_in_group("enemies"):
		if not node is Enemy or node.is_dead():
			continue
		var enemy := node as Enemy
		var offset := enemy.global_position - global_position
		var distance := offset.length()
		if distance < 1.0 or distance > ASSIST_RANGE:
			continue
		if cursor_dir.dot(offset / distance) < ASSIST_CONE_DOT:
			continue
		var cursor_gap := enemy.global_position.distance_to(mouse_point)
		if cursor_gap > ASSIST_CURSOR_RADIUS:
			continue
		var score := cursor_gap + distance * 0.08
		if score < best_score:
			best_score = score
			target = enemy
	return target


func _find_attack_target(aim: Vector2) -> Enemy:
	## Cel mai aproape inamic în arc de 0.25 din direcția sabiei.
	var target: Enemy
	var target_dist := ATTACK_RANGE + 1.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not node is Enemy or node.is_dead():
			continue
		var enemy := node as Enemy
		var offset := enemy.global_position - global_position
		var distance := offset.length()
		if distance <= ATTACK_RANGE and aim.dot(offset.normalized()) >= 0.25 and distance < target_dist:
			target = enemy
			target_dist = distance
	return target


func jump() -> void:
	if _dead or _jump_cooldown > 0.0:
		return
	_jump_time = JUMP_TIME
	_jump_cooldown = JUMP_COOLDOWN
	_invuln = maxf(_invuln, JUMP_TIME)
	GameState.play_sfx("swing", true, -18.0)


func try_parry(projectile: Projectile) -> bool:
	## Returnează true dacă proiectilul a fost reflectat.
	return try_parry_toward(projectile, get_global_mouse_position())


## Same as try_parry(), but accepts an explicit cursor point so the assisted
## reflection can be checked without moving a real mouse (see MechanicsTest).
func try_parry_toward(projectile: Projectile, mouse_point: Vector2) -> bool:
	if not parry_active or _dead:
		return false
	if not is_instance_valid(projectile) or not projectile.is_hostile() or projectile.unparryable:
		return false
	var perfect := _parry_time <= perfect_window
	_parry_success = true
	# Resolve the assist once: the reflected shot flies straight at the acquired
	# enemy and keeps steering toward it, rather than at an unrelated cursor point.
	var aim_target := aim_target_from(mouse_point)
	var aim_point := aim_target.global_position if aim_target != null else mouse_point
	projectile.reflect(aim_point, perfect, aim_target)
	GameState.parries += 1
	_parry_flash = PARRY_FLASH_TIME
	parry_sparks.color = Color.WHITE if perfect else GameState.COL_GOLD
	parry_sparks.global_position = projectile.global_position
	parry_sparks.restart()
	if perfect:
		GameState.perfect_parries += 1
		GameState.hitstop(PERFECT_HITSTOP)
		GameState.shake(7.0)
		GameState.play_sfx("perfect", false)
		FX.popup(get_parent(), global_position + Vector2(0, -34), "PERFECT!", Color.WHITE, 24)
		# BOUNCE BACK from death: 1 HP din 3 -> +1 HP
		if GameState.player_hp == 1 and GameState.max_hp == 3:
			GameState.heal_player(1)
			GameState.bounce_backs += 1
			GameState.play_sfx("heal", false)
			FX.popup(get_parent(), global_position + Vector2(0, -64), "BOUNCE BACK! +1 HP", GameState.COL_GOLD, 26)
			FX.burst(get_parent(), global_position, GameState.COL_GOLD, 30, 220.0, 0.6, 4.0)
	else:
		GameState.shake(3.0)
		GameState.play_sfx("parry")
		FX.popup(get_parent(), global_position + Vector2(0, -34), "PARRY", GameState.COL_GOLD, 18)
	parried.emit(perfect)
	return true


func _scan_parry_area() -> void:
	for area in parry_area.get_overlapping_areas():
		if area is Projectile:
			try_parry(area as Projectile)


func _on_parry_area_entered(area: Area2D) -> void:
	if parry_active and area is Projectile:
		try_parry(area as Projectile)


# -----------------------------------------------------------------------------
#  DAMAGE
# -----------------------------------------------------------------------------
func take_damage(amount: int) -> bool:
	## Returnează true dacă lovitura a contat (nu eram invulnerabil).
	if _dead or _invuln > 0.0:
		return false
	GameState.damage_player(amount)
	_invuln = INVULN_TIME
	GameState.shake(9.0)
	GameState.play_sfx("hurt")
	FX.burst(get_parent(), global_position, GameState.COL_RED, 18, 180.0, 0.4, 3.0)
	sprite.play("hit")
	if GameState.player_hp <= 0:
		_die()
	else:
		hurt.emit(GameState.player_hp)
	return true


func is_dead() -> bool:
	return _dead


func _die() -> void:
	_dead = true
	parry_active = false
	velocity = Vector2.ZERO
	GameState.deaths += 1
	GameState.play_sfx("die", false)
	sprite.play("hit")
	sprite.modulate = GameState.COL_RED
	var t := create_tween()
	t.tween_property(sprite, "rotation", PI * 0.5, 0.35).set_trans(Tween.TRANS_BOUNCE)
	t.parallel().tween_property(sprite, "modulate:a", 0.45, 0.6)
	died.emit()


# -----------------------------------------------------------------------------
#  Timere + vizual
# -----------------------------------------------------------------------------
func _tick_timers(delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_attack_flash = maxf(_attack_flash - delta, 0.0)
	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
	_jump_time = maxf(_jump_time - delta, 0.0)
	if parry_active:
		_parry_time += delta
		if _parry_time >= parry_window:
			parry_active = false
			if not _parry_success:
				_cooldown = miss_cooldown
				parry_missed.emit()
	_cooldown = maxf(_cooldown - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_parry_flash = maxf(_parry_flash - delta, 0.0)


func _update_visuals() -> void:
	var aim := _aim_direction()
	sprite.flip_h = aim.x < 0.0
	if _invuln > 0.0:
		sprite.modulate.a = 0.35 if int(_invuln * 20.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0
	var jump_progress := 1.0 - _jump_time / JUMP_TIME
	sprite.position.y = _sprite_base_position.y - sin(jump_progress * PI) * JUMP_HEIGHT
	if _invuln > INVULN_TIME - 0.25:
		return  # lasă animația „hit” să se vadă
	if velocity.length() > 5.0:
		sprite.play("run")
	else:
		sprite.play("idle")


func _draw() -> void:
	if _dead:
		return
	var center := Vector2(0, -4)
	# indicator de țintire (scutul): mic arc auriu spre cursor
	var a := _aim_direction().angle()
	draw_arc(center, PARRY_RADIUS - 8.0, a - 0.5, a + 0.5, 10, Color(GameState.COL_GOLD, 0.35), 2.0)
	if GameState.aim_assist:
		var locked := _assist_target()
		if locked != null and is_instance_valid(locked):
			var lock_point := to_local(locked.global_position)
			draw_arc(lock_point, 18.0, 0.0, TAU, 20, Color(GameState.COL_GOLD, 0.45), 1.5)
			draw_circle(lock_point, 2.0, Color(GameState.COL_GOLD, 0.55))
	if parry_active:
		var in_perfect := _parry_time <= perfect_window
		var k := 1.0 - _parry_time / parry_window
		var col := Color.WHITE if in_perfect else shield_color
		draw_circle(center, PARRY_RADIUS, Color(col, 0.10 * k))
		draw_arc(center, PARRY_RADIUS, 0.0, TAU, 32, Color(col, 0.9 * k), 3.0)
	elif _cooldown > 0.0:
		var frac := _cooldown / miss_cooldown
		draw_arc(center, PARRY_RADIUS - 14.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(0.6, 0.6, 0.7, 0.6), 2.0)
	if _parry_flash > 0.0:
		draw_arc(center, PARRY_RADIUS + 6.0 * (1.0 - _parry_flash / PARRY_FLASH_TIME), 0.0, TAU, 32,
				Color(1, 1, 1, _parry_flash / PARRY_FLASH_TIME), 2.0)
	if _attack_flash > 0.0:
		var attack_angle := _aim_direction().angle()
		var alpha := _attack_flash / ATTACK_FLASH_TIME
		draw_arc(center, ATTACK_RANGE * (0.7 + 0.3 * (1.0 - alpha)), attack_angle - 0.65,
			attack_angle + 0.65, 12, Color(GameState.COL_GOLD, alpha), 4.0)
