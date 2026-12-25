extends Node3D
## Slice 1 auto-battle, in 3D. Everything is 3D: tile grid with
## real height, creature bodies wearing their parts, gambits
## driving. This scene only draws src/battle.gd; the core is pure
## data underneath. Pause, step, restart, Keep, Farm.

const Battle = preload("res://src/battle.gd")
const Creatures = preload("res://src/creatures.gd")
const CreatureBody = preload("res://src/creature_body.gd")

var battle = Battle.new()
var paused := false
var _round := 0
var _timer := 0.0
var _pause_button: Button
var _title: Label
var _log_label: Label
var _timeline: Label
var _card: Label
var _range_overlay: Node3D
var _pending_node_id := ""
var _camera: Camera3D
var _cam_target := Vector3(0, 0, -0.3)
var _cam_offset := Vector3(5.7, 6.8, 6.0)
var _cam_zoom := 1.0
var _dragging := false
var _resolved := false
var auto_mode := false
var _auto_button: Button
var _world: Node3D
var _bodies: Dictionary = {}


func _ready() -> void:
	_build_stage()
	_build_ui()
	_restart()


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.15
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.45, 0.65, 0.85)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 0.85)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_apply_camera()
	_world = Node3D.new()
	add_child(_world)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_title = Label.new()
	_title.position = Vector2(30, 24)
	_title.add_theme_font_size_override("font_size", 34)
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_title.add_theme_constant_override("shadow_offset_x", 2)
	_title.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_title)
	_timeline = Label.new()
	_timeline.position = Vector2(30, 150)
	_timeline.size = Vector2(660, 60)
	_timeline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_timeline.add_theme_font_size_override("font_size", 26)
	_timeline.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_timeline.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_timeline.add_theme_constant_override("shadow_offset_x", 2)
	_timeline.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_timeline)
	var card_panel := Panel.new()
	card_panel.position = Vector2(356, 716)
	card_panel.size = Vector2(334, 150)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.10, 0.12, 0.20, 0.88)
	card_style.border_color = Color(0.72, 0.58, 0.28)
	card_style.set_border_width_all(3)
	card_panel.add_theme_stylebox_override("panel", card_style)
	layer.add_child(card_panel)
	_card = Label.new()
	_card.position = Vector2(376, 730)
	_card.size = Vector2(300, 126)
	_card.add_theme_font_size_override("font_size", 27)
	_card.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	layer.add_child(_card)
	_log_label = Label.new()
	_log_label.position = Vector2(30, 900)
	_log_label.size = Vector2(660, 220)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.add_theme_font_size_override("font_size", 24)
	_log_label.add_theme_color_override("font_color", Color.WHITE)
	_log_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_log_label.add_theme_constant_override("shadow_offset_x", 2)
	_log_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_log_label)
	_pause_button = _button(layer, "Pause", Vector2(30, 1140), func() -> void:
		paused = not paused
		_pause_button.text = "Resume" if paused else "Pause")
	_button(layer, "Step", Vector2(200, 1140), func() -> void: _step())
	_button(layer, "Restart", Vector2(370, 1140), func() -> void: _restart())
	_button(layer, "Keep", Vector2(540, 1140), func() -> void: _toggle_keep())
	# Manual orders row. Hands first; Auto is the earned layer.
	_button(layer, "Head", Vector2(30, 1040), func() -> void: _order("head"))
	_button(layer, "Tail", Vector2(200, 1040), func() -> void: _order("tail"))
	_button(layer, "Net", Vector2(370, 1040), func() -> void: _order("net"))
	_auto_button = _button(layer, "Auto: off", Vector2(540, 1040), func() -> void:
		auto_mode = not auto_mode
		_auto_button.text = "Auto: on" if auto_mode else "Auto: off")
	_button(layer, "Farm", Vector2(540, 24), func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))
	_button(layer, "Lab", Vector2(370, 24), func() -> void:
		get_tree().change_scene_to_file("res://fusion_lab.tscn"))
	_button(layer, "Map", Vector2(200, 24), func() -> void:
		_resolve_pending()
		get_tree().change_scene_to_file("res://expedition.tscn"))


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(150, 72)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(on_press)
	layer.add_child(button)
	return button


