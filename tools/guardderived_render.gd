extends SceneTree
## Guard-derived render (TODO 8): no hand-set door
## beside derived coverage. A Fang on Guard and Hunt
## work guards the claimed farmstead, and the preview
## names that guard; set_guard is gone from core.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/guardderived_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")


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
	gs.new_game(42)
	scene.world = gs.expedition
	var rng = RandomNumberGenerator.new()
	rng.seed = 11
	var fang: Dictionary = Creatures.wild(
		"fang", Vector2i(6, 2), rng, "claim_fang")
	gs.expedition.warband_pos = \
		gs.expedition.node_by_id("den_fang")["pos"]
	gs.expedition.resolve_battle(
		gs.expedition.node_by_id("den_fang"), true, [fang], 0)
	gs.assign_to_work("claim_fang")
	var node: Dictionary = gs.expedition.node_by_id("farmstead")
	var cell: Vector2i = node["pos"]
	gs.expedition.warband_pos = cell
	var result: Dictionary = gs.resolve_battle(node, true, [], 0)
	scene.world.reveal(cell, 4)
	scene.world.warband_pos = cell + Vector2i(-2, 0)
	scene.world.move_left = 30
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(cell)
	scene._cam_zoom = 2.2 if label.begins_with("landscape") \
		else 1.4
	scene._apply_camera()
	scene._ask_march(cell)
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("GUARDDERIVED ", label,
		" set_guard=", gs.expedition.has_method("set_guard"),
		" claimed=", result.get("claimed", false),
		" guarded=", node.get("guarded", false),
		" guard=", node.get("guard_name", ""),
		" preview=", gs.expedition.node_preview(cell))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "guardderived_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
