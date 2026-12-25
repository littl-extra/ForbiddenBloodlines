extends SceneTree
## Roster centered-page render walk: all six starters
## landscape, one portrait proof that portrait is pinned.
## Usage under xvfb:
## godot --path . --resolution 1280x720 \
##   -s tools/roster_center_render.gd -- landscape
## godot --path . --resolution 720x1280 \
##   -s tools/roster_center_render.gd -- portrait

const OUT_DIR := "/home/hatch/workspace/forbidden-bloodlines-art/roster_renders/"
const Creatures = preload("res://src/creatures.gd")


func _init() -> void:
	_run()


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := OUT_DIR + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())


func _wait(frames: int) -> void:
	for i in range(frames):
		await process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var label := "landscape"
	if args.size() > 0:
		label = String(args[0])
	var size := Vector2i(1280, 720)
	if label == "portrait":
		size = Vector2i(720, 1280)
	root.size = size
	await _wait(3)
	var gs = root.get_node_or_null("GameState")
	if gs != null:
		gs.new_game()
		var starters: Array = []
		for blood in ["kiln", "briar", "shell", "fang",
				"gale", "mire"]:
			starters.append(Creatures.starter(blood,
				Vector2i.ZERO, "card_" + blood))
		gs.expedition.roster = starters
	var packed: PackedScene = load("res://roster.tscn")
	var roster = packed.instantiate()
	root.add_child(roster)
	root.size = size
	await _wait(30)
	for i in range(6):
		roster._index = i
		roster._refresh()
		roster._portrait_root.rotation.y = -0.6
		await _wait(4)
		roster._portrait_root.rotation.y = -0.6
		await _shot(label + "_card_"
			+ String(gs.expedition.roster[i]["dominant"]))
	quit(0)
