extends SceneTree
## Parenttier render (TODO 8): a day 4 save naming a
## tier 99 Gale parent beside a tier 2 Mire parent
## and 48 eggs. Parents stand tier 1, seconds shed;
## eggs stand at 32, farm whole.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/parenttier_render.gd -- portrait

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
		"user://parenttier_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 48},
		"codex": [
			{"id": "parenttier_pa", "name": "Ember Pup",
				"dominant": "gale", "second": "mire",
				"tier": 99, "bond": 3},
			{"id": "parenttier_pb", "name": "Ash Pup",
				"dominant": "mire", "second": "gale",
				"tier": 2, "bond": 3}],
		"expedition": {"day": 4, "roster": [
			{"id": "parenttier_a", "name": "Thorn Pup",
				"dominant": "gale", "bond": 3}]},
		"homestead": {"day": 4}}))
	file.close()
	gs.load_game("user://parenttier_save.json")
	DirAccess.remove_absolute(
		"user://parenttier_save.json")
	scene.farm = gs.homestead
	scene._rebuild_world()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("PARENTTIER ", label,
		" egg=", gs.inventory.get("egg", -1),
		" tier_a=", gs.codex[0].get("tier", -1),
		" tier_b=", gs.codex[1].get("tier", -1),
		" day=", gs.homestead.clock.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "parenttier_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
