extends SceneTree
## Eyes-on the open Quality dropdown, one orientation
## per run: godot --path . --resolution 720x1280 \
##   -s tools/settings_popup_render.gd -- portrait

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
	scene._dim.visible = true
	scene._pause.open_settings(scene._settings_res)
	for i in 10:
		await process_frame
	scene._settings_panel._quality.show_popup()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "settings_popup_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " popup=",
		scene._settings_panel._quality.get_popup().visible)
	quit(0)
