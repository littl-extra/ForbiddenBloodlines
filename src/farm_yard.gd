extends RefCounted
## Farm yard presentation, true rebuild correction
## (Micheal, 2026-12-25: still dead green outside,
## plastered over; delete and build correctly).
## Own prior miss: the first rebuild kept the yard
## footprint and far diagonal camera, laid a lighter
## yard rectangle over a huge outer meadow, and left
## empty green quadrants inside the fence. Deleted:
## outer meadow, yard grass rectangle, far camera.
## Now zone ground tiles fence to fence with no plain
## grass showing between zones: house yard NW, rest
## meadow NE under its tree, field bed west, station
## apron east, expansion field SW, coop run and pond
## SE, path center, gate south. One narrow ground
## strip past the fence carries hedge to the plate.
## Camera is closer and frontal so the farm itself
## fills the frame edge to edge. Nothing on a plot.
## Core truth untouched; this file only looks.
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

## Yard footprint. Ground past the fence is a narrow
## hedge strip only, never a field of empty green.
const YARD_HALF := Vector2(10.5, 9.5)
const GROUND_SIZE := Vector2(31.0, 30.5)

## Camera mechanism (Micheal, 2026-12-25: shallow,
## floating, cannot zoom, not locked, background land
## offscreen unreachable, water is not blue). Root
## cause was a unit mismatch: the scene scales the
## world by WORLD_SCALE, but camera target, offset,
## and pan clamp were authored in yard-local units
## and applied raw, so the camera sat three times too
## close and pan could only reach a third of the yard.
## Now every camera value here is yard-local and the
## scene converts once through WORLD_SCALE. One
## source of truth, no second scale hiding anywhere.
const WORLD_SCALE := 3.0

## Deeper three-quarter view: elevation about 41
## degrees, azimuth about 12 degrees, so house,
## stations, coop, and avatar show faces and depth
## instead of flat roofs from above. Default framing
## holds house NW, plots west, stations east, pond
## SE, and the avatar on the path in both
## orientations, with the painted plate a thin strip
## at the top, never a third of the frame.
const CAMERA := {
	"portrait": {"zoom": 1.44, "target": Vector3(0.6, 0, 1.6), "fov": 62.0},
	"landscape": {"zoom": 1.04, "target": Vector3(0.4, 0, 2.0), "fov": 52.0},
}
const CAM_OFFSET := Vector3(3.4, 13.4, 15.2)
## Zoom is a distance multiplier on the snap. Close
## end puts the avatar and one zone big on screen,
## far end holds the whole fenced yard. The range is
## wide enough that a pinch visibly travels.
const ZOOM_MIN := 0.34
const ZOOM_MAX := 1.28
## Pan bounds in yard-local units at the close end,
## shrinking as the player zooms out so the camera
## target can never wander off the farm and strand
## land offscreen. At close zoom the bounds reach
## every zone center; at far zoom the whole yard is
## already in frame, so less pan is honest.
const PAN_CLOSE := Vector2(8.4, 7.4)
const PAN_FAR := Vector2(2.8, 2.4)
## Pond truth in yard-local units, one source for
## the water disc, its bank, and the tests.
const POND_CENTER := Vector2(8.2, 7.4)
const POND_RADIUS := 1.5
## Named zone centers the camera must reach by pan
## or hold in the default frame. Reachability is
## pinned in tests against these exact points.
const ZONES := {
	"house": Vector2(-6.0, -7.0),
	"rest_meadow": Vector2(5.7, -7.0),
	"plots": Vector2(-5.1, 1.0),
	"stations": Vector2(5.8, -1.9),
	"coop": Vector2(6.2, 4.6),
	"pond": POND_CENTER,
	"gate": Vector2(0.0, 9.2),
	"expansion": Vector2(-5.7, 8.6),
}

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


## Pure: camera elevation over the yard in degrees.
## The depth law: three-quarter, never top-down.
static func elevation_deg() -> float:
	var ground := Vector2(CAM_OFFSET.x, CAM_OFFSET.z).length()
	return rad_to_deg(atan2(CAM_OFFSET.y, ground))


## Pure: pan half-bounds at a zoom. Close zoom pans
## to every corner zone, far zoom stays near center
## because the whole yard is already visible.
static func pan_bounds(zoom: float) -> Vector2:
	var t := clampf((zoom - ZOOM_MIN)
		/ (ZOOM_MAX - ZOOM_MIN), 0.0, 1.0)
	return PAN_CLOSE.lerp(PAN_FAR, t)


## Pure: locked camera target. The target can never
## leave the farm, at any zoom, in either axis.
static func clamp_target(target: Vector3,
		zoom: float) -> Vector3:
	var bounds := pan_bounds(zoom)
	return Vector3(
		clampf(target.x, -bounds.x, bounds.x), 0.0,
		clampf(target.z, -bounds.y, bounds.y))


