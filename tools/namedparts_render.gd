extends SceneTree
## Named-parts render (TODO 8): a mangled record wearing
## invented and wrong-slot parts and an honest tier 3
## hybrid carrying a grandparent's wings. The heal stands
## real parts in their own slots; the map reads whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedparts_render.gd -- portrait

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
		"user://namedparts_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "mangled", "name": "Mangled",
				"dominant": "kiln", "tier": 1,
				"parts": {"head": "void_fang",
					"limbs": "ember_lob", "hide": 7}},
			{"id": "honest", "name": "Honest",
				"dominant": "kiln", "tier": 3,
				"second": "shell",
				"parts": {"head": "ram",
					"limbs": "wings",
					"hide": "plating",
					"tail": "smoke_veil"}}]},
		"homestead": {}}))
	file.close()
	gs.load_game("user://namedparts_save.json")
	DirAccess.remove_absolute("user://namedparts_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDPARTS ", label,
		" roster=", gs.roster().size(),
		" mangled_parts=", gs.roster()[0].get("parts"),
		" honest_limbs=",
		(gs.roster()[1].get("parts", {}) as Dictionary)
			.get("limbs"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedparts_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
