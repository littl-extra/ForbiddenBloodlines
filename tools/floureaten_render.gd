extends SceneTree
## Floureaten render (TODO 8): a day 4 save naming
## 96 flour beside a full-bond Shell, a retired
## Shell, and a retired Shell. The creatures stand,
## so the pantry flour stands at 87 of the 96
## ground; farm whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/floureaten_render.gd -- portrait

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
		"user://floureaten_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"flour": 96},
		"codex": [
			{"id": "floureaten_pa", "name": "Shell Pup",
				"dominant": "shell", "bond": 3},
			{"id": "floureaten_pb", "name": "Bog Pup",
				"dominant": "shell", "bond": 3}],
		"expedition": {"day": 4, "roster": [
			{"id": "floureaten_a", "name": "Thorn Pup",
				"dominant": "shell", "bond": 3}]},
		"homestead": {"day": 4}}))
	file.close()
	gs.load_game("user://floureaten_save.json")
	DirAccess.remove_absolute(
		"user://floureaten_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FLOUREATEN ", label,
		" flour=", gs.inventory.get("flour", -1),
		" codex=", gs.codex.size(),
		" bond=", gs.roster()[0].get("bond", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "floureaten_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
