extends SceneTree
## Respawn-bound render (TODO 8): Thorn Den record
## naming 99 respawn days and a farmstead wearing
## respawn. The heal clamps the den to two days and
## clears the farmstead, so the map reads an empty
## den back in 2 days, not a season.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/respawnbound_render.gd -- portrait

const MarchChip = preload("res://src/march_chip.gd")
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
	var den: Dictionary = gs.expedition.node_by_id(
		"den_briar")
	den["respawn_days"] = 99
	var farm: Dictionary = gs.expedition.node_by_id(
		"farmstead")
	farm["respawn_days"] = 99
	gs.expedition.warband_pos = Vector2i(13, 100)
	gs.expedition.reveal(Vector2i(13, 100), 6)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(13, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var chip := MarchChip.spec({
		"node": den, "explored": true,
		"cost": 0, "move_left": 30, "preview": ""})
	print("RESPAWNBOUND ", label,
		" den_days=", den.get("respawn_days", -1),
		" farm_days=", farm.get("respawn_days", -1),
		" chip=", chip["state"],
		" preview=", gs.expedition.node_preview(
			Vector2i(13, 100)))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "respawnbound_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
