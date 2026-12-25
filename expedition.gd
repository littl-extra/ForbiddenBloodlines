extends Node3D
## Expedition map in 3D. Tap a tile to march the warband, stand on
## a node and Fight: the battle core runs the gambits, captures
## join the roster, wins claim nodes. End Day pays node yields,
## respawns dens, and risks raids on unguarded nodes.

const Screen = preload("res://src/screen_scale.gd")
const Expedition = preload("res://src/expedition.gd")
const Battle = preload("res://src/battle.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const Haptics = preload("res://addons/haptics/haptics.gd")
const Hud = preload("res://addons/hud_kit/hud_kit.gd")
const DawnBanner = preload("res://src/dawn_banner.gd")
const TalkBubble = preload("res://addons/talk_bubble/talk_bubble.gd")
const Chatter = preload("res://src/chatter.gd")
const Backdrop = preload("res://src/backdrop.gd")

var world = Expedition.new()
var _camera: Camera3D
var _world: Node3D
var _title: Label
var _status: Label
var _message := "Tap a hex to march."
var _resource_bar: Label
var _cam_target := Vector3(0, 0, -0.2)
var _cam_offset := Vector3(4.0, 5.4, 4.2)
var _cam_zoom := 1.0
var _dragging := false
var _press_at := Vector2.ZERO
var _drag_dist := 0.0
var _pending_cell := Vector2i(-1, -1)
var _popup: Panel
var _popup_label: Label
var _march_button: Button
var _objective: Label
var _report_panel: Panel
var _report_label: Label
var _fight_button: Button
# The real controls that eat a tap (buttons, bars, panels).
# A march tap anywhere else marches, even low on the map:
# the old fixed bottom dead zone ate lower hexes silently
# (new player audit 14).
var _tap_blockers: Array = []
var _objective_ring: MeshInstance3D
var _pulse := 0.0
# The warband lives outside _world so a map rebuild (fog,
# objective, resources) never teleports or respawns it. On a
# march the lead walks the paid-for path and the squad follows
# in file behind it; idle, they stand in that same file.
var _warband_layer: Node3D
var _warband_bodies: Array = []
var _warband_signature := ""
var _march_points: Array = []
var _march_s := 0.0
var _march_total := 0.0
var _marching := false
# At rest the squad mutters runes like the title arc and
# farm workers: one bubble at a time, quiet between, and
# silence on the march so movement stays the signal.
var _warband_bubbles: Array = []
var _next_chatter := Chatter.FIRST_SEC
var _last_speaker := -1
var _chat_rng := RandomNumberGenerator.new()
var _haptics: Node
# Node defenders pacing their guard post, rebuilt with the
# map: {body, base, kind, phase}. Presence mirrors the
# core's fight gate, so a creature on a hex means a fight
# really waits there.
var _defenders: Array = []
# Static ground built once; dynamic structures rebuilt
# only when state changes. A tap never rebuilds the map:
# that was the slow pop-up (Micheal, 2026-12-25).
var _dynamic: Node3D
var _tile_mats: Dictionary = {}
var _fog_caps: Dictionary = {}
var _fog_puffs: Array = []
var _marker: MeshInstance3D
# Dawn banner (hud_kit): queued at End Day, fired when the
# night report is dismissed so it never hides behind it.
var _hud = null
var _pending_dawn: Dictionary = {}


func _ready() -> void:
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition != null:
		world = gs.expedition
	_build_stage()
	_build_ui()
	_build_static()
	_rebuild()


## Android Back: close the open panel first, then up
## to the title, saving on the way.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _popup != null and _popup.visible:
		_popup.visible = false
		return
	if _report_panel != null and _report_panel.visible:
		_report_panel.visible = false
		return
	var gs = get_node_or_null("/root/GameState")
	if gs != null:
		gs.return_to_title(get_tree())
	else:
		get_tree().change_scene_to_file("res://title.tscn")


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.15
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	Backdrop.install(self, "map")
	environment.background_mode = Environment.BG_CANVAS
	environment.background_color = Color(0.24, 0.28, 0.48)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.82, 0.85)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_cam_target = hex_to_world(world.warband_pos)
	_apply_camera()
	_world = Node3D.new()
	add_child(_world)
	_dynamic = Node3D.new()
	add_child(_dynamic)
	_warband_layer = Node3D.new()
	add_child(_warband_layer)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_title = Label.new()
	_title.anchor_right = 1.0
	_title.offset_left = 30
	_title.offset_top = 24
	_title.offset_right = -30
	_title.offset_bottom = 84
	_title.add_theme_font_size_override("font_size", 36)
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_title.add_theme_constant_override("shadow_offset_x", 2)
	_title.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_title)
	_objective = Label.new()
	_objective.anchor_right = 1.0
	_objective.offset_left = 30
	_objective.offset_top = 72
	_objective.offset_right = -30
	_objective.offset_bottom = 162
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.add_theme_font_size_override("font_size", 26)
	_objective.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	_objective.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_objective.add_theme_constant_override("shadow_offset_x", 2)
	_objective.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_objective, 0, 0, 0, 0, 30, 72, 470, 190)
	layer.add_child(_objective)
	_status = Label.new()
	_status.anchor_top = 1.0
	_status.anchor_bottom = 1.0
	_status.offset_left = 30
	_status.offset_top = -386
	_status.anchor_right = 1.0
	_status.offset_right = -30
	_status.offset_bottom = -330
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 25)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_status, 0, 1, 0, 1, 30, -176, 470, -104)
	layer.add_child(_status)
	var bar := Panel.new()
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -210
	bar.offset_bottom = -154
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.16, 0.24, 0.14, 0.92)
	bar_style.border_color = Color(0.72, 0.58, 0.28)
	bar_style.set_border_width_all(3)
	bar.add_theme_stylebox_override("panel", bar_style)
	Screen.wide(bar, 0, 1, 0, 1, 18, -88, 560, -24)
	layer.add_child(bar)
	_tap_blockers.append(bar)
	_resource_bar = Label.new()
	_resource_bar.anchor_top = 1.0
	_resource_bar.anchor_right = 1.0
	_resource_bar.anchor_bottom = 1.0
	_resource_bar.offset_left = 18
	_resource_bar.offset_right = -12
	_resource_bar.offset_bottom = -154
	_resource_bar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resource_bar.offset_top = -202
	_resource_bar.add_theme_font_size_override("font_size", 24)
	_resource_bar.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	Screen.wide(_resource_bar, 0, 1, 0, 1, 30, -80, 550, -24)
	layer.add_child(_resource_bar)
	_fight_button = _button(layer, "Fight", Vector2(30, -140), func() -> void: _fight())
	_button(layer, "End day", Vector2(200, -140), func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null and gs.expedition == world:
			var full: Dictionary = gs.end_day()
			_message = "Day %d begins." % int(full["day"])
			_pending_dawn = DawnBanner.spec(int(full["day"]),
				DawnBanner.raided_names(world.nodes,
					full["expedition"].get("raided", [])),
				gs.objective())
			_show_report(String(full["report"]))
		else:
			var result: Dictionary = world.end_day()
			_message = "Day %d begins." % int(result["day"])
			_pending_dawn = DawnBanner.spec(int(result["day"]),
				DawnBanner.raided_names(world.nodes,
					result.get("raided", [])), "")
			_fire_dawn()
		_rebuild())
	var craft_button := _button(layer, "Net +1\nwood + fiber", Vector2(370, -140), func() -> void:
		_message = "Crafted a net." if world.craft_net() else "Needs 1 wood + 1 fiber."
		_refresh_ui())
	craft_button.add_theme_font_size_override("font_size", 20)
	_button(layer, "Farm", Vector2(540, -140), func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))
	_button(layer, "Lab", Vector2(540, -318), func() -> void:
		get_tree().change_scene_to_file("res://fusion_lab.tscn"))
	_button(layer, "Cards", Vector2(370, -318), func() -> void:
		get_tree().change_scene_to_file("res://roster.tscn"))
	_button(layer, "Title", Vector2(30, -318), func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null:
			gs.return_to_title(get_tree())
		else:
			get_tree().change_scene_to_file("res://title.tscn"))
	# Landscape: two button columns on the right edge.
	var spots := {"Fight": Vector2(-400, -396), "End day": Vector2(-200, -396),
		"Net +1\nwood + fiber": Vector2(-400, -300), "Farm": Vector2(-200, -300),
		"Lab": Vector2(-400, -200), "Cards": Vector2(-200, -200),
		"Title": Vector2(-200, -108)}
	for b in layer.get_children():
		if b is Button and spots.has(b.text):
			var p: Vector2 = spots[b.text]
			Screen.wide(b, 1, 1, 1, 1, p.x, p.y, p.x + 190, p.y + 84)
	# March confirmation popup.
	_popup = Panel.new()
	_popup.anchor_left = 0.5
	_popup.anchor_top = 1.0
	_popup.anchor_right = 0.5
	_popup.anchor_bottom = 1.0
	_popup.offset_left = -250
	_popup.offset_top = -720
	_popup.offset_right = 250
	_popup.offset_bottom = -450
	var popup_style := StyleBoxFlat.new()
	popup_style.bg_color = Color(0.10, 0.12, 0.20, 0.94)
	popup_style.border_color = Color(0.72, 0.58, 0.28)
	popup_style.set_border_width_all(3)
	popup_style.set_corner_radius_all(14)
	_popup.add_theme_stylebox_override("panel", popup_style)
	_popup.visible = false
	Screen.wide(_popup, .5, .5, .5, .5, -250, -135, 250, 135)
	layer.add_child(_popup)
	_popup_label = Label.new()
	_popup_label.position = Vector2(24, 16)
	_popup_label.size = Vector2(452, 150)
	_popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_label.add_theme_font_size_override("font_size", 27)
	_popup_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	_popup.add_child(_popup_label)
	_march_button = Button.new()
	_march_button.text = "March"
	_march_button.position = Vector2(24, 178)
	_march_button.size = Vector2(210, 68)
	_march_button.add_theme_font_size_override("font_size", 30)
	_march_button.pressed.connect(_confirm_march)
	_popup.add_child(_march_button)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.position = Vector2(266, 178)
	cancel.size = Vector2(210, 68)
	cancel.add_theme_font_size_override("font_size", 30)
	cancel.pressed.connect(func() -> void:
		_pending_cell = Vector2i(-1, -1)
		_popup.visible = false
		_sync_marker())
	_popup.add_child(cancel)
	_tap_blockers.append(_popup)
	# Night report panel: consequences by name, dismissed by hand.
	_report_panel = Panel.new()
	_report_panel.anchor_left = 0.5
	_report_panel.anchor_top = 0.5
	_report_panel.anchor_right = 0.5
	_report_panel.anchor_bottom = 0.5
	_report_panel.offset_left = -310
	_report_panel.offset_top = -400
	_report_panel.offset_right = 310
	_report_panel.offset_bottom = 340
	var report_style := StyleBoxFlat.new()
	report_style.bg_color = Color(0.08, 0.10, 0.18, 0.97)
	report_style.border_color = Color(0.72, 0.58, 0.28)
	report_style.set_border_width_all(3)
	report_style.set_corner_radius_all(16)
	_report_panel.add_theme_stylebox_override("panel", report_style)
	_report_panel.visible = false
	Screen.fit(_report_panel)
	layer.add_child(_report_panel)
	_report_label = Label.new()
	_report_label.position = Vector2(32, 28)
	_report_label.size = Vector2(556, 500)
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.add_theme_font_size_override("font_size", 30)
	_report_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	_report_panel.add_child(_report_label)
	var ok_button := Button.new()
	ok_button.text = "Morning"
	ok_button.position = Vector2(180, 560)
	ok_button.size = Vector2(260, 76)
	ok_button.add_theme_font_size_override("font_size", 32)
	ok_button.pressed.connect(func() -> void:
		_report_panel.visible = false
		_fire_dawn())
	_report_panel.add_child(ok_button)
	_tap_blockers.append(_report_panel)
	# Installed last so the banner draws over the map; every
	# hud_kit surface ignores the mouse, taps march through it.
	_hud = Hud.install(layer)


