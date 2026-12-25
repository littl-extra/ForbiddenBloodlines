extends RefCounted
## Farm yard presentation, rebuilt from scratch
## (Micheal, 2026-12-25: delete the farm presentation
## and build it correctly; dead green extension, menu
## UI mess). Ground is one textured meadow that runs
## past the fence to the plate horizon: no island slab,
## no skirt, no light green mow lines anywhere. Zones
## read by their ground: dark field bed west, packed
## path center, stone station apron east, dirt coop
## run and pond bank southeast, house terrace north,
## gate south. Every piece names its job or it does
## not land. Nothing sits on a plot; ground layers
## under the field are soil, not props. Core truth in
## src/homestead.gd is untouched; this file only
## decides how the yard looks.
##
## Coordinates are yard-local (the scene scales the
## world by 3): yard x -10.5..10.5, z -9.5..9.5,
## house NW (-6,-7), plots x -8.2..-1.9 z -2.2..4.1,
## path x 0, mill (5.8,-3.2), oven (5.8,-0.6),
## coop (6.2,4.6), pond (8.2,7.4), gate z 9.2.

const Palette = preload("res://src/palette.gd")
const Textures = preload("res://addons/skins/textures.gd")

const WOOD := Color(0.45, 0.33, 0.22)
const WOOD_DARK := Color(0.34, 0.24, 0.15)
const ROOF := Color(0.62, 0.30, 0.22)
const STONE := Color(0.52, 0.50, 0.46)
const HEDGE := Color(0.150, 0.310, 0.195)
const CANOPY_DARK := Color(0.196, 0.396, 0.243)

## Yard footprint and the ground that outruns it.
## The outer meadow is more than twice the yard in
## each axis, so the frame edge always lands on
## grass or plate, never on a slab side.
const YARD_HALF := Vector2(10.5, 9.5)
const GROUND_SIZE := Vector2(48.0, 42.0)

## Fixed snap framing per orientation: the whole yard
## readable, ground filling the frame below the plate
## horizon. Zoom is a multiplier on the camera offset;
## pinch scales it, drag pans inside the clamp.
const CAMERA := {
	"portrait": {"zoom": 2.70, "target": Vector3(0, 0, 2.0)},
	"landscape": {"zoom": 1.90, "target": Vector3(0, 0, 2.5)},
}
const CAM_OFFSET := Vector3(6.5, 12.5, 13.5)
const PAN_CLAMP := Vector2(18.0, 15.0)
const ZOOM_MIN := 0.45
const ZOOM_MAX := 1.35

## One bottom bar, standard heights (docs/STANDARDS.md:
## same type, same height, plain words). The hint
## lives in the top panel as the objective line; no
## floating hint ever overlaps the bar.
const UI := {
	"bar_height": 88.0,
	"button_height": 64.0,
	"button_font": 21,
	"icon_size": 30,
	"top_panel_height": 132.0,
	"menu_row_height": 56.0,
	"menu_font": 24,
}


static func camera_spec(wide: bool) -> Dictionary:
	return CAMERA["landscape" if wide else "portrait"]


static func _p(name: String, purpose: String, kind: String,
		pos: Vector3, size: Vector3, color: Color,
		rot := Vector3.ZERO, tex := "") -> Dictionary:
	return {"name": name, "purpose": purpose, "kind": kind,
		"pos": pos, "size": size, "color": color,
		"rot": rot, "tex": tex}


