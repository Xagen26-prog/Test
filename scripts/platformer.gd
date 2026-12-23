extends Node2D

enum State { PLAYING, GAME_OVER, WON }

const CAMERA_LOOKAHEAD := 110.0
const PIT_DEATH_Y := 1035.0
const MAX_HEARTS := 3

const C_ABYSS := Color(0.043, 0.02, 0.082)
const C_GROUND := Color(0.09, 0.043, 0.161)
const C_STONE_DARK := Color(0.133, 0.063, 0.239)
const C_STONE := Color(0.18, 0.086, 0.322)
const C_STONE_MID := Color(0.235, 0.118, 0.412)
const C_STONE_LIGHT := Color(0.329, 0.169, 0.549)
const C_PURPLE := Color(0.478, 0.149, 0.8)
const C_VIOLET := Color(0.608, 0.188, 1.0)
const C_PINK := Color(0.776, 0.42, 1.0)
const C_CREAM := Color(0.965, 0.91, 1.0)
const C_GOLD := Color(0.851, 0.698, 0.298)
const C_GOLD_LIGHT := Color(1.0, 0.945, 0.722)
const C_GOLD_DARK := Color(0.541, 0.427, 0.231)

var state: int = State.PLAYING
var level: Dictionary = {}
var platforms: Array = []
var movers: Array = []
var spikes: Array = []
var checkpoints: Array = []
var coins: Array = []
var enemies: Array = []
var effects: Array = []
var goal_x := 13480.0
var level_width := 13800.0
var start_pos := Vector2(220.0, 880.0)
var _view_size := Vector2(1920.0, 1080.0)
var _cam_x := 960.0
var _anim_time := 0.0

var player: Princess
var camera: Camera2D
var background: BakedBackground
var hud: GameHUD
var touch: TouchControls

var hearts := MAX_HEARTS
var max_hearts := MAX_HEARTS
var coins_collected := 0
var kills := 0
var elapsed := 0.0
var checkpoint_index := 0
var hint_timer := 7.0
var toast_text := ""
var toast_timer := 0.0
var _prev_jump_down := false

func _ready() -> void:
	level = LevelData.build()
	platforms = level["platforms"]
	movers = level["movers"]
	spikes = level["spikes"]
	checkpoints = level["checkpoints"]
	goal_x = LevelData.GOAL_X
	level_width = LevelData.LEVEL_WIDTH
	start_pos = Vector2(LevelData.START_X, LevelData.GROUND_Y)
	_view_size = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_viewport_resized)
	_setup_background()
	_setup_collisions()
	_setup_player()
	_setup_camera()
	_setup_hud()
	_reset_run()

func is_playing() -> bool:
	return state == State.PLAYING

func is_won() -> bool:
	return state == State.WON

func is_game_over() -> bool:
	return state == State.GAME_OVER

func get_progress() -> float:
	return clampf((player.global_position.x - start_pos.x) / maxf(1.0, goal_x - start_pos.x), 0.0, 1.0)

func _setup_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	background = BakedBackground.new()
	layer.add_child(background)

func _setup_collisions() -> void:
	for seg_v in level["ground"]:
		var seg: Vector2 = seg_v
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(seg.y - seg.x, 520.0)
		cs.shape = rect
		cs.position = Vector2((seg.x + seg.y) * 0.5, LevelData.GROUND_Y + 260.0)
		body.add_child(cs)
		add_child(body)

	for p_v in platforms:
		var p: Dictionary = p_v
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector2(float(p["x"]), float(p["y"]) + 13.0)
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(float(p["w"]), 26.0)
		cs.shape = rect
		cs.one_way_collision = true
		cs.one_way_collision_margin = 10.0
		body.add_child(cs)
		add_child(body)

	for m_v in movers:
		var m: Dictionary = m_v
		var body := AnimatableBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.sync_to_physics = true
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(float(m["w"]), 26.0)
		cs.shape = rect
		cs.one_way_collision = true
		cs.one_way_collision_margin = 10.0
		body.add_child(cs)
		var pos := _mover_position(m, 0.0)
		m["pos"] = pos
		m["body"] = body
		body.position = Vector2(pos.x, pos.y + 13.0)
		add_child(body)

func _setup_player() -> void:
	player = Princess.new()
	add_child(player)

func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.enabled = true
	camera.position = Vector2(960.0, _view_size.y * 0.5)
	add_child(camera)
	camera.make_current()

