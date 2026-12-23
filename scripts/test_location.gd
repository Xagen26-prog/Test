extends Node2D
## Drives the procedural test location: layout, shader uniforms, seed, pause and UI.
## All tunable values live in the inspector exports below and are pushed to shader uniforms.

const BASE_SIZE := Vector2(1920.0, 1080.0)
const FLOOR_BASE_TOP := 885.6
const ROSE_BASE_POS := Vector2(1180.0, 70.0)
const BANNER_BASE_POS := Vector2(126.0, 92.0)
const SCONCE_BASE_POS := Vector2(735.0, 470.0)
const EMBERS_BASE_POS := Vector2(735.0, 392.0)
const SEED_MAX := 99999
const SEED_MOD := 97.0

@export_category("Seed & Animation")
@export var initial_seed: int = 1337
@export var randomize_seed_on_start: bool = false
@export_range(0.0, 4.0) var animation_speed: float = 1.0
@export var start_paused: bool = false

@export_category("Wall Bricks")
@export var brick_scale: Vector2 = Vector2(5.0, 4.0)
@export_range(0.002, 0.08, 0.001) var mortar_width: float = 0.018
@export var wall_base_color: Color = Color("2e1652")
@export var wall_highlight_color: Color = Color("6b3ab0")
@export var wall_deep_color: Color = Color("140924")
@export var wall_mortar_color: Color = Color("1d0e33")
@export var wall_light_color: Color = Color("9b30ff")
@export_range(0.0, 3.0) var wall_light_intensity: float = 0.95
@export_range(0.0, 1.0) var vignette_strength: float = 0.78

@export_category("Rose Window")
@export_range(6, 16, 1) var rose_petals: int = 12
@export_range(0.05, 3.0) var rose_glow_speed: float = 0.8
@export_range(0.2, 2.0) var rose_glow_strength: float = 1.0
@export var rose_glass_color_a: Color = Color("7a26cc")
@export var rose_glass_color_b: Color = Color("9b30ff")
@export var rose_glass_color_c: Color = Color("c66bff")
@export var rose_frame_color: Color = Color("2e1652")
@export var rose_frame_highlight: Color = Color("6b3ab0")
@export var rose_halo_color: Color = Color("9b30ff")
@export_range(0.62, 0.75) var rose_glass_radius: float = 0.695
@export_range(0.84, 0.95) var rose_outer_radius: float = 0.905

@export_category("Banner")
@export_range(0.0, 4.0) var banner_sway_speed: float = 1.25
@export_range(0.0, 0.08) var banner_sway_strength: float = 0.028
@export var banner_cloth_color: Color = Color("4a1c78")
@export var banner_cloth_shadow_color: Color = Color("2d0e4f")
@export var banner_trim_color: Color = Color("b88c5a")
@export var banner_trim_shadow_color: Color = Color("8a6d3b")
@export var banner_cross_color: Color = Color("d9b8ff")
@export_range(0.08, 0.40) var banner_notch_depth: float = 0.23
@export_range(0.015, 0.060) var banner_trim_width: float = 0.034

@export_category("Sconce & Flame")
@export_range(0.0, 2.0) var sconce_glow_intensity: float = 0.42
@export_range(0.3, 1.0) var sconce_glow_radius: float = 0.80
@export var sconce_glow_inner_color: Color = Color("c66bff")
@export var sconce_glow_outer_color: Color = Color("7a26cc")
@export_range(0.0, 2.0) var flame_time_scale: float = 1.0
@export_range(0.20, 0.70) var flame_width: float = 0.40
@export_range(0.40, 0.95) var flame_height: float = 0.86
@export_range(0.0, 1.5) var flame_glow_amount: float = 0.50
@export var flame_color_core: Color = Color("f6e8ff")
@export var flame_color_edge: Color = Color("a63bff")

