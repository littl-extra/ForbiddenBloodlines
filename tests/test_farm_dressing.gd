extends SceneTree
## Farm dressing law: purposeful only, nothing on a
## plot, locked land readable, stations read by face.
## Pins the pure table in src/farm_dressing.gd so
## clutter cannot creep back in one prop at a time.

const FarmDressing = preload("res://src/farm_dressing.gd")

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
	var pieces: Array = FarmDressing.pieces()
	var rects: Array = FarmDressing.plot_rects()
	check("dressing table is not empty", pieces.size() > 0)
	check("dressing stays lean, under 60 pieces",
		pieces.size() < 60)
	check("sixteen plot rects pinned", rects.size() == 16)
	var names := {}
	var all_purpose := true
	var all_kinds := true
	var touches_plot := false
	var glow_windows := 0
	var reeds := 0
	var stones := 0
	for piece in pieces:
		names[String(piece["name"])] = true
		if String(piece["purpose"]).length() < 12:
			all_purpose = false
		if not String(piece["kind"]) in ["box", "sphere", "cyl"]:
			all_kinds = false
		if String(piece["name"]) == "house_window" \
				and float(piece["emission"]) > 0.0:
			glow_windows += 1
		if String(piece["name"]) == "pond_reed":
			reeds += 1
		if String(piece["name"]) == "path_edge_stone":
			stones += 1
		var pos: Vector3 = piece["pos"]
		var size: Vector3 = piece["size"]
		var foot := Rect2(pos.x - size.x * 0.5,
			pos.z - size.z * 0.5, size.x, size.z)
		for rect in rects:
			if foot.intersects(rect):
				touches_plot = true
	check("every piece states its purpose", all_purpose)
	check("every piece kind is buildable", all_kinds)
	check("nothing sits on any plot", not touches_plot)
	check("two warm house windows glow", glow_windows == 2)
	check("pond reeds capped at five", reeds == 5)
	check("path stones present but bounded",
		stones >= 8 and stones <= 16)
	for needed in ["porch_step", "porch_roof",
			"roof_eave_trim", "coop_ramp", "coop_perch_bar",
			"mill_hopper", "mill_door", "mill_flour_sack",
			"oven_mouth", "oven_ember_glow", "oven_hearth",
			"gate_diamond", "gate_lantern",
			"meadow_canopy", "meadow_shade_ring",
			"meadow_trough"]:
		check("dressing has " + needed, names.has(needed))
	check("no locked border lines anywhere",
		not names.has("locked_border_north")
		and not names.has("locked_border_south")
		and not names.has("locked_border_west")
		and not names.has("locked_border_east"))
	var lanterns := 0
	var perch_posts := 0
	var ember_named := false
	for piece in pieces:
		if String(piece["name"]) == "gate_lantern":
			lanterns += 1
		if String(piece["name"]) == "coop_perch_post":
			perch_posts += 1
		if String(piece["name"]) == "oven_ember_glow" \
				and float(piece["emission"]) > 0.0:
			ember_named = true
	check("gate lanterns pair the arch", lanterns == 2)
	check("coop perch posts pair the bar", perch_posts == 2)
	check("oven ember glow is the named piece", ember_named)
	# Build wears the table: one node per piece.
	var parent := Node3D.new()
	root.add_child(parent)
	FarmDressing.build(parent)
	check("build adds one node per piece",
		parent.get_child_count() == pieces.size())
	print("RESULT farm_dressing %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
