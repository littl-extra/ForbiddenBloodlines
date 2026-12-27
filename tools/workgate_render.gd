extends SceneTree
## Worker earn gate render (TODO 6): roster toggle locked
## before first capture, live after it, one orientation
## per run: godot --path . --resolution 720x1280 \
##   -s tools/workgate_render.gd -- portrait locked

const OUT_DIR := "/home/hatch/workspace/" \
	+ "forbidden-bloodlines-art/battleread_renders/"
const Creatures = preload("res://src/creatures.gd")


func _init() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var orientation := "portrait"
	var mode := "locked"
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
		if mode == "unlocked":
			gs.roster().append(Creatures.starter(
				"shell", Vector2i(1, 3), "cap_shell"))
	var packed: PackedScene = load("res://roster.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 40:
		await process_frame
	print("TOGGLE text=", scene._toggle.text,
		" disabled=", scene._toggle.disabled,
		" workers_unlocked=", gs.workers_unlocked(),
		" assignment=", gs.roster()[0].get("assignment", "squad"))
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "workgate_%s_%s.png" % [
		mode, orientation]
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	print("WORKGATE_RENDER_DONE ", mode, " ", orientation)
	quit(0)
