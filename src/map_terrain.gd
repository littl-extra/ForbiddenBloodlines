extends RefCounted
## Map terrain presentation: height, color, and decor
## truth per hex (Micheal, 2026-12-25: map boring,
## bare). Pure tables over core terrain kinds from
## src/expedition.gd; which hex is forest, river, bog,
## road, hill, or grass stays core truth, this module
## only dresses it. Explored country reads rich:
## hills stand up, the river sits in its bed, forest
## wears scattered trees of two shapes, bog pools,
## road ruts run the road's own direction.
##
## Fog law, pinned: decor and terrain height show only
## on explored hexes. Unexplored ground is one uniform
## fog read, flat, no hue, no silhouette, so nothing
## about the country leaks through mist. The scene
## paints instance transforms from these tables and
## the explored set; a hex the player has not seen
## contributes nothing but fog.

const Palette = preload("res://src/palette.gd")
const Expedition = preload("res://src/expedition.gd")

## Decor mesh families the scene instances. One
## MultiMesh per family, instance colors carry tint.
const DECOR_MESHES := ["pine", "round", "trunk",
	"rock", "tuft", "reed", "pool", "rut", "stone",
	"bloom"]


## Deterministic scatter hash, 0..1 per hex and salt.
## Same country every visit, no rows: offsets, sizes,
## and tints all ride this, never a grid step.
static func hash01(pos: Vector2i, salt: int) -> float:
	var h := absi(pos.x * 73856093 ^ pos.y * 19349663
		^ salt * 83492791) % 10000
	return float(h) / 10000.0


## The fog gate for decor and height, pure. Explored
## shows the country; anything else shows fog only.
static func decor_shown(explored: bool) -> bool:
	return explored


## Uniform unexplored ground. One color for every
## terrain kind, so river blue and forest green never
## tint through the mist.
static func fog_color() -> Color:
	return Color(0.255, 0.295, 0.495)


## Ground height per hex, explored only. Hills stand
## proud, river and bog sit low in their beds, road
## and node ground stay level for structures and feet.
static func height_of(pos: Vector2i) -> float:
	match Expedition.terrain_kind(pos):
		"hill":
			return 0.20 + 0.12 * hash01(pos, 11)
		"forest":
			return 0.035 + 0.03 * hash01(pos, 12)
		"bog":
			return -0.055
		"river":
			return -0.105
		"road":
			return 0.0
		_:
			return 0.025 * hash01(pos, 13) - 0.008


## Explored tile color per terrain kind, Indigo Dawn
## wild family with per-hex variation so country reads
## as ground, not checkerboard. Grass dries in patches,
## forest floor stays dark under its trees, bog water
## teals, river runs clear blue, road earth warms.
static func color_of(pos: Vector2i) -> Color:
	var v := hash01(pos, 21)
	var w := hash01(pos, 22)
	match Expedition.terrain_kind(pos):
		"river":
			return Palette.POND_WATER.darkened(
				0.18 + 0.20 * v).lerp(
				Color(0.35, 0.62, 0.92), 0.25 * w)
		"road":
			return Palette.ROAD_EARTH.lerp(
				Palette.PATH_EARTH, 0.45 * v)
		"forest":
			return Palette.WILD_GROUND.lerp(
				Palette.WILD_MOSS, 0.35 + 0.45 * v).lerp(
				Palette.MEADOW, 0.18)
		"bog":
			return Color(0.145, 0.335, 0.315).lerp(
				Color(0.22, 0.44, 0.36), v)
		"hill":
			return Palette.CLIFF_EARTH.lerp(
				Palette.WILD_ROCK, 0.35 + 0.40 * v)
		_:
			var base := Palette.MEADOW.lerp(
				Palette.YARD_GRASS, 0.35 + 0.45 * v)
			if w > 0.80:
				base = base.lerp(Palette.DRY_GRASS, 0.55)
			return base


static func _d(mesh: String, offset: Vector3,
		scale: Vector3, rot_y: float,
		color: Color) -> Dictionary:
	return {"mesh": mesh, "offset": offset,
		"scale": scale, "rot_y": rot_y, "color": color}


