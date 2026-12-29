extends SceneTree
## Roster-truth render (TODO 8): a Thorn Den dict
## wearing stronghold kind and Kiln bloodlines.
## Core fields the node on the map, so the roster
## holds one Briar wild and no warlord. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/rostertruth_render.gd -- portrait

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
	gs.new_game(57)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id("den_briar")
	gs.expedition.warband_pos = den["pos"]
	var dressed := {"id": "den_briar",
		"kind": "stronghold",
		"pos": gs.expedition.warband_pos,
		"bloodlines": ["kiln", "kiln", "kiln"],
		"yield": {}, "name": "Thorn Den",
		"claimed": false, "guarded": false,
		"guard_name": "", "raided": false,
		"respawn_days": 0, "cleared": false}
	var foes: Array = gs.expedition.battle_roster(
		dressed).filter(
		func(u): return bool(u.get("wild", false)))
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("ROSTERTRUTH ", label,
		" foes=", foes.size(),
		" dominant=", foes[0].get("dominant", "")
			if not foes.is_empty() else "",
		" warlord=", foes[0].get("warlord", false)
			if not foes.is_empty() else "",
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "rostertruth_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
