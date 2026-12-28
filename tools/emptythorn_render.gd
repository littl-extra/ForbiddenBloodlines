extends SceneTree
## Empty Thorn Den render (TODO 8): day one, the Thorn
## Den won without a capture and standing empty, so the
## objective stops naming it and agrees with the ring on
## a live den. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/emptythorn_render.gd -- portrait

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
	gs.expedition.node_by_id("den_briar")["respawn_days"] = 2
	var packed: PackedScene = load("res://expedition.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("EMPTYTHORN ", label,
		" objective=", gs.objective(),
		" target=", gs.objective_target())
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "emptythorn_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
