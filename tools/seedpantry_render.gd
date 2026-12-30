extends SceneTree
## Seedpantry render (TODO 8): a day 1 save naming
## a million wheat, turnip, and ember seeds.
## Pantry seeds stand at harvests lived, so
## twenty-eight, twenty, and ten stand
## through Continue; farm whole. One label per
## run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/seedpantry_render.gd -- portrait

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
		"user://seedpantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"wheat_seed": 999999,
			"turnip_seed": 999999,
			"ember_pepper_seed": 999999}}))
	file.close()
	gs.load_game("user://seedpantry_save.json")
	DirAccess.remove_absolute(
		"user://seedpantry_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SEEDPANTRY ", label,
		" wheat_seed=", int(gs.inventory.get(
			"wheat_seed", -1)),
		" turnip_seed=", int(gs.inventory.get(
			"turnip_seed", -1)),
		" ember_seed=", int(gs.inventory.get(
			"ember_pepper_seed", -1)),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "seedpantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
