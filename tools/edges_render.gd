extends SceneTree
## Stage edges render walk: six scenes, one orientation
## and one prefix per run. Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/edges_render.gd -- portrait before
## Shots land in ../edges_renders/ beside the tree.

const SCENES := {
	"title": "res://title.tscn",
	"map": "res://expedition.tscn",
	"fight": "res://main.tscn",
	"farm": "res://homestead.tscn",
	"lab": "res://fusion_lab.tscn",
	"roster": "res://roster.tscn",
}
const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/edges_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	var prefix := "before"
	if args.size() > 0:
		orientation = String(args[0])
	if args.size() > 1:
		prefix = String(args[1])
	var only := ""
	if args.size() > 2:
		only = String(args[2])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	for scene_name in SCENES:
		if only != "" and scene_name != only:
			continue
		var packed: PackedScene = load(SCENES[scene_name])
		var scene = packed.instantiate()
		root.add_child(scene)
		root.size = size
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "%s_%s_%s.png" % [
			prefix, scene_name, orientation]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(),
			"x", img.get_height())
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
		await process_frame
	print("EDGES_RENDER_DONE ", prefix, " ", orientation)
	quit(0)
