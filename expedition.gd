extends Node3D
## Expedition map in 3D. Tap a tile to march the warband, stand on
## a node and Fight: the battle core runs the gambits, captures
## join the roster, wins claim nodes. End Day pays node yields,
## respawns dens, and risks raids on unguarded nodes.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const IconSet = preload("res://src/icon_set.gd")
const Palette = preload("res://src/palette.gd")
const StageEdges = preload("res://src/stage_edges.gd")
const Expedition = preload("res://src/expedition.gd")
const Battle = preload("res://src/battle.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const PlayerAvatar = preload("res://src/player_avatar.gd")
const MapStructures = preload("res://src/map_structures.gd")
const CacheBeacon = preload("res://src/cache_beacon.gd")
const MarchChip = preload("res://src/march_chip.gd")
const OpeningArt = preload("res://src/opening_art.gd")
const SettingsLive = preload("res://src/settings_live.gd")
const MapTerrain = preload("res://src/map_terrain.gd")
const Haptics = preload("res://addons/haptics/haptics.gd")
const Hud = preload("res://addons/hud_kit/hud_kit.gd")
const DawnBanner = preload("res://src/dawn_banner.gd")
const UiMotion = preload("res://src/ui_motion.gd")
const TalkBubble = preload("res://addons/talk_bubble/talk_bubble.gd")
const Chatter = preload("res://src/chatter.gd")
const Backdrop = preload("res://src/backdrop.gd")
const WeatherAir = preload("res://src/weather_air.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")
const FatScrollbar = preload(
	"res://addons/fat_scrollbar/fat_scrollbar.gd")

var world = Expedition.new()
var _camera: Camera3D
var _world: Node3D
var _title: Label
var _status: Label
var _message := ""
var _resource_bar: HBoxContainer
var _cam_target := Vector3(0, 0, -0.2)
var _cam_offset := Vector3(3.2, 5.8, 4.6)
# Base zoom only: Camera distance applies live in
# _apply_camera (TODO 1), never baked in at entry.
var _cam_zoom := 1.15
var _dragging := false
var _press_at := Vector2.ZERO
var _drag_dist := 0.0
## Live touch points by index, for two-finger pinch.
## Magnify gestures alone never reached the phone
## (farm learned this first), so pinch is tracked
## from raw touches; magnify/wheel stay desktop paths.
var _touches := {}
var _pinch_dist := 0.0
var _pending_cell := Vector2i(-1, -1)
var _popup: Panel
var _popup_label: Label
var _chip_state: Label
var _chip_cost: Label
var _chip_icon: TextureRect
var _chip_state_icon: TextureRect
var _chip_pointer: Panel
var _chip_cancel: Button
var _chip_spec: Dictionary = {}
var _chip_wanted := false
var _march_button: Button
var _objective_card: Panel
var _ui_layer: CanvasLayer
var _takeover_root: Control
var _report_panel: Panel
var _report_scroll: ScrollContainer
var _report_label: Label
var _fight_button: Button
var _end_button: Button
var _menu_button: Button
var _action_bar: Panel
var _bar_wide := -1
var _chips_width := 0.0
var _menu_panel: Panel
var _pause = PauseToolkit.new()
var _settings_panel: Control
var _settings_res: Resource
# The real controls that eat a tap (buttons, bars, panels).
# A march tap anywhere else marches, even low on the map:
# the old fixed bottom dead zone ate lower hexes silently
# (new player audit 14).
var _tap_blockers: Array = []
var _objective_ring: MeshInstance3D
var _objective_beacon: MeshInstance3D
var _objective_beam: MeshInstance3D
var _cache_beacons: Array = []
var _path_dots: Array = []
var _path_dot_bases: Array = []
var _fight_ready := false
var _objective_arrow: Label
var _objective_dist: Label
var _spire_horizon: TextureRect
var _pulse := 0.0
var _objective_cache := ""
var _objective_cache_at := -9.0
# The warband lives outside _world so a map rebuild (fog,
# objective, resources) never teleports or respawns it. On a
# march the lead walks the paid-for path and the squad follows
# in file behind it; idle, they stand in that same file.
var _warband_layer: Node3D
var _weather = null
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
var _tile_mm: MultiMesh
var _fog_mm: MultiMesh
var _tile_colors := PackedColorArray()
var _tile_centers := PackedVector3Array()
# Decor instancing per mesh family, with the hex each
# instance belongs to and its explored transform.
# Unexplored instances sit at zero scale: decor is
# country truth and never leaks through fog. Paint
# diffs against _painted_explored so a march only
# touches the hexes it just revealed.
var _decor_mm := {}
var _decor_transforms := {}
var _decor_colors := {}
var _decor_hex := {}
var _painted_explored := {}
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
	_consume_takeover()


## Android Back: close the open panel first, then up
## to the title, saving on the way.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _takeover_root != null and is_instance_valid(_takeover_root) \
			and _takeover_root.visible:
		_dismiss_takeover()
		return
	if _settings_panel != null and _settings_panel.visible:
		_settings_panel.close()
		return
	if _popup != null and _chip_wanted:
		_cancel_march()
		return
	if _report_open():
		_dismiss_report()
		return
	var gs = get_node_or_null("/root/GameState")
	if gs != null:
		gs.save_game()
		get_tree().change_scene_to_file("res://homestead.tscn")
	else:
		get_tree().change_scene_to_file("res://title.tscn")


## Objective presentation input, core truth only.
## GameState owns the objective when it owns this
## world; a bare scene (render walk, probe) falls
## back to the day-one read off the world itself,
## never to an invented objective.
func _objective_input() -> Dictionary:
	var gs = get_node_or_null("/root/GameState")
	var objective_id := ""
	if gs != null and gs.expedition == world:
		objective_id = gs.objective_target()
	elif world.day == 1 and world.roster.size() <= 1:
		objective_id = "den_briar"
	var target: Dictionary = world.node_by_id(objective_id)
	var distance := 0
	if not target.is_empty():
		distance = Expedition._hex_distance(
			world.warband_pos, target["pos"])
	return {
		"day": world.day,
		"objective_id": objective_id,
		"target_name": String(target.get("name", "")),
		"distance": distance,
		"explored_target": not target.is_empty() \
			and world.is_explored(target["pos"]),
		"roster_size": world.roster.size(),
	}


func _objective_spec() -> Dictionary:
	return OpeningArt.objective_spec(_objective_input())


## Claimed-place seal panel, shown once when the
## battle scene hands a claim back through GameState
## meta. Presentation only: core already claimed the
## node and paid the rewards; Continue dismisses.
func show_takeover(node_id: String, rewards: Dictionary,
		captured_names: Array) -> void:
	var node: Dictionary = world.node_by_id(node_id)
	if node.is_empty() or _ui_layer == null:
		return
	_dismiss_takeover()
	var gs = get_node_or_null("/root/GameState")
	var next_name := ""
	if gs != null and gs.expedition == world:
		var next_node: Dictionary = world.node_by_id(
			gs.objective_target())
		next_name = String(next_node.get("name", ""))
	var spec := OpeningArt.takeover_spec(node, rewards,
		captured_names, next_name)
	_takeover_root = OpeningArt.build_takeover(spec,
		func() -> void: _dismiss_takeover())
	_ui_layer.add_child(_takeover_root)
	var panel := _takeover_root.get_node_or_null(
		"TakeoverPanel") as Panel
	if panel != null:
		Screen.fit(panel)
	_tap_blockers.append(_takeover_root)
	OpeningArt.play_takeover(_takeover_root,
		SettingsLive.reduce_motion())


func _dismiss_takeover() -> void:
	if _takeover_root != null \
			and is_instance_valid(_takeover_root):
		_tap_blockers.erase(_takeover_root)
		_takeover_root.queue_free()
	_takeover_root = null


func _consume_takeover() -> void:
	var gs = get_node_or_null("/root/GameState")
	if gs == null or gs.expedition != world \
			or not gs.has_meta("takeover_presentation"):
		return
	var handed: Dictionary = gs.get_meta(
		"takeover_presentation")
	gs.remove_meta("takeover_presentation")
	show_takeover(String(handed.get("node_id", "")),
		handed.get("rewards", {}),
		handed.get("captured", []))


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.shadow_enabled = false
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	Backdrop.install(self, "map")
	environment.background_mode = Environment.BG_CANVAS
	Palette.apply_light("map", sun, environment)
	# Phase light answers the farm clock; palette row is
	# the fallback shape, weather anchors move it by phase.
	WeatherAir.apply_light(sun, environment,
		_clock_fraction())
	# Horizon melt: distant fog hexes fade into the plate
	# sky by depth, explored ground stays crisp.
	StageEdges.apply_map_fog(environment)
	env.environment = environment
	add_child(env)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_cam_target = hex_to_world(world.warband_pos)
	# Opening frame (presentation only): home, road,
	# fog edge, and the Thorn Den gold beacon share
	# one frame, so the first surprise reads close
	# without moving the den or thinning the fog.
	var opening := _objective_spec()
	if bool(opening["is_opening"]):
		var den: Dictionary = world.node_by_id("den_briar")
		if not den.is_empty():
			_cam_target = _cam_target.lerp(
				hex_to_world(den["pos"]),
				float(opening["camera_blend"]))
		var view := get_viewport().get_visible_rect().size
		_cam_zoom = float(opening["zoom_landscape"] \
			if view.x > view.y else opening["zoom_portrait"])
		if view.x > view.y:
			# Landscape card covers the northwest;
			# frame a breath north so home and the
			# warband sit below the card, not under it.
			_cam_target.z -= 0.9
	_apply_camera()
	_world = Node3D.new()
	add_child(_world)
	_dynamic = Node3D.new()
	add_child(_dynamic)
	_warband_layer = Node3D.new()
	add_child(_warband_layer)
	# Explored-edge air only: the box hugs the warband
	# reveal, so no particle ever spawns over fog.
	_weather = WeatherAir.new()
	add_child(_weather)
	_weather.configure("map", "off", _clock_fraction(),
		world.day, 20261224,
		hex_to_world(world.warband_pos) + Vector3(0, 0.9, 0),
		Vector3(2.3, 0.9, 2.3))


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	_ui_layer = layer
	add_child(layer)
	_title = Label.new()
	_title.anchor_right = 1.0
	_title.offset_left = 30
	_title.offset_top = 24
	_title.offset_right = -30
	_title.offset_bottom = 84
	_title.add_theme_font_size_override("font_size", 36)
	_title.add_theme_color_override("font_color", Palette.CREAM)
	_title.add_theme_color_override("font_shadow_color", Palette.TEXT_SHADOW)
	_title.add_theme_constant_override("shadow_offset_x", 2)
	_title.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_title)
	# Spire horizon: destination visible, fog honest
	# (gate and tint in src/map_structures.gd). East
	# at screen right below the compass, base melted
	# into mist by shader, no words, eats no taps.
	# Card and compass draw over it.
	_spire_horizon = TextureRect.new()
	_spire_horizon.name = "SpireHorizon"
	_spire_horizon.texture = IconSet.texture(
		IconSet.node_icon("spire"), 256)
	_spire_horizon.expand_mode = \
		TextureRect.EXPAND_IGNORE_SIZE
	_spire_horizon.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_spire_horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spire_horizon.anchor_left = 1.0
	_spire_horizon.anchor_right = 1.0
	_spire_horizon.offset_left = -166
	_spire_horizon.offset_top = 92
	_spire_horizon.offset_right = -6
	_spire_horizon.offset_bottom = 252
	var horizon_shader := Shader.new()
	horizon_shader.code = "shader_type canvas_item;\n" \
		+ "void fragment() {\n" \
		+ "COLOR.a *= smoothstep(1.0, 0.52, UV.y)" \
		+ " * smoothstep(0.0, 0.18, UV.x)" \
		+ " * smoothstep(1.0, 0.82, UV.x);\n}\n"
	var horizon_mat := ShaderMaterial.new()
	horizon_mat.shader = horizon_shader
	_spire_horizon.material = horizon_mat
	layer.add_child(_spire_horizon)
	# Objective card: place name and distance only.
	# Beacon and ring in the world do the pointing.
	# Compass stays top right for offscreen targets;
	# card never eats a march tap.
	_objective_card = OpeningArt.build_objective_card()
	_objective_card.offset_left = 18
	_objective_card.offset_top = 72
	_objective_card.offset_right = 358
	_objective_card.offset_bottom = 160
	Screen.wide(_objective_card, 0, 0, 0, 0, 18, 64, 358, 152)
	layer.add_child(_objective_card)
	# Compass: gold arrow plus hex distance, top right,
	# only while the beacon itself is offscreen. When
	# the ring is in frame it needs no second pointer.
	_objective_arrow = Label.new()
	_objective_arrow.text = "\u25b6"
	_objective_arrow.anchor_left = 1.0
	_objective_arrow.anchor_right = 1.0
	_objective_arrow.offset_left = -96
	_objective_arrow.offset_top = 18
	_objective_arrow.offset_right = -24
	_objective_arrow.offset_bottom = 90
	_objective_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_objective_arrow.pivot_offset = Vector2(36, 36)
	_objective_arrow.add_theme_font_size_override("font_size", 44)
	_objective_arrow.add_theme_color_override("font_color", Palette.BRIGHT_GOLD)
	_objective_arrow.add_theme_color_override("font_shadow_color", Palette.TEXT_SHADOW)
	_objective_arrow.add_theme_constant_override("shadow_offset_x", 2)
	_objective_arrow.add_theme_constant_override("shadow_offset_y", 2)
	_objective_arrow.visible = false
	layer.add_child(_objective_arrow)
	_objective_dist = Label.new()
	_objective_dist.anchor_left = 1.0
	_objective_dist.anchor_right = 1.0
	_objective_dist.offset_left = -116
	_objective_dist.offset_top = 88
	_objective_dist.offset_right = -4
	_objective_dist.offset_bottom = 124
	_objective_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_dist.add_theme_font_size_override("font_size", 24)
	_objective_dist.add_theme_color_override("font_color", Palette.CREAM)
	_objective_dist.add_theme_color_override("font_shadow_color", Palette.TEXT_SHADOW)
	_objective_dist.add_theme_constant_override("shadow_offset_x", 2)
	_objective_dist.add_theme_constant_override("shadow_offset_y", 2)
	_objective_dist.visible = false
	layer.add_child(_objective_dist)
	_status = Label.new()
	_status.anchor_top = 1.0
	_status.anchor_bottom = 1.0
	_status.offset_left = 30
	_status.offset_top = -244
	_status.anchor_right = 1.0
	_status.offset_right = -30
	_status.offset_bottom = -188
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 25)
	_status.add_theme_color_override("font_color", Palette.CREAM)
	_status.add_theme_color_override("font_shadow_color", Palette.TEXT_SHADOW)
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_status, 0, 1, 0, 1, 30, -244, 470, -188)
	layer.add_child(_status)
	# Proper UI (Micheal, 2026-12-25): one bottom bar
	# panel carries resources and actions together, so
	# safe-area shift moves one rect and chips can never
	# slide behind buttons. Portrait stacks chips over
	# buttons; landscape runs one row. Menu dropdown
	# holds the doors. No cyan block grid.
	var action_bar := Panel.new()
	_action_bar = action_bar
	action_bar.name = "MapBottomBar"
	action_bar.anchor_top = 1.0
	action_bar.anchor_right = 1.0
	action_bar.anchor_bottom = 1.0
	action_bar.offset_top = -176
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(Palette.DEEP_INDIGO, 0.94)
	bar_style.border_color = Palette.GOLD
	bar_style.border_width_top = 3
	action_bar.add_theme_stylebox_override("panel", bar_style)
	Screen.wide(action_bar, 0, 1, 1, 1, 0, -104, 0, 0)
	layer.add_child(action_bar)
	_tap_blockers.append(action_bar)
	_resource_bar = HBoxContainer.new()
	_resource_bar.name = "ResourceBar"
	_resource_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_resource_bar.add_theme_constant_override("separation", 22)
	_resource_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resource_bar.anchor_right = 1.0
	_resource_bar.offset_left = 18
	_resource_bar.offset_top = 10
	_resource_bar.offset_right = -12
	_resource_bar.offset_bottom = 66
	action_bar.add_child(_resource_bar)
	_fight_button = _button(layer, "Fight", Vector2(24, -88),
		func() -> void: _fight())
	IconSet.on_button(_fight_button, "icon_ui_fight", 40)
	layer.remove_child(_fight_button)
	action_bar.add_child(_fight_button)
	_place_bar_button(_fight_button, 0.0, 24, 224)
	var end_button := _button(layer, "End Day", Vector2(240, -88),
		func() -> void: _end_day_pressed())
	IconSet.on_button(end_button, "icon_ui_end_day", 40)
	layer.remove_child(end_button)
	action_bar.add_child(end_button)
	_place_bar_button(end_button, 0.0, 240, 440)
	_end_button = end_button
	_menu_panel = Panel.new()
	_menu_panel.anchor_left = 1.0
	_menu_panel.anchor_top = 1.0
	_menu_panel.anchor_right = 1.0
	_menu_panel.anchor_bottom = 1.0
	_menu_panel.offset_left = -344
	_menu_panel.offset_top = -184 - 4 * 76 - 24
	_menu_panel.offset_right = -24
	_menu_panel.offset_bottom = -184
	Screen.wide(_menu_panel, 1, 1, 1, 1,
		-344, -112 - 4 * 76 - 24, -24, -112)
	var menu_style := StyleBoxFlat.new()
	menu_style.bg_color = Color(Palette.DEEP_INDIGO, 0.96)
	menu_style.border_color = Palette.GOLD
	menu_style.set_border_width_all(3)
	menu_style.set_corner_radius_all(14)
	_menu_panel.add_theme_stylebox_override("panel", menu_style)
	_menu_panel.visible = false
	layer.add_child(_menu_panel)
	_tap_blockers.append(_menu_panel)
	var menu_rows: Array = [
		["Farm", func() -> void:
			if _report_open():
				return
			get_tree().change_scene_to_file("res://homestead.tscn")],
		["Creatures", func() -> void:
			if _report_open():
				return
			get_tree().change_scene_to_file("res://roster.tscn")],
		["Craft Net", func() -> void:
			if _report_open():
				return
			_message = "Crafted a net." if world.craft_net() \
				else "Needs 1 wood + 1 fiber."
			_menu_panel.visible = false
			_refresh_ui()],
		["Settings", func() -> void:
			if _report_open():
				return
			_menu_panel.visible = false
			_pause.open_from("menu", func() -> void:
				_pause.open_settings(_settings_res))],
	]
	for i in range(menu_rows.size()):
		var row: Array = menu_rows[i]
		var row_button := _button(layer, String(row[0]),
			Vector2(0, 0), row[1])
		layer.remove_child(row_button)
		_menu_panel.add_child(row_button)
		row_button.anchor_left = 0.0
		row_button.anchor_top = 0.0
		row_button.anchor_right = 1.0
		row_button.anchor_bottom = 0.0
		row_button.offset_left = 12
		row_button.offset_top = 12 + i * 76
		row_button.offset_right = -12
		row_button.offset_bottom = 12 + i * 76 + 64
		row_button.add_theme_font_size_override("font_size", 26)
		var row_icons := {"Farm": IconSet.node_icon("homestead"),
			"Fusion Lab": "icon_action_head_strike",
			"Creatures": "icon_ui_keep",
			"Craft Net": IconSet.gear_icon("net_coil"),
			"Settings": "icon_ui_settings"}
		if row_icons.has(String(row[0])):
			IconSet.on_button(row_button,
				String(row_icons[String(row[0])]), 40)
	var menu_button := _button(layer, "Menu", Vector2(456, -88),
		func() -> void:
			if _report_open():
				return
			_menu_panel.visible = not _menu_panel.visible)
	layer.remove_child(menu_button)
	action_bar.add_child(menu_button)
	_place_bar_button(menu_button, 1.0, -264, -24)
	_menu_button = menu_button
	# March destination chip (Micheal, 2026-12-25):
	# small, transparent, dropped over the place being
	# walked to. Destination icon and name, one state
	# line, move number, check and cross. No big panel.
	# Placement is pure in src/march_chip.gd and follows
	# the destination through pan, zoom, and orientation
	# in _process; _ask_march only fills the read.
	_popup = Panel.new()
	_popup.name = "MarchChip"
	_popup.size = MarchChip.SIZE
	_popup.custom_minimum_size = MarchChip.SIZE
	_popup.clip_contents = false
	_popup.set_meta("no_screen_scale", true)
	var chip_style := Palette.panel_style(MarchChip.ALPHA)
	chip_style.set_corner_radius_all(18)
	_popup.add_theme_stylebox_override("panel", chip_style)
	_popup.visible = false
	layer.add_child(_popup)
	_chip_pointer = Panel.new()
	_chip_pointer.name = "MarchChipPointer"
	_chip_pointer.size = Vector2.ONE * MarchChip.POINTER_SIZE
	_chip_pointer.pivot_offset = _chip_pointer.size * 0.5
	_chip_pointer.rotation = PI / 4.0
	_chip_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pointer_style := Palette.panel_style(MarchChip.ALPHA)
	pointer_style.set_corner_radius_all(3)
	_chip_pointer.add_theme_stylebox_override(
		"panel", pointer_style)
	_popup.add_child(_chip_pointer)
	_chip_icon = TextureRect.new()
	_chip_icon.name = "MarchChipIcon"
	_chip_icon.position = Vector2(12, 10)
	_chip_icon.size = Vector2(42, 42)
	_chip_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chip_icon.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chip_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(_chip_icon)
	_popup_label = Label.new()
	_popup_label.name = "MarchChipTitle"
	_popup_label.set_meta("no_screen_scale", true)
	_popup_label.position = Vector2(62, 8)
	_popup_label.size = Vector2(176, 36)
	_popup_label.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	_popup_label.vertical_alignment = \
		VERTICAL_ALIGNMENT_CENTER
	_popup_label.add_theme_font_size_override("font_size", 25)
	_popup_label.add_theme_color_override(
		"font_color", Palette.CREAM)
	_popup_label.add_theme_color_override(
		"font_shadow_color", Palette.TEXT_SHADOW)
	_popup_label.add_theme_constant_override(
		"shadow_offset_x", 2)
	_popup_label.add_theme_constant_override(
		"shadow_offset_y", 2)
	_popup_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(_popup_label)
	var cost_icon := TextureRect.new()
	cost_icon.name = "MarchChipCostIcon"
	cost_icon.texture = IconSet.texture("icon_ui_march", 34)
	cost_icon.position = Vector2(246, 12)
	cost_icon.size = Vector2(34, 34)
	cost_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cost_icon.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cost_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(cost_icon)
	_chip_cost = Label.new()
	_chip_cost.name = "MarchChipCost"
	_chip_cost.set_meta("no_screen_scale", true)
	_chip_cost.position = Vector2(282, 7)
	_chip_cost.size = Vector2(72, 42)
	_chip_cost.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_RIGHT
	_chip_cost.vertical_alignment = \
		VERTICAL_ALIGNMENT_CENTER
	_chip_cost.add_theme_font_size_override("font_size", 30)
	_chip_cost.add_theme_color_override(
		"font_color", Palette.BRIGHT_GOLD)
	_chip_cost.add_theme_color_override(
		"font_shadow_color", Palette.TEXT_SHADOW)
	_chip_cost.add_theme_constant_override(
		"shadow_offset_x", 2)
	_chip_cost.add_theme_constant_override(
		"shadow_offset_y", 2)
	_chip_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(_chip_cost)
	_chip_state_icon = TextureRect.new()
	_chip_state_icon.name = "MarchChipStateIcon"
	_chip_state_icon.position = Vector2(14, 60)
	_chip_state_icon.size = Vector2(32, 32)
	_chip_state_icon.expand_mode = \
		TextureRect.EXPAND_IGNORE_SIZE
	_chip_state_icon.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chip_state_icon.mouse_filter = \
		Control.MOUSE_FILTER_IGNORE
	_popup.add_child(_chip_state_icon)
	_chip_state = Label.new()
	_chip_state.name = "MarchChipState"
	_chip_state.set_meta("no_screen_scale", true)
	_chip_state.position = Vector2(52, 54)
	_chip_state.size = Vector2(184, 48)
	_chip_state.autowrap_mode = \
		TextServer.AUTOWRAP_WORD_SMART
	_chip_state.vertical_alignment = \
		VERTICAL_ALIGNMENT_CENTER
	_chip_state.add_theme_font_size_override("font_size", 20)
	_chip_state.add_theme_color_override(
		"font_color", Palette.MUTED_CREAM)
	_chip_state.add_theme_color_override(
		"font_shadow_color", Palette.TEXT_SHADOW)
	_chip_state.add_theme_constant_override(
		"shadow_offset_x", 2)
	_chip_state.add_theme_constant_override(
		"shadow_offset_y", 2)
	_chip_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.add_child(_chip_state)
	_march_button = ButtonStyle.apply(Button.new())
	_march_button.name = "MarchChipConfirm"
	_march_button.set_meta("no_screen_scale", true)
	_march_button.text = "✓"
	_march_button.tooltip_text = "March"
	_march_button.position = Vector2(242, 44)
	_march_button.size = MarchChip.BUTTON_SIZE
	_march_button.add_theme_font_size_override(
		"font_size", 32)
	_trim_chip_button(_march_button)
	_march_button.pressed.connect(_confirm_march)
	_popup.add_child(_march_button)
	_chip_cancel = ButtonStyle.apply(Button.new())
	_chip_cancel.name = "MarchChipCancel"
	_chip_cancel.set_meta("no_screen_scale", true)
	_chip_cancel.text = "✕"
	_chip_cancel.tooltip_text = "Cancel"
	_chip_cancel.position = Vector2(304, 44)
	_chip_cancel.size = MarchChip.BUTTON_SIZE
	_chip_cancel.add_theme_font_size_override(
		"font_size", 30)
	_trim_chip_button(_chip_cancel)
	_chip_cancel.pressed.connect(_cancel_march)
	_popup.add_child(_chip_cancel)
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
	report_style.bg_color = Color(Palette.DEEP_INDIGO, 0.97)
	report_style.border_color = Palette.GOLD
	report_style.set_border_width_all(3)
	report_style.set_corner_radius_all(16)
	_report_panel.add_theme_stylebox_override("panel", report_style)
	_report_panel.visible = false
	# Landscape: 480 tall centered ends above the action
	# bar, so Morning never clips under it.
	Screen.wide(_report_panel, 0.5, 0.5, 0.5, 0.5, -310, -240, 310, 240)
	layer.add_child(_report_panel)
	# Long report scrolls (TODO 3): a full roster writes
	# past the panel height and the tail clipped unseen.
	# Same fat-scrollbar scroll as the farm host;
	# Morning stays below, outside the scroll. Label
	# width is the scroll width less the reserved
	# gutter, so wrap height is the true height.
	_report_scroll = ScrollContainer.new()
	_report_scroll.anchor_right = 1.0
	_report_scroll.anchor_bottom = 1.0
	_report_scroll.offset_left = 32
	_report_scroll.offset_top = 28
	_report_scroll.offset_right = -32
	_report_scroll.offset_bottom = -140
	_report_panel.add_child(_report_scroll)
	_report_label = Label.new()
	_report_label.custom_minimum_size.x = 500.0
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.add_theme_font_size_override("font_size", 30)
	_report_label.add_theme_color_override("font_color", Palette.CREAM)
	FatScrollbar.wrap(_report_scroll, _report_label)
	_report_scroll.vertical_scroll_mode = \
		ScrollContainer.SCROLL_MODE_AUTO
	var ok_button := ButtonStyle.apply(Button.new())
	ok_button.text = "Morning"
	ok_button.anchor_left = 0.5
	ok_button.anchor_top = 1.0
	ok_button.anchor_right = 0.5
	ok_button.anchor_bottom = 1.0
	ok_button.offset_left = -130
	ok_button.offset_top = -120
	ok_button.offset_right = 130
	ok_button.offset_bottom = -44
	ok_button.add_theme_font_size_override("font_size", 32)
	ok_button.pressed.connect(func() -> void:
		_dismiss_report())
	_report_panel.add_child(ok_button)
	_tap_blockers.append(_report_panel)
	# Installed last so the banner draws over the map; every
	# hud_kit surface ignores the mouse, taps march through it.
	_hud = Hud.install(layer)
	# Dawn banner arrival (TODO 1): banner_in was built
	# and reduce-motion gated but never wired, so the
	# banner popped in at full size on both hosts.
	_hud.banner_shown.connect(func(_text: String) -> void:
		var panel = _hud.find_child("Banner", true, false)
		if panel != null:
			UiMotion.banner_in(panel))
	# The one Settings surface (TODO 1), same as title,
	# farm Menu, and battle pause. Close returns to the
	# Menu it opened from and reapplies camera, so the
	# Camera distance row moves the map live.
	var built: Dictionary = SettingsPanel.build(
		self, layer, _pause,
		func() -> void:
			_apply_camera()
			if _pause.take_origin() == "menu":
				_menu_panel.visible = true,
		func() -> void:
			get_tree().change_scene_to_file(
				"res://title.tscn"))
	_settings_panel = built["panel"]
	_settings_res = built["res"]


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
	# Each morning starts at the top, never where last
	# night's reading stopped.
	_report_scroll.scroll_vertical = 0