func _setup_hud() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	hud = GameHUD.new()
	hud.game = self
	hud_layer.add_child(hud)

	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 20
	add_child(touch_layer)
	touch = TouchControls.new()
	touch_layer.add_child(touch)

func _on_viewport_resized() -> void:
	_view_size = get_viewport_rect().size
	if camera != null:
		camera.position.y = _view_size.y * 0.5
	if player != null:
		_cam_x = _clamp_cam_x(player.global_position.x)
	queue_redraw()

func _clamp_cam_x(x: float) -> float:
	var half: float = _view_size.x * 0.5
	return clampf(x, half, maxf(half, level_width - half))

func _snap_camera() -> void:
	_cam_x = _clamp_cam_x(player.global_position.x + float(player.facing) * CAMERA_LOOKAHEAD)
	if camera != null:
		camera.position = Vector2(_cam_x, _view_size.y * 0.5)
	if background != null:
		background.camera_x = _cam_x

func _process(delta: float) -> void:
	_anim_time += delta
	if state == State.PLAYING and hint_timer > 0.0:
		hint_timer = maxf(0.0, hint_timer - delta)
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
	if player != null and camera != null:
		var target: float = _clamp_cam_x(player.global_position.x + float(player.facing) * CAMERA_LOOKAHEAD)
		_cam_x = lerpf(_cam_x, target, 1.0 - exp(-5.5 * delta))
		camera.position = Vector2(_cam_x, _view_size.y * 0.5)
	if background != null:
		background.camera_x = _cam_x
	queue_redraw()

func _physics_process(delta: float) -> void:
	var jump_down := _is_jump_down()
	if state == State.PLAYING:
		elapsed += delta
		_update_movers(elapsed)
		_update_enemies(delta)
		var axis := _read_axis()
		var jump_pressed := (jump_down and not _prev_jump_down) or touch.consume_jump()
		var jump_held := jump_down or touch.jump_held
		player.tick(delta, axis, jump_pressed, jump_held)
		_check_coins()
		_check_enemy_contacts(jump_held)
		if state == State.PLAYING:
			_check_hazards()
		if state == State.PLAYING:
			_check_checkpoint()
			_check_goal()
	else:
		touch.consume_jump()
	_prev_jump_down = jump_down
	_update_effects(delta)

func _reset_run() -> void:
	hearts = MAX_HEARTS
	coins_collected = 0
	kills = 0
	elapsed = 0.0
	checkpoint_index = 0
	hint_timer = 7.0
	toast_text = ""
	toast_timer = 0.0
	effects.clear()
	_reset_coins()
	_reset_enemies()
	_update_movers(0.0)
	player.reset_state(start_pos)
	_set_state(State.PLAYING)
	_snap_camera()

func _reset_coins() -> void:
	coins.clear()
	for p_v in level["coins"]:
		var p: Vector2 = p_v
		coins.append({"pos": p, "taken": false, "phase": fposmod(p.x * 0.013 + p.y * 0.007, TAU)})

func _reset_enemies() -> void:
	enemies.clear()
	for e_v in level["enemies"]:
		var e: Dictionary = e_v.duplicate(true)
		e["alive"] = true
		enemies.append(e)

func _mover_position(m: Dictionary, t: float) -> Vector2:
	var k: float = 0.5 - 0.5 * cos(TAU * (t / float(m["period"]) + float(m["phase"])))
	return Vector2(float(m["x"]) + float(m["dx"]) * k, float(m["y"]) + float(m["dy"]) * k)

func _update_movers(t: float) -> void:
	for m_v in movers:
		var m: Dictionary = m_v
		var pos := _mover_position(m, t)
		m["pos"] = pos
		var body: AnimatableBody2D = m["body"]
		body.position = Vector2(pos.x, pos.y + 13.0)

func _update_enemies(_delta: float) -> void:
	for e_v in enemies:
		var e: Dictionary = e_v
		if not bool(e["alive"]):
			continue
		if String(e["type"]) == "walker":
			var x: float = float(e["x"]) + float(e["dir"]) * float(e["speed"]) * _delta
			if x <= float(e["min_x"]):
				x = float(e["min_x"])
				e["dir"] = 1
			elif x >= float(e["max_x"]):
				x = float(e["max_x"])
				e["dir"] = -1
			e["x"] = x
			e["y"] = LevelData.GROUND_Y
		else:
			var span: float = maxf(1.0, float(e["max_x"]) - float(e["min_x"]))
			var d: float = fposmod(float(e["x0"]) - float(e["min_x"]) + float(e["speed"]) * elapsed, span * 2.0)
			e["x"] = float(e["min_x"]) + (d if d <= span else span * 2.0 - d)
			e["y"] = float(e["y0"]) + sin(_anim_time * 2.6 + float(e["phase"])) * float(e["amp"])

