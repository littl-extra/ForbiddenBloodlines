extends SceneTree
## Warlord net render (TODO 8): a resolve at the swarm
## stronghold naming a warlord capture. Core refuses it:
## the hold claims, the roster gains nobody, no capture
## XP pays. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/warlordnet_render.gd -- portrait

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
	gs.new_game(45)
	scene.world = gs.expedition
	var hold: Dictionary = gs.expedition.node_by_id(
		"stronghold_swarm")
	gs.expedition.warband_pos = hold["pos"]
	var before: int = gs.roster().size()
	var result: Dictionary = gs.expedition.resolve_battle(
		hold, true, [gs.expedition.warlord_squad("swarm")[0]], 0)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("WARLORDNET ", label,
		" claimed=", result.get("claimed", false),
		" roster=", before, "->", gs.roster().size(),
		" xp=", result.get("xp", 0),
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "warlordnet_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