@export_category("Flicker (Torch, Glow, Floor)")
@export_range(0.1, 20.0) var flicker_speed: float = 6.5
@export_range(0.0, 0.80) var flicker_amount: float = 0.16

@export_category("Floor & Carpet")
@export_range(1.0, 8.0) var floor_tile_scale: float = 3.6
@export_range(0.30, 1.20) var floor_perspective: float = 0.70
@export_range(0.25, 0.80) var floor_horizon: float = 0.45
@export var floor_dark_color: Color = Color("170b29")
@export var floor_light_color: Color = Color("22103d")
@export var floor_grout_color: Color = Color("0d0618")
@export_range(0.0, 2.0) var floor_light_intensity: float = 1.0
@export_range(0.06, 0.20) var carpet_half_top: float = 0.105
@export_range(0.10, 0.35) var carpet_half_bottom: float = 0.190
@export var carpet_color: Color = Color("5e248f")
@export var carpet_accent_color: Color = Color("c05ca8")
@export var carpet_shadow_color: Color = Color("2d0e4f")

@export_category("Embers")
@export_range(1, 128, 1) var ember_amount: int = 64
@export_range(0.5, 8.0) var ember_lifetime: float = 3.4
@export_range(0.0, 2.0) var ember_speed_scale: float = 1.0

@onready var _wall_rect: ColorRect = $Wall
@onready var _floor_rect: ColorRect = $Floor
@onready var _rose_rect: ColorRect = $RoseWindow
@onready var _banner_node: Node2D = $Banner
@onready var _banner_cloth: ColorRect = $Banner/BannerCloth
@onready var _sconce_node: Node2D = $Sconce
@onready var _glow_rect: ColorRect = $Sconce/Glow
@onready var _flame1_rect: ColorRect = $Sconce/Flame1
@onready var _flame2_rect: ColorRect = $Sconce/Flame2
@onready var _embers: CPUParticles2D = $Embers
@onready var _ui: Control = $UI
@onready var _debug_label: Label = $UI/DebugLabel
@onready var _seed_button: Button = $UI/Buttons/SeedButton
@onready var _pause_button: Button = $UI/Buttons/PauseButton

var _wall_mat: ShaderMaterial
var _floor_mat: ShaderMaterial
var _rose_mat: ShaderMaterial
var _banner_mat: ShaderMaterial
var _glow_mat: ShaderMaterial
var _flame1_mat: ShaderMaterial
var _flame2_mat: ShaderMaterial

var _current_seed: int = 1337
var _anim_time: float = 0.0
var _paused: bool = false
var _debug_timer: float = 0.0

func _ready() -> void:
	_wall_mat = _wall_rect.material as ShaderMaterial
	_floor_mat = _floor_rect.material as ShaderMaterial
	_rose_mat = _rose_rect.material as ShaderMaterial
	_banner_mat = _banner_cloth.material as ShaderMaterial
	_glow_mat = _glow_rect.material as ShaderMaterial
	_flame1_mat = _flame1_rect.material as ShaderMaterial
	_flame2_mat = _flame2_rect.material as ShaderMaterial

	_current_seed = clampi(initial_seed, 1, SEED_MAX)
	if randomize_seed_on_start:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		_current_seed = rng.randi_range(1, SEED_MAX)
	_paused = start_paused
	_anim_time = 0.0

	_style_ui()
	_pause_button.set_pressed_no_signal(_paused)
	_seed_button.pressed.connect(_on_seed_pressed)
	_pause_button.toggled.connect(_on_pause_toggled)
	get_viewport().size_changed.connect(_on_viewport_resized)

	_apply_all()
	_update_pause_state()
	_refresh_debug()

func _process(delta: float) -> void:
	if not _paused:
		_anim_time += delta * animation_speed
		_push_animation_time()
	_debug_timer += delta
	if _debug_timer >= 0.1:
		_debug_timer = 0.0
		_refresh_debug()

