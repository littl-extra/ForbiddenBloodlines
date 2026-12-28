extends SceneTree
## Net identity render (TODO 8): a capture handed over as
## a battle unit joins the roster as itself, species and
## rolled stats on its card, netted HP left in the battle.
## One orientation per run: godot --path . \
##   --resolution 720x1280 -s tools/netidentity_render.gd \
##   -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")
const Battle = preload("res://src/battle.gd")


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	if args.size() > 0:
		orientation = String(args[0])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	await process_frame
	await process_frame
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.new_game(11)
		var rng = RandomNumberGenerator.new()
		rng.seed = 3
		var prey: Dictionary = Creatures.wild("fang",
			Vector2i(20, 10), rng, "net_fang")
		prey["stats"] = {"hp": 91, "power": 31, "guard": 7,
			"speed": 13, "poise": 44}
		prey["trait"] = "quickblood"
		var battle = Battle.new()
		var unit: Dictionary = battle.add_unit(prey)
		unit["hp"] = 9
		unit["captured"] = true
		var den: Dictionary = gs.expedition.node_by_id("den_fang")
		gs.expedition.warband_pos = den["pos"]
		gs.expedition.resolve_battle(den, false, [unit], 0)
	var packed: PackedScene = load("res://roster.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	scene._index = 1
	scene._refresh()
	for i in 20:
		await process_frame
	var joined: Dictionary = gs.roster()[1]
	print("JOINED species=", joined.get("species", ""),
		" stats=", joined.get("stats", {}),
		" has_hp=", joined.has("hp"),
		" state=", gs.state_word_for(joined))
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "netidentity_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("NETIDENTITY_RENDER_DONE ", orientation)
	quit(0)
