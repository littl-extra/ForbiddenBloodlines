extends SceneTree
## March-purse render (TODO 8): a record naming 99
## move_left. Core clamps the purse to the day's
## grant before spending, so the three-day march
## refuses and the title reads one honest day.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/marchpurse_render.gd -- portrait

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
	gs.expedition.move_left = 99
	var refused: Dictionary = gs.expedition.move_to(
		Vector2i(48, 100))
	gs.expedition.reveal(Vector2i(8, 100), 6)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MARCHPURSE ", label,
		" refused_ok=", refused.get("ok", -1),
		" reason=", refused.get("reason", ""),
		" move_left=", gs.expedition.move_left,
		" pos=", gs.expedition.warband_pos)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "marchpurse_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
