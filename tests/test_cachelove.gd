extends SceneTree
## Cache indicator law (Micheal, 2026-12-25: loot
## caches hard to see in trees). Pins src/cache_beacon.gd
## pure tables to core cache truth, distinct reads per
## resource kind, beacon above the treeline and below
## the objective beacon, fog honesty with positive
## controls, reduce-motion rest, and scene wiring:
## explored cache beacons, unexplored and taken do not.

const Beacon = preload("res://src/cache_beacon.gd")
const Expedition = preload("res://src/expedition.gd")
const Structures = preload("res://src/map_structures.gd")
const Terrain = preload("res://src/map_terrain.gd")
const IconSet = preload("res://src/icon_set.gd")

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
	# Beacon kinds are exactly the kinds core can name:
	# scan the whole country, no kind ships beaconless
	# and no beacon row is dead paper.
	var core_kinds := {}
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			var cache := Expedition.cache_at(
				Vector2i(x, y))
			if cache != "":
				core_kinds[cache] = true
	var kinds_match := core_kinds.size() == Beacon.KINDS.size()
	for kind in Beacon.KINDS:
		kinds_match = kinds_match and core_kinds.has(kind)
	check("beacon kinds match core cache kinds",
		kinds_match)

	# One hex, one landmark: no cache spawns on a node
	# hex, where its chest would stand inside the
	# structure and its beacon over the node name and
	# icon (eyes 2026-12-27: Wood cache over Crag Mine
	# and the Astral Spire crystal). Road cache beside
	# the dens is the positive control.
	var node_world = Expedition.new(42)
	var cache_on_node := ""
	for node in node_world.nodes:
		if Expedition.cache_at(node["pos"]) != "":
			cache_on_node = String(node["id"])
	check("no cache spawns on a node hex",
		cache_on_node == ""
		and Expedition.cache_at(Vector2i(18, 100))
			== "wood")

	# Distinct read per kind: shape, color, icon, word
	# all separate, so a stranger sorts wood, fiber,
	# and stone at a glance.
	var shapes := {}
	var colors := {}
	var icons := {}
	var labels := {}
	for kind in Beacon.KINDS:
		shapes[Beacon.shape_for(kind)] = true
		colors[Beacon.color_for(kind)] = true
		icons[Beacon.icon_for(kind)] = true
		labels[Beacon.label_for(kind)] = true
	check("cache shapes distinct per kind",
		shapes.size() == Beacon.KINDS.size())
	check("cache colors distinct per kind",
		colors.size() == Beacon.KINDS.size())
	check("cache icons distinct per kind",
		icons.size() == Beacon.KINDS.size())
	check("cache labels distinct per kind",
		labels.size() == Beacon.KINDS.size())
	check("cache labels name the march chip words",
		Beacon.label_for("wood") == "Wood cache"
		and Beacon.label_for("fiber") == "Fiber cache"
		and Beacon.label_for("stone") == "Stone cache")
	check("cache icons are the resource icons",
		Beacon.icon_for("wood")
			== IconSet.resource_icon("wood")
		and Beacon.icon_for("stone")
			== IconSet.resource_icon("stone"))
	check("junk kind still beacons, never invisible",
		Beacon.label_for("junk") != ""
		and Beacon.icon_for("junk") != "")

	# Height law: above the tallest pine decor the
	# terrain table can scatter, below the objective
	# beacon at 2.05 so loot never reads as objective.
	var tree_top := 0.0
	for y in range(0, Expedition.MAP_H, 3):
		for x in range(0, Expedition.MAP_W, 3):
			var pos := Vector2i(x, y)
			for piece in Terrain.decor_for(pos, false):
				if String(piece["mesh"]) in ["pine",
						"round"]:
					var offset: Vector3 = piece["offset"]
					var scale: Vector3 = piece["scale"]
					tree_top = maxf(tree_top,
						offset.y + scale.y * 0.5)
	check("trees exist to clear, positive control",
		tree_top > 1.0)
	check("beacon floats above the treeline",
		Beacon.BEACON_Y > tree_top + 0.2)
	check("beacon stays below objective beacon",
		Beacon.BEACON_Y < 2.05)
	check("label clears the treeline too",
		Beacon.LABEL_Y > tree_top - 0.18)

	# Fog truth table with positive control.
	check("explored untaken cache shows",
		Structures.cache_shown(true, false))
	check("unexplored cache never shows",
		not Structures.cache_shown(false, false))
	check("taken cache stops showing",
		not Structures.cache_shown(true, true))

	# Pose juice bounded, reduce motion at rest.
	var bob_min := 1.0
	var bob_max := -1.0
	var pulse_ok := true
	for step in range(40):
		var pose := Beacon.pose(float(step) * 0.25,
			1.3, false)
		bob_min = minf(bob_min, float(pose["y"]))
		bob_max = maxf(bob_max, float(pose["y"]))
		pulse_ok = pulse_ok \
			and float(pose["pulse"]) > 0.85 \
			and float(pose["pulse"]) < 1.15
	check("beacon bob is gentle and real",
		bob_max > 0.04 and bob_min < -0.04
		and bob_max < 0.10)
	check("halo pulse bounded, never a strobe", pulse_ok)
	var rest := Beacon.pose(3.7, 1.3, true)
	check("reduce motion settles beacon to rest",
		float(rest["y"]) == 0.0
		and float(rest["pulse"]) == 1.0)
	check("junk time settles instead of NaN",
		float(Beacon.pose(NAN, 0.0, false)["y"]) == 0.0)

	# Chest truth: bigger than the buried-glint era,
	# still smaller than a house, glint cube deleted.
	var chest := {}
	for piece in Structures.pieces("cache"):
		chest[String(piece["name"])] = piece
	check("buried glint cube deleted, not covered",
		not chest.has("cache_glint"))
	check("cache chest reads at ground level",
		chest.has("cache_chest")
		and (chest["cache_chest"]["size"] as Vector3).x
			>= 0.44)
	check("cache still smaller than homestead",
		Structures.height_of("cache")
			< Structures.height_of("homestead"))

	# Scene wiring: explored cache beacons with label,
	# icon, halo, pillar, sparkles; unexplored cache
	# country builds nothing; taken removes it.
	var scene = load("res://expedition.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var world = scene.world
	# Find a forest cache, reveal its ground, rebuild.
	var probe := Vector2i(-1, -1)
	var probe_kind := ""
	for y in range(80, 120):
		for x in range(4, 60):
			var pos := Vector2i(x, y)
			if Expedition.cache_at(pos) != "" \
					and Expedition.terrain_kind(pos) \
						== "forest":
				probe = pos
				probe_kind = Expedition.cache_at(pos)
				break
		if probe.x >= 0:
			break
	check("forest cache exists to probe", probe.x >= 0)
	world.reveal(probe, 3)
	scene._rebuild()
	await process_frame
	var beacon: Node3D = scene._dynamic.get_node_or_null(
		"CacheBeacon_%d_%d" % [probe.x, probe.y])
	check("explored forest cache beacons in scene",
		beacon != null)
	if beacon != null:
		check("beacon wears its kind and cell",
			String(beacon.get_meta("cache_kind"))
				== probe_kind
			and beacon.get_meta("cache_cell") == probe)
		var label: Label3D = beacon.get_node_or_null(
			"CacheLabel")
		check("beacon label names the cache",
			label != null
			and label.text == Beacon.label_for(probe_kind)
			and label.no_depth_test)
		var icon: Sprite3D = beacon.get_node_or_null(
			"CacheIcon")
		check("beacon icon painted and over trees",
			icon != null and icon.texture != null
			and icon.no_depth_test
			and float(icon.get_meta("base_y"))
				>= Beacon.BEACON_Y - 0.01)
		check("beacon halo pillar gem sparkles built",
			beacon.get_node_or_null("CacheHalo") != null
			and beacon.get_node_or_null("CachePillar")
				!= null
			and beacon.get_node_or_null("CacheGem") != null
			and beacon.get_node_or_null("CacheSparkle3")
				!= null)
	# Unexplored cache far away: no beacon node exists.
	var far := Vector2i(-1, -1)
	for y in range(0, Expedition.MAP_H):
		for x in range(0, Expedition.MAP_W):
			var pos := Vector2i(x, y)
			if Expedition.cache_at(pos) != "" \
					and not world.is_explored(pos):
				far = pos
				break
		if far.x >= 0:
			break
	check("unexplored cache builds no beacon",
		far.x >= 0
		and scene._dynamic.get_node_or_null(
			"CacheBeacon_%d_%d" % [far.x, far.y]) == null)
	# Taken: beacon retires on rebuild.
	world.caches_taken["%d,%d" % [probe.x, probe.y]] = true
	scene._rebuild()
	await process_frame
	check("taken cache beacon retires",
		scene._dynamic.get_node_or_null(
			"CacheBeacon_%d_%d" % [probe.x, probe.y])
			== null)
	check("scene tracks live beacons for animation",
		scene._cache_beacons.size() > 0)

	print("CACHELOVE %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
