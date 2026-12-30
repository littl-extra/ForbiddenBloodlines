extends SceneTree
## Croppantry render (TODO 8): a day 1 save naming
## a million wheat, turnips, and ember peppers.
## Pantry crops stand at harvests lived, so
## thirty-two, thirty-two, and sixteen stand
## through Continue; farm whole. One label per
## run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/croppantry_render.gd -- portrait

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
		"user://croppantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"wheat": 999999, "turnip": 999999,
			"ember_pepper": 999999}}))
	file.close()
	gs.load_game("user://croppantry_save.json")
	DirAccess.remove_absolute(
		"user://croppantry_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CROPPANTRY ", label,
		" wheat=", int(gs.inventory.get("wheat", -1)),
		" turnip=", int(gs.inventory.get("turnip", -1)),
		" ember=", int(gs.inventory.get(
			"ember_pepper", -1)),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "croppantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