func _restart() -> void:
	var gs = get_node_or_null("/root/GameState")
	if gs != null and not gs.pending_battle.is_empty() and _pending_node_id == "":
		_pending_node_id = String(gs.pending_battle["node_id"])
		battle = Battle.new()
		battle.set_seed(1000 + gs.expedition.day * 131 + gs.roster().size() * 17)
		battle.nets = int(gs.inventory["net"])
		battle.setup(gs.pending_battle["units"], 9, 12, gs.pending_battle["levels"])
		paused = false
		_resolved = false
		_rebuild_world()
		return
	# Every round reseeds: wild rolls and crits vary, so Restart is
	# a new fight, not a replay of the same loss.
	_round += 1
	var seed_value := 20261224 + _round * 7919 + int(Time.get_ticks_msec() % 100000)
	battle = Battle.new()
	battle.set_seed(seed_value)
	battle.nets = 3
	var levels := Battle.generate_levels(seed_value, 9, 12)
	battle.setup(Creatures.demo_squad(seed_value), 9, 12, levels)
	paused = false
	if _pause_button:
		_pause_button.text = "Pause"
	_rebuild_world()


func _toggle_keep() -> void:
	for u in battle.units:
		if bool(u["wild"]) and battle.alive(u):
			u["keep"] = not bool(u["keep"])
			break
	_refresh()


func _resolve_pending() -> void:
	if _pending_node_id == "" or _resolved or battle.winner() == "":
		return
	_resolved = true
	var gs = get_node_or_null("/root/GameState")
	if gs == null:
		return
	gs.inventory["net"] = battle.nets
	var captured: Array = []
	var dead_wild := 0
	for unit in battle.units:
		if bool(unit["captured"]):
			captured.append(unit)
		elif bool(unit["wild"]) and bool(unit["dead"]):
			dead_wild += 1
		elif not bool(unit["wild"]) and bool(unit["ko"]):
			for creature in gs.roster():
				if creature["id"] == unit["id"]:
					creature["ko_days"] = 1
	var node: Dictionary = gs.expedition.node_by_id(_pending_node_id)
	gs.expedition.resolve_battle(node, battle.winner() == "player", captured, dead_wild)
	gs.pending_battle = {}
	gs.save_game()


func _apply_camera() -> void:
	_cam_target.x = clampf(_cam_target.x, -4.5, 4.5)
	_cam_target.z = clampf(_cam_target.z, -5.0, 5.0)
	_cam_zoom = clampf(_cam_zoom, 0.55, 1.7)
	_camera.position = _cam_target + _cam_offset * _cam_zoom
	_camera.look_at(_cam_target, Vector3.UP)


func _pan(relative: Vector2) -> void:
	var right := _camera.global_transform.basis.x
	right.y = 0
	right = right.normalized()
	var forward := -_camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var k := 0.012 * _cam_zoom
	_cam_target -= right * relative.x * k
	_cam_target += forward * relative.y * k
	_apply_camera()


