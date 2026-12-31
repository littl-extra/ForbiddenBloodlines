extends SceneTree
## Fusedstats render (TODO 8): a day 4 tier 2
## record naming elder stats one generation in.
## Stats stand at generations lived; farm whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/fusedstats_render.gd -- portrait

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
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 5:
		await process_frame
	var gs = root.get_node_or_null("GameState")
	var file := FileAccess.open(
		"user://fusedstats_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "roster": [
			{"id": "fused_1", "name": "Fen Snail",
				"dominant": "mire", "second": "shell",
				"species": "Fen Snail", "tier": 2,
				"level": 1, "bond": 0,
				"stats": {"hp": 999, "power": 999,
					"guard": 999, "speed": 999,
					"poise": 999}}]},
		"homestead": {"day": 4}}))
	file.close()
	gs.load_game("user://fusedstats_save.json")
	DirAccess.remove_absolute(
		"user://fusedstats_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var fused_stats: Dictionary = \
		gs.expedition.roster[0].get("stats", {})
	print("FUSEDSTATS ", label,
		" hp=", fused_stats.get("hp"),
		" power=", fused_stats.get("power"),
		" speed=", fused_stats.get("speed"),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "fusedstats_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