## The night report owns the morning (TODO 3): bar and Menu
## doors refuse behind it, so no second End Day fires under
## the report, and every dismissal (Morning, Back, outside
## tap) fires the queued dawn exactly once.
func _report_open() -> bool:
	return _report_panel != null and _report_panel.visible


func _dismiss_report() -> void:
	if not _report_open():
		return
	_report_panel.visible = false
	_fire_dawn()


const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
var _kit = null


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable) -> Button:
	if _kit == null:
		_kit = UiKit.new(Palette.kit_config())
	var button: Button = ButtonStyle.apply(_kit.button(text, {"variant": "primary"}))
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


## Chip check/cross are square tap targets. The shared
## button scheme carries tall content margins for bar
## buttons; trim only those margins so minimum size
## cannot stretch the square past the chip.
func _trim_chip_button(button: Button) -> void:
	button.custom_minimum_size = MarchChip.BUTTON_SIZE
	for state in ["normal", "hover", "pressed", "focus",
			"disabled"]:
		var box := button.get_theme_stylebox(state) \
			as StyleBoxFlat
		if box != null:
			var trimmed := box.duplicate() as StyleBoxFlat
			trimmed.content_margin_top = 0
			trimmed.content_margin_bottom = 0
			button.add_theme_stylebox_override(
				state, trimmed)
	button.size = MarchChip.BUTTON_SIZE