## Fire the queued dawn banner once, then forget it: a second
## Morning tap or a scene revisit never replays yesterday.
func _fire_dawn() -> void:
	if _hud == null or _pending_dawn.is_empty():
		return
	_hud.banner(String(_pending_dawn["text"]),
		String(_pending_dawn["subtitle"]),
		float(_pending_dawn["seconds"]))
	_pending_dawn = {}


func _show_report(text: String) -> void:
	_report_label.text = text
	_report_panel.visible = true


const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
var _kit = null


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable) -> Button:
	if _kit == null:
		_kit = UiKit.new({"preset": "dark"})
	var button: Button = _kit.button(text, {"variant": "primary"})
	var ax := 1.0 if pos.x >= 370.0 else 0.0
	button.anchor_left = ax
	button.anchor_top = 1.0
	button.anchor_right = ax
	button.anchor_bottom = 1.0
	button.offset_left = pos.x - ax * 720.0
	button.offset_top = pos.y
	button.offset_right = pos.x + 150.0 - ax * 720.0
	button.offset_bottom = pos.y + 72
	button.add_theme_font_size_override("font_size", 29)
	button.pressed.connect(on_press)
	layer.add_child(button)
	_tap_blockers.append(button)
	return button


func _apply_camera() -> void:
	_cam_target.x = clampf(_cam_target.x, -7.0, 7.0)
	_cam_target.z = clampf(_cam_target.z, -4.5, 4.5)
	_cam_zoom = clampf(_cam_zoom, 0.5, 1.25)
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


