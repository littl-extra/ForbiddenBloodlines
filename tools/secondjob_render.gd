extends SceneTree
## Second job door render (TODO 8): a Briar/Mire hybrid on
## Farm work, card toggle offers Water and Brew by name.
## One orientation per run: godot --path . \
##   --resolution 720x1280 -s tools/secondjob_render.gd \
##   -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")
const GameState = preload("res://src/game_state.gd")


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	if args.size() > 0:
		orientation = String(args[0])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	await process_frame
	await process_frame
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.new_game()
		var hybrid: Dictionary = Creatures.starter(
			"briar", Vector2i(1, 3), "hy_briar")
		hybrid["second"] = "mire"
		hybrid["tier"] = 2
		gs.roster().append(hybrid)
		gs.assign_to_work("hy_briar")
	var packed: PackedScene = load("res://roster.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	scene._index = 1
	scene._refresh()
	for i in 20:
		await process_frame
	print("STATE ", GameState.state_word(gs.roster()[1]),
		" TOGGLE ", scene._toggle.text,
		" RECT ", scene._toggle.get_global_rect(),
		" FONT ", scene._toggle.get_theme_font_size("font_size"),
		" MIN ", scene._toggle.get_combined_minimum_size())
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "secondjob_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("SECONDJOB_RENDER_DONE ", orientation)
	quit(0)