func _place_bar_button(button: Button, anchor: float,
		left: float, right: float) -> void:
	button.anchor_left = anchor
	button.anchor_right = anchor
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = left
	button.offset_right = right
	button.offset_top = -88
	button.offset_bottom = -16


func _end_day_pressed() -> void:
	if _report_open():
		return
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
	_rebuild()


func _apply_camera() -> void:
	_cam_target.x = clampf(_cam_target.x, -96.0, 96.0)
	_cam_target.z = clampf(_cam_target.z, -82.0, 82.0)
	_cam_zoom = clampf(_cam_zoom, 0.5, 22.0)
	_camera.position = _cam_target + _cam_offset \
		* preload("res://src/settings_live.gd") \
			.effective_zoom(_cam_zoom)
	_camera.look_at(_cam_target, Vector3.UP)
	_sync_spire_horizon()


## Horizon gate read: spire node, its explored truth,
## and whether the camera has panned east past it.
## Called on rebuild (state) and camera apply (pan).
func _sync_spire_horizon() -> void:
	if _spire_horizon == null or world == null:
		return
	var spire: Dictionary = world.node_by_id("spire")
	if spire.is_empty():
		_spire_horizon.visible = false
		return
	_spire_horizon.visible = MapStructures.horizon_shown(
		spire, world.is_explored(spire["pos"]),
		_cam_target.x >= hex_to_world(spire["pos"]).x)
	_spire_horizon.modulate = MapStructures.horizon_tint(
		world.spire_unlocked())


