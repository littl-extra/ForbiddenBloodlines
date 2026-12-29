extends SceneTree
## Fake-node render (TODO 8): an invented stronghold
## dict at the warband's feet at home. Core reads the
## canonical node by id, so the resolve refuses and
## pays no Core, meat, or XP. One label per run
## under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/fakenode_render.gd -- portrait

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
	gs.new_game(54)
	scene.world = gs.expedition
	var invented := {"id": "stronghold_swarm",
		"kind": "stronghold",
		"pos": gs.expedition.warband_pos,
		"bloodlines": [], "yield": {},
		"name": "Swarm Stronghold", "claimed": false,
		"guarded": false, "guard_name": "",
		"raided": false, "respawn_days": 0,
		"cleared": false}
	var result: Dictionary = gs.expedition.resolve_battle(
		invented, true, [], 3)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FAKENODE ", label,
		" refused=", result.get("refused", false),
		" reason=", result.get("reason", ""),
		" xp=", result.get("xp", -1),
		" cores=", gs.expedition.inventory["heirloom_core"],
		" meat=", gs.expedition.inventory["raw_meat"],
		" claimed=", gs.expedition.node_by_id(
			"stronghold_swarm")["claimed"],
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "fakenode_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
