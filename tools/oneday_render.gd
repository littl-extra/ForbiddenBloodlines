extends SceneTree
## Oneday render (TODO 8): a record naming farm day 7
## against map day 3, then a dusk wait. Load keeps one
## day across the empire and waiting settles at
## evening; the farm reads whole. One label per run
## under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/oneday_render.gd -- portrait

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
		"user://oneday_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3},
		"homestead": {"day": 7,
			"seconds_into_day": 700.0}}))
	file.close()
	gs.load_game("user://oneday_save.json")
	DirAccess.remove_absolute("user://oneday_save.json")
	scene.farm = gs.homestead
	var full: bool = gs.homestead.wait_hour()
	scene._message = "An hour passes." if full \
		else "Evening settles. Sleep when you are ready."
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("ONEDAY ", label,
		" map_day=", gs.expedition.day,
		" farm_day=", gs.homestead.clock.day,
		" seconds=", gs.homestead.clock.seconds_into_day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "oneday_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
