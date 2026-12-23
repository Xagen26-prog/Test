class_name Princess
extends CharacterBody2D

const RUN_SPEED := 440.0
const GROUND_ACCEL := 3600.0
const GROUND_FRICTION := 4200.0
const AIR_ACCEL := 2600.0
const AIR_FRICTION := 700.0
const GRAVITY := 2400.0
const MAX_FALL := 1350.0
const JUMP_VELOCITY := -1010.0
const JUMP_CUT := 0.42
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const STOMP_BOUNCE := 760.0
const STOMP_BOUNCE_HELD := 980.0

const C_SKIN := Color(1.0, 0.886, 0.812)
const C_HAIR := Color(0.969, 0.843, 0.478)
const C_HAIR_DARK := Color(0.86, 0.65, 0.26)
const C_GOLD := Color(0.851, 0.698, 0.298)
const C_GOLD_LIGHT := Color(1.0, 0.945, 0.722)
const C_PINK := Color(1.0, 0.361, 0.659)
const C_CREAM := Color(0.965, 0.91, 1.0)

var facing := 1
var invuln_time := 0.0
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var run_phase := 0.0
var _jump_cut_applied := true
var _anim_time := 0.0

func _ready() -> void:
	z_index = 10
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 10.0
	floor_max_angle = deg_to_rad(46.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44.0, 94.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -47.0)
	add_child(shape)
	set_physics_process(false)

func tick(delta: float, axis: float, jump_pressed: bool, jump_held: bool) -> void:
	_anim_time += delta
	if invuln_time > 0.0:
		invuln_time = maxf(0.0, invuln_time - delta)
	if invuln_time > 0.0 and int(invuln_time * 16.0) % 2 == 0:
		modulate.a = 0.5
	else:
		modulate.a = 1.0

	var on_floor := is_on_floor()
	if on_floor:
		coyote_timer = COYOTE_TIME
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if jump_pressed:
		jump_buffer_timer = JUMP_BUFFER
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	if absf(axis) > 0.01:
		facing = 1 if axis > 0.0 else -1
		var accel: float = GROUND_ACCEL if on_floor else AIR_ACCEL
		velocity.x = move_toward(velocity.x, clampf(axis, -1.0, 1.0) * RUN_SPEED, accel * delta)
	else:
		var decel: float = GROUND_FRICTION if on_floor else AIR_FRICTION
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		_jump_cut_applied = false

	if velocity.y < 0.0 and not jump_held and not _jump_cut_applied:
		velocity.y *= JUMP_CUT
		_jump_cut_applied = true
	if velocity.y >= 0.0:
		_jump_cut_applied = true

	if not on_floor:
		velocity.y = minf(MAX_FALL, velocity.y + GRAVITY * delta)
	elif velocity.y > 0.0:
		velocity.y = 0.0

	move_and_slide()

	var moving_on_floor := is_on_floor() and absf(velocity.x) > 25.0
	if moving_on_floor:
		run_phase += delta * (absf(velocity.x) / RUN_SPEED) * 12.0
	else:
		run_phase = move_toward(run_phase, 0.0, delta * 6.0)
	queue_redraw()

func bounce(held: bool) -> void:
	velocity.y = -STOMP_BOUNCE_HELD if held else -STOMP_BOUNCE
	_jump_cut_applied = true
	coyote_timer = 0.0
	jump_buffer_timer = 0.0

func hurt(dir: int) -> bool:
	if invuln_time > 0.0:
		return false
	invuln_time = 1.35
	velocity = Vector2(float(dir) * 320.0, -560.0)
	_jump_cut_applied = true
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	return true

