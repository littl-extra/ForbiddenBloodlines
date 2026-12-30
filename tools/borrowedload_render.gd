## Borrowed-load render (TODO 8): a roster record
## wearing your id and one wearing a warlord's
## (mangled save). Load renames both off the
## reserved shapes, so the map warband marches
## under its own ids and the next battle fields
## you once. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/borrowedload_render.gd -- portrait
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
		"user://borrowedload_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "player_avatar", "name": "Ember Fox",
				"dominant": "kiln"},
			{"id": "wl_wall_1", "name": "Stone Turtle",
				"dominant": "shell"},
			{"id": "p_kiln", "name": "Ember Fox",
				"dominant": "kiln"}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://borrowedload_save.json")
	DirAccess.remove_absolute(
		"user://borrowedload_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var ids: Array = []
	for creature in gs.roster():
		ids.append(String(creature.get("id", "")))
	print("BORROWEDLOAD ", label,
		" ids=", ids,
		" day=", gs.expedition.day,
		" move=", gs.expedition.move_left)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "borrowedload_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
