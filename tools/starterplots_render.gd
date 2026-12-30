extends SceneTree
## Starterplots render (TODO 8): starter plots named
## locked in the save. The first four stand open from
## Minute 1 and clearing only ever unlocks, so they
## heal open at load; farm whole. One label per run
## under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/starterplots_render.gd -- portrait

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
	var plots: Array = []
	for i in range(16):
		plots.append({"state": "bare", "crop": "",
			"growth": 0.0, "watered": false,
			"unlocked": false})
	var file := FileAccess.open(
		"user://starterplots_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {},
		"homestead": {"plots": plots}}))
	file.close()
	gs.load_game("user://starterplots_save.json")
	DirAccess.remove_absolute(
		"user://starterplots_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var open_count := 0
	for plot in gs.homestead.plots:
		if bool(plot.get("unlocked", false)):
			open_count += 1
	print("STARTERPLOTS ", label,
		" open=", open_count,
		" plots=", gs.homestead.plots.size())
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "starterplots_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
