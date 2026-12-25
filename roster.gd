extends Node3D
## Monster cards. Painted frame, live 3D portrait turning on its
## plinth, stats as bars, four parts in their bloodline colors,
## signature, trait, bond, job and gambit program. One creature
## fills the card; arrows walk the roster.

const Bloodlines = preload("res://src/bloodlines.gd")
const GameState = preload("res://src/game_state.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")

var _index := 0
var _portrait_root: Node3D
var _card: Panel
var _labels: Array = []


func _ready() -> void:
	_build_stage()
	_build_ui()
	_refresh()


func _process(delta: float) -> void:
	if _portrait_root:
		_portrait_root.rotation.y += delta * 0.55


func _roster() -> Array:
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition != null:
		return gs.roster()
	return []


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.light_energy = 1.25
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 140, 0)
	rim.light_energy = 0.7
	rim.light_color = Color(0.75, 0.85, 1.0)
	add_child(rim)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.10, 0.09, 0.22)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.72, 0.85)
	environment.ambient_light_energy = 0.75
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.0, 6.4)
	add_child(camera)
	camera.look_at(Vector3(0, 0.85, 0), Vector3.UP)
	# Painted backdrop disc and plinth.
	var disc := MeshInstance3D.new()
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = 2.6
	disc_mesh.bottom_radius = 2.6
	disc_mesh.height = 0.08
	disc_mesh.radial_segments = 48
	disc.mesh = disc_mesh
	disc.position = Vector3(0, -0.05, 0)
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color(0.22, 0.18, 0.42)
	disc_mat.roughness = 0.6
	disc.material_override = disc_mat
	add_child(disc)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.45
	torus.outer_radius = 2.62
	ring.mesh = torus
	ring.position = Vector3(0, 0.02, 0)
	ring.rotation.x = PI / 2.0
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.95, 0.78, 0.35)
	ring_mat.metallic = 0.65
	ring_mat.roughness = 0.3
	ring.material_override = ring_mat
	add_child(ring)
	_portrait_root = Node3D.new()
	_portrait_root.position = Vector3(0, 1.05, 0)
	add_child(_portrait_root)


func _label(layer: Node, text: String, pos: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size = Vector2(620, 60)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(label)
	_labels.append(label)
	return label


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var kit = UiKit.new({"preset": "dark"})
	_card = Panel.new()
	_card.position = Vector2(36, 560)
	_card.size = Vector2(648, 640)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.09, 0.20, 0.96)
	style.border_color = Color(0.95, 0.78, 0.35)
	style.set_border_width_all(4)
	style.set_corner_radius_all(22)
	_card.add_theme_stylebox_override("panel", style)
	layer.add_child(_card)
	var prev := kit.button("<", {"variant": "primary"})
	prev.position = Vector2(24, 300)
	prev.size = Vector2(84, 110)
	prev.add_theme_font_size_override("font_size", 52)
	prev.pressed.connect(func() -> void:
		_index -= 1
		_refresh())
	layer.add_child(prev)
	var next := kit.button(">", {"variant": "primary"})
	next.position = Vector2(612, 300)
	next.size = Vector2(84, 110)
	next.add_theme_font_size_override("font_size", 52)
	next.pressed.connect(func() -> void:
		_index += 1
		_refresh())
	layer.add_child(next)
	var back := kit.button("Map", {"variant": "primary"})
	back.position = Vector2(540, 24)
	back.size = Vector2(150, 72)
	back.add_theme_font_size_override("font_size", 32)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://expedition.tscn"))
	layer.add_child(back)
	var title_btn := kit.button("Title", {"variant": "primary"})
	title_btn.position = Vector2(370, 24)
	title_btn.size = Vector2(150, 72)
	title_btn.add_theme_font_size_override("font_size", 32)
	title_btn.pressed.connect(func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null:
			gs.return_to_title(get_tree())
		else:
			get_tree().change_scene_to_file("res://title.tscn"))
	layer.add_child(title_btn)
	var toggle := kit.button("Squad / Work", {"variant": "primary"})
	toggle.position = Vector2(190, 1210)
	toggle.size = Vector2(340, 64)
	toggle.add_theme_font_size_override("font_size", 30)
	toggle.pressed.connect(_toggle_assignment)
	layer.add_child(toggle)


func _toggle_assignment() -> void:
	var roster := _roster()
	if roster.is_empty():
		return
	var gs = get_node_or_null("/root/GameState")
	var creature: Dictionary = roster[wrapi(_index, 0, roster.size())]
	if String(creature.get("assignment", "squad")) == "squad":
		gs.assign_to_work(creature["id"])
	else:
		gs.assign_to_squad(creature["id"])
	gs.save_game()
	_refresh()