func _read_axis() -> float:
	var left: bool = Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) or touch.left_held
	var right: bool = Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) or touch.right_held
	return (1.0 if right else 0.0) - (1.0 if left else 0.0)

func _is_jump_down() -> bool:
	return Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)

func _set_state(new_state: int) -> void:
	state = new_state
	touch.enabled = state == State.PLAYING
	touch.reset_input()
	_prev_jump_down = _is_jump_down()

func _toast(text: String, duration: float) -> void:
	toast_text = text
	toast_timer = duration

func _check_coins() -> void:
	var pr := player.get_hurt_rect()
	for c_v in coins:
		var c: Dictionary = c_v
		if bool(c["taken"]):
			continue
		var p: Vector2 = c["pos"]
		if Rect2(p.x - 20.0, p.y - 20.0, 40.0, 40.0).intersects(pr):
			c["taken"] = true
			coins_collected += 1
			_spawn_burst(p, C_GOLD_LIGHT, 7)

func _enemy_rect(e: Dictionary) -> Rect2:
	if String(e["type"]) == "flyer":
		return Rect2(float(e["x"]) - 26.0, float(e["y"]) - 22.0, 52.0, 40.0)
	return Rect2(float(e["x"]) - 26.0, float(e["y"]) - 46.0, 52.0, 44.0)

func _check_enemy_contacts(jump_held: bool) -> void:
	var hurt_rect := player.get_hurt_rect()
	for e_v in enemies:
		var e: Dictionary = e_v
		if not bool(e["alive"]):
			continue
		var r := _enemy_rect(e)
		if not hurt_rect.intersects(r):
			continue
		if player.velocity.y > 30.0 and player.global_position.y <= r.position.y + 22.0:
			e["alive"] = false
			kills += 1
			player.bounce(jump_held)
			_spawn_burst(Vector2(float(e["x"]), float(e["y"]) - 28.0), C_PINK, 14)
			_toast("ВРАГ ПОВЕРЖЕН", 0.6)
		else:
			var dir: int = 1 if player.global_position.x >= float(e["x"]) else -1
			if player.hurt(dir):
				hearts -= 1
				_spawn_burst(player.get_center(), C_PINK, 10)
				if hearts <= 0:
					_enter_game_over()
					return
				_toast("ОСТОРОЖНО!", 0.9)

func _check_hazards() -> void:
	if player.global_position.y > PIT_DEATH_Y:
		_lose_heart_and_respawn()
		return
	var hurt_rect := player.get_hurt_rect()
	for s_v in spikes:
		var s: Vector2 = s_v
		var r := Rect2(s.x + 10.0, LevelData.GROUND_Y - 26.0, s.y - 20.0, 26.0)
		if hurt_rect.intersects(r):
			_lose_heart_and_respawn()
			return

func _lose_heart_and_respawn() -> void:
	hearts -= 1
	_spawn_burst(player.get_center(), Color(1.0, 0.361, 0.659), 14)
	if hearts <= 0:
		_enter_game_over()
		return
	_toast("ОЙ! ЕЩЁ ПОПЫТКА", 0.9)
	_respawn_at_checkpoint()

func _respawn_at_checkpoint() -> void:
	var cp: Dictionary = checkpoints[checkpoint_index]
	player.reset_state(Vector2(float(cp["spawn"]), LevelData.GROUND_Y - 2.0))
	touch.reset_input()
	touch.consume_jump()
	_prev_jump_down = _is_jump_down()
	_snap_camera()

func _enter_game_over() -> void:
	player.velocity = Vector2.ZERO
	_set_state(State.GAME_OVER)

func _check_checkpoint() -> void:
	if not player.is_on_floor() or absf(player.global_position.y - LevelData.GROUND_Y) > 8.0:
		return
	for i in range(checkpoint_index + 1, checkpoints.size()):
		var cp: Dictionary = checkpoints[i]
		if player.global_position.x >= float(cp["x"]) - 25.0:
			checkpoint_index = i
			_toast("ЧЕКПОИНТ", 1.1)
			_spawn_burst(Vector2(float(cp["x"]), LevelData.GROUND_Y - 86.0), C_PINK, 12)
		else:
			break