func _pan(relative: Vector2) -> void:
	var right := _camera.global_transform.basis.x
	right.y = 0
	right = right.normalized()
	var forward := -_camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var k := 0.012 * preload("res://src/settings_live.gd") \
		.effective_zoom(_cam_zoom) \
		* preload("res://src/settings_live.gd").sensitivity()
	_cam_target -= right * relative.x * k
	_cam_target += forward * relative.y * k
	_apply_camera()


## Bottom bar arrangement per orientation, set by hand
## because bar children ride the panel: declared wide
## rects would safe-shift each child on its own and
## slide chips behind buttons. Portrait stacks chips
## over buttons, landscape runs one row while the
## chips fit their 500px: Stone is the fourth chip
## and slid behind Fight, Cores and Catalysts worse,
## so past one row the landscape bar stacks like
## portrait and every chip reads whole. The bar and
## Menu wide rects restate with the stack, or the
## scale sweep would flatten the bar back over the
## chips and drop the Menu into it.
func _layout_bar(wide: bool, rebuild: bool = true) -> void:
	if _resource_bar == null or _menu_button == null:
		return
	if rebuild:
		_build_chips(wide)
	var stacked := wide and _chips_width > 500.0
	if wide and not stacked:
		_resource_bar.anchor_left = 0.0
		_resource_bar.anchor_right = 0.0
		_resource_bar.offset_left = 24
		_resource_bar.offset_top = 26
		_resource_bar.offset_right = 524
		_resource_bar.offset_bottom = 82
		_place_bar_button(_fight_button, 0.0, 540, 740)
		_place_bar_button(_end_button, 0.0, 756, 956)
	else:
		_resource_bar.anchor_left = 0.0
		_resource_bar.anchor_right = 1.0
		_resource_bar.offset_left = 18
		_resource_bar.offset_top = 10
		_resource_bar.offset_right = -12
		_resource_bar.offset_bottom = 66
		_place_bar_button(_fight_button, 0.0, 24, 224)
		_place_bar_button(_end_button, 0.0, 240, 440)
	_place_bar_button(_menu_button, 1.0, -264, -24)
	if wide:
		var bar_top := -176.0 if stacked else -104.0
		var menu_bottom := -184.0 if stacked else -112.0
		Screen.wide(_action_bar, 0, 1, 1, 1,
			0, bar_top, 0, 0)
		_action_bar.offset_top = bar_top
		Screen.wide(_menu_panel, 1, 1, 1, 1,
			-344, menu_bottom - 4 * 76 - 24,
			-24, menu_bottom)
		_menu_panel.offset_top = menu_bottom - 4 * 76 - 24
		_menu_panel.offset_bottom = menu_bottom


## Pure: objective beacon bob and spin. Fast readable
## juice, never a strobe: period about two seconds.
## Reduce motion (or a junk clock) settles it to rest,
## same as the cache beacons.
static func beacon_pose(time: float,
		reduce: bool = false) -> Dictionary:
	if reduce or not is_finite(time):
		return {"y": 2.05, "rot": 0.0}
	return {"y": 2.05 + 0.16 * sin(time * 3.1),
		"rot": time * 1.4}


## Pure: march preview dots along a paid path, spaced
## evenly, start excluded, destination included. The
## dot pool is finite, so a long march widens its
## spacing to fit the cap instead of stopping short
## of the destination it promises.
static func path_preview_points(points: Array,
		spacing: float = 0.45,
		max_dots: int = 48) -> Array:
	var out: Array = []
	if points.size() < 2 or spacing <= 0.0 \
			or max_dots <= 0:
		return out
	if max_dots == 1:
		return [points[points.size() - 1]]
	var total := 0.0
	for i in range(1, points.size()):
		total += (points[i - 1] as Vector3) \
			.distance_to(points[i])
	spacing = maxf(spacing,
		total / float(max_dots - 1))
	var carry := spacing
	for i in range(1, points.size()):
		var a: Vector3 = points[i - 1]
		var b: Vector3 = points[i]
		var seg := a.distance_to(b)
		var at := carry
		while at < seg:
			out.append(a.lerp(b, at / seg))
			at += spacing
		carry = at - seg
	out.append(points[points.size() - 1])
	return out


## Pure: compass arrow angle on screen. Camera right
## and forward are ground-plane axes; angle zero points
## right, matching the arrow glyph at rest.
static func arrow_angle(right: Vector3, forward: Vector3,
		to_target: Vector3) -> float:
	var flat := Vector3(to_target.x, 0, to_target.z)
	if flat.length() < 0.001:
		return 0.0
	flat = flat.normalized()
	return atan2(-flat.dot(forward), flat.dot(right))


func _update_objective_arrow() -> void:
	if _objective_arrow == null or _camera == null:
		return
	var gs = get_node_or_null("/root/GameState")
	if gs == null or gs.expedition != world:
		_objective_arrow.visible = false
		_objective_dist.visible = false
		return
	if _pulse - _objective_cache_at > 1.0:
		_objective_cache = gs.objective_target()
		_objective_cache_at = _pulse
	var target: Dictionary = world.node_by_id(_objective_cache)
	if target.is_empty() or target["pos"] == world.warband_pos:
		_objective_arrow.visible = false
		_objective_dist.visible = false
		return
	var at: Vector3 = hex_to_world(target["pos"])
	var screen := _camera.unproject_position(at)
	var view := get_viewport().get_visible_rect().size
	var on_screen := not _camera.is_position_behind(at) \
		and screen.x > 60.0 and screen.x < view.x - 60.0 \
		and screen.y > 120.0 and screen.y < view.y - 220.0
	if on_screen:
		_objective_arrow.visible = false
		_objective_dist.visible = false
		return
	var right := _camera.global_transform.basis.x
	right.y = 0
	var forward := -_camera.global_transform.basis.z
	forward.y = 0
	# The arrow glyph renders pointing up in this
	# font, not right, so the compass rotation pays
	# a quarter turn or it points a quarter turn off
	# the objective it promises.
	_objective_arrow.rotation = arrow_angle(
		right.normalized(), forward.normalized(),
		at - hex_to_world(world.warband_pos)) + PI / 2.0
	var dist := Expedition._hex_distance(
		world.warband_pos, target["pos"])
	_objective_dist.text = "%d hex" % dist
	_objective_arrow.visible = true
	_objective_dist.visible = true


