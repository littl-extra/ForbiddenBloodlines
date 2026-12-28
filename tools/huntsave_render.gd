extends SceneTree
## Hunt save render (TODO 8): a Fang rejoins its post
## after a relaunch near dusk and still brings meat
## home; progress is not zeroed by the rejoin.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/huntsave_render.gd -- portrait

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
			"fang", Vector2i(6, 2), rng, "save_fang"))
		gs.assign_to_work("save_fang")
		gs.inventory["raw_meat"] = 0
		gs.homestead.advance(690.0)
		# Relaunch: restore rejoins the same post.
		gs.homestead.assign_worker(gs.roster()[1],
			"guard_hunt")
		gs.homestead.advance(30.0)
		scene.farm = gs.homestead
		print("HUNTSAVE ", label,
			" meat=", int(gs.inventory.get("raw_meat", 0)),
			" job=", String(gs.roster()[1].get(
				"assigned_job", "")))
	scene._rebuild_world()
	scene._message = "Grave Wolf brings back meat."
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "huntsave_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
