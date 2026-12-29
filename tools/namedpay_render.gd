extends SceneTree
## Named-pay render (TODO 8): farmstead claimed with a
## duplicate and an invented claimed node in the list,
## record yield named 99. Preview words read spec pay.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedpay_render.gd -- portrait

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
	gs.new_game(59)
	scene.world = gs.expedition
	var farm: Dictionary = gs.expedition.node_by_id("farmstead")
	farm["claimed"] = true
	farm["yield"] = {"fiber": 99}
	gs.expedition.nodes.append(farm.duplicate(true))
	var invented: Dictionary = farm.duplicate(true)
	invented["id"] = "farmstead_invented"
	gs.expedition.nodes.append(invented)
	gs.expedition.warband_pos = farm["pos"]
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDPAY ", label,
		" preview=", gs.expedition.node_preview(farm["pos"]))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedpay_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
