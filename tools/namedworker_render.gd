extends SceneTree
## Named worker render (TODO 8): every creature working,
## standing on the Thorn Den, and a resolve naming the
## worker as a fighter. The core gate refuses: naming a
## post at home marches nobody, Fight stays dimmed.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedworker_render.gd -- portrait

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
	gs.new_game(42)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id("den_briar")
	gs.expedition.warband_pos = den["pos"]
	for creature in gs.roster():
		creature["assignment"] = "working"
		creature["ko_days"] = 0
	var refused: Dictionary = gs.expedition.resolve_battle(
		den, true, [], 1, [String(gs.roster()[0]["id"])])
	scene._rebuild()
	scene._fight()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDWORKER ", label,
		" refused=", refused.get("refused", false),
		" meat=", gs.expedition.inventory.get("raw_meat", 0),
		" respawn=", den["respawn_days"],
		" fight_ready=", scene._fight_ready,
		" message=", scene._message)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedworker_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
