extends SceneTree
## Warband empty render (TODO 8): with every creature
## working, the map file is You alone, never roster[0]
## dressed as marching while Fight says nobody marches.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/warbandempty_render.gd -- portrait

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
	gs.new_game(42)
	scene.world = gs.expedition
	for creature in gs.roster():
		creature["assignment"] = "working"
		creature["ko_days"] = 0
	scene._rebuild()
	scene._message = "Nobody marching: file is You alone"
	scene._refresh_ui()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("WARBAND EMPTY ", label,
		" marching=", scene._marching_roster().size(),
		" bodies=", scene._warband_bodies.size(),
		" fight_ready=", scene._fight_ready)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "warbandempty_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
