extends SceneTree
## Warlord squad words render (TODO 8): march chip over
## each stronghold names its distinct squad. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/warlordwords_render.gd -- portrait_swarm

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_swarm"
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
	var node_id := "stronghold_wall" \
		if label.ends_with("wall") else "stronghold_swarm"
	var node: Dictionary = scene.world.node_by_id(node_id)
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
	print("WARLORDWORDS ", label,
		" title=", scene._popup_label.text,
		" state=", scene._chip_state.text,
		" chip=", scene._popup.visible)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "warlordwords_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
