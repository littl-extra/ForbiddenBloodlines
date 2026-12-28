extends SceneTree
## Forbidden Core gate render (TODO 7): kiln leads, the
## fang parent already carries Blood Furnace, so preview
## names FORBIDDEN and waives the Core. One orientation
## per run:
## godot --path . --resolution 720x1280 \
##   -s tools/coregate_render.gd -- portrait
##   -s tools/coregate_render.gd -- landscape

const Creatures = preload("res://src/creatures.gd")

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
	var kiln = Creatures.starter("kiln", Vector2i.ZERO, "core_kiln")
	kiln["tier"] = 2
	kiln["second"] = "briar"
	kiln["bond"] = 3
	var fang = Creatures.starter("fang", Vector2i.ZERO, "core_fang")
	fang["tier"] = 2
	fang["second"] = "kiln"
	fang["bond"] = 3
	scene._parents = [kiln, fang]
	scene._meal = "ember_pepper_skewer"
	scene._chosen_parts = {}
	scene._chosen_second = "fang"
	scene._second_picked = true
	scene._chosen_trait = ""
	scene._trait_picked = false
	scene._rebuild()
	for i in 10:
		await process_frame
	print("RESULT ok=", scene._result.get("ok"),
		" signature=", scene._result.get("child", {}).get("signature"),
		" costs=", scene._result.get("costs"))
	print("STATUS lines=", scene._status.get_line_count(),
		" visible=", scene._status.get_visible_line_count(),
		" rect=", scene._status.size)
	print("STATUS text=", scene._status.text)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "coregate_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
	print("COREGATE_RENDER_DONE ", orientation)
	quit(0)
