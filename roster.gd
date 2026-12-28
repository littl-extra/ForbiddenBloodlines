extends Node3D
## Monster cards. Painted frame, live 3D portrait turning on its
## plinth, stats as bars, four parts in their bloodline colors,
## signature, trait, bond, job and gambit program. One creature
## fills the card; arrows walk the roster.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const Palette = preload("res://src/palette.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const GameState = preload("res://src/game_state.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const UiMotion = preload("res://src/ui_motion.gd")
const StageEdges = preload("res://src/stage_edges.gd")
const SettingsLive = preload("res://src/settings_live.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")
const BattleRead = preload("res://src/battle_read.gd")

var _index := 0
var _portrait_root: Node3D
var _card: Panel
var _labels: Array = []
var _toggle: Button
var _portrait_ko := false
var _card_dragging := false
var _card_spin := 0.0
var _frame: TextureRect
var _card_t := -1.0
var _card_dir := 0
var _card_base := Vector2.ZERO
var _plinth_root: Node3D
var _frame_root_x := 0.0
var _frame_now: Dictionary = {}
var _layer: CanvasLayer
var _pause = PauseToolkit.new()
var _settings_panel: Control
var _settings_res: Resource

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

## Landscape page, centered like portrait (Micheal,
## 2026-12-25): card dead center, arrows flanking on
## opposite sides, Map and Squad matched in opposite
## top corners, counter centered above the card. Values
## are Screen.wide rects: anchors then offsets. Pure
## table, pinned by the layout suite. Portrait rects
## stay where they were, untouched.
const WIDE_LAYOUT := {
	"card": [0.5, 0.5, 0.5, 0.5, -218.0, -310.0, 218.0, 310.0],
	"prev": [0.5, 0.5, 0.5, 0.5, -366.0, -48.0, -270.0, 48.0],
	"next": [0.5, 0.5, 0.5, 0.5, 270.0, -48.0, 366.0, 48.0],
	"map": [0.0, 0.0, 0.0, 0.0, 56.0, 24.0, 296.0, 96.0],
	"squad": [1.0, 0.0, 1.0, 0.0, -296.0, 24.0, -56.0, 96.0],
	"counter": [0.5, 0.5, 0.5, 0.5, -60.0, -358.0, 60.0, -314.0],
	"settings": [0.0, 1.0, 0.0, 1.0, 56.0, -96.0, 296.0, -24.0],
}


## One landscape rect at a canvas size, pure.
static func wide_rect(name: String, size: Vector2) -> Rect2:
	var v: Array = WIDE_LAYOUT.get(name, [])
	if v.size() != 8:
		return Rect2()
	return Rect2(
		Vector2(float(v[0]) * size.x + float(v[4]),
			float(v[1]) * size.y + float(v[5])),
		Vector2((float(v[2]) - float(v[0])) * size.x
			+ float(v[6]) - float(v[4]),
			(float(v[3]) - float(v[1])) * size.y
			+ float(v[7]) - float(v[5])))


static func _wide(c: Control, name: String) -> void:
	var v: Array = WIDE_LAYOUT[name]
	Screen.wide(c, float(v[0]), float(v[1]), float(v[2]),
		float(v[3]), float(v[4]), float(v[5]), float(v[6]),
		float(v[7]))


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



## Card window framing, pure and pinned. Window fractions
## x .12 to .88, y .17 to .62 of the painted frame. Body
## plan earns its shrink: wing span widest, slither long,
## pounce and mark tail long, burrow broad. Plinth always
## inside the window with margin, both orientations, at
## any turntable angle. The card sits centered on the
## page in both orientations, so the camera needs no
## horizontal offset; vertical offset centers the window.
static func frame_pose(wide: bool, limbs: String,
		tail: String) -> Dictionary:
	var factor := 1.0
	match limbs:
		"wings":
			factor = 0.80
		"slither":
			factor = 0.86
		"pounce":
			factor = 0.92
		"burrow":
			factor = 0.94
		"rootstride":
			factor = 0.96
	if tail == "mark":
		factor = minf(factor, 0.90)
	elif tail == "tailwind" or tail == "smoke_veil":
		factor = minf(factor, 0.94)
	var body := (1.30 if wide else 1.02) * factor
	return {
		"body_scale": body,
		"plinth_scale": (1.08 if wide else 0.88) * minf(factor + 0.08, 1.0),
		"root_x": 0.10 if limbs == "wings" else 0.0,
		"root_y": 0.72 if wide else 0.60,
		"cam_h": 0.0,
		"cam_v": -0.30 if wide else -0.55,
	}


