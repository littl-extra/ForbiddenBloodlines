extends SceneTree
## Job-rank render (TODO 8): a Briar naming tier 99
## works at the earned cap, rank 4, tilling its round.
## One label per run:
## xvfb-run godot --path . --resolution 720x1280 \
##   -s tools/jobrank_render.gd -- portrait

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
	if gs != null and gs.homestead != null \
			and scene.farm != gs.homestead:
		scene.farm = gs.homestead
	var farm = scene.farm
	farm.inventory["wood"] = 24
	for i in range(4, 16):
		farm.clear_plot(i)
	var named := {"id": "r_named", "name": "Thorn Hare",
		"dominant": "briar", "second": "", "tier": 99}
	farm.assign_worker(named)
	farm.advance(60.0)
	scene._rebuild_world()
	scene._refresh()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var worked := 0
	for plot in farm.plots:
		if plot["state"] == "growing":
			worked += 1
	print("JOBRANK ", label,
		" rank=", farm.job_rank(named, "farm"),
		" growing=", worked,
		" workers=", farm.workers.size())
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "jobrank_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
