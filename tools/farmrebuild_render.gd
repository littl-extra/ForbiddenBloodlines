extends SceneTree
## Farm rebuild render walk, one orientation per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/farmrebuild_render.gd -- portrait_before
## Suffix names the shot; size follows the suffix word.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/farmrebuild_renders/"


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
	for i in 5:
		await process_frame
	if label.contains("life"):
		scene._assign_demo_workers()
		for i in range(4):
			scene.farm.plots[i]["state"] = "growing"
			scene.farm.plots[i]["crop"] = "wheat"
			scene.farm.plots[i]["watered"] = true
			scene.farm.plots[i]["growth"] = 500.0
		scene.farm.queue_recipe("flour")
		scene._rebuild_world()
	if label.contains("menu"):
		for node in scene.find_children("*", "Button", true, false):
			if (node as Button).text == "Menu":
				(node as Button).pressed.emit()
	for i in 50:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "farm_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
	quit(0)
