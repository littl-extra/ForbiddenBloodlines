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
var _range_overlay: Node3D
var _pending_node_id := ""
var _resolved := false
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
	environment.background_color = Color(0.35, 0.55, 0.75)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 0.85)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	camera.position = Vector3(8.4, 7.4, 8.4)
	add_child(camera)
	camera.look_at(Vector3(3.5, 0, 2.5), Vector3.UP)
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
	_log_label = Label.new()
	_log_label.position = Vector2(30, 880)
	_log_label.size = Vector2(660, 230)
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
		battle.setup(gs.pending_battle["units"], 8, 6, gs.pending_battle["levels"])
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
	var levels := {Vector2i(3, 2): 1, Vector2i(4, 2): 2, Vector2i(4, 3): 1}
	battle.setup(Creatures.demo_squad(seed_value), 8, 6, levels)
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


func _process(delta: float) -> void:
	if battle.winner() != "":
		_resolve_pending()
		return
	if paused:
		return
	_timer += delta
	if _timer >= 0.9:
		_timer = 0.0
		_step()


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
			return Color(0.34, 0.54, 0.28)
		1:
			return Color(0.42, 0.58, 0.30)
		2:
			return Color(0.55, 0.52, 0.45)
		_:
			return Color(0.65, 0.62, 0.55)


func _rebuild_world() -> void:
	for child in _world.get_children():
		child.queue_free()
	_bodies.clear()
	# Ground slab under the grid.
	var slab := MeshInstance3D.new()
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(9.4, 0.4, 7.4)
	slab.mesh = slab_mesh
	slab.position = Vector3(3.5, -0.42, 2.5)
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.25, 0.35, 0.20)
	slab.material_override = slab_mat
	_world.add_child(slab)
	for y in range(battle.grid_h):
		for x in range(battle.grid_w):
			var pos := Vector2i(x, y)
			var level := battle.level_at(pos)
			var tile := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.94, 0.22 + 0.34 * float(level), 0.94)
			tile.mesh = mesh
			tile.position = Vector3(x, -0.11 + 0.17 * float(level), y)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = _tile_color(level, battle.fire_tiles().has(pos))
			tile.material_override = mat
			tile.name = "Tile_%d_%d" % [x, y]
			_world.add_child(tile)
	# Trees and rocks frame the field like an FFT map edge.
	for spot in [Vector3(-1.2, 0, -0.8), Vector3(8.2, 0, -0.6), Vector3(-1.0, 0, 6.2), Vector3(8.4, 0, 5.8), Vector3(3.5, 0, -1.4)]:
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
		body.scale = Vector3.ONE * 1.35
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
	if _range_overlay != null:
		_range_overlay.queue_free()
	_range_overlay = Node3D.new()
	_world.add_child(_range_overlay)
	if not order.is_empty() and battle.winner() == "":
		var actor: Dictionary = order[0]
		for pos in battle.reachable(actor):
			var tile := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.9, 0.06, 0.9)
			tile.mesh = mesh
			tile.position = Vector3(pos.x, 0.36 * float(battle.level_at(pos)) + 0.06, pos.y)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.25, 0.55, 1.0, 0.55)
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
		body.position = Vector3(u["pos"].x, 0.34 * float(level), u["pos"].y)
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
			plate.text = "%s %d/%d CT%d%s" % [u["name"], u["hp"], u["max_hp"], int(u["ct"]), flags]
			plate.modulate = Color(1.0, 0.88, 0.45) if flags != "" else Color.WHITE
	var winner := battle.winner()
	_title.text = "Forbidden Bloodlines  Nets %d  Turns %d%s" % [
		battle.nets, battle.turn_count,
		"  Squad wins." if winner == "player" else ("  Wild wins." if winner == "wild" else "")]
	var lines: Array = battle.log_lines.slice(maxi(0, battle.log_lines.size() - 7))
	_log_label.text = "\n".join(lines)
