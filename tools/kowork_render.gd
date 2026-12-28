extends SceneTree
## KO work render (TODO 8): Put creatures to work keeps
## one awake marching; a KO squad creature is not the
## one kept back. See test_homestead pin.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/kowork_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "portrait"
	if args.size() > 0:
		label = String(args[0])
	var size := Vector2i(720, 1280)
	if label.begins_with("landscape"):
		size = Vector2i(1280, 720)
	root.size = size
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 5:
		await process_frame
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.new_game(7)
		scene.farm = gs.homestead
		var second: Dictionary = gs.roster()[0].duplicate(true)
		second["id"] = "work_second"
		second["ko_days"] = 1
		gs.roster().append(second)
		scene._assign_demo_workers()
		print("KOWORK ", label, " marching=",
			gs.expedition.marching_squad().size(),
			" workers=", gs.homestead.workers.size(),
			" message=", scene._message)
		DirAccess.remove_absolute(gs.SAVE_PATH)
		gs.empire_live = false
	scene._rebuild_world()
	scene._menu_panel.visible = true
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "kowork_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
