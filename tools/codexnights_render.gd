extends SceneTree
## Codexnights render (TODO 8): a day 1 save naming a
## full-bond codex pair. Parents retire only three
## nights in, so the codex heals empty at load and
## gambits stay locked; farm whole. One label per run
## under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/codexnights_render.gd -- portrait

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
		"user://codexnights_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [
			{"id": "parent_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3},
			{"id": "parent_b", "name": "Moss Pup",
				"dominant": "briar", "bond": 3}],
		"expedition": {"day": 1},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://codexnights_save.json")
	DirAccess.remove_absolute(
		"user://codexnights_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CODEXNIGHTS ", label,
		" codex=", gs.codex.size(),
		" gambits=", gs.gambits_unlocked(),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "codexnights_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
