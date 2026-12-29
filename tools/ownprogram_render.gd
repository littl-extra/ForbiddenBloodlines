extends SceneTree
## Own-program render (TODO 8): a resolve at the Thorn Den
## naming the fielded Briar with six gambit lines already
## written. Core joins it with its two default lines.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/ownprogram_render.gd -- portrait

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
	gs.new_game(58)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id(
		"den_briar")
	gs.expedition.warband_pos = den["pos"]
	var briar: Dictionary = gs.expedition.battle_roster(
		den).filter(
		func(u): return u.get("wild", false))[0].duplicate(true)
	briar["gambits"] = [
		{"if": "foe_is_warlord", "do": "retreat"},
		{"if": "foes_outnumber_us", "do": "retreat"},
		{"if": "ally_count_down", "do": "tail"},
		{"if": "high_ground_in_reach", "do": "take_ground"},
		{"if": "foe_on_fire_tile", "do": "hold"},
		{"if": "only_keep_left", "do": "net"}]
	var before: int = gs.expedition.roster.size()
	var result: Dictionary = gs.expedition.resolve_battle(
		den, true, [briar], 0)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var joined: Dictionary = gs.expedition.roster.back()
	var lines: Array = joined.get("gambits", [])
	print("OWNPROGRAM ", label,
		" joined=", gs.expedition.roster.size() - before,
		" xp=", result.get("xp", 0),
		" lines=", lines.size(),
		" first=", (lines[0] as Dictionary).get("if", "")
			if lines.size() > 0 else "none",
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "ownprogram_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
