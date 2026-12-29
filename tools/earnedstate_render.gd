extends SceneTree
## Earnedstate render (TODO 8): a mangled save wearing
## claimed "yes", junk raided, and a dict respawn_days,
## beside an honest claimed and raided mine. The heal
## stands only real earned state; the map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/earnedstate_render.gd -- portrait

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
	var file := FileAccess.open(
		"user://earnedstate_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"nodes": [
			{"id": "farmstead", "claimed": "yes"},
			{"id": "sawmill", "claimed": true,
				"raided": "yes"},
			{"id": "den_briar",
				"respawn_days": {"x": 1}},
			{"id": "mine", "claimed": true,
				"raided": true}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://earnedstate_save.json")
	DirAccess.remove_absolute(
		"user://earnedstate_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("EARNEDSTATE ", label,
		" farm_claimed=",
		gs.expedition.node_by_id("farmstead").get("claimed"),
		" saw_raided=",
		gs.expedition.node_by_id("sawmill").get("raided"),
		" den_respawn=",
		gs.expedition.node_by_id("den_briar").get(
			"respawn_days"),
		" mine_raided=",
		gs.expedition.node_by_id("mine").get("raided"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "earnedstate_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
