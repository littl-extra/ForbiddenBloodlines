extends SceneTree
## Second/trait choice render (TODO 7): lab choice doors,
## one orientation per run:
## godot --path . --resolution 720x1280 \
##   -s tools/choicepicker_render.gd -- portrait
##   -s tools/choicepicker_render.gd -- landscape

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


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
	await process_frame
	await process_frame
	var packed: PackedScene = load("res://fusion_lab.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	# Parent A carries a second bloodline, so the Second
	# door has a real choice; tap both doors once.
	scene._parents[0]["second"] = "gale"
	scene._rebuild()
	for i in 10:
		await process_frame
	for door_name in ["Choice_second", "Choice_trait"]:
		var door: Button = scene.find_child(
			door_name, true, false) as Button
		if door != null:
			door.pressed.emit()
		for i in 10:
			await process_frame
	print("RESULT ok=", scene._result.get("ok"),
		" second=", scene._result.get("child", {}).get("second"),
		" trait='", scene._result.get("child", {}).get("trait"), "'")
	for door_name in ["Choice_second", "Choice_trait"]:
		var door: Button = scene.find_child(
			door_name, true, false) as Button
		if door != null:
			print("DOOR ", door_name, " text='", door.text,
				"' rect=", door.get_global_rect())
	print("STATUS lines=", scene._status.get_line_count(),
		" visible=", scene._status.get_visible_line_count(),
		" rect=", scene._status.size)
	print("STATUS text=", scene._status.text)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "choicepicker_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
	print("CHOICEPICKER_RENDER_DONE ", orientation)
	quit(0)
