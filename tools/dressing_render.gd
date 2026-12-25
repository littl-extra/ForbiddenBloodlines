extends SceneTree
## Dressing gaps render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/dressing_render.gd -- portrait_farm
## Labels: portrait/landscape x farm/title/card.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/dressing_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_farm"
	if args.size() > 0:
		label = String(args[0])
	var size := Vector2i(720, 1280)
	if label.begins_with("landscape"):
		size = Vector2i(1280, 720)
	root.size = size
	var scene_path := "res://homestead.tscn"
	if label.ends_with("title"):
		scene_path = "res://title.tscn"
	elif label.ends_with("card"):
		scene_path = "res://main.tscn"
	elif label.ends_with("wing"):
		scene_path = "res://roster.tscn"
	var packed: PackedScene = load(scene_path)
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 50:
		await process_frame
	if label.ends_with("wing"):
		scene._index = 2
		scene._refresh()
		for i in 30:
			await process_frame
	if label.ends_with("card"):
		scene._capture_reveal(
			{"name": "Squall Jay", "dominant": "gale",
				"tier": 1}, Vector3.ZERO)
		await create_timer(0.95).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
