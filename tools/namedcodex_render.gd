extends SceneTree
## Named-codex render (TODO 8): a junk codex row, an
## invented bloodline, a duplicated real parent. The
## heal keeps the real parent once; junk alone would
## unlock nothing. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedcodex_render.gd -- portrait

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
	var file := FileAccess.open(
		"user://namedcodex_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"codex": [{"id": "past"},
			{"id": "fake", "name": "Fake", "dominant": "void"},
			{"id": "parent_a", "name": "Ember Pup",
				"species": "Ember Pup", "dominant": "kiln"},
			{"id": "parent_a", "name": "Ember Pup",
				"species": "Ember Pup", "dominant": "kiln"}],
		"expedition": {}, "homestead": {}}))
	file.close()
	gs.load_game("user://namedcodex_save.json")
	DirAccess.remove_absolute("user://namedcodex_save.json")
	if gs != null and gs.homestead != null \
			and scene.farm != gs.homestead:
		scene.farm = gs.homestead
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDCODEX ", label,
		" codex=", gs.codex.size(),
		" parent=", String(gs.codex[0].get("id", ""))
			if not gs.codex.is_empty() else "none",
		" gambits=", gs.gambits_unlocked())
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedcodex_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
