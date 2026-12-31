extends SceneTree
## Turnipeaten render (TODO 8): a day 4 save naming
## 128 turnips beside a full-bond Briar, a retired
## Briar, and a retired Mire. The creatures stand,
## so the pantry turnips stand at 113 of the 128
## harvested; farm whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/turnipeaten_render.gd -- portrait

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
		"user://turnipeaten_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"turnip": 128},
		"codex": [
			{"id": "turnipeaten_pa", "name": "Briar Pup",
				"dominant": "briar", "bond": 3},
			{"id": "turnipeaten_pb", "name": "Bog Pup",
				"dominant": "mire", "bond": 3}],
		"expedition": {"day": 4, "roster": [
			{"id": "turnipeaten_a", "name": "Thorn Pup",
				"dominant": "briar", "bond": 3}]},
		"homestead": {"day": 4}}))
	file.close()
	gs.load_game("user://turnipeaten_save.json")
	DirAccess.remove_absolute(
		"user://turnipeaten_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("TURNIPEATEN ", label,
		" turnip=", gs.inventory.get("turnip", -1),
		" codex=", gs.codex.size(),
		" bond=", gs.roster()[0].get("bond", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "turnipeaten_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
