extends SceneTree
## Lineage words render (TODO 7): fused child card
## naming its codex parents in the third bottom line,
## signature and gambit lines whole beside it, one
## orientation per run: godot --path . \
##   --resolution 720x1280 \
##   -s tools/lineagewords_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")
const Fusion = preload("res://src/fusion.gd")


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
	await process_frame
	await process_frame
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.new_game()
		# Real fuse: parents retire to the codex, the
		# child joins the roster the card walks.
		var kiln = Creatures.starter(
			"kiln", Vector2i.ZERO, "render_kiln")
		var shell = Creatures.starter(
			"shell", Vector2i.ZERO, "render_shell")
		kiln["bond"] = 3
		shell["bond"] = 3
		shell["second"] = "gale"
		var preview := Fusion.preview(kiln, shell, {
			"meal": "ember_pepper_skewer",
			"roster_size": 4,
			"inventory": {"ember_pepper_skewer": 1},
			"second": "gale"})
		print("PREVIEW ok=", preview.get("ok"),
			" pattern=",
			preview.get("child", {}).get(
				"look", {}).get("pattern"))
		var done := Fusion.confirm(
			[kiln, shell, {"id": "spare_a"},
				{"id": "spare_b"}],
			{"ember_pepper_skewer": 1}, preview)
		gs.codex.append_array(done["codex"])
		gs.roster().append(done["child"])
	var packed: PackedScene = load("res://roster.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	scene._index = gs.roster().size() - 1
	scene._refresh()
	for i in 20:
		await process_frame
	for label in scene._labels:
		if label is Label and (label.text.contains("Parents:")
				or label.text.contains("Trait:")
				or label.text.contains("Gambits:")):
			print("LINE '", label.text, "' font=",
				label.get_theme_font_size("font_size"),
				" rect=", label.size,
				" measured=", ThemeDB.fallback_font
				.get_string_size(label.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1,
					label.get_theme_font_size(
						"font_size")).x)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "lineagewords_%s.png" % orientation
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("LINEAGEWORDS_RENDER_DONE ", orientation)
	quit(0)
