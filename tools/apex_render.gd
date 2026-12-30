extends SceneTree
## Apex render (TODO 8): a tier 4 roster record
## named with no Spire win, as a mangled save
## leaves it. Load pays the earned bound, so it
## stands at tier 3 and the map reads Day 1 whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/apex_render.gd -- portrait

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
		"user://apex_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "apex", "name": "Apex",
				"dominant": "kiln", "second": "briar",
				"tier": 4}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://apex_save.json")
	DirAccess.remove_absolute("user://apex_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("APEX ", label,
		" tier=", int(gs.roster()[0].get("tier", 0)),
		" wins=", gs.expedition.ascension_wins,
		" day=", gs.expedition.day,
		" move=", gs.expedition.move_left)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "apex_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
