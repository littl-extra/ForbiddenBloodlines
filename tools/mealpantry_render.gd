extends SceneTree
## Mealpantry render (TODO 8): a day 1 save naming
## a million pantry meals. Pantry meals stand at
## bakes lived, so twelve stand through Continue;
## farm whole. One
## label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/mealpantry_render.gd -- portrait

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
		"user://mealpantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"bread": 999999, "omelet": 999999}}))
	file.close()
	gs.load_game("user://mealpantry_save.json")
	DirAccess.remove_absolute(
		"user://mealpantry_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MEALPANTRY ", label,
		" meals=", gs.homestead.meals_available(),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "mealpantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