## Pure: drag pixels to yard-local pan, rotated to
## the camera azimuth so the ground follows the
## finger instead of sliding on world axes. Drag
## right moves the world right, drag down moves the
## world down; the target answers opposite.
static func pan_delta(relative: Vector2, zoom: float,
		sensitivity: float) -> Vector3:
	var forward := Vector3(-CAM_OFFSET.x, 0,
		-CAM_OFFSET.z).normalized()
	var right := Vector3(-forward.z, 0, forward.x)
	var scale := 0.032 * clampf(zoom, ZOOM_MIN, ZOOM_MAX) \
		* clampf(sensitivity, 0.2, 3.0)
	return (-right * relative.x + forward * relative.y) \
		* scale


## Pure: pinch distance ratio to a new zoom. Fingers
## spread (ratio above 1) move the camera closer,
## fingers close move it farther, clamped to the
## authored range. Junk ratios change nothing.
static func pinch_zoom(zoom: float, ratio: float,
		sensitivity: float) -> float:
	if not is_finite(ratio) or ratio <= 0.0:
		return clampf(zoom, ZOOM_MIN, ZOOM_MAX)
	var factor := pow(ratio,
		clampf(sensitivity, 0.2, 3.0))
	return clampf(zoom / factor, ZOOM_MIN, ZOOM_MAX)


static func _p(name: String, purpose: String, kind: String,
		pos: Vector3, size: Vector3, color: Color,
		rot := Vector3.ZERO, tex := "") -> Dictionary:
	return {"name": name, "purpose": purpose, "kind": kind,
		"pos": pos, "size": size, "color": color,
		"rot": rot, "tex": tex}


