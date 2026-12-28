extends SceneTree
## Squad cap growth render (TODO 7): stronghold takeover
## panel names the new marching cap. One orientation
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/squadcap_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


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
	var packed: PackedScene = load("res://expedition.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 10:
		await process_frame
	var world = scene.world
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.expedition = world
		gs.inventory = world.inventory
	var node: Dictionary = world.node_by_id(
		"stronghold_swarm")
	var result: Dictionary = world.resolve_battle(
		node, true, [], 0)
	print("CAP ", world.squad_cap(), " rewards=",
		result["rewards"])
	scene._rebuild()
	scene.show_takeover("stronghold_swarm",
		result["rewards"], [])
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "squadcap_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("SQUADCAP_RENDER_DONE ", orientation)
	quit(0)
