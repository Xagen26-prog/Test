class_name TouchControls
extends Control

const RADIUS := 74.0
const JUMP_RADIUS := 90.0

const C_CREAM := Color(0.965, 0.91, 1.0)
const C_GOLD := Color(0.851, 0.698, 0.298, 0.75)
const C_PINK := Color(0.776, 0.42, 1.0, 0.8)

var enabled := true
var left_held := false
var right_held := false
var jump_held := false
var jump_queued := false

var _touches: Dictionary = {}
var _mouse_action := ""
var _mouse_down := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func _buttons() -> Array[Dictionary]:
	var vp := size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = get_viewport_rect().size
	var base_y := vp.y - 132.0
	return [
		{"action": "left", "pos": Vector2(44.0 + 84.0, base_y), "radius": RADIUS},
		{"action": "right", "pos": Vector2(44.0 + 84.0 + 184.0, base_y), "radius": RADIUS},
		{"action": "jump", "pos": Vector2(vp.x - 144.0, vp.y - 150.0), "radius": JUMP_RADIUS},
	]

func _action_at(pos: Vector2) -> String:
	if not enabled:
		return ""
	for b in _buttons():
		var center: Vector2 = b["pos"]
		var radius: float = b["radius"] * 1.08
		if center.distance_to(pos) <= radius:
			return b["action"]
	return ""

func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		var idx: int = event.index
		if event.pressed:
			var action := _action_at(event.position)
			if action != "":
				_touches[idx] = action
				if action == "jump":
					jump_queued = true
				_refresh()
				get_viewport().set_input_as_handled()
		elif _touches.has(idx):
			_touches.erase(idx)
			_refresh()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var idx: int = event.index
		if _touches.has(idx):
			var old: String = _touches[idx]
			if old == "left" or old == "right":
				var action := _action_at(event.position)
				if action == "left" or action == "right":
					_touches[idx] = action
					_refresh()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var action := _action_at(event.position)
			if action != "":
				_mouse_down = true
				_mouse_action = action
				if action == "jump":
					jump_queued = true
				_refresh()
				get_viewport().set_input_as_handled()
		elif _mouse_down:
			_mouse_down = false
			_mouse_action = ""
			_refresh()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_down:
		if _mouse_action == "left" or _mouse_action == "right":
			var action := _action_at(event.position)
			if action == "left" or action == "right":
				_mouse_action = action
				_refresh()

func _is_active(action: String) -> bool:
	if _mouse_down and _mouse_action == action:
		return true
	return _touches.values().has(action)

func _refresh() -> void:
	left_held = _is_active("left")
	right_held = _is_active("right")
	jump_held = _is_active("jump")
	queue_redraw()

func consume_jump() -> bool:
	if jump_queued:
		jump_queued = false
		return true
	return false

func reset_input() -> void:
	_touches.clear()
	_mouse_down = false
	_mouse_action = ""
	jump_queued = false
	_refresh()

func _draw() -> void:
	if not enabled:
		return
	for b in _buttons():
		var pos: Vector2 = b["pos"]
		var r: float = b["radius"]
		var action: String = b["action"]
		var held := false
		if action == "left":
			held = left_held
		elif action == "right":
			held = right_held
		elif action == "jump":
			held = jump_held
		var border := C_GOLD if action != "jump" else C_PINK
		if held:
			draw_circle(pos, r + 7.0, Color(border.r, border.g, border.b, 0.2))
		draw_circle(pos, r, Color(0.04, 0.02, 0.09, 0.55))
		draw_circle(pos, r - 4.0, Color(0.18, 0.07, 0.32, 0.78 if held else 0.58))
		draw_arc(pos, r - 2.0, 0.0, TAU, 44, Color(border.r, border.g, border.b, 0.95 if held else 0.75), 4.0, true)
		draw_arc(pos, r - 11.0, PI * 1.05, PI * 1.65, 16, Color(1.0, 1.0, 1.0, 0.13), 3.0, true)
		var ink := Color(0.965, 0.91, 1.0, 0.95)
		if action == "left":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(-24.0, 0.0), pos + Vector2(15.0, -24.0), pos + Vector2(15.0, 24.0)]), ink)
		elif action == "right":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(24.0, 0.0), pos + Vector2(-15.0, -24.0), pos + Vector2(-15.0, 24.0)]), ink)
		else:
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0.0, -34.0), pos + Vector2(30.0, 2.0), pos + Vector2(11.0, 2.0),
				pos + Vector2(11.0, 30.0), pos + Vector2(-11.0, 30.0), pos + Vector2(-11.0, 2.0),
				pos + Vector2(-30.0, 2.0),
			]), ink)
