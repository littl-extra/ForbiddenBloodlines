extends SceneTree
## Named bench render (TODO 8): six squad creatures at
## the Thorn Den, cap four, and a resolve naming every
## roster id. The capped marchers earn fight XP; the
## awake bench and the knocked out bench earn none.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedbench_render.gd -- portrait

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
	gs.new_game(44)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id("den_briar")
	gs.expedition.warband_pos = den["pos"]
	gs.roster()[0]["xp"] = 0
	var ids: Array = [String(gs.roster()[0]["id"])]
	for i in range(5):
		var extra: Dictionary = gs.roster()[0].duplicate(true)
		extra["id"] = "bench_%d" % i
		extra["assignment"] = "squad"
		extra["xp"] = 0
		extra["ko_days"] = 0
		gs.expedition.roster.append(extra)
		ids.append("bench_%d" % i)
	gs.roster()[5]["ko_days"] = 1
	var result: Dictionary = gs.expedition.resolve_battle(
		den, true, [], 0, ids)
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDBENCH ", label,
		" refused=", result.get("refused", false),
		" marcher_xp=", gs.roster()[0].get("xp", 0),
		" bench_xp=", gs.roster()[4].get("xp", 0),
		" ko_bench_xp=", gs.roster()[5].get("xp", 0),
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedbench_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
