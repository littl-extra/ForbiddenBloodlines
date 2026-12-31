extends SceneTree
## Flourmeal render (TODO 8): a day 4 save naming
## 55 flour beside 48 bread, a full-bond Kiln, a
## retired Briar and Shell pair, and 2 bread queued.
## Bread stands at 36, the flour honestly stands at
## 55; farm whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/flourmeal_render.gd -- portrait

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
		"user://flourmeal_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"bread": 48, "flour": 55},
		"codex": [
			{"id": "flourmeal_pa", "name": "Moss Pup",
				"dominant": "briar", "bond": 3},
			{"id": "flourmeal_pb", "name": "Stone Pup",
				"dominant": "shell", "bond": 3}],
		"expedition": {"day": 4, "roster": [
			{"id": "flourmeal_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3}]},
		"homestead": {"day": 4, "stations": {
			"mill": {"queue": [], "progress": 0.0},
			"oven": {"queue": ["bread", "bread"],
				"progress": 0.0}}}}))
	file.close()
	gs.load_game("user://flourmeal_save.json")
	DirAccess.remove_absolute(
		"user://flourmeal_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FLOURMEAL ", label,
		" bread=", gs.inventory.get("bread", -1),
		" flour=", gs.inventory.get("flour", -1),
		" oven_queue=", gs.homestead.station_queue("oven"),
		" bond=", gs.roster()[0].get("bond", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "flourmeal_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