func _check_goal() -> void:
	if player.global_position.x >= goal_x - 55.0 and player.global_position.x <= goal_x + 160.0 and absf(player.global_position.y - LevelData.GROUND_Y) < 220.0:
		_win()

func _win() -> void:
	player.velocity = Vector2.ZERO
	_set_state(State.WON)
	toast_timer = 0.0
	_spawn_burst(Vector2(goal_x, LevelData.GROUND_Y - 120.0), C_GOLD_LIGHT, 34)
	_spawn_burst(Vector2(goal_x, LevelData.GROUND_Y - 150.0), C_PINK, 24)

func _spawn_burst(pos: Vector2, color: Color, count: int) -> void:
	for i in count:
		var ang := randf() * TAU
		var spd := randf_range(90.0, 360.0)
		var life := randf_range(0.35, 0.75)
		effects.append({
			"pos": pos + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 140.0),
			"life": life,
			"max_life": life,
			"color": color,
			"size": randf_range(3.0, 7.0),
		})

func _update_effects(delta: float) -> void:
	var i := effects.size() - 1
	while i >= 0:
		var fx: Dictionary = effects[i]
		fx["life"] = float(fx["life"]) - delta
		if float(fx["life"]) <= 0.0:
			effects.remove_at(i)
		else:
			var p: Vector2 = fx["pos"]
			var v: Vector2 = fx["vel"]
			v.y += 900.0 * delta
			fx["pos"] = p + v * delta
			fx["vel"] = v
		i -= 1

func _unhandled_input(event: InputEvent) -> void:
	if state == State.PLAYING:
		return
	var restart := false
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_R or key == KEY_SPACE:
			restart = true
	elif event is InputEventScreenTouch and event.pressed:
		restart = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		restart = true
	if restart:
		get_viewport().set_input_as_handled()
		_reset_run()

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var ground: Array = level.get("ground", [])
	for i in range(ground.size() - 1):
		var a: Vector2 = ground[i]
		var b: Vector2 = ground[i + 1]
		if b.x > a.y:
			_draw_pit(a.y, b.x - a.y)
	for seg_v in ground:
		_draw_ground(seg_v)
	for p_v in platforms:
		var p: Dictionary = p_v
		_draw_platform(Vector2(float(p["x"]), float(p["y"])), float(p["w"]), false)
	for m_v in movers:
		var m: Dictionary = m_v
		var start := Vector2(float(m["x"]), float(m["y"]) + 14.0)
		var finish := start + Vector2(float(m["dx"]), float(m["dy"]))
		draw_line(start, finish, Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.18), 2.0)
		draw_circle(start, 4.0, Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.35))
		draw_circle(finish, 4.0, Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.35))
	for m_v in movers:
		var m: Dictionary = m_v
		var pos: Vector2 = m["pos"]
		_draw_platform(pos, float(m["w"]), true)
	for s_v in spikes:
		_draw_spikes(s_v)
	for i in checkpoints.size():
		var cp: Dictionary = checkpoints[i]
		_draw_checkpoint(Vector2(float(cp["x"]), LevelData.GROUND_Y), i <= checkpoint_index, i)
	_draw_goal()
	for c_v in coins:
		var c: Dictionary = c_v
		if not bool(c["taken"]):
			_draw_coin(c["pos"], float(c["phase"]))
	for e_v in enemies:
		var e: Dictionary = e_v
		if bool(e["alive"]):
			if String(e["type"]) == "flyer":
				_draw_flyer(e)
			else:
				_draw_walker(e)
	for fx_v in effects:
		var fx: Dictionary = fx_v
		var a: float = clampf(float(fx["life"]) / float(fx["max_life"]), 0.0, 1.0)
		var col: Color = fx["color"]
		col.a = a
		draw_circle(fx["pos"], float(fx["size"]) * (0.5 + 0.5 * a), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_pit(x: float, w: float) -> void:
	draw_rect(Rect2(x, LevelData.GROUND_Y, w, 560.0), C_ABYSS)
	draw_rect(Rect2(x, LevelData.GROUND_Y, w, 80.0), Color(0.09, 0.04, 0.16, 0.9))
	var mist: float = 0.07 + 0.03 * sin(_anim_time * 2.0 + x * 0.01)
	draw_rect(Rect2(x, 950.0, w, 120.0), Color(C_PURPLE.r, C_PURPLE.g, C_PURPLE.b, mist))
	# Jagged spikes at the bottom of the pit.
	var count: int = maxi(1, int(w / 34.0))
	var sw: float = w / float(count)
	for i in count:
		var sx: float = x + float(i) * sw
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx + 2.0, 1040.0), Vector2(sx + sw * 0.5, 992.0), Vector2(sx + sw - 2.0, 1040.0),
		]), C_STONE)
		draw_line(Vector2(sx + sw * 0.5, 994.0), Vector2(sx + sw * 0.5 - 5.0, 1036.0), Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.4), 2.0)
	draw_line(Vector2(x + 8.0, 1042.0), Vector2(x + w - 8.0, 1042.0), Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.3 + 0.12 * sin(_anim_time * 3.0 + x)), 3.0)

