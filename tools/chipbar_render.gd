extends SceneTree
## Chipbar render (TODO 8): every resource owned, six
## chips on the map bar. Chips stand clear of buttons,
## so Stone, Cores, and Catalysts read whole in both
## orientations; map whole. One label per run under
## xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/chipbar_render.gd -- portrait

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
	scene.world.inventory["wood"] = 6
	scene.world.inventory["fiber"] = 4
	scene.world.inventory["net"] = 7
	scene.world.inventory["stone"] = 6
	scene.world.inventory["heirloom_core"] = 2
	scene.world.inventory["pristine_catalyst"] = 1
	scene._refresh_ui()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CHIPBAR ", label,
		" chips=", scene._resource_bar.get_child_count(),
		" bar_top=", scene._action_bar.offset_top,
		" day=", scene.world.day)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "chipbar_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
