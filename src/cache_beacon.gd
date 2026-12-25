extends RefCounted
## Cache indicator art (Micheal, 2026-12-25: loot
## caches hard to see in trees, need indicator art
## love). The old glint was a 0.15 gold cube at y 0.60,
## buried under pines that top out near y 1.27, so an
## explored cache in forest read as nothing at all.
##
## The beacon: a resource-colored gem floating above
## the treeline inside a gold halo ring, the painted
## resource icon on its face, a plain name label under
## it, and a thin light pillar tying it to the chest
## on the ground. Distinct per resource kind by shape,
## color, icon, and word, so wood, fiber, and stone
## separate at a glance. Deliberately not the objective
## read: no downward gold cone, no ground ring, no wide
## beam. Objective says go here; cache says loot here.
##
## Fog law stays the caller's gate: expedition.gd only
## builds a beacon where MapStructures.cache_shown
## already said explored and untaken. Nothing here
## knows or leaks unexplored ground. Presentation
## only; which hex holds what stays core truth in
## src/expedition.gd cache_at.

const Palette = preload("res://src/palette.gd")
const IconSet = preload("res://src/icon_set.gd")

## Every kind core cache_at can name. A test scans the
## whole country and pins this table to core truth, so
## a new cache kind cannot ship beaconless.
const KINDS := ["wood", "fiber", "stone"]

## Beacon center height. Above the tallest pine decor
## (top near 1.27) with air to spare, below the
## objective beacon at 2.05 so the two never merge.
const BEACON_Y := 1.62
const LABEL_Y := 1.18

const TABLE := {
	"wood": {
		"label": "Wood cache",
		"shape": "log",
		"color": Color(0.96, 0.62, 0.24),
	},
	"fiber": {
		"label": "Fiber cache",
		"shape": "sheaf",
		"color": Color(0.52, 0.92, 0.42),
	},
	"stone": {
		"label": "Stone cache",
		"shape": "shard",
		"color": Color(0.60, 0.70, 0.94),
	},
}


## Pure row for a kind. Junk wears the wood row, never
## a missing beacon: a cache the player cannot see is
## the bug this module exists to kill.
static func row(kind: String) -> Dictionary:
	return TABLE.get(kind, TABLE["wood"])


static func label_for(kind: String) -> String:
	return String(row(kind)["label"])


static func shape_for(kind: String) -> String:
	return String(row(kind)["shape"])


static func color_for(kind: String) -> Color:
	return row(kind)["color"]


static func icon_for(kind: String) -> String:
	return IconSet.resource_icon(
		kind if kind in KINDS else "wood")


## Pure juice pose. Bob, spin, and halo pulse on a
## slow readable period, phase per cache so a cluster
## shimmers instead of marching in step. Reduce
## motion settles everything to the rest pose: the
## beacon still reads, it just stops dancing.
static func pose(time: float, phase: float,
		reduce_motion: bool) -> Dictionary:
	if reduce_motion or not is_finite(time):
		return {"y": 0.0, "rot": 0.6, "pulse": 1.0,
			"sparkle": 0.0}
	return {
		"y": 0.07 * sin(time * 2.2 + phase),
		"rot": time * 1.1 + phase,
		"pulse": 1.0 + 0.10 * sin(time * 3.0 + phase),
		"sparkle": time * 1.7 + phase,
	}


