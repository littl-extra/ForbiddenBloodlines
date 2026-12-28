extends SceneTree
## Queue pantry render (TODO 8): a Kiln bakes a full
## day and the unspent flour stays in the pantry; the
## oven queue holds only the covered stations waiting.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/queuepantry_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")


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
	if gs != null:
		gs.new_game(1)
		var rng = RandomNumberGenerator.new()
		rng.seed = 11
		gs.roster().append(Creatures.wild(
			"kiln", Vector2i(6, 2), rng, "queue_kiln"))
		gs.assign_to_work("queue_kiln")
		gs.inventory["flour"] = 40
		gs.inventory["bread"] = 0
		gs.homestead.advance(720.0)
		scene.farm = gs.homestead
		print("QUEUEPANTRY ", label,
			" bread=", int(gs.inventory.get("bread", 0)),
			" flour=", int(gs.inventory.get("flour", 0)),
			" queued=", gs.homestead.station_queue("oven"))
	scene._rebuild_world()
	scene._message = "12 bread baked. Flour stays in the pantry."
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "queuepantry_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
