extends SceneTree
## Seedcleared render (TODO 8): a day 1 save naming
## 28 wheat seed beside sixteen wheat growing on
## sixteen unlocked plots. Seven sown stand in
## cleared ground; seed stands at 21, farm whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/seedcleared_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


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
	var gs = root.get_node_or_null("GameState")
	var plots: Array = []
	for i in range(16):
		plots.append(
			{"state": "growing", "crop": "wheat",
				"growth": 0.0, "watered": true,
				"unlocked": true})
	var file := FileAccess.open(
		"user://seedcleared_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat_seed": 28},
		"expedition": {"day": 1},
		"homestead": {"day": 1, "plots": plots}}))
	file.close()
	gs.load_game("user://seedcleared_save.json")
	DirAccess.remove_absolute(
		"user://seedcleared_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SEEDCLEARED ", label,
		" wheat_seed=", gs.inventory.get("wheat_seed", -1),
		" plot6=", gs.homestead.plots[6].get("state", ""),
		" plot7=", gs.homestead.plots[7].get("state", ""),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "seedcleared_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
