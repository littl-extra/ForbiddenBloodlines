extends SceneTree
## Borrowed-id render (TODO 8): a resolve at the Bog Den
## naming a Mire wearing your id beside the real foe.
## Core joins the real foe only; no roster twin of You.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/borrowedid_render.gd -- portrait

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
		"den_mire")
	gs.expedition.warband_pos = den["pos"]
	var mire: Dictionary = gs.expedition.battle_roster(
		den).filter(
		func(u): return u.get("wild", false))[0].duplicate(true)
	var wearing_you: Dictionary = mire.duplicate(true)
	wearing_you["id"] = "player_avatar"
	var before: int = gs.expedition.roster.size()
	var result: Dictionary = gs.expedition.resolve_battle(
		den, true, [wearing_you, mire], 0)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var ids: Array = []
	for creature in gs.expedition.roster:
		ids.append(String(creature.get("id", "")))
	print("BORROWEDID ", label,
		" joined=", gs.expedition.roster.size() - before,
		" xp=", result.get("xp", 0),
		" avatar_in_roster=", ids.has("player_avatar"),
		" joined_id=", gs.expedition.roster.back().get("id", ""),
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "borrowedid_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
