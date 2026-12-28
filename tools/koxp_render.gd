extends SceneTree
## KO XP render (TODO 8): a fighter knocked out in the
## battle still earns its fight XP, and the benched
## creature past the cap earns none. Roster card of the
## KO'd fighter, both orientations:
## godot --path . --resolution 720x1280 \
##   -s tools/koxp_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")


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
		gs.new_game(7)
		for i in range(5):
			var extra: Dictionary = Creatures.starter(
				"briar", Vector2i.ZERO, "koxp_%d" % i)
			extra["assignment"] = "squad"
			gs.expedition.roster.append(extra)
		var den: Dictionary = gs.expedition.node_by_id("den_briar")
		var fielded: Array = []
		for unit in gs.expedition.battle_roster(den):
			if not unit.get("wild", false) \
					and not unit.get("player_avatar", false):
				fielded.append(String(unit["id"]))
		gs.roster()[0]["ko_days"] = 1
		gs.expedition.warband_pos = den["pos"]
		gs.resolve_battle(den, true, [], 0, fielded)
		print("KOXP fielded=", fielded,
			" ko_xp=", int(gs.roster()[0].get("xp", 0)),
			" bench_xp=", int(gs.roster()[4].get("xp", 0)),
			" state=", gs.state_word_for(gs.roster()[0]))
	var packed: PackedScene = load("res://roster.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	scene._index = 0
	scene._refresh()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "koxp_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("KOXP_RENDER_DONE ", orientation)
	quit(0)
