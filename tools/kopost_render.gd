extends SceneTree
## KO post render (TODO 8): a knocked out worker keeps
## the post it holds and cannot take a fresh one below
## the disabled card toggle; same-post rejoin (save
## restore) stays open. Roster card, both orientations:
## godot --path . --resolution 720x1280 \
##   -s tools/kopost_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")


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
		gs.new_game(13)
		var hybrid: Dictionary = Creatures.starter(
			"briar", Vector2i.ZERO, "kopost_hybrid")
		hybrid["second"] = "mire"
		hybrid["tier"] = 2
		gs.expedition.roster.append(hybrid)
		gs.assign_to_work("kopost_hybrid", "farm")
		hybrid["ko_days"] = 1
		var repost: bool = gs.assign_to_work(
			"kopost_hybrid", "water_brew")
		print("KOPOST repost=", repost,
			" job=", String(hybrid["assigned_job"]),
			" state=", gs.state_word_for(hybrid))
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
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "kopost_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("KOPOST_RENDER_DONE ", orientation)
	quit(0)
