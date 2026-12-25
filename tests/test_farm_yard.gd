extends SceneTree
## Farm yard rebuild law: ground fills the frame, no
## island, no dead green extension, no light green
## lines, purposeful zones, one clean bottom bar.
## Pins src/farm_yard.gd pure table and specs.

const FarmYard = preload("res://src/farm_yard.gd")
const FarmDressing = preload("res://src/farm_dressing.gd")
const Palette = preload("res://src/palette.gd")

var passes := 0
var fails := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
		print("PASS ", label)
	else:
		fails += 1
		print("FAIL ", label)


func _init() -> void:
	_run()


func _run() -> void:
	var pieces: Array = FarmYard.pieces()
	var rects: Array = FarmDressing.plot_rects()
	check("yard table is not empty", pieces.size() > 40)
	check("ground outruns yard more than twice",
		FarmYard.GROUND_SIZE.x > FarmYard.YARD_HALF.x * 4.0
		and FarmYard.GROUND_SIZE.y > FarmYard.YARD_HALF.y * 4.0)
	var names := {}
	var all_purpose := true
	var touches_plot := false
	var border_lines := false
	var textured_ground := 0
	for piece in pieces:
		var name := String(piece["name"])
		names[name] = true
		if String(piece["purpose"]).length() < 12:
			all_purpose = false
		if name.contains("border") or name.contains("mow"):
			border_lines = true
		if name in ["outer_meadow", "yard_grass",
				"field_bed", "main_path"] \
				and String(piece["tex"]) != "":
			textured_ground += 1
		if name in FarmYard.GROUND_NAMES:
			continue
		var pos: Vector3 = piece["pos"]
		var size: Vector3 = piece["size"]
		var foot := Rect2(pos.x - size.x * 0.5,
			pos.z - size.z * 0.5, size.x, size.z)
		for rect in rects:
			if foot.intersects(rect):
				touches_plot = true
	check("every yard piece states its purpose", all_purpose)
	check("nothing sits on any plot", not touches_plot)
	check("no border or mow line pieces", not border_lines)
	check("ground and path wear painted texture",
		textured_ground == 4)
	for needed in ["outer_meadow", "yard_grass", "field_bed",
			"main_path", "cross_path", "house_terrace",
			"station_apron", "coop_run_dirt", "pond_bank",
			"meadow_rest_pad", "fence_rail", "gate_post",
			"gate_lintel", "north_hedge", "distant_tree",
			"tree_canopy", "house_roof_ridge", "coop_stilt",
			"mill_roof", "oven_brick_band", "locked_tuft"]:
		check("yard has " + needed, names.has(needed))
	# Camera snap: both orientations framed, portrait
	# farther than landscape, pinch range sane.
	var portrait: Dictionary = FarmYard.camera_spec(false)
	var landscape: Dictionary = FarmYard.camera_spec(true)
	check("portrait snap farther than landscape",
		float(portrait["zoom"]) > float(landscape["zoom"]))
	check("camera offset looks down at yard",
		FarmYard.CAM_OFFSET.y > FarmYard.CAM_OFFSET.x)
	check("pinch range brackets the snap",
		FarmYard.ZOOM_MIN < 1.0 and FarmYard.ZOOM_MAX > 1.0)
	check("pan clamp stays in the yard",
		FarmYard.PAN_CLAMP.x <= FarmYard.YARD_HALF.x * 3.0)
	# UI standard: one bar, one button height, icons
	# beside words, menu rows one height.
	check("bottom bar holds one button row",
		FarmYard.UI["bar_height"]
		> FarmYard.UI["button_height"])
	check("menu rows shorter than bar buttons",
		FarmYard.UI["menu_row_height"]
		< FarmYard.UI["button_height"])
	check("icons fit inside buttons",
		FarmYard.UI["icon_size"]
		< FarmYard.UI["button_height"])
	# Locked grass dry and palest, never neon.
	check("locked grass dry not neon",
		Palette.LOCKED_GRASS.g < 0.65
		and Palette.LOCKED_GRASS.r > 0.45)
	# Build wears the table: one node per piece.
	var parent := Node3D.new()
	root.add_child(parent)
	FarmYard.build(parent)
	check("build adds one node per piece",
		parent.get_child_count() == pieces.size())
	# Scene wiring: homestead builds the yard and the
	# one bar, no skirt, no floating hint label.
	var source := FileAccess.get_file_as_string(
		"res://homestead.gd")
	check("homestead builds farm yard",
		source.contains("FarmYard.build(_world)"))
	check("no stage skirt on farm",
		not source.contains("StageEdges.dress"))
	check("no floating hint label",
		not source.contains("hint.text"))
	print("RESULT farm_yard %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
