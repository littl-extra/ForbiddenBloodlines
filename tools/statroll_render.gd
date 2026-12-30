extends SceneTree
## Statroll render (TODO 8): a day 1 record naming a
## tier 1 Thorn Hare with 999 stats. Stats stand at
## the species roll, so the map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/statroll_render.gd -- portrait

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
		"user://statroll_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": [
			{"id": "stat_1", "name": "Thorn Hare",
				"dominant": "briar",
				"species": "Thorn Hare", "tier": 1,
				"level": 1,
				"stats": {"hp": 999, "power": 999,
					"guard": 999, "speed": 999,
					"poise": 999}}]},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://statroll_save.json")
	DirAccess.remove_absolute("user://statroll_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("STATROLL ", label,
		" stats=", gs.expedition.roster[0]["stats"],
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "statroll_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
