extends SceneTree
## Battleshape render (TODO 8): an old battle-shaped
## record with junk flat fields and a named power of
## 99999, beside an honest old record. The rebuild
## pays the field heal's bounds; the map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/battleshape_render.gd -- portrait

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
		"user://battleshape_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "battleshaped", "name": "Battleshaped",
				"dominant": "kiln", "captured": true,
				"max_hp": {"x": 1}, "power": 99999,
				"guard": "yes", "speed": {"x": 1},
				"poise_max": [1], "level": 10,
				"xp": 500},
			{"id": "honestold", "name": "Honestold",
				"dominant": "briar", "captured": true,
				"max_hp": 80, "power": 30, "guard": 12,
				"speed": 11, "poise_max": 50,
				"level": 3, "xp": 40}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://battleshape_save.json")
	DirAccess.remove_absolute("user://battleshape_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("BATTLESHAPE ", label,
		" roster=", gs.roster().size(),
		" shaped_stats=", gs.roster()[0].get("stats", {}),
		" shaped_xp=", gs.roster()[0].get("xp"),
		" honest_stats=", gs.roster()[1].get("stats", {}),
		" honest_xp=", gs.roster()[1].get("xp"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "battleshape_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
