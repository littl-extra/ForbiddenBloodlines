extends SceneTree
## Part picker render (TODO 7): lab sockets as tappable
## doors, one orientation per run:
## godot --path . --resolution 720x1280 \
##   -s tools/partpicker_render.gd -- portrait
##   -s tools/partpicker_render.gd -- landscape refused

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	var mode := "legal"
	if args.size() > 0:
		orientation = String(args[0])
	if args.size() > 1:
		mode = String(args[1])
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
	print("PARENTS ", scene._parents[0]["name"], " ",
		scene._parents[0].get("parts", {}), " / ",
		scene._parents[1]["name"], " ",
		scene._parents[1].get("parts", {}))
	print("RESULT ok=", scene._result.get("ok"),
		" errors=", scene._result.get("errors", []))
	if mode == "refused":
		for slot in ["head", "hide"]:
			var door: Button = scene.find_child(
				"Socket_" + slot, true, false) as Button
			if door != null:
				door.pressed.emit()
			for i in 10:
				await process_frame
		print("REFUSED ok=", scene._result.get("ok"),
			" errors=", scene._result.get("errors", []),
			" chosen=", scene._chosen_parts)
	for slot in ["head", "limbs", "hide", "tail"]:
		var door: Button = scene.find_child(
			"Socket_" + slot, true, false) as Button
		if door != null:
			print("SOCKET ", slot, " text='", door.text,
				"' rect=", door.get_global_rect())
	print("STATUS lines=", scene._status.get_line_count(),
		" visible=", scene._status.get_visible_line_count(),
		" rect=", scene._status.size)
	print("STATUS text=", scene._status.text)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "partpicker_%s_%s.png" % [
		mode, orientation]
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("PARTPICKER_RENDER_DONE ", mode, " ", orientation)
	quit(0)
