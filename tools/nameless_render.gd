extends SceneTree
## Nameless render (TODO 8): a resolve at the Bog Den
## naming the same empty-id Mire twice beside the real
## fielded Mire. Core joins only the real foe, with its
## identity. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/nameless_render.gd -- portrait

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
	gs.new_game(55)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id(
		"den_mire")
	gs.expedition.warband_pos = den["pos"]
	var mire: Dictionary = gs.expedition.battle_roster(
		den).filter(
		func(u): return u.get("wild", false))[0]
	var nameless: Dictionary = mire.duplicate(true)
	nameless["id"] = ""
	var before: int = gs.expedition.roster.size()
	var result: Dictionary = gs.expedition.resolve_battle(
		den, true, [nameless, nameless.duplicate(true),
			mire], 0)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var joined: Dictionary = gs.expedition.roster.back()
	print("NAMELESS ", label,
		" joined=", gs.expedition.roster.size() - before,
		" xp=", result.get("xp", 0),
		" joined_id=", joined.get("id", ""),
		" fielded_id=", mire.get("id", ""),
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "nameless_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
