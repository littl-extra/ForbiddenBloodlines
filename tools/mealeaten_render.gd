extends SceneTree
## Mealeaten render (TODO 8): a day 4 save naming
## forty-eight bread beside a full-bond creature, a
## retired pair, and two bread queued. The creatures
## and queue stand, so the pantry bread stands at
## thirty-six of the forty-eight bakes paid; farm
## whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/mealeaten_render.gd -- portrait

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
		"user://mealeaten_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"bread": 48},
		"codex": [
			{"id": "mealeaten_pa", "name": "Moss Pup",
				"dominant": "briar", "bond": 3},
			{"id": "mealeaten_pb", "name": "Stone Pup",
				"dominant": "shell", "bond": 3}],
		"expedition": {"day": 4, "roster": [
			{"id": "mealeaten_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3}]},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": ["bread", "bread"],
				"progress": 0.0}}}}))
	file.close()
	gs.load_game("user://mealeaten_save.json")
	DirAccess.remove_absolute(
		"user://mealeaten_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MEALEATEN ", label,
		" bread=", gs.inventory.get("bread", -1),
		" codex=", gs.codex.size(),
		" bond=", gs.roster()[0].get("bond", -1),
		" oven_queued=", gs.homestead.stations["oven"]
			["queue"].size(),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "mealeaten_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
