extends SceneTree
## Fogsteps render (TODO 8): a day 1 record
## naming the whole fog disc explored. A disc
## a step plus home stands, the map reads
## whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/fogsteps_render.gd -- portrait

const Expedition = preload("res://src/expedition.gd")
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
	var named_fog := {}
	for fx in range(0, 200):
		for fy in range(0, 200):
			if Expedition._hex_distance(
					Vector2i(8, 100),
					Vector2i(fx, fy)) <= 34:
				named_fog["%d,%d" % [fx, fy]] = true
	var file := FileAccess.open(
		"user://fogsteps_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"explored": named_fog},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://fogsteps_save.json")
	DirAccess.remove_absolute(
		"user://fogsteps_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FOGSTEPS ", label,
		" named=", named_fog.size(),
		" explored=", gs.expedition.explored.size(),
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "fogsteps_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
