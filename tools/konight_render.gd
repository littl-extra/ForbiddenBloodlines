extends SceneTree
## KO night render (TODO 8): a knocked out Fang worker
## does no work the night it wakes; morning report names
## the waking, meat stays zero, guard covers again.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/konight_render.gd -- portrait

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
		var rng = RandomNumberGenerator.new()
		rng.seed = 11
		gs.roster().append(Creatures.wild(
			"fang", Vector2i(6, 2), rng, "ko_fang"))
		gs.expedition.node_by_id("farmstead")["claimed"] = true
		gs.assign_to_work("ko_fang")
		gs.inventory["bread"] = 10
		gs.inventory["raw_meat"] = 0
		gs.roster()[1]["ko_days"] = 1
		var night: Dictionary = gs.end_day()
		report = String(night["report"])
		scene.farm = gs.homestead
		print("KONIGHT ", label,
			" meat=", int(gs.inventory.get("raw_meat", 0)),
			" ko=", int(gs.roster()[1]["ko_days"]),
			" guarded=", bool(gs.expedition.node_by_id(
				"farmstead")["guarded"]))
	scene._rebuild_world()
	scene._message = "Day 2 begins."
	scene._show_report(report)
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "konight_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
