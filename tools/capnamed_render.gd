extends SceneTree
## Named-cap render (TODO 8): one named stronghold
## claimed, a duplicate and an invented claimed hold
## in the list. Squad cap stays five.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/capnamed_render.gd -- portrait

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
	gs.new_game(59)
	scene.world = gs.expedition
	gs.expedition.node_by_id("stronghold_swarm")["claimed"] = true
	gs.expedition.nodes.append(gs.expedition.node_by_id(
		"stronghold_swarm").duplicate(true))
	var invented: Dictionary = gs.expedition.node_by_id(
		"stronghold_wall").duplicate(true)
	invented["id"] = "stronghold_invented"
	invented["claimed"] = true
	gs.expedition.nodes.append(invented)
	var hold: Dictionary = gs.expedition.node_by_id(
		"stronghold_swarm")
	gs.expedition.warband_pos = hold["pos"]
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CAPNAMED ", label,
		" cap=", gs.expedition.squad_cap(),
		" preview=", gs.expedition.node_preview(hold["pos"]))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "capnamed_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
