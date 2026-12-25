extends SceneTree
## Cache indicator render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/cachelove_render.gd -- portrait_after
## Labels: <portrait|landscape>_<before|after> default
## zoom over the explored corridor cache cluster,
## <portrait|landscape>_fogedge staring at the reveal
## boundary (explored caches beacon, unexplored ground
## beyond shows nothing), <portrait|landscape>_zoomout
## for distance read. Setup identical before and after
## so the pair is an honest comparison.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/cachelove_renders/"
const Expedition = preload("res://src/expedition.gd")


func _init() -> void:
	_run()


func _reveal_corridor(scene) -> void:
	var world = scene.world
	for x in range(8, 34, 3):
		world.reveal(Vector2i(x, 100), 3)
	world.reveal(Vector2i(18, 88), 3)
	world.reveal(Vector2i(18, 112), 3)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_after"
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
	for i in 5:
		await process_frame
	var world = scene.world
	_reveal_corridor(scene)
	world.warband_pos = Vector2i(14, 100)
	var target := Vector2i(25, 98)
	if label.contains("fogedge"):
		target = Vector2i(31, 100)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(target)
	if label.contains("zoomout"):
		scene._cam_zoom = 2.6
	scene._apply_camera()
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	# Print the cache truth in frame country: explored
	# caches must beacon, unexplored must not exist.
	for y in range(92, 110):
		for x in range(14, 42):
			var cell := Vector2i(x, y)
			var cache := Expedition.cache_at(cell)
			if cache != "":
				print("CACHE ", cell, " ", cache, " ",
					Expedition.terrain_kind(cell),
					" explored=", world.is_explored(cell))
	var beacons := 0
	for child in scene._dynamic.get_children():
		if String(child.name).begins_with("CacheBeacon"):
			beacons += 1
	print("BEACONS ", beacons, " zoom=", scene._cam_zoom)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "cache_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