func _ready() -> void:
	_build_stage()
	_build_ui()
	_refresh()


## Android Back closes Settings first through close(),
## so Back saves and applies like Close (TODO 1); at the
## root it goes up a screen, to the farm.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _settings_panel != null and _settings_panel.visible:
		_settings_panel.close()
		return
	get_tree().change_scene_to_file("res://homestead.tscn")


func _process(delta: float) -> void:
	if _card_t >= 0.0 and _card != null:
		_card_t += delta
		var pose := UiMotion.card_pose(_card_t, _card_dir)
		_card.pivot_offset = _card.size * 0.5
		_card.position = _card_base + Vector2(float(pose["slide"]), 0)
		_card.scale = Vector2(float(pose["scale_x"]), 1.0)
		_card.modulate.a = float(pose["alpha"])
		if _portrait_root:
			_portrait_root.position.x = _frame_root_x + float(pose["slide"]) * 0.004
		if _card_t >= UiMotion.CARD_TIME:
			_card_t = -1.0
			_card.position = _card_base
			_card.scale = Vector2.ONE
			_card.modulate.a = 1.0
			if _portrait_root:
				_portrait_root.position.x = _frame_root_x
	# A knocked out portrait rests; it does not turn on its
	# plinth like a trophy while the card says wakes tomorrow.
	if _portrait_root and not _portrait_ko:
		# Swipe turns the creature (Micheal, 2026-12-25);
		# idle turntable resumes, spin decays.
		_portrait_root.rotation.y += delta \
			* UiMotion.idle_turn_rate() + _card_spin
		_card_spin = lerpf(_card_spin, 0.0, clampf(delta * 3.0, 0, 1))


func _roster() -> Array:
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition != null:
		return gs.roster()
	return []


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 140, 0)
	rim.light_energy = 0.7
	rim.light_color = Palette.DAWN_VIOLET.lightened(0.35)
	add_child(rim)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	Palette.apply_light("roster", sun, environment)
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.0, 6.4)
	add_child(camera)
	camera.look_at(Vector3(0, 0.85, 0), Vector3.UP)
	# Painted backdrop disc and plinth, one root so framing
	# shrinks plinth and creature together inside window.
	_plinth_root = Node3D.new()
	add_child(_plinth_root)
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
	_plinth_root.add_child(disc)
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
	_plinth_root.add_child(ring)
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
	label.add_theme_color_override("font_shadow_color", Palette.TEXT_SHADOW)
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
	return int(round(float(base) * (0.68 if wide else 1.0)))


