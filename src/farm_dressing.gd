extends RefCounted
## Farm dressing, purposeful only (Micheal, 2026-12-25,
## clutter corrected five times): every piece earns its
## place by making a zone read. Nothing sits on a plot,
## locked grass stays readable as locked, stations read
## by their faces. Pure table first so tests can pin the
## law; build() only wears the table in 3D.
##
## Coordinates match homestead.gd zones: house NW (-6,-7),
## fields west (plots x -8.2..-1.9, z -2.2..4.1), path
## center (x 0), stations east (5.8,-3.2 mill, 5.8,-0.6
## oven), coop SE (6.2,4.6), pond SE (8.2,7.4), meadow
## tree NE (7,-7), gate south (z 9.2).

const WOOD := Color(0.45, 0.33, 0.22)
const WOOD_DARK := Color(0.34, 0.24, 0.15)
const ROOF := Color(0.62, 0.30, 0.22)
const STONE := Color(0.52, 0.50, 0.46)
const GLOW := Color(1.0, 0.72, 0.32)
const EMBER := Color(1.0, 0.45, 0.16)
const GOLD := Color(0.85, 0.66, 0.28)
const DRY_GRASS := Color(0.541, 0.561, 0.310)
const REED := Color(0.278, 0.510, 0.290)
const CATTAIL := Color(0.42, 0.28, 0.16)


static func _p(name: String, purpose: String, kind: String,
		pos: Vector3, size: Vector3, color: Color,
		rot := Vector3.ZERO, emission := 0.0) -> Dictionary:
	return {"name": name, "purpose": purpose, "kind": kind,
		"pos": pos, "size": size, "color": color,
		"rot": rot, "emission": emission}


static func pieces() -> Array:
	var out: Array = []
	# House: warm windows say someone lives here, porch
	# marks the door as the day-end place, eave trim
	# finishes the roofline against the plate.
	for wx in [-7.5, -4.5]:
		out.append(_p("house_window", "warm window, house is lived in",
			"box", Vector3(wx, 1.25, -5.68),
			Vector3(0.72, 0.82, 0.08), GLOW,
			Vector3.ZERO, 1.6))
		out.append(_p("house_window_frame", "window frame reads at phone size",
			"box", Vector3(wx, 1.25, -5.70),
			Vector3(0.86, 0.96, 0.05), WOOD_DARK))
	out.append(_p("porch_step", "step marks the house door",
		"box", Vector3(-6.0, 0.08, -5.05),
		Vector3(2.3, 0.16, 1.15), STONE))
	for px in [-6.95, -5.05]:
		out.append(_p("porch_post", "porch post carries the porch roof",
			"box", Vector3(px, 0.92, -4.62),
			Vector3(0.14, 1.7, 0.14), WOOD))
	out.append(_p("porch_roof", "porch roof shelters the door",
		"box", Vector3(-6.0, 1.78, -5.12),
		Vector3(2.2, 0.10, 1.0), ROOF,
		Vector3(8, 0, 0)))
	out.append(_p("roof_eave_trim", "eave trim finishes the roofline",
		"box", Vector3(-6.0, 2.06, -7.0),
		Vector3(4.95, 0.16, 2.95), WOOD_DARK))
	# Coop: ramp is how hens get in, perch is where they
	# sit. Both explain the hens beside the coop.
	out.append(_p("coop_ramp", "ramp is the hens' way into the coop",
		"box", Vector3(5.6, 0.24, 6.15),
		Vector3(0.72, 0.08, 1.5), WOOD,
		Vector3(-26, 0, 0)))
	out.append(_p("coop_perch_bar", "perch bar is where hens sit",
		"box", Vector3(6.75, 0.78, 6.05),
		Vector3(1.45, 0.09, 0.09), WOOD))
	for pz in [6.1, 7.4]:
		out.append(_p("coop_perch_post", "perch post holds the bar",
			"box", Vector3(pz, 0.39, 6.05),
			Vector3(0.11, 0.78, 0.11), WOOD_DARK))
	# Mill face: hopper in, door, flour sack out. The
	# wheel already turns on top; the face says mill.
	out.append(_p("mill_hopper", "hopper is where wheat goes in",
		"box", Vector3(5.8, 1.58, -2.95),
		Vector3(0.95, 0.42, 0.7), WOOD_DARK))
	out.append(_p("mill_door", "mill door faces the path",
		"box", Vector3(5.8, 0.58, -2.42),
		Vector3(0.72, 1.1, 0.08), WOOD_DARK))
	out.append(_p("mill_flour_sack", "flour sack is what the mill makes",
		"sphere", Vector3(4.82, 0.30, -2.55),
		Vector3(0.62, 0.66, 0.62), Color(0.92, 0.88, 0.78)))
	# Oven face: mouth with ember glow, hearth slab,
	# wood pile. Reads as cooking, not a grey box.
	out.append(_p("oven_mouth", "oven mouth is where food goes in",
		"box", Vector3(5.8, 0.52, 0.17),
		Vector3(0.84, 0.78, 0.08), Color(0.16, 0.10, 0.08)))
	out.append(_p("oven_ember_glow", "ember glow says the oven is hot",
		"box", Vector3(5.8, 0.42, 0.20),
		Vector3(0.58, 0.42, 0.06), EMBER,
		Vector3.ZERO, 2.0))
	out.append(_p("oven_hearth", "hearth slab marks the work spot",
		"box", Vector3(5.8, 0.05, 0.62),
		Vector3(1.5, 0.10, 0.85), STONE))
	for i in range(3):
		out.append(_p("oven_wood_log", "wood pile feeds the oven",
			"cyl", Vector3(6.92, 0.16 + 0.24 * float(i / 2),
				0.28 + 0.26 * float(i % 2)),
			Vector3(0.15, 0.85, 0.15), WOOD,
			Vector3(0, 0, 90)))
	# Path edging stones: the north-south path edge
	# reads as a walked route, gate to house. Stones
	# skip the cross path and the gate mouth.
	for side in [-1.0, 1.0]:
		var z := -8.4
		while z <= 8.4:
			# West stones skip the field rows: the gap
			# between plot edge and path fits no stone,
			# and nothing sits on a plot.
			var beside_field: bool = side < 0.0 and z > -3.4 and z < 5.4
			if absf(z - 1.0) > 1.1 and not beside_field:
				out.append(_p("path_edge_stone",
					"edging stone marks the walked path",
					"sphere", Vector3(side * 0.98, 0.02, z),
					Vector3(0.34, 0.20, 0.42), STONE))
			z += 2.1
	# Gate arch south: diamond over the lintel is the
	# bloodline mark, lanterns mark the exit at dusk.
	out.append(_p("gate_diamond", "diamond marks the gate as the exit",
		"box", Vector3(0, 2.18, 9.2),
		Vector3(0.42, 0.42, 0.14), GOLD,
		Vector3(0, 0, 45), 0.7))
	for lx in [-1.2, 1.2]:
		out.append(_p("gate_lantern", "lantern marks the gate at dusk",
			"sphere", Vector3(lx, 1.55, 9.05),
			Vector3(0.30, 0.36, 0.30), GLOW,
			Vector3.ZERO, 1.8))
	# One meadow tree, dressed: second canopy for
	# silhouette, shade ring and trough say rest here.
	out.append(_p("meadow_canopy", "second canopy gives the tree silhouette",
		"sphere", Vector3(7.75, 2.15, -6.55),
		Vector3(1.5, 1.3, 1.5), Color(0.216, 0.427, 0.259)))
	out.append(_p("meadow_shade_ring", "shade ring marks the rest spot",
		"cyl", Vector3(7.0, 0.01, -7.0),
		Vector3(3.1, 0.05, 3.1), Color(0.216, 0.373, 0.200)))
	out.append(_p("meadow_trough", "trough is where resting creatures drink",
		"box", Vector3(8.45, 0.24, -5.9),
		Vector3(1.15, 0.42, 0.55), WOOD))
	out.append(_p("meadow_trough_water", "water surface says trough, not crate",
		"box", Vector3(8.45, 0.44, -5.9),
		Vector3(1.0, 0.06, 0.42), Color(0.180, 0.361, 0.478)))
	# Pond edge reeds: five only, north rim, so the
	# flat disc reads as water with a bank. No more.
	for i in range(5):
		var rx := 7.15 + 0.52 * float(i)
		out.append(_p("pond_reed", "reed marks the pond bank",
			"cyl", Vector3(rx, 0.42, 6.18),
			Vector3(0.07, 0.9, 0.07), REED,
			Vector3(4.0 * float(i - 2), 0, 3.0 * float(2 - i))))
		out.append(_p("pond_cattail", "cattail head makes the reed read",
			"cyl", Vector3(rx + 0.05 * float(i - 2), 0.92, 6.18),
			Vector3(0.11, 0.30, 0.11), CATTAIL))
	# Locked field border: dry-grass mow line around
	# the locked block only, outside every plot, so
	# locked land reads as room to grow, not yard.
	out.append(_p("locked_border_north", "mow line marks locked land",
		"box", Vector3(-5.05, 0.03, -1.15),
		Vector3(8.9, 0.07, 0.12), DRY_GRASS))
	out.append(_p("locked_border_south", "mow line marks locked land",
		"box", Vector3(-5.05, 0.03, 5.32),
		Vector3(8.9, 0.07, 0.30), DRY_GRASS))
	out.append(_p("locked_border_west", "mow line marks locked land",
		"box", Vector3(-9.42, 0.03, 2.0),
		Vector3(0.30, 0.07, 6.9), DRY_GRASS))
	# No east border: the path itself bounds the field.
	return out


