extends SceneTree
## Retiredpair render (TODO 8): a lone unbonded codex
## row with no capture earned. Fusion retires parents
## in pairs at full bond, so the row leaves at load
## and gambits and workers stay locked; farm whole. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/retiredpair_render.gd -- portrait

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
		"user://retiredpair_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"codex": [{"id": "lone", "name": "Ember Pup",
			"dominant": "kiln", "bond": 0}],
		"expedition": {},
		"homestead": {}}))
	file.close()
	gs.load_game("user://retiredpair_save.json")
	DirAccess.remove_absolute("user://retiredpair_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("RETIREDPAIR ", label,
		" unlocked=", gs.workers_unlocked(),
		" codex=", gs.codex.size(),
		" gambits=", gs.gambits_unlocked())
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "retiredpair_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
