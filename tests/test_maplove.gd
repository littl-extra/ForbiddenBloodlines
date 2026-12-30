extends SceneTree
## Map love law (Micheal, 2026-12-25: map boring,
## bare). Pins src/map_terrain.gd pure tables and the
## expedition scene instancing: explored country rich
## with height, scattered decor, distinct terrain;
## fog honest, nothing unexplored leaks decor, height,
## hue, structures, caches, defenders, labels, icons.
## Positive controls everywhere: explored shows, so a
## gate that only ever hides proves nothing.

const Terrain = preload("res://src/map_terrain.gd")
const Expedition = preload("res://src/expedition.gd")
const Structures = preload("res://src/map_structures.gd")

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
	print("MAPLOVE %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)


func _first_of_kind(kind: String) -> Vector2i:
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			if Expedition.terrain_kind(
					Vector2i(x, y)) == kind:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _run() -> void:
	# Fog gate truth table with positive control.
	check("explored decor shows",
		Terrain.decor_shown(true))
	check("unexplored decor never shows",
		not Terrain.decor_shown(false))

	# Height read: hill proud, river and bog low,
	# road level for feet and structures.
	var hill := _first_of_kind("hill")
	var river := _first_of_kind("river")
	var bog := _first_of_kind("bog")
	var road := _first_of_kind("road")
	var forest := _first_of_kind("forest")
	var grass := _first_of_kind("grass")
	check("every terrain kind exists in country",
		hill.x >= 0 and river.x >= 0 and bog.x >= 0
		and road.x >= 0 and forest.x >= 0
		and grass.x >= 0)
	check("hill stands proud of grass",
		Terrain.height_of(hill) > 0.18
		and Terrain.height_of(hill)
			> Terrain.height_of(grass))
	check("river sits low in its bed",
		Terrain.height_of(river) < -0.08)
	check("bog sits low and wet",
		Terrain.height_of(bog) < 0.0
		and Terrain.height_of(bog)
			> Terrain.height_of(river))
	check("road stays level",
		Terrain.height_of(road) == 0.0)

	# Terrain colors distinct at a glance, fog uniform.
	var colors := {}
	for kind in ["river", "road", "forest", "bog",
			"hill", "grass"]:
		colors[kind] = Terrain.color_of(
			_first_of_kind(kind))
	var distinct := true
	var kinds := colors.keys()
	for i in range(kinds.size()):
		for j in range(i + 1, kinds.size()):
			var a: Color = colors[kinds[i]]
			var b: Color = colors[kinds[j]]
			if absf(a.r - b.r) + absf(a.g - b.g) \
					+ absf(a.b - b.b) < 0.08:
				distinct = false
	check("six terrain colors read apart", distinct)
	check("river reads blue",
		colors["river"].b > colors["river"].r + 0.2)
	check("fog ground is one uniform color",
		Terrain.fog_color() == Terrain.fog_color()
		and Terrain.fog_color() != colors["river"]
		and Terrain.fog_color() != colors["forest"])

	# Decor truth per terrain: trees forest, pools bog,
	# ruts road along its direction, node hexes clear.
	var forest_decor := Terrain.decor_for(forest, false)
	var trees := 0
	for piece in forest_decor:
		if String(piece["mesh"]) in ["pine", "round"]:
			trees += 1
	check("forest wears scattered trees", trees >= 2)
	check("node hex decor stays clear",
		Terrain.decor_for(forest, true).is_empty())
	var bog_meshes := {}
	for piece in Terrain.decor_for(bog, false):
		bog_meshes[String(piece["mesh"])] = true
	check("bog pools and reeds",
		bog_meshes.has("pool") and bog_meshes.has("reed"))
	var road_decor := Terrain.decor_for(road, false,
		Vector2(0, 1))
	var ruts := 0
	var rut_rot := 0.0
	for piece in road_decor:
		if String(piece["mesh"]) == "rut":
			ruts += 1
			rut_rot = float(piece["rot_y"])
	check("road wears two ruts", ruts == 2)
	check("ruts run along road direction",
		absf(absf(rut_rot) - PI / 2.0) < 0.01)
	var river_meshes := {}
	for piece in Terrain.decor_for(river, false):
		river_meshes[String(piece["mesh"])] = true
	check("river banks stone and sparkle",
		river_meshes.has("stone")
		and river_meshes.has("pool"))
	# Scatter, not rows: offsets differ hex to hex and
	# stay inside the hex.
	var scatter_ok := true
	var seen := {}
	for x in range(20, 60):
		var pos := Vector2i(x, 90)
		if Expedition.terrain_kind(pos) != "forest":
			continue
		for piece in Terrain.decor_for(pos, false):
			var offset: Vector3 = piece["offset"]
			if Vector2(offset.x, offset.z).length() > 0.52:
				scatter_ok = false
			seen["%.3f,%.3f" % [offset.x, offset.z]] = true
	check("decor scatter stays inside hex", scatter_ok)
	check("decor scatter is not rows", seen.size() > 12)
	# Decor families all instanced by the scene table.
	var families_ok := true
	for kind in ["forest", "hill", "bog", "river",
			"road", "grass"]:
		for piece in Terrain.decor_for(
				_first_of_kind(kind), false):
			if String(piece["mesh"]) \
					not in Terrain.DECOR_MESHES:
				families_ok = false
	check("every decor mesh family is declared",
		families_ok)

	# Structure accents: aprons root landmarks, cache
	# shrank below house scale, height identity held.
	for kind in Structures.KINDS:
		if kind == "cache":
			continue
		var has_apron := false
		for piece in Structures.pieces(kind):
			if String(piece["name"]) == "ground_apron":
				has_apron = true
		check(kind + " stands on a ground apron",
			has_apron)
	check("cache chest smaller than house body",
		Structures.height_of("cache")
			< Structures.height_of("homestead"))
	check("spire still tallest, den still lowest",
		Structures.height_of("spire")
			> Structures.height_of("stronghold")
		and Structures.height_of("den")
			< Structures.height_of("homestead"))

	# Scene instancing: born fogged, explored dressed.
	var scene = load("res://expedition.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check("map tiles and fog instanced whole country",
		scene._tile_mm.instance_count == 40000
		and scene._fog_mm.instance_count == 40000)
	var decor_total := 0
	for family in scene._decor_mm:
		decor_total += scene._decor_mm[family].instance_count
	check("decor instanced only for explored country",
		decor_total > 20 and decor_total < 5000)
	# Paint mechanism state: MultiMesh instance data is
	# GPU-side headless, so pins read the diff set the
	# painter owns. Renders prove the visual; these pins
	# prove only explored hexes ever enter the paint.
	var probe := Vector2i(-1, -1)
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			var pos := Vector2i(x, y)
			if not scene.world.is_explored(pos) \
					and Expedition.terrain_kind(pos) \
						== "forest":
				probe = pos
				break
		if probe.x >= 0:
			break
	var probe_index := probe.y * Expedition.MAP_W + probe.x
	var home_index := 100 * Expedition.MAP_W + 8
	check("painted set is exactly explored country",
		scene._painted_explored.size()
			== scene.world.explored.size()
		and scene._painted_explored.has(home_index)
		and not scene._painted_explored.has(probe_index))
	check("unexplored ground height fog flat",
		scene.ground_y(probe) == 0.0
		and Terrain.height_of(probe) != 0.0)
	# Decor instances exist only for painted hexes:
	# fog country builds nothing, so nothing can leak.
	var decor_dressed := 0
	var decor_leak := 0
	for family in scene._decor_hex:
		for hex_index in scene._decor_hex[family]:
			if scene._painted_explored.has(hex_index):
				decor_dressed += 1
			else:
				decor_leak += 1
	check("explored decor dressed positive control",
		decor_dressed > 20)
	check("no decor instance belongs to fog",
		decor_leak == 0)
	# Reveal diff positive control: new ground enters
	# paint exactly once, height wakes with it.
	var before_painted: int = scene._painted_explored.size()
	scene.world.explored["%d,%d" % [probe.x, probe.y]] = true
	scene._paint_tiles()
	check("reveal paints new hex exactly once",
		scene._painted_explored.size()
			== before_painted + 1
		and scene._painted_explored.has(probe_index))
	check("revealed ground height wakes",
		scene.ground_y(probe)
			== Terrain.height_of(probe))
	scene._paint_tiles()
	check("repaint without reveal paints nothing",
		scene._painted_explored.size()
			== before_painted + 1)
	# Structures, labels, icons only where shown: fresh
	# map shows homestead, never the far stronghold.
	var shown_names := {}
	for child in scene._dynamic.get_children():
		shown_names[String(child.name)] = true
	check("homestead structure shows at home",
		shown_names.has("Structure_homestead"))
	check("unexplored stronghold never shows",
		not shown_names.has("Structure_stronghold"))
	check("unexplored spire never shows",
		not shown_names.has("Structure_spire"))
	var label_leak := false
	for child in scene._dynamic.get_children():
		if String(child.name).begins_with("NodeIcon_") \
				and String(child.name) \
					!= "NodeIcon_homestead":
			label_leak = true
	check("node icons only on shown nodes",
		not label_leak)
	# Bottom bar: one panel carries chips and buttons.
	check("resource chips ride the bottom bar panel",
		scene._resource_bar.get_parent()
			== scene._action_bar)
	check("fight button rides the bottom bar panel",
		scene._fight_button.get_parent()
			== scene._action_bar)
	scene._layout_bar(true)
	check("landscape bar one row chips left buttons right",
		scene._resource_bar.offset_right
			< scene._fight_button.offset_left)
	scene._layout_bar(false)
	check("portrait bar stacks chips over buttons",
		scene._resource_bar.offset_bottom <= 88)
	# Chips stand clear of buttons (2026-12-30
	# watchdog): the landscape one row left 500px for
	# chips, so Stone (the fourth chip) slid behind
	# Fight, and six chips overflowed portrait too.
	# Past one row the bar stacks like portrait, and
	# portrait chips shrink to fit their row; the
	# three-chip one row above is the control.
	scene.world.inventory["stone"] = 6
	scene.world.inventory["heirloom_core"] = 2
	scene.world.inventory["pristine_catalyst"] = 1
	scene._layout_bar(true)
	var stacked_clear: bool = \
		scene._action_bar.offset_top == -176 \
		and scene._resource_bar.offset_bottom <= 88 \
		and scene._resource_bar.get_child_count() == 6
	scene._layout_bar(false)
	var chips_width := 0.0
	for chip in scene._resource_bar.get_children():
		chips_width += chip.get_combined_minimum_size().x
	chips_width += float(scene._resource_bar
		.get_theme_constant("separation")) \
		* float(scene._resource_bar.get_child_count() - 1)
	var portrait_fits: bool = chips_width <= 690.0 \
		and scene._resource_bar.get_child_count() == 6
	scene.world.inventory["stone"] = 0
	scene.world.inventory["heirloom_core"] = 0
	scene.world.inventory["pristine_catalyst"] = 0
	scene._layout_bar(true)
	check("resource chips stand clear of buttons",
		stacked_clear and portrait_fits
		and scene._resource_bar.offset_right
			< scene._fight_button.offset_left)
	scene._layout_bar(false)
	# Juice motion, pure: beacon bobs and spins, path
	# preview dots space evenly to destination, compass
	# arrow angles read screen directions.
	var Scene = load("res://expedition.gd")
	var pose_a: Dictionary = Scene.beacon_pose(0.0)
	var pose_b: Dictionary = Scene.beacon_pose(0.5)
	check("objective beacon bobs",
		absf(float(pose_a["y"]) - float(pose_b["y"])) > 0.05)
	check("objective beacon spins",
		float(pose_b["rot"]) > float(pose_a["rot"]))
	# Reduce motion settles the objective beacon like
	# the cache beacons; a junk clock holds still too.
	var pose_still: Dictionary = Scene.beacon_pose(0.5, true)
	check("objective beacon settles under reduce motion",
		float(pose_still["y"]) == 2.05
		and float(pose_still["rot"]) == 0.0
		and float(Scene.beacon_pose(NAN)["y"]) == 2.05)
	var preview: Array = Scene.path_preview_points(
		[Vector3.ZERO, Vector3(2, 0, 0)], 0.5)
	check("path preview dots reach destination",
		preview.size() == 4
		and preview[preview.size() - 1] == Vector3(2, 0, 0))
	check("path preview junk stays empty",
		Scene.path_preview_points([]).is_empty()
		and Scene.path_preview_points(
			[Vector3.ZERO], 0.0).is_empty())
	# A full day's road march outruns the 48-dot pool at
	# authored spacing, so the preview used to stop short
	# of the destination it was promising. Spacing widens
	# to fit the pool; the last dot is the destination.
	var long_preview: Array = Scene.path_preview_points(
		[Vector3.ZERO, Vector3(29.1, 0, 0)], 0.45, 48)
	check("long path preview fits pool, reaches destination",
		long_preview.size() <= 48
		and long_preview.size() > 40
		and long_preview[long_preview.size() - 1]
			== Vector3(29.1, 0, 0))
	check("path preview cap junk stays honest",
		Scene.path_preview_points(
			[Vector3.ZERO, Vector3(2, 0, 0)], 0.5, 0).is_empty()
		and Scene.path_preview_points(
			[Vector3.ZERO, Vector3(2, 0, 0)], 0.5, 1)
			== [Vector3(2, 0, 0)])
	check("compass arrow points right at rest",
		absf(Scene.arrow_angle(Vector3.RIGHT,
			Vector3(0, 0, -1), Vector3.RIGHT)) < 0.01)
	check("compass arrow points up screen forward",
		absf(Scene.arrow_angle(Vector3.RIGHT,
			Vector3(0, 0, -1), Vector3(0, 0, -1))
			+ PI / 2.0) < 0.01)
	check("canopy decor sways in wind shader",
		Scene.decor_shader_code("pine").contains("TIME")
		and Scene.decor_shader_code("reed").contains("sway"))
	check("pool water shimmers",
		Scene.decor_shader_code("pool").contains("shimmer"))
	check("rock decor stays still plain",
		Scene.decor_shader_code("rock") == "")
	# Scene juice wiring: asking a march lights the
	# dotted preview, cancelling clears it.
	scene._ask_march(Vector2i(14, 100))
	var dots_on := 0
	for dot in scene._path_dots:
		if dot.visible:
			dots_on += 1
	check("march ask lights path preview dots",
		dots_on > 4)
	scene._pending_cell = Vector2i(-1, -1)
	scene._sync_marker()
	var dots_off := 0
	for dot in scene._path_dots:
		if dot.visible:
			dots_off += 1
	check("march cancel clears path preview",
		dots_off == 0)
	# Behavioral: asking a full day's march (30 road hexes
	# east) lights every preview dot the pool can show and
	# the last one stands on the destination hex.
	scene._ask_march(Vector2i(38, 100))
	var long_on := 0
	for dot in scene._path_dots:
		if dot.visible:
			long_on += 1
	var dest: Vector3 = scene.hex_to_world(Vector2i(38, 100))
	var last_base: Vector3 = scene._path_dot_bases[
		scene._path_dot_bases.size() - 1] \
		if not scene._path_dot_bases.is_empty() else Vector3.ZERO
	check("full day march preview reaches destination hex",
		long_on == scene._path_dot_bases.size()
		and long_on <= scene._path_dots.size()
		and absf(last_base.x - dest.x) < 0.01
		and absf(last_base.z - dest.z) < 0.01)
	scene._cancel_march()
	# Default camera closer than the old bare read.
	check("default zoom reads country not fog field",
		scene._cam_zoom < 1.4)
	# Empty den and sealed Spire say so on the map: the
	# missing defender and dim crystal were the only
	# reads, name and icon never changed. Plain state
	# line under the name, icon dimmed, stocked/open
	# nodes carry neither (positive control).
	check("empty den state counts respawn",
		Structures.state_line({"kind": "den",
			"respawn_days": 2}, false)
			== "Empty - wild back in 2 days")
	check("empty den state says tomorrow at one",
		Structures.state_line({"kind": "den",
			"respawn_days": 1}, false)
			== "Empty - wild back tomorrow")
	check("stocked den carries no state line",
		Structures.state_line({"kind": "den",
			"respawn_days": 0}, false) == "")
	check("sealed spire names its earn source",
		Structures.state_line({"kind": "spire"}, false)
			== "Sealed - claim both strongholds")
	check("open spire carries no state line",
		Structures.state_line({"kind": "spire"}, true) == "")
	check("other nodes carry no state line",
		Structures.state_line({"kind": "mine"}, false) == ""
		and Structures.state_line({}, false) == "")
	scene.world.reveal(Vector2i(13, 100), 4)
	scene.world.reveal(Vector2i(188, 100), 4)
	scene.world.node_by_id("den_briar")["respawn_days"] = 2
	scene._rebuild()
	var state_texts := {}
	var icon_dims := {}
	for child in scene._dynamic.get_children():
		var child_name := String(child.name)
		if child_name.begins_with("NodeState_"):
			state_texts[child_name] = String(child.text)
		if child_name.begins_with("NodeIcon_"):
			icon_dims[child_name] = child.modulate.r
	check("empty den label stands on map",
		String(state_texts.get("NodeState_den_briar", ""))
			== "Empty - wild back in 2 days")
	check("sealed spire label stands on map",
		String(state_texts.get("NodeState_spire", ""))
			== "Sealed - claim both strongholds")
	check("empty and sealed icons dim",
		float(icon_dims.get("NodeIcon_den_briar", 1.0)) < 0.8
		and float(icon_dims.get("NodeIcon_spire", 1.0)) < 0.8)
	scene.world.node_by_id("den_briar")["respawn_days"] = 0
	for node in scene.world.nodes:
		if String(node["kind"]) == "stronghold":
			node["claimed"] = true
	scene._rebuild()
	var state_after := 0
	var icon_after := {}
	for child in scene._dynamic.get_children():
		var child_name := String(child.name)
		if child_name.begins_with("NodeState_"):
			state_after += 1
		if child_name.begins_with("NodeIcon_"):
			icon_after[child_name] = child.modulate.r
	check("stocked den and open spire drop state line",
		state_after == 0)
	check("stocked and open icons full bright",
		float(icon_after.get("NodeIcon_den_briar", 0.0)) > 0.99
		and float(icon_after.get("NodeIcon_spire", 0.0)) > 0.99)
	# Spire horizon against the fog law: destination
	# visible on the horizon (PROGRESSION), nothing
	# unexplored shows. The painted plate Spire sits
	# behind the fog field in the live frame, so the
	# horizon read is its own gated silhouette: spire
	# only, unexplored only, camera still west of it.
	# No name, icon, state, or ground leaks with it.
	check("horizon shows for unexplored spire west of it",
		Structures.horizon_shown(
			{"kind": "spire", "claimed": false},
			false, false))
	check("horizon hides once spire ground is explored",
		not Structures.horizon_shown(
			{"kind": "spire", "claimed": false},
			true, false))
	check("horizon hides east of the spire",
		not Structures.horizon_shown(
			{"kind": "spire", "claimed": false},
			false, true))
	check("horizon is spire only, never other nodes",
		not Structures.horizon_shown(
			{"kind": "stronghold", "claimed": false},
			false, false)
		and not Structures.horizon_shown({}, false, false))
	check("sealed horizon dimmer than open horizon",
		Structures.horizon_tint(false).a
			< Structures.horizon_tint(true).a
		and Structures.horizon_tint(false).get_luminance()
			< Structures.horizon_tint(true).get_luminance())
	# Behavioral: unexplore the spire and reseal it;
	# the silhouette stands dim, eats no taps, and
	# carries no words. Claiming both strongholds
	# brightens it; exploring its ground or panning
	# east past it hides it (positive controls above).
	scene.world.explored.erase("188,100")
	for node in scene.world.nodes:
		if String(node["kind"]) == "stronghold":
			node["claimed"] = false
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._rebuild()
	scene._apply_camera()
	check("horizon silhouette stands while spire fogged",
		scene._spire_horizon != null
		and scene._spire_horizon.visible)
	check("horizon eats no taps and carries no words",
		scene._spire_horizon.mouse_filter
			== Control.MOUSE_FILTER_IGNORE
		and scene._spire_horizon.get_child_count() == 0)
	var sealed_alpha: float = scene._spire_horizon.modulate.a
	for node in scene.world.nodes:
		if String(node["kind"]) == "stronghold":
			node["claimed"] = true
	scene._rebuild()
	check("open horizon brightens over sealed",
		scene._spire_horizon.visible
		and scene._spire_horizon.modulate.a > sealed_alpha)
	scene._cam_target = scene.hex_to_world(Vector2i(195, 100))
	scene._apply_camera()
	check("panning east past spire hides horizon",
		not scene._spire_horizon.visible)
	scene._cam_target = scene.hex_to_world(Vector2i(8, 100))
	scene._apply_camera()
	check("panning back west restores horizon",
		scene._spire_horizon.visible)
	scene.world.reveal(Vector2i(188, 100), 3)
	scene._rebuild()
	check("explored spire ground hides horizon",
		not scene._spire_horizon.visible)
	scene.queue_free()
