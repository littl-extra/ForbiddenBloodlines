extends SceneTree
## Named-places render (TODO 8): an invented place, an
## id-less record, and a duplicate farmstead in the node
## list. The heal drops them; the map paints the named
## country only. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedplaces_render.gd -- portrait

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
	gs.expedition.nodes.append({"id": "evil_place",
		"kind": "farmstead", "pos": Vector2i(8, 100),
		"claimed": true, "raided": true, "name": "Evil",
		"yield": {"fiber": 99}})
	gs.expedition.nodes.append({"kind": "farmstead"})
	gs.expedition.nodes.append(
		gs.expedition.node_by_id("farmstead").duplicate())
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDPLACES ", label,
		" nodes=", gs.expedition.nodes.size(),
		" evil=", not gs.expedition.node_by_id(
			"evil_place").is_empty())
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedplaces_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