static func pieces() -> Array:
	var out: Array = []
	# Ground: outer meadow first, yard grass over it.
	# Textured grass, dawn meadow tones, no flat dead
	# green and no ruled edge inside the frame.
	out.append(_p("outer_meadow",
		"meadow runs past the fence to the horizon",
		"box", Vector3(0, -0.30, 0),
		Vector3(GROUND_SIZE.x, 0.24, GROUND_SIZE.y),
		Palette.YARD_GRASS.darkened(0.02), Vector3.ZERO, "grass"))
	out.append(_p("yard_grass",
		"yard grass is the ground every zone sits on",
		"box", Vector3(0, -0.16, 0),
		Vector3(YARD_HALF.x * 2.0, 0.16, YARD_HALF.y * 2.0),
		Palette.YARD_GRASS.lightened(0.12),
		Vector3.ZERO, "grass"))
	# Field bed: dark soil under all sixteen plots so
	# the gaps read as earth, never green grid lines.
	out.append(_p("field_bed",
		"dark soil bed under the plots, gaps read earth",
		"box", Vector3(-5.05, -0.06, 0.95),
		Vector3(9.1, 0.10, 9.1), Palette.PLOT_WET,
		Vector3.ZERO, "dirt"))
	# Paths: packed earth gate to house, cross path to
	# the stations, worn lighter where feet land.
	out.append(_p("main_path",
		"packed path runs gate to house porch",
		"box", Vector3(0, -0.05, 0),
		Vector3(1.7, 0.08, 19.0), Palette.PATH_EARTH,
		Vector3.ZERO, "dirt"))
	out.append(_p("main_path_worn",
		"worn center shows where feet actually go",
		"box", Vector3(0, -0.03, 0),
		Vector3(0.85, 0.08, 19.0),
		Palette.PATH_EARTH.lightened(0.14),
		Vector3.ZERO, "dirt"))
	out.append(_p("cross_path",
		"cross path joins fields to stations and coop",
		"box", Vector3(4.8, -0.05, 1.0),
		Vector3(11.2, 0.08, 1.45), Palette.PATH_EARTH,
		Vector3.ZERO, "dirt"))
	out.append(_p("house_terrace",
		"stone terrace grounds the house and porch",
		"box", Vector3(-6.0, -0.04, -6.2),
		Vector3(6.4, 0.10, 4.6), STONE,
		Vector3.ZERO, "cobble"))
	out.append(_p("station_apron",
		"stone apron marks the mill and oven work yard",
		"box", Vector3(5.8, -0.04, -1.9),
		Vector3(4.6, 0.10, 5.6), STONE,
		Vector3.ZERO, "cobble"))
	out.append(_p("coop_run_dirt",
		"scratched dirt is the hens run, not lawn",
		"box", Vector3(5.6, -0.04, 6.4),
		Vector3(4.4, 0.10, 4.2),
		Color(0.50, 0.40, 0.27), Vector3.ZERO, "dirt"))
	out.append(_p("pond_bank",
		"sandy bank rings the pond water",
		"cyl", Vector3(8.2, -0.05, 7.4),
		Vector3(3.9, 0.10, 3.9),
		Color(0.62, 0.54, 0.38), Vector3.ZERO, "sand"))
	out.append(_p("meadow_rest_pad",
		"soft meadow pad is where the squad rests",
		"cyl", Vector3(7.0, -0.05, -6.6),
		Vector3(5.2, 0.08, 5.2),
		Palette.YARD_GRASS.lightened(0.10),
		Vector3.ZERO, "grass"))
	# Perimeter fence: posts and two rails, gate gap
	# south. The fence is the yard edge; grass and
	# hedge continue past it, so the yard sits in a
	# place instead of floating on a slab.
	for fx in range(-10, 11, 2):
		out.append(_p("fence_post",
			"fence post carries the yard rails",
			"box", Vector3(fx, 0.32, -9.4),
			Vector3(0.16, 0.72, 0.16), WOOD))
		if absi(fx) > 1:
			out.append(_p("fence_post",
				"fence post carries the yard rails",
				"box", Vector3(fx, 0.32, 9.4),
				Vector3(0.16, 0.72, 0.16), WOOD))
	for fz in range(-8, 10, 2):
		out.append(_p("fence_post",
			"fence post carries the yard rails",
			"box", Vector3(-10.4, 0.32, fz),
			Vector3(0.16, 0.72, 0.16), WOOD))
		out.append(_p("fence_post",
			"fence post carries the yard rails",
			"box", Vector3(10.4, 0.32, fz),
			Vector3(0.16, 0.72, 0.16), WOOD))
	for rail_y in [0.30, 0.56]:
		out.append(_p("fence_rail",
			"rail closes the yard edge at hen height",
			"box", Vector3(0, rail_y, -9.4),
			Vector3(21.0, 0.09, 0.09), WOOD_DARK))
		out.append(_p("fence_rail",
			"rail closes the yard edge at hen height",
			"box", Vector3(-10.4, rail_y, 0),
			Vector3(0.09, 0.09, 19.0), WOOD_DARK))
		out.append(_p("fence_rail",
			"rail closes the yard edge at hen height",
			"box", Vector3(10.4, rail_y, 0),
			Vector3(0.09, 0.09, 19.0), WOOD_DARK))
		for seg_x in [-5.9, 5.9]:
			out.append(_p("fence_rail",
				"rail closes the yard edge, gate gap open",
				"box", Vector3(seg_x, rail_y, 9.4),
				Vector3(9.0, 0.09, 0.09), WOOD_DARK))
	# Gate arch south: posts and lintel frame the exit
	# the diamond and lanterns already mark.
	for gx in [-1.35, 1.35]:
		out.append(_p("gate_post",
			"gate post carries the arch over the exit",
			"box", Vector3(gx, 0.95, 9.4),
			Vector3(0.26, 1.9, 0.26), WOOD_DARK))
	out.append(_p("gate_lintel",
		"lintel spans the gate opening",
		"box", Vector3(0, 1.98, 9.4),
		Vector3(3.3, 0.24, 0.34), WOOD))
	# Hedge and trees past the fence: the seam where
	# ground meets plate is foliage, never a ruled
	# green line. North hedge behind the house, east
	# and west shoulders, two yard trees for shade.
	for hx in range(-13, 14, 1):
		out.append(_p("north_hedge",
			"hedge past the fence masks the horizon seam",
			"sphere", Vector3(hx, 0.30, -11.8),
			Vector3(3.0, 1.0, 2.4), HEDGE))
	for hz in range(-9, 10, 4):
		out.append(_p("side_hedge",
			"hedge shoulder keeps the yard in its place",
			"sphere", Vector3(-12.6, 0.36, hz),
			Vector3(2.6, 1.3, 4.2), HEDGE))
		out.append(_p("side_hedge",
			"hedge shoulder keeps the yard in its place",
			"sphere", Vector3(12.6, 0.36, hz),
			Vector3(2.6, 1.3, 4.2), HEDGE))
	for tx in range(-15, 16, 5):
		out.append(_p("distant_tree",
			"distant tree breaks the horizon seam",
			"cone", Vector3(tx, 1.5, -15.5),
			Vector3(2.6, 3.4, 2.6),
			Color(0.170, 0.320, 0.240)))
	for spot in [Vector3(7.0, 0, -7.0), Vector3(-9.2, 0, 7.6),
			Vector3(9.4, 0, -8.6)]:
		out.append(_p("tree_trunk",
			"trunk carries the shade canopy",
			"cyl", spot + Vector3(0, 0.75, 0),
			Vector3(0.34, 1.5, 0.34), WOOD_DARK,
			Vector3.ZERO, "bark"))
		out.append(_p("tree_canopy",
			"canopy is the shade the rest spot promises",
			"sphere", spot + Vector3(0, 2.05, 0),
			Vector3(2.5, 1.9, 2.5), Palette.CANOPY))
		out.append(_p("tree_canopy_top",
			"upper canopy gives the tree its silhouette",
			"sphere", spot + Vector3(0.45, 2.75, -0.3),
			Vector3(1.7, 1.4, 1.7), CANOPY_DARK))
	# Building bodies the dressing faces hang on:
	# house roof ridge, coop stilts and roof, mill
	# roof over the wheel, oven brick band. Sexy is
	# silhouette plus face, both purposeful.
	out.append(_p("house_roof_ridge",
		"ridge beam caps the house roof peak",
		"box", Vector3(-6.0, 3.32, -7.0),
		Vector3(4.4, 0.18, 0.30), WOOD_DARK))
	for sx in [5.35, 7.05]:
		for sz in [4.05, 5.15]:
			out.append(_p("coop_stilt",
				"stilt lifts the coop off the run dirt",
				"box", Vector3(sx, 0.28, sz),
				Vector3(0.16, 0.56, 0.16), WOOD_DARK))
	out.append(_p("coop_roof_cap",
		"coop roof cap sheds rain off the nest boxes",
		"cone", Vector3(6.2, 1.62, 4.6),
		Vector3(3.0, 0.55, 2.3), ROOF))
	out.append(_p("mill_roof",
		"mill roof shelters the wheel and hopper",
		"cone", Vector3(5.8, 2.55, -3.2),
		Vector3(2.1, 0.7, 2.1), ROOF))
	out.append(_p("mill_roof_post",
		"roof post carries the mill roof over the wheel",
		"box", Vector3(5.8, 2.05, -3.2),
		Vector3(0.18, 0.7, 0.18), WOOD_DARK))
	out.append(_p("oven_brick_band",
		"brick band rings the oven dome base",
		"cyl", Vector3(5.8, 0.92, -0.6),
		Vector3(1.78, 0.22, 1.78),
		Color(0.58, 0.34, 0.26)))
	# Locked land tufts live in the gaps south and west
	# of the locked block, never on a plot: dry grass
	# waiting to be cleared, read at a glance.
	for tx in range(-9, 0, 2):
		out.append(_p("locked_tuft",
			"dry tuft says locked grass waits to clear",
			"cone", Vector3(tx + 0.4, 0.22, 5.85),
			Vector3(0.55, 0.5, 0.55), Palette.DRY_GRASS))
	for tz in range(-1, 6, 2):
		out.append(_p("locked_tuft",
			"dry tuft says locked grass waits to clear",
			"cone", Vector3(-9.85, 0.22, tz),
			Vector3(0.55, 0.5, 0.55), Palette.DRY_GRASS))
	return out


## Ground layers that run under plots by design.
## Everything else must clear every plot rect.
const GROUND_NAMES := ["outer_meadow", "yard_grass",
	"field_bed"]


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
				mesh.radial_segments = 18
				mesh.rings = 12
				instance.mesh = mesh
				instance.scale = size
			"cyl":
				var mesh := CylinderMesh.new()
				mesh.top_radius = size.x * 0.5
				mesh.bottom_radius = size.x * 0.5
				mesh.height = size.y
				mesh.radial_segments = 20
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
		var tex := String(piece["tex"])
		if tex != "":
			# Painted procedural skin from the toolbox,
			# world=false so the yard scale cannot stretch
			# the pattern into stripes.
			var repeat: float = {"grass": 3.4, "dirt": 2.0,
				"cobble": 3.2, "sand": 2.0,
				"bark": 1.0}.get(tex, 1.0)
			instance.material_override = Textures.material(
				tex, piece["color"], repeat, false)
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = piece["color"]
			mat.roughness = 0.88
			instance.material_override = mat
		parent.add_child(instance)