func _process(delta: float) -> void:
	_pulse += delta
	if _objective_ring != null and is_instance_valid(_objective_ring):
		var breathe := 1.0 + 0.07 * sin(_pulse * 3.0)
		_objective_ring.scale = Vector3(breathe, breathe, 1.0)
	if _marching:
		_march_s += delta * 1.9
		if _march_s >= _march_total:
			_march_s = _march_total
			_marching = false
		_place_warband()
	elif not _warband_bodies.is_empty():
		# At rest the file is alive, not frozen: the lead
		# watches a narrow arc, followers glance wider and
		# shift their weight. Visual only; the hex, the
		# tap, and Fight never read these offsets.
		_place_warband()
		for i in range(_warband_bodies.size()):
			var body: Node3D = _warband_bodies[i]
			if not is_instance_valid(body):
				continue
			var idle := warband_idle_pose(i, _pulse)
			body.position += idle["offset"]
			body.rotation.y += float(idle["heading"])
	for bubble in _warband_bubbles:
		if is_instance_valid(bubble):
			TalkBubble.tick(bubble, _pulse)
	if not _marching and _pulse >= _next_chatter:
		var who := Chatter.pick(_warband_bubbles.size(),
			_last_speaker, _chat_rng)
		if who >= 0 and is_instance_valid(_warband_bubbles[who]):
			_last_speaker = who
			TalkBubble.show_content(_warband_bubbles[who],
				TalkBubble.roll_content(_chat_rng), _pulse)
		_next_chatter = _pulse + Chatter.gap(_chat_rng)
	for puff in _fog_puffs:
		var puff_node: MeshInstance3D = puff["node"]
		if puff_node.visible:
			var drift := sin(_pulse * 0.22 + float(puff["phase"]))
			puff_node.position = puff["base"] + Vector3(
				drift * 0.45, sin(_pulse * 0.5 + float(puff["phase"])) * 0.05,
				cos(_pulse * 0.17 + float(puff["phase"])) * 0.30)
	for guard in _defenders:
		var body: Node3D = guard["body"]
		if not is_instance_valid(body):
			continue
		var pose := patrol_pose(String(guard["kind"]),
			_pulse, float(guard["phase"]))
		body.position = guard["base"] + pose["offset"]
		body.rotation.y = float(pose["heading"])


## Pure: does a wild defender stand on this node? Mirrors
## the core's fight gate (can_fight): dens only while
## stocked, resource nodes and strongholds until claimed,
## a raided node has its raiders back on it. Homestead
## and Spire never show one.
## Pure: does the steel guard ring show on this node? Only a
## claimed, unraided resource node with a real watch standing
## wears it, so the ring and the raid roll read one flag.
static func guard_ring_shown(node: Dictionary) -> bool:
	return String(node.get("kind", "")) in ["farmstead",
		"sawmill", "mine"] and bool(node.get("claimed", false)) \
		and not bool(node.get("raided", false)) \
		and bool(node.get("guarded", false))


static func defender_shown(node: Dictionary) -> bool:
	var kind := String(node.get("kind", ""))
	if kind not in ["den", "farmstead", "sawmill", "mine",
			"stronghold"]:
		return false
	if (node.get("bloodlines", []) as Array).is_empty():
		return false
	if kind == "den":
		return int(node.get("respawn_days", 0)) <= 0
	return not bool(node.get("claimed", false)) \
		or bool(node.get("raided", false))


## Pure: a defender's guard-post patrol, a flattened oval
## in front of its building, heading along travel so the
## turn at each end is a turn and not a snap. Dens pace
## quick, stronghold warlords slow and wide. The oval
## stays inside the hex (radius 0.56) around the post.
## Pure: how hard a defender's legs work while it paces.
## Dens pace quick, warlords slow and heavy; unknown kinds
## never patrol, so they never step.
static func patrol_gait(kind: String) -> float:
	match kind:
		"den":
			return 0.45
		"farmstead", "sawmill", "mine":
			return 0.38
		"stronghold":
			return 0.30
	return 0.0


