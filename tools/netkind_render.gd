extends SceneTree
## Net-kind render (TODO 8): a resolve at the Thorn
## Den naming a Kiln wild where one Briar
## stood. Core rosters nobody, pays no capture XP. One label per run
## under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/netkind_render.gd -- portrait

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
	gs.new_game(47)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id(
		"den_briar")
	gs.expedition.warband_pos = den["pos"]
	var wild: Dictionary = gs.expedition.battle_roster(
		den).filter(
		func(u): return u.get("wild", false))[0]
	var stranger: Dictionary = wild.duplicate(true)
	stranger["id"] = "wild_kiln_never_here"
	stranger["dominant"] = "kiln"
	var named: Array = [stranger]
	var result: Dictionary = gs.expedition.resolve_battle(
		den, true, named, 0)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NETKIND ", label,
		" roster=", gs.expedition.roster.size(),
		" xp=", result.get("xp", 0),
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "netkind_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
