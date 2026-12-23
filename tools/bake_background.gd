extends SceneTree

# Bakes the original shader-based TestLocation backdrop into one 1920x1080 PNG.
# Run with a real renderer (not --headless), for example:
#   godot --path . --rendering-driver opengl3 --script res://tools/bake_background.gd

const OUTPUT_PATH := "res://assets/background/baked_hall.png"
const TARGET_SIZE := Vector2i(1920, 1080)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene: Node = load("res://scenes/TestLocation.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var ui := scene.get_node_or_null("UI")
	if ui != null:
		ui.visible = false
	var embers := scene.get_node_or_null("Embers")
	if embers != null:
		embers.visible = false
	scene.set_process(false)
	scene.set_physics_process(false)

	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw

	var image: Image = root.get_texture().get_image()
	if image == null:
		push_error("Bake failed: viewport texture is not available.")
		quit(1)
		return
	if image.get_size() != TARGET_SIZE:
		image.resize(TARGET_SIZE.x, TARGET_SIZE.y, Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGB8)
	var err := image.save_png(ProjectSettings.globalize_path(OUTPUT_PATH))
	if err != OK:
		push_error("Bake failed: cannot save %s (error %d)." % [OUTPUT_PATH, err])
		quit(1)
		return
	print("Baked background saved: %s (%dx%d)" % [OUTPUT_PATH, image.get_width(), image.get_height()])
	quit(0)