## Pure: a warband member at rest. The lead watches a
## narrow arc ahead; followers glance wider, each on its
## own phase so the file never turns as one puppet. The
## glance dwells at its extremes (shaped sine) instead of
## sweeping like a radar, and the weight shift stays
## inside a few centimeters so legs never read as steps.
static func warband_idle_pose(index: int, time: float) -> Dictionary:
	var lead := index <= 0
	var amp := 0.16 if lead else 0.42
	var rate := 0.45 if lead else 0.38
	var phase := float(maxi(index, 0)) * 1.7
	var s := sin(time * rate + phase)
	var shaped := signf(s) * pow(absf(s), 0.6)
	var sway := 0.015 if lead else 0.03
	var offset := Vector3(
		sway * sin(time * 0.5 + phase * 2.0), 0.0,
		sway * cos(time * 0.42 + phase))
	return {"heading": amp * shaped, "offset": offset}


static func patrol_pose(kind: String, time: float,
		phase: float) -> Dictionary:
	var amp := 0.20
	var depth := 0.10
	var rate := 0.55
	match kind:
		"farmstead", "sawmill", "mine":
			amp = 0.22
			rate = 0.45
		"stronghold":
			amp = 0.24
			depth = 0.12
			rate = 0.32
		"den":
			pass
		_:
			return {"offset": Vector3.ZERO, "heading": 0.0}
	var a := time * rate + phase
	var offset := Vector3(amp * sin(a), 0.0, depth * cos(a))
	var travel := Vector2(amp * cos(a), -depth * sin(a))
	return {"offset": offset,
		"heading": -atan2(travel.y, travel.x)}


## Who is actually marching: squad assignment, awake. Workers
## and the knocked out stay off the map, same gate Fight uses.
func _marching_roster() -> Array:
	var out: Array = []
	for creature in world.roster:
		if String(creature.get("assignment", "squad")) == "squad" \
				and int(creature.get("ko_days", 0)) <= 0:
			out.append(creature)
	if out.is_empty() and not world.roster.is_empty():
		out.append(world.roster[0])
	return out.slice(0, 6)


func _sync_warband() -> void:
	var roster := _marching_roster()
	var signature := ""
	for creature in roster:
		signature += "%s;" % String(creature.get("id", ""))
	if signature != _warband_signature:
		_warband_signature = signature
		for body in _warband_bodies:
			body.queue_free()
		_warband_bodies = []
		_warband_bubbles = []
		_last_speaker = -1
		for i in range(roster.size()):
			var body := CreatureBody.build(roster[i])
			body.scale = Vector3.ONE * (0.68 if i == 0 else 0.60)
			if i == 0:
				body.get_node("Nameplate").pixel_size = 0.0026
			else:
				body.get_node("Nameplate").visible = false
			_warband_layer.add_child(body)
			_warband_bodies.append(body)
			_warband_bubbles.append(TalkBubble.build(body, 2.35))
	if not _marching:
		_march_points = [hex_to_world(world.warband_pos) + Vector3(0, 0.03, 0)]
		_march_total = 0.0
		_march_s = 0.0
		_place_warband()


## Position and heading at arc length s along the march path.
## Negative s trails behind the start, which is where the file
## stands before the first step and at rest.
func _march_sample(s: float) -> Array:
	var back := Vector3(-0.94, 0, 0.34).normalized()
	if _march_points.size() < 2:
		return [_march_points[0] - back * s, -back]
	var remaining := s
	for i in range(1, _march_points.size()):
		var a: Vector3 = _march_points[i - 1]
		var b: Vector3 = _march_points[i]
		var seg := a.distance_to(b)
		if remaining <= seg:
			var dir := (b - a) / seg if seg > 0.0 else -back
			if remaining < 0.0:
				return [a + dir * remaining, dir]
			return [a.lerp(b, remaining / seg if seg > 0.0 else 0.0), dir]
		remaining -= seg
	var last: Vector3 = _march_points[_march_points.size() - 1]
	var prev: Vector3 = _march_points[_march_points.size() - 2]
	var dir := (last - prev).normalized()
	return [last + dir * remaining, dir]


func _place_warband() -> void:
	if _march_points.is_empty():
		return
	for i in range(_warband_bodies.size()):
		var sample := _march_sample(_march_s - float(i) * 0.62)
		var body: Node3D = _warband_bodies[i]
		body.position = sample[0]
		var dir: Vector3 = sample[1]
		body.rotation.y = -atan2(dir.z, dir.x)


## Mouse only: touch arrives emulated as mouse.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		_cam_zoom /= event.factor
		_apply_camera()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_zoom *= 0.9
			_apply_camera()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_zoom *= 1.1
			_apply_camera()
			return
	var pressed := false
	var released := false
	var at := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
		at = event.position
	elif event is InputEventMouseMotion and _dragging:
		_drag_dist += event.relative.length()
		_pan(event.relative)
		return
	else:
		return
	if pressed:
		_dragging = true
		_press_at = at
		_drag_dist = 0.0
	elif released:
		var was_drag := not _dragging or _drag_dist > 16.0
		_dragging = false
		if was_drag or _tap_blocked(at):
			return
		# Pop-ups leave on any outside tap; the next
		# tap is a fresh order (Micheal, 2026-12-25).
		if _popup.visible:
			_pending_cell = Vector2i(-1, -1)
			_popup.visible = false
			_sync_marker()
			return
		if _report_panel.visible:
			_report_panel.visible = false
			_fire_dawn()
			return
		_march_to(at)


## A tap is eaten only by a visible control actually under
## it. Pure over rects so the rule is pinned headless.
static func point_blocked(at: Vector2, rects: Array) -> bool:
	for rect in rects:
		if (rect as Rect2).has_point(at):
			return true
	return false


func _tap_blocked(at: Vector2) -> bool:
	var rects: Array = []
	for control in _tap_blockers:
		if is_instance_valid(control) and control.visible:
			rects.append(control.get_global_rect())
	return point_blocked(at, rects)


