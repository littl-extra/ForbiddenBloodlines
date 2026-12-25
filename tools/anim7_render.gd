extends SceneTree
## Farm life render walk: worker chores with props,
## hens, crop stages, pond ripples, mill wheel, oven
## smoke and ember, day-phase light. Frame strips in
## the real homestead scene, both orientations, plus
## dawn and dusk singles. Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/anim7_render.gd -- portrait
## Suffix picks orientation; size follows the word.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim7_renders/"


func _init() -> void:
	_run()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())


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
	for i in range(10):
		await process_frame
	# A working farm at midday: grain in the mill, bread
	# in the oven, crops at every stage, eggs waiting.
	scene.farm.inventory["wheat"] = 4
	scene.farm.inventory["flour"] = 3
	scene.farm.queue_recipe("flour")
	scene.farm.queue_recipe("bread")
	scene.farm.plots[0] = {"state": "growing",
		"crop": "wheat", "growth": 90.0,
		"watered": true, "unlocked": true}
	scene.farm.plots[1] = {"state": "growing",
		"crop": "wheat", "growth": 380.0,
		"watered": true, "unlocked": true}
	scene.farm.plots[2] = {"state": "growing",
		"crop": "turnip", "growth": 620.0,
		"watered": true, "unlocked": true}
	scene.farm.plots[3] = {"state": "ready",
		"crop": "ember_pepper", "growth": 1440.0,
		"watered": true, "unlocked": true}
	scene.farm.hens[0]["eggs_waiting"] = 2
	scene.farm.clock.seconds_into_day = 360.0
	scene._assign_demo_workers()
	scene._rebuild_world()
	# Four moments across the chore cycles. Life clock
	# set by hand so strips compare poses, not luck.
	for frame in range(4):
		scene._life_t = 0.4 + float(frame) * 0.55
		for i in range(6):
			await process_frame
		await _shot(label + "_f" + str(frame))
	# Day ends: dawn warmth and dusk indigo, same farm.
	scene.farm.clock.seconds_into_day = 12.0
	scene._refresh()
	scene._life_t = 1.2
	for i in range(6):
		await process_frame
	await _shot(label + "_dawn")
	scene.farm.clock.seconds_into_day = 700.0
	scene._refresh()
	for i in range(6):
		await process_frame
	await _shot(label + "_dusk")
	quit(0)
