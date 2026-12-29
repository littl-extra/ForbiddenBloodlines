extends SceneTree
## Daystate render (TODO 8): a mangled record naming
## junk meal_rest/work_toggle and a hunt_timer past a day,
## beside an honest resting Tireless hunter. The heal stands
## day state real;
## the map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/daystate_render.gd -- portrait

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
	var file := FileAccess.open(
		"user://daystate_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "mangled", "name": "Mangled",
				"dominant": "kiln", "tier": 1,
				"trait": "tireless", "meal_rest": "yes",
				"work_toggle": 7, "hunt_timer": 99999.0},
			{"id": "honest", "name": "Honest",
				"dominant": "fang", "tier": 1,
				"trait": "tireless", "meal_rest": true,
				"work_toggle": true, "hunt_timer": 360.0}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://daystate_save.json")
	DirAccess.remove_absolute("user://daystate_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("DAYSTATE ", label,
		" roster=", gs.roster().size(),
		" mangled_rest=", gs.roster()[0].get("meal_rest"),
		" mangled_toggle=", gs.roster()[0].get("work_toggle"),
		" mangled_hunt=", gs.roster()[0].get("hunt_timer"),
		" honest_rest=", gs.roster()[1].get("meal_rest"),
		" honest_hunt=", gs.roster()[1].get("hunt_timer"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "daystate_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
