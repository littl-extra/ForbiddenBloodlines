extends SceneTree
## Forbidden Core render (TODO 8): a full-bond
## kiln+fang pair, meal in the pantry, no Heirloom
## Core, so the objective names the stronghold step
## instead of sending the pair to the Lab to be
## refused. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/forbidcore_render.gd -- portrait

const Creatures = preload("res://src/creatures.gd")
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
	gs.new_game(19)
	gs.expedition.roster.append(Creatures.starter(
		"fang", Vector2i.ZERO, "pair_fang"))
	gs.expedition.roster.append(Creatures.starter(
		"mire", Vector2i.ZERO, "pair_mire"))
	for node_id in ["farmstead", "sawmill", "mine"]:
		gs.expedition.node_by_id(node_id)["claimed"] = true
	gs.roster()[0]["bond"] = 3
	gs.roster()[1]["bond"] = 3
	gs.inventory["ember_pepper_skewer"] = 1
	gs.inventory["heirloom_core"] = 0
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FORBIDCORE ", label,
		" objective=", gs.objective(),
		" target=", gs.objective_target())
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "forbidcore_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
