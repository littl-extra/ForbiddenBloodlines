extends SceneTree
## Timberpantry render (TODO 8): a day 1 save naming
## a million wood, fiber, and stone. Pantry timber
## stands at caches taken, so six, four, and six
## stand through Continue; map whole. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/timberpantry_render.gd -- portrait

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
	var packed: PackedScene = load("res://expedition.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 10:
		await process_frame
	var gs = root.get_node_or_null("GameState")
	var file := FileAccess.open(
		"user://timberpantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"wood": 999999,
			"fiber": 999999,
			"stone": 999999}}))
	file.close()
	gs.load_game("user://timberpantry_save.json")
	DirAccess.remove_absolute(
		"user://timberpantry_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("TIMBERPANTRY ", label,
		" wood=", int(gs.inventory.get("wood", -1)),
		" fiber=", int(gs.inventory.get("fiber", -1)),
		" stone=", int(gs.inventory.get("stone", -1)),
		" day=", gs.expedition.day)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "timberpantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
