extends Node3D
## Monster cards. Painted frame, live 3D portrait turning on its
## plinth, stats as bars, four parts in their bloodline colors,
## signature, trait, bond, job and gambit program. One creature
## fills the card; arrows walk the roster.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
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
var _card_dragging := false
var _card_spin := 0.0
var _frame: TextureRect

## Painted card frame zones, fractions of the frame image
## measured on the master: banner parchment y .06 to .15,
## portrait window x .12 to .88 and y .17 to .62, four part
## sockets centered y .672, stat panel y .73 to .96. Every
## card child anchors by these fractions, so portrait and
## landscape cards share one layout at two sizes.
const FRAME_PATH := "res://assets/cards/card_frame_window.webp"
const SOCKET_X := [0.197, 0.402, 0.602, 0.802]
const SOCKET_Y := 0.672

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
		# Swipe turns the creature (Micheal, 2026-12-25);
		# idle turntable resumes, spin decays.
		_portrait_root.rotation.y += delta * 0.55 + _card_spin
		_card_spin = lerpf(_card_spin, 0.0, clampf(delta * 3.0, 0, 1))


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
	disc_mesh.top_radius = 1.55
	disc_mesh.bottom_radius = 1.55
	disc_mesh.height = 0.08
	disc_mesh.radial_segments = 48
	disc.mesh = disc_mesh
	disc.position = Vector3(0, 0.40, 0)
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color(0.22, 0.18, 0.42)
	disc_mat.roughness = 0.6
	disc.material_override = disc_mat
	add_child(disc)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.42
	torus.outer_radius = 1.56
	ring.mesh = torus
	ring.position = Vector3(0, 0.47, 0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.95, 0.78, 0.35)
	ring_mat.metallic = 0.65
	ring_mat.roughness = 0.3
	ring.material_override = ring_mat
	add_child(ring)
	_portrait_root = Node3D.new()
	_portrait_root.position = Vector3(0, 0.60, 0)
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


## Place a card child by frame-zone fractions.
func _zone(c: Control, x0: float, y0: float, x1: float,
		y1: float) -> void:
	place(c, x0, y0, x1, y1, 0, 0, 0, 0)


## Font size at card scale: the landscape card is smaller,
## so its words step down instead of clipping their zones.
func _fs(base: int) -> int:
	var wide := Screen.is_wide(get_viewport().get_visible_rect().size)
	return int(round(float(base) * (0.76 if wide else 1.0)))


func _card_label(text: String, x0: float, y0: float, x1: float,
		y1: float, size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT,
		shadow := true) -> Label:
	var label := Label.new()
	label.text = text
	_zone(label, x0, y0, x1, y1)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.add_theme_font_size_override("font_size", _fs(size))
	label.add_theme_color_override("font_color", color)
	if shadow:
		label.add_theme_color_override("font_shadow_color",
			Color(0, 0, 0, 0.85))
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)
	_card.add_child(label)
	_labels.append(label)
	return label


func _card_icon(path: String, cx: float, cy: float,
		half_w: float, half_h: float, tint := Color.WHITE,
		tip := "") -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = load(path)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.modulate = tint
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tip != "":
		rect.mouse_filter = Control.MOUSE_FILTER_STOP
		rect.tooltip_text = tip
	_zone(rect, cx - half_w, cy - half_h, cx + half_w, cy + half_h)
	_card.add_child(rect)
	_labels.append(rect)
	return rect



