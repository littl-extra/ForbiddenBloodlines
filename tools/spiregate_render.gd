extends SceneTree
## Spire gate render (TODO 8): march chip over the
## sealed Spire names the seal; core resolve below
## can_fight pays nothing. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/spiregate_render.gd -- portrait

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
	var node: Dictionary = scene.world.node_by_id("spire")
	var cell: Vector2i = node["pos"]
	scene.world.reveal(cell, 4)
	scene.world.warband_pos = cell + Vector2i(-2, 0)
	scene.world.move_left = 30
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(cell)
	scene._cam_zoom = 2.2 if label.begins_with("landscape") \
		else 1.4
	scene._apply_camera()
	scene._ask_march(cell)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	# The bypass itself, on the rendered world: sealed
	# resolve must refuse and pay nothing.
	scene.world.warband_pos = cell
	var refused: Dictionary = scene.world.resolve_battle(
		node, true, [], 1)
	print("SPIREGATE ", label,
		" title=", scene._popup_label.text,
		" state=", scene._chip_state.text,
		" chip=", scene._popup.visible,
		" refused=", refused.get("refused", false),
		" ascension=", scene.world.ascension_wins,
		" catalyst=",
		scene.world.inventory["pristine_catalyst"])
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "spiregate_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