func _march_to(at: Vector2) -> void:
	if _marching:
		return
	var origin := _camera.project_ray_origin(at)
	var direction := _camera.project_ray_normal(at)
	if absf(direction.y) < 0.0001:
		return
	var t := -origin.y / direction.y
	if t < 0.0:
		return
	var hit := origin + direction * t
	var cell := Vector2i.ZERO
	var best := 1e9
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			var center := hex_to_world(Vector2i(x, y))
			var d := Vector2(hit.x - center.x, hit.z - center.z).length_squared()
			if d < best:
				best = d
				cell = Vector2i(x, y)
	_ask_march(cell)


func _ask_march(cell: Vector2i) -> void:
	_pending_cell = cell
	var node: Dictionary = world.node_at(cell)
	var where := String(node["name"]) if not node.is_empty() else "Open ground"
	var cost: int = world.path_cost(cell)
	var preview: String = world.node_preview(cell)
	var body := ("\n" + preview) if preview != "" else ""
	if cell == world.warband_pos:
		_popup_label.text = "Already here: %s.%s" % [where, body]
		_march_button.disabled = true
	elif cost > world.move_left:
		_popup_label.text = "March to %s?%s\nCosts %d, only %d move left today." % [where, body, cost, world.move_left]
		_march_button.disabled = true
	else:
		_popup_label.text = "March to %s?%s\nCosts %d of %d move." % [where, body, cost, world.move_left]
		_march_button.disabled = false
	_popup.visible = true
	_sync_marker()


## A confirmed march answers in the hand with one short buzz
## through the toolbox haptics addon; a refused march stays
## silent, so the buzz means the road was really paid for.
static func march_haptic_ms() -> int:
	return 30


func _buzz_march() -> void:
	if _haptics == null:
		_haptics = Haptics.new()
		add_child(_haptics)
	_haptics.pulse(march_haptic_ms())


func _confirm_march() -> void:
	if _pending_cell.x < 0 or _marching:
		return
	var cell := _pending_cell
	_pending_cell = Vector2i(-1, -1)
	_popup.visible = false
	var result: Dictionary = world.move_to(cell)
	if bool(result["ok"]):
		_buzz_march()
		var node: Dictionary = world.node_at(cell)
		_message = "Marched. %s" % (node["name"] if not node.is_empty() else "Open ground.")
		_rebuild()
		# Walk the road that was paid for, hex by hex. The map
		# already shows the destination; the squad earns it.
		_march_points = []
		for step in result.get("path", []):
			_march_points.append(hex_to_world(step) + Vector3(0, 0.03, 0))
		_march_total = 0.0
		for i in range(1, _march_points.size()):
			_march_total += _march_points[i - 1].distance_to(_march_points[i])
		_march_s = 0.0
		_marching = _march_total > 0.0
		_place_warband()
	else:
		_message = "Cannot march: %s." % result["reason"]
		_refresh_ui()


func _fight() -> void:
	if _marching:
		_message = "The warband is still marching."
		_refresh_ui()
		return
	var node: Dictionary = world.node_at(world.warband_pos)
	var gate: Dictionary = world.can_fight(node)
	if not bool(gate["ok"]):
		_message = gate["reason"] + "."
		_refresh_ui()
		return
	var gs = get_node_or_null("/root/GameState")
	if gs == null or gs.expedition != world:
		_message = "No empire state to fight from."
		_refresh_ui()
		return
	var marching := 0
	for creature in world.roster:
		if String(creature.get("assignment", "squad")) == "squad" and int(creature.get("ko_days", 0)) <= 0:
			marching += 1
	if marching == 0:
		_message = "Nobody is marching. Recall workers on the Farm first."
		_refresh_ui()
		return
	var levels := Battle.generate_levels(
		gs.expedition.day * 100003 + node["id"].hash(), 9, 12)
	if node["kind"] == "stronghold" and node["id"] == "stronghold_wall":
		levels = {Vector2i(7, 3): 2, Vector2i(7, 7): 2, Vector2i(8, 5): 3, Vector2i(6, 5): 1}
	gs.pending_battle = {
		"node_id": node["id"],
		"units": world.battle_roster(node),
		"levels": levels,
	}
	get_tree().change_scene_to_file("res://main.tscn")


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


## Odd-r pointy-top hex, same gapless tiling as battle.
static func hex_to_world(pos: Vector2i, level: int = 0) -> Vector3:
	return Vector3(
		(float(pos.x) + 0.5 * float(pos.y & 1)) * 0.97 - 7.5,
		0.30 * float(level),
		float(pos.y) * 0.84 - 4.6)


func _hex_tile(pos: Vector2i, level: int, cap_color: Color) -> void:
	var top := hex_to_world(pos, level)
	var cliff := MeshInstance3D.new()
	var cliff_mesh := CylinderMesh.new()
	cliff_mesh.top_radius = 0.56
	cliff_mesh.bottom_radius = 0.58
	cliff_mesh.height = 0.28 + 0.30 * float(level)
	cliff_mesh.radial_segments = 6
	cliff.mesh = cliff_mesh
	cliff.position = Vector3(top.x, top.y - cliff_mesh.height / 2.0, top.z)
	var cliff_mat := StandardMaterial3D.new()
	cliff_mat.albedo_color = Color(0.42, 0.36, 0.28).darkened(0.08 * float(level))
	cliff.material_override = cliff_mat
	_world.add_child(cliff)
	var cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.56
	cap_mesh.bottom_radius = 0.56
	cap_mesh.height = 0.09
	cap_mesh.radial_segments = 6
	cap.mesh = cap_mesh
	cap.position = Vector3(top.x, top.y - 0.02, top.z)
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = cap_color
	cap.material_override = cap_mat
	cap.name = "Hex_%d_%d" % [pos.x, pos.y]
	_world.add_child(cap)
	if pos.x >= 0 and pos.y >= 0 and pos.x < Expedition.MAP_W \
			and pos.y < Expedition.MAP_H:
		_tile_mats[pos] = cap_mat


