extends SceneTree
## Weather air render walk: real scenes, forced air states,
## one orientation per run. Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/weather_render.gd -- portrait
## Shots land in ../weather_renders/ beside the tree.
## Forced kinds prove each air family reads at phone size;
## live scenes choose by phase, bloodline, and day roll.

const WeatherAir = preload("res://src/weather_air.gd")
const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/weather_renders/"
# label, scene file, weather scene, bloodline, fraction,
# forced kind, center, extents
const SHOTS := [
	["title_dusk", "res://title.tscn", "title", "",
		0.97, "night_motes", Vector3(0, 1.2, -3.0),
		Vector3(5.0, 1.8, 1.0)],
	["map_dawn_mist", "res://expedition.tscn", "map", "",
		0.07, "mist", Vector3.ZERO, Vector3(2.3, 0.9, 2.3)],
	["map_rain", "res://expedition.tscn", "map", "",
		0.30, "rain", Vector3.ZERO, Vector3(2.3, 1.4, 2.3)],
	["fight_kiln_ember", "res://main.tscn", "fight",
		"kiln", 0.79, "ember", Vector3(-2.5, 1.1, 0),
		Vector3(6.5, 1.5, 5.0)],
	["fight_gale_wind", "res://main.tscn", "fight",
		"gale", 0.30, "wind", Vector3(-2.5, 1.1, 0),
		Vector3(6.5, 1.5, 5.0)],
	["fight_mire_mist", "res://main.tscn", "fight",
		"mire", 0.07, "mist", Vector3(-2.5, 0.7, 0),
		Vector3(6.5, 1.0, 5.0)],
	["farm_dawn_mist", "res://homestead.tscn", "farm", "",
		0.07, "mist", Vector3(0, 0.9, 0),
		Vector3(7.0, 1.0, 6.0)],
	["farm_rain", "res://homestead.tscn", "farm", "",
		0.30, "rain", Vector3(0, 1.6, 0),
		Vector3(7.0, 1.8, 6.0)],
	["farm_dusk_fireflies", "res://homestead.tscn",
		"farm", "", 0.94, "fireflies", Vector3(0, 1.3, 0),
		Vector3(7.0, 1.5, 6.0)],
	["lab_ceremony", "res://fusion_lab.tscn", "lab",
		"kiln", 0.92, "ceremony_motes",
		Vector3(0, 1.4, -0.5), Vector3(3.2, 1.6, 1.6)],
]


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	if args.size() > 0:
		orientation = String(args[0])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	for shot in SHOTS:
		var packed: PackedScene = load(shot[1])
		var scene = packed.instantiate()
		root.add_child(scene)
		root.size = size
		for i in 12:
			await process_frame
		var weather = scene.find_child("WeatherAir",
			true, false)
		if weather == null:
			print("MISSING WeatherAir in ", shot[0])
			quit(1)
			return
		var center: Vector3 = shot[6]
		if String(shot[2]) == "map":
			center = weather.position
		weather.configure(shot[2], shot[3], shot[4], 1,
			20261224, center, shot[7], "full", shot[5])
		for i in 55:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "%s_%s.png" % [shot[0],
			orientation]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(), "x",
			img.get_height(), " spec=",
			weather.spec()["primary"]["kind"], "/",
			weather.spec()["total"])
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
		await process_frame
	print("WEATHER_RENDER_DONE ", orientation)
	quit(0)
