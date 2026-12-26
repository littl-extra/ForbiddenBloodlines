extends SceneTree
## Eyes-on Settings surface from every host: title,
## farm Menu, map Menu, battle pause, roster card, lab,
## one orientation
## per run. Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/settings_render.gd -- portrait
## godot --path . --resolution 1280x720 \
##   -s tools/settings_render.gd -- landscape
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
	for scene_name in ["title", "farm", "map", "battle",
			"roster", "lab"]:
		var packed: PackedScene = load(
			"res://title.tscn" if scene_name == "title"
			else "res://homestead.tscn" if scene_name == "farm"
			else "res://expedition.tscn" if scene_name == "map"
			else "res://roster.tscn" if scene_name == "roster"
			else "res://fusion_lab.tscn" if scene_name == "lab"
			else "res://main.tscn")
		var scene = packed.instantiate()
		root.add_child(scene)
		root.size = size
		for i in 30:
			await process_frame
		if scene_name == "battle":
			scene._set_paused(true)
			scene._pause_panel.visible = false
		if scene_name == "title":
			scene._dim.visible = true
			scene._pause.open_settings(scene._settings_res)
		elif scene_name in ["farm", "map", "roster", "lab"]:
			scene._pause.open_settings(scene._settings_res)
		else:
			scene._pause_toolkit.open_settings(
				scene._settings_res)
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "settings_%s_%s.png" % [
			scene_name, orientation]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(),
			"x", img.get_height(),
			" panel=", scene._settings_panel.visible)
		root.remove_child(scene)
		scene.queue_free()
		# Freed scenes ghost into the next shot for a
		# few frames; wait them out, eyes stay honest.
		for i in 12:
			await process_frame
	print("SETTINGS_RENDER_DONE ", orientation)
	quit(0)