func _unhandled_input(event: InputEvent) -> void:
	# Touch input is converted to a left mouse click (emulate_mouse_from_touch is on).
	# Buttons consume their own clicks, so this path only fires for free taps on the scene.
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_next_seed()
			get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

func _layout_scene() -> void:
	# With stretch aspect "expand" the logical viewport grows past 1920x1080 on
	# non-16:9 screens. Keep the 16:9 composition centred and let wall/floor fill.
	var vp: Vector2 = get_viewport_rect().size
	var extra := Vector2(maxf(vp.x - BASE_SIZE.x, 0.0), maxf(vp.y - BASE_SIZE.y, 0.0))
	var shift: Vector2 = extra * 0.5

	# A Control parented directly to Node2D does not inherit the viewport size.
	_ui.position = Vector2.ZERO
	_ui.size = vp

	# Wall and UI cover the whole visible rectangle; the 16:9 stage is centred by shift.
	_wall_rect.position = Vector2.ZERO
	_wall_rect.size = vp

	var floor_top: float = FLOOR_BASE_TOP + shift.y
	_floor_rect.position = Vector2(0.0, floor_top)
	_floor_rect.size = Vector2(vp.x, maxf(vp.y - floor_top, 1.0))

	_rose_rect.position = ROSE_BASE_POS + shift
	_banner_node.position = BANNER_BASE_POS + shift
	_sconce_node.position = SCONCE_BASE_POS + shift
	_embers.position = EMBERS_BASE_POS + shift

func _refresh_light_positions() -> void:
	# Convert the glow centre into wall UV and floor-local UV so light follows the fixture.
	var vp: Vector2 = get_viewport_rect().size
	var glow_center: Vector2 = _glow_rect.global_position + _glow_rect.size * 0.5
	_wall_mat.set_shader_parameter("light_pos", Vector2(glow_center.x / vp.x, glow_center.y / vp.y))

	var floor_pos: Vector2 = _floor_rect.position
	var floor_size: Vector2 = _floor_rect.size
	_floor_mat.set_shader_parameter(
		"light_pos",
		Vector2((glow_center.x - floor_pos.x) / floor_size.x, (glow_center.y - floor_pos.y) / floor_size.y)
	)

func _on_viewport_resized() -> void:
	_layout_scene()
	_refresh_light_positions()

# ---------------------------------------------------------------------------
# Shader parameters
# ---------------------------------------------------------------------------

func _seed_value(multiplier: float, offset: float) -> float:
	return fposmod(float(_current_seed) * multiplier + offset, SEED_MOD) + 0.37

func _apply_all() -> void:
	_layout_scene()
	_apply_shader_parameters()
	_refresh_light_positions()
	_push_animation_time()
	_apply_seed()

