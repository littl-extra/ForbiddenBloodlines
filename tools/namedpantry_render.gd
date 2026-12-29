extends SceneTree
## Named-pantry render (TODO 8): a partial pantry record
## naming wood, an invented void gem, and a junk-typed
## net count. The heal keeps the named items only,
## missing counts at zero; the map pantry rows read
## real keys. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedpantry_render.gd -- portrait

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
		"user://namedpantry_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wood": 5, "void_gem": 7,
			"net": "lots"},
		"expedition": {}, "homestead": {}}))
	file.close()
	gs.load_game("user://namedpantry_save.json")
	DirAccess.remove_absolute("user://namedpantry_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDPANTRY ", label,
		" items=", gs.inventory.size(),
		" wood=", int(gs.inventory.get("wood", -1)),
		" net=", int(gs.inventory.get("net", -1)),
		" void=", gs.inventory.has("void_gem"))
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedpantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
