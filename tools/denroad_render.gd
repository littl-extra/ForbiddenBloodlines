extends SceneTree
## Denroad render (TODO 8): a day 1 record naming
## Thorn, Bog, and Night dens won with a full
## thirty move. Thorn and Bog stand won, Night
## refills past the road, the purse stands at
## thirteen, the map reads whole. One label per
## run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/denroad_render.gd -- portrait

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
		"user://denroad_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "move_left": 30,
			"nodes": [
				{"id": "den_briar", "respawn_days": 2,
					"cleared": true},
				{"id": "den_mire", "respawn_days": 2,
					"cleared": true},
				{"id": "den_fang_east",
					"respawn_days": 2,
					"cleared": true}]},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://denroad_save.json")
	DirAccess.remove_absolute(
		"user://denroad_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("DENROAD ", label,
		" thorn=", int(gs.expedition
			.node_by_id("den_briar")
			.get("respawn_days", 0)),
		" bog=", int(gs.expedition
			.node_by_id("den_mire")
			.get("respawn_days", 0)),
		" night=", int(gs.expedition
			.node_by_id("den_fang_east")
			.get("respawn_days", 0)),
		" move=", gs.expedition.move_left,
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "denroad_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
