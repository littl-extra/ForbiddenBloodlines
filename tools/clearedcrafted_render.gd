extends SceneTree
## Clearedcrafted render (TODO 8): a day 1 record
## naming seven nets and three plots cleared past
## the starter. The nets stand, so cleared ground
## stands at the one plot the leftover wood paid;
## farm whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/clearedcrafted_render.gd -- portrait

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
	var file := FileAccess.open(
		"user://clearedcrafted_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"net": 7},
		"expedition": {"day": 1},
		"homestead": {"day": 1, "plots": [
			{"state": "bare", "crop": "", "growth": 0.0,
				"watered": false, "unlocked": true},
			{"state": "bare", "crop": "", "growth": 0.0,
				"watered": false, "unlocked": true},
			{"state": "bare", "crop": "", "growth": 0.0,
				"watered": false, "unlocked": true},
			{"state": "bare", "crop": "", "growth": 0.0,
				"watered": false, "unlocked": true},
			{"state": "bare", "crop": "", "growth": 0.0,
				"watered": false, "unlocked": true},
			{"state": "bare", "crop": "", "growth": 0.0,
				"watered": false, "unlocked": true},
			{"state": "bare", "crop": "", "growth": 0.0,
				"watered": false, "unlocked": true}]}}))
	file.close()
	gs.load_game("user://clearedcrafted_save.json")
	DirAccess.remove_absolute(
		"user://clearedcrafted_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CLEAREDCRAFTED ", label,
		" nets=", gs.inventory.get("net", -1),
		" plot5=", gs.homestead.plots[4].get("unlocked"),
		" plot6=", gs.homestead.plots[5].get("unlocked"),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "clearedcrafted_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
