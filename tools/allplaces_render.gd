extends SceneTree
## All-places render (TODO 8): a partial node list, two
## places of seventeen, as a mangled save leaves it.
## The heal stands every named place again; the map
## paints the whole country. One label per run under
## xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/allplaces_render.gd -- portrait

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
	gs.new_game(61)
	scene.world = gs.expedition
	gs.expedition.node_by_id("farmstead")["claimed"] = true
	gs.expedition.nodes = gs.expedition.nodes.filter(
		func(n): return String(n["id"]) in ["farmstead", "den_briar"])
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("ALLPLACES ", label,
		" nodes=", gs.expedition.nodes.size(),
		" farmstead_claimed=", bool(
			gs.expedition.node_by_id("farmstead")["claimed"]),
		" spire=", String(
			gs.expedition.node_by_id("spire")["name"]))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "allplaces_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
