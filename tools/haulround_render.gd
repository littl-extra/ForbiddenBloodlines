extends SceneTree
## Haul round render (TODO 8): a rank 1 Shell harvests
## its 4 covered plots and leaves the far field standing.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/haulround_render.gd -- portrait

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
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 5:
		await process_frame
	var gs = root.get_node_or_null("GameState")
	if gs != null and gs.homestead != null \
			and scene.farm != gs.homestead:
		scene.farm = gs.homestead
	var farm = scene.farm
	farm.inventory["wood"] = 24
	for i in range(4, 16):
		farm.clear_plot(i)
	for i in range(16):
		farm.plots[i]["state"] = "ready"
		farm.plots[i]["crop"] = "wheat"
	farm.assign_worker({"id": "r_shell", "name": "Crag Turtle",
		"dominant": "shell", "second": "", "tier": 1})
	farm.advance(30.0)
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("HAULROUND ", label,
		" covered=", farm.plots[0]["state"],
		" far=", farm.plots[15]["state"],
		" wheat=", farm.count("wheat"))
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "haulround_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
