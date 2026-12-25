extends SceneTree
## Farm exterior boundary render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/farmcam_render.gd -- portrait_default
## Labels: <portrait|landscape>_<default|zoomin|
## zoomout|pan_nw|pan_ne|pan_sw|pan_se|pond>.
## Prints projected screen points for pond, house,
## plots, avatar so visibility is measured, not vibes.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/farmoutside_renders/"
const FarmYard = preload("res://src/farm_yard.gd")


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_default"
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
	var wide := label.begins_with("landscape")
	scene._cam_wide = wide
	scene._cam_target = FarmYard.camera_spec(wide)["target"]
	scene._cam_zoom = 1.0
	if label.contains("zoomin"):
		scene._cam_zoom = FarmYard.ZOOM_MIN
	elif label.contains("zoomout"):
		scene._cam_zoom = FarmYard.ZOOM_MAX
	elif label.contains("pan_") or label.contains("pond"):
		scene._cam_zoom = 0.55
		var b := FarmYard.pan_bounds(scene._cam_zoom)
		if label.contains("pan_nw"):
			scene._cam_target = Vector3(-b.x, 0, -b.y)
		elif label.contains("pan_ne"):
			scene._cam_target = Vector3(b.x, 0, -b.y)
		elif label.contains("pan_sw"):
			scene._cam_target = Vector3(-b.x, 0, b.y)
		elif label.contains("pan_se"):
			scene._cam_target = Vector3(b.x, 0, b.y)
		elif label.contains("pond"):
			scene._cam_target = Vector3(
				FarmYard.POND_CENTER.x - 1.5, 0,
				FarmYard.POND_CENTER.y - 1.5)
	scene._apply_camera()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var cam: Camera3D = scene._camera
	for zone in ["house", "plots", "stations", "coop",
			"pond", "gate", "expansion", "rest_meadow"]:
		var c: Vector2 = FarmYard.ZONES[zone]
		var world := Vector3(c.x, 0, c.y) \
			* FarmYard.WORLD_SCALE
		var at := cam.unproject_position(world)
		print("POINT ", label, " ", zone, " ",
			int(at.x), ",", int(at.y),
			" behind=", cam.is_position_behind(world))
	var avatar_at := cam.unproject_position(
		scene._avatar.position + Vector3(0, 2.4, 0))
	print("POINT ", label, " avatar ", int(avatar_at.x),
		",", int(avatar_at.y))
	print("CAM ", label, " zoom=", scene._cam_zoom,
		" target=", scene._cam_target,
		" pos=", cam.position, " fov=", cam.fov)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "farm_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