func _draw_ground(seg_v: Vector2) -> void:
	var x0: float = seg_v.x
	var x1: float = seg_v.y
	var w: float = x1 - x0
	var y := LevelData.GROUND_Y
	draw_rect(Rect2(x0, y + 24.0, w, 560.0), C_GROUND)
	draw_rect(Rect2(x0, y + 24.0, w, 30.0), C_STONE_DARK)
	draw_rect(Rect2(x0, y, w, 24.0), C_STONE_MID)
	draw_rect(Rect2(x0, y, w, 5.0), Color(C_VIOLET.r, C_VIOLET.g, C_VIOLET.b, 0.9))
	draw_line(Vector2(x0 + 4.0, y + 24.0), Vector2(x1 - 4.0, y + 24.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.85), 3.0)
	draw_rect(Rect2(x0, y, 5.0, 560.0), C_STONE_LIGHT)
	draw_rect(Rect2(x1 - 5.0, y, 5.0, 560.0), C_STONE_LIGHT)
	var joint := Color(0.05, 0.02, 0.09, 0.9)
	var bx: float = x0 + 48.0
	while bx < x1 - 8.0:
		draw_line(Vector2(bx, y + 30.0), Vector2(bx, y + 94.0), joint, 2.0)
		bx += 92.0
	draw_line(Vector2(x0, y + 94.0), Vector2(x1, y + 94.0), joint, 2.0)
	var bx2: float = x0 + 94.0
	while bx2 < x1 - 8.0:
		draw_line(Vector2(bx2, y + 96.0), Vector2(bx2, y + 160.0), joint, 2.0)
		bx2 += 92.0
	draw_line(Vector2(x0, y + 160.0), Vector2(x1, y + 160.0), joint, 2.0)
	var bx3: float = x0 + 48.0
	while bx3 < x1 - 8.0:
		draw_line(Vector2(bx3, y + 162.0), Vector2(bx3, y + 226.0), joint, 2.0)
		bx3 += 92.0
	draw_line(Vector2(x0, y + 226.0), Vector2(x1, y + 226.0), joint, 2.0)

func _draw_platform(pos: Vector2, w: float, moving: bool) -> void:
	var x: float = pos.x - w * 0.5
	var y: float = pos.y
	if moving:
		draw_rect(Rect2(x - 5.0, y - 5.0, w + 10.0, 38.0), Color(C_VIOLET.r, C_VIOLET.g, C_VIOLET.b, 0.12 + 0.06 * sin(_anim_time * 5.0)))
	# Hanging end brackets.
	draw_colored_polygon(PackedVector2Array([Vector2(x + 2.0, y + 28.0), Vector2(x + 18.0, y + 28.0), Vector2(x + 2.0, y + 46.0)]), C_STONE_DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(x + w - 2.0, y + 28.0), Vector2(x + w - 18.0, y + 28.0), Vector2(x + w - 2.0, y + 46.0)]), C_STONE_DARK)
	draw_rect(Rect2(x, y, w, 28.0), C_STONE_DARK)
	draw_rect(Rect2(x, y, w, 9.0), C_STONE_MID)
	draw_rect(Rect2(x, y, w, 3.0), C_PINK)
	draw_line(Vector2(x + 5.0, y + 23.0), Vector2(x + w - 5.0, y + 23.0), C_GOLD, 2.5)
	if moving:
		draw_rect(Rect2(x, y, w, 28.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.9), false, 2.0)
	draw_circle(Vector2(pos.x, y + 14.0), 5.0, C_GOLD)
	draw_circle(Vector2(pos.x, y + 14.0), 2.5, C_PINK if moving else C_GOLD_LIGHT)

