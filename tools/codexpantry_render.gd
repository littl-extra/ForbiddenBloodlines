extends SceneTree
## Codexpantry render (TODO 8): a day 4 record naming
## fifty retired parents. The codex stands at captures
## paid, so thirty-eight stand and the map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/codexpantry_render.gd -- portrait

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
	var parents: Array = []
	for i in range(50):
		parents.append({"id": "parent_%d" % i,
			"name": "Parent %d" % i,
			"dominant": "briar", "bond": 3})
	var file := FileAccess.open(
		"user://codexpantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": parents,
		"expedition": {"day": 4},
		"homestead": {"day": 4}}))
	file.close()
	gs.load_game("user://codexpantry_save.json")
	DirAccess.remove_absolute("user://codexpantry_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CODEXPANTRY ", label,
		" codex=", gs.codex.size(),
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "codexpantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