## Scatter point inside a hex, ring-biased so trunks
## and rocks keep off the marching center line.
static func _scatter(pos: Vector2i, salt: int,
		min_r: float, max_r: float) -> Vector2:
	var angle := hash01(pos, salt) * TAU
	var radius := lerpf(min_r, max_r,
		hash01(pos, salt + 1))
	return Vector2(cos(angle), sin(angle)) * radius


## Decor for one explored hex. Node hexes stay clear
## for their structure and defender. Every piece names
## its terrain truth: trees only forest and hill
## shoulder, reeds only bog and river bank, ruts only
## road, pools only bog. Road direction comes from
## the caller reading neighbor kinds, so ruts run
## along the road, never across it.
static func decor_for(pos: Vector2i, is_node: bool,
		road_dir: Vector2 = Vector2.RIGHT) -> Array:
	var out: Array = []
	if is_node:
		return out
	var kind := Expedition.terrain_kind(pos)
	match kind:
		"forest":
			for i in range(2):
				var at := _scatter(pos, 100 + i * 7,
					0.16, 0.40)
				var tall := 0.55 + 0.42 * hash01(
					pos, 130 + i)
				var tint := Palette.WILD_FOREST.lerp(
					Palette.CANOPY,
					hash01(pos, 140 + i))
				if hash01(pos, 150 + i) > 0.72:
					tint = tint.lerp(
						Palette.DRY_GRASS, 0.30)
				out.append(_d("trunk",
					Vector3(at.x, 0.16, at.y),
					Vector3(1, 1, 1), 0.0,
					Color(0.32, 0.23, 0.15)))
				if hash01(pos, 160 + i) < 0.62:
					out.append(_d("pine",
						Vector3(at.x,
							0.30 + tall * 0.5,
							at.y),
						Vector3(0.62 + 0.28
							* hash01(pos, 170 + i),
							tall,
							0.62 + 0.28
							* hash01(pos, 171 + i)),
						hash01(pos, 180 + i) * TAU,
						tint))
				else:
					out.append(_d("round",
						Vector3(at.x,
							0.36 + tall * 0.30,
							at.y),
						Vector3(0.46 + 0.20
							* hash01(pos, 170 + i),
							0.42 + 0.28 * tall,
							0.46 + 0.20
							* hash01(pos, 171 + i)),
						hash01(pos, 180 + i) * TAU,
						tint.lightened(0.08)))
			var brush := _scatter(pos, 190, 0.05, 0.38)
			out.append(_d("tuft",
				Vector3(brush.x, 0.10, brush.y),
				Vector3(1.5, 1.3, 1.5),
				hash01(pos, 191) * TAU,
				Palette.WILD_BRUSH))
		"hill":
			for i in range(2):
				var at := _scatter(pos, 200 + i * 7,
					0.10, 0.38)
				var s := 0.30 + 0.38 * hash01(
					pos, 220 + i)
				out.append(_d("rock",
					Vector3(at.x, s * 0.32, at.y),
					Vector3(s, s * 0.78, s * 0.85),
					hash01(pos, 230 + i) * TAU,
					Palette.WILD_ROCK.lerp(
						Palette.CLIFF_EARTH,
						0.4 * hash01(pos, 240 + i))))
			if hash01(pos, 250) < 0.45:
				var at := _scatter(pos, 251, 0.24, 0.42)
				out.append(_d("pine",
					Vector3(at.x, 0.50, at.y),
					Vector3(0.62, 0.68, 0.62),
					hash01(pos, 252) * TAU,
					Palette.WILD_FOREST))
		"bog":
			var pool_at := _scatter(pos, 300, 0.0, 0.18)
			out.append(_d("pool",
				Vector3(pool_at.x, 0.035, pool_at.y),
				Vector3(0.85 + 0.5 * hash01(pos, 301),
					1, 0.7 + 0.4 * hash01(pos, 302)),
				hash01(pos, 303) * TAU,
				Color(0.20, 0.52, 0.58)))
			for i in range(3):
				var at := _scatter(pos, 310 + i * 7,
					0.22, 0.44)
				out.append(_d("reed",
					Vector3(at.x, 0.24, at.y),
					Vector3(1, 0.8 + 0.6
						* hash01(pos, 330 + i), 1),
					hash01(pos, 340 + i) * TAU,
					Palette.REED.lerp(
						Color(0.45, 0.58, 0.30),
						hash01(pos, 350 + i))))
			if hash01(pos, 360) < 0.4:
				var at := _scatter(pos, 361, 0.15, 0.4)
				out.append(_d("tuft",
					Vector3(at.x, 0.09, at.y),
					Vector3(1.3, 1.0, 1.3),
					hash01(pos, 362) * TAU,
					Color(0.30, 0.50, 0.34)))
		"river":
			for i in range(2):
				var at := _scatter(pos, 400 + i * 7,
					0.28, 0.46)
				out.append(_d("stone",
					Vector3(at.x, 0.10, at.y),
					Vector3(0.16 + 0.14
						* hash01(pos, 420 + i),
						0.12, 0.14),
					hash01(pos, 430 + i) * TAU,
					Palette.WILD_ROCK))
			if hash01(pos, 440) < 0.55:
				var at := _scatter(pos, 441, 0.30, 0.45)
				out.append(_d("reed",
					Vector3(at.x, 0.22, at.y),
					Vector3(1, 0.9, 1),
					hash01(pos, 442) * TAU,
					Palette.REED))
			var sparkle := _scatter(pos, 450, 0.0, 0.25)
			out.append(_d("pool",
				Vector3(sparkle.x, 0.03, sparkle.y),
				Vector3(0.55, 1, 0.34),
				hash01(pos, 451) * TAU,
				Color(0.55, 0.78, 0.98)))
		"road":
			var dir := road_dir.normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.RIGHT
			var side := Vector2(-dir.y, dir.x)
			var rot := -atan2(dir.y, dir.x)
			for s in [-0.15, 0.15]:
				var at: Vector2 = side * s
				out.append(_d("rut",
					Vector3(at.x, 0.022, at.y),
					Vector3(1, 1, 1), rot,
					Palette.ROAD_RUT.lerp(
					Palette.ROAD_EARTH, 0.35)))
			if hash01(pos, 500) < 0.30:
				var at: Vector2 = side * (
					0.42 if hash01(pos, 501) < 0.5
					else -0.42)
				out.append(_d("stone",
					Vector3(at.x, 0.09, at.y),
					Vector3(0.15, 0.16, 0.15),
					hash01(pos, 502) * TAU,
					Palette.WILD_ROCK.lerp(
						Palette.CLIFF_EARTH, 0.4)))
		_:
			if hash01(pos, 600) < 0.42:
				for i in range(2):
					var at := _scatter(pos,
						610 + i * 7, 0.05, 0.42)
					out.append(_d("tuft",
						Vector3(at.x, 0.09, at.y),
						Vector3(1.0 + 0.7
							* hash01(pos, 630 + i),
							0.9 + 0.6
							* hash01(pos, 640 + i),
							1.0 + 0.7
							* hash01(pos, 631 + i)),
						hash01(pos, 650 + i) * TAU,
						Palette.WILD_BRUSH.lerp(
							Palette.DRY_GRASS,
							0.5 * hash01(
								pos, 660 + i))))
			if hash01(pos, 670) < 0.14:
				var at := _scatter(pos, 671, 0.18, 0.42)
				var s := 0.16 + 0.20 * hash01(pos, 672)
				out.append(_d("rock",
					Vector3(at.x, s * 0.3, at.y),
					Vector3(s, s * 0.72, s * 0.85),
					hash01(pos, 673) * TAU,
					Palette.WILD_ROCK))
			if hash01(pos, 680) < 0.16:
				var at := _scatter(pos, 681, 0.08, 0.40)
				out.append(_d("bloom",
					Vector3(at.x, 0.13, at.y),
					Vector3(0.11, 0.09, 0.11), 0.0,
					Palette.DAWN_ROSE.lerp(
						Palette.BRIGHT_GOLD,
						hash01(pos, 682))))
			if hash01(pos, 690) < 0.07:
				var at := _scatter(pos, 691, 0.28, 0.42)
				out.append(_d("round",
					Vector3(at.x, 0.34, at.y),
					Vector3(0.46, 0.42, 0.46),
					hash01(pos, 692) * TAU,
					Palette.CANOPY))
				out.append(_d("trunk",
					Vector3(at.x, 0.14, at.y),
					Vector3(0.9, 0.9, 0.9), 0.0,
					Color(0.32, 0.23, 0.15)))
	return out
