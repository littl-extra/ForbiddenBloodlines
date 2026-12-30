## Fogfeet render (TODO 8): a partial explored record
## (mangled save) with the warband mid-country. Load
## reveals the ground under its feet, so the map reads
## the warband on lit ground with fog beyond. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/fogfeet_render.gd -- portrait
extends SceneTree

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
		"user://fogfeet_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"warband_pos":
			{"__v2i": [60, 100]}, "explored": {}},
		"homestead": {}}))
	file.close()
	gs.load_game("user://fogfeet_save.json")
	DirAccess.remove_absolute("user://fogfeet_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FOGFEET ", label,
		" feet=", gs.expedition.is_explored(
			Vector2i(60, 100)),
		" near=", gs.expedition.is_explored(
			Vector2i(62, 100)),
		" far=", gs.expedition.is_explored(
			Vector2i(190, 190)),
		" day=", gs.expedition.day,
		" move=", gs.expedition.move_left)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "fogfeet_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
