extends SceneTree
## Wheatmilled render (TODO 8): a day 1 save naming
## thirty-two wheat beside twelve flour, eight bread,
## four bread queued, and four flour queued. The flour
## and baking stand, so the pantry wheat stands at
## four while the milling stands; farm whole. One
## label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/wheatmilled_render.gd -- portrait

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
		"user://wheatmilled_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1, "stations": {
			"mill": {"queue": ["flour", "flour",
				"flour", "flour"], "progress": 0.0},
			"oven": {"queue": ["bread", "bread",
				"bread", "bread"], "progress": 0.0}}},
		"inventory": {"wheat": 32, "flour": 12,
			"bread": 8}}))
	file.close()
	gs.load_game("user://wheatmilled_save.json")
	DirAccess.remove_absolute(
		"user://wheatmilled_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("WHEATMILLED ", label,
		" wheat=", gs.inventory.get("wheat", -1),
		" flour=", gs.inventory.get("flour", -1),
		" bread=", gs.inventory.get("bread", -1),
		" mill_queued=", gs.homestead.stations["mill"]
			["queue"].size(),
		" oven_queued=", gs.homestead.stations["oven"]
			["queue"].size(),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "wheatmilled_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