## Largest size at or under base whose measured words
## fit the zone whole. Long worker words shrink, they
## never clip: half work cut off is a lie by omission.
static func fit_font_size(text: String, base: int,
		zone_w: float) -> int:
	var font := ThemeDB.fallback_font
	var fitted := base
	while fitted > 8 and font.get_string_size(text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > zone_w:
		fitted -= 1
	return fitted


func _card_label(text: String, x0: float, y0: float, x1: float,
		y1: float, size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT,
		shadow := true, fit := false) -> Label:
	var label := Label.new()
	label.text = text
	_zone(label, x0, y0, x1, y1)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	var font_size := _fs(size)
	if fit:
		# Authored card width by orientation, never the
		# live size: on landscape entry the card still
		# measures portrait-wide at first refresh, so fit
		# promised room the settled card does not have
		# and long sub lines clipped both ends (TODO 6).
		var view := get_viewport().get_visible_rect().size
		var card_w := wide_rect("card", view).size.x \
			if Screen.is_wide(view) else 640.0
		font_size = fit_font_size(text, font_size,
			(x1 - x0) * card_w)
	label.add_theme_font_size_override("font_size", font_size)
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
	# Side fields: indigo stone melts in from both edges
	# behind the centered card, so landscape sides read
	# as a lit room, never dead void. Portrait hides most
	# of it behind the card, which is fine.
	var field_layer := CanvasLayer.new()
	field_layer.layer = -5
	add_child(field_layer)
	StageEdges.gradient_field(field_layer,
		0.0, 0.0, 0.5, 1.0, true)
	StageEdges.gradient_field(field_layer,
		0.5, 0.0, 1.0, 1.0, false)
	var layer := CanvasLayer.new()
	_layer = layer
	add_child(layer)
	var kit = UiKit.new(Palette.kit_config())
	_card = Panel.new()
	# The painted frame is the card: 640x910 portrait, the
	# same 0.703 aspect at 488x694 on the landscape right.
	place(_card, 0.5, 0.0, 0.5, 0.0, -320, 196, 320, 1106)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wide(_card, "card")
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
	_wide(prev, "prev")
	prev.pressed.connect(func() -> void:
		_index -= 1
		_refresh()
		_start_card_motion(-1))
	layer.add_child(prev)
	var next := ButtonStyle.apply(kit.button("", {"variant": "primary"}))
	next.name = "NextButton"
	next.icon = load("res://assets/icons/icon_action_advance.webp")
	next.expand_icon = true
	next.tooltip_text = "Next creature"
	place(next, 1.0, 1.0, 1.0, 1.0, -120, -164, -24, -70)
	next.pressed.connect(func() -> void:
		_index += 1
		_refresh()
		_start_card_motion(1))
	_wide(next, "next")
	layer.add_child(next)
	var back := ButtonStyle.apply(kit.button("Map", {"variant": "primary"}))
	place(back, 1.0, 0.0, 1.0, 0.0, -180, 24, -30, 96)
	back.add_theme_font_size_override("font_size", 32)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))
	_wide(back, "map")
	layer.add_child(back)
	# Settings door (TODO 1): the one surface lived on
	# title, farm, map, and battle; the card page had no
	# way to volume or motion. Portrait it sits top
	# center between counter and Map, above the card;
	# landscape bottom left, clear of card and arrows.
	var settings := ButtonStyle.apply(
		kit.button("Settings", {"variant": "primary"}))
	settings.name = "SettingsButton"
	place(settings, 0.5, 0.0, 0.5, 0.0, -75, 24, 75, 96)
	settings.add_theme_font_size_override("font_size", 28)
	settings.pressed.connect(func() -> void:
		_pause.open_from("roster", func() -> void:
			_pause.open_settings(_settings_res)))
	_wide(settings, "settings")
	layer.add_child(settings)
	_toggle = ButtonStyle.apply(kit.button("Send to work", {"variant": "primary"}))
	place(_toggle, 0.5, 1.0, 0.5, 1.0, -170, -84, 170, -18)
	_toggle.add_theme_font_size_override("font_size", 30)
	_toggle.pressed.connect(_toggle_assignment)
	_wide(_toggle, "squad")
	layer.add_child(_toggle)
	# Own layer over the card: a refresh while open
	# re-lays card words in the main layer, never over
	# the panel. Close returns to the card page.
	var settings_layer := CanvasLayer.new()
	settings_layer.layer = 5
	add_child(settings_layer)
	var built: Dictionary = SettingsPanel.build(
		self, settings_layer, _pause,
		func() -> void: _pause.take_origin(),
		func() -> void:
			get_tree().change_scene_to_file(
				"res://title.tscn"))
	_settings_panel = built["panel"]
	_settings_res = built["res"]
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
		var wide := Screen.is_wide(
			get_viewport().get_visible_rect().size)
		var pose := _frame_now if not _frame_now.is_empty() \
			else frame_pose(wide, "", "")
		# Recompute for this orientation, keep plan factor.
		var limbs := String(pose.get("limbs", ""))
		var tail := String(pose.get("tail", ""))
		pose = frame_pose(wide, limbs, tail)
		cam.h_offset = float(pose["cam_h"])
		cam.v_offset = float(pose["cam_v"])
		_apply_frame(pose)


