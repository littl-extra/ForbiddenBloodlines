extends SceneTree
## Growth words render (TODO 6): roster card naming level,
## XP and bond, and the victory panel naming earned XP and
## a level up, one orientation per run:
## godot --path . --resolution 720x1280 \
##   -s tools/growthwords_render.gd -- portrait card
##   -s tools/growthwords_render.gd -- portrait victory

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	var mode := "card"
	if args.size() > 0:
		orientation = String(args[0])
	if args.size() > 1:
		mode = String(args[1])
	var size := Vector2i(720, 1280)
	if orientation == "landscape":
		size = Vector2i(1280, 720)
	root.size = size
	await process_frame
	await process_frame
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.new_game()
		# Worst-ish growth words: two-digit threshold, full
		# bond, long state beside them on the card sub line.
		var starter: Dictionary = gs.roster()[0]
		starter["level"] = 9
		starter["xp"] = 850
		starter["bond"] = 3
	if mode == "card":
		var packed: PackedScene = load("res://roster.tscn")
		var scene = packed.instantiate()
		root.add_child(scene)
		root.size = size
		for i in 40:
			await process_frame
		for label in scene.find_children("*", "Label", true, false):
			if String(label.text).contains("Lv "):
				print("CARD sub='", label.text, "' font=",
					label.get_theme_font_size("font_size"),
					" rect=", label.size)
	else:
		var packed: PackedScene = load("res://main.tscn")
		var scene = packed.instantiate()
		root.add_child(scene)
		root.size = size
		scene.paused = true
		for i in 6:
			await process_frame
		scene._gambits_locked_at_start = true
		scene._battle_xp = 40
		scene._battle_level_ups = ["Ember Pup"]
		var netted := false
		for u in scene.battle.units:
			if bool(u.get("wild", false)) and not netted:
				u["captured"] = true
				netted = true
			elif bool(u.get("wild", false)):
				u["ko"] = true
				u["hp"] = 0
		scene._refresh()
		for i in 14:
			await process_frame
		print("VICTORY text=", scene._victory_label.text,
			" lines=", scene._victory_label.get_line_count(),
			" visible=", scene._victory_label.get_visible_line_count(),
			" label_rect=", scene._victory_label.size,
			" panel_rect=", scene._victory_panel.size)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "growthwords_%s_%s.png" % [
		mode, orientation]
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("GROWTHWORDS_RENDER_DONE ", mode, " ", orientation)
	quit(0)
