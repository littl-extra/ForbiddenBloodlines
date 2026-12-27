extends SceneTree
## March fog render: one long march east from home,
## camera on the road's midpoint. The walked road
## must read explored end to end, country off it
## fogged. xvfb-run godot --path . --resolution
## 720x1280 -s tools/marchfog_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/maplove_renders/"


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
	for i in 5:
		await process_frame
	var world = scene.world
	# Through the real confirm door, so the arrival
	# words and the gathered mid-road cache show.
	scene._ask_march(Vector2i(28, 100))
	scene._confirm_march()
	scene._process(10.0)
	var road_seen: bool = world.warband_pos == Vector2i(28, 100)
	for x in range(8, 29):
		if not world.is_explored(Vector2i(x, 100)):
			road_seen = false
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(18, 100))
	scene._cam_zoom = 2.6
	scene._apply_camera()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MARCHFOG ", label, " road_seen=", road_seen,
		" off_road_fogged=",
		not world.is_explored(Vector2i(18, 80)),
		" explored=", world.explored.size(),
		" wood=", int(world.inventory["wood"]),
		" cache_taken=", world.caches_taken.has("18,100"),
		" message=", scene._message)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "marchfog_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
