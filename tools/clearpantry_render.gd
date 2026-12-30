extends SceneTree
## Clearpantry render (TODO 8): a day 1 save naming
## all sixteen plots cleared and ready. Cleared
## plots stand at timber paid, so seven stand open
## through Continue; farm whole. One
## label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/clearpantry_render.gd -- portrait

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
	var cleared_plots: Array = []
	for i in range(16):
		cleared_plots.append({"state": "ready",
			"crop": "wheat", "growth": 720.0,
			"watered": true, "unlocked": true})
	var file := FileAccess.open(
		"user://clearpantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"seconds_into_day": 720.0,
			"plots": cleared_plots}}))
	file.close()
	gs.load_game("user://clearpantry_save.json")
	DirAccess.remove_absolute(
		"user://clearpantry_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var open_plots := 0
	for plot in gs.homestead.plots:
		if bool(plot.get("unlocked", false)):
			open_plots += 1
	print("CLEARPANTRY ", label,
		" open=", open_plots,
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "clearpantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
