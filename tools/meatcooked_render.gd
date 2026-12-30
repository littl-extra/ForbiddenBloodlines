extends SceneTree
## Meatcooked render (TODO 8): a day 1 save naming
## eighty-six raw meat beside six roast, four skewers,
## and two roast queued. The cooking stands, so the
## pantry meat stands at seventy-four while the meals
## stand; farm whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/meatcooked_render.gd -- portrait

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
		"user://meatcooked_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1, "stations": {
			"oven": {"queue": ["roast_meat",
				"roast_meat"], "progress": 0.0}}},
		"inventory": {"raw_meat": 86,
			"roast_meat": 6,
			"ember_pepper_skewer": 4}}))
	file.close()
	gs.load_game("user://meatcooked_save.json")
	DirAccess.remove_absolute(
		"user://meatcooked_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MEATCOOKED ", label,
		" raw_meat=", gs.inventory.get("raw_meat", -1),
		" roast=", gs.inventory.get("roast_meat", -1),
		" skewer=", gs.inventory.get(
			"ember_pepper_skewer", -1),
		" oven_queued=", gs.homestead.stations["oven"]
			["queue"].size(),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "meatcooked_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
