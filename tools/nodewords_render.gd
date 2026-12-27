extends SceneTree
## Node words render (TODO 6): claimed unguarded farmstead
## chip names the daily pay and the missing watch, whole
## inside the pinned strip. One orientation per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/nodewords_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	if args.size() > 0:
		orientation = String(args[0])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	var packed: PackedScene = load("res://expedition.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 10:
		await process_frame
	var farmstead: Dictionary = scene.world.node_by_id("farmstead")
	farmstead["claimed"] = true
	farmstead["guarded"] = false
	scene.world.reveal(Vector2i(30, 100), 3)
	scene._rebuild()
	scene._ask_march(Vector2i(30, 100))
	scene._cam_target = scene.hex_to_world(Vector2i(30, 100))
	scene._cam_zoom = 3.4 if orientation == "landscape" else 1.7
	scene._apply_camera()
	for i in 40:
		await process_frame
	print("STATE '", scene._chip_state.text, "' font=",
		scene._chip_state.get_theme_font_size("font_size"),
		" rect=", scene._chip_state.size,
		" lines=", scene._chip_state.get_line_count(),
		" visible=", scene._chip_state.get_visible_line_count(),
		" chip=", scene._popup.visible,
		" chip_rect=", scene._popup.get_global_rect())
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "nodewords_" + orientation + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("NODEWORDS_RENDER_DONE ", orientation)
	quit(0)
