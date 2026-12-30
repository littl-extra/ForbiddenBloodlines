## Roadmarch render (TODO 8): a day 1 save naming
## the warband at the Spire with both strongholds
## claimed. A day marches 30 move, so that ground
## was never reached; load heals the warband home
## and the claims leave, map whole. One label per
## run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/roadmarch_render.gd -- portrait
extends SceneTree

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
		"user://roadmarch_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"warband_pos": {"__v2i": [188, 100]},
			"nodes": [
			{"id": "stronghold_swarm",
				"claimed": true},
			{"id": "stronghold_wall",
				"claimed": true}]},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://roadmarch_save.json")
	DirAccess.remove_absolute(
		"user://roadmarch_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("ROADMARCH ", label,
		" pos=", gs.expedition.warband_pos,
		" spire_open=", gs.expedition.spire_unlocked(),
		" day=", gs.expedition.day,
		" move=", gs.expedition.move_left)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "roadmarch_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
