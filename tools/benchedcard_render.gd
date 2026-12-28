extends SceneTree
## Benched card render (TODO 8): sixth squad creature at
## cap four reads benched, squad full on its card, never
## marching. One orientation per run: godot --path . \
##   --resolution 720x1280 -s tools/benchedcard_render.gd \
##   -- portrait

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
		gs.new_game()
		for bloodline in ["briar", "mire", "gale", "kiln",
				"shell"]:
			gs.roster().append(Creatures.starter(
				bloodline, Vector2i.ZERO,
				"bench_" + bloodline))
	var packed: PackedScene = load("res://roster.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	scene._index = 5
	scene._refresh()
	for i in 20:
		await process_frame
	print("STATE ", gs.state_word_for(gs.roster()[5]),
		" SUMMARY ", gs.roster_summary(),
		" MARCHING ", gs.expedition.marching_squad().size())
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "benchedcard_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("BENCHEDCARD_RENDER_DONE ", orientation)
	quit(0)