func _process(delta: float) -> void:
	_pulse += delta
	# Reduce motion settles every marker pulse below:
	# objective ring/beacon/beam, cache beacons, path
	# dots, and the Fight button pop. Map ambient
	# (idle warband glance, fog drift) settles like
	# farm ambient; patrols are guard truth and stay.
	var reduce := SettingsLive.reduce_motion()
	var view := get_viewport().get_visible_rect().size
	var wide := 1 if view.x > view.y else 0
	if wide != _bar_wide:
		_bar_wide = wide
		_layout_bar(wide == 1)
	_place_march_chip()
	if _objective_ring != null and is_instance_valid(_objective_ring):
		var breathe := 1.0 if reduce else 1.0 + 0.07 * sin(_pulse * 3.0)
		_objective_ring.scale = Vector3(breathe, breathe, 1.0)
	if _objective_beacon != null and is_instance_valid(_objective_beacon):
		var pose := beacon_pose(_pulse, reduce)
		_objective_beacon.position.y = float(_objective_beacon.get_meta("base_y", 0.0)) + float(pose["y"]) - 2.05
		_objective_beacon.rotation.y = float(pose["rot"])
	if _objective_beam != null and is_instance_valid(_objective_beam):
		var beam_mat := _objective_beam.material_override as StandardMaterial3D
		if beam_mat != null:
			beam_mat.albedo_color.a = 0.16 if reduce else 0.16 + 0.07 * sin(_pulse * 2.4)
	# Cache beacons bob, spin, and pulse above the
	# treeline; reduce motion settles them to rest.
	# Pose math is pure in src/cache_beacon.gd.
	for beacon in _cache_beacons:
		var root_node: Node3D = beacon["root"]
		if not is_instance_valid(root_node):
			continue
		var pose := CacheBeacon.pose(_pulse,
			float(beacon["phase"]), reduce)
		var bob := float(pose["y"])
		for part_name in ["CacheGem", "CacheHalo",
				"CacheIcon"]:
			var part: Node3D = root_node.get_node_or_null(
				part_name)
			if part != null:
				part.position.y = CacheBeacon.BEACON_Y + bob
		var gem: Node3D = root_node.get_node_or_null(
			"CacheGem")
		if gem != null:
			gem.rotation.y = float(pose["rot"])
		var halo: Node3D = root_node.get_node_or_null(
			"CacheHalo")
		if halo != null:
			var pulse := float(pose["pulse"])
			halo.scale = Vector3.ONE * pulse
			halo.rotation.y = float(pose["rot"]) * 0.6
		for i in range(4):
			var pip: Node3D = root_node.get_node_or_null(
				"CacheSparkle%d" % i)
			if pip != null:
				var angle := float(pose["sparkle"]) \
					+ float(i) * TAU / 4.0
				pip.position = Vector3(
					cos(angle) * 0.40,
					CacheBeacon.BEACON_Y + bob
						+ sin(angle * 2.0) * 0.08,
					sin(angle) * 0.40)
				pip.rotation.y = float(pose["rot"])
	for i in range(_path_dots.size()):
		var dot: MeshInstance3D = _path_dots[i]
		if dot.visible:
			var wave := 1.0 if reduce else 0.75 + 0.45 * maxf(0.0, sin(_pulse * 5.0 - float(i) * 0.55))
			dot.scale = Vector3.ONE * wave
	if _fight_button != null:
		if _fight_ready:
			var pop := 1.0 if reduce else 1.0 + 0.035 * sin(_pulse * 4.2)
			_fight_button.pivot_offset = _fight_button.size * 0.5
			_fight_button.scale = Vector2(pop, pop)
			_fight_button.modulate = Color(1.12, 1.08, 0.92)
		else:
			_fight_button.scale = Vector2.ONE
			_fight_button.modulate = Color.WHITE
	_update_objective_arrow()
	if _marching:
		if not _warband_bodies.is_empty() \
				and is_instance_valid(_warband_bodies[0]):
			_warband_bodies[0].set_walk_speed(1.0)
		_march_s += delta * 1.9
		if _march_s >= _march_total:
			_march_s = _march_total
			_marching = false
		_place_warband()
	elif not _warband_bodies.is_empty():
		if is_instance_valid(_warband_bodies[0]):
			_warband_bodies[0].set_walk_speed(0.0)
		# At rest the file is alive, not frozen: the lead
		# watches a narrow arc, followers glance wider and
		# shift their weight. Visual only; the hex, the
		# tap, and Fight never read these offsets.
		_place_warband()
		for i in range(_warband_bodies.size()):
			var body: Node3D = _warband_bodies[i]
			if not is_instance_valid(body):
				continue
			var idle := warband_idle_pose(i, _pulse, reduce)
			body.position += idle["offset"]
			body.rotation.y += float(idle["heading"])
	for bubble in _warband_bubbles:
		if is_instance_valid(bubble):
			TalkBubble.tick(bubble, _pulse, reduce)
	if not _marching and _pulse >= _next_chatter:
		var who := Chatter.pick(_warband_bubbles.size(),
			_last_speaker, _chat_rng)
		if who >= 0 and is_instance_valid(_warband_bubbles[who]):
			_last_speaker = who
			TalkBubble.show_content(_warband_bubbles[who],
				TalkBubble.roll_content(_chat_rng), _pulse,
				reduce)
		_next_chatter = _pulse + Chatter.gap(_chat_rng)
	for puff in _fog_puffs:
		var puff_node: MeshInstance3D = puff["node"]
		if puff_node.visible:
			puff_node.position = puff["base"] + fog_drift(
				_pulse, float(puff["phase"]), reduce)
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
	# Presence reads spec defenders for a named node,
	# like the fight fields: an emptied record still
	# has its foe standing there, a record naming
	# other bloodlines does not change who paces.
	var foes: Array = Expedition.spec_bloodlines(
		String(node.get("id", "")))
	if foes.is_empty():
		foes = node.get("bloodlines", [])
	if foes.is_empty():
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
static func warband_idle_pose(index: int, time: float,
		reduce: bool = false) -> Dictionary:
	if reduce or not is_finite(time):
		return {"heading": 0.0, "offset": Vector3.ZERO}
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


## Pure: a fog puff's drift from its base. Ambient,
## like farm crop sway: Reduce motion parks it on its
## hex, junk time rests. The fog itself never thins;
## only the wandering stops.
static func fog_drift(time: float, phase: float,
		reduce: bool = false) -> Vector3:
	if reduce or not is_finite(time) \
			or not is_finite(phase):
		return Vector3.ZERO
	return Vector3(
		sin(time * 0.22 + phase) * 0.45,
		sin(time * 0.5 + phase) * 0.05,
		cos(time * 0.17 + phase) * 0.30)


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


## Who is actually marching: the core marching_squad truth,
## squad assignment, awake, capped. Workers and the knocked
## out stay off the map, same gate Fight uses; with nobody
## marching the file is empty, never roster[0] dressed as
## marching while Fight says nobody is marching.
func _marching_roster() -> Array:
	return world.marching_squad()


func _sync_warband() -> void:
	var roster := _marching_roster()
	var signature := "you;"
	for creature in roster:
		signature += "%s;" % String(creature.get("id", ""))
	if signature != _warband_signature:
		_warband_signature = signature
		for body in _warband_bodies:
			body.queue_free()
		_warband_bodies = []
		_warband_bubbles = []
		_last_speaker = -1
		# You lead the file, net coiled on the arm;
		# your creatures march behind you.
		var avatar := PlayerAvatar.build("map")
		avatar.get_node("Nameplate").pixel_size = 0.0026
		_warband_layer.add_child(avatar)
		_warband_bodies.append(avatar)
		_warband_bubbles.append(TalkBubble.build(avatar, 2.35))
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
		_march_points = [hex_to_world(world.warband_pos) + Vector3(0, ground_y(world.warband_pos) + 0.03, 0)]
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
		if i == 0:
			# You stand front-right of the file, never
			# hidden inside the structure on your hex.
			body.position += Vector3(0.30, 0, 0.30)
		var dir: Vector3 = sample[1]
		body.rotation.y = -atan2(dir.z, dir.x)


