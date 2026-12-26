extends SceneTree
## Battle readability render walk: default start, move,
## target, and gambit states, one orientation per run.
## Usage under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/battleread_render.gd -- portrait before
## Shots land in ../battlebuttons_renders/ beside the tree.
## Mid-fight states stage a deterministic 3v3 at center
## field: your Kiln acting, a stunned Keep foe in net
## window, a poisoned foe, varied HP, poise, and CT.

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battlebuttons_renders/"


func _init() -> void:
	_run()


func _stage(scene) -> void:
	var battle = scene.battle
	var spots := {
		"p_kiln": Vector2i(8, 10), "p_shell": Vector2i(7, 12),
		"p_gale": Vector2i(7, 8), "wild_shell": Vector2i(11, 10),
		"wild_gale": Vector2i(12, 8), "wild_briar": Vector2i(12, 12),
	}
	var cts := {
		"p_kiln": 100.0, "p_shell": 62.0, "p_gale": 84.0,
		"wild_shell": 30.0, "wild_gale": 91.0, "wild_briar": 47.0,
	}
	for id in spots:
		var u: Dictionary = battle.unit(id)
		if u.is_empty():
			continue
		u["pos"] = spots[id]
		u["ct"] = cts[id]
		u["moved_by_hand"] = false
	var kiln: Dictionary = battle.unit("p_kiln")
	kiln["hp"] = int(kiln["max_hp"]) - 9
	var shell: Dictionary = battle.unit("p_shell")
	shell["hp"] = int(shell["max_hp"]) / 2
	var keep: Dictionary = battle.unit("wild_shell")
	keep["keep"] = true
	keep["stun_turns"] = 2
	keep["hp"] = int(keep["max_hp"]) - 14
	keep["poise"] = float(keep["poise_max"])
	var briar: Dictionary = battle.unit("wild_briar")
	briar["statuses"]["poison"] = {"turns": 3, "stacks": 2}
	briar["poise"] = float(briar["poise_max"]) * 0.72
	var gale: Dictionary = battle.unit("wild_gale")
	gale["poise"] = float(gale["poise_max"]) * 0.4
	for id in spots:
		var body = scene._bodies.get(id)
		var u2: Dictionary = battle.unit(id)
		if body != null and not u2.is_empty():
			body.position = scene.hex_to_world(u2["pos"],
				battle.level_at(u2["pos"])) + Vector3(0, 0.03, 0)
	scene._body_moves.clear()
	scene._body_targets.clear()
	scene._last_actor_id = "p_kiln"
	scene._cam_target = Vector3(-0.2, 0, 0.4)
	scene._cam_zoom = 1.12 if root.size.x > root.size.y else 1.35
	scene._apply_camera()
	scene._refresh()


func _shot(scene, path: String) -> void:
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
	var tag := "after"
	if args.size() > 0:
		orientation = String(args[0])
	if args.size() > 1:
		tag = String(args[1])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	var packed: PackedScene = load("res://main.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	scene.paused = true
	await _shot(scene, OUT_DIR + "%s_default_%s.png"
		% [tag, orientation])
	_stage(scene)
	await _shot(scene, OUT_DIR + "%s_move_%s.png"
		% [tag, orientation])
	scene._selected_target = "wild_gale"
	scene._refresh()
	await _shot(scene, OUT_DIR + "%s_target_%s.png"
		% [tag, orientation])
	# Cluster state: net-ready foe selected, every unit
	# adjacent at center, the screenshot that failed.
	scene._selected_target = "wild_shell"
	scene._refresh()
	await _shot(scene, OUT_DIR + "%s_cluster_%s.png"
		% [tag, orientation])
	print("BATTLEBUTTONS_RENDER_DONE ", orientation, " ", tag)
	quit(0)
