extends SceneTree
## Tiernights render (TODO 8): a day 1 save naming a
## tier 3 chimera. A tier up needs full-bond parents
## and the child starts bond at zero, so tier 3 lands
## day 7 at earliest; the record heals to tier 1 at
## load, second bloodline shed; farm whole. One label
## per run
## under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/tiernights_render.gd -- portrait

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
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 5:
		await process_frame
	var gs = root.get_node_or_null("GameState")
	var file := FileAccess.open(
		"user://tiernights_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": [
			{"id": "early", "name": "Early",
				"dominant": "kiln", "second": "briar",
				"tier": 3, "lineage": ["a", "b"]}]},
		"homestead": {"day": 1}}))
	file.close()
	gs.load_game("user://tiernights_save.json")
	DirAccess.remove_absolute(
		"user://tiernights_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("TIERNIGHTS ", label,
		" tier=", gs.roster()[0].get("tier", 0),
		" second=", gs.roster()[0].get("second", "?"),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "tiernights_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
