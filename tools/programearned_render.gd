extends SceneTree
## Programearned render (TODO 8): a day 1 record naming
## a six-line gambit program. Lines stand at lines
## earned, so two stand and the map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/programearned_render.gd -- portrait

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
	var program: Array = []
	for i in range(6):
		program.append({"if": "always_nearest",
			"do": "head"})
	var file := FileAccess.open(
		"user://programearned_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": [
			{"id": "program_1", "name": "Program",
				"dominant": "briar", "tier": 1,
				"bond": 3, "gambits": program}]},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://programearned_save.json")
	DirAccess.remove_absolute("user://programearned_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("PROGRAMEARNED ", label,
		" lines=", gs.expedition.roster[0]["gambits"].size(),
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "programearned_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
