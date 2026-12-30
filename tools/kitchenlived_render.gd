extends SceneTree
## Kitchenlived render (TODO 8): a day 1 save at second
## zero naming the mill and oven a breath from done.
## Kitchen stands at seconds lived, so both stand at
## zero progress through Continue; farm whole. One
## label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/kitchenlived_render.gd -- portrait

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
	var stations: Dictionary = {
		"mill": {"queue": ["flour"], "progress": 29.9},
		"oven": {"queue": ["bread"], "progress": 59.9},
	}
	var file := FileAccess.open(
		"user://kitchenlived_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1, "codex": [],
		"expedition": {"day": 1},
		"homestead": {"stations": stations, "day": 1,
			"seconds_into_day": 0.0}}))
	file.close()
	gs.load_game("user://kitchenlived_save.json")
	DirAccess.remove_absolute(
		"user://kitchenlived_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("KITCHENLIVED ", label,
		" mill=", gs.homestead.stations["mill"]["progress"],
		" oven=", gs.homestead.stations["oven"]["progress"],
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "kitchenlived_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