func _input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		_cam_zoom /= event.factor
		_apply_camera()
	elif event is InputEventScreenTouch:
		_dragging = event.pressed and event.position.y < 1050.0
	elif event is InputEventScreenDrag and _dragging:
		_pan(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_zoom *= 0.9
			_apply_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_zoom *= 1.1
			_apply_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.position.y < 1050.0
	elif event is InputEventMouseButton and not event.pressed:
		_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		_pan(event.relative)


func _process(delta: float) -> void:
	if battle.winner() != "":
		_resolve_pending()
		return
	if paused:
		return
	if not auto_mode:
		var actor := battle.next_actor()
		if actor != "" and battle.unit(actor)["team"] == "player":
			return # your move, commander
	_timer += delta
	if _timer >= 0.9:
		_timer = 0.0
		_step()


func _order(kind: String) -> void:
	var actor := battle.next_actor()
	if actor == "" or battle.unit(actor)["team"] != "player":
		return
	battle.act(actor, kind)
	_refresh()


func _step() -> void:
	var actor := battle.next_actor()
	if actor != "":
		battle.act(actor)
	_refresh()


func _tile_color(level: int, fire: bool) -> Color:
	if fire:
		return Color(0.75, 0.32, 0.10)
	# FFT tiers: grass low, stone high, height reads at a glance.
	match level:
		0:
			return Color(0.36, 0.56, 0.29)
		1:
			return Color(0.42, 0.60, 0.31)
		2:
			return Color(0.48, 0.60, 0.34)
		_:
			return Color(0.62, 0.60, 0.52)


## Odd-r hex to world: odd rows shift half a hex east.
static func hex_to_world(pos: Vector2i, level: int = 0) -> Vector3:
	# Pointy-top hex, radius 0.56: width sqrt(3)*R, row pitch 1.5*R.
	# No mesh rotation; Godot's cylinder already points north-south,
	# flat sides meet, zero gaps.
	return Vector3(
		(float(pos.x) + 0.5 * float(pos.y & 1)) * 0.97 - 4.12,
		0.34 * float(level),
		float(pos.y) * 0.84 - 4.62)


func _rebuild_world() -> void:
	for child in _world.get_children():
		child.queue_free()
	_bodies.clear()
	# Ground slab under the grid.
	var slab := MeshInstance3D.new()
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(80.0, 0.4, 80.0)
	slab.mesh = slab_mesh
	slab.position = Vector3(0, -0.42, 0)
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.28, 0.44, 0.24)
	slab.material_override = slab_mat
	_world.add_child(slab)
	# Terrain apron: hexes run past the playable field to every
	# edge of the screen. No void, ever.
	for ay in range(-10, battle.grid_h + 10):
		for ax in range(-10, battle.grid_w + 10):
			if ax >= 0 and ay >= 0 and ax < battle.grid_w and ay < battle.grid_h:
				continue
			var apos := Vector2i(ax, ay)
			var alevel := 0
			var atop := hex_to_world(apos, alevel)
			var apron := MeshInstance3D.new()
			var apron_mesh := CylinderMesh.new()
			apron_mesh.top_radius = 0.56
			apron_mesh.bottom_radius = 0.58
			apron_mesh.height = 0.30 + 0.34 * float(alevel)
			apron_mesh.radial_segments = 6
			apron.mesh = apron_mesh
			apron.position = Vector3(atop.x, atop.y - apron_mesh.height / 2.0, atop.z)
			var apron_mat := StandardMaterial3D.new()
			apron_mat.albedo_color = Color(0.30, 0.47, 0.25).darkened(0.05 * float(absi(ax + ay) % 3))
			apron.material_override = apron_mat
			_world.add_child(apron)
	for y in range(battle.grid_h):
		for x in range(battle.grid_w):
			var pos := Vector2i(x, y)
			var level := battle.level_at(pos)
			var top := hex_to_world(pos, level)
			var cliff := MeshInstance3D.new()
			var cliff_mesh := CylinderMesh.new()
			cliff_mesh.top_radius = 0.56
			cliff_mesh.bottom_radius = 0.58
			cliff_mesh.height = 0.30 + 0.34 * float(level)
			cliff_mesh.radial_segments = 6
			cliff.mesh = cliff_mesh
			cliff.position = Vector3(top.x, top.y - cliff_mesh.height / 2.0, top.z)
			var cliff_mat := StandardMaterial3D.new()
			cliff_mat.albedo_color = Color(0.42, 0.36, 0.28).darkened(0.08 * float(level))
			cliff.material_override = cliff_mat
			_world.add_child(cliff)
			var tile := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.56
			mesh.bottom_radius = 0.56
			mesh.height = 0.09
			mesh.radial_segments = 6
			tile.mesh = mesh
			tile.position = Vector3(top.x, top.y - 0.02, top.z)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = _tile_color(level, battle.fire_tiles().has(pos))
			tile.material_override = mat
			tile.name = "Tile_%d_%d" % [x, y]
			_world.add_child(tile)
	# Trees and rocks frame the field like an FFT map edge.
	for spot in [Vector3(-5.2, 0, -4.6), Vector3(5.4, 0, -4.2), Vector3(-5.4, 0, 4.8), Vector3(5.6, 0, 4.4), Vector3(0.5, 0, -5.6), Vector3(-5.6, 0, 0.2)]:
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.09
		trunk_mesh.bottom_radius = 0.12
		trunk_mesh.height = 0.7
		trunk.mesh = trunk_mesh
		trunk.position = spot + Vector3(0, 0.35, 0)
		var trunk_mat := StandardMaterial3D.new()
		trunk_mat.albedo_color = Color(0.40, 0.28, 0.18)
		trunk.material_override = trunk_mat
		_world.add_child(trunk)
		var canopy := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.55
		cone.height = 1.3
		canopy.mesh = cone
		canopy.position = spot + Vector3(0, 1.3, 0)
		var canopy_mat := StandardMaterial3D.new()
		canopy_mat.albedo_color = Color(0.20, 0.42, 0.22)
		canopy.material_override = canopy_mat
		_world.add_child(canopy)
	for u in battle.units:
		var body := CreatureBody.build(u)
		body.scale = Vector3.ONE * 0.85
		_world.add_child(body)
		_bodies[u["id"]] = body
	_refresh()


