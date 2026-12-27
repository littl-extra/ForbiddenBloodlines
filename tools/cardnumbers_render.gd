extends SceneTree
## Card-numbers render: target card with dominant,
## matchup word and shield note, plus Head why,
## on the real battle screen, one orientation per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/cardnumbers_render.gd -- portrait
## Prints label metrics so a clipped second line is
## measured, not guessed.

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
	actor["dominant"] = "kiln"
	actor["parts"] = {"head": "ember_lob",
		"limbs": "blast_hop", "hide": "char_skin",
		"tail": "smoke_veil"}
	var prey: Dictionary = {}
	for u in battle.units:
		if bool(u.get("wild", false)) and prey.is_empty():
			prey = u
	prey["pos"] = actor["pos"] + Vector2i(1, 0)
	prey["dominant"] = "briar"
	prey["shield"] = 5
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
	var path := OUT_DIR + "cardnumbers_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	for label in [scene._target_label, scene._why_head]:
		var font: Font = label.get_theme_font("font")
		var fsize: int = label.get_theme_font_size("font_size")
		print("CARD text=", label.text,
			" size=", label.size,
			" pos=", label.position,
			" lines=", label.get_line_count(),
			" visible=", label.get_visible_line_count(),
			" font_h=", font.get_height(fsize),
			" line_spacing=",
			label.get_theme_constant("line_spacing"),
			" autowrap=", label.autowrap_mode,
			" clip=", label.clip_text,
			" valign=", label.vertical_alignment,
			" overrun=", label.text_overrun_behavior)
	print("CARDNUMBERS_RENDER_DONE ", orientation)
	quit(0)
