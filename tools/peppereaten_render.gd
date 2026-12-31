extends SceneTree
## Peppereaten render (TODO 8): a day 4 save naming
## 64 ember peppers beside a full-bond Kiln, a retired
## Kiln, and a retired Kiln. The creatures stand,
## so the pantry peppers stand at 55 of the 64
## harvested; farm whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/peppereaten_render.gd -- portrait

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
		"user://peppereaten_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper": 64},
		"codex": [
			{"id": "peppereaten_pa", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3},
			{"id": "peppereaten_pb", "name": "Ash Pup",
				"dominant": "kiln", "bond": 3}],
		"expedition": {"day": 4, "roster": [
			{"id": "peppereaten_a", "name": "Thorn Pup",
				"dominant": "kiln", "bond": 3}]},
		"homestead": {"day": 4}}))
	file.close()
	gs.load_game("user://peppereaten_save.json")
	DirAccess.remove_absolute(
		"user://peppereaten_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("PEPPEREATEN ", label,
		" ember_pepper=", gs.inventory.get("ember_pepper", -1),
		" codex=", gs.codex.size(),
		" bond=", gs.roster()[0].get("bond", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "peppereaten_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
