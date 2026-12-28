extends SceneTree
## Clock wrap render (TODO 8): a saved clock at a full
## day elapsed wraps to dawn, so Sleep runs the farm
## instead of advancing zero every night; see
## test_empire pin. Farm shown after that sleep.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/clockwrap_render.gd -- portrait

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
	if gs != null:
		gs.new_game(1)
		# The junk-save clock, wrapped the way load wraps it.
		gs.homestead.clock.seconds_into_day = fmod(720.0, 720.0)
		gs.end_day()
		scene.farm = gs.homestead
		print("CLOCKWRAP ", label,
			" clock=", gs.homestead.clock.seconds_into_day,
			" eggs_waiting=", gs.homestead.collect_eggs(),
			" day=", gs.expedition.day)
	scene._rebuild_world()
	scene._message = "Day 2 begins. The farm ran."
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "clockwrap_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