func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var kit = UiKit.new({"preset": "dark"})
	_card = Panel.new()
	# The painted frame is the card: 640x910 portrait, the
	# same 0.703 aspect at 488x694 on the landscape right.
	place(_card, 0.5, 0.0, 0.5, 0.0, -320, 196, 320, 1106)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Screen.wide(_card, 1, 0, 1, 0, -512, 20, -24, 714)
	layer.add_child(_card)
	_frame = TextureRect.new()
	_frame.texture = load(FRAME_PATH)
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone(_frame, 0, 0, 1, 1)
	_card.add_child(_frame)
	var prev := ButtonStyle.apply(kit.button("", {"variant": "primary"}))
	prev.name = "PrevButton"
	prev.icon = load("res://assets/icons/icon_action_retreat.webp")
	prev.expand_icon = true
	prev.tooltip_text = "Previous creature"
	place(prev, 0.0, 1.0, 0.0, 1.0, 24, -164, 120, -70)
	Screen.wide(prev, 0, 0, 0, 0, 150, 300, 246, 396)
	prev.pressed.connect(func() -> void:
		_index -= 1
		_refresh())
	layer.add_child(prev)
	var next := ButtonStyle.apply(kit.button("", {"variant": "primary"}))
	next.name = "NextButton"
	next.icon = load("res://assets/icons/icon_action_advance.webp")
	next.expand_icon = true
	next.tooltip_text = "Next creature"
	place(next, 1.0, 1.0, 1.0, 1.0, -120, -164, -24, -70)
	next.pressed.connect(func() -> void:
		_index += 1
		_refresh())
	Screen.wide(next, 0, 0, 0, 0, 480, 300, 576, 396)
	layer.add_child(next)
	var back := ButtonStyle.apply(kit.button("Map", {"variant": "primary"}))
	place(back, 1.0, 0.0, 1.0, 0.0, -180, 24, -30, 96)
	back.add_theme_font_size_override("font_size", 32)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://expedition.tscn"))
	Screen.wide(back, 0, 0, 0, 0, 24, 24, 174, 96)
	layer.add_child(back)
	var title_btn := ButtonStyle.apply(kit.button("Title", {"variant": "primary"}))
	place(title_btn, 1.0, 0.0, 1.0, 0.0, -350, 24, -200, 96)
	title_btn.add_theme_font_size_override("font_size", 32)
	title_btn.pressed.connect(func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null:
			gs.return_to_title(get_tree())
		else:
			get_tree().change_scene_to_file("res://title.tscn"))
	Screen.wide(title_btn, 0, 0, 0, 0, 194, 24, 344, 96)
	layer.add_child(title_btn)
	_toggle = ButtonStyle.apply(kit.button("Squad / Work", {"variant": "primary"}))
	place(_toggle, 0.5, 1.0, 0.5, 1.0, -170, -84, 170, -18)
	_toggle.add_theme_font_size_override("font_size", 30)
	_toggle.pressed.connect(_toggle_assignment)
	Screen.wide(_toggle, .25, 1, .25, 1, -170, -90, 170, -26)
	layer.add_child(_toggle)
	get_viewport().size_changed.connect(_frame_body)
	# Card words step down at landscape card size, so a flip
	# re-lays the card text at the new scale.
	get_viewport().size_changed.connect(func() -> void:
		_refresh.call_deferred())
	_frame_body()


