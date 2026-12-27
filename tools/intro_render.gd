extends SceneTree
## Eyes-on New Game intro over the confirm it replaces,
## one orientation per run. Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/intro_render.gd -- portrait
## godot --path . --resolution 1280x720 \
##   -s tools/intro_render.gd -- landscape
## Shots land in ../integration_renders/ beside the tree.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/integration_renders/"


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
	var scene = load("res://title.tscn").instantiate()
	root.add_child(scene)
	root.size = size
	for i in 30:
		await process_frame
	scene._show_panel(scene._confirm_panel)
	scene._show_intro()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "intro_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height(), " confirm=",
		scene._confirm_panel.visible)
	quit(0)
