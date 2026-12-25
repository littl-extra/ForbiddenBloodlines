extends SceneTree
## Map love render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/maplove_render.gd -- portrait_default
## Labels: <portrait|landscape>_<default|country|
## fogedge|zoomin|zoomout|river|den|spire>.
## Country reveals the road corridor home to farmstead
## plus both first dens, the explored country a player
## owns after the first days. Fogedge stares at the
## reveal boundary. River and spire reveal their ground
## so terrain and landmarks read without fog help.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/maplove_renders/"


func _init() -> void:
	_run()


func _reveal_corridor(scene) -> void:
	var world = scene.world
	for x in range(8, 36, 3):
		world.reveal(Vector2i(x, 100), 3)
	world.reveal(Vector2i(18, 88), 3)
	world.reveal(Vector2i(18, 112), 3)
	world.reveal(Vector2i(30, 100), 3)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_default"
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
	var target := Vector2i(8, 100)
	if label.contains("country") or label.contains("zoomin") \
			or label.contains("zoomout"):
		_reveal_corridor(scene)
		world.warband_pos = Vector2i(22, 100)
		target = Vector2i(22, 100)
	elif label.contains("fogedge"):
		_reveal_corridor(scene)
		world.warband_pos = Vector2i(30, 100)
		target = Vector2i(36, 100)
	elif label.contains("river"):
		for x in range(88, 116, 3):
			world.reveal(Vector2i(x, 100), 3)
		world.reveal(Vector2i(85, 95), 3)
		world.warband_pos = Vector2i(88, 100)
		target = Vector2i(90, 100)
	elif label.contains("den"):
		_reveal_corridor(scene)
		world.warband_pos = Vector2i(16, 92)
		target = Vector2i(18, 90)
	elif label.contains("path"):
		_reveal_corridor(scene)
		world.warband_pos = Vector2i(14, 100)
		target = Vector2i(20, 100)
	elif label.contains("beacon"):
		_reveal_corridor(scene)
		var gs = root.get_node_or_null("GameState")
		if gs != null:
			gs.expedition = world
		world.warband_pos = Vector2i(14, 96)
		target = Vector2i(18, 90)
	elif label.contains("spire"):
		world.reveal(Vector2i(188, 100), 4)
		world.reveal(Vector2i(145, 50), 4)
		world.warband_pos = Vector2i(184, 100)
		target = Vector2i(188, 100)
	scene._rebuild()
	if label.contains("path"):
		scene._ask_march(Vector2i(28, 100))
	scene._cam_target = scene.hex_to_world(target)
	if label.contains("zoomin"):
		scene._cam_zoom = 0.55
	elif label.contains("zoomout"):
		scene._cam_zoom = 3.2
	scene._apply_camera()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var cam: Camera3D = scene._camera
	print("CAM ", label, " zoom=", scene._cam_zoom,
		" target=", scene._cam_target,
		" pos=", cam.position, " fov=", cam.fov,
		" explored=", world.explored.size())
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "map_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
