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
## Exterior boundary correction (Micheal, 2026-12-25:
## outside the fence should look outside the fence,
## not part of the fields). The cultivated tiles
## overshot the south fence, the ground past it wore
## yard-family meadow, and cone tufts in rows dressed
## it like more farm. Now every cultivated tile ends
## at the fence, and past it is wild country: forest
## floor, brush, rocks, real trees, and a rutted dirt
## road out the gate. Nothing out there is tended.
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

## Yard footprint. Ground past the fence is wild
## country, never yard grass and never fields.
const YARD_HALF := Vector2(10.5, 9.5)
const GROUND_SIZE := Vector2(46.0, 42.0)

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
## world down; the target answers opposite. Zoom is
## effective zoom (pinch times the Camera distance
## factor, slider 6..30 over default 9): clamping to
## the pinch range alone saturated at 1.28, so a far
## camera still panned at near speed and the ground
## crawled under the finger. Default factor is exact.
static func pan_delta(relative: Vector2, zoom: float,
		sensitivity: float) -> Vector3:
	var forward := Vector3(-CAM_OFFSET.x, 0,
		-CAM_OFFSET.z).normalized()
	var right := Vector3(-forward.z, 0, forward.x)
	var scale := 0.032 * clampf(zoom,
			ZOOM_MIN * 6.0 / 9.0, ZOOM_MAX * 30.0 / 9.0) \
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
	out.append(_p("wild_country",
		"wild forest floor past the fence, not farm",
		"box", Vector3(0, -0.40, 2.0),
		Vector3(GROUND_SIZE.x, 0.24, GROUND_SIZE.y),
		Palette.WILD_GROUND, Vector3.ZERO, "leaf"))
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
		"box", Vector3(-5.7, -0.10, 7.5),
		Vector3(9.6, 0.14, 3.8), Palette.DRY_GRASS,
		Vector3.ZERO, "grass"))
	for row in range(3):
		out.append(_p("expansion_furrow",
			"furrow row marks expansion field as future beds",
			"box", Vector3(-5.7, -0.02, 6.35 + row * 1.15),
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
		"box", Vector3(5.7, -0.10, 5.8),
		Vector3(9.6, 0.14, 7.2),
		Color(0.50, 0.40, 0.27), Vector3.ZERO, "dirt"))
	out.append(_p("pond_bank",
		"sandy bank rings the pond water",
		"cyl", Vector3(8.2, -0.09, 7.4),
		Vector3(3.9, 0.10, 3.9),
		Color(0.62, 0.54, 0.38), Vector3.ZERO, "sand"))
	out.append(_p("main_path",
		"packed path runs gate to house porch",
		"box", Vector3(0, -0.03, -0.05),
		Vector3(1.8, 0.10, 18.9), Palette.PATH_EARTH,
		Vector3.ZERO, "dirt"))
	out.append(_p("main_path_worn",
		"worn center shows where feet actually go",
		"box", Vector3(0, -0.01, -0.05),
		Vector3(0.9, 0.08, 18.9),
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
	# Perimeter fence, continuous full boundary
	# (Micheal, 2026-12-25: fence does not extend to
	# the rest of the art). Corner posts close every
	# corner, posts march every side, three rails run
	# corner to corner with no gaps, and the gate is
	# the only opening in the whole boundary.
	for cx in [-10.4, 10.4]:
		for cz in [-9.4, 9.4]:
			out.append(_p("fence_corner_post",
				"corner post closes the fence boundary",
				"box", Vector3(cx, 0.46, cz),
				Vector3(0.30, 0.98, 0.30), WOOD_DARK))
			out.append(_p("fence_corner_cap",
				"cap crowns the corner post, boundary read",
				"box", Vector3(cx, 1.00, cz),
				Vector3(0.44, 0.14, 0.44), WOOD))
	for i in range(13):
		var fx := -10.4 + i * (20.8 / 12.0)
		out.append(_p("fence_post",
			"fence post carries the yard rails",
			"box", Vector3(fx, 0.38, -9.4),
			Vector3(0.20, 0.82, 0.20), WOOD))
		if absf(fx) > 1.6:
			out.append(_p("fence_post",
				"fence post carries the yard rails",
				"box", Vector3(fx, 0.38, 9.4),
				Vector3(0.20, 0.82, 0.20), WOOD))
	for i in range(12):
		var fz := -9.4 + i * (18.8 / 11.0)
		for sx in [-10.4, 10.4]:
			out.append(_p("fence_post",
				"fence post carries the yard rails",
				"box", Vector3(sx, 0.38, fz),
				Vector3(0.20, 0.82, 0.20), WOOD))
	for rail_y in [0.24, 0.50, 0.74]:
		var rail_color := WOOD if rail_y > 0.7 \
			else WOOD_DARK
		out.append(_p("fence_rail",
			"rail runs corner to corner, no gaps",
			"box", Vector3(0, rail_y, -9.4),
			Vector3(20.8, 0.13, 0.13), rail_color))
		out.append(_p("fence_rail",
			"rail runs corner to corner, no gaps",
			"box", Vector3(-10.4, rail_y, 0),
			Vector3(0.13, 0.13, 18.8), rail_color))
		out.append(_p("fence_rail",
			"rail runs corner to corner, no gaps",
			"box", Vector3(10.4, rail_y, 0),
			Vector3(0.13, 0.13, 18.8), rail_color))
		for seg_x in [-5.875, 5.875]:
			out.append(_p("fence_rail",
				"rail meets gate post, gate only opening",
				"box", Vector3(seg_x, rail_y, 9.4),
				Vector3(9.05, 0.13, 0.13), rail_color))
	# Gate arch south: posts and lintel frame the one
	# opening the diamond and lanterns already mark.
	for gx in [-1.35, 1.35]:
		out.append(_p("gate_post",
			"gate post carries the arch over the exit",
			"box", Vector3(gx, 0.68, 9.4),
			Vector3(0.30, 1.36, 0.30), WOOD_DARK))
	out.append(_p("gate_lintel",
		"lintel spans the gate opening",
		"box", Vector3(0, 1.44, 9.4),
		Vector3(3.3, 0.24, 0.34), WOOD))
	# Yard trees inside the fence are shade the farm
	# tends. Everything past the fence is wild and
	# built in the exterior block below; no hedge row
	# blurs the boundary into garden.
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
	# Wild country past the fence (Micheal, 2026-12-25:
	# outside the fence should look outside the fence,
	# not part of the fields). No yard grass, no field
	# rows, no tuft cones in ranks. A dark ditch strip
	# hugs the outside of the fence so the boundary
	# reads on every side, then rough forest floor with
	# moss and bare patches, brush clumps, rocks, real
	# trees and pines scattered, never in rows, and a
	# rutted dirt road leaving the gate. Untended is
	# the whole point; the farm ends at the fence.
	for seg in [
			[Vector3(0, -0.20, -10.05), Vector3(22.6, 0.10, 1.0)],
			[Vector3(-6.4, -0.20, 10.05), Vector3(9.8, 0.10, 1.0)],
			[Vector3(6.4, -0.20, 10.05), Vector3(9.8, 0.10, 1.0)],
			[Vector3(-11.05, -0.20, 0), Vector3(1.0, 0.10, 20.0)],
			[Vector3(11.05, -0.20, 0), Vector3(1.0, 0.10, 20.0)]]:
		out.append(_p("boundary_ditch",
			"dark ditch outside fence marks farm edge",
			"box", seg[0], seg[1],
			Palette.ROAD_RUT.darkened(0.22),
			Vector3.ZERO, "dirt"))
	# Rutted dirt road out the gate: wider and rougher
	# than the farm path, wheel ruts, a bend as it
	# leaves. A road, not another tended path.
	out.append(_p("dirt_road",
		"dirt road leaves the gate into wild country",
		"box", Vector3(0, -0.15, 13.3),
		Vector3(2.7, 0.10, 7.8), Palette.ROAD_EARTH,
		Vector3.ZERO, "dirt"))
	out.append(_p("dirt_road",
		"dirt road bends away south past the farm",
		"box", Vector3(1.15, -0.15, 19.9),
		Vector3(2.7, 0.10, 6.4), Palette.ROAD_EARTH,
		Vector3(0, 11, 0), "dirt"))
	for rut_x in [-0.68, 0.68]:
		out.append(_p("road_rut",
			"wheel rut worn into the dirt road",
			"box", Vector3(rut_x, -0.09, 13.3),
			Vector3(0.42, 0.06, 7.8), Palette.ROAD_RUT,
			Vector3.ZERO, "dirt"))
		out.append(_p("road_rut",
			"wheel rut follows the road bend south",
			"box", Vector3(1.15 + rut_x, -0.09, 19.9),
			Vector3(0.42, 0.06, 6.4), Palette.ROAD_RUT,
			Vector3(0, 11, 0), "dirt"))
	# Rough ground patches: moss, bare earth, scree.
	# Irregular, overlapping, no ranks, no rows.
	var patch_spots := [
		[-14.5, -6.0, 6.5, 0], [-13.0, 3.5, 5.0, 1],
		[-15.5, 11.0, 7.0, 0], [-8.0, 14.5, 5.5, 1],
		[7.5, 15.0, 6.0, 0], [14.0, 9.0, 5.5, 2],
		[15.0, -2.0, 6.5, 0], [13.5, -10.5, 5.0, 1],
		[5.0, -13.5, 7.0, 0], [-6.5, -13.0, 6.0, 2],
		[-14.0, -12.5, 5.5, 0], [11.5, 14.0, 4.5, 1],
		[-11.5, 16.5, 5.0, 2], [17.0, 4.0, 6.0, 1],
		[-17.5, -1.5, 6.0, 0], [0.5, -15.5, 6.5, 1]]
	var patch_colors := [Palette.WILD_MOSS,
		Palette.ROAD_RUT.lightened(0.10),
		Palette.WILD_GROUND.lightened(0.16)]
	for spot in patch_spots:
		out.append(_p("wild_patch",
			"rough moss and bare patch, uncultivated",
			"sphere", Vector3(spot[0], -0.36, spot[1]),
			Vector3(spot[2], 0.30, spot[2] * 0.72),
			patch_colors[int(spot[3])]))
	# Brush clumps crowding the fence from outside,
	# gappy and uneven, darker than anything tended.
	var brush_spots := [
		[-13.0, -8.6, 2.2], [-13.3, -4.9, 1.6],
		[-12.9, -0.8, 2.5], [-13.4, 3.1, 1.7],
		[-13.0, 7.4, 2.3], [-13.2, 11.2, 1.9],
		[13.1, -7.8, 2.0], [12.9, -3.6, 2.6],
		[13.3, 0.9, 1.6], [13.0, 5.2, 2.4],
		[13.2, 9.6, 1.8], [-8.8, -11.6, 2.1],
		[-4.6, -11.9, 1.7], [-0.4, -11.5, 2.4],
		[3.9, -11.8, 1.8], [8.3, -11.6, 2.2],
		[-8.9, 11.7, 2.0], [-5.1, 12.1, 1.6],
		[5.4, 11.8, 2.3], [8.8, 11.5, 1.7],
		[-15.8, 7.9, 2.8], [16.2, -6.4, 2.7],
		[-16.4, -9.2, 2.5], [15.7, 12.8, 2.6]]
	for i in range(brush_spots.size()):
		var b: Array = brush_spots[i]
		out.append(_p("wild_brush",
			"wild brush crowds the fence from outside",
			"sphere", Vector3(b[0], 0.22, b[1]),
			Vector3(b[2], b[2] * 0.62, b[2] * 0.85),
			Palette.WILD_BRUSH if i % 3 != 0
			else Palette.WILD_FOREST))
	# Rocks: grey, flattened, clustered at corners and
	# along the road. Stone the farm never cleared.
	var rock_spots := [
		[-11.9, -10.6, 1.5], [-11.2, -9.7, 0.8],
		[11.8, -10.8, 1.3], [13.2, 10.9, 1.6],
		[-12.4, 10.7, 1.2], [2.6, 11.3, 0.7],
		[-2.7, 12.4, 0.9], [3.4, 16.8, 1.1],
		[-3.8, 17.6, 0.8], [14.8, 2.8, 1.4],
		[-14.6, -3.4, 1.2], [9.7, -12.6, 0.9],
		[-9.9, 13.9, 1.0], [16.8, 8.6, 1.7]]
	for r in rock_spots:
		out.append(_p("wild_rock",
			"uncleared rock in the wild country",
			"sphere", Vector3(r[0], -0.08, r[1]),
			Vector3(r[2], r[2] * 0.55, r[2] * 0.8),
			Palette.WILD_ROCK))
	# Real trees outside: trunk and layered canopy,
	# scattered through the country, varied size.
	var tree_spots := [
		[-15.2, -8.8, 1.25], [-14.1, 0.6, 1.0],
		[-15.9, 9.4, 1.35], [15.4, -9.6, 1.15],
		[14.6, 1.8, 1.3], [15.8, 10.6, 1.0],
		[-9.6, -14.8, 1.2], [-2.8, -15.6, 1.4],
		[4.6, -14.9, 1.05], [10.9, -14.2, 1.3],
		[-13.6, 16.2, 1.1], [13.2, 16.8, 1.25]]
	for t in tree_spots:
		var k: float = t[2]
		out.append(_p("wild_tree_trunk",
			"wild tree trunk past the fence",
			"cyl", Vector3(t[0], 0.85 * k, t[1]),
			Vector3(0.42 * k, 1.7 * k, 0.42 * k),
			WOOD_DARK, Vector3.ZERO, "bark"))
		out.append(_p("wild_tree",
			"wild tree canopy, nobody tends this",
			"sphere", Vector3(t[0], 2.35 * k, t[1]),
			Vector3(3.1 * k, 2.3 * k, 3.1 * k),
			Palette.WILD_FOREST))
		out.append(_p("wild_tree_top",
			"upper wild canopy breaks the skyline",
			"sphere",
			Vector3(t[0] + 0.55 * k, 3.25 * k, t[1] - 0.4),
			Vector3(2.0 * k, 1.6 * k, 2.0 * k),
			Palette.WILD_BRUSH))
	# Pines farther out: trunk, two stacked crowns,
	# forest closing around the clearing.
	var pine_spots := [
		[-18.6, -5.5, 1.2], [-18.0, 5.8, 1.45],
		[18.4, -4.6, 1.35], [18.8, 6.9, 1.15],
		[-13.8, -16.8, 1.4], [-5.9, -17.4, 1.2],
		[2.2, -17.0, 1.5], [9.8, -16.6, 1.25],
		[-16.9, 14.9, 1.3], [16.5, 15.6, 1.4]]
	for t in pine_spots:
		var k: float = t[2]
		out.append(_p("wild_pine_trunk",
			"pine trunk in the forest edge",
			"cyl", Vector3(t[0], 0.7 * k, t[1]),
			Vector3(0.36 * k, 1.4 * k, 0.36 * k),
			WOOD_DARK, Vector3.ZERO, "bark"))
		out.append(_p("wild_pine",
			"pine crown, forest past the clearing",
			"cone", Vector3(t[0], 2.5 * k, t[1]),
			Vector3(3.0 * k, 3.2 * k, 3.0 * k),
			Palette.WILD_FOREST))
		out.append(_p("wild_pine_top",
			"pine top crown narrows to the sky",
			"cone", Vector3(t[0], 4.1 * k, t[1]),
			Vector3(1.9 * k, 2.4 * k, 1.9 * k),
			Palette.WILD_BRUSH))
	# Fallen logs and a stump: the country keeps its
	# dead where they fall.
	out.append(_p("fallen_log",
		"fallen log rotting past the west fence",
		"cyl", Vector3(-13.6, 0.02, 6.2),
		Vector3(0.62, 3.4, 0.62), WOOD_DARK,
		Vector3(0, 24, 90), "bark"))
	out.append(_p("fallen_log",
		"fallen log beside the road south",
		"cyl", Vector3(-4.9, 0.02, 15.9),
		Vector3(0.55, 2.8, 0.55), WOOD_DARK,
		Vector3(0, -38, 90), "bark"))
	out.append(_p("wild_stump",
		"old stump in the wild country east",
		"cyl", Vector3(13.9, 0.16, 6.8),
		Vector3(0.85, 0.62, 0.85), WOOD,
		Vector3.ZERO, "bark"))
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
const GROUND_NAMES := ["wild_country", "house_yard",
	"rest_meadow", "field_bed", "expansion_field",
	"expansion_furrow", "station_apron",
	"coop_run_dirt", "pond_bank", "main_path",
	"main_path_worn", "cross_path", "house_terrace",
	"boundary_ditch", "dirt_road", "road_rut",
	"wild_patch"]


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
				"cobble": 3.2, "sand": 2.0, "leaf": 2.6,
				"bark": 1.0}.get(tex, 1.0)
			instance.material_override = Textures.material(
				tex, piece["color"], repeat, false)
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = piece["color"]
			mat.roughness = 0.88
			instance.material_override = mat
		parent.add_child(instance)
