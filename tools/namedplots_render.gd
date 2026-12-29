extends SceneTree
## Named-plots render (TODO 8): an invented growing
## crop, a locked plot mid-harvest, junk growth, wrong
## count. The heal keeps the sixteen named plots and
## the honest wheat only. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedplots_render.gd -- portrait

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
	farm.plots = [
		{"state": "growing", "crop": "evil", "growth": 10.0,
			"watered": true, "unlocked": true},
		{"state": "ready", "crop": "wheat", "growth": 720.0,
			"watered": false, "unlocked": false},
		{"state": "growing", "crop": "wheat", "growth": "junk",
			"watered": "yes", "unlocked": true},
	]
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	farm.advance(30.0)
	print("NAMEDPLOTS ", label,
		" plots=", farm.plots.size(),
		" first=", farm.plots[0]["state"],
		" locked=", farm.plots[1]["state"],
		" wheat=", farm.plots[2]["state"],
		" growth=", farm.plots[2]["growth"])
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedplots_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
