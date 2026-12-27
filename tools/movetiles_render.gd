extends SceneTree
## Move tiles gate render: your actor unmoved (blue
## tiles show, positive control) and after the hand
## move (tiles gone, buttons still live), one
## orientation per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/movetiles_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


func _init() -> void:
	_run()


func _shot(path: String) -> void:
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	if args.size() > 0:
		orientation = String(args[0])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	var packed: PackedScene = load("res://main.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	scene.paused = true
	for i in 6:
		await process_frame
	var battle = scene.battle
	# Stage one known actor: first player unit at full
	# CT, everyone else empty, so next_actor cannot
	# crown a different unit between the two shots.
	var actor: Dictionary = {}
	for u in battle.units:
		u["ct"] = 0.0
		u["moved_by_hand"] = false
		if actor.is_empty() and u["team"] == "player":
			actor = u
	actor["ct"] = 100.0
	var actor_id: String = String(actor["id"])
	actor["moved_by_hand"] = false
	scene._refresh()
	await _shot(OUT_DIR + "movetiles_unmoved_%s.png"
		% orientation)
	actor["moved_by_hand"] = true
	scene._refresh()
	await _shot(OUT_DIR + "movetiles_moved_%s.png"
		% orientation)
	print("MOVETILES_RENDER_DONE ", orientation,
		" actor=", actor_id, " team=", actor["team"])
	quit(0)
