extends SceneTree
## Watchstands render (TODO 8): a claimed farmstead
## naming guarded "yes" with a dict for a guard name,
## and an unclaimed sawmill wearing a ghost watch, as
## a mangled save leaves them. Load heals the watch to
## where a Fang post can stand, so neither node reads
## guarded and the map reads Day 1 whole. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/watchstands_render.gd -- portrait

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
		"user://watchstands_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"nodes": [
			{"id": "farmstead", "claimed": true,
				"guarded": "yes", "guard_name": {}},
			{"id": "sawmill", "claimed": false,
				"guarded": true,
				"guard_name": "Ghost"}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://watchstands_save.json")
	DirAccess.remove_absolute("user://watchstands_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("WATCHSTANDS ", label,
		" farmstead_guarded=",
		bool(gs.expedition.node_by_id("farmstead")["guarded"]),
		" farmstead_guard='",
		String(gs.expedition.node_by_id(
			"farmstead")["guard_name"]), "'",
		" sawmill_guarded=",
		bool(gs.expedition.node_by_id("sawmill")["guarded"]),
		" day=", gs.expedition.day,
		" move=", gs.expedition.move_left)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "watchstands_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
