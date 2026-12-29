extends SceneTree
## Claim-bound render (TODO 8): Thorn Den and Spire
## records wearing claimed, homestead without it.
## The heal clears the den and Spire and restamps
## home, so no den shows through fog and home never
## hides; an earned farmstead claim still stands.
## One label per run under xvfb:
## godot --path . --resolution 720x1280 \
##   -s tools/claimbound_render.gd -- portrait

const MarchChip = preload("res://src/march_chip.gd")
const MapStructures = preload("res://src/map_structures.gd")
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
	var packed: PackedScene = load("res://expedition.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	root.size = size
	for i in 10:
		await process_frame
	var gs = root.get_node_or_null("GameState")
	gs.new_game(59)
	scene.world = gs.expedition
	var den: Dictionary = gs.expedition.node_by_id(
		"den_briar")
	den["claimed"] = true
	var spire: Dictionary = gs.expedition.node_by_id(
		"spire")
	spire["claimed"] = true
	var home: Dictionary = gs.expedition.node_by_id(
		"homestead")
	home["claimed"] = false
	var farm: Dictionary = gs.expedition.node_by_id(
		"farmstead")
	farm["claimed"] = true
	gs.expedition.warband_pos = Vector2i(13, 100)
	gs.expedition.reveal(Vector2i(13, 100), 6)
	scene._rebuild()
	scene._cam_target = scene.hex_to_world(Vector2i(13, 100))
	scene._apply_camera()
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var chip := MarchChip.spec({
		"node": den, "explored": true,
		"cost": 0, "move_left": 30, "preview": ""})
	print("CLAIMBOUND ", label,
		" den_claimed=", den.get("claimed", -1),
		" spire_claimed=", spire.get("claimed", -1),
		" home_claimed=", home.get("claimed", -1),
		" farm_claimed=", farm.get("claimed", -1),
		" den_through_fog=",
		MapStructures.structure_shown(den, false),
		" chip=", chip["state"],
		" preview=", gs.expedition.node_preview(
			Vector2i(13, 100)))
	DirAccess.remove_absolute(gs.SAVE_PATH)
	gs.empire_live = false
	var img := root.get_texture().get_image()
	var path := OUT_DIR + "claimbound_" + label + ".png"
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x",
		img.get_height())
	quit(0)