## Mouse only: touch arrives emulated as mouse.
func _unhandled_input(event: InputEvent) -> void:
	if _settings_panel != null and _settings_panel.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() >= 2:
			_dragging = false
			_drag_dist = 999.0
			var pts: Array = _touches.values()
			_pinch_dist = (pts[0] as Vector2).distance_to(
				pts[1])
		else:
			_pinch_dist = 0.0
		return
	if event is InputEventScreenDrag:
		if _touches.has(event.index):
			_touches[event.index] = event.position
		if _touches.size() >= 2 and _pinch_dist > 0.0:
			var pts: Array = _touches.values()
			var dist: float = (pts[0] as Vector2) \
				.distance_to(pts[1])
			if dist > 0.0:
				_cam_zoom /= preload(
					"res://src/settings_live.gd") \
					.pinch_factor(dist / _pinch_dist)
				_pinch_dist = dist
				_apply_camera()
		return
	if event is InputEventMagnifyGesture:
		_drag_dist = 999.0
		_cam_zoom /= preload("res://src/settings_live.gd") \
			.pinch_factor(event.factor)
		_apply_camera()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN]:
			_cam_zoom /= preload(
				"res://src/settings_live.gd").wheel_factor(
				event.button_index == MOUSE_BUTTON_WHEEL_UP)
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
		if _touches.size() >= 2:
			return
		_drag_dist += event.relative.length()
		_pan(event.relative)
		return
	else:
		return
	if pressed:
		_dragging = _touches.size() < 2
		_press_at = at
		if _dragging:
			_drag_dist = 0.0
	elif released:
		var was_drag := not _dragging or _drag_dist > 48.0
		_dragging = false
		if was_drag or _tap_blocked(at):
			return
		# Pop-ups leave on any outside tap; the next
		# tap is a fresh order (Micheal, 2026-12-25).
		if _menu_panel.visible:
			_menu_panel.visible = false
			return
		if _chip_wanted:
			_cancel_march()
			return
		if _report_open():
			_dismiss_report()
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
	var explored: bool = world.is_explored(cell)
	var node: Dictionary = world.node_at(cell) \
		if explored else {}
	var cache := Expedition.cache_at(cell) \
		if explored else ""
	var cache_key := "%d,%d" % [cell.x, cell.y]
	var objective := false
	if explored and not node.is_empty():
		var gs = get_node_or_null("/root/GameState")
		if gs != null and gs.expedition == world:
			objective = gs.objective_target() == \
				String(node.get("id", ""))
	_chip_spec = MarchChip.spec({
		"node": node,
		"cache": cache,
		"cache_taken": world.caches_taken.has(cache_key),
		"terrain": Expedition.terrain_kind(cell),
		"explored": explored,
		"objective": objective,
		"here": cell == world.warband_pos,
		"cost": world.path_cost(cell),
		"move_left": world.move_left,
		"preview": world.node_preview(cell)
			if explored else "",
		"spire_unlocked": world.spire_unlocked(),
	})
	_popup_label.text = String(_chip_spec["title"])
	_chip_state.text = String(_chip_spec["state"])
	# Long factual states (daily pay, guard watch) shrink
	# to fit the pinned strip instead of clipping a line.
	var state_len := _chip_state.text.length()
	_chip_state.add_theme_font_size_override("font_size",
		20 if state_len <= 24 else 17 if state_len <= 34 else 15)
	_chip_cost.text = String(_chip_spec["cost_text"])
	_chip_icon.texture = IconSet.texture(
		String(_chip_spec["icon"]), 42)
	_chip_state_icon.visible = String(_chip_spec["state"]) != ""
	_chip_state_icon.texture = IconSet.texture(
		String(_chip_spec["state_icon"]), 32)
	_march_button.disabled = \
		not bool(_chip_spec["can_confirm"])
	_chip_wanted = true
	_place_march_chip()
	_sync_marker()


## Anchor the chip over its destination hex. Called on
## ask and every frame while wanted, so pan, pinch zoom,
## and orientation flips carry it with the place. Edge
## clamp and pointer slide are pure in march_chip.gd.
func _place_march_chip() -> void:
	if _popup == null or _camera == null \
			or not _chip_wanted or _pending_cell.x < 0:
		return
	var at: Vector3 = hex_to_world(_pending_cell) \
		+ Vector3(0, ground_y(_pending_cell) + 0.55, 0)
	if _camera.is_position_behind(at):
		_popup.visible = false
		return
	var anchor := _camera.unproject_position(at)
	var view := get_viewport().get_visible_rect().size
	# Safe band between title/objective words and the
	# bottom action bar: edge destinations clamp there,
	# pointer still slides toward the hex.
	var wide := view.x > view.y
	var safe_top := 164.0 if wide else 172.0
	var safe_bottom := 104.0 if wide else 176.0
	var safe := Rect2(
		Vector2(MarchChip.EDGE_MARGIN, safe_top),
		Vector2(view.x - MarchChip.EDGE_MARGIN * 2.0,
			view.y - safe_top - safe_bottom))
	var placed := MarchChip.place(anchor, view,
		MarchChip.SIZE, safe)
	_popup.position = placed["position"]
	_popup.size = MarchChip.SIZE
	var pointer_x := float(placed["pointer_x"])
	_chip_pointer.position = Vector2(
		pointer_x - MarchChip.POINTER_SIZE * 0.5,
		-MarchChip.POINTER_SIZE * 0.5
		if bool(placed["below"])
		else MarchChip.SIZE.y
			- MarchChip.POINTER_SIZE * 0.5)
	_popup.visible = true


func _cancel_march() -> void:
	_pending_cell = Vector2i(-1, -1)
	_chip_wanted = false
	if _popup != null:
		_popup.visible = false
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
	_chip_wanted = false
	_popup.visible = false
	var result: Dictionary = world.move_to(cell)
	if bool(result["ok"]):
		_buzz_march()
		var node: Dictionary = world.node_at(cell)
		_message = MarchChip.arrival_message(
			String(node["name"]) if not node.is_empty()
			else "Open ground.",
			result.get("found_all", []))
		_rebuild()
		# Walk the road that was paid for, hex by hex. The map
		# already shows the destination; the squad earns it.
		_march_points = []
		for step in result.get("path", []):
			_march_points.append(hex_to_world(step) + Vector3(0, ground_y(step) + 0.03, 0))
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
	if _report_open():
		return
	if _marching:
		_message = "The warband is still marching."
		_refresh_ui()
		return
	var node: Dictionary = world.node_at(world.warband_pos)
	var gate: Dictionary = world.can_fight(node)
	if not bool(gate["ok"]):
		_message = "Nobody is marching. Recall workers " \
			+ "on the Farm first." \
			if String(gate["reason"]) == "nobody is marching" \
			else gate["reason"] + "."
		_refresh_ui()
		return
	var gs = get_node_or_null("/root/GameState")
	if gs == null or gs.expedition != world:
		_message = "No empire state to fight from."
		_refresh_ui()
		return
	var levels := Battle.generate_levels(
		gs.expedition.day * 100003 + node["id"].hash())
	if node["kind"] == "stronghold" and node["id"] == "stronghold_wall":
		levels = {Vector2i(20, 7): 2, Vector2i(20, 13): 2, Vector2i(21, 10): 3, Vector2i(19, 10): 1}
	gs.pending_battle = {
		"node_id": node["id"],
		"units": world.battle_roster(node),
		"levels": levels,
	}
	get_tree().change_scene_to_file("res://main.tscn")


## Odd-r pointy-top hex, same gapless tiling as battle.
static func hex_to_world(pos: Vector2i, level: int = 0) -> Vector3:
	return Vector3(
		(float(pos.x) + 0.5 * float(pos.y & 1)) * 0.97 - 97.0,
		0.30 * float(level),
		float(pos.y) * 0.84 - 84.0)


## 40,000 hexes render as instanced meshes: one draw
## for tiles, one for fog caps, one for decor cones.
## Colors carry terrain and fog state; explored ground
## pops, unexplored dims under mist. Built once; a
## march repaints instance colors, never geometry.
func _instanced(mesh: Mesh, mat: Material,
		transforms: Array, colors: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(node)
	return node


static func terrain_color(pos: Vector2i) -> Color:
	return MapTerrain.color_of(pos)


## Explored ground height at a hex, fog-flat zero
## anywhere unexplored so height never leaks.
func ground_y(pos: Vector2i) -> float:
	return MapTerrain.height_of(pos) \
		if world.is_explored(pos) else 0.0


## Road direction at a hex from neighbor kinds, so
## ruts run along the road. East-west wins ties; the
## stronghold branch reads north-south on its own.
static func road_dir(pos: Vector2i) -> Vector2:
	var east := Expedition.terrain_kind(
		pos + Vector2i(1, 0)) == "road"
	var west := Expedition.terrain_kind(
		pos + Vector2i(-1, 0)) == "road"
	var north := Expedition.terrain_kind(
		pos + Vector2i(0, -1)) == "road"
	var south := Expedition.terrain_kind(
		pos + Vector2i(0, 1)) == "road"
	if (north or south) and not (east or west):
		return Vector2(0, 1)
	return Vector2(1, 0)


func _decor_mesh(family: String) -> Mesh:
	match family:
		"pine":
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.0
			mesh.bottom_radius = 0.30
			mesh.height = 1.0
			mesh.radial_segments = 7
			return mesh
		"round":
			var mesh := SphereMesh.new()
			mesh.radius = 0.5
			mesh.height = 1.0
			mesh.radial_segments = 10
			mesh.rings = 5
			return mesh
		"trunk":
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.045
			mesh.bottom_radius = 0.06
			mesh.height = 0.36
			mesh.radial_segments = 6
			return mesh
		"rock", "stone", "bloom":
			var mesh := SphereMesh.new()
			mesh.radius = 0.5
			mesh.height = 1.0
			mesh.radial_segments = 7
			mesh.rings = 4
			return mesh
		"tuft":
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.02
			mesh.bottom_radius = 0.13
			mesh.height = 0.19
			mesh.radial_segments = 6
			return mesh
		"reed":
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.008
			mesh.bottom_radius = 0.035
			mesh.height = 0.52
			mesh.radial_segments = 5
			return mesh
		"pool":
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.34
			mesh.bottom_radius = 0.34
			mesh.height = 0.035
			mesh.radial_segments = 12
			return mesh
		"rut":
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.92, 0.025, 0.055)
			return mesh
	return BoxMesh.new()



## Living decor material per family: canopy, tuft, and
## reed sway in one wind; pool water shimmers; rock,
## trunk, rut, and stone stay still. Instance color
## carries tint through COLOR in both shaders.
static func decor_shader_code(family: String) -> String:
	if family in ["pine", "round", "tuft", "reed"]:
		return """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float sway = sin(TIME * 1.7 + world.x * 0.35
		+ world.z * 0.27) * 0.035 * lift;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.6;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
}
"""
	if family == "pool":
		return """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
void fragment() {
	float shimmer = 0.5 + 0.5 * sin(TIME * 2.2
		+ UV.x * 12.0 + UV.y * 9.0);
	ALBEDO = COLOR.rgb * (0.92 + 0.16 * shimmer);
	EMISSION = COLOR.rgb * 0.10 * shimmer;
	ROUGHNESS = 0.25;
}
"""
	return ""


