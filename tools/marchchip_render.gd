extends SceneTree
## March chip render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/marchchip_render.gd -- portrait_center
## Labels: <portrait|landscape>_<center|edge|fog|
## cache|objective>. The chip must sit over its hex,
## small and transparent, in every state.

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/marchchip_renders/"


func _init() -> void:
	_run()


func _reveal_corridor(scene) -> void:
	var world = scene.world
	for x in range(8, 36, 3):
		world.reveal(Vector2i(x, 100), 3)
	world.reveal(world.node_by_id("den_briar")["pos"], 3)
	world.reveal(Vector2i(18, 112), 3)
	world.reveal(Vector2i(30, 100), 3)


func _find_cache(scene) -> Vector2i:
	var Expedition = load("res://src/expedition.gd")
	for y in range(92, 109):
		for x in range(10, 34):
			var cell := Vector2i(x, y)
			if Expedition.cache_at(cell) != "" \
					and scene.world.node_at(cell).is_empty():
				return cell
	return Vector2i(14, 100)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_center"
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
	var target := Vector2i(14, 100)
	var camera_cell := target
	world.warband_pos = Vector2i(8, 100)
	world.move_left = 30
	if label.contains("edge"):
		# The den's hex from the node, never typed: the
		# Thorn Den moved closer (2026-12-26) and typed
		# targets kept rendering the empty ground it left.
		target = world.node_by_id("den_briar")["pos"]
		camera_cell = Vector2i(11, 101)
		world.warband_pos = Vector2i(12, 98)
		scene._cam_zoom = 0.72
	elif label.contains("fog"):
		target = Vector2i(39, 100)
		camera_cell = Vector2i(35, 100)
		world.warband_pos = Vector2i(30, 100)
	elif label.contains("cache"):
		target = _find_cache(scene)
		world.reveal(target, 3)
		camera_cell = target
		world.warband_pos = target + Vector2i(-4, 0)
	elif label.contains("objective"):
		target = world.node_by_id("den_briar")["pos"]
		camera_cell = target
		world.warband_pos = Vector2i(14, 96)
		var gs = root.get_node_or_null("GameState")
		if gs != null:
			gs.expedition = world
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(camera_cell)
	scene._apply_camera()
	scene._ask_march(target)
	for i in 40:
		await process_frame
	scene._place_march_chip()
	await RenderingServer.frame_post_draw
	print("CHIP ", label, " target=", target,
		" title=", scene._popup_label.text,
		" state=", scene._chip_state.text,
		" cost=", scene._chip_cost.text,
		" pos=", scene._popup.position,
		" size=", scene._popup.size,
		" visible=", scene._popup.visible,
		" buttons=", scene._march_button.size, "/",
		scene._chip_cancel.size)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "marchchip_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
