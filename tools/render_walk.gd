extends SceneTree
## Eyes-on render walk: title, battle, lab, farm at one
## orientation per run. Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/render_walk.gd -- portrait
## godot --path . --resolution 1280x720 \
##   -s tools/render_walk.gd -- landscape
## Shots land in ../integration_renders/ beside the tree.

const SCENES := {
	"title": "res://title.tscn",
	"battle": "res://main.tscn",
	"lab": "res://fusion_lab.tscn",
	"farm": "res://homestead.tscn",
}
const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/integration_renders/"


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
	for scene_name in SCENES:
		var packed: PackedScene = load(SCENES[scene_name])
		var scene = packed.instantiate()
		root.add_child(scene)
		root.size = size
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "%s_%s.png" % [scene_name, orientation]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
		await process_frame
	print("RENDER_WALK_DONE ", orientation)
	quit(0)
