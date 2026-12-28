extends SceneTree
## Empire kitchen render (TODO 8): Briar resows the
## player's turnip/pepper choices, Kiln cooks skewer,
## elixir, and stew favorites. One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/empirekitchen_render.gd -- portrait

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
	farm.till(0)
	farm.sow(0, "turnip")
	farm.till(1)
	farm.sow(1, "ember_pepper")
	farm.plots[0]["state"] = "ready"
	farm.plots[1]["state"] = "ready"
	farm.inventory["ember_pepper"] = 1
	farm.inventory["raw_meat"] = 1
	farm.inventory["turnip"] = 3
	farm.inventory["egg"] = 1
	farm.assign_worker({"id": "r_briar", "name": "Thorn Hare",
		"dominant": "briar", "second": "", "tier": 1})
	farm.assign_worker({"id": "r_kiln", "name": "Ember Pup",
		"dominant": "kiln", "second": "", "tier": 1})
	farm.advance(240.0)
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("EMPIREKITCHEN ", label,
		" plot0=", farm.plots[0]["state"], "/",
		farm.plots[0]["crop"],
		" plot1=", farm.plots[1]["state"], "/",
		farm.plots[1]["crop"],
		" skewer=", farm.count("ember_pepper_skewer"),
		" elixir=", farm.count("elixir"),
		" stew=", farm.count("turnip_stew"))
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "empirekitchen_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