func _refresh() -> void:
	for child in _portrait_root.get_children():
		child.queue_free()
	for label in _labels:
		label.queue_free()
	_labels.clear()
	var roster := _roster()
	var layer := get_child(get_child_count() - 1)
	if roster.is_empty():
		_label(layer, "No creatures yet. Capture one.", Vector2(60, 620), 34, Color.WHITE)
		return
	_index = wrapi(_index, 0, roster.size())
	var c: Dictionary = roster[_index]
	var body := CreatureBody.build(c, true)
	body.scale = Vector3.ONE * 1.35
	body.rotation.y = -0.6
	_portrait_root.add_child(body)
	var dominant := String(c.get("dominant", ""))
	var second := String(c.get("second", ""))
	var accent: Color = CreatureBody.COLORS.get(dominant, Color.WHITE)
	var style := _card.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = accent.lightened(0.35)
	var title := "%s  T%d" % [c["name"], int(c.get("tier", 1))]
	_label(layer, title, Vector2(64, 578), 46, Color(1.0, 0.95, 0.82))
	var blood: String = String(Bloodlines.NAMES.get(dominant, dominant))
	if second != "":
		blood += " / " + String(Bloodlines.NAMES.get(second, second))
	var species := String(c.get("species", ""))
	if species != "" and species != String(c["name"]):
		blood = species + "   " + blood
	var sig: Dictionary = Bloodlines.signature_for(dominant, second)
	var sub := "%s   bond %d/3   %s" % [blood, int(c.get("bond", 0)),
		GameState.state_word(c)]
	if not sig.is_empty():
		sub += "   " + String(sig["name"]) + (" FORBIDDEN" if bool(sig.get("forbidden", false)) else "")
	_label(layer, sub, Vector2(64, 634), 29, accent.lightened(0.45))
	# Stat bars.
	var stats: Dictionary = c.get("stats", {})
	var caps := {"hp": 220, "power": 80, "guard": 40, "speed": 18, "poise": 140}
	var y := 682.0
	for key in ["hp", "power", "guard", "speed", "poise"]:
		var value := int(stats.get(key, 0))
		_label(layer, "%s %d" % [key.to_upper(), value], Vector2(64, y), 27, Color.WHITE)
		var bar_bg := Panel.new()
		bar_bg.position = Vector2(220, y + 8)
		bar_bg.size = Vector2(400, 20)
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.16, 0.16, 0.28)
		bg_style.set_corner_radius_all(8)
		bar_bg.add_theme_stylebox_override("panel", bg_style)
		layer.add_child(bar_bg)
		_labels.append(bar_bg)
		var bar := Panel.new()
		bar.position = Vector2(220, y + 8)
		bar.size = Vector2(400.0 * clampf(float(value) / float(caps[key]), 0.04, 1.0), 20)
		var bar_style := StyleBoxFlat.new()
		bar_style.bg_color = accent.lightened(0.15)
		bar_style.set_corner_radius_all(8)
		bar.add_theme_stylebox_override("panel", bar_style)
		layer.add_child(bar)
		_labels.append(bar)
		y += 40.0
	# Parts in their own bloodline colors.
	var parts: Dictionary = c.get("parts", {})
	var part_lines: Array = []
	for slot in ["head", "limbs", "hide", "tail"]:
		var info: Dictionary = Bloodlines.part(String(parts.get(slot, "")))
		var reach := " reach %d" % int(info["reach"]) if info.has("reach") else ""
		part_lines.append("%s: %s (%s)%s" % [slot.capitalize(), info.get("name", "?"),
			Bloodlines.NAMES.get(String(info.get("bloodline", "")), "?"), reach])
	_label(layer, "\n".join(part_lines), Vector2(64, y + 6), 28, Color(0.88, 0.92, 1.0))
	var trait_id := String(c.get("trait", ""))
	var trait_text := "Trait: %s" % Bloodlines.TRAITS.get(trait_id, "none yet")
	var gambits: Array = c.get("gambits", [])
	trait_text += "   Gambits: %d lines" % gambits.size()
	_label(layer, trait_text, Vector2(64, y + 175), 27, Color(1.0, 0.90, 0.65))
	_label(layer, "%d / %d" % [_index + 1, roster.size()], Vector2(320, 500), 30, Color(0.85, 0.85, 0.95))