## The body slides into the card window in both orientations.
func _frame_body() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		# Slide the portrait into the painted window: up a
		# little in portrait, right and up in landscape where
		# the card owns the right side.
		if Screen.is_wide(get_viewport().get_visible_rect().size):
			cam.h_offset = -4.7
			cam.v_offset = -0.25
		else:
			cam.h_offset = 0.0
			cam.v_offset = -0.55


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
		_frame.modulate = Color.WHITE
		_card_label("No creatures yet. Capture one.", 0.14, 0.78,
			0.86, 0.84, 32, Color(0.92, 0.94, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER)
		return
	_index = wrapi(_index, 0, roster.size())
	var c: Dictionary = roster[_index]
	_portrait_ko = int(c.get("ko_days", 0)) > 0
	if _toggle != null:
		_toggle.disabled = _portrait_ko
		_toggle.text = "Knocked out" if _portrait_ko else "Squad / Work"
	var body := CreatureBody.build(c, true)
	body.scale = Vector3.ONE * 1.05
	body.rotation.y = -0.6
	_portrait_root.add_child(body)
	var dominant := String(c.get("dominant", ""))
	var second := String(c.get("second", ""))
	var accent: Color = CreatureBody.COLORS.get(dominant, Color.WHITE)
	# Subtle bloodline wash on the frame; gold stays gold.
	_frame.modulate = Color.WHITE.lerp(accent.lightened(0.45), 0.10)
	# Name in the parchment banner, bloodline line under it
	# flanked by the painted emblems.
	var title := "%s  T%d" % [c["name"], int(c.get("tier", 1))]
	_card_label(title, 0.16, 0.074, 0.84, 0.114, 35,
		Color(0.17, 0.11, 0.32), HORIZONTAL_ALIGNMENT_CENTER, false)
	var blood: String = String(Bloodlines.NAMES.get(dominant, dominant))
	if second != "":
		blood += " / " + String(Bloodlines.NAMES.get(second, second))
	var species := String(c.get("species", ""))
	if species != "" and species != String(c["name"]):
		blood = species + "   " + blood
	var sub := "%s   bond %d/3   %s" % [blood, int(c.get("bond", 0)),
		GameState.state_word(c)]
	_card_label(sub, 0.20, 0.112, 0.80, 0.148, 20,
		accent.darkened(0.35), HORIZONTAL_ALIGNMENT_CENTER, false)
	if dominant != "":
		_card_icon("res://assets/icons/emblem_%s.webp" % dominant,
			0.160, 0.130, 0.034, 0.024)
	if second != "":
		_card_icon("res://assets/icons/emblem_%s.webp" % second,
			0.840, 0.130, 0.034, 0.024)
	# Four part icons in the painted sockets, each tinted by
	# its own bloodline; names ride the stat panel and the
	# socket tooltip.
	var parts: Dictionary = c.get("parts", {})
	var slots := ["head", "limbs", "hide", "tail"]
	for i in slots.size():
		var slot: String = slots[i]
		var info: Dictionary = Bloodlines.part(String(parts.get(slot, "")))
		var part_blood := String(info.get("bloodline", dominant))
		var tint: Color = CreatureBody.COLORS.get(part_blood, Color.WHITE)
		var reach := " reach %d" % int(info["reach"]) if info.has("reach") else ""
		var tip := "%s: %s (%s)%s" % [slot.capitalize(),
			info.get("name", "?"),
			Bloodlines.NAMES.get(part_blood, "?"), reach]
		_card_icon("res://assets/icons/icon_part_%s.webp" % slot,
			SOCKET_X[i], SOCKET_Y, 0.052, 0.037,
			Color.WHITE.lerp(tint.lightened(0.35), 0.35), tip)
		_card_label("%s %s" % [slot.capitalize(), info.get("name", "?")],
			0.625, 0.740 + i * 0.0295, 0.89, 0.768 + i * 0.0295, 20,
			tint.lightened(0.45))
	# Stat rows with painted stat icons in the stat panel.
	var stats: Dictionary = c.get("stats", {})
	var caps := {"hp": 220, "power": 80, "guard": 40, "speed": 18, "poise": 140}
	var keys := ["hp", "power", "guard", "speed", "poise"]
	for i in keys.size():
		var key: String = keys[i]
		var value := int(stats.get(key, 0))
		var row_y := 0.740 + i * 0.0295
		_card_icon("res://assets/icons/icon_stat_%s.webp" % key,
			0.140, row_y + 0.014, 0.026, 0.018)
		_card_label("%s %d" % [key.to_upper(), value], 0.172, row_y,
			0.332, row_y + 0.028, 21, Color.WHITE)
		var bar_bg := Panel.new()
		_zone(bar_bg, 0.338, row_y + 0.007, 0.600, row_y + 0.021)
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.16, 0.16, 0.28, 0.9)
		bg_style.set_corner_radius_all(6)
		bar_bg.add_theme_stylebox_override("panel", bg_style)
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.add_child(bar_bg)
		_labels.append(bar_bg)
		var bar := Panel.new()
		var frac := clampf(float(value) / float(caps[key]), 0.04, 1.0)
		_zone(bar, 0.338, row_y + 0.007, 0.338 + 0.262 * frac,
			row_y + 0.021)
		var bar_style := StyleBoxFlat.new()
		bar_style.bg_color = accent.lightened(0.15)
		bar_style.set_corner_radius_all(6)
		bar.add_theme_stylebox_override("panel", bar_style)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.add_child(bar)
		_labels.append(bar)
	# Signature, trait and gambit lines under the stats.
	var sig: Dictionary = Bloodlines.signature_for(dominant, second)
	var trait_id := String(c.get("trait", ""))
	var line1 := "Trait: %s" % Bloodlines.TRAITS.get(trait_id, "none yet")
	if not sig.is_empty():
		line1 = String(sig["name"]) + (" FORBIDDEN" if bool(
			sig.get("forbidden", false)) else "") + "   " + line1
	_card_label(line1, 0.115, 0.892, 0.89, 0.922, 21,
		Color(1.0, 0.90, 0.65))
	var gambits: Array = c.get("gambits", [])
	_card_label("Gambits: %d lines" % gambits.size(), 0.115, 0.922,
		0.89, 0.952, 21, Color(0.88, 0.92, 1.0))
	var counter := _label(layer, "%d / %d" % [_index + 1, roster.size()],
		Vector2(24, 30), 30, Color(0.85, 0.85, 0.95))
	counter.name = "Counter"
	place(counter, 0.0, 0.0, 0.0, 0.0, 24, 30, 180, 84)
	Screen.wide(counter, .25, 0, .25, 0, -60, 120, 60, 174)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Swipe/drag anywhere on the card turns the creature.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_card_dragging = event.pressed
	elif event is InputEventMouseMotion and _card_dragging:
		_card_spin += event.relative.x * 0.012
		if _portrait_root:
			_portrait_root.rotation.y += event.relative.x * 0.012
