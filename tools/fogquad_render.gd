extends SceneTree
## Fogtri render (TODO 8): a day 3 record naming
## ground thirty hexes north, south, and east
## explored with a full thirty move. The explored
## ground stands, the purse stands at twelve, the
## map reads whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/fogquad_render.gd -- portrait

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
	gs.new_game()
	var file := FileAccess.open(
		"user://fogquad_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3, "move_left": 30,
			"explored": {"8,69": true, "8,130": true,
				"38,100": true, "0,70": true}},
		"homestead": {"day": 3}}))
	file.close()
	gs.load_game("user://fogquad_save.json")
	DirAccess.remove_absolute(
		"user://fogquad_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("FOGQUAD ", label,
		" exploredN=", gs.expedition.is_explored(
			Vector2i(8, 69)),
		" exploredS=", gs.expedition.is_explored(
			Vector2i(8, 130)),
		" exploredE=", gs.expedition.is_explored(
			Vector2i(38, 100)),
		" exploredNW=", gs.expedition.is_explored(
			Vector2i(0, 70)),
		" move=", gs.expedition.move_left,
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "fogquad_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
