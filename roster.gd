extends Node3D
## Monster cards. Painted frame, live 3D portrait turning on its
## plinth, stats as bars, four parts in their bloodline colors,
## signature, trait, bond, job and gambit program. One creature
## fills the card; arrows walk the roster.

const Screen = preload("res://src/screen_scale.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const GameState = preload("res://src/game_state.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")

var _index := 0
var _portrait_root: Node3D
var _card: Panel
var _labels: Array = []
var _toggle: Button
var _portrait_ko := false

## Reference portrait frame. Stretch aspect is expand, so a
## taller or wider phone grows the canvas past 720x1280; every
## control anchors to the edge it belongs to instead of
## floating at fixed pixels with void below it (audit 18).
const REF_W := 720.0
const REF_H := 1280.0


static func place(c: Control, anchor_l: float, anchor_t: float,
		anchor_r: float, anchor_b: float, off_l: float,
		off_t: float, off_r: float, off_b: float) -> void:
	c.anchor_left = anchor_l
	c.anchor_top = anchor_t
	c.anchor_right = anchor_r
	c.anchor_bottom = anchor_b
	c.offset_left = off_l
	c.offset_top = off_t
	c.offset_right = off_r
	c.offset_bottom = off_b



func _ready() -> void:
	_build_stage()
	_build_ui()
	_refresh()


## Android Back goes up a screen: to the map.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://expedition.tscn")


func _process(delta: float) -> void:
	# A knocked out portrait rests; it does not turn on its
	# plinth like a trophy while the card says wakes tomorrow.
	if _portrait_root and not _portrait_ko:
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
	place(label, 0.0, 0.0, 1.0, 0.0, pos.x, pos.y, -28, pos.y + 60)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	place(_card, 0.0, 1.0, 1.0, 1.0, 36, -720, -36, -80)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.09, 0.20, 0.96)
	style.border_color = Color(0.95, 0.78, 0.35)
	style.set_border_width_all(4)
	style.set_corner_radius_all(22)
	_card.add_theme_stylebox_override("panel", style)
	Screen.wide(_card, .5, 0, 1, 1, 0, 110, -24, -20)
	layer.add_child(_card)
	var prev := kit.button("<", {"variant": "primary"})
	place(prev, 0.0, 0.0, 0.0, 0.0, 24, 300, 108, 410)
	prev.add_theme_font_size_override("font_size", 52)
	prev.pressed.connect(func() -> void:
		_index -= 1
		_refresh())
	layer.add_child(prev)
	var next := kit.button(">", {"variant": "primary"})
	place(next, 1.0, 0.0, 1.0, 0.0, -108, 300, -24, 410)
	next.add_theme_font_size_override("font_size", 52)
	next.pressed.connect(func() -> void:
		_index += 1
		_refresh())
	Screen.wide(next, .5, 0, .5, 0, -108, 300, -24, 410)
	layer.add_child(next)
	var back := kit.button("Map", {"variant": "primary"})
	place(back, 1.0, 0.0, 1.0, 0.0, -180, 24, -30, 96)
	back.add_theme_font_size_override("font_size", 32)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://expedition.tscn"))
	layer.add_child(back)
	var title_btn := kit.button("Title", {"variant": "primary"})
	place(title_btn, 1.0, 0.0, 1.0, 0.0, -350, 24, -200, 96)
	title_btn.add_theme_font_size_override("font_size", 32)
	title_btn.pressed.connect(func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null:
			gs.return_to_title(get_tree())
		else:
			get_tree().change_scene_to_file("res://title.tscn"))
	layer.add_child(title_btn)
	_toggle = kit.button("Squad / Work", {"variant": "primary"})
	place(_toggle, 0.5, 1.0, 0.5, 1.0, -170, -70, 170, -6)
	_toggle.add_theme_font_size_override("font_size", 30)
	_toggle.pressed.connect(_toggle_assignment)
	Screen.wide(_toggle, .25, 1, .25, 1, -170, -90, 170, -26)
	layer.add_child(_toggle)
	get_viewport().size_changed.connect(_frame_body)
	_frame_body()


## Landscape puts the card on the right, so the body slides left.
func _frame_body() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		cam.h_offset = 3.0 if Screen.is_wide(
			get_viewport().get_visible_rect().size) else 0.0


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
		_portrait_ko = false
		if _toggle != null:
			_toggle.disabled = true
			_toggle.text = "Squad / Work"
		_label(_card, "No creatures yet. Capture one.", Vector2(24, 60), 34, Color.WHITE)
		return
	_index = wrapi(_index, 0, roster.size())
	var c: Dictionary = roster[_index]
	_portrait_ko = int(c.get("ko_days", 0)) > 0
	if _toggle != null:
		_toggle.disabled = _portrait_ko
		_toggle.text = "Knocked out" if _portrait_ko else "Squad / Work"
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
	_label(_card, title, Vector2(28, 18), 46, Color(1.0, 0.95, 0.82))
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
	_label(_card, sub, Vector2(28, 74), 29, accent.lightened(0.45))
	# Stat bars.
	var stats: Dictionary = c.get("stats", {})
	var caps := {"hp": 220, "power": 80, "guard": 40, "speed": 18, "poise": 140}
	var y := 122.0
	for key in ["hp", "power", "guard", "speed", "poise"]:
		var value := int(stats.get(key, 0))
		_label(_card, "%s %d" % [key.to_upper(), value], Vector2(28, y), 27, Color.WHITE)
		var bar_bg := Panel.new()
		place(bar_bg, 0.0, 0.0, 1.0, 0.0, 184, y + 8, -28, y + 28)
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.16, 0.16, 0.28)
		bg_style.set_corner_radius_all(8)
		bar_bg.add_theme_stylebox_override("panel", bg_style)
		_card.add_child(bar_bg)
		_labels.append(bar_bg)
		var bar := Panel.new()
		var frac := clampf(float(value) / float(caps[key]), 0.04, 1.0)
		# Fill fraction of the track at any card width: the right
		# anchor carries the fraction, offsets keep the ends true.
		place(bar, 0.0, 0.0, frac, 0.0, 184, y + 8, 184.0 - 212.0 * frac, y + 28)
		var bar_style := StyleBoxFlat.new()
		bar_style.bg_color = accent.lightened(0.15)
		bar_style.set_corner_radius_all(8)
		bar.add_theme_stylebox_override("panel", bar_style)
		_card.add_child(bar)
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
	_label(_card, "\n".join(part_lines), Vector2(28, y + 6), 28, Color(0.88, 0.92, 1.0))
	var trait_id := String(c.get("trait", ""))
	var trait_text := "Trait: %s" % Bloodlines.TRAITS.get(trait_id, "none yet")
	var gambits: Array = c.get("gambits", [])
	trait_text += "   Gambits: %d lines" % gambits.size()
	_label(_card, trait_text, Vector2(28, y + 175), 27, Color(1.0, 0.90, 0.65))
	var counter := _label(layer, "%d / %d" % [_index + 1, roster.size()], Vector2(320, 500), 30, Color(0.85, 0.85, 0.95))
	counter.name = "Counter"
	place(counter, 0.5, 0.0, 0.5, 0.0, -60, 500, 60, 560)
	Screen.wide(counter, .25, 0, .25, 0, -60, 540, 60, 600)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