static func pieces() -> Array:
	var out: Array = []
	# Zone ground tiles fence to fence. No plain grass
	# layer under everything, no outer meadow: each
	# quadrant is a named working surface meeting the
	# next at the path or a zone seam.
	out.append(_p("ground_strip",
		"narrow strip past fence carries hedge to plate",
		"box", Vector3(0, -0.34, 1.0),
		Vector3(GROUND_SIZE.x, 0.24, GROUND_SIZE.y),
		Palette.MEADOW_DEEP, Vector3.ZERO, "grass"))
	out.append(_p("house_yard",
		"packed house yard grounds house porch and door",
		"box", Vector3(-5.7, -0.10, -6.45),
		Vector3(9.6, 0.14, 6.1),
		Palette.PATH_EARTH.darkened(0.10),
		Vector3.ZERO, "dirt"))
	out.append(_p("house_terrace",
		"stone terrace grounds the house and porch",
		"box", Vector3(-6.0, -0.04, -6.2),
		Vector3(6.4, 0.10, 4.6), STONE,
		Vector3.ZERO, "cobble"))
	out.append(_p("rest_meadow",
		"rest meadow under tree is where squad rests",
		"box", Vector3(5.7, -0.10, -7.05),
		Vector3(9.6, 0.14, 4.9),
		Palette.YARD_GRASS.darkened(0.06),
		Vector3.ZERO, "grass"))
	out.append(_p("field_bed",
		"dark soil bed under plots, gaps read earth",
		"box", Vector3(-5.7, -0.08, 1.1),
		Vector3(9.6, 0.14, 9.0), Palette.PLOT_WET,
		Vector3.ZERO, "dirt"))
	out.append(_p("expansion_field",
		"dry expansion field waits south of the plots",
		"box", Vector3(-5.7, -0.10, 9.2),
		Vector3(9.6, 0.14, 7.2), Palette.DRY_GRASS,
		Vector3.ZERO, "grass"))
	for row in range(6):
		out.append(_p("expansion_furrow",
			"furrow row marks expansion field as future beds",
			"box", Vector3(-5.7, -0.02, 6.45 + row * 1.1),
			Vector3(9.2, 0.06, 0.42),
			Palette.PATH_EARTH.darkened(0.18),
			Vector3.ZERO, "dirt"))
	out.append(_p("station_apron",
		"stone apron is the mill and oven work yard",
		"box", Vector3(5.7, -0.08, -1.2),
		Vector3(9.6, 0.14, 6.8), STONE.darkened(0.08),
		Vector3.ZERO, "cobble"))
	out.append(_p("coop_run_dirt",
		"scratched dirt run and pond bank southeast",
		"box", Vector3(5.7, -0.10, 7.5),
		Vector3(9.6, 0.14, 10.6),
		Color(0.50, 0.40, 0.27), Vector3.ZERO, "dirt"))
	out.append(_p("pond_bank",
		"sandy bank rings the pond water",
		"cyl", Vector3(8.2, -0.09, 7.4),
		Vector3(3.9, 0.10, 3.9),
		Color(0.62, 0.54, 0.38), Vector3.ZERO, "sand"))
	out.append(_p("main_path",
		"packed path runs gate to house porch",
		"box", Vector3(0, -0.03, 1.65),
		Vector3(1.8, 0.10, 22.3), Palette.PATH_EARTH,
		Vector3.ZERO, "dirt"))
	out.append(_p("main_path_worn",
		"worn center shows where feet actually go",
		"box", Vector3(0, -0.01, 1.65),
		Vector3(0.9, 0.08, 22.3),
		Palette.PATH_EARTH.lightened(0.14),
		Vector3.ZERO, "dirt"))
	out.append(_p("cross_path",
		"cross path joins fields to stations and coop",
		"box", Vector3(4.8, -0.03, 1.0),
		Vector3(11.4, 0.10, 1.45), Palette.PATH_EARTH,
		Vector3.ZERO, "dirt"))
	# Station yard furniture with jobs (docs/FARM.md):
	# silo stores grain east, workbench crafts nets by
	# the oven, feeding bowls row in the rest meadow.
	out.append(_p("silo_body",
		"silo stores grain beside the mill yard",
		"cyl", Vector3(9.3, 1.05, -3.4),
		Vector3(1.5, 2.1, 1.5), STONE))
	out.append(_p("silo_roof",
		"silo roof sheds rain off stored grain",
		"cone", Vector3(9.3, 2.45, -3.4),
		Vector3(1.8, 0.7, 1.8), ROOF))
	out.append(_p("workbench_top",
		"workbench is where nets get crafted",
		"box", Vector3(8.9, 0.62, 0.9),
		Vector3(1.9, 0.14, 0.8), WOOD))
	for bx in [8.15, 9.65]:
		out.append(_p("workbench_leg",
			"leg carries the net workbench",
			"box", Vector3(bx, 0.30, 0.9),
			Vector3(0.14, 0.60, 0.70), WOOD_DARK))
	for i in range(4):
		out.append(_p("feeding_bowl",
			"feeding bowl row serves resting creatures",
			"cyl", Vector3(3.4 + i * 0.95, 0.10, -5.35),
			Vector3(0.55, 0.20, 0.55), WOOD_DARK))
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
			"box", Vector3(gx, 0.68, 9.4),
			Vector3(0.26, 1.36, 0.26), WOOD_DARK))
	out.append(_p("gate_lintel",
		"lintel spans the gate opening",
		"box", Vector3(0, 1.44, 9.4),
		Vector3(3.3, 0.24, 0.34), WOOD))
	# Hedge and trees past the fence: the seam where
	# ground meets plate is foliage, never a ruled
	# green line. North hedge behind the house, east
	# and west shoulders, two yard trees for shade.
	for hx in range(-13, 14, 1):
		out.append(_p("north_hedge",
			"hedge past the fence masks the horizon seam",
			"sphere", Vector3(hx, 0.30, -10.9),
			Vector3(3.0, 1.0, 2.4), HEDGE))
	for hz in range(-9, 10, 4):
		out.append(_p("side_hedge",
			"hedge shoulder keeps the yard in its place",
			"sphere", Vector3(-11.4, 0.36, hz),
			Vector3(2.6, 1.3, 4.2), HEDGE))
		out.append(_p("side_hedge",
			"hedge shoulder keeps the yard in its place",
			"sphere", Vector3(11.4, 0.36, hz),
			Vector3(2.6, 1.3, 4.2), HEDGE))
	for tx in range(-15, 16, 5):
		out.append(_p("distant_tree",
			"distant tree breaks the horizon seam",
			"cone", Vector3(tx, 1.5, -13.0),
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
	# Backdrop place, not dead green: the arrival path
	# runs south past the gate to the frame edge,
	# flower tufts dress the south meadow, and tree
	# rows east, west, and north carry the ground to
	# the painted plate as forest edge. The fence is
	# still the farm; this is the place it sits in.
	out.append(_p("arrival_path",
		"arrival path carries the gate road south",
		"box", Vector3(0, -0.06, 13.4),
		Vector3(1.8, 0.10, 8.0), Palette.PATH_EARTH,
		Vector3.ZERO, "dirt"))
	for tx in range(-13, 14, 2):
		if absi(tx) < 2:
			continue
		out.append(_p("south_tuft",
			"flower tuft dresses the south meadow",
			"cone", Vector3(tx + 0.4, 0.10, 12.6),
			Vector3(0.55, 0.26, 0.55),
			Palette.DRY_GRASS if tx % 4 == 0
			else Palette.REED))
		out.append(_p("south_tuft",
			"flower tuft dresses the south meadow",
			"cone", Vector3(tx - 0.3, 0.10, 15.2),
			Vector3(0.55, 0.26, 0.55),
			Palette.REED if tx % 4 == 0
			else Palette.DRY_GRASS))
	for tz in range(-12, 14, 4):
		for sx in [-14.2, 14.2]:
			out.append(_p("side_tree",
				"forest edge tree carries ground to plate",
				"cone", Vector3(sx, 1.7, tz),
				Vector3(3.0, 3.8, 3.0),
				Color(0.170, 0.320, 0.240)))
	for tx in range(-15, 16, 3):
		out.append(_p("north_tree",
			"forest edge tree carries ground to plate",
			"cone", Vector3(tx, 1.9, -14.6),
			Vector3(3.2, 4.2, 3.2),
			Color(0.155, 0.300, 0.225)))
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
const GROUND_NAMES := ["ground_strip", "house_yard",
	"rest_meadow", "field_bed", "expansion_field",
	"expansion_furrow", "station_apron",
	"coop_run_dirt", "pond_bank", "main_path", "arrival_path",
	"main_path_worn", "cross_path", "house_terrace"]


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
