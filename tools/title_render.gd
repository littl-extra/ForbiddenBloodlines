extends SceneTree
## Eyes-on title doors and build number, one orientation
## per run. The xvfb screen must match the window, or
## the safe-area clamp reads a window taller than the
## screen and shifts the menu stack (2026-12-27):
## xvfb-run -a -s "-screen 0 720x1280x24" godot \
##   --path . --resolution 720x1280 \
##   -s tools/title_render.gd -- portrait
## xvfb-run -a -s "-screen 0 1280x720x24" godot \
##   --path . --resolution 1280x720 \
##   -s tools/title_render.gd -- landscape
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
	await RenderingServer.frame_post_draw
	print("SAFE ", DisplayServer.get_display_safe_area(),
		" window=", DisplayServer.window_get_position(),
		" ", root.size, " visible=",
		root.get_visible_rect())
	for node in scene.find_children("*", "Button", true, false):
		var b := node as Button
		if b.is_visible_in_tree():
			print("DOOR ", b.text, " ", b.get_global_rect(),
				" font=", b.get_theme_font_size("font_size"))
	for node in scene.find_children("*", "Label", true, false):
		var l := node as Label
		if l.is_visible_in_tree() and l.text.begins_with("v"):
			print("BUILD ", l.text, " ", l.get_global_rect(),
				" font=", l.get_theme_font_size("font_size"))
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "title_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