## Ground, apron, forest, mountains: built once. Fog
## repaints tile materials in place; nothing here is
## freed or recreated on a tap, march, or End Day.
func _build_static() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(31, 24)
	ground.mesh = plane
	ground.position = Vector3(0, -0.18, 0)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.40, 0.48, 0.70)
	ground.material_override = ground_mat
	_world.add_child(ground)
	for ay in range(-5, Expedition.MAP_H + 5):
		for ax in range(-5, Expedition.MAP_W + 5):
			if ax >= 0 and ay >= 0 and ax < Expedition.MAP_W and ay < Expedition.MAP_H:
				continue
			_hex_tile(Vector2i(ax, ay), 0,
				Color(0.44, 0.52, 0.74).darkened(0.05 * float(absi(ax + ay) % 3)))
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			_hex_tile(Vector2i(x, y), 0, Color(0.36, 0.56, 0.29))
	for spot in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(5, 0), Vector2i(7, 0), Vector2i(0, 2), Vector2i(9, 2), Vector2i(5, 6), Vector2i(9, 6), Vector2i(13, 3), Vector2i(15, 7), Vector2i(4, 10), Vector2i(10, 10), Vector2i(14, 10), Vector2i(2, 9)]:
		var base: Vector3 = hex_to_world(spot)
		_cone(_dynamic, base + Vector3(0, 0.55, 0), 0.40, 1.1, Color(0.20, 0.42, 0.22))
		_box(_dynamic, base + Vector3(0, 0.12, 0), Vector3(0.14, 0.3, 0.14), Color(0.40, 0.28, 0.18))
	for spot in [Vector2i(1, 0), Vector2i(6, 0), Vector2i(8, 0), Vector2i(13, 0), Vector2i(15, 3), Vector2i(7, 11)]:
		var base: Vector3 = hex_to_world(spot)
		_cone(_dynamic, base + Vector3(0, 0.65, -0.15), 0.55, 1.3, Color(0.55, 0.52, 0.48))
	_build_decor()
	# Fog of war is mist, not black paint (Micheal,
	# 2026-12-25): a translucent cap over every playable
	# hex, shown while unexplored, plus soft puffs that
	# drift over the dark. Terrain hints through.
	var fog_mesh := CylinderMesh.new()
	fog_mesh.top_radius = 0.58
	fog_mesh.bottom_radius = 0.58
	fog_mesh.height = 0.10
	fog_mesh.radial_segments = 6
	var fog_mat := StandardMaterial3D.new()
	fog_mat.albedo_color = Color(0.50, 0.58, 0.85, 0.44)
	fog_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fog_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			var pos := Vector2i(x, y)
			var cap := MeshInstance3D.new()
			cap.mesh = fog_mesh
			cap.material_override = fog_mat
			var top := hex_to_world(pos)
			cap.position = Vector3(top.x, 0.16, top.z)
			_world.add_child(cap)
			_fog_caps[pos] = cap
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.5
	puff_mesh.height = 1.0
	puff_mesh.radial_segments = 12
	puff_mesh.rings = 6
	var puff_mat := StandardMaterial3D.new()
	puff_mat.albedo_color = Color(0.78, 0.84, 1.0, 0.16)
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var puff_rng := RandomNumberGenerator.new()
	puff_rng.seed = 20261225
	for i in range(56):
		var cell := Vector2i(puff_rng.randi_range(0, Expedition.MAP_W - 1),
			puff_rng.randi_range(0, Expedition.MAP_H - 1))
		var puff := MeshInstance3D.new()
		puff.mesh = puff_mesh
		puff.material_override = puff_mat
		puff.scale = Vector3(2.6, 0.55, 1.9)
		var base := hex_to_world(cell)
		puff.position = base + Vector3(0, 0.42, 0)
		_world.add_child(puff)
		_fog_puffs.append({"node": puff, "cell": cell,
			"base": puff.position,
			"phase": puff_rng.randf() * TAU})
	# Pending-march marker: one ring, moved, never rebuilt.
	_marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.54
	_marker.mesh = ring
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(1.0, 0.82, 0.25)
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(1.0, 0.75, 0.20)
	marker_mat.emission_energy_multiplier = 0.6
	_marker.material_override = marker_mat
	_marker.visible = false
	add_child(_marker)


## The actual map under the fog: deterministic terrain
## per hex, same every visit. River south with an east
## bend, road east with a sawmill branch, bog where the
## core charges double, forest and hill country between.
static func terrain_kind(pos: Vector2i) -> String:
	if pos.y == 11 or (pos.x == 13 and pos.y >= 8):
		return "river"
	if pos.y == 4 or (pos.x == 8 and pos.y >= 4 and pos.y <= 7) \
			or (pos.x >= 12 and pos.y == 5):
		return "road"
	var h := absi(pos.x * 73856093 ^ pos.y * 19349663) % 100
	if h < 26:
		return "forest"
	if h < 36:
		return "hill"
	return "grass"


static func terrain_color(pos: Vector2i, cost: int) -> Color:
	if cost == 2:
		return Color(0.24, 0.44, 0.40)
	match terrain_kind(pos):
		"river":
			return Color(0.20, 0.42, 0.72)
		"road":
			return Color(0.64, 0.52, 0.35)
		"forest":
			return Color(0.24, 0.44, 0.24)
		"hill":
			return Color(0.55, 0.50, 0.38)
		_:
			var shade := 0.04 * float(absi(pos.x * 31 + pos.y * 17) % 3)
			return Color(0.36, 0.56, 0.29).darkened(shade)


