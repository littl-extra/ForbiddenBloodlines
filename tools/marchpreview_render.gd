extends SceneTree
## March preview render: ask a full day's march east
## (30 road hexes), camera on the road's midpoint.
## The dotted preview must run unbroken from the
## warband to the destination chip, never stopping
## short where the dot pool used to run out.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/marchpreview_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/maplove_renders/"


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
	for i in 5:
		await process_frame
	scene._ask_march(Vector2i(38, 100))
	scene._cam_target = scene.hex_to_world(Vector2i(23, 100))
	scene._cam_zoom = 3.4 if label.begins_with("landscape") \
		else 1.7
	scene._apply_camera()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var dots_on := 0
	for dot in scene._path_dots:
		if dot.visible:
			dots_on += 1
	var dest: Vector3 = scene.hex_to_world(Vector2i(38, 100))
	var last_base: Vector3 = scene._path_dot_bases[
		scene._path_dot_bases.size() - 1]
	print("MARCHPREVIEW ", label, " dots_on=", dots_on,
		" bases=", scene._path_dot_bases.size(),
		" pool=", scene._path_dots.size(),
		" last_on_dest=",
		absf(last_base.x - dest.x) < 0.01
			and absf(last_base.z - dest.z) < 0.01,
		" chip=", scene._popup.visible)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "marchpreview_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