static func decor_material(family: String,
		plain: Material) -> Material:
	var code := decor_shader_code(family)
	if code == "":
		return plain
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

func _build_static() -> void:
	var tile_transforms: Array = []
	var tile_colors: Array = []
	var fog_transforms: Array = []
	var fog_colors: Array = []
	for family in MapTerrain.DECOR_MESHES:
		_decor_transforms[family] = []
		_decor_colors[family] = []
		_decor_hex[family] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	for y in range(Expedition.MAP_H):
		for x in range(Expedition.MAP_W):
			var pos := Vector2i(x, y)
			var center := hex_to_world(pos)
			_tile_centers.append(center)
			_tile_colors.append(MapTerrain.color_of(pos))
			# Born fogged: flat uniform ground, cap on.
			# _paint_tiles raises and dresses only
			# explored hexes; decor instances are built
			# there, never for fog country.
			tile_transforms.append(Transform3D(
				Basis.IDENTITY,
				center + Vector3(0, -0.15, 0)))
			tile_colors.append(MapTerrain.fog_color())
			fog_transforms.append(Transform3D(
				Basis.IDENTITY,
				center + Vector3(0, 0.10, 0)))
			fog_colors.append(
				Color(Palette.FOG_INDIGO, 0.30))
	var tile_mesh := CylinderMesh.new()
	tile_mesh.top_radius = 0.56
	tile_mesh.bottom_radius = 0.58
	tile_mesh.height = 0.30
	tile_mesh.radial_segments = 6
	var tile_mat := StandardMaterial3D.new()
	tile_mat.vertex_color_use_as_albedo = true
	tile_mat.roughness = 0.95
	_tile_mm = _instanced(tile_mesh, tile_mat,
		tile_transforms, tile_colors).multimesh
	var fog_mesh := CylinderMesh.new()
	fog_mesh.top_radius = 0.58
	fog_mesh.bottom_radius = 0.58
	fog_mesh.height = 0.10
	fog_mesh.radial_segments = 6
	var fog_mat := StandardMaterial3D.new()
	fog_mat.vertex_color_use_as_albedo = true
	fog_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fog_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fog_mm = _instanced(fog_mesh, fog_mat,
		fog_transforms, fog_colors).multimesh
	var decor_mat := StandardMaterial3D.new()
	decor_mat.vertex_color_use_as_albedo = true
	decor_mat.roughness = 0.92
	for family in MapTerrain.DECOR_MESHES:
		var node := _instanced(_decor_mesh(family),
			decor_material(family, decor_mat), [], [])
		node.name = "Decor_" + family
		_decor_mm[family] = node.multimesh
	# Drifting mist puffs, unexplored ground only: the
	# paint step hides any puff whose hex is explored.
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.5
	puff_mesh.height = 1.0
	puff_mesh.radial_segments = 12
	puff_mesh.rings = 6
	var puff_mat := StandardMaterial3D.new()
	puff_mat.albedo_color = Color(Palette.DAWN_VIOLET.lightened(0.30), 0.10)
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(0):
		var cell := Vector2i(rng.randi_range(0, Expedition.MAP_W - 1),
			rng.randi_range(0, Expedition.MAP_H - 1))
		var puff := MeshInstance3D.new()
		puff.mesh = puff_mesh
		puff.material_override = puff_mat
		puff.scale = Vector3(3.2, 0.6, 2.4)
		puff.position = hex_to_world(cell) + Vector3(0, 0.5, 0)
		_world.add_child(puff)
		_fog_puffs.append({"node": puff, "cell": cell,
			"base": puff.position, "phase": rng.randf() * TAU})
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
	# March preview dots, pooled once, waved in process.
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.09
	dot_mesh.height = 0.18
	dot_mesh.radial_segments = 10
	dot_mesh.rings = 5
	var dot_mat := StandardMaterial3D.new()
	dot_mat.albedo_color = Palette.BRIGHT_GOLD
	dot_mat.emission_enabled = true
	dot_mat.emission = Color(1.0, 0.75, 0.20)
	dot_mat.emission_energy_multiplier = 0.8
	dot_mat.no_depth_test = true
	for i in range(48):
		var dot := MeshInstance3D.new()
		dot.mesh = dot_mesh
		dot.material_override = dot_mat
		dot.visible = false
		dot.name = "PathDot_%d" % i
		add_child(dot)
		_path_dots.append(dot)


## Fog paint, diffed: hexes explored since last paint
## rise to terrain height, wear true color, shed the
## fog cap, and grow their decor. Everything else was
## born fogged and stays flat uniform mist ground.
func _paint_tiles() -> void:
	if _tile_mm == null:
		return
	var fresh := {}
	for key in world.explored:
		var parts := String(key).split(",")
		if parts.size() != 2:
			continue
		var cell_pos := Vector2i(int(parts[0]), int(parts[1]))
		if not world.in_bounds(cell_pos):
			continue
		var index := cell_pos.y * Expedition.MAP_W \
			+ cell_pos.x
		if not _painted_explored.has(index):
			fresh[index] = Vector2i(int(parts[0]),
				int(parts[1]))
	if fresh.is_empty():
		return
	var node_hexes := {}
	for node in world.nodes:
		node_hexes[node["pos"]] = true
	var touched := {}
	for index in fresh:
		var pos: Vector2i = fresh[index]
		var center := _tile_centers[index]
		var ground := MapTerrain.height_of(pos)
		_tile_mm.set_instance_color(index,
			_tile_colors[index])
		_tile_mm.set_instance_transform(index,
			Transform3D(Basis.IDENTITY,
				center + Vector3(0, ground - 0.15, 0)))
		_fog_mm.set_instance_transform(index,
			Transform3D(Basis.IDENTITY.scaled(
				Vector3.ZERO), center))
		_painted_explored[index] = true
		for piece in MapTerrain.decor_for(pos,
				node_hexes.has(pos), road_dir(pos)):
			var family := String(piece["mesh"])
			var offset: Vector3 = piece["offset"]
			var at := center + Vector3(offset.x,
				ground + offset.y, offset.z)
			var basis := Basis(Vector3.UP,
				float(piece["rot_y"])).scaled(
				piece["scale"])
			_decor_transforms[family].append(
				Transform3D(basis, at))
			_decor_colors[family].append(piece["color"])
			_decor_hex[family].append(index)
			touched[family] = true
	for family in touched:
		var mm: MultiMesh = _decor_mm[family]
		var transforms: Array = _decor_transforms[family]
		var colors: Array = _decor_colors[family]
		mm.instance_count = transforms.size()
		for i in range(transforms.size()):
			mm.set_instance_transform(i, transforms[i])
			mm.set_instance_color(i, colors[i])
	for puff in _fog_puffs:
		(puff["node"] as MeshInstance3D).visible = \
			not world.is_explored(puff["cell"])


## State changed: repaint fog, rebuild structures and
## defenders, refresh words. Taps never call this.
func _clock_fraction() -> float:
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.homestead != null:
		return gs.homestead.clock.fraction()
	return 0.35


