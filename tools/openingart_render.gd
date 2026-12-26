extends SceneTree
## Opening and takeover render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/openingart_render.gd -- portrait_opening
## Labels: <portrait|landscape>_<default|opening|
## objective|farmstead_before|farmstead_after|reward|
## prep>. Default and opening are the fresh day-one
## frame as built. Objective taps the Thorn Den guide
## hex so the march chip read shows. Farmstead states
## reveal the road corridor a player earns by then;
## before is wild held, after is claimed dressing,
## reward adds the seal panel over the claimed yard.
## Prep shows manual and gear faces labeled art prep
## only, never as a grant.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/openingart_renders/"
const OpeningArt = preload("res://src/opening_art.gd")


func _init() -> void:
	_run()


func _farmstead_setup(scene, claimed: bool) -> void:
	var world = scene.world
	for x in range(8, 34, 3):
		world.reveal(Vector2i(x, 100), 3)
	world.reveal(Vector2i(30, 100), 3)
	# First capture done, so the objective stage is
	# claim farmstead, the state this frame lives in.
	if world.roster.size() <= 1:
		var joined: Dictionary = world.roster[0].duplicate(true)
		joined["id"] = "render_thorn_hare"
		joined["name"] = "Thorn Hare"
		joined["dominant"] = "briar"
		world.roster.append(joined)
	world.warband_pos = Vector2i(27, 100)
	world.node_by_id("farmstead")["claimed"] = claimed
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(30, 100))
	var view: Vector2 = scene.get_viewport().get_visible_rect().size
	scene._cam_zoom = 1.0 if view.x > view.y else 1.25
	scene._apply_camera()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait_opening"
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
	var world = scene.world
	# Bind GameState to the scene world, as a real
	# scene change does, so objective and compass read
	# the same empire the camera frames.
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.expedition = world
		gs.inventory = world.inventory
		scene._rebuild()
		scene._refresh_ui()
	if label.contains("objective"):
		scene._ask_march(Vector2i(13, 100))
	elif label.contains("farmstead_before"):
		_farmstead_setup(scene, false)
	elif label.contains("farmstead_after"):
		_farmstead_setup(scene, true)
	elif label.contains("reward"):
		_farmstead_setup(scene, true)
		scene.show_takeover("farmstead",
			{"raw_meat": 1}, ["Thorn Hare"])
	elif label.contains("prep"):
		_farmstead_setup(scene, true)
		var strip := OpeningArt.build_prep_strip()
		strip.anchor_left = 0.5
		strip.anchor_top = 0.5
		strip.anchor_right = 0.5
		strip.anchor_bottom = 0.5
		strip.offset_left = -310
		strip.offset_top = -105
		strip.offset_right = 310
		strip.offset_bottom = 105
		scene._ui_layer.add_child(strip)
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	print("STATE ", label, " zoom=", scene._cam_zoom,
		" target=", scene._cam_target,
		" explored=", world.explored.size(),
		" objective=", scene._objective.text)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "openingart_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
