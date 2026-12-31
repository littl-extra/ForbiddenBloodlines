extends SceneTree
## Claimroad render (TODO 8): a day 3 record
## naming the Sawmill and the Crag Mine claimed.
## The Sawmill stands, the Mine leaves, the map
## reads whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/claimroad_render.gd -- portrait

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
		"user://claimroad_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3, "nodes": [
			{"id": "sawmill", "claimed": true},
			{"id": "mine", "claimed": true}]},
		"homestead": {"day": 3}}))
	file.close()
	gs.load_game("user://claimroad_save.json")
	DirAccess.remove_absolute(
		"user://claimroad_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CLAIMROAD ", label,
		" sawmill=", bool(gs.expedition
			.node_by_id("sawmill")["claimed"]),
		" mine=", bool(gs.expedition
			.node_by_id("mine")["claimed"]),
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "claimroad_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
