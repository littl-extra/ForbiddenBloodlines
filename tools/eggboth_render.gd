extends SceneTree
## Eggboth render (TODO 8): a day 1 save naming
## twelve pantry eggs beside twelve waiting.
## Together they stand at days laid, so the
## pantry stands empty and the hens hold theirs;
## farm whole. One
## label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/eggboth_render.gd -- portrait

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
		"user://eggboth_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1, "hens": [
			{"egg_timer": 0.0, "eggs_waiting": 3},
			{"egg_timer": 0.0, "eggs_waiting": 3},
			{"egg_timer": 0.0, "eggs_waiting": 3},
			{"egg_timer": 0.0, "eggs_waiting": 3}]},
		"inventory": {"egg": 12}}))
	file.close()
	gs.load_game("user://eggboth_save.json")
	DirAccess.remove_absolute(
		"user://eggboth_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var waiting := 0
	for hen in gs.homestead.hens:
		waiting += int(hen.get("eggs_waiting", 0))
	print("EGGBOTH ", label,
		" egg=", gs.inventory.get("egg", -1),
		" waiting=", waiting,
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "eggboth_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
