extends SceneTree
## Hunt rank render (TODO 8): a rank 4 Fang on Guard
## and Hunt brings 4 meat home in a day.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/huntrank_render.gd -- portrait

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
	farm.assign_worker({"id": "r_fang", "name": "Dusk Cat",
		"dominant": "fang", "second": "fang", "tier": 3})
	farm.advance(720.0)
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("HUNTRANK ", label,
		" meat=", farm.count("raw_meat"),
		" workers=", farm.workers.size())
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "huntrank_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
