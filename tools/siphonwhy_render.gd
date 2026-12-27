extends SceneTree
## Siphon why render: a Mire actor's Tail card reads
## drain plus poise in plain words, Net still says
## stun first, one orientation per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/siphonwhy_render.gd -- portrait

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
	var packed: PackedScene = load("res://main.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	scene.paused = true
	for i in range(6):
		await process_frame
	var battle = scene.battle
	var actor: Dictionary = {}
	for u in battle.units:
		u["ct"] = 0.0
		u["moved_by_hand"] = false
		u["stun_turns"] = 0
		if actor.is_empty() and u["team"] == "player" \
				and not bool(u.get("player_avatar", false)):
			actor = u
	actor["ct"] = 100.0
	actor["dominant"] = "mire"
	actor["parts"] = {"head": "bile_spit", "limbs": "slither",
		"hide": "ooze", "tail": "siphon"}
	var prey: Dictionary = {}
	for u in battle.units:
		if bool(u.get("wild", false)) and prey.is_empty():
			prey = u
	prey["pos"] = actor["pos"] + Vector2i(2, 0)
	prey["poise"] = float(prey["poise_max"]) - 1.0
	battle.apply_status(prey, "poison", 3, String(actor["id"]))
	scene.auto_mode = false
	scene._selected_target = String(prey["id"])
	scene._rebuild_world()
	scene._last_actor_id = String(actor["id"])
	scene._layout_order_buttons()
	scene._refresh()
	for i in range(14):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "siphonwhy_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("STATE head=", scene._order_title(scene._head_button).text,
		" why_head=", scene._why_head.text,
		" tail=", scene._order_title(scene._tail_button).text,
		" why_tail=", scene._why_tail.text,
		" net=", scene._order_state(scene._net_button).text)
	print("SIPHONWHY_RENDER_DONE ", orientation)
	quit(0)
