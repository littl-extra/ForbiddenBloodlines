extends SceneTree
## Watch morning render (TODO 8): tonight's feeding moves
## the watch by morning; a hungry tier 2 guard fed at sleep
## covers both claims at dawn with no repost. See
## test_empire pin.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/watchmorning_render.gd -- portrait

const Creatures = preload("res://src/creatures.gd")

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
	if gs != null:
		gs.new_game(7)
		scene.farm = gs.homestead
		var rng = RandomNumberGenerator.new()
		rng.seed = 11
		var fang: Dictionary = Creatures.wild(
			"fang", Vector2i(6, 2), rng, "watch_fang")
		gs.expedition.warband_pos = \
			gs.expedition.node_by_id("den_fang")["pos"]
		gs.expedition.resolve_battle(
			gs.expedition.node_by_id("den_fang"),
			true, [fang], 0)
		fang = gs.roster()[1]
		fang["tier"] = 2
		fang["hungry"] = true
		gs.expedition.node_by_id("farmstead")["claimed"] = true
		gs.expedition.node_by_id("sawmill")["claimed"] = true
		gs.assign_to_work("watch_fang")
		for meal in ["bread", "ember_pepper_skewer", "omelet",
				"turnip_stew", "roast_meat", "elixir"]:
			gs.inventory[meal] = 5
		gs.end_day()
		scene._message = "Fed watch dawn: farm=%s saw=%s" % [
			bool(gs.expedition.node_by_id("farmstead")["guarded"]),
			bool(gs.expedition.node_by_id("sawmill")["guarded"])]
		print("WATCHMORNING ", label, " ", scene._message,
			" word=", gs.state_word_for(fang))
		DirAccess.remove_absolute(gs.SAVE_PATH)
		gs.empire_live = false
	scene._rebuild_world()
	scene._menu_panel.visible = true
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "watchmorning_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
