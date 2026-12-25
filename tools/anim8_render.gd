extends SceneTree
## Slice 8 render walk: lab bond feed hearts, merge
## ceremony gather merge reveal stamp, forbidden gold
## stamp, roster card flip slide, button press settle.
## Real scenes, both orientations, frame strips.
## Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/anim8_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/anim8_renders/"
const Creatures = preload("res://src/creatures.gd")


func _init() -> void:
	_run()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())


func _wait(frames: int) -> void:
	for i in range(frames):
		await process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait"
	if args.size() > 0:
		label = String(args[0])
	var size := Vector2i(720, 1280)
	if label.begins_with("landscape"):
		size = Vector2i(1280, 720)
	root.size = size
	await _wait(3)
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.new_game()
		gs.inventory["bread"] = 2
		gs.inventory["ember_pepper_skewer"] = 2
	# Lab: feed beat first, parents under full bond.
	var lab: PackedScene = load("res://fusion_lab.tscn")
	var scene = lab.instantiate()
	root.add_child(scene)
	root.size = size
	await _wait(20)
	for parent in scene._parents:
		parent["bond"] = 1
	scene._rebuild()
	await _wait(5)
	scene._feed()
	scene._feed_t = 0.45
	scene._process_feed(0.0)
	await _wait(3)
	await _shot(label + "_feed")
	# Merge ceremony, plain signature pair.
	scene._reset_parents()
	for parent in scene._parents:
		parent["bond"] = 3
	if gs != null:
		for meal in ["bread", "ember_pepper_skewer",
				"meat_skewer", "herb_salad", "egg_bread", "roast_meat", "heirloom_core", "pristine_catalyst"]:
			gs.inventory[meal] = 5
	scene._rebuild()
	print("PREVIEW OK ", scene._result.get("ok", false),
		" ", scene._result.get("errors", []))
	await _wait(5)
	var child: Dictionary = scene._result["child"]
	scene._start_reveal(child)
	for step in [[0.6, "gather"], [1.25, "merge"],
			[1.9, "reveal"], [2.5, "stamp"]]:
		scene._reveal_t = float(step[0])
		scene._process(0.0)
		await _wait(3)
		await _shot(label + "_" + String(step[1]))
	# Forbidden pair: kiln plus fang, Blood Furnace gold.
	var kiln = Creatures.starter("kiln", Vector2i.ZERO, "r_kiln")
	kiln["name"] = "Ember Pup"
	kiln["bond"] = 3
	var fang = Creatures.starter("fang", Vector2i.ZERO, "r_fang")
	fang["name"] = "Thorn Wolf"
	fang["bond"] = 3
	scene._parents = [kiln, fang]
	scene._meal = scene._favorite_meals()[1]
	scene._reveal_t = -1.0
	scene._rebuild()
	print("FORBIDDEN PREVIEW OK ", scene._result.get("ok", false),
		" ", scene._result.get("errors", []))
	await _wait(5)
	scene._start_reveal(scene._result["child"])
	scene._reveal_t = 2.1
	scene._process(0.0)
	await _wait(3)
	await _shot(label + "_forbidden")
	scene.queue_free()
	await _wait(5)
	# Roster card flip slide mid gesture, then rest.
	var roster_packed: PackedScene = load("res://roster.tscn")
	var roster = roster_packed.instantiate()
	root.add_child(roster)
	root.size = size
	await _wait(30)
	roster._index += 1
	roster._refresh()
	roster._start_card_motion(1)
	roster._card_t = 0.12
	roster._process(0.0)
	await _wait(3)
	await _shot(label + "_card_slide")
	roster._card_t = 0.99
	roster._process(0.0)
	await _wait(3)
	await _shot(label + "_card_rest")
	# All six starters in the card window, no clip check.
	if gs != null and gs.expedition != null:
		var starters: Array = []
		for blood in ["kiln", "briar", "shell", "fang",
				"gale", "mire"]:
			starters.append(Creatures.starter(blood,
				Vector2i.ZERO, "card_" + blood))
		gs.expedition.roster = starters
		for i in range(starters.size()):
			roster._index = i
			roster._refresh()
			roster._portrait_root.rotation.y = -0.6
			await _wait(4)
			roster._portrait_root.rotation.y = -0.6
			await _shot(label + "_card_"
				+ String(starters[i]["dominant"]))
	quit(0)