## Trees, rocks, bushes, reeds on every hex that earns
## them, so the fog lies over a built place and explored
## ground reads as country, not checkerboard. Node,
## road, and river hexes stay clear for structures and
## marching. Apron gets fog-dark tree silhouettes so the
## world continues past the map edge.
func _build_decor() -> void:
	var node_hexes := {}
	for node in world.nodes:
		node_hexes[node["pos"]] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			var pos := Vector2i(x, y)
			if node_hexes.has(pos):
				continue
			var kind := terrain_kind(pos)
			var base := hex_to_world(pos)
			if world.terrain_cost(pos) == 2:
				for i in range(3):
					_cone(_world, base + Vector3(
						rng.randf_range(-0.3, 0.3), 0.22,
						rng.randf_range(-0.3, 0.3)),
						0.07, 0.45, Color(0.30, 0.55, 0.45))
			elif kind == "forest":
				for i in range(rng.randi_range(2, 3)):
					var at := base + Vector3(
						rng.randf_range(-0.32, 0.32), 0,
						rng.randf_range(-0.32, 0.32))
					_cone(_world, at + Vector3(0, 0.52, 0),
						rng.randf_range(0.26, 0.38),
						rng.randf_range(0.85, 1.25),
						Color(0.18, 0.40, 0.20).lightened(
							rng.randf_range(0.0, 0.12)))
					_box(_world, at + Vector3(0, 0.10, 0),
						Vector3(0.11, 0.24, 0.11),
						Color(0.40, 0.28, 0.18))
			elif kind == "hill":
				_cone(_world, base + Vector3(
					rng.randf_range(-0.15, 0.15), 0.34,
					rng.randf_range(-0.15, 0.15)),
					rng.randf_range(0.38, 0.52),
					rng.randf_range(0.6, 0.95),
					Color(0.52, 0.49, 0.45))
				_cone(_world, base + Vector3(0.28, 0.18, 0.22),
					0.20, 0.38, Color(0.46, 0.43, 0.40))
			elif kind == "grass" and rng.randf() < 0.4:
				var bush := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = 0.22
				sphere.height = 0.44
				sphere.radial_segments = 10
				sphere.rings = 5
				bush.mesh = sphere
				bush.scale = Vector3(1.2, 0.7, 1.2)
				bush.position = base + Vector3(
					rng.randf_range(-0.3, 0.3), 0.14,
					rng.randf_range(-0.3, 0.3))
				var bush_mat := StandardMaterial3D.new()
				bush_mat.albedo_color = Color(0.28, 0.50, 0.26)
				bush.material_override = bush_mat
				_world.add_child(bush)
	for i in range(70):
		var ax := rng.randi_range(-7, Expedition.MAP_W + 6)
		var ay := rng.randi_range(-7, Expedition.MAP_H + 6)
		if ax >= 0 and ay >= 0 and ax < Expedition.MAP_W \
				and ay < Expedition.MAP_H:
			continue
		var base := hex_to_world(Vector2i(ax, ay))
		_cone(_world, base + Vector3(0, 0.55, 0),
			rng.randf_range(0.30, 0.45),
			rng.randf_range(0.9, 1.4), Color(0.30, 0.38, 0.52))

## Fog and terrain paint, in place on stored materials.
func _paint_tiles() -> void:
	for pos in _tile_mats:
		var color := terrain_color(pos, world.terrain_cost(pos))
		var explored: bool = world.is_explored(pos)
		if not explored:
			# Terrain hinted through mist, never a black slab.
			color = color.darkened(0.45).lerp(
				Color(0.30, 0.36, 0.52), 0.45)
		(_tile_mats[pos] as StandardMaterial3D).albedo_color = color
		if _fog_caps.has(pos):
			(_fog_caps[pos] as MeshInstance3D).visible = not explored
	for puff in _fog_puffs:
		(puff["node"] as MeshInstance3D).visible = \
			not world.is_explored(puff["cell"])


