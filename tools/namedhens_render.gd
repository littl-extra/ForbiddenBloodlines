extends SceneTree
## Named-hens render (TODO 8): a timer past laying, a
## keyless hen, junk and negative eggs, a fifth hen.
## The heal keeps the four named hens and the honest
## egg only. One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/namedhens_render.gd -- portrait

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
	if gs != null and gs.homestead != null \
			and scene.farm != gs.homestead:
		scene.farm = gs.homestead
	var farm = scene.farm
	farm.hens = [
		{"egg_timer": 99999.0, "eggs_waiting": 9999999},
		{},
		{"egg_timer": "junk", "eggs_waiting": -5},
		{"egg_timer": 230.0, "eggs_waiting": 2},
		{"egg_timer": 0.0, "eggs_waiting": 50},
	]
	farm.advance(30.0)
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	print("NAMEDHENS ", label,
		" hens=", farm.hens.size(),
		" first_timer=", farm.hens[0]["egg_timer"],
		" keyless_eggs=", farm.hens[1]["eggs_waiting"],
		" junk_eggs=", farm.hens[2]["eggs_waiting"],
		" honest_eggs=", farm.hens[3]["eggs_waiting"])
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "namedhens_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
