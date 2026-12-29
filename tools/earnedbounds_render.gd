extends SceneTree
## Earned-bounds render (TODO 8): a mangled tier 99
## record and an honest tier 2 hybrid. The heal stands
## both at earned bounds; the map reads whole. One
## label per
## run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/earnedbounds_render.gd -- portrait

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
		"user://earnedbounds_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "mangled", "name": "Mangled",
				"dominant": "kiln", "tier": 99,
				"bond": 99, "level": 99, "xp": 99999,
				"second": "void",
				"assignment": "working",
				"assigned_job": "mill",
				"stats": {"hp": 999999, "speed": 999}},
			{"id": "honest", "name": "Honest",
				"dominant": "kiln", "tier": 2,
				"bond": 2, "level": 5, "xp": 40,
				"second": "shell",
				"assignment": "working",
				"assigned_job": "haul_mine",
				"stats": {"hp": 90, "power": 30,
					"guard": 12, "speed": 11,
					"poise": 50}}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://earnedbounds_save.json")
	DirAccess.remove_absolute("user://earnedbounds_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("EARNEDBOUNDS ", label,
		" roster=", gs.roster().size(),
		" tier=", gs.roster()[0].get("tier"),
		" bond=", gs.roster()[0].get("bond"),
		" level=", gs.roster()[0].get("level"),
		" assignment=", gs.roster()[0].get("assignment"),
		" honest_tier=", gs.roster()[1].get("tier"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "earnedbounds_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
