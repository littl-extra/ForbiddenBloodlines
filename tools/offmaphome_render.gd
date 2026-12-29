extends SceneTree
## Off-map-home render (TODO 8): a record naming a
## warband position off the 200x200 country. Core
## heals home before pathing, so the march to Thorn
## Den lands instead of refusing forever over void.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/offmaphome_render.gd -- portrait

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
	gs.expedition.warband_pos = Vector2i(9999, -50)
	var marched: Dictionary = gs.expedition.move_to(
		Vector2i(13, 100))
	gs.expedition.reveal(Vector2i(8, 100), 6)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("OFFMAPHOME ", label,
		" ok=", marched.get("ok", -1),
		" move_left=", gs.expedition.move_left,
		" pos=", gs.expedition.warband_pos)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "offmaphome_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
