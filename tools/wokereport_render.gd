extends SceneTree
## Woke report render (TODO 8): the night report wakes
## benched past the cap as benched, marching as marching;
## see test_empire pin.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/wokereport_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")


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
	var report := ""
	if gs != null:
		gs.new_game(1)
		for i in range(5):
			var extra: Dictionary = Creatures.starter(
				"briar", Vector2i.ZERO, "woke_%d" % i)
			extra["assignment"] = "squad"
			gs.roster().append(extra)
		gs.roster()[0]["ko_days"] = 1
		gs.roster()[5]["ko_days"] = 1
		for meal in ["bread", "ember_pepper_skewer", "omelet",
				"turnip_stew", "roast_meat", "elixir"]:
			gs.inventory[meal] = 10 if meal == "bread" else 0
		var night: Dictionary = gs.end_day()
		report = String(night["report"])
		scene.farm = gs.homestead
		print("WOKEREPORT ", label, "\n", report)
	scene._rebuild_world()
	scene._message = "Day 2 begins."
	scene._show_report(report)
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "wokereport_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
