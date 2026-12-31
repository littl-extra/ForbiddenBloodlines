extends SceneTree
## Wheatqueued render (TODO 8): a day 2 save naming
## 16 wheat and 48 flour beside 24 flour queued
## at the mill. Flour stands at 24, the wheat
## honestly stands at 16; farm whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/wheatqueued_render.gd -- portrait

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
		"user://wheatqueued_save.json", FileAccess.WRITE)
	var queue: Array = []
	for i in range(24):
		queue.append("flour")
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat": 16, "flour": 48},
		"expedition": {"day": 2, "roster": [
			{"id": "wheatqueued_a", "name": "Thorn Pup",
				"dominant": "gale", "bond": 3}]},
		"homestead": {"day": 2, "stations": {
			"mill": {"queue": queue, "progress": 0.0},
			"oven": {"queue": [], "progress": 0.0}}}}))
	file.close()
	gs.load_game("user://wheatqueued_save.json")
	DirAccess.remove_absolute(
		"user://wheatqueued_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("WHEATQUEUED ", label,
		" wheat=", gs.inventory.get("wheat", -1),
		" flour=", gs.inventory.get("flour", -1),
		" mill_queue=", gs.homestead.station_queue("mill"),
		" bond=", gs.roster()[0].get("bond", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "wheatqueued_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