func _rebuild() -> void:
	world.heal_node_identity()
	if _weather != null:
		_weather.set_center(hex_to_world(world.warband_pos)
			+ Vector3(0, 0.9, 0))
		_weather.set_fraction(_clock_fraction(), world.day)
	_paint_tiles()
	_defenders = []
	_cache_beacons = []
	_objective_beacon = null
	_objective_beam = null
	for child in _dynamic.get_children():
		_dynamic.remove_child(child)
		child.queue_free()
	var objective_id := String(
		_objective_input()["objective_id"])
	_objective_ring = null
	for node in world.nodes:
		var pos: Vector2i = node["pos"]
		# Fog law: structures only where explored, or
		# claimed and so known. Nothing unexplored
		# shows a silhouette through mist. Table and
		# predicate in src/map_structures.gd.
		if not MapStructures.structure_shown(node,
				world.is_explored(pos)):
			continue
		# Structure stands back-left on its hex so the
		# warband front-right never buries the landmark.
		var base: Vector3 = hex_to_world(pos) \
			+ Vector3(-0.10, ground_y(pos), -0.16)
		var claimed := bool(node["claimed"])
		var raided := bool(node["raided"])
		MapStructures.build(_dynamic, String(node["kind"]),
			base, claimed, raided, world.spire_unlocked())
		# The first defender paces its guard post in front of
		# the building: the lead wild a den fight fields, the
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
				var lead: Array = Expedition \
					.spec_bloodlines(String(node["id"]))
				preview = {"id": "preview_%s" % node["id"],
					"name": node["name"],
					"dominant": lead[0] if not lead.is_empty()
						else node["bloodlines"][0],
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
		label.position = base + Vector3(0, MapStructures.label_height(String(node["kind"]), claimed, raided), 0)
		label.font_size = 48
		label.pixel_size = 0.0042
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = 10
		label.modulate = Color(1.0, 0.85, 0.35) if String(node["id"]) == objective_id else Color.WHITE
		label.outline_size = 10
		_dynamic.add_child(label)
		# State words under the name: empty den, sealed
		# Spire. Same fog gate as the structure above.
		var state := MapStructures.state_line(node,
			world.spire_unlocked())
		if state != "":
			var state_label := Label3D.new()
			state_label.name = "NodeState_%s" % node["id"]
			state_label.text = state
			state_label.position = base + Vector3(0,
				MapStructures.label_height(
					String(node["kind"]), claimed, raided)
					- 0.30, 0)
			state_label.font_size = 34
			state_label.pixel_size = 0.0042
			state_label.billboard = \
				BaseMaterial3D.BILLBOARD_ENABLED
			state_label.no_depth_test = true
			state_label.render_priority = 10
			state_label.modulate = Color(0.92, 0.78, 0.72)
			state_label.outline_size = 8
			_dynamic.add_child(state_label)
		# Painted node face over the name: explored nodes
		# only, the loop gate above is the fog law.
		var node_icon := Sprite3D.new()
		node_icon.name = "NodeIcon_%s" % node["id"]
		node_icon.texture = IconSet.texture(
			IconSet.node_icon(String(node["kind"])), 128)
		node_icon.position = base + Vector3(0, MapStructures.label_height(String(node["kind"]), claimed, raided) + 0.63, 0)
		node_icon.pixel_size = 0.0042
		node_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		node_icon.no_depth_test = true
		node_icon.render_priority = 10
		node_icon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		if state != "":
			node_icon.modulate = Color(0.55, 0.55, 0.62)
		_dynamic.add_child(node_icon)
	# HoMM goodies: explored caches wear a beacon
	# above the trees until taken (Micheal: hard to
	# see in trees). Fog gate is cache_shown: explored
	# and untaken only, nothing leaks through mist.
	for cell_key in world.explored:
		var parts := String(cell_key).split(",")
		if parts.size() != 2:
			continue
		var cell := Vector2i(int(parts[0]), int(parts[1]))
		if not world.in_bounds(cell):
			continue
		var cache := Expedition.cache_at(cell)
		if cache != "" and MapStructures.cache_shown(
				world.is_explored(cell),
				world.caches_taken.has(
					"%d,%d" % [cell.x, cell.y])):
			var base := hex_to_world(cell) + Vector3(0,
				ground_y(cell), 0)
			MapStructures.build(_dynamic, "cache", base)
			var beacon_root := CacheBeacon.build(
				_dynamic, cache, base, cell)
			_cache_beacons.append({
				"root": beacon_root,
				"phase": float(absi(cell.x * 31
					+ cell.y * 17) % 628) / 100.0})
	if objective_id != "":
		var target: Dictionary = world.node_by_id(objective_id)
		# Guide shows through fog, ground does not: ring,
		# beam, beacon, name, and distance repeat the
		# objective words and compass. Structure,
		# defenders, terrain, and caches stay hidden
		# until explored, per the fog gate above.
		if not target.is_empty():
			_objective_ring = MeshInstance3D.new()
			var ring_mesh := TorusMesh.new()
			ring_mesh.inner_radius = 0.58
			ring_mesh.outer_radius = 0.72
			_objective_ring.mesh = ring_mesh
			_objective_ring.position = hex_to_world(target["pos"]) + Vector3(0, ground_y(target["pos"]) + 0.12, 0)
			var ring_mat := StandardMaterial3D.new()
			ring_mat.albedo_color = Color(1.0, 0.82, 0.25)
			ring_mat.emission_enabled = true
			ring_mat.emission = Color(1.0, 0.75, 0.20)
			ring_mat.emission_energy_multiplier = 0.7
			ring_mat.no_depth_test = true
			_objective_ring.material_override = ring_mat
			_objective_ring.name = "ObjectiveRing"
			_dynamic.add_child(_objective_ring)
			_objective_beam = MeshInstance3D.new()
			var beam_mesh := CylinderMesh.new()
			beam_mesh.top_radius = 0.16
			beam_mesh.bottom_radius = 0.34
			beam_mesh.height = 2.0
			beam_mesh.radial_segments = 12
			_objective_beam.mesh = beam_mesh
			_objective_beam.position = hex_to_world(target["pos"]) + Vector3(0, ground_y(target["pos"]) + 1.0, 0)
			var beam_mat := StandardMaterial3D.new()
			beam_mat.albedo_color = Color(1.0, 0.82, 0.30, 0.18)
			beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			beam_mat.no_depth_test = true
			_objective_beam.material_override = beam_mat
			_objective_beam.name = "ObjectiveBeam"
			_dynamic.add_child(_objective_beam)
			_objective_beacon = MeshInstance3D.new()
			var beacon_mesh := CylinderMesh.new()
			beacon_mesh.top_radius = 0.30
			beacon_mesh.bottom_radius = 0.0
			beacon_mesh.height = 0.55
			beacon_mesh.radial_segments = 4
			_objective_beacon.mesh = beacon_mesh
			_objective_beacon.position = hex_to_world(target["pos"]) + Vector3(0, ground_y(target["pos"]) + 2.05, 0)
			var beacon_mat := StandardMaterial3D.new()
			beacon_mat.albedo_color = Palette.BRIGHT_GOLD
			beacon_mat.emission_enabled = true
			beacon_mat.emission = Color(1.0, 0.75, 0.20)
			beacon_mat.emission_energy_multiplier = 0.9
			beacon_mat.no_depth_test = true
			_objective_beacon.material_override = beacon_mat
			_objective_beacon.name = "ObjectiveBeacon"
			_objective_beacon.set_meta("base_y", _objective_beacon.position.y)
			_dynamic.add_child(_objective_beacon)
			if not world.is_explored(target["pos"]):
				var guide := Label3D.new()
				guide.name = "ObjectiveGuideLabel"
				var guide_dist := Expedition._hex_distance(
					world.warband_pos, target["pos"])
				guide.text = "%s\n%d hex" % [
					String(target["name"]), guide_dist]
				guide.position = hex_to_world(target["pos"]) \
					+ Vector3(-0.25, 2.85, 0)
				guide.font_size = 52
				guide.pixel_size = 0.0042
				guide.billboard = \
					BaseMaterial3D.BILLBOARD_ENABLED
				guide.no_depth_test = true
				guide.render_priority = 12
				guide.modulate = Palette.BRIGHT_GOLD
				guide.outline_size = 12
				guide.outline_modulate = Palette.TEXT_SHADOW
				guide.horizontal_alignment = \
					HORIZONTAL_ALIGNMENT_CENTER
				_dynamic.add_child(guide)
	_sync_marker()
	_sync_spire_horizon()
	# Warband: the marching squad in file, on its own layer so
	# this rebuild cannot teleport it mid-march.
	_sync_warband()
	_refresh_ui()


func _sync_marker() -> void:
	if _marker == null:
		return
	_marker.visible = _pending_cell.x >= 0
	if _marker.visible:
		_marker.position = hex_to_world(_pending_cell) + Vector3(0, ground_y(_pending_cell) + 0.10, 0)
	_sync_path_preview()


## Animated dotted preview of the exact paid path, so
## the next action reads before March is tapped.
func _sync_path_preview() -> void:
	var points: Array = []
	if _pending_cell.x >= 0 and not _marching \
			and _pending_cell != world.warband_pos:
		var cells: Array = world.path_to(_pending_cell)
		var world_points: Array = []
		for cell in cells:
			world_points.append(hex_to_world(cell)
				+ Vector3(0, ground_y(cell) + 0.16, 0))
		points = path_preview_points(world_points,
			0.45, _path_dots.size())
	_path_dot_bases = points
	for i in range(_path_dots.size()):
		var dot: MeshInstance3D = _path_dots[i]
		if i < points.size():
			dot.position = points[i]
			dot.visible = true
		else:
			dot.visible = false


## Words and button gates only. Cheap enough for a tap.
func _refresh_ui() -> void:
	_title.text = "Day %d  ·  Move %d" % [world.day, world.move_left]
	var spec := _objective_spec()
	OpeningArt.refresh_objective_card(_objective_card, spec)
	_objective_card.visible = String(spec["headline"]) != ""
	# Fight only lights up where a fight can actually start.
	# Status carries events and refusals, not instructions.
	var gate: Dictionary = world.can_fight(world.node_at(world.warband_pos))
	var fight_ready := bool(gate["ok"])
	_fight_ready = fight_ready
	if _fight_button != null:
		_fight_button.disabled = not fight_ready
	_status.text = _message
	var view := get_viewport().get_visible_rect().size
	var wide := view.x > view.y
	_build_chips(wide)
	_layout_bar(wide, false)


## Resource chips: painted face plus plain word and
## count. Late resources stay off until first owned,
## so a day-one player reads only what the day can
## spend. Authored width is measured whole: landscape
## stacks past its one row (see _layout_bar), and
## portrait shrinks the chips to fit its 690px row
## instead of clipping Cores and Catalysts off the
## edge. Words never leave; size pays.
func _build_chips(wide: bool) -> void:
	var rows: Array = [["wood", "Wood"], ["fiber", "Fiber"],
		["net", "Nets"]]
	if int(world.inventory["stone"]) > 0:
		rows.append(["stone", "Stone"])
	if int(world.inventory["heirloom_core"]) > 0:
		rows.append(["heirloom_core", "Cores"])
	if int(world.inventory["pristine_catalyst"]) > 0:
		rows.append(["pristine_catalyst", "Catalysts"])
	_chips_width = _fill_chips(rows, 36, 24, 22)
	if not wide and _chips_width > 690.0:
		var scale := 690.0 / _chips_width
		_fill_chips(rows,
			maxi(24, int(36.0 * scale)),
			maxi(16, int(24.0 * scale)),
			maxi(8, int(22.0 * scale)))


func _fill_chips(rows: Array, icon_px: int, font: int,
		separation: int) -> float:
	_resource_bar.add_theme_constant_override(
		"separation", separation)
	for child in _resource_bar.get_children():
		_resource_bar.remove_child(child)
		child.queue_free()
	var width := float(separation) \
		* float(maxi(rows.size() - 1, 0))
	for row in rows:
		var chip := IconSet.chip(IconSet.resource_icon(row[0]),
			"%s %d" % [row[1], int(world.inventory[row[0]])],
			icon_px, font)
		chip.name = "Resource_" + String(row[0])
		for node in chip.get_children():
			if node is Label:
				node.add_theme_color_override("font_color",
					Palette.CREAM)
		_resource_bar.add_child(chip)
		width += chip.get_combined_minimum_size().x
	return width
