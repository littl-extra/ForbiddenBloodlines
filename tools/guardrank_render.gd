extends SceneTree
## Guard-rank render (TODO 8): all six resource nodes
## claimed, one guard named rank 99. Core covers five,
## the sixth (Deep Mine) stands unguarded.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/guardrank_render.gd -- portrait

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
	gs.new_game(61)
	scene.world = gs.expedition
	for nid in ["farmstead", "sawmill", "mine",
			"farmstead_east", "sawmill_east", "mine_east"]:
		gs.expedition.node_by_id(nid)["claimed"] = true
	var covered: Array = gs.expedition.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 99}])
	var deep: Dictionary = gs.expedition.node_by_id("mine_east")
	gs.expedition.warband_pos = deep["pos"]
	scene.world.reveal(deep["pos"], 4)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("GUARDRANK ", label,
		" covered=", covered.size(),
		" deep_guarded=", deep.get("guarded", false),
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "guardrank_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
