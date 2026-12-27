extends SceneTree
## Night report render walk, one host and orientation per run.
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/report_render.gd -- farm_portrait
## Labels: <farm|map>_<portrait|landscape>. The report stands
## open over the live scene, the morning it owns (TODO 3).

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
	scene._show_report(REPORT)
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "report_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height(),
		" report=", scene._report_panel.visible)
	quit(0)
