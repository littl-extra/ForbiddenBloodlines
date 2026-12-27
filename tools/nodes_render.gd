extends SceneTree
## Nodes readable render: one explored node kind per
## shot at default map zoom, warband two hexes west so
## the landmark, defender, label, and icon read as a
## player meets them. Cache finds its nearest cell.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/nodes_render.gd -- portrait_den
## State shots: portrait_den_empty, landscape_spire_sealed.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/maplove_renders/"
const TARGETS := {
	"den": Vector2i(13, 100),
	"farmstead": Vector2i(30, 100),
	"sawmill": Vector2i(60, 118),
	"mine": Vector2i(85, 95),
	"stronghold": Vector2i(145, 50),
	"spire": Vector2i(188, 100),
}


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_den"
	if args.size() > 0:
		label = String(args[0])
	var parts := label.split("_", false)
	var kind := parts[1]
	var state := parts[2] if parts.size() > 2 else ""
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
	var world = scene.world
	var target: Vector2i = TARGETS.get(kind, Vector2i(13, 100))
	if kind == "cache":
		# Nearest cache cell east of home, core truth.
		for x in range(16, 60):
			for y in range(88, 113):
				if String(world.cache_at(Vector2i(x, y))) != "":
					target = Vector2i(x, y)
					break
			if target.x != 13:
				break
	if state == "empty":
		world.node_at(target)["respawn_days"] = 2
	world.reveal(target, 4)
	world.warband_pos = target + Vector2i(-2, 0)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(target)
	scene._cam_zoom = 1.15
	scene._apply_camera()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var shown := []
	for child in scene._dynamic.get_children():
		var child_name := String(child.name)
		if child_name.begins_with("Structure_") \
				or child_name.begins_with("NodeIcon_") \
				or child_name.begins_with("NodeState_"):
			if child_name.begins_with("NodeState_"):
				child_name += "=" + String(child.text)
			shown.append(child_name)
	print("NODES ", label, " target=", target,
		" shown=", shown)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "nodes_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