func _draw_spikes(s_v: Vector2) -> void:
	var x: float = s_v.x
	var w: float = s_v.y
	var y := LevelData.GROUND_Y
	draw_rect(Rect2(x, y - 8.0, w, 8.0), C_STONE_DARK)
	var count: int = maxi(1, int(w / 26.0))
	var sw: float = w / float(count)
	for i in count:
		var sx: float = x + float(i) * sw
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx + 2.0, y - 6.0), Vector2(sx + sw * 0.5, y - 42.0), Vector2(sx + sw - 2.0, y - 6.0),
		]), C_GOLD_DARK)
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx + sw * 0.5 - 2.5, y - 13.0), Vector2(sx + sw * 0.5, y - 42.0), Vector2(sx + sw * 0.5 + 2.5, y - 13.0),
		]), C_GOLD)
		draw_line(Vector2(sx + sw * 0.5, y - 42.0), Vector2(sx + sw * 0.5 - 5.0, y - 16.0), Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.65), 2.0)

func _draw_checkpoint(pos: Vector2, active: bool, index: int) -> void:
	var x: float = pos.x
	var y: float = pos.y
	var flame_color: Color = C_VIOLET if active else C_STONE_LIGHT
	var flame_bright: Color = C_CREAM if active else C_STONE_MID
	var glow_a: float = (0.11 + 0.04 * sin(_anim_time * 5.0 + float(index))) if active else 0.0
	if active:
		draw_circle(Vector2(x, y - 92.0), 56.0, Color(C_PINK.r, C_PINK.g, C_PINK.b, glow_a))
	draw_rect(Rect2(x - 22.0, y - 10.0, 44.0, 10.0), C_STONE_MID)
	draw_rect(Rect2(x - 15.0, y - 18.0, 30.0, 8.0), C_STONE_DARK)
	draw_rect(Rect2(x - 8.0, y - 74.0, 16.0, 56.0), C_STONE)
	draw_line(Vector2(x - 8.0, y - 70.0), Vector2(x - 8.0, y - 20.0), Color(C_STONE_LIGHT.r, C_STONE_LIGHT.g, C_STONE_LIGHT.b, 0.7), 2.0)
	draw_rect(Rect2(x - 10.0, y - 72.0, 20.0, 5.0), C_GOLD_DARK)
	draw_rect(Rect2(x - 10.0, y - 28.0, 20.0, 4.0), C_GOLD_DARK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 18.0, y - 86.0), Vector2(x - 11.0, y - 75.0), Vector2(x + 11.0, y - 75.0), Vector2(x + 18.0, y - 86.0),
	]), C_GOLD if active else C_GOLD_DARK)
	var flicker: float = sin(_anim_time * 7.0 + float(index) * 1.7) * 3.0
	var h: float = 30.0 if active else 16.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 10.0, y - 86.0), Vector2(x - 4.0 + flicker * 0.3, y - 94.0 - h * 0.55),
		Vector2(x + flicker, y - 88.0 - h), Vector2(x + 5.0 - flicker * 0.2, y - 94.0 - h * 0.5),
		Vector2(x + 10.0, y - 86.0),
	]), Color(flame_color.r, flame_color.g, flame_color.b, 0.9 if active else 0.6))
	draw_circle(Vector2(x + flicker * 0.3, y - 94.0 - h * 0.35), 8.0 if active else 4.5, Color(flame_bright.r, flame_bright.g, flame_bright.b, 0.9 if active else 0.5))
	draw_circle(Vector2(x, y - 46.0), 3.5, C_GOLD if active else C_GOLD_DARK)

