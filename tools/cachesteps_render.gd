extends SceneTree
## Cachesteps render (TODO 8): a day 1 record
## naming forty caches taken. Nearest thirty
## stand, the map reads whole. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/cachesteps_render.gd -- portrait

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
	var named_taken := {}
	for cx in range(0, 61):
		for cy in range(60, 141):
			if named_taken.size() >= 40:
				continue
			var cell := Vector2i(cx, cy)
			if Expedition.cache_at(cell) != "" \
					and Expedition._hex_distance(
						Vector2i(8, 100), cell) <= 30:
				named_taken["%d,%d" % [cx, cy]] = true
	var file := FileAccess.open(
		"user://cachesteps_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"caches_taken": named_taken},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://cachesteps_save.json")
	DirAccess.remove_absolute(
		"user://cachesteps_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CACHESTEPS ", label,
		" named=", named_taken.size(),
		" taken=", gs.expedition.caches_taken.size(),
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "cachesteps_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
