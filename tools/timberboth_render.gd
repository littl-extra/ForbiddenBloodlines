extends SceneTree
## Timberboth render (TODO 8): a day 1 save naming
## six wood, four fiber, seven nets, and every
## plot cleared. Together they stand at timber
## paid, so the pantry timber stands empty while
## nets and cleared ground stand; farm whole. One
## label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/timberboth_render.gd -- portrait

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
		"user://timberboth_save.json", FileAccess.WRITE)
	var plots: Array = []
	for i in range(16):
		plots.append({"state": "bare", "crop": "",
			"growth": 0.0, "watered": false,
			"unlocked": true})
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1, "plots": plots},
		"inventory": {"wood": 6, "fiber": 4,
			"net": 7}}))
	file.close()
	gs.load_game("user://timberboth_save.json")
	DirAccess.remove_absolute(
		"user://timberboth_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var open_plots := 0
	for plot in gs.homestead.plots:
		if bool(plot.get("unlocked", false)):
			open_plots += 1
	print("TIMBERBOTH ", label,
		" wood=", gs.inventory.get("wood", -1),
		" fiber=", gs.inventory.get("fiber", -1),
		" net=", gs.inventory.get("net", -1),
		" open=", open_plots,
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "timberboth_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
