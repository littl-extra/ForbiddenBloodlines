extends SceneTree
## Battle strip render walk: actor truth, capture path,
## compact landscape, no log or hint bar. One
## orientation per run under xvfb:
## godot --path . --resolution 1280x720 \
##   -s tools/battlestrip_render.gd -- landscape
## Shots land in ../battlestrip_renders/ beside the tree.
## States: You acting with Net unavailable, creature
## acting with Net ready, creature acting Keep first,
## wild acting with orders dead and named truthfully.

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battlestrip_renders/"


func _init() -> void:
	_run()


func _stage(scene, actor_id: String, keep: bool,
		stunned: bool, selected: String) -> void:
	var battle = scene.battle
	var spots := {
		"p_kiln": Vector2i(8, 10), "p_shell": Vector2i(7, 12),
		"p_gale": Vector2i(7, 8), "wild_shell": Vector2i(11, 10),
		"wild_gale": Vector2i(12, 8), "wild_briar": Vector2i(12, 12),
	}
	var names := {
		"p_kiln": "Ember Pup", "p_shell": "You",
		"p_gale": "Squall Jay", "wild_shell": "Pebble Goat",
		"wild_gale": "Gust Kite", "wild_briar": "Thorn Hare",
	}
	for id in spots:
		var u: Dictionary = battle.unit(id)
		if u.is_empty():
			continue
		u["pos"] = spots[id]
		u["name"] = names[id]
		u["ct"] = 100.0 if id == actor_id else 40.0
		u["keep"] = false
		u["stun_turns"] = 0
		u["moved_by_hand"] = false
		u["player_avatar"] = id == "p_shell"
		if id == "p_shell":
			u["dominant"] = "kiln"
	var prey: Dictionary = battle.unit("wild_shell")
	prey["keep"] = keep
	prey["stun_turns"] = 2 if stunned else 0
	prey["poise"] = float(prey["poise_max"]) \
		if stunned else float(prey["poise_max"]) * 0.4
	scene.auto_mode = false
	scene._selected_target = selected
	scene._rebuild_world()
	scene._last_actor_id = actor_id
	scene._cam_target = Vector3(-0.2, 0, 0.4)
	scene._cam_zoom = 1.12 if root.size.x > root.size.y else 1.35
	scene._apply_camera()
	scene._layout_order_buttons()
	scene._refresh()


func _shot(scene, path: String) -> void:
	for i in range(14):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("STATE card=", scene._card.text.replace("\n", " | "),
		" head=", scene._order_title(scene._head_button).text,
		" tail=", scene._order_title(scene._tail_button).text,
		" net=", scene._order_state(scene._net_button).text,
		" net_disabled=", scene._net_button.disabled,
		" keep=", scene._order_state(scene._keep_button).text,
		" keep_disabled=", scene._keep_button.disabled)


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
	for i in range(5):
		await process_frame
	_stage(scene, "p_shell", false, false, "wild_shell")
	await _shot(scene, OUT_DIR + "avatar_unavailable_%s.png"
		% orientation)
	_stage(scene, "p_kiln", true, true, "wild_shell")
	await _shot(scene, OUT_DIR + "creature_net_ready_%s.png"
		% orientation)
	_stage(scene, "p_kiln", false, true, "")
	await _shot(scene, OUT_DIR + "creature_keep_first_%s.png"
		% orientation)
	_stage(scene, "wild_gale", false, false, "")
	await _shot(scene, OUT_DIR + "wild_actor_%s.png"
		% orientation)
	print("BATTLESTRIP_RENDER_DONE ", orientation)
	quit(0)
