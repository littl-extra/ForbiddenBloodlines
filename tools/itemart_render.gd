extends SceneTree
## Item art render walk: farm sow/kitchen/eggs faces,
## map craft-net gear, lab meal, battle gambit manual.
const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/itemart_renders/"
const SHOTS := [
	["farm", "res://homestead.tscn"],
	["map", "res://expedition.tscn"],
	["lab", "res://fusion_lab.tscn"],
	["battle", "res://main.tscn"],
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
		var scene = load(shot[1]).instantiate()
		root.add_child(scene)
		root.size = size
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "%s_%s.png" % [shot[0], orientation]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
		await process_frame
	print("ITEMART_RENDER_DONE ", orientation)
	quit(0)
