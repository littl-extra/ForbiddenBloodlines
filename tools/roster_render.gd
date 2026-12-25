extends SceneTree
## Eyes-on render of the roster monster card, one
## orientation per run, seeded with a fused creature so
## banner emblems, sockets, stats and signature all show.
## Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/roster_render.gd -- portrait
## godot --path . --resolution 1280x720 \
##   -s tools/roster_render.gd -- landscape

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/icons_renders/"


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
		var c: Dictionary = gs.roster()[0]
		c["second"] = "fang"
		c["bond"] = 2
		c["trait"] = "quickblood"
		c["gambits"] = [{}, {}]
	var packed: PackedScene = load("res://roster.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "card_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
	quit(0)
