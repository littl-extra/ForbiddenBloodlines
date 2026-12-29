extends SceneTree
## Raid-hold render (TODO 8): claimed Swarm
## Stronghold record wearing raided. Raided stands
## only on a claimed resource node: the hold reads
## claimed, Fight refuses, no rose banner.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/raidhold_render.gd -- portrait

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
	var hold: Dictionary = gs.expedition.node_by_id(
		"stronghold_swarm")
	hold["claimed"] = true
	hold["raided"] = true
	gs.expedition.warband_pos = Vector2i(145, 150)
	gs.expedition.reveal(Vector2i(145, 150), 6)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(145, 150))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("RAIDHOLD ", label,
		" raided=", bool(hold.get("raided", true)),
		" gate=", gs.expedition.can_fight(hold),
		" preview=", gs.expedition.node_preview(
			Vector2i(145, 150)))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "raidhold_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
