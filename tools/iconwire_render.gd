extends SceneTree
## Icon wiring render walk: real scenes wearing the
## painted set beyond roster, one orientation per run.
## Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/iconwire_render.gd -- portrait
## Shots land in ../iconwire_renders/ beside the tree.
## Battle order bar, gambit editor chips, lab preview
## sockets, map node and resource icons, farm doors.

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/iconwire_renders/"
const SHOTS := [
	["battle", "res://main.tscn"],
	["gambits", "res://main.tscn"],
	["lab", "res://fusion_lab.tscn"],
	["map", "res://expedition.tscn"],
	["farm", "res://homestead.tscn"],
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
		for i in 20:
			await process_frame
		if String(shot[0]) == "gambits":
			scene._editor.visible = true
			scene._refresh_editor()
			for i in 10:
				await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := OUT_DIR + "%s_%s.png" % [shot[0],
			orientation]
		img.save_png(path)
		print("SHOT ", path, " ", img.get_width(), "x",
			img.get_height())
		root.remove_child(scene)
		scene.queue_free()
		await process_frame
		await process_frame
	print("ICONWIRE_RENDER_DONE ", orientation)
	quit(0)
