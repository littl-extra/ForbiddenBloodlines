extends SceneTree
## Relicspent render (TODO 8): a day 12 record naming
## three Heirloom Cores and two Pristine Catalysts
## beside three distinct Forbidden signatures and a
## tier 4. The creatures stand, so the pantry stands
## at no Cores and one Catalyst while the map reads
## whole. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/relicspent_render.gd -- portrait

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
		"user://relicspent_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"version": 1,
		"codex": [
			{"id": "tarpit", "name": "Tar Pit",
				"dominant": "mire", "second": "shell",
				"tier": 2, "bond": 3},
			{"id": "plainparent", "name": "Plain",
				"dominant": "kiln", "second": "briar",
				"tier": 2, "bond": 3}],
		"inventory": {"heirloom_core": 3,
			"pristine_catalyst": 2},
		"expedition": {"day": 12,
			"ascension_wins": 2,
			"nodes": [
				{"id": "stronghold_swarm",
					"claimed": true},
				{"id": "stronghold_wall",
					"claimed": true}],
			"roster": [
				{"id": "furnace4", "name": "Furnace",
					"dominant": "kiln",
					"second": "fang", "tier": 4},
				{"id": "seedstorm", "name": "Seedstorm",
					"dominant": "briar",
					"second": "gale", "tier": 2},
				{"id": "furnace2", "name": "Ember",
					"dominant": "kiln",
					"second": "fang", "tier": 2}]},
		"homestead": {"day": 12}}))
	file.close()
	gs.load_game("user://relicspent_save.json")
	DirAccess.remove_absolute(
		"user://relicspent_save.json")
	scene.world = gs.expedition
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(10, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	print("RELICSPENT ", label,
		" cores=", gs.inventory.get("heirloom_core", -1),
		" catalysts=",
		gs.inventory.get("pristine_catalyst", -1),
		" roster=", gs.roster().size(),
		" codex=", gs.codex.size(),
		" day=", gs.expedition.day)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "relicspent_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
