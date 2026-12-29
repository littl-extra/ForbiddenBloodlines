extends SceneTree
## Unmarked render (TODO 8): a resolve at the Thorn
## Den naming a record wearing fusion's signature and
## immunity, knocked out 99 days and hungry. Core
## joins it unmarked and awake. One label per run
## under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/unmarked_render.gd -- portrait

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
	gs.new_game(53)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id(
		"den_briar")
	gs.expedition.warband_pos = den["pos"]
	var inflated: Dictionary = gs.expedition.battle_roster(
		den).filter(
		func(u): return u.get("wild", false))[0].duplicate(true)
	inflated["tier"] = 4
	inflated["second"] = "kiln"
	inflated["level"] = 10
	inflated["species"] = "Ember Pup"
	inflated["stats"] = {"hp": 999, "power": 999,
		"guard": 999, "speed": 999, "poise": 999}
	inflated["signature"] = "Ember Crown"
	inflated["immunity"] = "kiln"
	inflated["ko_days"] = 99
	inflated["hungry"] = true
	var result: Dictionary = gs.expedition.resolve_battle(
		den, true, [inflated], 0)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var joined: Dictionary = gs.expedition.roster.back()
	print("UNMARKED ", label,
		" roster=", gs.expedition.roster.size(),
		" xp=", result.get("xp", 0),
		" tier=", joined.get("tier", 0),
		" second=", joined.get("second", "x"),
		" species=", joined.get("species", ""),
		" signature=", joined.get("signature", "x"),
		" immunity=", joined.get("immunity", "x"),
		" ko_days=", joined.get("ko_days", -1),
		" hungry=", joined.get("hungry", true),
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "unmarked_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
