extends SceneTree
## Win-back words render (TODO 8): netless, the Old
## Farmstead claimed and raided, so the netless route
## says win back, never claim, and the ring stands on
## the farmstead. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/raidwords_farm_render.gd -- portrait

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
	gs.new_game(42)
	gs.inventory["net"] = 0
	gs.inventory["fiber"] = 0
	gs.inventory["wood"] = 0
	gs.expedition.node_by_id("farmstead")["claimed"] = true
	gs.expedition.node_by_id("farmstead")["raided"] = true
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("RAIDWORDS ", label,
		" objective=", gs.objective(),
		" target=", gs.objective_target())
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "raidwords_farm_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