func reset_state(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	facing = 1
	invuln_time = 1.3
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	_jump_cut_applied = true
	run_phase = 0.0
	modulate.a = 1.0
	queue_redraw()

func get_hurt_rect() -> Rect2:
	return Rect2(global_position.x - 20.0, global_position.y - 86.0, 40.0, 82.0)

func get_center() -> Vector2:
	return global_position + Vector2(0.0, -48.0)

func _draw() -> void:
	var on_floor := is_on_floor()
	var moving := absf(velocity.x) > 25.0
	var moving_on_floor := on_floor and moving
	var jumping := not on_floor
	var run := sin(run_phase) if moving_on_floor else 0.0
	var vy := clampf(velocity.y / 900.0, -1.0, 1.0)
	var sway := 0.0
	if jumping:
		sway = -vy * 7.0
	elif moving_on_floor:
		sway = run * 5.0
	var dir := float(facing)

	# Shadow (not flipped).
	var shadow_scale := 1.0 if on_floor else 0.65
	draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(shadow_scale, 0.22))
	draw_circle(Vector2.ZERO, 34.0, Color(0.0, 0.0, 0.0, 0.32))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1.0))

	# Long hair behind the body.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-2.0, -116.0), Vector2(-22.0, -110.0), Vector2(-32.0, -84.0),
		Vector2(-30.0 - sway * 0.5, -56.0), Vector2(-17.0, -68.0), Vector2(-9.0, -92.0),
	]), C_HAIR_DARK)

	# Boots peeking from under the hem.
	draw_circle(Vector2(-14.0 + run * 5.0, -3.0), 7.5, Color(0.176, 0.055, 0.31))
	draw_circle(Vector2(14.0 - run * 5.0, -3.0), 7.5, Color(0.176, 0.055, 0.31))
	draw_circle(Vector2(-11.0 + run * 5.0, -3.0), 3.2, C_GOLD)
	draw_circle(Vector2(17.0 - run * 5.0, -3.0), 3.2, C_GOLD)

	# Skirt.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-15.0, -64.0), Vector2(-25.0 - sway * 0.4, -44.0), Vector2(-42.0 - sway, -10.0),
		Vector2(-22.0, -3.0), Vector2(0.0, -7.0), Vector2(22.0, -3.0),
		Vector2(42.0 - sway * 0.6, -10.0), Vector2(25.0 - sway * 0.4, -44.0), Vector2(15.0, -64.0),
	]), Color(0.29, 0.11, 0.471))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10.0, -62.0), Vector2(-20.0 - sway * 0.3, -12.0), Vector2(0.0, -5.0),
		Vector2(20.0 - sway * 0.3, -12.0), Vector2(10.0, -62.0),
	]), Color(0.478, 0.149, 0.8))
	draw_line(Vector2(-2.0, -58.0), Vector2(-6.0 - sway * 0.3, -12.0), Color(0.85, 0.55, 1.0, 0.45), 3.0)
	var hem := PackedVector2Array([
		Vector2(-42.0 - sway, -10.0), Vector2(-22.0, -3.0), Vector2(0.0, -7.0),
		Vector2(22.0, -3.0), Vector2(42.0 - sway * 0.6, -10.0),
	])
	draw_polyline(hem, C_GOLD, 5.0)
	var hem_inner := PackedVector2Array([
		Vector2(-36.0 - sway * 0.8, -14.0), Vector2(-20.0, -8.0), Vector2(0.0, -12.0),
		Vector2(20.0, -8.0), Vector2(36.0 - sway * 0.5, -14.0),
	])
	draw_polyline(hem_inner, C_PINK, 2.0)

	# Bodice and belt.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-15.0, -64.0), Vector2(-13.0, -86.0), Vector2(-7.0, -90.0),
		Vector2(7.0, -90.0), Vector2(13.0, -86.0), Vector2(15.0, -64.0),
	]), Color(0.42, 0.227, 0.69))
	draw_line(Vector2(0.0, -88.0), Vector2(0.0, -66.0), Color(0.608, 0.188, 1.0), 3.0)
	draw_line(Vector2(-15.0, -65.0), Vector2(15.0, -65.0), C_GOLD, 5.0)
	draw_circle(Vector2(0.0, -86.0), 4.5, C_GOLD)
	draw_circle(Vector2(0.0, -86.0), 2.2, C_PINK)

	# Arms and puffy sleeves.
	var hand_back := Vector2(-20.0 - run * 6.0, -62.0 - run * 3.0)
	var hand_front := Vector2(20.0 + run * 6.0, -64.0 + run * 3.0)
	if jumping:
		hand_back = Vector2(-22.0, -94.0 - vy * 6.0)
		hand_front = Vector2(24.0, -98.0 - vy * 4.0)
	draw_line(Vector2(-14.0, -82.0), hand_back, Color(0.95, 0.79, 0.70), 7.0)
	draw_circle(hand_back, 6.0, Color(0.95, 0.79, 0.70))
	draw_circle(Vector2(-14.0, -82.0), 10.0, Color(0.608, 0.188, 1.0))
	draw_line(Vector2(14.0, -82.0), hand_front, C_SKIN, 7.5)
	draw_circle(hand_front, 6.5, C_SKIN)
	draw_circle(Vector2(14.0, -82.0), 10.0, Color(0.7, 0.3, 1.0))

	# Head, hair, tiara.
	draw_circle(Vector2(-10.0, -112.0), 9.0, C_HAIR_DARK)
	draw_circle(Vector2(0.0, -104.0), 19.0, C_HAIR)
	draw_circle(Vector2(5.0, -100.0), 14.0, C_SKIN)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-4.0, -116.0), Vector2(8.0, -121.0), Vector2(20.0, -112.0), Vector2(18.0, -105.0),
		Vector2(11.0, -110.0), Vector2(5.0, -104.0), Vector2(-2.0, -106.0), Vector2(-7.0, -110.0),
	]), C_HAIR)
	draw_line(Vector2(-8.0, -110.0), Vector2(-13.0, -82.0), C_HAIR, 7.0)
	draw_circle(Vector2(-13.0, -82.0), 4.0, C_HAIR_DARK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8.0, -119.0), Vector2(-6.0, -132.0), Vector2(0.0, -124.0),
		Vector2(5.0, -136.0), Vector2(10.0, -124.0), Vector2(14.0, -119.0),
	]), C_GOLD_LIGHT)
	draw_circle(Vector2(5.0, -121.0), 3.0, C_PINK)
	draw_line(Vector2(7.0, -104.0), Vector2(15.0, -104.5), Color(0.165, 0.063, 0.22), 1.8)
	draw_circle(Vector2(11.0, -101.0), 2.8, Color(0.165, 0.063, 0.22))
	draw_circle(Vector2(11.8, -101.8), 1.0, C_CREAM)
	draw_circle(Vector2(13.0, -95.0), 3.2, Color(1.0, 0.45, 0.65, 0.35))
	draw_arc(Vector2(10.5, -93.5), 3.0, 0.2, PI - 0.2, 6, Color(0.61, 0.23, 0.39), 1.6)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
