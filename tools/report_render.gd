extends SceneTree
## Night report render walk, one host and orientation per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/report_render.gd -- farm_portrait
## Labels: <farm|map>_<portrait|landscape>. The report stands
## open over the live scene, the morning it owns (TODO 3).
## Second arg "long" fills a full roster's worth of lines;
## "tail" also scrolls to the last line before the shot.

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/report_renders/"
const REPORT := "Night report, day 2\n" \
	+ "Ember Pup ate a favorite (ember pepper skewer). Bond +1.\n" \
	+ "Ate plain: Bramble Cub.\n" \
	+ "Nodes paid nothing. Claim the farmstead, sawmill and mine."


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "farm_portrait"
	if args.size() > 0:
		label = String(args[0])
	var size := Vector2i(720, 1280)
	if label.ends_with("landscape"):
		size = Vector2i(1280, 720)
	root.size = size
	var scene_path := "res://homestead.tscn"
	if label.begins_with("map"):
		scene_path = "res://expedition.tscn"
	var packed: PackedScene = load(scene_path)
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 5:
		await process_frame
	if label.begins_with("farm"):
		var gs0 = root.get_node_or_null("GameState")
		if gs0 != null and gs0.homestead != null \
				and scene.farm != gs0.homestead:
			scene.farm = gs0.homestead
			scene._rebuild_world()
			scene._refresh()
	var report := REPORT
	var suffix := ""
	if args.size() > 1 and String(args[1]) in ["long", "tail"]:
		var lines: Array = ["Night report, day 9",
			"Ember Pup ate a favorite (ember pepper skewer). Bond +1."]
		for i in 24:
			lines.append(
				"Creature %d went hungry. Slower until fed." % i)
		lines.append("Nodes paid: 3 wheat, 2 wood.")
		lines.append("The sawmill was raided. Win it back "
			+ "to restart production.")
		lines.append("Wild creatures returned to Thorn Den.")
		lines.append("Bramble Cub woke up and can march again.")
		report = "\n".join(lines)
		suffix = "_" + String(args[1])
	scene._show_report(report)
	for i in 40:
		await process_frame
	if suffix == "_tail":
		var bar: VScrollBar = \
			scene._report_scroll.get_v_scroll_bar()
		scene._report_scroll.scroll_vertical = int(bar.max_value)
		for i in 10:
			await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "report_" + label + suffix + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height(),
		" report=", scene._report_panel.visible,
		" scroll=", scene._report_scroll.scroll_vertical,
		" max=", scene._report_scroll.get_v_scroll_bar().max_value)
	quit(0)
