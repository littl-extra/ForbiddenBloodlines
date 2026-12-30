extends SceneTree
## Crowdpantry render (TODO 8): a day 1 record naming
## fifty creatures. The roster stands at nets paid, so
## eight stand and the map reads whole. One label per
## run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/crowdpantry_render.gd -- portrait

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
	var crowd: Array = []
	for i in range(50):
		crowd.append({"id": "crowd_%d" % i,
			"name": "Crowd %d" % i,
			"dominant": "briar"})
	var file := FileAccess.open(
		"user://crowdpantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": crowd},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://crowdpantry_save.json")
	DirAccess.remove_absolute("user://crowdpantry_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CROWDPANTRY ", label,
		" roster=", gs.roster().size(),
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "crowdpantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
