extends SceneTree
## Worker words render (TODO 6): hungry worker card names
## the job plain, says half work, toggle says recall.
## One orientation per run: godot --path . \
##   --resolution 720x1280 -s tools/workwords_render.gd \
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
		gs.roster().append(Creatures.starter(
			"shell", Vector2i(1, 3), "cap_shell"))
		gs.assign_to_work("cap_shell")
		gs.roster()[1]["hungry"] = true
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
		" CARD ", scene._card.size)
	for label in scene._labels:
		if label is Label and label.text.contains("bond"):
			print("SUB '", label.text, "' size=",
				label.get_theme_font_size("font_size"),
				" rect=", label.size,
				" measured=", ThemeDB.fallback_font
				.get_string_size(label.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1,
					label.get_theme_font_size("font_size")).x)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "workwords_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("WORKWORDS_RENDER_DONE ", orientation)
	quit(0)