## Plot rects the dressing must never touch: 16 plots,
## centers x -8.2 + col*2.1, z -2.2 + row*2.1, half 0.98.
static func plot_rects() -> Array:
	var rects: Array = []
	for i in range(16):
		var cx := -8.2 + float(i % 4) * 2.1
		var cz := -2.2 + float(i / 4) * 2.1
		rects.append(Rect2(cx - 0.98, cz - 0.98, 1.96, 1.96))
	return rects


static func build(parent: Node3D) -> void:
	for piece in pieces():
		var instance := MeshInstance3D.new()
		# Named so farm life can find the ember glow and
		# pulse it only while the oven really cooks.
		instance.name = String(piece["name"])
		instance.set_meta("piece_name", String(piece["name"]))
		var size: Vector3 = piece["size"]
		match String(piece["kind"]):
			"sphere":
				var mesh := SphereMesh.new()
				mesh.radius = 0.5
				mesh.height = 1.0
				instance.mesh = mesh
				instance.scale = size
			"cyl":
				var mesh := CylinderMesh.new()
				mesh.top_radius = size.x * 0.5
				mesh.bottom_radius = size.x * 0.5
				mesh.height = size.y
				mesh.radial_segments = 12
				instance.mesh = mesh
				if size.z != size.x:
					instance.scale = Vector3(1, 1, size.z / size.x)
			_:
				var mesh := BoxMesh.new()
				mesh.size = size
				instance.mesh = mesh
		instance.position = piece["pos"]
		instance.rotation_degrees = piece["rot"]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = piece["color"]
		var emission := float(piece["emission"])
		if emission > 0.0:
			mat.emission_enabled = true
			mat.emission = piece["color"]
			mat.emission_energy_multiplier = emission
		instance.material_override = mat
		parent.add_child(instance)
