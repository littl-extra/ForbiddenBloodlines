extends SceneTree
## Marchkeys render (TODO 8): a plain roster record
## carrying moved_by_hand and walk_steps, the two
## battle-minted keys BATTLE_KEYS missed, beside an
## honest record. Load strips both; map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/marchkeys_render.gd -- portrait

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
	var gs = root.get_node_or_null("GameState")
	var file := FileAccess.open(
		"user://marchkeys_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "marcher", "name": "Marcher",
				"dominant": "kiln",
				"moved_by_hand": true, "walk_steps": 7},
			{"id": "honest", "name": "Honest",
				"dominant": "briar", "team": "player",
				"wild": false}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://marchkeys_save.json")
	DirAccess.remove_absolute("user://marchkeys_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MARCHKEYS ", label,
		" roster=", gs.roster().size(),
		" marcher_moved=", gs.roster()[0].has("moved_by_hand"),
		" marcher_walk=", gs.roster()[0].has("walk_steps"),
		" honest_team=", gs.roster()[1].get("team"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "marchkeys_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
