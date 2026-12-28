extends SceneTree
## Knocked out parent render (TODO 8): a full-bond
## parent knocked out, so the objective names waking
## tomorrow instead of growing bond already grown and
## sending the pair to the Lab to be refused. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/kofuse_render.gd -- portrait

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
		"briar", Vector2i.ZERO, "pair_briar"))
	gs.expedition.roster.append(Creatures.starter(
		"mire", Vector2i.ZERO, "pair_mire"))
	for node_id in ["farmstead", "sawmill", "mine"]:
		gs.expedition.node_by_id(node_id)["claimed"] = true
	gs.roster()[0]["bond"] = 3
	gs.roster()[1]["bond"] = 3
	gs.roster()[1]["ko_days"] = 1
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("KOFUSE ", label,
		" objective=", gs.objective(),
		" target=", gs.objective_target())
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "kofuse_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
