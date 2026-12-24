extends Node3D
## Expedition map in 3D. Tap a tile to march the warband, stand on
## a node and Fight: the battle core runs the gambits, captures
## join the roster, wins claim nodes. End Day pays node yields,
## respawns dens, and risks raids on unguarded nodes.

const Expedition = preload("res://src/expedition.gd")
const Battle = preload("res://src/battle.gd")
const CreatureBody = preload("res://src/creature_body.gd")

var world = Expedition.new()
var _camera: Camera3D
var _world: Node3D
var _title: Label
var _status: Label
var _message := "Tap a tile to march. Stand on a den and Fight."
var _resource_bar: Label


func _ready() -> void:
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition != null:
		world = gs.expedition
	_build_stage()
	_build_ui()
	_rebuild()


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.15
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.38, 0.58, 0.80)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.82, 0.85)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)
	_camera = Camera3D.new()
	_camera.position = Vector3(9.6, 9.2, 9.6)
	add_child(_camera)
	_camera.look_at(Vector3(4.5, 0, 3.5), Vector3.UP)
	_world = Node3D.new()
	add_child(_world)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_title = Label.new()
	_title.position = Vector2(30, 24)
	_title.add_theme_font_size_override("font_size", 36)
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_title.add_theme_constant_override("shadow_offset_x", 2)
	_title.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_title)
	_status = Label.new()
	_status.position = Vector2(30, 850)
	_status.size = Vector2(660, 230)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 27)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_status)
	var bar := Panel.new()
	bar.position = Vector2(0, 1062)
	bar.size = Vector2(720, 64)
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.16, 0.24, 0.14, 0.92)
	bar_style.border_color = Color(0.72, 0.58, 0.28)
	bar_style.set_border_width_all(3)
	bar.add_theme_stylebox_override("panel", bar_style)
	layer.add_child(bar)
	_resource_bar = Label.new()
	_resource_bar.position = Vector2(24, 1076)
	_resource_bar.add_theme_font_size_override("font_size", 30)
	_resource_bar.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	layer.add_child(_resource_bar)
	_button(layer, "Fight", Vector2(30, 1140), func() -> void: _fight())
	_button(layer, "End day", Vector2(200, 1140), func() -> void:
		var gs = get_node_or_null("/root/GameState")
		var result: Dictionary = gs.end_day()["expedition"] if gs != null and gs.expedition == world else world.end_day()
		_message = "Day %d. Yields %s.%s" % [result["day"], str(result["yields"]),
			" Raided: %s." % ", ".join(result["raided"]) if not result["raided"].is_empty() else ""]
		_rebuild())
	_button(layer, "Net", Vector2(370, 1140), func() -> void:
		_message = "Crafted a net." if world.craft_net() else "Net needs 1 wood and 1 fiber from nodes."
		_rebuild())
	_button(layer, "Farm", Vector2(540, 1140), func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(150, 72)
	button.add_theme_font_size_override("font_size", 29)
	button.pressed.connect(on_press)
	layer.add_child(button)
	return button


func _input(event: InputEvent) -> void:
	var pressed := false
	var at := Vector2.ZERO
	if event is InputEventMouseButton and event.pressed:
		pressed = true
		at = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
		at = event.position
	if not pressed or at.y > 820.0:
		return
	var origin := _camera.project_ray_origin(at)
	var direction := _camera.project_ray_normal(at)
	if absf(direction.y) < 0.0001:
		return
	var t := -origin.y / direction.y
	if t < 0.0:
		return
	var hit := origin + direction * t
	var cell := Vector2i(floori(hit.x + 0.5), floori(hit.z + 0.5))
	var result: Dictionary = world.move_to(cell)
	if bool(result["ok"]):
		var node: Dictionary = world.node_at(cell)
		_message = "Marched. %s" % (node["name"] if not node.is_empty() else "Open ground.")
	else:
		_message = "Cannot march: %s." % result["reason"]
	_rebuild()


func _fight() -> void:
	var node: Dictionary = world.node_at(world.warband_pos)
	var gate: Dictionary = world.can_fight(node)
	if not bool(gate["ok"]):
		_message = gate["reason"] + "."
		_rebuild()
		return
	var battle = Battle.new()
	battle.set_seed(1000 + world.day * 131 + world.roster.size() * 17)
	battle.nets = int(world.inventory["net"])
	var levels := {}
	if node["kind"] == "stronghold" and node["id"] == "stronghold_wall":
		levels = {Vector2i(6, 1): 2, Vector2i(6, 5): 2, Vector2i(7, 3): 3}
	battle.setup(world.battle_roster(node), 8, 6, levels)
	var guard := 0
	while battle.winner() == "" and guard < 300:
		var actor := battle.next_actor()
		if actor == "":
			break
		battle.act(actor)
		guard += 1
	world.inventory["net"] = battle.nets
	var captured: Array = []
	var dead_wild := 0
	for unit in battle.units:
		if bool(unit["captured"]):
			captured.append(unit)
		elif bool(unit["wild"]) and bool(unit["dead"]):
			dead_wild += 1
		elif not bool(unit["wild"]) and bool(unit["ko"]):
			for creature in world.roster:
				if creature["id"] == unit["id"]:
					creature["ko_days"] = 1
	var won := battle.winner() == "player"
	var result: Dictionary = world.resolve_battle(node, won, captured, dead_wild)
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition == world:
		gs.save_game()
	_message = "%s at %s. Captured %d, meat %d.%s" % [
		"Won" if won else "Lost", node["name"], captured.size(), dead_wild,
		" Claimed." if bool(result["claimed"]) else ""]
	_rebuild()


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	instance.material_override = mat
	parent.add_child(instance)


func _cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	instance.mesh = mesh
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	instance.material_override = mat
	parent.add_child(instance)


func _rebuild() -> void:
	for child in _world.get_children():
		child.queue_free()
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			var pos := Vector2i(x, y)
			var cost: int = world.terrain_cost(pos)
			var color := Color(0.34, 0.52, 0.27) if cost == 1 else Color(0.30, 0.42, 0.30)
			if (x + y) % 2 == 0:
				color = color.lightened(0.05)
			_box(_world, Vector3(x, -0.08, y), Vector3(0.96, 0.16, 0.96), color)
	# HoMM dressing: dirt road west to east, river south, forest
	# clumps and mountains north. Terrain variety carries the map.
	for x in range(Expedition.MAP_W):
		_box(_world, Vector3(x, 0.01, 4), Vector3(0.98, 0.05, 0.55), Color(0.62, 0.50, 0.34))
	for x in range(Expedition.MAP_W):
		_box(_world, Vector3(x, 0.01, 7), Vector3(0.98, 0.05, 0.8), Color(0.20, 0.42, 0.72))
	for spot in [Vector2(0, 0), Vector2(2, 0), Vector2(5, 0), Vector2(7, 0), Vector2(0, 2), Vector2(9, 2), Vector2(5, 6), Vector2(9, 6)]:
		_cone(_world, Vector3(spot.x, 0.55, spot.y), 0.42, 1.1, Color(0.20, 0.42, 0.22))
		_box(_world, Vector3(spot.x, 0.12, spot.y), Vector3(0.14, 0.3, 0.14), Color(0.40, 0.28, 0.18))
	for spot in [Vector2(1, 0), Vector2(6, 0), Vector2(8, 0)]:
		_cone(_world, Vector3(spot.x, 0.7, spot.y - 0.3), 0.6, 1.4, Color(0.55, 0.52, 0.48))
	for node in world.nodes:
		var pos: Vector2i = node["pos"]
		var base := Vector3(pos.x, 0, pos.y)
		var claimed := bool(node["claimed"])
		var raided := bool(node["raided"])
		var tint := Color(0.85, 0.65, 0.25) if claimed else Color(0.55, 0.45, 0.40)
		if raided:
			tint = Color(0.75, 0.25, 0.20)
		match String(node["kind"]):
			"homestead":
				_box(_world, base + Vector3(0, 0.35, 0), Vector3(0.7, 0.7, 0.7), Color(0.65, 0.5, 0.35))
				_cone(_world, base + Vector3(0, 0.95, 0), 0.55, 0.5, Color(0.55, 0.3, 0.2))
			"den":
				_cone(_world, base + Vector3(0, 0.3, 0), 0.42, 0.6, tint.darkened(0.2))
				if int(node["respawn_days"]) <= 0 and not node["bloodlines"].is_empty():
					var preview = {"id": "preview_%s" % node["id"], "name": node["name"],
						"dominant": node["bloodlines"][0], "second": "", "parts": {}}
					var body := CreatureBody.build(preview)
					body.scale = Vector3.ONE * 0.85
					body.position = base + Vector3(0.18, 0.05, 0.18)
					_world.add_child(body)
			"farmstead":
				_box(_world, base + Vector3(0, 0.25, 0), Vector3(0.75, 0.5, 0.6), tint)
				_cone(_world, base + Vector3(0, 0.7, 0), 0.5, 0.4, Color(0.85, 0.7, 0.25))
			"sawmill":
				_box(_world, base + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7), tint)
				_cone(_world, base + Vector3(0, 0.85, 0), 0.4, 0.5, Color(0.3, 0.55, 0.3))
			"mine":
				_cone(_world, base + Vector3(0, 0.45, 0), 0.55, 0.9, tint.darkened(0.1))
			"stronghold":
				_box(_world, base + Vector3(0, 0.55, 0), Vector3(0.8, 1.1, 0.8), tint)
				_cone(_world, base + Vector3(0, 1.35, 0), 0.45, 0.5, Color(0.3, 0.28, 0.35))
			"spire":
				var spire_color := Color(0.75, 0.7, 0.95) if world.spire_unlocked() else Color(0.4, 0.4, 0.5)
				_cone(_world, base + Vector3(0, 1.1, 0), 0.5, 2.2, spire_color)
		var label := Label3D.new()
		label.text = node["name"]
		label.position = base + Vector3(0, 1.55, 0)
		label.font_size = 64
		label.pixel_size = 0.005
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color.WHITE
		label.outline_size = 10
		_world.add_child(label)
	# Warband marker: your lead creature, standing on its tile.
	if not world.roster.is_empty():
		var lead := CreatureBody.build(world.roster[0])
		lead.scale = Vector3.ONE * 1.35
		lead.position = Vector3(world.warband_pos.x, 0.05, world.warband_pos.y)
		_world.add_child(lead)
	_title.text = "Expedition  Day %d  Move %d" % [world.day, world.move_left]
	_status.text = "Roster %d creatures marching and working.\n%s" % [world.roster.size(), _message]
	_resource_bar.text = "Wood %d   Fiber %d   Stone %d   Nets %d   Cores %d   Catalysts %d   Day %d" % [
		world.inventory["wood"], world.inventory["fiber"], world.inventory["stone"],
		world.inventory["net"], world.inventory["heirloom_core"],
		world.inventory["pristine_catalyst"], world.day]