func _refresh() -> void:
	# FFT readouts: CT timeline strip and blue move-range tiles
	# for whoever acts next.
	var order: Array = battle.units.filter(func(u): return battle.alive(u))
	order.sort_custom(func(a, b): return float(a["ct"]) > float(b["ct"]))
	var names: Array = []
	for u in order:
		names.append("%s %d" % [u["name"], int(u["ct"])])
	_timeline.text = "CT  " + "  >  ".join(names)
	if not order.is_empty():
		var actor_card: Dictionary = order[0]
		_card.text = "%s\n%s%s  Height %d\nHP %d/%d  CT %d" % [
			actor_card["name"], String(actor_card["dominant"]).capitalize(),
			("/" + String(actor_card["second"]).capitalize()) if String(actor_card.get("second", "")) != "" else "",
			battle.level_at(actor_card["pos"]),
			actor_card["hp"], actor_card["max_hp"], int(actor_card["ct"])]
	if _range_overlay != null:
		_range_overlay.queue_free()
	_range_overlay = Node3D.new()
	_world.add_child(_range_overlay)
	if not order.is_empty() and battle.winner() == "":
		var actor: Dictionary = order[0]
		for pos in battle.reachable(actor):
			var tile := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.50
			mesh.bottom_radius = 0.50
			mesh.height = 0.07
			mesh.radial_segments = 6
			tile.mesh = mesh
			tile.position = hex_to_world(pos, battle.level_at(pos)) + Vector3(0, 0.05, 0)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.30, 0.65, 1.0, 0.38)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tile.material_override = mat
			_range_overlay.add_child(tile)
	# Fire tiles recolor in place; bodies move to their grid cells.
	for pos in battle.fire_tiles():
		var tile := _world.get_node_or_null("Tile_%d_%d" % [pos.x, pos.y])
		if tile:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = _tile_color(battle.level_at(pos), true)
			tile.material_override = mat
	for u in battle.units:
		var body: Node3D = _bodies.get(u["id"])
		if body == null:
			continue
		body.visible = not bool(u["captured"])
		var level := battle.level_at(u["pos"])
		body.position = hex_to_world(u["pos"], level) + Vector3(0, 0.03, 0)
		var facing: Vector2i = u["facing"]
		body.rotation.y = -atan2(float(facing.y), float(facing.x))
		if u["ko"] or u["dead"]:
			body.rotation.z = PI / 2.2
		else:
			body.rotation.z = 0.0
		var plate := body.get_node_or_null("Nameplate") as Label3D
		if plate:
			var flags := ""
			if bool(u["keep"]):
				flags += " KEEP"
			if int(u["stun_turns"]) > 0:
				flags += " STUNNED"
			if u["ko"]:
				flags += " KO"
			plate.text = "%s %d/%d%s" % [u["name"], u["hp"], u["max_hp"], flags]
			plate.modulate = Color(1.0, 0.88, 0.45) if flags != "" else Color.WHITE
	var winner := battle.winner()
	_title.text = "Forbidden Bloodlines  Nets %d  Turns %d%s" % [
		battle.nets, battle.turn_count,
		"  Squad wins." if winner == "player" else ("  Wild wins." if winner == "wild" else "")]
	var lines: Array = battle.log_lines.slice(maxi(0, battle.log_lines.size() - 7))
	_log_label.text = "\n".join(lines)
