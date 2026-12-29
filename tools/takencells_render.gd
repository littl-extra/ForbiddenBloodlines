extends SceneTree
## Taken-cells render (TODO 8): a taken record naming the
## honest road cache, a junk word, an off-map cell, and
## home ground holding no cache. The heal keeps only the
## real cache cell; the map reads whole. One label per
## run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/takencells_render.gd -- portrait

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
		"user://takencells_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"caches_taken": {
			"18,100": true, "evil": true,
			"9999,-50": true, "8,100": true}},
		"homestead": {}}))
	file.close()
	gs.load_game("user://takencells_save.json")
	DirAccess.remove_absolute("user://takencells_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("TAKENCELLS ", label,
		" taken=", gs.expedition.caches_taken.size(),
		" road=", gs.expedition.caches_taken.has("18,100"),
		" evil=", gs.expedition.caches_taken.has("evil"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "takencells_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
