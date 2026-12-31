extends SceneTree
## Millqueue render (TODO 8): a day 4 save naming
## 96 flour queued beside a full-bond Shell and a
## retired Shell pair, ten flour eaten in bread.
## The queue stands at 86 of 96 grinds paid; farm
## whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/millqueue_render.gd -- portrait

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
	var queued: Array = []
	for i in range(96):
		queued.append("flour")
	var file := FileAccess.open(
		"user://millqueue_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"codex": [
			{"id": "millqueue_pa", "name": "Moss Pup",
				"dominant": "shell", "bond": 3},
			{"id": "millqueue_pb", "name": "Reed Pup",
				"dominant": "shell", "bond": 3}],
		"expedition": {"day": 4, "roster": [
			{"id": "millqueue_a", "name": "Stone Pup",
				"dominant": "shell", "bond": 3}]},
		"homestead": {"day": 4, "stations": {
			"mill": {"queue": queued,
				"progress": 0.0},
			"oven": {"queue": [],
				"progress": 0.0}}}}))
	file.close()
	gs.load_game("user://millqueue_save.json")
	DirAccess.remove_absolute(
		"user://millqueue_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MILLQUEUE ", label,
		" flour=", gs.inventory.get("flour", -1),
		" bread=", gs.inventory.get("bread", -1),
		" mill_queue=", gs.homestead.station_queue("mill"),
		" bond=", gs.roster()[0].get("bond", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "millqueue_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
