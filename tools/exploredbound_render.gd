extends SceneTree
## Explored-bound render (TODO 8): a record naming
## explored cells off the 200x200 country and a bare
## word. Fog paint skips them instead of painting a
## wrong tile or crashing; the honest fog stands.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/exploredbound_render.gd -- portrait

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
	gs.expedition.explored["9999,-50"] = true
	gs.expedition.explored["evil"] = true
	gs.expedition.explored["250,0"] = true
	gs.expedition.reveal(Vector2i(8, 100), 6)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("EXPLOREDBOUND ", label,
		" explored=", gs.expedition.explored.size(),
		" home=", gs.expedition.is_explored(Vector2i(8, 100)))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "exploredbound_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