func _apply_shader_parameters() -> void:
	# Wall bricks.
	_wall_mat.set_shader_parameter("brick_scale", brick_scale)
	_wall_mat.set_shader_parameter("mortar_width", mortar_width)
	_wall_mat.set_shader_parameter("base_color", wall_base_color)
	_wall_mat.set_shader_parameter("highlight_color", wall_highlight_color)
	_wall_mat.set_shader_parameter("deep_color", wall_deep_color)
	_wall_mat.set_shader_parameter("mortar_color", wall_mortar_color)
	_wall_mat.set_shader_parameter("light_intensity", wall_light_intensity)
	_wall_mat.set_shader_parameter("light_color", wall_light_color)
	_wall_mat.set_shader_parameter("flicker_speed", flicker_speed)
	_wall_mat.set_shader_parameter("flicker_amount", flicker_amount)
	_wall_mat.set_shader_parameter("vignette_strength", vignette_strength)

	# Rose window.
	_rose_mat.set_shader_parameter("petals", rose_petals)
	_rose_mat.set_shader_parameter("glow_speed", rose_glow_speed)
	_rose_mat.set_shader_parameter("glow_strength", rose_glow_strength)
	_rose_mat.set_shader_parameter("glass_color_a", rose_glass_color_a)
	_rose_mat.set_shader_parameter("glass_color_b", rose_glass_color_b)
	_rose_mat.set_shader_parameter("glass_color_c", rose_glass_color_c)
	_rose_mat.set_shader_parameter("frame_color", rose_frame_color)
	_rose_mat.set_shader_parameter("frame_highlight", rose_frame_highlight)
	_rose_mat.set_shader_parameter("halo_color", rose_halo_color)
	_rose_mat.set_shader_parameter("glass_radius", rose_glass_radius)
	_rose_mat.set_shader_parameter("outer_radius", rose_outer_radius)

	# Banner.
	_banner_mat.set_shader_parameter("sway_speed", banner_sway_speed)
	_banner_mat.set_shader_parameter("sway_strength", banner_sway_strength)
	_banner_mat.set_shader_parameter("aspect_ratio", _banner_cloth.size.x / _banner_cloth.size.y)
	_banner_mat.set_shader_parameter("notch_depth", banner_notch_depth)
	_banner_mat.set_shader_parameter("trim_width", banner_trim_width)
	_banner_mat.set_shader_parameter("cloth_color", banner_cloth_color)
	_banner_mat.set_shader_parameter("cloth_shadow_color", banner_cloth_shadow_color)
	_banner_mat.set_shader_parameter("trim_color", banner_trim_color)
	_banner_mat.set_shader_parameter("trim_shadow_color", banner_trim_shadow_color)
	_banner_mat.set_shader_parameter("cross_color", banner_cross_color)

	# Sconce glow and both flames.
	_glow_mat.set_shader_parameter("intensity", sconce_glow_intensity)
	_glow_mat.set_shader_parameter("glow_radius", sconce_glow_radius)
	_glow_mat.set_shader_parameter("inner_color", sconce_glow_inner_color)
	_glow_mat.set_shader_parameter("outer_color", sconce_glow_outer_color)
	_glow_mat.set_shader_parameter("flicker_speed", flicker_speed)
	_glow_mat.set_shader_parameter("flicker_amount", flicker_amount)

	for mat: ShaderMaterial in [_flame1_mat, _flame2_mat]:
		mat.set_shader_parameter("flame_width", flame_width)
		mat.set_shader_parameter("flame_height", flame_height)
		mat.set_shader_parameter("glow_amount", flame_glow_amount)
		mat.set_shader_parameter("flame_color_core", flame_color_core)
		mat.set_shader_parameter("flame_color_edge", flame_color_edge)
	_flame1_mat.set_shader_parameter("time_scale", flame_time_scale)
	_flame2_mat.set_shader_parameter("time_scale", flame_time_scale * 1.13)

	# Floor and carpet.
	_floor_mat.set_shader_parameter("tile_scale", floor_tile_scale)
	_floor_mat.set_shader_parameter("perspective", floor_perspective)
	_floor_mat.set_shader_parameter("horizon", floor_horizon)
	_floor_mat.set_shader_parameter("floor_dark", floor_dark_color)
	_floor_mat.set_shader_parameter("floor_light", floor_light_color)
	_floor_mat.set_shader_parameter("grout_color", floor_grout_color)
	_floor_mat.set_shader_parameter("carpet_half_top", carpet_half_top)
	_floor_mat.set_shader_parameter("carpet_half_bottom", carpet_half_bottom)
	_floor_mat.set_shader_parameter("carpet_color", carpet_color)
	_floor_mat.set_shader_parameter("carpet_accent", carpet_accent_color)
	_floor_mat.set_shader_parameter("carpet_shadow", carpet_shadow_color)
	_floor_mat.set_shader_parameter("light_intensity", floor_light_intensity)
	_floor_mat.set_shader_parameter("light_color", wall_light_color)
	_floor_mat.set_shader_parameter("flicker_speed", flicker_speed)
	_floor_mat.set_shader_parameter("flicker_amount", flicker_amount)

	# Embers.
	_embers.amount = ember_amount
	_embers.lifetime = ember_lifetime
	_embers.speed_scale = ember_speed_scale

