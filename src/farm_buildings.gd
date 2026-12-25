extends RefCounted
## Farm building faces, sexy by purpose (Micheal,
## 2026-12-25: buildings purposeful, Indigo Dawn, no
## clutter, nothing on plots, locked land readable).
## farm_dressing.gd already gave each station a face;
## this table gives the buildings themselves a body:
## timber and stone on the house, nest boxes and a run
## on the coop, chute and millstone on the mill, brick
## dome on the oven, a clear-cost sign on locked land.
## Every piece names its job or it does not land.
## Pure table first, build() only wears it in 3D.
##
## Coordinates match homestead.gd and farm_dressing.gd:
## house (-6,-7), coop (6.2,4.6), mill (5.8,-3.2),
## oven (5.8,-0.6), plots x -8.2..-1.9 z -2.2..4.1.

const Palette = preload("res://src/palette.gd")
const Dressing = preload("res://src/farm_dressing.gd")

const CREAM_WALL := Color(0.85, 0.76, 0.60)
const BRICK := Color(0.58, 0.34, 0.26)
const BANNER := Palette.INDIGO_STONE


static func _p(name: String, purpose: String, kind: String,
		pos: Vector3, size: Vector3, color: Color,
		rot := Vector3.ZERO, emission := 0.0) -> Dictionary:
	return {"name": name, "purpose": purpose, "kind": kind,
		"pos": pos, "size": size, "color": color,
		"rot": rot, "emission": emission}


