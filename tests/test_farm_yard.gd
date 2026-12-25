extends SceneTree
## Farm true rebuild law (Micheal correction): farm
## fills frame, no outer meadow, no yard rectangle,
## no dead green quadrants, zone ground tiles fence
## to fence, purposeful zones, one clean bottom bar.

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
	# Backdrop ground carries forest edge and arrival
	# path to the plate; it is dressed place, bounded,
	# never an endless dead green field.
	check("backdrop ground bounded past fence",
		FarmYard.GROUND_SIZE.x
		> FarmYard.YARD_HALF.x * 2.0
		and FarmYard.GROUND_SIZE.x
		< FarmYard.YARD_HALF.x * 2.0 + 12.0
		and FarmYard.GROUND_SIZE.y
		< FarmYard.YARD_HALF.y * 2.0 + 13.0)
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
		if name in ["house_yard", "rest_meadow",
				"field_bed", "expansion_field",
				"station_apron", "coop_run_dirt",
				"main_path"] \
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
	check("every zone ground wears painted texture",
		textured_ground == 7)
	check("no outer meadow plaster", not names.has("outer_meadow"))
	check("no yard grass rectangle", not names.has("yard_grass"))
	# Zone pads tile the yard: summed pad area covers
	# the fence rectangle, so no plain quadrant shows.
	var zone_area := 0.0
	for piece in pieces:
		if String(piece["name"]) in ["house_yard",
				"rest_meadow", "field_bed",
				"expansion_field", "station_apron",
				"coop_run_dirt", "main_path"]:
			var sz: Vector3 = piece["size"]
			zone_area += sz.x * sz.z
	check("zone ground tiles fence to fence",
		zone_area >= FarmYard.YARD_HALF.x * 2.0
		* FarmYard.YARD_HALF.y * 2.0)
	for needed in ["ground_strip", "house_yard",
			"rest_meadow", "field_bed", "expansion_field",
			"main_path", "cross_path", "house_terrace",
			"station_apron", "coop_run_dirt", "pond_bank",
			"silo_body", "workbench_top", "feeding_bowl",
			"fence_rail", "gate_post",
			"gate_lintel", "north_hedge", "distant_tree",
			"tree_canopy", "house_roof_ridge", "coop_stilt",
			"mill_roof", "oven_brick_band", "locked_tuft",
			"arrival_path", "south_tuft", "side_tree",
			"north_tree"]:
		check("yard has " + needed, names.has(needed))
	# Camera mechanism (Micheal, 2026-12-25: shallow
	# floating, cannot zoom, not locked, background
	# land unreachable, water is not blue). Spec is
	# yard-local, scene converts through WORLD_SCALE.
	var portrait: Dictionary = FarmYard.camera_spec(false)
	var landscape: Dictionary = FarmYard.camera_spec(true)
	check("portrait snap farther than landscape",
		float(portrait["zoom"]) > float(landscape["zoom"]))
	check("camera elevation three-quarter not top-down",
		FarmYard.elevation_deg() > 36.0
		and FarmYard.elevation_deg() < 44.0)
	check("camera azimuth shows building faces",
		FarmYard.CAM_OFFSET.x > 2.0
		and FarmYard.CAM_OFFSET.x < 5.0)
	check("zoom range visibly travels",
		FarmYard.ZOOM_MAX / FarmYard.ZOOM_MIN >= 3.5
		and FarmYard.ZOOM_MIN < 0.5
		and FarmYard.ZOOM_MAX > 1.2)
	check("pinch spread moves camera closer",
		FarmYard.pinch_zoom(1.0, 2.0, 1.0) < 0.6)
	check("pinch close moves camera farther",
		FarmYard.pinch_zoom(1.0, 0.5, 1.0) > 1.2)
	check("pinch junk changes nothing",
		FarmYard.pinch_zoom(1.0, 0.0, 1.0) == 1.0
		and FarmYard.pinch_zoom(1.0, -3.0, 1.0) == 1.0)
	check("pinch clamps at both ends",
		FarmYard.pinch_zoom(0.4, 10.0, 1.0)
		== FarmYard.ZOOM_MIN
		and FarmYard.pinch_zoom(1.2, 0.01, 1.0)
		== FarmYard.ZOOM_MAX)
	check("pan bounds shrink as zoom opens",
		FarmYard.pan_bounds(FarmYard.ZOOM_MIN).x
		> FarmYard.pan_bounds(FarmYard.ZOOM_MAX).x
		and FarmYard.pan_bounds(FarmYard.ZOOM_MIN).y
		> FarmYard.pan_bounds(FarmYard.ZOOM_MAX).y)
	var wild := FarmYard.clamp_target(
		Vector3(999, 5, -999), FarmYard.ZOOM_MIN)
	check("camera target locked to farm close zoom",
		absf(wild.x) <= FarmYard.PAN_CLOSE.x
		and absf(wild.z) <= FarmYard.PAN_CLOSE.y
		and wild.y == 0.0)
	var wild_far := FarmYard.clamp_target(
		Vector3(-999, 0, 999), FarmYard.ZOOM_MAX)
	check("camera target locked to farm far zoom",
		absf(wild_far.x) <= FarmYard.PAN_FAR.x + 0.001
		and absf(wild_far.z) <= FarmYard.PAN_FAR.y + 0.001)
	# Every named zone is reachable: at close zoom the
	# locked target can center within a view margin
	# of each zone, so no farm land strands offscreen.
	var reach := FarmYard.pan_bounds(FarmYard.ZOOM_MIN) \
		+ Vector2(3.0, 3.0)
	for zone in FarmYard.ZONES:
		var c: Vector2 = FarmYard.ZONES[zone]
		check("zone reachable by locked pan: " + zone,
			absf(c.x) <= reach.x and absf(c.y) <= reach.y)
	check("default targets inside locked bounds",
		FarmYard.clamp_target(portrait["target"], 1.0)
		== portrait["target"]
		and FarmYard.clamp_target(landscape["target"], 1.0)
		== landscape["target"])
	check("drag right moves world right",
		FarmYard.pan_delta(Vector2(100, 0), 1.0, 1.0).x
		< 0.0)
	check("drag down moves world down",
		FarmYard.pan_delta(Vector2(0, 100), 1.0, 1.0).z
		< 0.0)
	check("pan speed scales with zoom",
		FarmYard.pan_delta(Vector2(100, 0), 1.4, 1.0).length()
		> FarmYard.pan_delta(Vector2(100, 0), 0.5, 1.0).length())
	check("portrait fov wider than landscape",
		float(portrait.get("fov", 75.0))
		> float(landscape.get("fov", 75.0)))
	# Pond: inside the fence, bank top below the water
	# disc top, so blue water is never buried again.
	check("pond inside fence",
		absf(FarmYard.POND_CENTER.x) + FarmYard.POND_RADIUS
		< FarmYard.YARD_HALF.x
		and absf(FarmYard.POND_CENTER.y)
		+ FarmYard.POND_RADIUS < FarmYard.YARD_HALF.y)
	var bank_top := 999.0
	for piece in pieces:
		if String(piece["name"]) == "pond_bank":
			var bp: Vector3 = piece["pos"]
			var bs: Vector3 = piece["size"]
			bank_top = bp.y + bs.y * 0.5
	check("pond bank sits below water disc",
		bank_top < 0.04)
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
	check("camera converts units once via world scale",
		source.contains("FarmYard.WORLD_SCALE")
		and source.contains("FarmYard.clamp_target"))
	check("two-touch pinch wired for phone",
		source.contains("InputEventScreenTouch")
		and source.contains("InputEventScreenDrag")
		and source.contains("FarmYard.pinch_zoom"))
	check("wheel zoom wired for desktop",
		source.contains("MOUSE_BUTTON_WHEEL_UP"))
	check("pond wears spec center and blue",
		source.contains("FarmYard.POND_CENTER")
		and source.contains("Palette.POND_WATER"))
	print("RESULT farm_yard %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