func _draw_goal() -> void:
	var x := goal_x
	var y := LevelData.GROUND_Y
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 3.2)
	draw_circle(Vector2(x, y - 128.0), 172.0, Color(C_VIOLET.r, C_VIOLET.g, C_VIOLET.b, 0.06 + 0.03 * pulse))
	draw_circle(Vector2(x, y - 128.0), 122.0, Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.08 + 0.04 * pulse))
	# Portal opening with a pointed round arch.
	var pts := PackedVector2Array()
	pts.append(Vector2(x - 58.0, y))
	pts.append(Vector2(x - 58.0, y - 150.0))
	for i in 13:
		var a: float = PI + PI * float(i) / 12.0
		pts.append(Vector2(x + cos(a) * 58.0, y - 150.0 + sin(a) * 58.0))
	pts.append(Vector2(x + 58.0, y))
	draw_colored_polygon(pts, Color(0.07, 0.025, 0.14))
	draw_circle(Vector2(x, y - 116.0), 42.0, Color(C_PURPLE.r, C_PURPLE.g, C_PURPLE.b, 0.55 + 0.15 * pulse))
	draw_circle(Vector2(x, y - 116.0), 29.0, Color(C_VIOLET.r, C_VIOLET.g, C_VIOLET.b, 0.7 + 0.1 * pulse))
	draw_circle(Vector2(x, y - 116.0), 15.0, Color(C_GOLD_LIGHT.r, C_GOLD_LIGHT.g, C_GOLD_LIGHT.b, 0.8 + 0.15 * pulse))
	for i in 8:
		var a2: float = _anim_time * 0.8 + TAU * float(i) / 8.0
		draw_circle(Vector2(x + cos(a2) * 64.0, y - 116.0 + sin(a2) * 64.0), 3.5, Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.75))
	# Frame: pillars and arch.
	draw_rect(Rect2(x - 100.0, y - 150.0, 30.0, 150.0), C_STONE)
	draw_rect(Rect2(x + 70.0, y - 150.0, 30.0, 150.0), C_STONE)
	draw_rect(Rect2(x - 108.0, y - 14.0, 46.0, 14.0), C_STONE_MID)
	draw_rect(Rect2(x + 62.0, y - 14.0, 46.0, 14.0), C_STONE_MID)
	draw_rect(Rect2(x - 100.0, y - 150.0, 30.0, 6.0), C_GOLD_DARK)
	draw_rect(Rect2(x + 70.0, y - 150.0, 30.0, 6.0), C_GOLD_DARK)
	draw_arc(Vector2(x, y - 150.0), 85.0, PI, TAU, 30, C_STONE, 30.0)
	draw_arc(Vector2(x, y - 150.0), 101.0, PI, TAU, 30, C_GOLD, 3.0)
	draw_arc(Vector2(x, y - 150.0), 69.0, PI, TAU, 30, Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.8), 3.0)
	# Finial.
	draw_colored_polygon(PackedVector2Array([
		Vector2(x, y - 268.0), Vector2(x + 14.0, y - 246.0), Vector2(x, y - 224.0), Vector2(x - 14.0, y - 246.0),
	]), C_GOLD)
	draw_circle(Vector2(x, y - 246.0), 5.0, C_PINK)