static func pieces() -> Array:
	var out: Array = []
	# House: stone skirt grounds it, timber corners and
	# eave beam frame the cream walls, chimney says
	# hearth, banner over the porch is the empire mark,
	# lantern by the door is the day-end light.
	out.append(_p("house_foundation",
		"stone skirt grounds the house on the terrace",
		"box", Vector3(-6.0, 0.14, -7.0),
		Vector3(4.85, 0.30, 2.85), Dressing.STONE))
	for cx in [-8.22, -3.78]:
		out.append(_p("house_corner_post",
			"timber corner frames the house face",
			"box", Vector3(cx, 1.05, -5.66),
			Vector3(0.20, 2.05, 0.20), Dressing.WOOD_DARK))
	out.append(_p("house_eave_beam",
		"eave beam carries the roofline over the windows",
		"box", Vector3(-6.0, 2.02, -5.64),
		Vector3(4.75, 0.18, 0.16), Dressing.WOOD_DARK))
	out.append(_p("house_chimney",
		"chimney says a hearth burns inside",
		"box", Vector3(-7.6, 3.05, -7.4),
		Vector3(0.55, 1.15, 0.55), BRICK))
	out.append(_p("house_chimney_cap",
		"cap sheds rain off the chimney",
		"cone", Vector3(-7.6, 3.78, -7.4),
		Vector3(0.85, 0.34, 0.85), Dressing.ROOF))
	out.append(_p("house_banner_pole",
		"banner pole carries the empire mark",
		"cyl", Vector3(-4.35, 1.85, -5.55),
		Vector3(0.09, 2.3, 0.09), Dressing.WOOD_DARK))
	out.append(_p("house_banner",
		"indigo banner marks home ground",
		"box", Vector3(-4.35, 2.55, -5.50),
		Vector3(0.62, 0.85, 0.06), BANNER))
	out.append(_p("house_banner_diamond",
		"gold diamond is the bloodline mark on the banner",
		"box", Vector3(-4.35, 2.55, -5.45),
		Vector3(0.30, 0.30, 0.05), Palette.BRIGHT_GOLD,
		Vector3(0, 0, 45), 0.45))
	out.append(_p("house_door_lantern",
		"lantern by the door marks the day-end place",
		"sphere", Vector3(-5.35, 1.55, -5.58),
		Vector3(0.26, 0.32, 0.26), Dressing.GLOW,
		Vector3.ZERO, 1.8))
	# Coop: nest boxes on the south face are where eggs
	# wait, ridge beam finishes the roof, run rails keep
	# the hens' yard a yard. No static eggs: eggs shown
	# are core truth beside the hens, never dressing.
	for i in range(3):
		var nx := 5.55 + 0.65 * float(i)
		out.append(_p("coop_nest_box",
			"nest box is where a hen lays",
			"box", Vector3(nx, 0.62, 5.46),
			Vector3(0.54, 0.52, 0.14), Dressing.WOOD))
		out.append(_p("coop_nest_mouth",
			"dark nest mouth reads as a laying hollow",
			"box", Vector3(nx, 0.62, 5.54),
			Vector3(0.38, 0.36, 0.05),
			Color(0.16, 0.11, 0.08)))
	out.append(_p("coop_ridge",
		"ridge beam finishes the coop roof",
		"box", Vector3(6.2, 1.42, 4.6),
		Vector3(2.6, 0.14, 0.30), Dressing.WOOD_DARK))
	out.append(_p("coop_run_rail_south",
		"run rail keeps the hens yard a yard",
		"box", Vector3(5.6, 0.42, 7.75),
		Vector3(2.6, 0.10, 0.10), Dressing.WOOD))
	out.append(_p("coop_run_rail_west",
		"run rail keeps the hens yard a yard",
		"box", Vector3(4.32, 0.42, 6.7),
		Vector3(0.10, 0.10, 2.1), Dressing.WOOD))
	for post in [Vector3(4.32, 0.30, 7.75),
			Vector3(6.88, 0.30, 7.75),
			Vector3(4.32, 0.30, 5.68)]:
		out.append(_p("coop_run_post",
			"run post carries the rail",
			"box", post, Vector3(0.13, 0.62, 0.13),
			Dressing.WOOD_DARK))
	# Mill: stone skirt, timber corners, grain chute
	# from hopper to door, millstone leaning at the base
	# says grinding even when the wheel rests.
	out.append(_p("mill_foundation",
		"stone skirt grounds the mill",
		"box", Vector3(5.8, 0.12, -3.2),
		Vector3(1.75, 0.26, 1.75), Dressing.STONE))
	for cx in [5.02, 6.58]:
		out.append(_p("mill_corner_post",
			"timber corner frames the mill face",
			"box", Vector3(cx, 0.78, -2.42),
			Vector3(0.16, 1.5, 0.16), Dressing.WOOD_DARK))
	out.append(_p("mill_chute",
		"chute carries grain from hopper to the stones",
		"box", Vector3(6.35, 1.18, -2.55),
		Vector3(0.30, 0.95, 0.30), Dressing.WOOD,
		Vector3(0, 0, 28)))
	out.append(_p("mill_stone",
		"millstone leaning at the base says grinding",
		"cyl", Vector3(4.85, 0.42, -3.55),
		Vector3(0.85, 0.16, 0.85), Dressing.STONE,
		Vector3(78, 0, 0)))
	out.append(_p("mill_axle_beam",
		"axle beam carries the turning wheel",
		"box", Vector3(5.8, 1.85, -3.2),
		Vector3(0.18, 0.18, 1.15), Dressing.WOOD_DARK))
	# Oven: brick dome over the box, chimney cap, gold
	# mouth trim, cooling shelf and ash bucket. Shelf
	# stays empty until the core puts food on it.
	out.append(_p("oven_dome",
		"brick dome is the oven body over the fire",
		"sphere", Vector3(5.8, 1.28, -0.6),
		Vector3(1.62, 0.95, 1.62), BRICK))
	out.append(_p("oven_chimney_cap",
		"cap sheds rain off the oven chimney",
		"cone", Vector3(5.8, 2.08, -0.6),
		Vector3(0.62, 0.30, 0.62), Dressing.WOOD_DARK))
	out.append(_p("oven_mouth_trim",
		"gold trim frames the oven mouth",
		"box", Vector3(5.8, 0.98, 0.18),
		Vector3(1.02, 0.14, 0.07), Palette.GOLD))
	out.append(_p("oven_shelf",
		"cooling shelf is where finished food lands",
		"box", Vector3(6.75, 0.72, 0.05),
		Vector3(0.75, 0.09, 0.55), Dressing.WOOD))
	out.append(_p("oven_ash_bucket",
		"ash bucket says the fire is tended",
		"cyl", Vector3(4.95, 0.26, 0.30),
		Vector3(0.42, 0.52, 0.42), Dressing.STONE))
	# Locked land: the mow line already borders it, the
	# sign at the path corner names the price in wood,
	# corner stakes hold the line where grass meets
	# fence. Dry sign, dry logs, no dead green promise.
	out.append(_p("locked_sign_post",
		"sign post marks locked land at the path corner",
		"box", Vector3(-0.95, 0.45, 5.70),
		Vector3(0.13, 0.92, 0.13), Dressing.WOOD_DARK))
	out.append(_p("locked_sign_board",
		"sign board faces the path, clear me for wood",
		"box", Vector3(-0.95, 0.82, 5.70),
		Vector3(0.78, 0.42, 0.08), Dressing.DRY_GRASS,
		Vector3(0, -18, 0)))
	out.append(_p("locked_sign_diamond",
		"gold diamond on the sign marks room to grow",
		"box", Vector3(-0.90, 0.82, 5.76),
		Vector3(0.22, 0.22, 0.05), Palette.BRIGHT_GOLD,
		Vector3(0, -18, 45), 0.4))
	for i in range(2):
		out.append(_p("locked_wood_log",
			"wood logs by the sign name the clearing price",
			"cyl", Vector3(-1.45, 0.14 + 0.24 * float(i),
				5.85),
			Vector3(0.24, 0.85, 0.24), Dressing.WOOD,
			Vector3(0, 0, 90)))
	for stake in [Vector3(-9.52, 0.28, -3.42),
			Vector3(-9.52, 0.28, 5.42)]:
		out.append(_p("locked_corner_stake",
			"corner stake holds the locked land line",
			"box", stake, Vector3(0.14, 0.58, 0.14),
			Dressing.WOOD_DARK))
	return out


static func build(parent: Node3D) -> void:
	for piece in pieces():
		var instance := MeshInstance3D.new()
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
				mesh.radial_segments = 14
				instance.mesh = mesh
				if size.z != size.x:
					instance.scale = Vector3(1, 1,
						size.z / size.x)
			"cone":
				var mesh := CylinderMesh.new()
				mesh.top_radius = 0.0
				mesh.bottom_radius = size.x * 0.5
				mesh.height = size.y
				mesh.radial_segments = 4
				instance.mesh = mesh
				instance.rotation_degrees = Vector3(0, 45, 0)
				if size.z != size.x:
					instance.scale = Vector3(1, 1,
						size.z / size.x)
			_:
				var mesh := BoxMesh.new()
				mesh.size = size
				instance.mesh = mesh
		instance.position = piece["pos"]
		if String(piece["kind"]) != "cone":
			instance.rotation_degrees = piece["rot"]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = piece["color"]
		mat.roughness = 0.85
		var emission := float(piece["emission"])
		if emission > 0.0:
			mat.emission_enabled = true
			mat.emission = piece["color"]
			mat.emission_energy_multiplier = emission
		instance.material_override = mat
		parent.add_child(instance)