## State changed: repaint fog, rebuild structures and
## defenders, refresh words. Taps never call this.
func _rebuild() -> void:
	_paint_tiles()
	_defenders = []
	for child in _dynamic.get_children():
		child.queue_free()
	var gs_early = get_node_or_null("/root/GameState")
	var objective_id := ""
	if gs_early != null and gs_early.expedition == world:
		objective_id = gs_early.objective_target()
	_objective_ring = null
	for node in world.nodes:
		var pos: Vector2i = node["pos"]
		if not world.is_explored(pos) and not bool(node["claimed"]) and String(node["id"]) != objective_id:
			continue
		var base: Vector3 = hex_to_world(pos)
		var claimed := bool(node["claimed"])
		var raided := bool(node["raided"])
		var tint := Color(0.85, 0.65, 0.25) if claimed else Color(0.55, 0.45, 0.40)
		if raided:
			tint = Color(0.75, 0.25, 0.20)
		match String(node["kind"]):
			"homestead":
				_box(_dynamic, base + Vector3(0, 0.35, 0), Vector3(0.7, 0.7, 0.7), Color(0.65, 0.5, 0.35))
				_cone(_dynamic, base + Vector3(0, 0.95, 0), 0.55, 0.5, Color(0.55, 0.3, 0.2))
			"den":
				_cone(_dynamic, base + Vector3(0, 0.3, 0), 0.42, 0.6, tint.darkened(0.2))
			"farmstead":
				_box(_dynamic, base + Vector3(0, 0.25, 0), Vector3(0.75, 0.5, 0.6), tint)
				_cone(_dynamic, base + Vector3(0, 0.7, 0), 0.5, 0.4, Color(0.85, 0.7, 0.25))
			"sawmill":
				_box(_dynamic, base + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7), tint)
				_cone(_dynamic, base + Vector3(0, 0.85, 0), 0.4, 0.5, Color(0.3, 0.55, 0.3))
			"mine":
				_cone(_dynamic, base + Vector3(0, 0.45, 0), 0.55, 0.9, tint.darkened(0.1))
			"stronghold":
				_box(_dynamic, base + Vector3(0, 0.42, 0), Vector3(0.68, 0.85, 0.68), tint)
				_cone(_dynamic, base + Vector3(0, 1.05, 0), 0.40, 0.45, Color(0.3, 0.28, 0.35))
			"spire":
				var spire_color := Color(0.75, 0.7, 0.95) if world.spire_unlocked() else Color(0.4, 0.4, 0.5)
				_cone(_dynamic, base + Vector3(0, 0.8, 0), 0.38, 1.6, spire_color)
		# The first defender paces its guard post in front of
		# the building: the Keep a den fight would flag, the
		# lead guard on a resource node, the first warlord
		# beast (real hybrid, real parts) on a stronghold.
		if defender_shown(node):
			var kind := String(node["kind"])
			var preview: Dictionary
			if kind == "stronghold":
				var squad_kind := "swarm" \
					if String(node["id"]) == "stronghold_swarm" \
					else "wall"
				preview = world.warlord_squad(squad_kind)[0]
			else:
				preview = {"id": "preview_%s" % node["id"],
					"name": node["name"],
					"dominant": node["bloodlines"][0],
					"second": "", "parts": {}}
			var guard_body := CreatureBody.build(preview)
			guard_body.scale = Vector3.ONE \
				* (0.72 if kind == "stronghold" else 0.55)
			var post := base + Vector3(0.10, 0.03, 0.34)
			guard_body.position = post
			guard_body.get_node("Nameplate").visible = false
			guard_body.set("gait_floor", patrol_gait(kind))
			_dynamic.add_child(guard_body)
			_defenders.append({"body": guard_body,
				"base": post, "kind": kind,
				"phase": float(pos.x * 7 + pos.y * 13) * 0.37})
		# A guarded node wears a steel ring at its feet, wider
		# and lower than the gold objective ring, so safe reads
		# at map zoom without opening the preview.
		if guard_ring_shown(node):
			var guard_ring := MeshInstance3D.new()
			var guard_mesh := TorusMesh.new()
			guard_mesh.inner_radius = 0.78
			guard_mesh.outer_radius = 0.88
			guard_ring.mesh = guard_mesh
			guard_ring.position = base + Vector3(0, 0.06, 0)
			var guard_mat := StandardMaterial3D.new()
			guard_mat.albedo_color = Color(0.62, 0.78, 0.95)
			guard_mat.emission_enabled = true
			guard_mat.emission = Color(0.45, 0.65, 0.95)
			guard_mat.emission_energy_multiplier = 0.55
			guard_ring.material_override = guard_mat
			guard_ring.name = "GuardRing_%s" % node["id"]
			_dynamic.add_child(guard_ring)
		var label := Label3D.new()
		label.text = node["name"]
		label.position = base + Vector3(0, 1.62, 0)
		label.font_size = 48
		label.pixel_size = 0.0042
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = 10
		label.modulate = Color(1.0, 0.85, 0.35) if String(node["id"]) == objective_id else Color.WHITE
		label.outline_size = 10
		_dynamic.add_child(label)
	if objective_id != "":
		var target: Dictionary = world.node_by_id(objective_id)
		if not target.is_empty():
			_objective_ring = MeshInstance3D.new()
			var ring_mesh := TorusMesh.new()
			ring_mesh.inner_radius = 0.58
			ring_mesh.outer_radius = 0.72
			_objective_ring.mesh = ring_mesh
			_objective_ring.position = hex_to_world(target["pos"]) + Vector3(0, 0.12, 0)
			var ring_mat := StandardMaterial3D.new()
			ring_mat.albedo_color = Color(1.0, 0.82, 0.25)
			ring_mat.emission_enabled = true
			ring_mat.emission = Color(1.0, 0.75, 0.20)
			ring_mat.emission_energy_multiplier = 0.7
			_objective_ring.material_override = ring_mat
			_objective_ring.name = "ObjectiveRing"
			_dynamic.add_child(_objective_ring)
	_sync_marker()
	# Warband: the marching squad in file, on its own layer so
	# this rebuild cannot teleport it mid-march.
	_sync_warband()
	_refresh_ui()


func _sync_marker() -> void:
	if _marker == null:
		return
	_marker.visible = _pending_cell.x >= 0
	if _marker.visible:
		_marker.position = hex_to_world(_pending_cell) + Vector3(0, 0.10, 0)


## Words and button gates only. Cheap enough for a tap.
func _refresh_ui() -> void:
	_title.text = "Day %d  ·  Move %d" % [world.day, world.move_left]
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition == world:
		_objective.text = gs.objective()
	# Fight only lights up where a fight can actually start,
	# and the status line says why it waits.
	var gate: Dictionary = world.can_fight(world.node_at(world.warband_pos))
	var marching := 0
	for creature in world.roster:
		if String(creature.get("assignment", "squad")) == "squad" and int(creature.get("ko_days", 0)) <= 0:
			marching += 1
	var fight_ready := bool(gate["ok"]) and marching > 0
	if _fight_button != null:
		_fight_button.disabled = not fight_ready
	var status_text := _message
	if not fight_ready and not world.node_at(world.warband_pos).is_empty():
		var why := String(gate["reason"])
		if marching == 0:
			why = "nobody marching"
		status_text += "  Fight waits: %s." % why
	_status.text = status_text
	# Late resources stay off the bar until first owned, so a
	# day-one player reads only what the day can spend.
	var parts: Array = ["Wood %d" % int(world.inventory["wood"]),
		"Fiber %d" % int(world.inventory["fiber"]),
		"Nets %d" % int(world.inventory["net"])]
	if int(world.inventory["stone"]) > 0:
		parts.append("Stone %d" % int(world.inventory["stone"]))
	if int(world.inventory["heirloom_core"]) > 0:
		parts.append("Cores %d" % int(world.inventory["heirloom_core"]))
	if int(world.inventory["pristine_catalyst"]) > 0:
		parts.append("Catalysts %d" % int(world.inventory["pristine_catalyst"]))
	_resource_bar.text = "   ".join(parts)
