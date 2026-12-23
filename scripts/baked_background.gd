class_name BakedBackground
extends Control

const TEXTURE: Texture2D = preload("res://assets/background/baked_hall.png")
const SOURCE_SIZE := Vector2(1920.0, 1080.0)
const PARALLAX := 0.32

var camera_x := 960.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if TEXTURE == null:
		return
	var vp := get_viewport_rect().size
	var sc := maxf(1.0, vp.y / SOURCE_SIZE.y)
	var tw := SOURCE_SIZE.x * sc
	var th := SOURCE_SIZE.y * sc
	var period := tw * 2.0
	var y := (vp.y - th) * 0.5
	var scroll := fposmod(camera_x * PARALLAX, period)
	var base := -scroll
	var k := int(floor(-base / period)) - 1
	while base + float(k) * period < vp.x + period:
		var x := base + float(k) * period
		draw_texture_rect(TEXTURE, Rect2(x, y, tw, th), false)
		# Mirror every second tile. A mirrored copy makes the 1920x1080 image
		# tile without seams, using only one texture in memory.
		draw_set_transform(Vector2(x + tw * 2.0, y), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(TEXTURE, Rect2(0.0, 0.0, tw, th), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		k += 1