func _draw_coin(pos_v: Variant, phase: float) -> void:
	var p: Vector2 = pos_v
	var bob: float = sin(_anim_time * 2.8 + phase) * 4.0
	var spin: float = 0.32 + 0.68 * absf(cos(_anim_time * 3.6 + phase))
	var pos := Vector2(p.x, p.y + bob)
	draw_circle(pos, 25.0, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.10))
	draw_set_transform(pos, 0.0, Vector2(spin, 1.0))
	draw_circle(Vector2.ZERO, 18.0, C_GOLD_DARK)
	draw_circle(Vector2.ZERO, 15.5, C_GOLD)
	draw_circle(Vector2.ZERO, 11.0, Color(1.0, 0.878, 0.541))
	draw_arc(Vector2.ZERO, 15.5, -1.3, 0.5, 8, Color(C_GOLD_LIGHT.r, C_GOLD_LIGHT.g, C_GOLD_LIGHT.b, 0.9), 2.0)
	draw_line(Vector2(-5.0, 0.0), Vector2(5.0, 0.0), C_GOLD_DARK, 2.2)
	draw_line(Vector2(0.0, -5.0), Vector2(0.0, 5.0), C_GOLD_DARK, 2.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_walker(e: Dictionary) -> void:
	var x: float = e["x"]
	var y: float = LevelData.GROUND_Y
	var dir: int = e["dir"]
	var step: float = sin(_anim_time * 9.0 + x * 0.05)
	var bob: float = sin(_anim_time * 6.0 + x * 0.03) * 2.0
	var cy: float = y - 28.0 + bob
	draw_set_transform(Vector2(x, y - 2.0), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, 28.0, Color(0.0, 0.0, 0.0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(x - 13.0 + step * 4.0, y - 5.0), 9.0, Color(0.078, 0.035, 0.141))
	draw_circle(Vector2(x + 13.0 - step * 4.0, y - 5.0), 9.0, Color(0.078, 0.035, 0.141))
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 17.0, cy - 14.0), Vector2(x - 27.0, cy - 38.0), Vector2(x - 6.0, cy - 22.0),
	]), C_STONE)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + 17.0, cy - 14.0), Vector2(x + 27.0, cy - 38.0), Vector2(x + 6.0, cy - 22.0),
	]), C_STONE)
	draw_circle(Vector2(x, cy), 24.0, Color(0.102, 0.051, 0.18))
	draw_circle(Vector2(x - float(dir) * 2.0, cy - 4.0), 20.0, Color(0.176, 0.055, 0.31))
	draw_circle(Vector2(x, cy + 8.0), 10.0, Color(C_STONE_LIGHT.r, C_STONE_LIGHT.g, C_STONE_LIGHT.b, 0.55))
	var ex: float = float(dir) * 4.0
	draw_circle(Vector2(x + ex - 8.0, cy - 4.0), 5.5, C_VIOLET)
	draw_circle(Vector2(x + ex + 8.0, cy - 4.0), 5.5, C_VIOLET)
	draw_circle(Vector2(x + ex - 8.0 + float(dir) * 1.5, cy - 4.0), 2.2, C_CREAM)
	draw_circle(Vector2(x + ex + 8.0 + float(dir) * 1.5, cy - 4.0), 2.2, C_CREAM)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + ex - 6.0, cy + 8.0), Vector2(x + ex - 3.0, cy + 15.0), Vector2(x + ex, cy + 8.0),
	]), C_CREAM)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + ex + 1.0, cy + 8.0), Vector2(x + ex + 4.0, cy + 15.0), Vector2(x + ex + 7.0, cy + 8.0),
	]), C_CREAM)

func _draw_flyer(e: Dictionary) -> void:
	var x: float = e["x"]
	var y: float = e["y"]
	var flap: float = sin(_anim_time * 12.0 + x * 0.02)
	draw_circle(Vector2(x, y + 30.0), 16.0, Color(0.0, 0.0, 0.0, 0.18))
	# Left wing.
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 9.0, y - 3.0), Vector2(x - 44.0, y - 14.0 - flap * 15.0),
		Vector2(x - 36.0, y + 8.0), Vector2(x - 12.0, y + 7.0),
	]), C_STONE)
	# Right wing.
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + 9.0, y - 3.0), Vector2(x + 44.0, y - 14.0 - flap * 15.0),
		Vector2(x + 36.0, y + 8.0), Vector2(x + 12.0, y + 7.0),
	]), C_STONE)
	draw_line(Vector2(x - 13.0, y), Vector2(x - 34.0, y - 8.0 - flap * 10.0), C_STONE_LIGHT, 2.5)
	draw_line(Vector2(x + 13.0, y), Vector2(x + 34.0, y - 8.0 - flap * 10.0), C_STONE_LIGHT, 2.5)
	# Ears and body.
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 12.0, y - 12.0), Vector2(x - 15.0, y - 30.0), Vector2(x - 4.0, y - 16.0),
	]), C_STONE_DARK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + 12.0, y - 12.0), Vector2(x + 15.0, y - 30.0), Vector2(x + 4.0, y - 16.0),
	]), C_STONE_DARK)
	draw_circle(Vector2(x, y), 19.0, Color(0.102, 0.051, 0.18))
	draw_circle(Vector2(x, y + 5.0), 11.0, C_STONE)
	draw_circle(Vector2(x - 7.5, y - 4.0), 4.6, C_PINK)
	draw_circle(Vector2(x + 7.5, y - 4.0), 4.6, C_PINK)
	draw_circle(Vector2(x - 7.0, y - 4.0), 2.0, C_GOLD_LIGHT)
	draw_circle(Vector2(x + 8.0, y - 4.0), 2.0, C_GOLD_LIGHT)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 5.0, y + 6.0), Vector2(x - 2.5, y + 12.0), Vector2(x, y + 6.0),
	]), C_CREAM)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + 1.0, y + 6.0), Vector2(x + 3.5, y + 12.0), Vector2(x + 6.0, y + 6.0),
	]), C_CREAM)
