extends SceneTree
## Farm dressing render walk, one orientation per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/farm_render.gd -- portrait_before
## Suffix names the shot; size follows the suffix word.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/farm_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait"
	if args.size() > 0:
		label = String(args[0])
	var size := Vector2i(720, 1280)
	if label.begins_with("landscape"):
		size = Vector2i(1280, 720)
	root.size = size
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "farm_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
	quit(0)