## Apply one framing pose to body root and plinth together.
func _apply_frame(pose: Dictionary) -> void:
	_frame_root_x = float(pose["root_x"])
	if _portrait_root:
		_portrait_root.position = Vector3(
			_frame_root_x, float(pose["root_y"]), 0)
		for child in _portrait_root.get_children():
			if child is Node3D:
				child.scale = Vector3.ONE \
					* float(pose["body_scale"])
	if _plinth_root:
		var ps := float(pose["plinth_scale"])
		_plinth_root.scale = Vector3(ps, 1.0, ps)
		_plinth_root.position = Vector3(_frame_root_x,
			float(pose["root_y"]) - 0.60, 0)


## Card flip and slide on prev/next. Input never waits:
## arrows stay live mid slide and a new tap restarts the
## beat on the card it lands on. Rest state restores exact.
func _start_card_motion(dir: int) -> void:
	if _card == null:
		return
	if _card_t < 0.0:
		_card_base = _card.position
	_card_dir = dir
	_card_t = 0.0


func _toggle_assignment() -> void:
	var roster := _roster()
	if roster.is_empty():
		return
	var gs = get_node_or_null("/root/GameState")
	var creature: Dictionary = roster[wrapi(_index, 0, roster.size())]
	# Cycle: squad, dominant job, second job, recall.
	var next_job: String = GameState.next_work_job(creature)
	if next_job != "":
		gs.assign_to_work(creature["id"], next_job)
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
	var layer := _layer
	if roster.is_empty():
		_portrait_ko = false
		if _toggle != null:
			_toggle.disabled = true
			_toggle.text = "Send to work"
		_frame.modulate = Color.WHITE
		_card_label("No creatures yet. Capture one.", 0.14, 0.78,
			0.86, 0.84, 32, Color(0.92, 0.94, 1.0),
			HORIZONTAL_ALIGNMENT_CENTER)
		return
	_index = wrapi(_index, 0, roster.size())
	var c: Dictionary = roster[_index]
	_portrait_ko = int(c.get("ko_days", 0)) > 0
	if _toggle != null:
		var gs_toggle = get_node_or_null("/root/GameState")
		var work_unlocked: bool = gs_toggle == null \
			or not gs_toggle.empire_live \
			or gs_toggle.workers_unlocked()
		_toggle.disabled = _portrait_ko
		_toggle.text = GameState.work_toggle_text_for(
			work_unlocked, c, _portrait_ko)
		# Long second-job words shrink to fit the pinned
		# button instead of clipping in landscape. The
		# authored meta moves with it, or the screen
		# scaler sweep restores the authored 30.
		var toggle_font := 30 if _toggle.text.length() <= 16 else 24
		_toggle.set_meta("authored_font_size", toggle_font)
		_toggle.add_theme_font_size_override(
			"font_size", toggle_font)
	var body := CreatureBody.build(c, true)
	body.rotation.y = -0.6
	_portrait_root.add_child(body)
	var parts_now: Dictionary = c.get("parts", {})
	var wide_now := Screen.is_wide(
		get_viewport().get_visible_rect().size)
	_frame_now = frame_pose(wide_now,
		String(parts_now.get("limbs", "")),
		String(parts_now.get("tail", "")))
	_frame_now["limbs"] = String(parts_now.get("limbs", ""))
	_frame_now["tail"] = String(parts_now.get("tail", ""))
	_frame_body()
	var dominant := String(c.get("dominant", ""))
	var second := String(c.get("second", ""))
	var accent: Color = CreatureBody.COLORS.get(dominant, Color.WHITE)
	# Subtle bloodline wash on the frame; gold stays gold.
	_frame.modulate = Color.WHITE.lerp(accent.lightened(0.45), 0.10)
	# Name in the parchment banner, bloodline line under it
	# flanked by the painted emblems.
	var title := "%s  T%d" % [c["name"], 5 - int(c.get("tier", 1))]
	_card_label(title, 0.16, 0.074, 0.84, 0.114, 35,
		Color(0.17, 0.11, 0.32), HORIZONTAL_ALIGNMENT_CENTER, false)
	var blood: String = String(Bloodlines.NAMES.get(dominant, dominant))
	if second != "":
		blood += " / " + String(Bloodlines.NAMES.get(second, second))
	var species := String(c.get("species", ""))
	if species != "" and species != String(c["name"]):
		blood = species + "   " + blood
	var gs_state = get_node_or_null("/root/GameState")
	var state: String = gs_state.state_word_for(c) \
		if gs_state != null else GameState.state_word(c)
	var sub := "%s · %s · %s" % [blood,
		BattleRead.growth_card_text(c), state]
	_card_label(sub, 0.20, 0.112, 0.80, 0.148, 20,
		accent.darkened(0.35), HORIZONTAL_ALIGNMENT_CENTER,
		false, true)
	if dominant != "":
		_card_icon("res://assets/icons/emblem_%s.webp" % dominant,
			0.160, 0.130, 0.034, 0.024)
	if second != "":
		_card_icon("res://assets/icons/emblem_%s.webp" % second,
			0.840, 0.130, 0.034, 0.024)
	# Four part-specific painted icons in the sockets, each
	# tinted by its own bloodline; names ride the stat panel
	# and the socket tooltip. Unknown parts fall back to the
	# generic slot icon, never a hole.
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
		var part_id := String(parts.get(slot, ""))
		var icon_path := "res://assets/icons/icon_part_%s.webp" % part_id
		if part_id == "" or not ResourceLoader.exists(icon_path):
			icon_path = "res://assets/icons/icon_part_%s.webp" % slot
		_card_icon(icon_path,
			SOCKET_X[i], SOCKET_Y, 0.052, 0.037,
			Color.WHITE.lerp(tint.lightened(0.35), 0.22), tip)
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
		bg_style.bg_color = Color(Palette.DEEP_INDIGO, 0.9)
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
	# Signature, trait, lineage and gambit lines under
	# the stats: three lines share the band the two
	# held, each fit-shrunk so long names never clip.
	var sig: Dictionary = Bloodlines.signature_for(dominant, second)
	var trait_id := String(c.get("trait", ""))
	var line1 := "Trait: %s" % Bloodlines.TRAITS.get(trait_id, "none yet")
	if not sig.is_empty():
		line1 = String(sig["name"]) + (" FORBIDDEN" if bool(
			sig.get("forbidden", false)) else "") + "   " + line1
	_card_label(line1, 0.115, 0.882, 0.89, 0.906, 20,
		Color(1.0, 0.90, 0.65), HORIZONTAL_ALIGNMENT_LEFT,
		true, true)
	var gambits: Array = c.get("gambits", [])
	# Locked reads as a goal with its earn source named
	# (TODO 5): no bare "0 lines" before first capture.
	var gs_card = get_node_or_null("/root/GameState")
	var gambits_unlocked: bool = gs_card == null \
		or not gs_card.empire_live \
		or gs_card.gambits_unlocked()
	# Parents named from the codex they retired to
	# (TODO 7); demo and fresh cards read first of
	# its line, never a bare id.
	var codex_now: Array = gs_card.codex \
		if gs_card != null else []
	_card_label(BattleRead.lineage_card_text(c, codex_now),
		0.115, 0.906, 0.89, 0.930, 20,
		Color(0.92, 0.85, 0.70), HORIZONTAL_ALIGNMENT_LEFT,
		true, true)
	_card_label(BattleRead.gambit_card_text(
		gambits_unlocked, gambits.size()), 0.115, 0.930,
		0.89, 0.954, 20, Color(0.88, 0.92, 1.0),
		HORIZONTAL_ALIGNMENT_LEFT, true, true)
	var counter := _label(layer, "%d / %d" % [_index + 1, roster.size()],
		Vector2(24, 30), 30, Color(0.85, 0.85, 0.95))
	counter.name = "Counter"
	place(counter, 0.0, 0.0, 0.0, 0.0, 24, 30, 180, 84)
	_wide(counter, "counter")
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Swipe/drag anywhere on the card turns the creature.
func _unhandled_input(event: InputEvent) -> void:
	# Swipe refuses behind Settings, like farm/map taps.
	if _settings_panel != null and _settings_panel.visible:
		_card_dragging = false
		return
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_card_dragging = event.pressed
	elif event is InputEventMouseMotion and _card_dragging:
		# Swipe pays Sensitivity like every camera drag;
		# authored 0.012 rate exact at sensitivity 1.
		var turn := SettingsLive.drag_turn(event.relative.x)
		_card_spin += turn
		if _portrait_root:
			_portrait_root.rotation.y += turn
