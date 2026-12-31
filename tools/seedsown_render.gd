extends SceneTree
## Seedsown render (TODO 8): a day 1 save naming the
## full seed bound beside two wheat, a turnip, and an
## ember already growing. The field stands, so the
## pantry seeds stand at what is left; farm whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/seedsown_render.gd -- portrait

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
		"user://seedsown_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1, "plots": [
			{"state": "growing", "crop": "wheat",
				"growth": 0.0, "watered": true,
				"unlocked": true},
			{"state": "growing", "crop": "wheat",
				"growth": 0.0, "watered": true,
				"unlocked": true},
			{"state": "growing", "crop": "turnip",
				"growth": 0.0, "watered": true,
				"unlocked": true},
			{"state": "growing", "crop": "ember_pepper",
				"growth": 0.0, "watered": true,
				"unlocked": true}]},
		"inventory": {"wheat_seed": 28,
			"turnip_seed": 20,
			"ember_pepper_seed": 10}}))
	file.close()
	gs.load_game("user://seedsown_save.json")
	DirAccess.remove_absolute(
		"user://seedsown_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SEEDSOWN ", label,
		" wheat_seed=", gs.inventory.get("wheat_seed", -1),
		" turnip_seed=", gs.inventory.get(
			"turnip_seed", -1),
		" ember_seed=", gs.inventory.get(
			"ember_pepper_seed", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "seedsown_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
