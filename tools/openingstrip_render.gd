extends SceneTree
## Opening strip render walk, one shot per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/openingstrip_render.gd -- portrait_opening
## Labels: <portrait|landscape>_<opening|objective|
## farmstead_before|farmstead_after|reward>.
## Opening is the fresh day-one frame. Objective taps
## the Thorn Den guide hex so the march chip read shows.
## Farmstead states reveal the earned road corridor;
## reward adds the claimed seal panel.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/openingstrip_renders/"


func _init() -> void:
	_run()


func _farmstead_setup(scene, claimed: bool) -> void:
	var world = scene.world
	for x in range(8, 34, 3):
		world.reveal(Vector2i(x, 100), 3)
	world.reveal(Vector2i(30, 100), 3)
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
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	var headline: Label = scene._objective_card \
		.get_node_or_null("ObjectiveHeadline")
	var distance: Label = scene._objective_card \
		.get_node_or_null("ObjectiveDistance")
	print("STATE ", label,
		" headline=", headline.text if headline else "",
		" distance=", distance.text if distance else "",
		" status=", scene._status.text,
		" chip=", scene._popup_label.text,
		" chip_state=", scene._chip_state.text,
		" compass=", scene._objective_arrow.visible)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "openingstrip_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
