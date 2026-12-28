extends SceneTree
## Cache save render (TODO 8): a cache gathered, saved,
## and reloaded stays taken, so the road pays once, ever.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/cachesave_render.gd -- portrait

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
	gs.new_game(42)
	gs.expedition.move_to(Vector2i(28, 100))
	var path := "user://cachesave_render.json"
	gs.save_game(path)
	gs.load_game(path)
	gs.expedition.move_left = 30
	var rewalk: Dictionary = gs.expedition.move_to(
		Vector2i(18, 100))
	scene.world = gs.expedition
	scene._rebuild()
	scene._message = "Taken cache stays taken: re-walk paid +0"
	scene._refresh_ui()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("CACHE SAVE ", label,
		" taken=", gs.expedition.caches_taken.has("18,100"),
		" wood=", int(gs.inventory.get("wood", 0)),
		" rewalk_found=", rewalk.get("found_all", []).size())
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var out := OUT_DIR + "cachesave_" + label + ".png"
	img.save_png(out)
	print("SHOT ", out, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
