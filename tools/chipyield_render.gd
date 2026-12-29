extends SceneTree
## Chip-yield render (TODO 8): farmstead record
## naming 99 fiber and Kiln defenders. The heal
## restamps pay and defenders from spec, so the
## march chip promises the 2 Fiber the day pays.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/chipyield_render.gd -- portrait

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
	var farm: Dictionary = gs.expedition.node_by_id(
		"farmstead")
	farm["yield"] = {"fiber": 99}
	farm["bloodlines"] = ["kiln", "kiln", "kiln"]
	gs.expedition.warband_pos = Vector2i(30, 100)
	gs.expedition.reveal(Vector2i(30, 100), 6)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(30, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var chip := MarchChip.spec({
		"node": farm, "explored": true,
		"cost": 5, "move_left": 30, "preview": ""})
	print("CHIPYIELD ", label,
		" yield=", farm.get("yield", {}),
		" bloodlines=", farm.get("bloodlines", []),
		" chip=", chip["state"])
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "chipyield_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
