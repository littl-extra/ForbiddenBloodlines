extends SceneTree
## Named-stations render (TODO 8): an invented station,
## junk and mill work in the oven queue, progress past
## the bake. The heal keeps the named mill and oven and
## the honest bread only. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedstations_render.gd -- portrait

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
	farm.stations = {
		"evil": {"queue": ["bread"], "progress": 0.0},
		"oven": {"queue": ["junk", "flour", "bread"],
			"progress": 9999.0},
	}
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDSTATIONS ", label,
		" stations=", farm.stations.keys(),
		" oven=", farm.station_queue("oven"),
		" mill=", farm.station_queue("mill"),
		" evil=", farm.stations.has("evil"))
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedstations_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
