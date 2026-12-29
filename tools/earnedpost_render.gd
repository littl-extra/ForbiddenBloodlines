extends SceneTree
## Earnedpost render (TODO 8): a lone starter saved as
## working at the kitchen with no capture earned. Load
## pays the workers gate, so it lands in the squad and
## no worker stands; the farm reads whole. One label
## per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/earnedpost_render.gd -- portrait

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
		"user://earnedpost_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "p_kiln", "name": "Ember Pup",
				"dominant": "kiln",
				"assignment": "working",
				"assigned_job": "cook"}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://earnedpost_save.json")
	DirAccess.remove_absolute("user://earnedpost_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("EARNEDPOST ", label,
		" unlocked=", gs.workers_unlocked(),
		" workers=", gs.homestead.workers.size(),
		" assignment=", gs.roster()[0].get("assignment"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "earnedpost_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
