extends SceneTree
## Fresh start render (TODO 8): a takeover seal and a
## pending fight left behind at the title belong to the
## old empire; New Game clears both, so the new map
## opens on its own objective, no seal for a win it
## never won. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/freshstart_render.gd -- portrait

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
	await process_frame
	await process_frame
	var gs = root.get_node_or_null("GameState")
	gs.new_game(17)
	gs.pending_battle = {"node_id": "farmstead",
		"units": [], "levels": {}}
	gs.set_meta("takeover_presentation", {
		"node_id": "farmstead",
		"rewards": {"fiber": 2}, "captured": []})
	gs.new_game(17)
	var packed: PackedScene = load("res://expedition.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FRESHSTART ", label,
		" seal=", gs.has_meta("takeover_presentation"),
		" pending=", not gs.pending_battle.is_empty(),
		" takeover_shown=", scene._takeover_root != null)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "freshstart_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