static func _mat(color: Color, emission: float,
		alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.roughness = 0.55
	if alpha < 1.0:
		mat.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = \
			BaseMaterial3D.SHADING_MODE_UNSHADED
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	# Explored ground only, caller gated: the beacon
	# reads over the trees it floats above, same law
	# as node labels and icons.
	mat.no_depth_test = true
	mat.render_priority = 9
	return mat


static func _mesh(parent: Node3D, mesh_name: String,
		mesh: Mesh, pos: Vector3, mat: Material,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	instance.position = pos
	instance.rotation_degrees = rot
	instance.material_override = mat
	parent.add_child(instance)
	return instance


## The distinct gem silhouette per kind, built inside
## a spinner node the pose rotates. Log upright with a
## pale cut ring, sheaf cone point-down with stalks,
## faceted shard tilted. Big enough to read shape at
## default zoom, small enough to stay loot, not landmark.
static func _gem(parent: Node3D, kind: String,
		color: Color) -> Node3D:
	var spinner := Node3D.new()
	spinner.name = "CacheGem"
	spinner.position = Vector3(0, BEACON_Y, 0)
	parent.add_child(spinner)
	var mat := _mat(color, 0.85)
	match shape_for(kind):
		"log":
			var log_mesh := CylinderMesh.new()
			log_mesh.top_radius = 0.17
			log_mesh.bottom_radius = 0.19
			log_mesh.height = 0.44
			log_mesh.radial_segments = 10
			_mesh(spinner, "GemLog", log_mesh,
				Vector3.ZERO, mat, Vector3(0, 0, 14))
			var ring_mesh := TorusMesh.new()
			ring_mesh.inner_radius = 0.10
			ring_mesh.outer_radius = 0.17
			_mesh(spinner, "GemLogRing", ring_mesh,
				Vector3(-0.05, 0.21, 0),
				_mat(Palette.CREAM, 0.5),
				Vector3(90, 0, 14))
		"sheaf":
			var sheaf_mesh := CylinderMesh.new()
			sheaf_mesh.top_radius = 0.24
			sheaf_mesh.bottom_radius = 0.03
			sheaf_mesh.height = 0.48
			sheaf_mesh.radial_segments = 8
			_mesh(spinner, "GemSheaf", sheaf_mesh,
				Vector3.ZERO, mat)
			for i in range(3):
				var stalk := CylinderMesh.new()
				stalk.top_radius = 0.025
				stalk.bottom_radius = 0.025
				stalk.height = 0.30
				stalk.radial_segments = 5
				_mesh(spinner, "GemStalk%d" % i, stalk,
					Vector3(-0.13 + 0.13 * float(i),
						0.30, 0),
					_mat(Palette.SUN_GOLD, 0.5),
					Vector3(0, 0, -16 + 16 * i))
		_:
			var shard_mesh := BoxMesh.new()
			shard_mesh.size = Vector3(0.28, 0.38, 0.28)
			_mesh(spinner, "GemShard", shard_mesh,
				Vector3.ZERO, mat, Vector3(24, 0, 38))
			var chip_mesh := BoxMesh.new()
			chip_mesh.size = Vector3(0.16, 0.20, 0.16)
			_mesh(spinner, "GemChip", chip_mesh,
				Vector3(0.20, -0.16, 0.06),
				_mat(color.darkened(0.25), 0.7),
				Vector3(-18, 30, 12))
	return spinner


## Build one beacon at a hex base. Caller owns the fog
## gate. Returns the root; expedition.gd animates the
## named children from pose() each frame.
static func build(parent: Node3D, kind: String,
		base: Vector3, cell: Vector2i) -> Node3D:
	var color := color_for(kind)
	var root := Node3D.new()
	root.name = "CacheBeacon_%d_%d" % [cell.x, cell.y]
	root.position = base
	root.set_meta("cache_kind", kind)
	root.set_meta("cache_cell", cell)
	parent.add_child(root)
	# Thin light pillar, chest to gem: the eye walks
	# down it to the exact hex. Narrow and translucent
	# so it never reads as the objective beam.
	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.028
	pillar_mesh.bottom_radius = 0.055
	pillar_mesh.height = BEACON_Y - 0.30
	pillar_mesh.radial_segments = 8
	_mesh(root, "CachePillar", pillar_mesh,
		Vector3(0, 0.30 + pillar_mesh.height * 0.5, 0),
		_mat(color, 0.0, 0.26))
	# Gold halo ring around the gem, tilted like a
	# coin catching light. The pose spins and pulses
	# it; gold says valuable, color says which kind.
	var halo_mesh := TorusMesh.new()
	halo_mesh.inner_radius = 0.27
	halo_mesh.outer_radius = 0.33
	var halo := _mesh(root, "CacheHalo", halo_mesh,
		Vector3(0, BEACON_Y, 0),
		_mat(Palette.BRIGHT_GOLD, 0.9),
		Vector3(72, 0, 0))
	halo.set_meta("base_y", BEACON_Y)
	var gem := _gem(root, kind, color)
	gem.set_meta("base_y", BEACON_Y)
	# Painted resource icon on the gem face: picture
	# and word together, same law as every chip.
	var icon := Sprite3D.new()
	icon.name = "CacheIcon"
	icon.texture = IconSet.texture(icon_for(kind), 128)
	icon.position = Vector3(0, BEACON_Y, 0)
	icon.pixel_size = 0.0043
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.render_priority = 11
	icon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	icon.set_meta("base_y", BEACON_Y)
	root.add_child(icon)
	# Plain name under the gem, cream on dark outline,
	# smaller than node names: loot, not landmark.
	var label := Label3D.new()
	label.name = "CacheLabel"
	label.text = label_for(kind)
	label.position = Vector3(0, LABEL_Y, 0)
	label.font_size = 40
	label.pixel_size = 0.0042
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 11
	label.modulate = Palette.CREAM
	label.outline_size = 10
	label.outline_modulate = Palette.TEXT_SHADOW
	root.add_child(label)
	# Four sparkle pips orbiting the halo. Juice, not
	# information: reduce motion parks them on the ring.
	for i in range(4):
		var pip_mesh := BoxMesh.new()
		pip_mesh.size = Vector3(0.07, 0.07, 0.07)
		var pip := _mesh(root, "CacheSparkle%d" % i,
			pip_mesh, Vector3.ZERO,
			_mat(Palette.SUN_GOLD, 1.1),
			Vector3(0, 0, 45))
		pip.set_meta("orbit", i)
	return root