func _push_animation_time() -> void:
	# All shaders share one clock value. Stopping the clock freezes every animation.
	for mat: ShaderMaterial in [_wall_mat, _floor_mat, _rose_mat, _banner_mat, _glow_mat, _flame1_mat, _flame2_mat]:
		mat.set_shader_parameter("anim_time", _anim_time)

func _apply_seed() -> void:
	# Each shader gets a decorrelated phase derived from the single visible seed.
	_wall_mat.set_shader_parameter("seed", _seed_value(0.731, 17.0))
	_floor_mat.set_shader_parameter("seed", _seed_value(1.370, 3.0))
	_rose_mat.set_shader_parameter("seed", _seed_value(0.173, 5.0))
	_banner_mat.set_shader_parameter("seed", _seed_value(0.417, 1.0))
	_glow_mat.set_shader_parameter("seed", _seed_value(0.271, 1.0))
	_flame1_mat.set_shader_parameter("seed", _seed_value(0.313, 3.0))
	_flame2_mat.set_shader_parameter("seed", _seed_value(0.571, 9.0))

# ---------------------------------------------------------------------------
# Interaction
# ---------------------------------------------------------------------------

func _next_seed() -> void:
	_current_seed = (_current_seed % SEED_MAX) + 1
	_apply_seed()
	if not _paused:
		_embers.restart()
	_refresh_debug()

func _on_seed_pressed() -> void:
	_next_seed()

func _on_pause_toggled(toggled_on: bool) -> void:
	_paused = toggled_on
	_update_pause_state()
	_refresh_debug()

func _update_pause_state() -> void:
	_embers.process_mode = Node.PROCESS_MODE_DISABLED if _paused else Node.PROCESS_MODE_INHERIT
	_pause_button.text = "RESUME" if _paused else "PAUSE"

func _refresh_debug() -> void:
	var fps: int = int(round(Engine.get_frames_per_second()))
	var state: String = "  |  PAUSED" if _paused else ""
	_debug_label.text = "FPS %d  |  SEED %d  |  TIME %.1f s%s" % [fps, _current_seed, _anim_time, state]

# ---------------------------------------------------------------------------
# UI styling
# ---------------------------------------------------------------------------

func _make_button_style(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12.0)
	style.shadow_color = Color(0.03, 0.01, 0.06, 0.55)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 4.0)
	return style

func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _make_button_style(Color(0.145, 0.055, 0.270, 0.94), Color("8a6d3b"), 2))
	button.add_theme_stylebox_override("hover", _make_button_style(Color(0.250, 0.100, 0.440, 0.98), Color("c66bff"), 2))
	button.add_theme_stylebox_override("pressed", _make_button_style(Color(0.400, 0.130, 0.680, 1.0), Color("f6e8ff"), 2))
	button.add_theme_stylebox_override("hover_pressed", _make_button_style(Color(0.478, 0.149, 0.800, 1.0), Color("f6e8ff"), 2))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", _make_button_style(Color(0.10, 0.05, 0.16, 0.8), Color("4a3a50"), 2))
	button.add_theme_color_override("font_color", Color("f6e8ff"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_font_size_override("font_size", 27)

func _style_ui() -> void:
	_style_button(_seed_button)
	_style_button(_pause_button)
	_debug_label.add_theme_font_size_override("font_size", 23)
	_debug_label.add_theme_color_override("font_color", Color(0.851, 0.722, 1.0, 0.94))
	_debug_label.add_theme_color_override("font_outline_color", Color(0.078, 0.035, 0.141, 0.96))
	_debug_label.add_theme_constant_override("outline_size", 7)
