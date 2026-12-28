extends Node3D
## Slice 1 auto-battle, in 3D. Everything is 3D: tile grid with
## real height, creature bodies wearing their parts, gambits
## driving. This scene only draws src/battle.gd; the core is pure
## data underneath. Pause, step, restart, Keep, Farm.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const IconSet = preload("res://src/icon_set.gd")
const Backdrop = preload("res://src/backdrop.gd")
const WeatherAir = preload("res://src/weather_air.gd")
const Palette = preload("res://src/palette.gd")
const StageEdges = preload("res://src/stage_edges.gd")
const Battle = preload("res://src/battle.gd")
const BattleRead = preload("res://src/battle_read.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const CreatureRig = preload("res://src/creature_rig.gd")
const PlayerAvatar = preload("res://src/player_avatar.gd")
const Haptics = preload("res://addons/haptics/haptics.gd")
const FX = preload("res://addons/fx/fx.gd")
const Hitstop = preload("res://addons/fx/hitstop.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")

var battle = Battle.new()
var paused := false
var _round := 0
var _timer := 0.0
var _pause_button: Button
var _title: Label
var _timeline: Label
var _ct_panel: Panel
var _card: Label
var _card_panel: Panel
var _card_icon: TextureRect
var _card_hp_fill: ColorRect
var _target_panel: Panel
var _target_label: Label
var _target_icon: TextureRect
var _action_bar: Panel
var _orders_wide := false
var _why_head: Label
var _why_tail: Label
var _actor_chevron: MeshInstance3D
var _actor_ring_outer: MeshInstance3D
var _target_brackets: Node3D
var _target_arc: Node3D
var _last_actor_id := ""
var _range_overlay: Node3D
var _tile_tell_layer: Node3D
var _pending_node_id := ""
var _camera: Camera3D
var _cam_target := Vector3(-2.5, 0, 0)
var _cam_offset := Vector3(5.7, 6.8, 6.0)
var _cam_zoom := 1.55
var _dragging := false
var _resolved := false
var auto_mode := false
## Live empire, gambits still locked when this fight
## began: a capture here is the first, and the victory
## panel names what it earned (TODO 5).
var _gambits_locked_at_start := false
## XP the resolved fight paid the squad (TODO 6): core
## computed it, no surface named it. Stored at resolve,
## read by the victory panel next refresh.
var _battle_xp := 0
var _battle_level_ups: Array = []
var _auto_button: Button
var _wait_button: Button
var _gambits_button: Button
var _head_button: Button
var _tail_button: Button
var _net_button: Button
var _editor: Panel
var _editor_idx := 0
var _selected_target := ""
var _target_ring: MeshInstance3D
var _actor_ring: MeshInstance3D
var _actor_ring_mat: StandardMaterial3D
var _actor_ring_id := ""
var _ring_clock := 0.0
var _press_pos := Vector2.ZERO
var _press_drag := 0.0
## Live touch points by index, for two-finger pinch.
## Magnify gestures alone never reached the phone
## (farm learned this first), so pinch is tracked
## from raw touches; magnify/wheel stay desktop paths.
var _touches := {}
var _pinch_dist := 0.0
var _victory_panel: Panel
var _victory_label: Label
var _exit_button: Button
var _return_button: Button
var _retreat_panel: Panel
var _music_clock := 0.0
var _music_step := 0
var _world: Node3D
var _weather = null
var _bodies: Dictionary = {}
var _body_targets: Dictionary = {}
## Timed moves in flight: id -> {from, to, t, dur, bloodline,
## limbs}. Presentation only; the core already resolved.
var _body_moves: Dictionary = {}
var _body_states: Dictionary = {}
## Captured prey stays on the field fighting the net until its
## struggle settles; id -> seconds left on the field.
var _capture_pending: Dictionary = {}
var _pause_toolkit = PauseToolkit.new()
var _pause_panel: Panel
var _settings_panel
var _settings_res: Resource
var _haptics: Node
var _hitstop: Node

## Reference portrait frame. Stretch aspect is expand, so a
## taller or wider phone grows the canvas past 720x1280; every
## battle control anchors to the edge it belongs to instead of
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
	_restart()
	var gs_watch = get_node_or_null("/root/GameState")
	if gs_watch != null and bool(gs_watch.get_meta("watch_endgame", false)):
		gs_watch.set_meta("watch_endgame", false)
		_endgame()


## Android Back: close the open panel first, then the
## same exit the Retreat button offers.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	# Settings closes through close(), never a bare hide:
	# Back saves slider intent, applies live consumers,
	# and returns to pause through the origin (TODO 1).
	if _settings_panel != null and _settings_panel.visible:
		_settings_panel.close()
		return
	if paused:
		_set_paused(false)
		return
	if _editor != null and _editor.visible:
		_editor.visible = false
		return
	if _retreat_panel != null and _retreat_panel.visible:
		_retreat_panel.visible = false
		return
	_on_exit()


func _build_stage() -> void:
	Backdrop.install(self, "battle")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.88, 0.66)
	sun.light_energy = 1.15
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_color = Color(0.45, 0.65, 0.85)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.62, 0.82)
	environment.ambient_light_energy = 0.72
	env.environment = environment
	add_child(env)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_apply_camera()
	_world = Node3D.new()
	add_child(_world)
	_weather = WeatherAir.new()
	add_child(_weather)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_title = Label.new()
	place(_title, 1.0, 0.0, 1.0, 0.0, -150, 28, -18, 76)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_title.add_theme_constant_override("shadow_offset_x", 2)
	_title.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_title, 1, 0, 1, 0, -170, 28, -18, 76)
	layer.add_child(_title)
	_timeline = Label.new()
	_timeline.visible = false
	layer.add_child(_timeline)
	# CT strip (Micheal, 2026-12-26: massive, no cards,
	# icons only). Small faces in acting order, side
	# border, gold ring on the actor. Nothing else.
	_ct_panel = Panel.new()
	place(_ct_panel, 0.0, 0.0, 1.0, 0.0, 92, 12, -162, 12 + BattleRead.STRIP_H + 12)
	var ct_style := StyleBoxFlat.new()
	ct_style.bg_color = Color(0.086, 0.086, 0.188, 0.92)
	ct_style.border_color = Color(0.72, 0.58, 0.28)
	ct_style.set_border_width_all(2)
	ct_style.set_corner_radius_all(12)
	_ct_panel.add_theme_stylebox_override("panel", ct_style)
	Screen.wide(_ct_panel, 0, 0, 1, 0, 92, 12, -688, 12 + BattleRead.STRIP_H + 12)
	layer.add_child(_ct_panel)
	# Actor card under the queue, left: face, name, HP bar,
	# poise. It used to sit over the order bar in portrait.
	_card_panel = Panel.new()
	place(_card_panel, 0.0, 0.0, 0.0, 0.0, 16, 88, 356, 152)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.086, 0.086, 0.188, 0.92)
	card_style.border_color = BattleRead.ACTOR
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(12)
	_card_panel.add_theme_stylebox_override("panel", card_style)
	Screen.wide(_card_panel, 0, 0, 0, 0, 16, 88, 380, 152)
	layer.add_child(_card_panel)
	_card_icon = TextureRect.new()
	_card_icon.position = Vector2(8, 8)
	_card_icon.size = Vector2(48, 48)
	_card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_panel.add_child(_card_icon)
	_card = Label.new()
	_card.position = Vector2(64, 6)
	_card.size = Vector2(316, 30)
	_card.add_theme_font_size_override("font_size", 23)
	_card.add_theme_color_override("font_color",
		Color(1.0, 0.961, 0.839))
	_card_panel.add_child(_card)
	var card_hp_bg := ColorRect.new()
	card_hp_bg.color = BattleRead.HP_TRACK
	card_hp_bg.position = Vector2(64, 42)
	card_hp_bg.size = Vector2(270, 10)
	_card_panel.add_child(card_hp_bg)
	_card_hp_fill = ColorRect.new()
	_card_hp_fill.position = Vector2(64, 42)
	_card_hp_fill.size = Vector2(270, 10)
	_card_panel.add_child(_card_hp_fill)
	# Target card right of the actor card, only when a foe
	# is tapped: face, HP, poise, status, Head preview.
	_target_panel = Panel.new()
	place(_target_panel, 1.0, 0.0, 1.0, 0.0, -316, 88, -16, 212)
	var target_style := StyleBoxFlat.new()
	target_style.bg_color = Color(0.086, 0.086, 0.188, 0.92)
	target_style.border_color = BattleRead.TARGET
	target_style.set_border_width_all(3)
	target_style.set_corner_radius_all(12)
	_target_panel.add_theme_stylebox_override("panel", target_style)
	Screen.wide(_target_panel, 1, 0, 1, 0, -470, 88, -16, 212)
	_target_panel.visible = false
	layer.add_child(_target_panel)
	_target_icon = TextureRect.new()
	_target_icon.position = Vector2(8, 8)
	_target_icon.size = Vector2(48, 48)
	_target_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_target_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_target_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.add_child(_target_icon)
	_target_label = Label.new()
	_target_label.position = Vector2(64, 6)
	_target_label.size = Vector2(236, 108)
	# Preview line wraps whole inside the panel:
	# matchup and shield words overflowed the frame
	# both orientations on the render.
	_target_label.autowrap_mode = \
		TextServer.AUTOWRAP_WORD_SMART
	_target_label.clip_text = true
	Screen.wide(_target_label, 0, 0, 0, 0, 64, 6, 442, 114)
	_target_label.add_theme_font_size_override("font_size", 17)
	_target_label.add_theme_color_override("font_color",
		Color(1.0, 0.961, 0.839))
	_target_panel.add_child(_target_label)
	# Bottom orders: Head and Tail skill cards, painted
	# face, title one line, why inside the button. Net,
	# Keep, Wait, Retreat, and earned Gambits/Auto are
	# icon-top utility buttons with plain state words.
	var layout_tall := BattleRead.order_layout(6, false)
	var layout_wide := BattleRead.order_layout(6, true)
	# One bottom stack panel, skill cards and utility
	# row nested inside, so safe-area shift moves the
	# whole stack as a unit. No log or hint bar
	# (Micheal, 2026-12-26): button states say the
	# next step, the field keeps the frame.
	_action_bar = Panel.new()
	_action_bar.anchor_top = 1.0
	_action_bar.anchor_right = 1.0
	_action_bar.anchor_bottom = 1.0
	_action_bar.offset_top = layout_tall["panel_top"]
	Screen.wide(_action_bar, 0, 1, 1, 1, 0,
		layout_wide["panel_top"], 0, 0)
	var action_style := StyleBoxFlat.new()
	action_style.bg_color = Color(0.10, 0.10, 0.24, 0.96)
	action_style.border_color = Color(0.72, 0.58, 0.28)
	action_style.border_width_top = 3
	_action_bar.add_theme_stylebox_override("panel", action_style)
	layer.add_child(_action_bar)
	_head_button = _button(layer, "Head", Vector2(16, 1040), func() -> void: _order("head"))
	_tail_button = _button(layer, "Tail", Vector2(156, 1040), func() -> void: _order("tail"))
	_net_button = _button(layer, "Net", Vector2(296, 1040), func() -> void: _order("net"))
	_wait_button = _button(layer, "Wait", Vector2(436, 1040), func() -> void: _order("wait"))
	_auto_button = _button(layer, "Auto", Vector2(576, 1040), func() -> void:
		auto_mode = not auto_mode
		_refresh())
	_pause_button = _button(layer, "II", Vector2(16, 16),
		func() -> void: _toggle_pause())
	_pause_button.size = Vector2(64, 64)
	_pause_button.add_theme_font_size_override("font_size", 24)
	Screen.wide(_pause_button, 0, 0, 0, 0, 16, 16, 80, 80)
	_gambits_button = _button(layer, "Gambits", Vector2(576, 1040), func() -> void:
		_editor.visible = not _editor.visible
		_refresh_editor())
	# No gambits, no Auto, until earned: a live empire that
	# has not captured yet fights by hand. The gate fails
	# closed: no live empire read, no buttons either.
	var gs0 = get_node_or_null("/root/GameState")
	_gambits_locked_at_start = gs0 != null \
		and gs0.empire_live and not gs0.gambits_unlocked()
	if gs0 == null or not gs0.empire_live or not gs0.gambits_unlocked():
		_gambits_button.visible = false
		_auto_button.visible = false
		auto_mode = false
	_exit_button = _button(layer, "Retreat", Vector2(576, 1040), func() -> void: _on_exit())
	for b in [_head_button, _tail_button, _net_button,
			_wait_button, _exit_button,
			_gambits_button, _auto_button]:
		layer.remove_child(b)
		_action_bar.add_child(b)
	# Dress every order button once: icon, title, and
	# why or state as children that ride the button
	# rect in both orientations. Native button text
	# stays empty so nothing draws twice.
	_dress_skill_button(_head_button, "Head")
	_dress_skill_button(_tail_button, "Tail")
	_why_head = _head_button.get_node("OrderWhy") as Label
	_why_tail = _tail_button.get_node("OrderWhy") as Label
	_dress_utility_button(_net_button, "Net", "net")
	_dress_utility_button(_wait_button, "Wait", "wait")
	_dress_utility_button(_exit_button, "Retreat", "retreat")
	_dress_utility_button(_gambits_button, "Gambits", "gambits")
	_dress_utility_button(_auto_button, "Auto", "auto")
	_layout_order_buttons()
	_retreat_panel = Panel.new()
	place(_retreat_panel, 0.5, 0.5, 0.5, 0.5, -270, -210, 270, 130)
	var retreat_style := StyleBoxFlat.new()
	retreat_style.bg_color = Color(0.08, 0.10, 0.22, 0.97)
	retreat_style.border_color = Color(0.95, 0.78, 0.35)
	retreat_style.set_border_width_all(4)
	retreat_style.set_corner_radius_all(18)
	_retreat_panel.add_theme_stylebox_override("panel", retreat_style)
	_retreat_panel.visible = false
	layer.add_child(_retreat_panel)
	var retreat_label := Label.new()
	retreat_label.position = Vector2(30, 30)
	retreat_label.size = Vector2(480, 130)
	retreat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	retreat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	retreat_label.add_theme_font_size_override("font_size", 32)
	retreat_label.text = "Retreat? The wild keeps this ground. Creatures already netted stay yours; the knocked out rest a day."
	_retreat_panel.add_child(retreat_label)
	var retreat_yes := _button(_retreat_panel, "Retreat", Vector2(45, 190), func() -> void:
		_resolve_pending(true)
		get_tree().change_scene_to_file("res://expedition.tscn"))
	retreat_yes.size = Vector2(210, 84)
	var retreat_no := _button(_retreat_panel, "Keep fighting", Vector2(285, 190), func() -> void:
		_retreat_panel.visible = false)
	retreat_no.size = Vector2(210, 84)
	retreat_no.add_theme_font_size_override("font_size", 26)
	_victory_panel = Panel.new()
	# Taller than the old 320: XP and level-up words
	# (TODO 6) ride under the capture line, whole
	# above the button, never behind it.
	place(_victory_panel, 0.5, 0.5, 0.5, 0.5, -270, -260, 270, 200)
	var victory_style := StyleBoxFlat.new()
	victory_style.bg_color = Color(0.08, 0.10, 0.22, 0.97)
	victory_style.border_color = Color(0.95, 0.78, 0.35)
	victory_style.set_border_width_all(4)
	victory_style.set_corner_radius_all(18)
	_victory_panel.add_theme_stylebox_override("panel", victory_style)
	_victory_panel.visible = false
	layer.add_child(_victory_panel)
	_victory_label = Label.new()
	_victory_label.position = Vector2(30, 30)
	_victory_label.size = Vector2(480, 250)
	_victory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_label.add_theme_font_size_override("font_size", 32)
	_victory_panel.add_child(_victory_label)
	_return_button = _button(_victory_panel, "Return to Map", Vector2(120, 310), func() -> void: _on_exit())
	_return_button.size = Vector2(300, 84)
	_editor = Panel.new()
	place(_editor, 0.5, 0.5, 0.5, 0.5, -330, -560, 330, 300)
	var editor_style := StyleBoxFlat.new()
	editor_style.bg_color = Color(0.08, 0.10, 0.18, 0.96)
	editor_style.border_color = Color(0.72, 0.58, 0.28)
	editor_style.set_border_width_all(3)
	editor_style.set_corner_radius_all(14)
	_editor.add_theme_stylebox_override("panel", editor_style)
	_editor.visible = false
	Screen.fit(_editor)
	Screen.wide(_editor, .5, .5, .5, .5, -330, -430, 330, 430)
	layer.add_child(_editor)
	# Pause is a panel now, not a bare toggle: Resume, and
	# Sound as a subpanel whose Close returns here, still
	# paused (PauseToolkit owns that origin). Entries the
	# game does not wire are skipped, so no dead rows.
	_pause_panel = Panel.new()
	place(_pause_panel, 0.5, 0.5, 0.5, 0.5, -240, -184, 240, 184)
	var pause_style := StyleBoxFlat.new()
	pause_style.bg_color = Color(0.08, 0.10, 0.22, 0.97)
	pause_style.border_color = Color(0.95, 0.78, 0.35)
	pause_style.set_border_width_all(4)
	pause_style.set_corner_radius_all(18)
	_pause_panel.add_theme_stylebox_override("panel", pause_style)
	_pause_panel.visible = false
	layer.add_child(_pause_panel)
	var pause_title := Label.new()
	pause_title.position = Vector2(30, 22)
	pause_title.size = Vector2(420, 64)
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override("font_size", 40)
	pause_title.text = "Paused"
	_pause_panel.add_child(pause_title)
	var entries := _pause_toolkit.pause_entries({
		"resume": func() -> void: _set_paused(false),
		"settings": func() -> void:
			_pause_panel.visible = false
			_pause_toolkit.open_settings(_settings_res),
	}, [{"label": "Settings", "key": "settings"}], [])
	var entry_y := 104.0
	for entry in entries:
		var entry_button := _button(_pause_panel,
			String(entry[0]), Vector2(60, entry_y), entry[1])
		entry_button.size = Vector2(360, 84)
		entry_button.add_theme_font_size_override("font_size", 34)
		entry_y += 108.0
	var built: Dictionary = SettingsPanel.build(self, layer,
		_pause_toolkit, func() -> void:
			_apply_camera()
			if _pause_toolkit.take_origin() == "pause":
				_pause_panel.visible = true,
		func() -> void: get_tree().change_scene_to_file("res://title.tscn"))
	_settings_panel = built["panel"]
	_settings_res = built["res"]


## One gate for pause state, so the button word, the
## panels, and the clock can never disagree. Restart
## used to unpause under a button still reading Resume.
func _set_paused(value: bool) -> void:
	# Unpausing under an open Settings closes it through
	# close(), never a bare hide: the hide dropped slider
	# intent and live apply, the same loss Back was fixed
	# for (TODO 1). Close first, so its origin return
	# cannot resurface the pause panel over resumed play.
	# A refused close (failed save, panel held open
	# reading Save failed) holds the pause too: resuming
	# under that warning ran the fight behind Settings
	# and cleared the origin its Close returns through.
	# The next unpause is the second exit and leaves.
	if not value and _settings_panel != null \
			and _settings_panel.visible \
			and not _settings_panel.close():
		paused = true
		if _pause_button != null:
			_pause_button.text = ">"
		if _pause_panel != null:
			_pause_panel.visible = false
		return
	paused = value
	if _pause_button != null:
		_pause_button.text = ">" if paused else "II"
	if _pause_panel != null:
		_pause_panel.visible = paused
	if not paused:
		_pause_toolkit.clear_origin()


func _toggle_pause() -> void:
	if paused:
		_set_paused(false)
		return
	if _editor != null and _editor.visible:
		_close_editor()
	_set_paused(true)


func _player_units() -> Array:
	var out: Array = []
	for u in battle.units:
		if u["team"] == "player" and not bool(u.get("player_avatar", false)):
			out.append(u)
	return out


func _label_for(catalog: Array, id: String) -> String:
	for entry in catalog:
		if entry["id"] == id:
			return entry["label"]
	return id


func _cycle(catalog: Array, id: String) -> String:
	for i in range(catalog.size()):
		if catalog[i]["id"] == id:
			return catalog[(i + 1) % catalog.size()]["id"]
	return catalog[0]["id"]


func _close_editor() -> void:
	_editor.visible = false
	# Programs persist: write edited gambits back to the roster
	# creature and save, so editor work survives the session.
	var gs := get_node_or_null("/root/GameState")
	if gs == null or gs.expedition == null:
		return
	for u in battle.units:
		if u["team"] != "player":
			continue
		for creature in gs.expedition.roster:
			if String(creature.get("id", "")) == String(u["id"]):
				creature["gambits"] = (u["gambits"] as Array).duplicate(true)
	gs.save_game()


func _editor_button(text: String, pos: Vector2, size: Vector2,
		font: int = 24) -> Button:
	if _kit == null:
		_kit = UiKit.new({"preset": "dark"})
	var button: Button = ButtonStyle.apply(_kit.button(text, {"variant": "secondary"}))
	button.position = pos
	button.size = size
	button.add_theme_font_size_override("font_size", font)
	_editor.add_child(button)
	return button


func _refresh_editor() -> void:
	if _editor == null:
		return
	for child in _editor.get_children():
		_editor.remove_child(child)
		child.queue_free()
	var players := _player_units()
	if players.is_empty():
		return
	_editor_idx = clampi(_editor_idx, 0, players.size() - 1)
	var u: Dictionary = players[_editor_idx]
	# FFXII gambit screen shape (Micheal, 2026-12-25):
	# character tabs across the top, priority list below,
	# each line ON/OFF, target-condition, arrow, action.
	# Order is priority; manual orders always override.
	var title := Label.new()
	title.text = "Gambits"
	title.position = Vector2(20, 10)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.35))
	_editor.add_child(title)
	for t in range(players.size()):
		var tab := _editor_button(String(players[t]["name"]),
			Vector2(150 + t * 158, 8), Vector2(150, 48), 21)
		tab.disabled = t == _editor_idx
		var tab_idx := t
		tab.pressed.connect(func() -> void:
			_editor_idx = tab_idx
			_refresh_editor())
	var lines: Array = u["gambits"]
	var cap: int = Battle.gambit_line_cap(u)
	for i in range(lines.size()):
		var line: Dictionary = lines[i]
		var locked := i >= cap
		var idx := i
		var on_btn := _editor_button(
			"ON" if bool(line.get("on", true)) else "OFF",
			Vector2(20, 72 + i * 92), Vector2(64, 48), 20)
		on_btn.disabled = locked
		on_btn.pressed.connect(func() -> void:
			var unit: Dictionary = _player_units()[_editor_idx]
			var l: Dictionary = unit["gambits"][idx]
			l["on"] = not bool(l.get("on", true))
			_refresh_editor())
		var cond_btn := _editor_button("%d. %s%s" % [i + 1,
			_label_for(Battle.GAMBIT_CONDITIONS, String(line["if"])),
			"  (locked)" if locked else ""],
			Vector2(92, 72 + i * 92), Vector2(308, 48))
		IconSet.on_button(cond_btn,
			IconSet.condition_icon(String(line["if"])), 34)
		cond_btn.disabled = locked or not bool(line.get("on", true))
		cond_btn.pressed.connect(func() -> void:
			var unit: Dictionary = _player_units()[_editor_idx]
			unit["gambits"][idx]["if"] = _cycle(Battle.GAMBIT_CONDITIONS, String(unit["gambits"][idx]["if"]))
			_refresh_editor())
		var arrow := Label.new()
		arrow.text = ">"
		arrow.position = Vector2(404, 80 + i * 92)
		arrow.add_theme_font_size_override("font_size", 28)
		arrow.add_theme_color_override("font_color", Color(0.95, 0.78, 0.35))
		_editor.add_child(arrow)
		var act_btn := _editor_button(
			_label_for(Battle.GAMBIT_ACTIONS, String(line["do"])),
			Vector2(432, 72 + i * 92), Vector2(208, 48))
		var act_id := String(line["do"])
		if act_id in ["head", "tail"]:
			IconSet.on_button(act_btn, IconSet.part_icon(
				String(u["parts"].get(act_id, "")), act_id), 34)
		else:
			IconSet.on_button(act_btn, IconSet.action_icon(act_id), 34)
		act_btn.disabled = locked or not bool(line.get("on", true))
		var up_btn := _editor_button("^",
			Vector2(92, 124 + i * 92), Vector2(48, 36), 20)
		up_btn.disabled = locked or i == 0
		up_btn.pressed.connect(func() -> void:
			var unit: Dictionary = _player_units()[_editor_idx]
			var g: Array = unit["gambits"]
			var tmp = g[idx - 1]
			g[idx - 1] = g[idx]
			g[idx] = tmp
			_refresh_editor())
		var down_btn := _editor_button("v",
			Vector2(144, 124 + i * 92), Vector2(48, 36), 20)
		down_btn.disabled = locked or i >= lines.size() - 1
		down_btn.pressed.connect(func() -> void:
			var unit: Dictionary = _player_units()[_editor_idx]
			var g: Array = unit["gambits"]
			var tmp = g[idx + 1]
			g[idx + 1] = g[idx]
			g[idx] = tmp
			_refresh_editor())
		act_btn.pressed.connect(func() -> void:
			var unit: Dictionary = _player_units()[_editor_idx]
			unit["gambits"][idx]["do"] = _cycle(Battle.GAMBIT_ACTIONS, String(unit["gambits"][idx]["do"]))
			_refresh_editor())
		# Compound clause row: AND/NOT plus one more condition.
		# A foe clause binds to the foe the line names; the core
		# judges it, this row only writes it. Tapping the clause
		# cycles conditions and past the last one removes it.
		var clause_key := "and" if String(line.get("and", "")) != "" \
			else ("not" if String(line.get("not", "")) != "" else "")
		var mode_btn := _editor_button(
			clause_key.to_upper() if clause_key != "" else "clause",
			Vector2(200, 124 + i * 92), Vector2(84, 36), 18)
		mode_btn.disabled = locked or clause_key == ""
		mode_btn.pressed.connect(func() -> void:
			var unit: Dictionary = _player_units()[_editor_idx]
			var l: Dictionary = unit["gambits"][idx]
			if String(l.get("and", "")) != "":
				l["not"] = l["and"]
				l.erase("and")
			elif String(l.get("not", "")) != "":
				l["and"] = l["not"]
				l.erase("not")
			_refresh_editor())
		var clause_btn := _editor_button(("+ add AND / NOT clause" if clause_key == ""
			else "%s %s" % [clause_key,
				_label_for(Battle.GAMBIT_CONDITIONS, String(line[clause_key]))]),
			Vector2(292, 124 + i * 92), Vector2(348, 36), 18)
		if clause_key != "":
			IconSet.on_button(clause_btn, IconSet.condition_icon(
				String(line[clause_key])), 28)
		clause_btn.disabled = locked
		clause_btn.pressed.connect(func() -> void:
			var unit: Dictionary = _player_units()[_editor_idx]
			var l: Dictionary = unit["gambits"][idx]
			var key := "and" if String(l.get("and", "")) != "" \
				else ("not" if String(l.get("not", "")) != "" else "")
			if key == "":
				l["and"] = "foe_poised"
			else:
				var at := -1
				for j in range(Battle.GAMBIT_CONDITIONS.size()):
					if Battle.GAMBIT_CONDITIONS[j]["id"] == String(l[key]):
						at = j
				if at < 0 or at + 1 >= Battle.GAMBIT_CONDITIONS.size():
					l.erase(key)
				else:
					l[key] = Battle.GAMBIT_CONDITIONS[at + 1]["id"]
			_refresh_editor())
	# Lines that cannot fire as written say so here, in the
	# core's own words, instead of failing silently in battle.
	var warnings: Array = []
	# The cap is a goal, not missing UI: name what earns more.
	if int(u.get("bond", 0)) < Battle.FULL_BOND:
		warnings.append("%s reads %d lines (tier %d + 1). Full bond adds one; fusion raises tier." % [
			u["name"], cap, 5 - int(u.get("tier", 1))])
	else:
		warnings.append("%s reads %d lines (tier %d + 1, full bond +1). Fusion raises tier." % [
			u["name"], cap, 5 - int(u.get("tier", 1))])
	if lines.size() > cap:
		warnings.append("Lines past %d are locked, kept as written, and do not fire." % cap)
	for i in range(mini(lines.size(), cap)):
		var warning := battle.gambit_line_warning(u, lines[i])
		if warning != "":
			warnings.append("Line %d: %s" % [i + 1, warning])
	var warn_label := Label.new()
	warn_label.name = "GambitWarnings"
	warn_label.text = "\n".join(warnings)
	warn_label.position = Vector2(20, 140 + lines.size() * 92)
	warn_label.size = Vector2(620, 120)
	warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn_label.add_theme_font_size_override("font_size", 22)
	warn_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.45))
	_editor.add_child(warn_label)
	var add_btn := _editor_button("+ Line",
		Vector2(20, 72 + lines.size() * 92), Vector2(180, 56), 26)
	add_btn.disabled = lines.size() >= cap
	add_btn.pressed.connect(func() -> void:
		_player_units()[_editor_idx]["gambits"].append({"if": "always_nearest", "do": "head"})
		_refresh_editor())
	var del_btn := _editor_button("- Line",
		Vector2(212, 72 + lines.size() * 92), Vector2(180, 56), 26)
	del_btn.disabled = lines.is_empty()
	del_btn.pressed.connect(func() -> void:
		_player_units()[_editor_idx]["gambits"].pop_back()
		_refresh_editor())
	var close_btn := _editor_button("Done",
		Vector2(460, 72 + lines.size() * 92), Vector2(180, 56), 26)
	close_btn.pressed.connect(_close_editor)


func _endgame() -> void:
	# The ceiling, watchable: max programs, tier 4 bodies, Auto on.
	var program: Array = [
		{"if": "stunned_keep_foe", "do": "net"},
		{"if": "ally_under_quarter", "do": "tail"},
		{"if": "foe_poisoned", "and": "foe_poised", "do": "head"},
		{"if": "foe_weak_to_head", "do": "head"},
		{"if": "foe_weakest", "do": "head"},
		{"if": "always_nearest", "do": "head"},
	]
	for u in _player_units():
		u["tier"] = 4
		u["bond"] = Battle.FULL_BOND # ceiling: 5 + bond line = 6
		u["gambits"] = program.duplicate(true)
		u["max_hp"] = int(u["max_hp"]) * 2
		u["hp"] = u["max_hp"]
	auto_mode = true
	# Watch mode runs Auto, so its door must show even
	# where the earn gate hid it: Auto on with no way
	# to turn it off is a trap, not a ceiling.
	if _gambits_button:
		_gambits_button.visible = true
	if _auto_button:
		_auto_button.visible = true
		_auto_button.text = "Auto: on"
	_layout_order_buttons()
	_refresh()


const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
var _kit = null


## A bottom-row button keeps its reference spot at 720x1280 and
## rides the real bottom edge on a taller phone.
func _anchor_bottom(button: Button) -> void:
	var top := button.position.y - REF_H
	place(button, 0.0, 1.0, 0.0, 1.0, button.position.x, top,
		button.position.x + 150.0, top + 72.0)


## Skill card dress: painted face left, title one
## line, why under it, all inside the button. Portrait
## face 64px, landscape 44px in the compact row.
## Children ignore the mouse so the button owns the tap.
func _dress_skill_button(button: Button, title: String) -> void:
	button.text = ""
	button.clip_text = true
	button.custom_minimum_size = Vector2.ZERO
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	var icon := TextureRect.new()
	icon.name = "OrderIcon"
	icon.position = Vector2(10, 10)
	icon.size = Vector2(BattleRead.SKILL_ICON_PX,
		BattleRead.SKILL_ICON_PX)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var title_label := Label.new()
	title_label.name = "OrderTitle"
	place(title_label, 0.0, 0.0, 1.0, 0.0, 84, 7, -10, 39)
	title_label.clip_text = true
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color",
		BattleRead.CREAM)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title_label)
	var why := Label.new()
	why.name = "OrderWhy"
	var fit := BattleRead.why_fit(false)
	place(why, 0.0, 0.0, 1.0, 1.0, fit["left"], fit["top"],
		fit["right"], fit["bottom"])
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.clip_text = true
	why.add_theme_constant_override("line_spacing",
		int(fit["line_spacing"]))
	why.add_theme_font_size_override("font_size",
		int(fit["font"]))
	why.add_theme_color_override("font_color",
		BattleRead.MUTED)
	why.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(why)


## Utility dress: painted face top center, title and
## state under it, each one line inside the slot.
## Portrait face 40px, landscape 30px.
func _dress_utility_button(button: Button, title: String,
		action_id: String) -> void:
	button.text = ""
	button.clip_text = true
	button.custom_minimum_size = Vector2.ZERO
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	var icon := TextureRect.new()
	icon.name = "OrderIcon"
	icon.anchor_left = 0.5
	icon.anchor_right = 0.5
	icon.offset_left = -BattleRead.UTILITY_ICON_PX / 2.0
	icon.offset_right = BattleRead.UTILITY_ICON_PX / 2.0
	icon.offset_top = 4
	icon.offset_bottom = 4 + BattleRead.UTILITY_ICON_PX
	icon.texture = IconSet.texture(
		IconSet.action_icon(action_id),
		BattleRead.UTILITY_ICON_PX)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	var title_label := Label.new()
	title_label.name = "OrderTitle"
	place(title_label, 0.0, 0.0, 1.0, 0.0, 4, 43, -4, 64)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.clip_text = true
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color",
		BattleRead.CREAM)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(title_label)
	var state := Label.new()
	state.name = "OrderState"
	place(state, 0.0, 0.0, 1.0, 1.0, 4, 62, -4, -2)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.clip_text = true
	state.add_theme_font_size_override("font_size", 13)
	state.add_theme_color_override("font_color",
		BattleRead.MUTED)
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(state)


func _order_title(button: Button) -> Label:
	return button.get_node_or_null("OrderTitle") as Label


func _order_state(button: Button) -> Label:
	return button.get_node_or_null("OrderState") as Label


func _order_icon(button: Button) -> TextureRect:
	return button.get_node_or_null("OrderIcon") as TextureRect


## Font size plus the screen-scale authored meta, so
## an orientation swap is not undone by the next sweep.
func _set_order_font(label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.set_meta("authored_font_size", size)


## Rects from the pure spec, both orientations.
## Portrait two readable rows, landscape one compact
## row. Children re-dress to the row height so icons
## and words fit inside, never massive, never clipped.
func _layout_order_buttons() -> void:
	var view := get_viewport().get_visible_rect().size
	_orders_wide = view.x > view.y
	var utility: Array = []
	for b in [_net_button, _wait_button,
			_exit_button, _gambits_button, _auto_button]:
		if b != null and b.visible:
			utility.append(b)
	var spec := BattleRead.order_layout(utility.size(),
		_orders_wide)
	var tall := BattleRead.order_layout(utility.size(), false)
	var wide := BattleRead.order_layout(utility.size(), true)
	if _action_bar != null:
		_action_bar.offset_top = float(spec["panel_top"])
		_action_bar.set_meta("tall_rect",
			[0.0, 1.0, 1.0, 1.0, 0.0,
				float(tall["panel_top"]), 0.0, 0.0])
		_action_bar.set_meta("wide_rect",
			[0.0, 1.0, 1.0, 1.0, 0.0,
				float(wide["panel_top"]), 0.0, 0.0])
	var lift := -float(spec["panel_top"])
	var skills := [_head_button, _tail_button]
	for i in range(skills.size()):
		var b: Button = skills[i]
		var r: Array = spec["skills"][i]
		place(b, 0.0, 0.0, 0.0, 0.0, r[0], r[1] + lift,
			r[2], r[3] + lift)
		var icon := _order_icon(b)
		var title := _order_title(b)
		var why := b.get_node_or_null("OrderWhy") as Label
		if _orders_wide:
			icon.position = Vector2(8, 8)
			icon.size = Vector2(BattleRead.SKILL_ICON_WIDE_PX,
				BattleRead.SKILL_ICON_WIDE_PX)
			place(title, 0.0, 0.0, 1.0, 0.0, 60, 4, -8, 32)
			_set_order_font(title, 20)
			var fit_w := BattleRead.why_fit(true)
			place(why, 0.0, 0.0, 1.0, 1.0, fit_w["left"],
				fit_w["top"], fit_w["right"], fit_w["bottom"])
			why.add_theme_constant_override("line_spacing",
				int(fit_w["line_spacing"]))
			_set_order_font(why, int(fit_w["font"]))
		else:
			icon.position = Vector2(10, 10)
			icon.size = Vector2(BattleRead.SKILL_ICON_PX,
				BattleRead.SKILL_ICON_PX)
			place(title, 0.0, 0.0, 1.0, 0.0, 84, 7, -10, 39)
			_set_order_font(title, 24)
			var fit_t := BattleRead.why_fit(false)
			place(why, 0.0, 0.0, 1.0, 1.0, fit_t["left"],
				fit_t["top"], fit_t["right"], fit_t["bottom"])
			why.add_theme_constant_override("line_spacing",
				int(fit_t["line_spacing"]))
			_set_order_font(why, int(fit_t["font"]))
	for i in range(utility.size()):
		var b: Button = utility[i]
		var r: Array = spec["utility"][i]
		place(b, 0.0, 0.0, 0.0, 0.0, r[0], r[1] + lift,
			r[2], r[3] + lift)
		var icon := _order_icon(b)
		var title := _order_title(b)
		var state := _order_state(b)
		if _orders_wide:
			icon.offset_left = -BattleRead.UTILITY_ICON_WIDE_PX / 2.0
			icon.offset_right = BattleRead.UTILITY_ICON_WIDE_PX / 2.0
			icon.offset_top = 2
			icon.offset_bottom = 2 + BattleRead.UTILITY_ICON_WIDE_PX
			place(title, 0.0, 0.0, 1.0, 0.0, 2, 31, -2, 51)
			_set_order_font(title, 16)
			place(state, 0.0, 0.0, 1.0, 1.0, 2, 50, -2, -2)
			_set_order_font(state, 12)
		else:
			icon.offset_left = -BattleRead.UTILITY_ICON_PX / 2.0
			icon.offset_right = BattleRead.UTILITY_ICON_PX / 2.0
			icon.offset_top = 4
			icon.offset_bottom = 4 + BattleRead.UTILITY_ICON_PX
			place(title, 0.0, 0.0, 1.0, 0.0, 4, 43, -4, 64)
			_set_order_font(title, 18)
			place(state, 0.0, 0.0, 1.0, 1.0, 4, 62, -4, -2)
			_set_order_font(state, 13)


## Disabled order buttons dim their children too; the
## button style alone left bright icons on dead orders.
func _paint_order_buttons() -> void:
	for b in [_head_button, _tail_button, _net_button,
			_wait_button, _exit_button,
			_gambits_button, _auto_button]:
		if b == null:
			continue
		var dim := Color(0.55, 0.55, 0.62, 0.75) \
			if b.disabled else Color.WHITE
		for child in b.get_children():
			if child is CanvasItem:
				(child as CanvasItem).modulate = dim



func _button(layer: Node, text: String, pos: Vector2, on_press: Callable) -> Button:
	if _kit == null:
		_kit = UiKit.new({"preset": "dark"})
	var button: Button = ButtonStyle.apply(_kit.button(text, {"variant": "primary"}))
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
		battle.setup(gs.pending_battle["units"], Battle.FIELD_W, Battle.FIELD_H, gs.pending_battle["levels"])
		_refresh_weather()
		_set_paused(false)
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
	var levels := Battle.generate_levels(seed_value)
	battle.setup(Creatures.demo_squad(seed_value), Battle.FIELD_W, Battle.FIELD_H, levels)
	_refresh_weather()
	_set_paused(false)
	_rebuild_world()


## Bloodline air names whose country the fight is in: the
## first wild foe's dominant line, frozen at fight start
## because fights take no world time.
func _refresh_weather() -> void:
	if _weather == null:
		return
	var line := ""
	for u in battle.units:
		if bool(u.get("wild", false)):
			line = String(u.get("dominant", ""))
			break
	var fraction := 0.78
	var day := 1
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.homestead != null:
		fraction = gs.homestead.clock.fraction()
		day = gs.expedition.day
	_weather.configure("fight", line, fraction, day,
		20261224, Vector3(-2.5, 1.1, 0),
		Vector3(6.5, 1.5, 5.0))


func _on_exit() -> void:
	if _pending_node_id == "":
		get_tree().change_scene_to_file("res://title.tscn")
	elif battle.winner() != "":
		_resolve_pending()
		get_tree().change_scene_to_file("res://expedition.tscn")
	else:
		_retreat_panel.visible = true


func _resolve_pending(force_loss: bool = false) -> void:
	if _pending_node_id == "" or _resolved or (battle.winner() == "" and not force_loss):
		return
	_resolved = true
	var gs = get_node_or_null("/root/GameState")
	if gs == null:
		return
	gs.inventory["net"] = battle.nets
	var captured: Array = []
	var fighter_ids: Array = []
	var dead_wild := 0
	for unit in battle.units:
		if not bool(unit["wild"]) \
				and not bool(unit.get("player_avatar", false)):
			fighter_ids.append(String(unit["id"]))
		if bool(unit["captured"]):
			captured.append(unit)
		elif bool(unit["wild"]) and bool(unit["dead"]):
			dead_wild += 1
		elif not bool(unit["wild"]) and bool(unit["ko"]):
			for creature in gs.roster():
				if creature["id"] == unit["id"]:
					creature["ko_days"] = 1
	var node: Dictionary = gs.expedition.node_by_id(_pending_node_id)
	var result: Dictionary = gs.resolve_battle(node, not force_loss and battle.winner() == "player", captured, dead_wild, fighter_ids)
	_battle_xp = int(result.get("xp", 0))
	_battle_level_ups = result.get("level_ups", [])
	# Takeover presentation handoff: session meta only,
	# never a save field. The map seal panel reads the
	# claim and rewards core just paid, shows once,
	# and forgets. A loss or a den claims nothing and
	# hands nothing over.
	if bool(result.get("claimed", false)):
		var captured_names: Array = []
		for unit in captured:
			captured_names.append(String(unit.get("name", "")))
		gs.set_meta("takeover_presentation", {
			"node_id": _pending_node_id,
			"rewards": result.get("rewards", {}),
			"captured": captured_names,
		})
	gs.pending_battle = {}
	gs.save_game()


func _apply_camera() -> void:
	_cam_target.x = clampf(_cam_target.x, -10.5, 10.5)
	_cam_target.z = clampf(_cam_target.z, -8.0, 8.0)
	_cam_zoom = clampf(_cam_zoom, 0.55, 3.6)
	_camera.position = _cam_target + _cam_offset \
		* preload("res://src/settings_live.gd") \
			.effective_zoom(_cam_zoom)
	_camera.look_at(_cam_target, Vector3.UP)


func _pan(relative: Vector2) -> void:
	var right := _camera.global_transform.basis.x
	right.y = 0
	right = right.normalized()
	var forward := -_camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var k := 0.012 * preload("res://src/settings_live.gd").effective_zoom(_cam_zoom) \
		* preload("res://src/settings_live.gd").sensitivity()
	_cam_target -= right * relative.x * k
	_cam_target += forward * relative.y * k
	_apply_camera()


## Two raw touches pinch (phone), magnify/wheel zoom
## (desktop), one finger drags/taps as emulated mouse,
## and taps on UI never reach the board. Pinch never
## selects: press drag saturates.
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
			_press_drag = 999.0
			var pts: Array = _touches.values()
			_pinch_dist = (pts[0] as Vector2).distance_to(
				pts[1])
		else:
			_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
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
	elif event is InputEventMagnifyGesture:
		_cam_zoom /= preload("res://src/settings_live.gd") \
			.pinch_factor(event.factor)
		_apply_camera()
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			_cam_zoom /= preload(
				"res://src/settings_live.gd").wheel_factor(
				event.button_index == MOUSE_BUTTON_WHEEL_UP)
			_apply_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = _touches.size() < 2
				_press_pos = event.position
				if _dragging:
					_press_drag = 0.0
			else:
				if _dragging and _press_drag <= 16.0:
					_tap_select(event.position)
				_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		if _touches.size() >= 2:
			return
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_dragging = false
			return
		_press_drag += event.relative.length()
		_pan(event.relative)


func _process(delta: float) -> void:
	if _action_bar != null:
		var view := get_viewport().get_visible_rect().size
		if (view.x > view.y) != _orders_wide:
			_layout_order_buttons()
			_refresh_orders()
	for id in _capture_pending.keys():
		_capture_pending[id] = float(_capture_pending[id]) - delta
		if float(_capture_pending[id]) <= 0.0:
			_capture_pending.erase(id)
			var gone: Node3D = _bodies.get(id)
			if gone and bool(battle.unit(id).get("captured", false)):
				gone.visible = false
	# Timed moves between hexes; nobody teleports and nobody
	# glides like a chess piece. Duration is distance over
	# the limbs part cruise speed, capped under the step
	# clock, eased launch to arrival. Gait cadence in the
	# rig reads the real speed this produces. Landing kicks
	# a bloodline splat and dust where the body arrives.
	for id in _body_moves.keys():
		var mv: Dictionary = _body_moves[id]
		var body: Node3D = _bodies.get(id)
		if body == null:
			_body_moves.erase(id)
			continue
		mv["t"] = float(mv["t"]) + delta
		var k := clampf(float(mv["t"]) / maxf(float(mv["dur"]), 0.001), 0.0, 1.0)
		body.position = (mv["from"] as Vector3).lerp(
			mv["to"], CreatureRig.move_ease(k))
		if k >= 1.0:
			body.position = mv["to"]
			_body_moves.erase(id)
			_move_splat(String(mv["bloodline"]),
				String(mv["limbs"]), mv["to"], true)
	# The actor ring rides its creature's glide and breathes;
	# it hides the moment no one is acting.
	if _actor_ring != null:
		_ring_clock += delta
		var actor_body: Node3D = _bodies.get(_actor_ring_id)
		_actor_ring.visible = actor_body != null \
			and actor_body.visible and battle.winner() == ""
		if _actor_ring.visible:
			_actor_ring.position = actor_body.position + Vector3(0, 0.09, 0)
			var swell := actor_ring_pulse(_ring_clock,
				preload("res://src/settings_live.gd")
					.reduce_motion())
			_actor_ring.scale = Vector3(swell, 1.0, swell)
			if _actor_ring_outer != null:
				_actor_ring_outer.visible = true
				_actor_ring_outer.position = actor_body.position \
					+ Vector3(0, 0.07, 0)
				var outer_swell := 2.0 - swell
				_actor_ring_outer.scale = Vector3(
					outer_swell, 1.0, outer_swell)
			if _actor_chevron != null:
				_actor_chevron.visible = true
				_actor_chevron.position = actor_body.position \
					+ Vector3(0, 2.35 + BattleRead.chevron_offset(
						_ring_clock,
						preload("res://src/settings_live.gd")
							.reduce_motion()), 0)
		else:
			if _actor_ring_outer != null:
				_actor_ring_outer.visible = false
			if _actor_chevron != null:
				_actor_chevron.visible = false
	if _target_brackets != null and _target_brackets.visible:
		_target_brackets.rotation.y = bracket_angle(
			_target_brackets.rotation.y, delta,
			preload("res://src/settings_live.gd")
				.reduce_motion())
	# Battle pulse: quiet, under the part sounds, and it stops
	# the moment the fight is decided or paused. Tense (a squad
	# member under half) adds the off-beat ping; see pulse_note.
	if battle.winner() == "" and not paused:
		_music_clock += delta
		if _music_clock >= 0.52:
			_music_clock = 0.0
			_music_step += 1
			var tense := false
			for u in battle.units:
				if u["team"] == "player" and battle.alive(u) \
						and float(u["hp"]) * 2.0 < float(u["max_hp"]):
					tense = true
			var note := pulse_note(_music_step, tense)
			if not note.is_empty():
				_tone(float(note["freq"]), float(note["dur"]),
					float(note["slide"]), String(note["wave"]),
					float(note["volume_db"]), true)
	else:
		_music_clock = 0.0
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


func _tap_select(screen_pos: Vector2) -> void:
	# FFT Move: tap a blue tile, actor walks there, then
	# Head/Tail/Net/Wait from that tile.
	if not auto_mode:
		var actor_id := battle.next_actor()
		if actor_id != "" and battle.unit(actor_id)["team"] == "player":
			var actor: Dictionary = battle.unit(actor_id)
			if not bool(actor.get("moved_by_hand", false)):
				var best_tile := Vector2i(-1, -1)
				var best_tile_d := 70.0
				for pos in battle.reachable(actor):
					if pos == actor["pos"]:
						continue
					var tile_screen := _camera.unproject_position(
						hex_to_world(pos, battle.level_at(pos)))
					var td := tile_screen.distance_to(screen_pos)
					if td < best_tile_d:
						best_tile_d = td
						best_tile = pos
				if best_tile.x >= 0 and battle.manual_move(actor_id, best_tile):
					_tone(520.0, 0.10, 200.0, "sine")
					_refresh()
					return
	var best := ""
	var best_d := 110.0
	for u in battle.units:
		if not battle.alive(u):
			continue
		var body: Node3D = _bodies.get(u["id"])
		if body == null:
			continue
		var screen := _camera.unproject_position(body.global_position + Vector3(0, 0.7, 0))
		var d := screen.distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = String(u["id"])
	_selected_target = best
	_refresh()


func _order(kind: String) -> void:
	var actor := battle.next_actor()
	if actor == "" or battle.unit(actor)["team"] != "player":
		_tone(160.0, 0.12, -120.0, "square")
		return
	if kind == "net" and _net_ready_usable(
			battle.unit(actor)).is_empty():
		_tone(160.0, 0.12, -120.0, "square")
		return
	var result: Dictionary = battle.act(actor, kind, _selected_target)
	_animate_result(actor, result)
	_refresh()


## Every head and tail part sounds like itself: pitch, length,
## slide and wave shape per part, so a Ram thud, a Vine whip and
## an Arc Beak zap are told apart with eyes closed. Pure table,
## pinned by the suite: all twelve parts distinct.
static func part_tone(part_id: String) -> Dictionary:
	match part_id:
		"ember_lob":
			return {"freq": 300.0, "dur": 0.28, "slide": 650.0, "wave": "sine"}
		"vine_lash":
			return {"freq": 950.0, "dur": 0.14, "slide": -2600.0, "wave": "square"}
		"ram":
			return {"freq": 110.0, "dur": 0.24, "slide": -240.0, "wave": "triangle"}
		"rend":
			return {"freq": 1500.0, "dur": 0.16, "slide": -3400.0, "wave": "noise"}
		"arc_beak":
			return {"freq": 1900.0, "dur": 0.12, "slide": -1100.0, "wave": "square"}
		"bile_spit":
			return {"freq": 430.0, "dur": 0.26, "slide": -750.0, "wave": "sine"}
		"smoke_veil":
			return {"freq": 520.0, "dur": 0.36, "slide": -320.0, "wave": "noise"}
		"pollen_puff":
			return {"freq": 760.0, "dur": 0.30, "slide": 520.0, "wave": "sine"}
		"upheave":
			return {"freq": 85.0, "dur": 0.42, "slide": 190.0, "wave": "triangle"}
		"mark":
			return {"freq": 1560.0, "dur": 0.10, "slide": 0.0, "wave": "sine"}
		"tailwind":
			return {"freq": 600.0, "dur": 0.30, "slide": 1150.0, "wave": "sine"}
		"siphon":
			return {"freq": 980.0, "dur": 0.34, "slide": -1150.0, "wave": "triangle"}
	return {"freq": 440.0, "dur": 0.16, "slide": 0.0, "wave": "sine"}


## A state change sounds like what the body does: the KO thud
## waits for the fall to land, a stun wobbles down, waking
## rises, shaking a stun off is a short bright wiggle. Pure
## table, pinned by the suite; delay is seconds before it plays.
static func state_tone(from_state: String, to_state: String) -> Dictionary:
	if to_state == "ko":
		return {"freq": 95.0, "dur": 0.38, "slide": -120.0,
			"wave": "triangle", "delay": 0.62}
	if from_state == "ko":
		return {"freq": 280.0, "dur": 0.32, "slide": 420.0,
			"wave": "sine", "delay": 0.0}
	if to_state == "stun":
		return {"freq": 540.0, "dur": 0.34, "slide": -340.0,
			"wave": "triangle", "delay": 0.0}
	if from_state == "stun":
		return {"freq": 720.0, "dur": 0.18, "slide": 500.0,
			"wave": "sine", "delay": 0.0}
	return {}


## The victory fanfare is music, not an effect: both
## notes pay the Music row like the battle pulse, so
## turning music down quiets the celebration too. Part
## and state tones stay effects. Pure table, pinned.
static func fanfare_notes() -> Array:
	return [
		{"freq": 784.0, "dur": 0.22, "slide": 300.0,
			"wave": "triangle", "delay": 0.0,
			"music": true},
		{"freq": 1046.0, "dur": 0.30, "slide": 400.0,
			"wave": "triangle", "delay": 0.18,
			"music": true},
	]


## Movement sounds like the limbs: wings flap soft, Blast Hop
## boings, Burrow scrapes low, Rootstride knocks wood, Pounce
## springs, Slither hisses. Alternate steps sit a touch lower,
## left foot right foot. Pure table, pinned by the suite: all
## six limbs distinct.
static func move_tone(limbs_id: String, step: int) -> Dictionary:
	var tone: Dictionary
	match limbs_id:
		"wings":
			tone = {"freq": 520.0, "dur": 0.16, "slide": -260.0,
				"wave": "sine"}
		"blast_hop":
			tone = {"freq": 240.0, "dur": 0.20, "slide": 520.0,
				"wave": "sine"}
		"burrow":
			tone = {"freq": 130.0, "dur": 0.18, "slide": -60.0,
				"wave": "noise"}
		"rootstride":
			tone = {"freq": 180.0, "dur": 0.12, "slide": -70.0,
				"wave": "triangle"}
		"pounce":
			tone = {"freq": 330.0, "dur": 0.18, "slide": 640.0,
				"wave": "triangle"}
		"slither":
			tone = {"freq": 900.0, "dur": 0.22, "slide": -500.0,
				"wave": "noise"}
		_:
			tone = {"freq": 200.0, "dur": 0.10, "slide": -40.0,
				"wave": "triangle"}
	if step % 2 == 1:
		tone["freq"] = float(tone["freq"]) * 0.92
	return tone


## The battle pulse: a quiet sixteen-step root pattern under
## the fight, rests included, deterministic so the suite can
## pin it. Tense adds a high ping on the off beats instead of
## speeding up: danger you can hear without panic. Volume is
## part of the note; music never shouts over a part sound.
static func pulse_note(step: int, tense: bool) -> Dictionary:
	if step < 0:
		return {}
	var roots := [110.0, 0.0, 110.0, 0.0, 130.8, 0.0, 110.0, 0.0,
		98.0, 0.0, 98.0, 0.0, 146.8, 0.0, 130.8, 0.0]
	var freq: float = roots[step % roots.size()]
	if freq > 0.0:
		return {"freq": freq, "dur": 0.34, "slide": -12.0,
			"wave": "triangle", "volume_db": -23.0}
	if tense and step % 4 == 3:
		return {"freq": 880.0, "dur": 0.12, "slide": -180.0,
			"wave": "sine", "volume_db": -26.0}
	return {}


## The phone answers the big beats in the hand, not only on
## screen: a crit ticks, a poise break thumps, a knockout
## lands heavier, and a netted capture is the longest buzz
## in the game. Ordinary hits and orders stay silent, so the
## buzz still means something. Pure table, pinned; unknown
## events never buzz. Toolbox haptics addon does the buzzing
## and is a no-op with no vibrator.
static func haptic_ms(event: String) -> int:
	match event:
		"crit":
			return 25
		"net_failed":
			return 30
		"poise_broken":
			return 55
		"down":
			return 70
		"netted":
			return 85
	return 0


## The big beats also stop time for a breath: a crit catches,
## a poise break holds longer, a knockout longest. The netted
## capture never freezes, its struggle ceremony owns that time,
## and ordinary hits never do, so the catch still means
## something. Pure table, pinned; unknown events never freeze.
static func hitstop_frames(event: String) -> int:
	match event:
		"crit":
			return 2
		"poise_broken":
			return 3
		"down":
			return 5
	return 0


## And they burst in the color their floater already wears, so
## eye, hand and clock all name the same beat. Count climbs
## with the beat; a failed net puffs pale and small. Pure
## table, pinned; unknown events throw nothing.
static func burst_spec(event: String) -> Dictionary:
	match event:
		"crit":
			return {"count": 18, "color": Color(1.0, 0.85, 0.3)}
		"poise_broken":
			return {"count": 26, "color": Color(0.7, 0.9, 1.0)}
		"down":
			return {"count": 32, "color": Color(1.0, 0.4, 0.4)}
		"netted":
			return {"count": 30, "color": Color(0.6, 1.0, 0.7)}
		"net_failed":
			return {"count": 10, "color": Color(0.75, 0.75, 0.8)}
	return {}


## Reduce motion throws no particle burst: the fusion and
## capture ceremonies already held theirs, but the big-beat
## and move-dust bursts flew through the row, capture's own
## _big_beat included. Splat, buzz, hitstop, and floater
## still read; only the flying particles settle. Pure.
static func burst_count(count: int,
		reduce: bool = false) -> int:
	return 0 if reduce else maxi(count, 0)


## Whose turn it is reads on the field, not only in the turn
## strip: a breathing ring under the acting creature, blue
## for yours (the move-range color), red for a wild. It sits
## outside the gold target ring, so actor and target can
## share a hex and both still read. Pure table, pinned;
## an unknown team earns no ring.
static func actor_ring_spec(team: String) -> Dictionary:
	match team:
		"player":
			return {"color": Color(0.35, 0.75, 1.0),
				"inner": 0.72, "outer": 0.84}
		"wild":
			return {"color": Color(1.0, 0.40, 0.30),
				"inner": 0.72, "outer": 0.84}
	return {}


## The ring breathes, never lunges: a five percent swell on
## a slow sine, bounded whatever clock it is fed. Reduce
## motion holds it still, like the chevron above it.
static func actor_ring_pulse(t: float,
		reduce: bool = false) -> float:
	if reduce or not is_finite(t):
		return 1.0
	return clampf(1.0 + 0.05 * sin(t * 4.0), 0.95, 1.05)


## Pure: target bracket spin. Every other marker settles
## to rest under Reduce motion (ring scale, chevron,
## beacon); the brackets only stopped advancing, so
## toggling the row mid-fight froze them at whatever
## angle it caught, corners off the hex. Reduce settles
## square; junk rests square too, never a NaN angle.
static func bracket_angle(current: float, delta: float,
		reduce: bool = false) -> float:
	if reduce or not is_finite(current):
		return 0.0
	if not is_finite(delta):
		return current
	return current + delta * 0.7


## One gate for a big beat at a body: buzz in the hand, burst
## on screen, time catches where the table says. A poise break
## and a knockout also kick dust off the hex they land on.
## Callers name the event; the tables decide the rest, so the
## three channels cannot drift apart.
func _big_beat(event: String, at: Vector3) -> void:
	_buzz(event)
	var spec := burst_spec(event)
	if not spec.is_empty() and _world:
		var count := burst_count(int(spec["count"]),
			preload("res://src/settings_live.gd")
				.reduce_motion())
		if count > 0:
			FX.burst(_world, at + Vector3(0, 0.8, 0),
				spec["color"], count)
		if event in ["poise_broken", "down"]:
			FX.splat(_world, at, Color(0.85, 0.78, 0.65), 0.42)
	var frames := hitstop_frames(event)
	if frames > 0:
		if _hitstop == null:
			_hitstop = Hitstop.new()
			add_child(_hitstop)
		_hitstop.freeze(frames)


## Departure and landing ground marks: splat plus dust in
## the bloodline color, terrain agnostic. Wings kick wide
## pale dust, burrow throws dirt, slither leaves a sheen;
## the style table lives in the rig so tests pin it pure.
func _move_splat(bloodline: String, limbs: String,
		at: Vector3, landing: bool) -> void:
	if _world == null:
		return
	var style := CreatureRig.splat_style(bloodline, landing, limbs)
	FX.splat(_world, at, style["color"], float(style["radius"]))
	var count := burst_count(int(style["count"]),
		preload("res://src/settings_live.gd")
			.reduce_motion())
	if count > 0:
		FX.burst(_world, at + Vector3(0, 0.12, 0),
			style["color"], count)


func _buzz(event: String) -> void:
	var ms := haptic_ms(event)
	if ms <= 0:
		return
	if _haptics == null:
		_haptics = Haptics.new()
		add_child(_haptics)
	_haptics.pulse(ms)


func _state_sound(from_state: String, to_state: String) -> void:
	var tone := state_tone(from_state, to_state)
	if tone.is_empty():
		return
	var play := func() -> void:
		_tone(float(tone["freq"]), float(tone["dur"]),
			float(tone["slide"]), String(tone["wave"]))
	if float(tone["delay"]) > 0.0:
		var tween := create_tween()
		tween.tween_interval(float(tone["delay"]))
		tween.tween_callback(play)
	else:
		play.call()


func _play_part_tone(part_id: String) -> void:
	var tone := part_tone(part_id)
	_tone(float(tone["freq"]), float(tone["dur"]),
		float(tone["slide"]), String(tone["wave"]))


## Battle tones play through the one bank in UiSound;
## this scene keeps only its tables (part, state, pulse).
## Amplitude 0.275 is the old battle renderer's 9000.
func _tone(freq: float, dur: float, slide: float = 0.0,
		wave: String = "sine", volume_db: float = 0.0,
		music: bool = false) -> void:
	var sound = get_node_or_null("/root/UiSound")
	if sound:
		sound.play_tone(freq, dur, slide, wave, volume_db,
			0.275, music)


## Damage and heal numbers rise and fade. Reduce motion
## holds the number where it landed; the fade still reads,
## like the feed hearts. Pure, pinned by the suite.
static func floater_rise(reduce: bool = false) -> float:
	return 0.0 if reduce else 0.9


func _floater(at: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at + Vector3(0, 1.9, 0)
	label.font_size = 64
	label.pixel_size = 0.005
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 20
	label.modulate = color
	label.outline_size = 14
	_world.add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y",
		label.position.y + floater_rise(
			preload("res://src/settings_live.gd")
				.reduce_motion()), 0.85)
	tween.tween_property(label, "modulate:a", 0.0, 0.85)
	tween.chain().tween_callback(label.queue_free)


## The thrown net flies a real arc: ends meet the hands and the
## prey, the middle rides high. Pure math, pinned by the suite.
static func net_arc_point(from: Vector3, to: Vector3, t: float) -> Vector3:
	var lift := 0.9 + from.distance_to(to) * 0.25
	return from.lerp(to, t) + Vector3(0, sin(PI * clampf(t, 0.0, 1.0)) * lift, 0)


## The net beat as data, catalog pattern from unlock reveal:
## flight opens and spins, drape drops the dome over the
## prey, struggle shakes while the rim cinches in, reveal
## fades the cords as the card stamps. A failed net bounces
## off slack. Pure math, pinned by the suite.
static func net_pose(elapsed: float, captured: bool,
		reduce: bool = false) -> Dictionary:
	var pose := _net_pose_motion(elapsed, captured)
	# Reduce motion: no spin, struggle shake, or failed
	# bounce. The arc, drape, cinch, and fade still read;
	# movement is what the row removes, not feedback.
	if reduce:
		pose["spin"] = 0.0
		pose["shake"] = 0.0
		pose["bounce"] = 0.0
	return pose


static func _net_pose_motion(elapsed: float,
		captured: bool) -> Dictionary:
	var pose := {"phase": "flight", "open": 0.45, "drape": 0.0,
		"cinch": 0.0, "spin": 0.0, "alpha": 0.95, "shake": 0.0,
		"bounce": 0.0}
	if elapsed < 0.0:
		return pose
	if elapsed < 0.55:
		var k := elapsed / 0.55
		pose["open"] = 0.45 + 0.85 * sin(k * PI * 0.72)
		pose["spin"] = k * PI * 2.4
		return pose
	pose["spin"] = PI * 2.4
	if not captured:
		var bk := clampf((elapsed - 0.55) / 0.45, 0.0, 1.0)
		pose["phase"] = "bounce"
		pose["open"] = lerpf(1.22, 0.85, bk)
		pose["drape"] = 0.25 * (1.0 - bk)
		pose["bounce"] = sin(bk * PI)
		pose["spin"] += bk * PI * 0.8
		pose["alpha"] = 0.85 * (1.0 - bk)
		return pose
	if elapsed < 0.85:
		var dk := (elapsed - 0.55) / 0.30
		pose["phase"] = "drape"
		pose["open"] = lerpf(1.22, 1.05, dk)
		pose["drape"] = dk * dk * (3.0 - 2.0 * dk)
		pose["spin"] += dk * 0.7
		return pose
	pose["drape"] = 1.0
	pose["spin"] += 0.7
	if elapsed < 1.63:
		var sk := (elapsed - 0.85) / 0.78
		pose["phase"] = "struggle"
		pose["cinch"] = sk * sk * (3.0 - 2.0 * sk)
		pose["open"] = lerpf(1.05, 0.66, float(pose["cinch"]))
		pose["shake"] = sin(elapsed * 17.0) * 0.07 \
			* sin(sk * PI) * (1.0 - 0.6 * sk)
		pose["spin"] += 0.25 * sin(sk * PI)
		return pose
	var rk := clampf((elapsed - 1.63) / 0.42, 0.0, 1.0)
	pose["phase"] = "reveal"
	pose["cinch"] = 1.0
	pose["open"] = lerpf(0.66, 0.52, rk)
	pose["alpha"] = 0.95 * (1.0 - rk)
	return pose


## The reveal card stamp as data: slams in oversized,
## overshoots under, settles, holds, fades. The word
## NETTED lives on this card and nowhere on the field.
static func reveal_card_pose(elapsed: float,
		reduce: bool = false) -> Dictionary:
	# Reduce motion: the card holds at rest, no slam,
	# overshoot, or tilt; the fade still reads.
	if reduce:
		return {"scale": 1.0, "rot": 0.0,
			"alpha": 0.0 if elapsed < 0.0 else
				1.0 - clampf((elapsed - 1.25) / 0.45,
					0.0, 1.0)}
	var pose := {"scale": 1.6, "alpha": 0.0, "rot": -0.12}
	if elapsed < 0.0:
		return pose
	if elapsed < 0.16:
		var k := elapsed / 0.16
		pose["scale"] = lerpf(1.6, 0.94, k * k)
		pose["alpha"] = k
		pose["rot"] = lerpf(-0.12, -0.05, k)
		return pose
	if elapsed < 0.42:
		var k2 := (elapsed - 0.16) / 0.26
		pose["scale"] = 0.94 + 0.06 * sin(k2 * PI * 0.5) \
			+ 0.03 * sin(k2 * PI)
		pose["alpha"] = 1.0
		pose["rot"] = lerpf(-0.05, -0.035, k2)
		return pose
	pose["scale"] = 1.0
	pose["rot"] = -0.035
	pose["alpha"] = 1.0 - clampf((elapsed - 1.25) / 0.45, 0.0, 1.0)
	return pose


## A visible net with a body: weighted rim, dome rings and
## radial cords that arc spinning from thrower to prey,
## drape over it, cinch as it struggles, and fade into the
## reveal. A failed net bounces off pale and slack.
func _throw_net_visual(from: Vector3, to: Vector3,
		captured: bool) -> void:
	var net := Node3D.new()
	net.name = "NetArc"
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.35, 0.95) if captured \
		else Color(0.75, 0.75, 0.8, 0.85)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bead_mat := StandardMaterial3D.new()
	bead_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bead_mat.albedo_color = Color(1.0, 0.72, 0.20, 0.98) \
		if captured else Color(0.6, 0.6, 0.65, 0.9)
	bead_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Dome: rim, waist and crown rings.
	for ring_spec in [[0.58, 0.66, 0.0], [0.42, 0.48, 0.42],
			[0.20, 0.26, 0.74]]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = ring_spec[0]
		torus.outer_radius = ring_spec[1]
		ring.mesh = torus
		ring.position.y = ring_spec[2]
		ring.material_override = mat
		net.add_child(ring)
	# Radial cords rim to crown, plus cross cords in the rim.
	for i in range(6):
		var angle := TAU * float(i) / 6.0
		var cord := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.86, 0.035, 0.035)
		cord.mesh = box
		cord.material_override = mat
		cord.position = Vector3(0.31 * cos(angle), 0.37,
			0.31 * sin(angle))
		cord.rotation = Vector3(0, -angle, 0.92)
		net.add_child(cord)
	for angle in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
		var cross := MeshInstance3D.new()
		var cbox := BoxMesh.new()
		cbox.size = Vector3(1.18, 0.03, 0.03)
		cross.mesh = cbox
		cross.material_override = mat
		cross.rotation.y = angle
		net.add_child(cross)
	# Weighted rim beads: the drape has gravity.
	for i in range(8):
		var bead := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.075
		sphere.height = 0.15
		bead.mesh = sphere
		var ba := TAU * float(i) / 8.0
		bead.position = Vector3(0.62 * cos(ba), -0.03,
			0.62 * sin(ba))
		bead.material_override = bead_mat
		net.add_child(bead)
	var crown := MeshInstance3D.new()
	var csphere := SphereMesh.new()
	csphere.radius = 0.09
	csphere.height = 0.18
	crown.mesh = csphere
	crown.position.y = 0.80
	crown.material_override = bead_mat
	net.add_child(crown)
	net.position = from
	net.scale = Vector3(0.45, 0.16, 0.45)
	_world.add_child(net)
	var ground := Vector3(to.x, to.y - 0.72, to.z)
	var lift := 0.9 + from.distance_to(to) * 0.25
	_effect_trail(from, to, lift,
		Color(1.0, 0.85, 0.35) if captured \
			else Color(0.75, 0.75, 0.8), 6, 0.55)
	var total := 2.05 if captured else 1.0
	var reduce := preload("res://src/settings_live.gd") \
		.reduce_motion()
	var flight := create_tween()
	flight.tween_method(
		func(elapsed: float) -> void:
			if not is_instance_valid(net):
				return
			var pose := net_pose(elapsed, captured, reduce)
			var open := float(pose["open"])
			net.scale = Vector3(open,
				0.16 + 0.92 * float(pose["drape"]), open)
			net.rotation.y = float(pose["spin"])
			mat.albedo_color.a = float(pose["alpha"])
			bead_mat.albedo_color.a = minf(0.98,
				float(pose["alpha"]) + 0.03)
			if elapsed < 0.55:
				net.position = net_arc_point(from, to,
					elapsed / 0.55)
			elif captured:
				var drop := clampf((elapsed - 0.55) / 0.30,
					0.0, 1.0)
				net.position = to.lerp(ground,
					drop * drop) + Vector3(
					float(pose["shake"]), 0,
					float(pose["shake"]) * 0.6)
			else:
				var bk := float(pose["bounce"])
				net.position = ground + Vector3(0.55 * bk,
					0.75 + 0.65 * bk, 0.35 * bk)
				net.rotation.z = 0.5 * bk,
		0.0, total, total)
	flight.tween_callback(net.queue_free)


## The capture reveal ceremony: burst and ring on the body,
## the creature pops proud, and the card stamps in with its
## name, bloodline and emblem. Non-blocking, words on the
## card, never floating over the field.
func _capture_reveal(unit: Dictionary, at: Vector3) -> void:
	_big_beat("netted", at)
	var reduce := preload("res://src/settings_live.gd") \
		.reduce_motion()
	var reveal_count := burst_count(22, reduce)
	if reveal_count > 0:
		FX.burst(_world, at + Vector3(0, 1.0, 0),
			Color(1.0, 0.85, 0.35), reveal_count)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.67
	ring.mesh = torus
	var rmat := _effect_mat(Color(1.0, 0.84, 0.25), 0.95)
	ring.material_override = rmat
	ring.position = at + Vector3(0, 0.14, 0)
	_world.add_child(ring)
	var expand := create_tween()
	expand.set_parallel(true)
	# Reduce motion: the ring holds its size and only
	# fades, like the fusion ring keeps its gold.
	if not reduce:
		expand.tween_property(ring, "scale",
			Vector3(2.4, 1.0, 2.4), 0.65)
	expand.tween_property(rmat, "albedo_color:a", 0.0, 0.65)
	expand.chain().tween_callback(ring.queue_free)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var card := Panel.new()
	card.name = "CaptureRevealCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(card, 0.5, 0.30, 0.5, 0.30, -215, -95, 215, 95)
	Screen.wide(card, 0.5, 0.42, 0.5, 0.42, -215, -95, 215, 95)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.09, 0.26, 0.94)
	style.border_color = Color(1.0, 0.84, 0.25)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	card.add_theme_stylebox_override("panel", style)
	layer.add_child(card)
	var emblem_path := "res://assets/icons/emblem_%s.webp" \
		% String(unit.get("dominant", "kiln"))
	if ResourceLoader.exists(emblem_path):
		var emblem := TextureRect.new()
		emblem.texture = load(emblem_path)
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		place(emblem, 0, 0, 0, 0, 18, 18, 118, 118)
		card.add_child(emblem)
	var stamp := Label.new()
	stamp.text = "NETTED"
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.add_theme_font_size_override("font_size", 30)
	stamp.add_theme_color_override("font_color",
		Color(0.6, 1.0, 0.7))
	place(stamp, 0, 0, 1, 0, 125, 12, -12, 52)
	card.add_child(stamp)
	var name_label := Label.new()
	name_label.text = String(unit.get("name", "Creature"))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_size_override("font_size", 40)
	name_label.add_theme_color_override("font_color",
		Color(1.0, 0.94, 0.82))
	place(name_label, 0, 0, 1, 0, 125, 50, -12, 102)
	card.add_child(name_label)
	var sub := Label.new()
	sub.text = "%s, tier %d. Yours now." % [
		Bloodlines.display_name(String(unit.get("dominant",
			"kiln"))), int(unit.get("tier", 1))]
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_size_override("font_size", 19)
	sub.add_theme_color_override("font_color",
		Color(0.82, 0.85, 1.0))
	place(sub, 0, 0, 1, 0, 125, 104, -12, 140)
	card.add_child(sub)
	card.pivot_offset = Vector2(215, 95)
	var stamp_tween := create_tween()
	stamp_tween.tween_method(
		func(elapsed: float) -> void:
			if not is_instance_valid(card):
				return
			var pose := reveal_card_pose(elapsed, reduce)
			card.scale = Vector2.ONE * float(pose["scale"])
			card.rotation = float(pose["rot"])
			card.modulate.a = float(pose["alpha"]),
		0.0, 1.75, 1.75)
	stamp_tween.tween_callback(layer.queue_free)


## Every head and tail part shows itself, not just sounds like
## itself. Kind is the geometry: arc lob, beam, burst, ring,
## slash, streaks. Pure table, pinned by the suite: all twelve
## parts distinct, unknown parts get nothing.
static func part_effect(part_id: String) -> Dictionary:
	match part_id:
		"ember_lob":
			return {"kind": "arc", "color": Color(1.0, 0.45, 0.15), "dur": 0.42, "lift": 1.1,"trail": 6, "impact": "burst"}
		"vine_lash":
			return {"kind": "beam", "color": Color(0.35, 0.85, 0.35), "dur": 0.30, "lift": 0.0,"trail": 4, "impact": "slash"}
		"ram":
			return {"kind": "burst", "color": Color(0.85, 0.75, 0.55), "dur": 0.38, "lift": 0.0,"trail": 0, "impact": "ring"}
		"rend":
			return {"kind": "slash", "color": Color(0.95, 0.95, 1.0), "dur": 0.26, "lift": 0.0,"trail": 3, "impact": "slash"}
		"arc_beak":
			return {"kind": "beam", "color": Color(0.65, 0.85, 1.0), "dur": 0.18, "lift": 0.0,"trail": 5, "impact": "burst"}
		"bile_spit":
			return {"kind": "arc", "color": Color(0.55, 0.9, 0.3), "dur": 0.36, "lift": 0.7,"trail": 6, "impact": "splat"}
		"smoke_veil":
			return {"kind": "burst", "color": Color(0.7, 0.7, 0.75), "dur": 0.55, "lift": 0.0,"trail": 0, "impact": "cloud"}
		"pollen_puff":
			return {"kind": "burst", "color": Color(1.0, 0.85, 0.4), "dur": 0.48, "lift": 0.0,"trail": 5, "impact": "burst"}
		"upheave":
			return {"kind": "ring", "color": Color(0.8, 0.65, 0.4), "dur": 0.50, "lift": 0.0,"trail": 0, "impact": "ring"}
		"mark":
			return {"kind": "ring", "color": Color(1.0, 0.3, 0.3), "dur": 0.34, "lift": 0.0,"trail": 3, "impact": "ring"}
		"tailwind":
			return {"kind": "streaks", "color": Color(0.75, 0.95, 1.0), "dur": 0.40, "lift": 0.0,"trail": 4, "impact": "streaks"}
		"siphon":
			return {"kind": "beam", "color": Color(0.7, 0.4, 0.95), "dur": 0.46, "lift": 0.0,"trail": 5, "impact": "burst"}
	return {}


## A lobbed projectile rides its own arc, ends exact. Pure
## math, pinned by the suite like the net arc.
static func effect_arc_point(from: Vector3, to: Vector3,
		t: float, lift: float) -> Vector3:
	return from.lerp(to, clampf(t, 0.0, 1.0)) + Vector3(0,
		sin(PI * clampf(t, 0.0, 1.0)) * lift, 0)


func _effect_mat(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, alpha)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


## Trail motes left along a projectile path: small fading
## spheres dropped at fixed fractions of the flight, so a
## lob reads as travel, not teleport. Bounded count.
func _effect_trail(from: Vector3, to: Vector3, lift: float,
		color: Color, count: int, dur: float) -> void:
	# Reduce motion: motes rest at full size where the path
	# put them and only fade; no pop, no sink.
	var reduce := preload("res://src/settings_live.gd") \
		.reduce_motion()
	for i in range(count):
		var frac := float(i + 1) / float(count + 1)
		var mote := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.07
		sphere.height = 0.14
		mote.mesh = sphere
		var mat := _effect_mat(color, 0.55)
		mote.material_override = mat
		mote.position = effect_arc_point(from, to, frac, lift)
		mote.scale = Vector3.ONE if reduce \
			else Vector3.ONE * 0.2
		_world.add_child(mote, true)
		var pop := create_tween()
		pop.tween_interval(dur * frac)
		if not reduce:
			pop.tween_property(mote, "scale",
				Vector3.ONE, 0.06)
		pop.tween_property(mat, "albedo_color:a", 0.0, 0.30)
		if not reduce:
			pop.parallel().tween_property(mote, "position:y",
				mote.position.y - 0.18, 0.30)
		pop.tween_callback(mote.queue_free)


## Impact beat where the projectile lands: burst motes,
## ground ring, slash cross, splat disc, or smoke cloud.
## Shape differs per part, color never the only signal.
func _effect_impact(kind: String, at: Vector3,
		color: Color) -> void:
	# Reduce motion: the shape rests at a readable size
	# where it landed and only fades; no expansion, rise,
	# or fly-out. Slash already only fades.
	var reduce := preload("res://src/settings_live.gd") \
		.reduce_motion()
	var root := Node3D.new()
	root.name = "PartImpact"
	_world.add_child(root, true)
	var mat := _effect_mat(color, 0.9)
	match kind:
		"ring":
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.34
			torus.outer_radius = 0.46
			ring.mesh = torus
			ring.material_override = mat
			ring.position = at + Vector3(0, -0.45, 0)
			ring.scale = Vector3.ONE * (1.1 if reduce else 0.5)
			root.add_child(ring)
			var grow := create_tween()
			grow.set_parallel(true)
			if not reduce:
				grow.tween_property(ring, "scale",
					Vector3.ONE * 1.7, 0.38)
			grow.tween_property(mat, "albedo_color:a", 0.0, 0.38)
			grow.chain().tween_callback(root.queue_free)
		"splat":
			var disc := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.48
			cyl.height = 0.05
			disc.mesh = cyl
			disc.material_override = mat
			disc.position = at + Vector3(0, -0.55, 0)
			disc.scale = Vector3(0.85, 1.0, 0.85) if reduce \
				else Vector3(0.4, 1.0, 0.4)
			root.add_child(disc)
			var spread := create_tween()
			spread.set_parallel(true)
			if not reduce:
				spread.tween_property(disc, "scale",
					Vector3(1.25, 1.0, 1.25), 0.30)
			spread.tween_property(mat, "albedo_color:a", 0.0, 0.55)
			spread.chain().tween_callback(root.queue_free)
		"cloud":
			for i in range(5):
				var puff := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = 0.30
				sphere.height = 0.60
				puff.mesh = sphere
				puff.material_override = mat
				var angle := TAU * float(i) / 5.0
				puff.position = at + Vector3(
					cos(angle) * 0.30, 0.05 * float(i % 2),
					sin(angle) * 0.30)
				puff.scale = Vector3.ONE * (0.95 if reduce \
					else 0.5)
				root.add_child(puff)
				if not reduce:
					var billow := create_tween()
					billow.set_parallel(true)
					billow.tween_property(puff, "scale",
						Vector3.ONE * 1.35, 0.55)
					billow.tween_property(puff, "position:y",
						puff.position.y + 0.35, 0.55)
			var fade := create_tween()
			fade.tween_property(mat, "albedo_color:a", 0.0, 0.65)
			fade.tween_callback(root.queue_free)
		"slash":
			for i in range(2):
				var cut := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.95, 0.06, 0.06)
				cut.mesh = box
				cut.material_override = mat
				cut.position = at
				cut.rotation.z = 0.7 if i == 0 else -0.7
				root.add_child(cut)
			var fade2 := create_tween()
			fade2.tween_property(mat, "albedo_color:a", 0.0, 0.28)
			fade2.tween_callback(root.queue_free)
		_:
			for i in range(8):
				var mote := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = 0.08
				sphere.height = 0.16
				mote.mesh = sphere
				mote.material_override = mat
				var angle := TAU * float(i) / 8.0
				var out := at + Vector3(cos(angle) * 0.62,
					0.30 + 0.12 * float(i % 3),
					sin(angle) * 0.62)
				mote.position = out if reduce else at
				if reduce:
					mote.scale = Vector3.ONE * 0.6
				root.add_child(mote)
				if not reduce:
					var fly := create_tween()
					fly.set_parallel(true)
					fly.tween_property(mote, "position",
						out, 0.36)
					fly.tween_property(mote, "scale",
						Vector3.ONE * 0.25, 0.36)
			var fade3 := create_tween()
			fade3.tween_property(mat, "albedo_color:a", 0.0, 0.40)
			fade3.tween_callback(root.queue_free)


## The part's effect geometry, thrown from actor to target.
## Siphon drains, so its beam runs target to actor. Bursts,
## rings and slashes land on the target; a self-targeted tail
## still reads because the geometry sits on the creature.
func _part_effect_visual(part_id: String, from: Vector3,
		to: Vector3) -> void:
	var fx := part_effect(part_id)
	if fx.is_empty():
		return
	var kind := String(fx["kind"])
	var color: Color = fx["color"]
	var dur := float(fx["dur"])
	# Reduce motion: burst motes and the ring rest where
	# they read and only fade. The arc, beam, and streak
	# travel stays: it says who hit whom, like the net.
	var reduce := preload("res://src/settings_live.gd") \
		.reduce_motion()
	var root := Node3D.new()
	root.name = "PartEffect"
	# Force a readable unique name: a second effect in flight
	# must not collapse to an internal @Node3D@ name.
	_world.add_child(root, true)
	var mat := _effect_mat(color, 0.9)
	if kind in ["burst", "ring", "slash", "streaks"]:
		var land := create_tween()
		land.tween_interval(dur * 0.75)
		land.tween_callback(_effect_impact.bind(
			String(fx.get("impact", "burst")), to, color))
	match kind:
		"arc":
			var ball := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.17
			sphere.height = 0.34
			ball.mesh = sphere
			ball.material_override = mat
			ball.position = from
			root.add_child(ball)
			var lift := float(fx["lift"])
			_effect_trail(from, to, lift, color,
				int(fx.get("trail", 0)), dur)
			var flight := create_tween()
			flight.tween_method(
				func(t: float) -> void:
					if is_instance_valid(ball):
						ball.position = effect_arc_point(
							from, to, t, lift),
				0.0, 1.0, dur)
			flight.tween_callback(_effect_impact.bind(
				String(fx.get("impact", "burst")), to, color))
			flight.tween_property(mat, "albedo_color:a", 0.0, 0.12)
			flight.tween_callback(root.queue_free)
		"beam":
			var a := to if part_id == "siphon" else from
			var b := from if part_id == "siphon" else to
			var dir := b - a
			var beam := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.05
			cyl.bottom_radius = 0.05
			cyl.height = maxf(dir.length(), 0.05)
			beam.mesh = cyl
			beam.material_override = mat
			beam.position = (a + b) * 0.5
			if dir.length() > 0.01:
				beam.quaternion = Quaternion(Vector3.UP,
					dir.normalized())
			root.add_child(beam)
			_effect_trail(a, b, 0.12, color,
				int(fx.get("trail", 0)), dur)
			var hit := create_tween()
			hit.tween_interval(dur * 0.8)
			hit.tween_callback(_effect_impact.bind(
				String(fx.get("impact", "burst")), b, color))
			var fade := create_tween()
			fade.tween_property(mat, "albedo_color:a", 0.0, dur)
			fade.tween_callback(root.queue_free)
		"burst":
			for i in range(7):
				var mote := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = 0.09
				sphere.height = 0.18
				mote.mesh = sphere
				mote.material_override = mat
				var angle := TAU * float(i) / 7.0
				var out := to + Vector3(cos(angle) * 0.55,
					0.35 + 0.1 * float(i % 3), sin(angle) * 0.55)
				mote.position = out if reduce else to
				if reduce:
					mote.scale = Vector3.ONE * 0.6
				root.add_child(mote)
				if not reduce:
					var spread := create_tween()
					spread.set_parallel(true)
					spread.tween_property(mote, "position",
						out, dur)
					spread.tween_property(mote, "scale",
						Vector3.ONE * 0.3, dur)
			var fade := create_tween()
			fade.tween_property(mat, "albedo_color:a", 0.0, dur)
			fade.tween_callback(root.queue_free)
		"ring":
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.42
			torus.outer_radius = 0.52
			ring.mesh = torus
			ring.material_override = mat
			ring.position = to + Vector3(0, 0.15, 0) \
				if part_id == "mark" and reduce \
				else to + Vector3(0, 0.9, 0) \
				if part_id == "mark" else to
			ring.scale = Vector3.ONE * (1.0 if reduce else 0.5)
			root.add_child(ring)
			var drop := create_tween()
			drop.set_parallel(true)
			if not reduce:
				drop.tween_property(ring, "scale",
					Vector3.ONE * 1.5, dur)
				if part_id == "mark":
					drop.tween_property(ring, "position:y",
						to.y + 0.15, dur)
			drop.tween_property(mat, "albedo_color:a", 0.0, dur)
			drop.chain().tween_callback(root.queue_free)
		"slash":
			for i in range(3):
				var cut := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.85, 0.05, 0.05)
				cut.mesh = box
				cut.material_override = mat
				cut.position = to + Vector3(0,
					0.25 * float(i - 1), 0)
				cut.rotation.z = -0.7 + 0.25 * float(i)
				root.add_child(cut)
			var fade := create_tween()
			fade.tween_property(mat, "albedo_color:a", 0.0, dur)
			fade.tween_callback(root.queue_free)
		"streaks":
			for i in range(3):
				var gust := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.6, 0.04, 0.04)
				gust.mesh = box
				gust.material_override = mat
				var side := Vector3(0, 0.22 * float(i - 1), 0)
				gust.position = from + side
				if from.distance_to(to) > 0.01:
					gust.look_at_from_position(from + side,
						to + side, Vector3.UP)
					gust.rotate_object_local(Vector3.UP, PI / 2.0)
				root.add_child(gust)
				var blow := create_tween()
				blow.tween_property(gust, "position",
					to + side, dur)
			var fade := create_tween()
			fade.tween_property(mat, "albedo_color:a", 0.0, dur)
			fade.tween_callback(root.queue_free)


## A signature that fired gets its beat: ring flare grammar
## on the body, shape geometry in the signature color, gold
## crown glint on forbidden pairs, double ring on apex. No
## floating word; the think label and log carry the name.
## The core only reports signatures that actually did
## something, so this never celebrates a plain hit.
func _signature_tell(unit_id: String, sig_name: String) -> void:
	var body: Node3D = _bodies.get(unit_id)
	if body == null:
		return
	var spec := CreatureRig.signature_beat_spec(sig_name)
	if spec.is_empty():
		return
	if body.has_method("play_signature"):
		body.play_signature(sig_name)
	var color: Color = spec["color"]
	var dur := float(spec["dur"])
	var shape := String(spec["shape"])
	# Reduce motion: rings and shape geometry rest at a
	# readable size and only fade; no expansion, spin,
	# rise, snap, dive, or fly-out. Tone still reads.
	var reduce := preload("res://src/settings_live.gd") \
		.reduce_motion()
	var at := body.position
	var root := Node3D.new()
	root.name = "SignatureBeat"
	_world.add_child(root, true)
	var mat := _effect_mat(color, 0.92)
	var gold := _effect_mat(Color(1.0, 0.80, 0.28), 0.95)
	# Shared grammar: expanding ground ring, doubled on apex,
	# gold on forbidden. The eye learns one language.
	var rings := 2 if bool(spec["apex"]) else 1
	for r in range(rings):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.50 + 0.18 * r
		torus.outer_radius = 0.72 + 0.18 * r
		ring.mesh = torus
		ring.material_override = gold if bool(spec["forbidden"]) else mat
		ring.position = at + Vector3(0, 0.22 + 0.18 * r, 0)
		ring.scale = Vector3.ONE * (1.2 if reduce else 0.55)
		root.add_child(ring)
		if not reduce:
			var grow := create_tween()
			grow.set_parallel(true)
			grow.tween_property(ring, "scale",
				Vector3.ONE * (1.85 + 0.35 * r), dur)
			grow.tween_property(ring, "rotation:y",
				2.2 if r == 0 else -2.2, dur)
	# Shape geometry per signature family. Bounded motes,
	# halved phone counts, lifetimes inside the step clock.
	var motes := int(spec["motes"])
	match shape:
		"ignite_ring", "sprout_ring", "root_grip", "tar_drag", \
				"plate_lock", "alpha_ring":
			# Ground shapes: cones or shards around the ring,
			# sprouts lean out, plates stand, tar drags flat.
			for i in range(motes):
				var angle := TAU * float(i) / float(motes)
				var spike := MeshInstance3D.new()
				if shape in ["plate_lock", "tar_drag"]:
					var box := BoxMesh.new()
					box.size = Vector3(0.38, 0.60, 0.09) \
						if shape == "plate_lock" else \
						Vector3(0.55, 0.05, 0.16)
					spike.mesh = box
				else:
					var cone := CylinderMesh.new()
					cone.top_radius = 0.0
					cone.bottom_radius = 0.13
					cone.height = 0.72
					spike.mesh = cone
				spike.material_override = mat
				var radius := 0.62
				spike.position = at + Vector3(
					cos(angle) * radius,
					0.16 if shape != "tar_drag" else 0.05,
					sin(angle) * radius)
				spike.rotation.y = -angle
				spike.scale = Vector3.ONE * (0.9 if reduce \
					else 0.25)
				if reduce:
					spike.position = at + Vector3(
						cos(angle) * 0.8,
						0.24 if shape != "tar_drag" else 0.05,
						sin(angle) * 0.8)
				root.add_child(spike)
				if not reduce:
					var rise := create_tween()
					rise.set_parallel(true)
					rise.tween_property(spike, "scale",
						Vector3.ONE * 1.25, dur * 0.55)
					rise.tween_property(spike, "position",
						at + Vector3(cos(angle) * 0.95,
							0.30 if shape != "tar_drag" \
								else 0.05,
							sin(angle) * 0.95), dur)
		"arc_fan", "vine_snap":
			# Fan of thin arcs over the body, snapping open.
			for i in range(5):
				var arc := MeshInstance3D.new()
				var box2 := BoxMesh.new()
				box2.size = Vector3(1.30, 0.07, 0.07)
				arc.mesh = box2
				arc.material_override = mat
				arc.position = at + Vector3(0, 0.95, 0)
				arc.rotation = Vector3(0,
					TAU * float(i) / 5.0, 0.55)
				arc.scale = Vector3.ONE * (1.0 if reduce \
					else 0.3)
				root.add_child(arc)
				if not reduce:
					var snap := create_tween()
					snap.tween_property(arc, "scale",
						Vector3.ONE * 1.3, dur * 0.45)
					snap.tween_property(arc, "scale",
						Vector3.ONE * 0.9, dur * 0.55)
		"meteor_streak", "dive_streak", "snap_lunge", \
				"drain_stream":
			# One hero streak: falling, diving, lunging, or
			# draining back up into the wearer.
			var streak := MeshInstance3D.new()
			var box3 := BoxMesh.new()
			box3.size = Vector3(1.55, 0.15, 0.15)
			streak.mesh = box3
			streak.material_override = gold \
				if bool(spec["forbidden"]) else mat
			var from := at + Vector3(-1.15, 1.75, 0)
			var to := at + Vector3(0.25, 0.55, 0)
			if shape == "drain_stream":
				from = at + Vector3(1.25, 0.45, 0)
				to = at + Vector3(0, 0.95, 0)
			elif shape == "snap_lunge":
				from = at + Vector3(-0.45, 0.75, 0)
				to = at + Vector3(0.75, 0.70, 0)
			streak.position = from.lerp(to, 0.5) if reduce \
				else from
			if reduce:
				streak.scale = Vector3.ONE * 0.7
			streak.look_at_from_position(streak.position,
				to, Vector3.UP)
			streak.rotate_object_local(Vector3.UP, PI / 2.0)
			root.add_child(streak)
			if not reduce:
				var dive := create_tween()
				dive.tween_property(streak, "position", to,
					dur * 0.55)
				dive.tween_property(streak, "scale",
					Vector3.ONE * 0.4, dur * 0.45)
			_effect_trail(from, to, 0.05, color,
				mini(motes, 7), dur * 0.55)
		_:
			# Bursts, columns, clouds, blooms, haze, seeds:
			# motes with a family trajectory. Columns rise,
			# clouds billow wide, seeds scatter and fall,
			# haze drifts sideways, bubbles pop upward.
			for i in range(motes):
				var mote := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				var big := shape in ["gas_cloud", "haze_trail",
					"spore_puff"]
				sphere.radius = 0.26 if big else 0.12
				sphere.height = sphere.radius * 2.0
				mote.mesh = sphere
				mote.material_override = mat
				var angle2 := TAU * float(i) / float(motes)
				mote.position = at + Vector3(
					cos(angle2) * 0.30, 0.55,
					sin(angle2) * 0.30)
				mote.scale = Vector3.ONE * 0.4
				var out := at + Vector3(
					cos(angle2) * 0.85, 1.25,
					sin(angle2) * 0.85)
				if shape == "ember_column":
					out = at + Vector3(cos(angle2) * 0.35,
						1.95, sin(angle2) * 0.35)
				elif shape == "seed_scatter":
					out = at + Vector3(cos(angle2) * 1.15,
						0.12, sin(angle2) * 1.15)
				elif shape == "haze_trail":
					out = at + Vector3(-1.25,
						0.65 + 0.12 * float(i % 3),
						sin(angle2) * 0.55)
				elif shape == "drink_glow":
					out = at + Vector3(cos(angle2) * 0.18,
						0.85, sin(angle2) * 0.18)
				if reduce:
					mote.position = out
					mote.scale = Vector3.ONE * \
						(1.1 if big else 0.55)
				root.add_child(mote)
				if not reduce:
					var fly := create_tween()
					fly.set_parallel(true)
					fly.tween_property(mote, "position",
						out, dur)
					fly.tween_property(mote, "scale",
						Vector3.ONE * (1.5 if big else 0.7),
						dur)
	var fade := create_tween()
	fade.tween_interval(dur * 0.55)
	fade.tween_property(mat, "albedo_color:a", 0.0, dur * 0.45)
	fade.parallel().tween_property(gold, "albedo_color:a",
		0.0, dur * 0.45)
	fade.chain().tween_callback(root.queue_free)
	var pitch := 990.0
	match String(spec["family"]):
		"tile":
			pitch = 660.0
		"passive":
			pitch = 740.0
		"move", "storm":
			pitch = 880.0
	if bool(spec["forbidden"]):
		pitch = 1180.0
	_tone(pitch, 0.28, 420.0, "triangle")

func _animate_result(actor: String, result: Dictionary) -> void:
	var actor_unit := battle.unit(actor)
	match String(result.get("kind", "")):
		"head":
			_play_part_tone(String(actor_unit["parts"].get("head", "")))
		"tail":
			_play_part_tone(String(actor_unit["parts"].get("tail", "")))
		"net":
			_tone(880.0, 0.30, 500.0)
	# Movement sounds like the limbs doing it: one step per hex
	# the core says was really walked (advance and retreat had
	# no voice at all before this), capped so a long march does
	# not machine-gun. Holding ground stays silent, truthfully.
	var moved := int(result.get("moved_hexes", 0))
	if moved > 0:
		var limbs := String(actor_unit["parts"].get("limbs", ""))
		var steps := create_tween()
		for i in range(mini(moved, 6)):
			var step_tone := move_tone(limbs, i)
			steps.tween_callback(_tone.bind(
				float(step_tone["freq"]), float(step_tone["dur"]),
				float(step_tone["slide"]), String(step_tone["wave"]),
				-15.0))
			steps.tween_interval(0.14)
	var body: Node3D = _bodies.get(actor)
	var act_kind := String(result.get("kind", ""))
	if body and act_kind == "hold" and body.has_method("play_hold"):
		body.play_hold()
	if body and act_kind == "tail" and body.has_method("play_tail"):
		var tail_style := String(actor_unit["parts"].get("tail", ""))
		var tail_target_body: Node3D = _bodies.get(
			String(result.get("target", "")))
		var aim := Vector3.ZERO
		if tail_target_body:
			aim = body.to_local(tail_target_body.position)
		body.play_tail(tail_style, aim)
	elif body and body.has_method("play_attack") and act_kind in ["head", "net"]:
		var style := ""
		if act_kind == "head":
			style = String(actor_unit["parts"].get("head", ""))
		body.play_attack(style)
	var target_id := String(result.get("target", ""))
	var target_body: Node3D = _bodies.get(target_id)
	if body and target_body and act_kind in ["head", "tail"] \
			and bool(result.get("ok", false)):
		_part_effect_visual(
			String(actor_unit["parts"].get(act_kind, "")),
			body.position + Vector3(0, 0.85, 0),
			target_body.position + Vector3(0, 0.65, 0))
	if target_body and target_body.has_method("play_hit") and int(result.get("damage", 0)) > 0:
		target_body.play_hit(bool(result.get("crit", false)))
		_floater(target_body.position, "-%d" % int(result["damage"]), Color(1.0, 0.55, 0.4))
	if String(result.get("kind", "")) == "net" and target_body and body:
		var caught := bool(result.get("captured", false))
		_throw_net_visual(body.position + Vector3(0, 1.0, 0),
			target_body.position + Vector3(0, 0.8, 0), caught)
		var land := create_tween()
		if caught:
			# The prey stays visible and fights the net; the
			# verdict waits for the struggle to settle, with
			# two rattles while it thrashes, then the reveal
			# ceremony: proud pop, burst, card stamp.
			_capture_pending[target_id] = 2.75
			target_body.visible = true
			if target_body.has_method("play_capture_struggle"):
				target_body.play_capture_struggle()
			land.tween_interval(0.70)
			land.tween_callback(_tone.bind(210.0, 0.16, -90.0, "triangle"))
			land.tween_interval(0.38)
			land.tween_callback(_tone.bind(175.0, 0.16, -70.0, "triangle"))
			land.tween_interval(0.55)
			land.tween_callback(func() -> void:
				if is_instance_valid(target_body) \
						and target_body.has_method(
							"play_reveal_ceremony"):
					target_body.play_reveal_ceremony())
			land.tween_callback(_capture_reveal.bind(
				battle.unit(target_id), target_body.position))
			land.tween_callback(_tone.bind(1320.0, 0.25, 600.0))
		else:
			# Failed: the net bounces off slack, dull beat;
			# the Net button state says why.
			land.tween_interval(0.55)
			land.tween_callback(_tone.bind(320.0, 0.25, -300.0))
			land.tween_callback(_big_beat.bind("net_failed",
				target_body.position))
	# Buzz order climbs crit, break, down, so when one hit does
	# all three the longest pulse is the one the hand keeps.
	# No floating words for crit, break or down: the body
	# beat, the damage number and the burst carry it.
	if target_body and bool(result.get("crit", false)):
		_tone(1200.0, 0.12, -800.0)
		_big_beat("crit", target_body.position)
	if target_body and bool(result.get("broke", false)):
		if target_body.has_method("play_poise_break"):
			target_body.play_poise_break()
		_tone(300.0, 0.35, 900.0)
		_big_beat("poise_broken", target_body.position)
	if target_body and bool(result.get("target_down", false)):
		_tone(140.0, 0.45, -200.0)
		_big_beat("down", target_body.position)
	if target_body and int(result.get("healed", 0)) > 0:
		_floater(target_body.position, "+%d" % int(result["healed"]), Color(0.6, 1.0, 0.6))
		_tone(660.0, 0.25, 500.0)
	if target_body and int(result.get("cleansed", 0)) > 0:
		_floater(target_body.position + Vector3(0, 0.5, 0), "CLEANSED", Color(1.0, 0.85, 0.4))
	for event in result.get("signature_events", []):
		_signature_tell(String(event["unit"]), String(event["name"]))


func _step() -> void:
	var actor := battle.next_actor()
	if actor != "":
		var result: Dictionary = battle.act(actor)
		_animate_result(actor, result)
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
		(float(pos.x) + 0.5 * float(pos.y & 1)) * 0.97 - 10.42,
		0.34 * float(level),
		float(pos.y) * 0.84 - 7.98)


func _rebuild_world() -> void:
	for child in _world.get_children():
		_world.remove_child(child)
		child.queue_free()
	_bodies.clear()
	_body_moves.clear()
	_body_targets.clear()
	# FFT ground (Micheal's reference, 2026-12-25): terrain
	# fills the frame and continues past the field. No
	# mesa, no drop, no hexes outside. Dark grassland to
	# the horizon plate, patches and trees breaking it up.
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(140, 110)
	ground.mesh = ground_mesh
	ground.position = Vector3(0, -0.34, 0)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Palette.MEADOW_DEEP
	ground.material_override = ground_mat
	_world.add_child(ground)
	# Field edge melts into the continuing ground: a
	# gradient skirt past the outer hexes, no mesa line.
	StageEdges.dress(_world, "fight")
	var patch_rng := RandomNumberGenerator.new()
	patch_rng.seed = 31337
	for i in range(70):
		var px := patch_rng.randf_range(-34.0, 34.0)
		var pz := patch_rng.randf_range(-26.0, 26.0)
		if absf(px) < 11.5 and absf(pz) < 9.5:
			continue
		var patch := MeshInstance3D.new()
		var patch_mesh := CylinderMesh.new()
		patch_mesh.top_radius = patch_rng.randf_range(0.8, 2.4)
		patch_mesh.bottom_radius = patch_mesh.top_radius
		patch_mesh.height = 0.06
		patch_mesh.radial_segments = 9
		patch.mesh = patch_mesh
		patch.position = Vector3(px, -0.31, pz)
		var patch_mat := StandardMaterial3D.new()
		# Patches are ground stain, not discs: alpha lets
		# the meadow through so no hard coin edge draws.
		patch_mat.albedo_color = Color(
			Color(0.27, 0.42, 0.22).lerp(
				Color(0.36, 0.34, 0.24), patch_rng.randf()),
			0.55)
		patch_mat.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA
		patch.material_override = patch_mat
		_world.add_child(patch)
	for i in range(36):
		var tx := patch_rng.randf_range(-32.0, 32.0)
		var tz := patch_rng.randf_range(-24.0, 24.0)
		if absf(tx) < 12.5 and absf(tz) < 10.5:
			continue
		var trunk3 := MeshInstance3D.new()
		var trunk_mesh3 := CylinderMesh.new()
		trunk_mesh3.top_radius = 0.09
		trunk_mesh3.bottom_radius = 0.13
		trunk_mesh3.height = 0.8
		trunk3.mesh = trunk_mesh3
		trunk3.position = Vector3(tx, 0.05, tz)
		var tm3 := StandardMaterial3D.new()
		tm3.albedo_color = Color(0.36, 0.26, 0.17)
		trunk3.material_override = tm3
		_world.add_child(trunk3)
		var canopy3 := MeshInstance3D.new()
		var cone3 := CylinderMesh.new()
		cone3.top_radius = 0.0
		cone3.bottom_radius = patch_rng.randf_range(0.55, 0.95)
		cone3.height = patch_rng.randf_range(1.3, 2.1)
		canopy3.mesh = cone3
		canopy3.position = Vector3(tx, 1.15, tz)
		var cm3 := StandardMaterial3D.new()
		cm3.albedo_color = Color(0.17, 0.38, 0.19).darkened(
			patch_rng.randf() * 0.2)
		canopy3.material_override = cm3
		_world.add_child(canopy3)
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
			cliff_mat.albedo_color = Palette.CLIFF_EARTH.darkened(0.08 * float(level))
			cliff.material_override = cliff_mat
			cliff.name = "Cliff_%d_%d" % [x, y]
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
			mat.albedo_color = _tile_color(level, battle.fire_tiles().has(pos)).darkened(
				0.07 if (x + y) % 2 == 0 else 0.0)
			tile.material_override = mat
			tile.name = "Tile_%d_%d" % [x, y]
			_world.add_child(tile)
	# No decor on playable tiles. Trees, rocks, and bushes
	# used to scatter across the field corners and read as
	# units, cover, and clutter at phone size. Dressing
	# lives outside the field; tiles carry terrain only.
	for u in battle.units:
		# You fight as yourself, net coiled on the arm;
		# your creature stands beside you, one start.
		var body: Node3D
		if bool(u.get("player_avatar", false)):
			body = PlayerAvatar.build("fight")
		else:
			body = CreatureBody.build(u)
			body.scale = Vector3.ONE * 0.85
		_world.add_child(body)
		_bodies[u["id"]] = body
		# HP bar under the nameplate: dark track, side
		# color fill, gold then rose as it empties. The
		# number stays on the plate; this is the glance.
		var hp_bar := Node3D.new()
		hp_bar.name = "HpBar"
		hp_bar.position = Vector3(0, 1.40, 0)
		body.add_child(hp_bar)
		# Stable bars: opaque track behind, fill stepped
		# toward camera one priority above. Coplanar
		# quads at one priority flashed black as bodies
		# moved; spec in BattleRead.bar_spec.
		var bar_spec := BattleRead.bar_spec()
		for part in ["HpBg", "HpFill"]:
			var quad := MeshInstance3D.new()
			quad.name = part
			var qmesh := QuadMesh.new()
			qmesh.size = Vector2(0.78, 0.13) if part == "HpBg" \
				else Vector2(0.72, 0.09)
			quad.mesh = qmesh
			if part == "HpFill":
				quad.position.z = float(bar_spec["fill_z"])
			var qmat := StandardMaterial3D.new()
			qmat.shading_mode = \
				BaseMaterial3D.SHADING_MODE_UNSHADED
			qmat.transparency = \
				BaseMaterial3D.TRANSPARENCY_DISABLED
			qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			qmat.no_depth_test = true
			qmat.render_priority = int(bar_spec[
				"track_priority" if part == "HpBg"
				else "fill_priority"])
			qmat.albedo_color = bar_spec["track"]
			quad.material_override = qmat
			hp_bar.add_child(quad)
	# Fight start frames the actor, not empty west field:
	# target the acting unit with a look toward the foe
	# side, so NOW and the fight direction read at once.
	var start_actor: Dictionary = battle.unit(battle.next_actor())
	if not start_actor.is_empty():
		var at := hex_to_world(start_actor["pos"],
			battle.level_at(start_actor["pos"]))
		var toward := 2.4 if start_actor["team"] == "player" else -2.4
		_cam_target = Vector3(at.x + toward, 0, at.z)
		var view := get_viewport().get_visible_rect().size
		_cam_zoom = 1.12 if view.x > view.y else 1.35
		_apply_camera()
	_last_actor_id = battle.next_actor()
	_refresh()


func _part_name(unit: Dictionary, slot: String) -> String:
	var part_id := String(unit["parts"].get(slot, ""))
	return String(Bloodlines.part(part_id).get("name", slot.capitalize()))


## The foe Net would capture on tap, or empty. Core
## net_ready_foe is the window; warlord, empty hands,
## and already-moved-out-of-reach close it here so the
## button never promises a capture act() cannot pay.
func _net_ready_usable(actor: Dictionary) -> Dictionary:
	var ready := battle.net_ready_foe()
	if ready.is_empty() or actor.is_empty() or battle.nets <= 0:
		return {}
	if bool(ready.get("warlord", false)):
		return {}
	if bool(actor.get("moved_by_hand", false)) and Battle.dist(
			actor["pos"], ready["pos"]) > Battle.NET_REACH:
		return {}
	return ready


## Order buttons tell the truth: one actor, read once
## from the core clock, labels that actor only, enabled
## only when the order can fire. Capture buttons carry
## the exact next step in their state words. No hint
## bar, no log bar.
func _refresh_orders(actor_id: String = "") -> void:
	if _head_button == null:
		return
	if _exit_button != null:
		_order_title(_exit_button).text = "Map" \
			if battle.winner() != "" else "Retreat"
		_order_state(_exit_button).text = "leave fight"
	if _return_button != null:
		_return_button.text = "Return to Title" if _pending_node_id == "" else "Return to Map"
	if actor_id == "":
		actor_id = battle.next_actor()
	var actor: Dictionary = battle.unit(actor_id) if actor_id != "" else {}
	var player_turn: bool = not auto_mode and battle.winner() == "" \
		and not actor.is_empty() and actor["team"] == "player"
	_head_button.disabled = not player_turn
	_tail_button.disabled = not player_turn
	_wait_button.disabled = not player_turn
	var ready := battle.net_ready_foe()
	var ready_name := ""
	var ready_blocked := false
	if not ready.is_empty() and not bool(ready.get("warlord", false)):
		ready_name = String(ready["name"])
		ready_blocked = not actor.is_empty() \
			and bool(actor.get("moved_by_hand", false)) \
			and Battle.dist(actor["pos"], ready["pos"]) \
				> Battle.NET_REACH
	var selected: Dictionary = battle.unit(_selected_target) if _selected_target != "" else {}
	var selected_wild: bool = not selected.is_empty() \
		and bool(selected["wild"]) and battle.alive(selected) \
		and not bool(selected.get("warlord", false))
	var any_wild := false
	for u in battle.units:
		if bool(u.get("wild", false)) and battle.alive(u) \
				and not bool(u.get("warlord", false)):
			any_wild = true
	var capture := BattleRead.capture_state({
		"player_turn": player_turn,
		"nets": battle.nets,
		"ready_name": ready_name,
		"ready_blocked": ready_blocked,
		"selected_name": String(selected.get("name", "")),
		"selected_wild": selected_wild,
		"any_wild": any_wild,
	})
	_order_title(_net_button).text = "Net x%d" % battle.nets
	_net_button.disabled = not bool(capture["net_enabled"])
	_order_state(_net_button).text = String(capture["net_state"])
	_order_state(_wait_button).text = "end turn" \
		if player_turn else "not your turn"
	_order_state(_gambits_button).text = "edit lines"
	_order_state(_auto_button).text = "on" if auto_mode else "off"
	# Titles and faces from the NOW actor only, yours or
	# wild. Strike/Club can only ever mean You.
	var titles := BattleRead.order_titles(actor,
		_part_name(actor, "head") if not actor.is_empty() else "Head",
		_part_name(actor, "tail") if not actor.is_empty() else "Tail")
	_order_title(_head_button).text = String(titles["head"])
	_order_title(_tail_button).text = String(titles["tail"])
	var icon_px := BattleRead.SKILL_ICON_WIDE_PX \
		if _orders_wide else BattleRead.SKILL_ICON_PX
	if not actor.is_empty() and bool(actor.get("player_avatar", false)):
		# Your weapons, not creature parts: Strike is
		# your ember spear, Club your wooden club.
		_order_icon(_head_button).texture = IconSet.texture(
			IconSet.avatar_icon("strike"), icon_px)
		_order_icon(_tail_button).texture = IconSet.texture(
			IconSet.avatar_icon("club"), icon_px)
	elif not actor.is_empty():
		_order_icon(_head_button).texture = IconSet.texture(
			IconSet.part_icon(
				String(actor["parts"].get("head", "")),
				"head"), icon_px)
		_order_icon(_tail_button).texture = IconSet.texture(
			IconSet.part_icon(
				String(actor["parts"].get("tail", "")),
				"tail"), icon_px)
	# Skill why inside the button: plain effect, reach,
	# real numbers against the tapped target.
	if _why_head != null and _why_tail != null:
		if actor.is_empty() or battle.winner() != "":
			_why_head.text = ""
			_why_tail.text = ""
		elif bool(actor.get("player_avatar", false)):
			# Words match core: Strike is your ember lob,
			# Club is poise only. No Shove lie.
			var foe_txt := ""
			if not selected.is_empty() and battle.alive(selected) \
					and selected["team"] != actor["team"]:
				var d2 := Battle.dist(actor["pos"], selected["pos"])
				if d2 <= 4:
					var prev: Dictionary = battle.head_preview(
						actor, selected)
					if bool(prev["veil_miss"]):
						foe_txt = ", veil, will miss"
					else:
						foe_txt = ", %d dmg +%d poise, %s" % [
							int(prev["damage"]),
							int(roundf(float(prev["poise"]))),
							BattleRead.matchup_word(
								int(prev["matchup"]))]
						if int(prev["shield_absorbed"]) > 0:
							foe_txt += ", shield eats %d" \
								% int(prev["shield_absorbed"])
				else:
					foe_txt = ", out of reach"
			_why_head.text = "burn, reach 4" + foe_txt
			_why_tail.text = "poise only, no damage, reach 2"
		else:
			var head_id := String(actor["parts"].get("head", ""))
			var tail_id := String(actor["parts"].get("tail", ""))
			var head_reach := Bloodlines.head_reach(head_id)
			var tail_reach := Bloodlines.tail_reach(tail_id,
				String(actor.get("trait", "")))
			var tail_side := Battle.tail_side(tail_id)
			var foe_name := ""
			var foe_reach := false
			var foe_dmg := 0
			var foe_poise := 0.0
			var foe_matchup := 99
			var foe_note := ""
			var ally_name := ""
			var ally_reach := false
			if not selected.is_empty() and battle.alive(selected):
				var dist := Battle.dist(actor["pos"],
					selected["pos"])
				if selected["team"] != actor["team"]:
					foe_name = String(selected["name"])
					foe_reach = dist <= head_reach
					if foe_reach:
						var prev: Dictionary = \
							battle.head_preview(actor, selected)
						foe_dmg = int(prev["damage"])
						foe_poise = float(prev["poise"])
						foe_matchup = int(prev["matchup"])
						if bool(prev["veil_miss"]):
							foe_note = "veil"
						elif int(prev["shield_absorbed"]) > 0:
							foe_note = "shield eats %d" \
								% int(prev["shield_absorbed"])
				else:
					ally_name = String(selected["name"])
					ally_reach = dist <= tail_reach
			var tail_target := ally_name if tail_side == "ally" \
				else foe_name
			var tail_in := ally_reach if tail_side == "ally" \
				else (not foe_name.is_empty()
					and Battle.dist(actor["pos"],
						selected["pos"]) <= tail_reach
					if not selected.is_empty() else false)
			_why_head.text = BattleRead.skill_why("head",
				head_id, _part_name(actor, "head"), head_reach,
				"foe", foe_name, foe_reach, foe_dmg,
				foe_poise, foe_matchup, foe_note)
			_why_tail.text = BattleRead.skill_why(
				"tail", tail_id, _part_name(actor, "tail"),
				tail_reach, tail_side, tail_target,
				tail_in, 0, 0.0)
	# Net glows capture green exactly when tap captures.
	_net_button.modulate = Color(0.75, 1.0, 0.82) \
		if bool(capture["net_enabled"]) else Color.WHITE
	_paint_order_buttons()


## Painted hexes explain themselves (battle audit terrain
## remainder): an owner ring (gold yours, red theirs), a glyph
## per kind so overlaps all show, one pip per maker-turn left,
## and a tall crown when the tile never fades. Spec comes from
## the core; this only builds geometry.
func _build_tile_tells(pos: Vector2i, top: Vector3) -> void:
	var tells: Array = battle.tile_tells(pos)
	var spots := [Vector3(-0.27, 0, 0.18), Vector3(0.27, 0, 0.18),
		Vector3(0, 0, -0.30)]
	for i in range(tells.size()):
		var spec: Dictionary = Battle.tile_tell_spec(tells[i])
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.44 - 0.09 * float(i)
		torus.outer_radius = 0.50 - 0.09 * float(i)
		ring.mesh = torus
		var ring_mat := StandardMaterial3D.new()
		ring_mat.albedo_color = spec["ring"]
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = ring_mat
		ring.position = top + Vector3(0, 0.06 + 0.02 * float(i), 0)
		_tile_tell_layer.add_child(ring)
		var at: Vector3 = top + spots[i % spots.size()]
		match String(spec["glyph"]):
			"fire":
				_tell_mesh(CylinderMesh.new(), at + Vector3(0, 0.16, 0),
					Color(1.0, 0.45, 0.10), Vector3(0.13, 0.32, 0.13))
			"briar":
				for k in range(3):
					var thorn := _tell_mesh(CylinderMesh.new(),
						at + Vector3(-0.10 + 0.10 * float(k), 0.11, 0),
						Color(0.10, 0.30, 0.10), Vector3(0.07, 0.24, 0.07))
					thorn.rotation.z = -0.35 + 0.35 * float(k)
			"bog":
				_tell_mesh(CylinderMesh.new(), at + Vector3(0, 0.03, 0),
					Color(0.15, 0.55, 0.50), Vector3(0.20, 0.05, 0.20))
				_tell_mesh(SphereMesh.new(), at + Vector3(0.05, 0.10, 0),
					Color(0.45, 0.85, 0.75), Vector3(0.09, 0.09, 0.09))
		for p in range(int(spec["pips"])):
			_tell_mesh(SphereMesh.new(),
				at + Vector3(-0.08 + 0.16 * float(p), 0.34, 0),
				spec["ring"], Vector3(0.055, 0.055, 0.055))
		if bool(spec["crown"]):
			_tell_mesh(CylinderMesh.new(), at + Vector3(0, 0.42, 0),
				Color(1.0, 0.95, 0.70), Vector3(0.10, 0.30, 0.10))


func _tell_mesh(mesh: PrimitiveMesh, at: Vector3, color: Color,
		size: Vector3) -> MeshInstance3D:
	if mesh is CylinderMesh:
		var cyl := mesh as CylinderMesh
		cyl.top_radius = 0.0 if size.y > 0.10 else 0.5
		cyl.bottom_radius = 0.5
		cyl.height = 1.0
		cyl.radial_segments = 8
	elif mesh is SphereMesh:
		var sph := mesh as SphereMesh
		sph.radius = 0.5
		sph.height = 1.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = size
	node.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	_tile_tell_layer.add_child(node)
	return node


func _refresh() -> void:
	# Actor truth first (Micheal screenshot, 2026-12-26:
	# NOW Ember, buttons You). next_actor advances the
	# core clock; reading it after the queue sorted left
	# NOW stale while orders read the new actor. One
	# actor id feeds queue, card, plates, ring, buttons.
	var actor_id := battle.next_actor()
	var living: Array = battle.units.filter(
		func(u): return battle.alive(u))
	var order_ids: Array = BattleRead.queue_order(living, actor_id)
	var order: Array = []
	for oid in order_ids:
		order.append(battle.unit(String(oid)))
	if _ct_panel != null:
		# Icons only: face, side border, gold ring on the
		# actor, thin CT fill. You wear the cloak face.
		for child in _ct_panel.get_children():
			_ct_panel.remove_child(child)
			child.queue_free()
		var panel_w := maxf(_ct_panel.size.x - 16.0, 240.0)
		var shown := mini(order.size(), BattleRead.QUEUE_MAX)
		var chip_w := minf(BattleRead.chip_width(panel_w, shown), 76.0)
		var strip_x := 8.0 + maxf(panel_w - chip_w * float(shown), 0.0) / 2.0
		for idx in range(shown):
			var u: Dictionary = order[idx]
			var spec := BattleRead.strip_spec(idx,
				String(u["team"]))
			var chip := Panel.new()
			chip.name = "StripFace"
			chip.position = Vector2(strip_x + idx * chip_w + 2, 6)
			chip.size = Vector2(chip_w - 4, BattleRead.STRIP_H)
			var chip_style := StyleBoxFlat.new()
			chip_style.bg_color = spec["fill"]
			chip_style.border_color = spec["border"]
			chip_style.set_border_width_all(4 if bool(spec["ring"]) else 2)
			chip_style.set_corner_radius_all(10)
			chip.add_theme_stylebox_override("panel", chip_style)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_ct_panel.add_child(chip)
			var face := TextureRect.new()
			face.name = "StripIcon"
			face.texture = IconSet.texture(IconSet.unit_icon(u), 44)
			face.position = Vector2(chip_w / 2.0 - 24, 4)
			face.size = Vector2(40, 40)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = \
				TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_child(face)
			var ct_bg := ColorRect.new()
			ct_bg.color = Color(0, 0, 0, 0.45)
			ct_bg.position = Vector2(6, BattleRead.STRIP_H - 9)
			ct_bg.size = Vector2(chip_w - 16, 4)
			chip.add_child(ct_bg)
			var ct_fill := ColorRect.new()
			ct_fill.color = BattleRead.ACTOR if idx == 0 \
				else BattleRead.side_color(String(u["team"]))
			ct_fill.position = Vector2(6, BattleRead.STRIP_H - 9)
			ct_fill.size = Vector2((chip_w - 16) * clampf(
				float(u.get("ct", 0.0)) / 100.0, 0.0, 1.0), 4)
			chip.add_child(ct_fill)
	if not order.is_empty():
		var actor_card: Dictionary = order[0]
		var side_word := "Your turn" \
			if actor_card["team"] == "player" else "Wild turn"
		_card.text = "%s · %s" % [actor_card["name"], side_word]
		if _card_icon != null:
			_card_icon.texture = IconSet.texture(
				IconSet.unit_icon(actor_card), 48)
		if _card_hp_fill != null:
			var frac := BattleRead.hp_frac(
				float(actor_card["hp"]),
				float(actor_card["max_hp"]))
			_card_hp_fill.size.x = 270.0 * frac
			_card_hp_fill.color = BattleRead.hp_color(frac,
				String(actor_card["team"]))
		if _card_panel != null:
			var cs := _card_panel.get_theme_stylebox("panel") \
				as StyleBoxFlat
			if cs != null:
				cs.border_color = BattleRead.ACTOR \
					if actor_card["team"] == "player" \
					else BattleRead.WILD
	# Target card: the tapped foe in plain numbers.
	if _target_panel != null:
		var sel_card: Dictionary = battle.unit(_selected_target) \
			if _selected_target != "" else {}
		if sel_card.is_empty() or not battle.alive(sel_card):
			_target_panel.visible = false
		else:
			_target_panel.visible = true
			var ready_card := _net_ready_usable(
				battle.unit(actor_id))
			var net_ready: bool = not ready_card.is_empty() \
				and String(ready_card["id"]) == _selected_target \
				and not auto_mode \
				and String(battle.unit(actor_id).get(
					"team", "")) == "player"
			var actor_now: Dictionary = order[0] \
				if not order.is_empty() else {}
			var in_reach := false
			var dmg := 0
			var poise_hit := 0.0
			var card_matchup := 99
			var card_note := ""
			if not actor_now.is_empty():
				in_reach = Battle.dist(actor_now["pos"],
					sel_card["pos"]) <= Bloodlines.head_reach(
						String(actor_now["parts"].get("head", "")))
				if in_reach:
					var prev: Dictionary = \
						battle.head_preview(actor_now, sel_card)
					dmg = int(prev["damage"])
					poise_hit = float(prev["poise"])
					card_matchup = int(prev["matchup"])
					if bool(prev["veil_miss"]):
						card_note = "veil"
					elif int(prev["shield_absorbed"]) > 0:
						card_note = "shield eats %d" \
							% int(prev["shield_absorbed"])
			var flags_card := "CANNOT NET" \
				if bool(sel_card.get("warlord", false)) \
				else BattleRead.mini_word(sel_card)
			_target_label.text = "%s · %s%s\nHP %d/%d · Poise %d/%d\n%s" % [
				BattleRead.short_name(
					String(sel_card["name"]), 14),
				Bloodlines.display_name(
					String(sel_card.get("dominant", ""))),
				(" · " + flags_card) if flags_card != "" else "",
				sel_card["hp"],
				sel_card["max_hp"], int(sel_card["poise"]),
				int(sel_card["poise_max"]),
				BattleRead.preview_text(in_reach, dmg,
					poise_hit, net_ready,
					"Strike" if bool(actor_now.get(
						"player_avatar", false)) else "Head",
					card_matchup, card_note)]
			if _target_icon != null:
				_target_icon.texture = IconSet.texture(IconSet.unit_icon(sel_card), 48)
	if _range_overlay != null:
		_range_overlay.queue_free()
	_range_overlay = Node3D.new()
	_world.add_child(_range_overlay)
	if _tile_tell_layer != null:
		_tile_tell_layer.queue_free()
	_tile_tell_layer = Node3D.new()
	_world.add_child(_tile_tell_layer)
	if not order.is_empty() and battle.winner() == "":
		var actor: Dictionary = order[0]
		# Blue move tiles only, filled hex plus bright rim
		# so the reachable edge reads at phone size. Shown
		# only while a tap can walk: your actor, by hand,
		# not yet moved. Wild, Auto, and after the move
		# they promised a second walk tap refuses.
		var move_spec := BattleRead.tile_spec("move")
		var move_tiles: Dictionary = battle.reachable(actor) \
			if BattleRead.move_tiles_shown(actor, auto_mode) \
			else {}
		for pos in move_tiles:
			var tile := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.52
			mesh.bottom_radius = 0.52
			mesh.height = 0.07
			mesh.radial_segments = 6
			tile.mesh = mesh
			tile.position = hex_to_world(pos,
				battle.level_at(pos)) + Vector3(0, 0.05, 0)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = move_spec["fill"]
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tile.material_override = mat
			_range_overlay.add_child(tile)
			var rim := MeshInstance3D.new()
			var rim_mesh := TorusMesh.new()
			rim_mesh.inner_radius = 0.50
			rim_mesh.outer_radius = 0.56
			rim_mesh.rings = 6
			rim_mesh.ring_segments = 4
			rim.mesh = rim_mesh
			rim.position = tile.position + Vector3(0, 0.02, 0)
			var rim_mat := StandardMaterial3D.new()
			rim_mat.albedo_color = move_spec["edge"]
			rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rim.material_override = rim_mat
			_range_overlay.add_child(rim)
		# Attack reads on the foe, never as tile wash: a
		# flat rose diamond under every foe the actor can
		# Head right now. Net window keeps its green ring.
		if actor["team"] == "player" and not auto_mode:
			var reach := Bloodlines.head_reach(
				String(actor["parts"].get("head", "")))
			var atk_spec := BattleRead.tile_spec("attack")
			for foe in battle.units:
				if foe["team"] == actor["team"] \
						or not battle.alive(foe):
					continue
				if Battle.dist(actor["pos"], foe["pos"]) > reach:
					continue
				var diamond := MeshInstance3D.new()
				var dmesh := CylinderMesh.new()
				dmesh.top_radius = 0.0
				dmesh.bottom_radius = 0.34
				dmesh.height = 0.10
				dmesh.radial_segments = 4
				diamond.mesh = dmesh
				diamond.rotation.y = PI / 4.0
				diamond.position = hex_to_world(foe["pos"],
					battle.level_at(foe["pos"])) \
					+ Vector3(0, 0.10, 0)
				var dmat := StandardMaterial3D.new()
				dmat.albedo_color = atk_spec["fill"]
				dmat.shading_mode = \
					BaseMaterial3D.SHADING_MODE_UNSHADED
				diamond.material_override = dmat
				_range_overlay.add_child(diamond)
	# Terrain state shows in place: fire, briar, bog recolor, and
	# a raised hex (Upheave) grows its cliff and tile to the new
	# level instead of lying flat under a floating creature.
	for y in range(battle.grid_h):
		for x in range(battle.grid_w):
			var pos := Vector2i(x, y)
			var tile := _world.get_node_or_null("Tile_%d_%d" % [x, y])
			if tile == null:
				continue
			var kind := ""
			if battle.fire_tiles().has(pos):
				kind = "fire"
			elif battle.briar_tiles().has(pos):
				kind = "briar"
			elif battle.bog_tiles().has(pos):
				kind = "bog"
			var color := BattleRead.terrain_color(
				battle.level_at(pos), kind)
			if (pos.x + pos.y) % 2 == 0:
				color = color.darkened(0.06)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			tile.material_override = mat
			var top := hex_to_world(pos, battle.level_at(pos))
			tile.position = Vector3(top.x, top.y - 0.02, top.z)
			var cliff := _world.get_node_or_null("Cliff_%d_%d" % [x, y]) as MeshInstance3D
			if cliff != null and cliff.mesh is CylinderMesh:
				var cliff_mesh := cliff.mesh as CylinderMesh
				cliff_mesh.height = 0.30 + 0.34 * float(battle.level_at(pos))
				cliff.position = Vector3(top.x, top.y - cliff_mesh.height / 2.0, top.z)
			_build_tile_tells(pos, top)
	for u in battle.units:
		var body: Node3D = _bodies.get(u["id"])
		if body == null:
			continue
		body.visible = not bool(u["captured"]) or _capture_pending.has(u["id"])
		# Heart over a stunned wild foe: net it now.
		CreatureBody.apply_keep_tell(body,
			bool(u.get("wild", false))
			and int(u.get("stun_turns", 0)) > 0
			and not bool(u.get("warlord", false)))
		CreatureBody.apply_status_tells(body, u["statuses"],
			int(u["stun_turns"]) > 0 or bool(u["ko"]))
		var poison_stacks := 0
		if u["statuses"].has("poison"):
			poison_stacks = int(u["statuses"]["poison"]["stacks"])
		CreatureBody.apply_state_tells(body,
			int(u.get("heat_stacks", 0)), int(u.get("shield", 0)),
			poison_stacks)
			# The net window reads on the field: gold ring over
		# exactly the foe net_ready_foe names, pulse urgency
		# from its remaining stun. Same truth as the button.
		var ready_foe := battle.net_ready_foe()
		CreatureBody.apply_net_window(body,
			not ready_foe.is_empty()
				and String(ready_foe["id"]) == String(u["id"])
				and battle.nets > 0,
			int(u["stun_turns"]))
		if body.has_method("set_poise_stress"):
			var poise_max := float(u["poise_max"])
			body.set_poise_stress(
				float(u["poise"]) / poise_max
				if poise_max > 0.0 else 0.0)
		CreatureBody.apply_hide_tell(body,
			String(u["parts"].get("hide", "")),
			battle.hide_passive_active(u))
		var level := battle.level_at(u["pos"])
		var target: Vector3 = hex_to_world(u["pos"], level) + Vector3(0, 0.03, 0)
		if body.position == Vector3.ZERO:
			body.position = target
		elif _body_targets.get(u["id"], target) != target:
			# A new hex: start the timed move from wherever
			# the body stands, departure splat under it.
			var limbs_id := String(u["parts"].get("limbs", ""))
			var dist := body.position.distance_to(target)
			if dist > 0.05 and body.visible:
				_body_moves[u["id"]] = {
					"from": body.position, "to": target,
					"t": 0.0,
					"dur": CreatureRig.move_duration(limbs_id, dist),
					"bloodline": String(u.get("dominant", "")),
					"limbs": limbs_id}
				_move_splat(String(u.get("dominant", "")),
					limbs_id, body.position, false)
		_body_targets[u["id"]] = target
		# Facing is an axial hex direction; the core owns the
		# geometry, the scene only turns it into a rotation.
		var facing_cart: Vector2 = Battle.facing_cartesian(u["facing"])
		body.rotation.y = -atan2(facing_cart.y, facing_cart.x)
		if body.has_method("set_state"):
			var next_state := "ko" if (u["ko"] or u["dead"]) else ("stun" if int(u["stun_turns"]) > 0 else "idle")
			var prev_state := String(_body_states.get(u["id"], ""))
			if prev_state != "" and prev_state != next_state and body.visible:
				_state_sound(prev_state, next_state)
			_body_states[u["id"]] = next_state
			body.set_state(next_state)
		var plate := body.get_node_or_null("Nameplate") as Label3D
		if plate:
			# Declutter law: full plate only for actor,
			# tapped target, net-ready foe. Everyone else
			# minimal, side HP bar and poise pips below
			# plus at most one short state word, so a
			# cluster never stacks name text.
			var ready_plate := battle.net_ready_foe()
			var mode := BattleRead.plate_mode(
				String(u["id"]) == actor_id,
				String(u["id"]) == _selected_target,
				not ready_plate.is_empty()
					and String(ready_plate["id"])
						== String(u["id"]))
			var flags := BattleRead.status_words(u)
			if mode == "full":
				var trait_id := String(u.get("trait", ""))
				if trait_id != "":
					flags = (flags + " · " if flags != "" else "") \
						+ Bloodlines.display_name(
							trait_id).to_upper()
				plate.text = "%s %d/%d" % [u["name"],
					u["hp"], u["max_hp"]]
				if flags != "":
					plate.text += "\n" + flags
			else:
				plate.text = BattleRead.mini_word(u)
			var pspec := BattleRead.plate_spec(
				String(u["team"]),
				String(u["id"]) == actor_id,
				String(u["id"]) == _selected_target,
				flags != "")
			plate.modulate = BattleRead.NET_READY \
				if plate.text == "NET IT" \
				else pspec["modulate"]
			plate.outline_modulate = pspec["outline"]
			var pscale := float(pspec["scale"]) \
				if mode == "full" else 0.92
			plate.scale = Vector3(pscale, pscale, pscale)
			plate.position.y = 1.86 if mode == "full" \
				and flags != "" else 1.66
		var hp_bar := body.get_node_or_null("HpBar") as Node3D
		if hp_bar:
			hp_bar.visible = body.visible \
				and not bool(u["ko"]) and not bool(u["dead"])
			var fill := hp_bar.get_node_or_null("HpFill") \
				as MeshInstance3D
			if fill:
				var frac := BattleRead.hp_frac(
					float(u["hp"]), float(u["max_hp"]))
				fill.scale.x = maxf(frac, 0.001)
				fill.position.x = -0.36 * (1.0 - frac)
				(fill.material_override as StandardMaterial3D) \
					.albedo_color = BattleRead.hp_color(frac,
						String(u["team"]))
			hp_bar.global_rotation.y = atan2(_cam_offset.x,
				_cam_offset.z)
		CreatureBody.apply_poise_tell(body, float(u["poise"]),
			float(u["poise_max"]), int(u["stun_turns"]) > 0)
		# Facing turns the body; the pip row answers to the
		# camera instead, which only pans and zooms, so one
		# fixed yaw keeps the row readable from every facing.
		var poise_tell := body.get_node_or_null("PoiseTell") as Node3D
		if poise_tell:
			poise_tell.scale = Vector3(1.45, 1.45, 1.45)
			poise_tell.global_rotation.y = atan2(_cam_offset.x,
				_cam_offset.z)
	# Target wears four rose corner brackets and a dotted
	# aim arc from the actor. Shape, not another gold ring:
	# gold is the actor, brackets are the chosen foe.
	if _target_brackets == null:
		_target_brackets = Node3D.new()
		for corner in [Vector2(-1, -1), Vector2(1, -1),
				Vector2(-1, 1), Vector2(1, 1)]:
			for arm in [Vector2(1, 0), Vector2(0, 1)]:
				var tick := MeshInstance3D.new()
				var tick_mesh := BoxMesh.new()
				tick_mesh.size = Vector3(0.30, 0.07, 0.09) \
					if arm.x > 0.0 else Vector3(0.09, 0.07, 0.30)
				tick.mesh = tick_mesh
				tick.position = Vector3(
					corner.x * (0.62 - 0.11 * arm.x), 0,
					corner.y * (0.62 - 0.11 * arm.y))
				var tick_mat := StandardMaterial3D.new()
				tick_mat.albedo_color = BattleRead.TARGET
				tick_mat.shading_mode = \
					BaseMaterial3D.SHADING_MODE_UNSHADED
				tick_mat.no_depth_test = true
				tick.material_override = tick_mat
				_target_brackets.add_child(tick)
		_world.add_child(_target_brackets)
	if _target_arc != null:
		_target_arc.queue_free()
	_target_arc = Node3D.new()
	_world.add_child(_target_arc)
	if _selected_target != "":
		var sel := battle.unit(_selected_target)
		if sel.is_empty() or not battle.alive(sel):
			_selected_target = ""
			_target_brackets.visible = false
		else:
			_target_brackets.visible = true
			_target_brackets.position = hex_to_world(
				sel["pos"], battle.level_at(sel["pos"])) \
				+ Vector3(0, 0.14, 0)
			var arc_actor: Dictionary = battle.unit(actor_id)
			if not arc_actor.is_empty() \
					and String(arc_actor["id"]) != _selected_target:
				var from := hex_to_world(arc_actor["pos"],
					battle.level_at(arc_actor["pos"])) \
					+ Vector3(0, 0.85, 0)
				var to := hex_to_world(sel["pos"],
					battle.level_at(sel["pos"])) \
					+ Vector3(0, 0.85, 0)
				for i in range(1, 10):
					var t := float(i) / 10.0
					var dot := MeshInstance3D.new()
					var dot_mesh := SphereMesh.new()
					dot_mesh.radius = 0.045 + 0.03 * t
					dot_mesh.height = dot_mesh.radius * 2.0
					dot.mesh = dot_mesh
					dot.position = from.lerp(to, t) \
						+ Vector3(0, sin(t * PI) * 0.55, 0)
					var dot_mat := StandardMaterial3D.new()
					dot_mat.albedo_color = BattleRead.TARGET
					dot_mat.shading_mode = \
						BaseMaterial3D.SHADING_MODE_UNSHADED
					dot_mat.no_depth_test = true
					dot.material_override = dot_mat
					_target_arc.add_child(dot)
	else:
		_target_brackets.visible = false
	# Actor marker: gold double ring plus a bobbing
	# chevron over the plate, same actor the queue, card,
	# and orders read. Gold says NOW.
	_actor_ring_id = actor_id
	var actor_spec := actor_ring_spec(
		String(battle.unit(_actor_ring_id).get("team", ""))) \
		if _actor_ring_id != "" else {}
	if actor_spec.is_empty():
		if _actor_ring:
			_actor_ring.visible = false
		if _actor_ring_outer:
			_actor_ring_outer.visible = false
		if _actor_chevron:
			_actor_chevron.visible = false
	else:
		if _actor_ring == null:
			_actor_ring = MeshInstance3D.new()
			var actor_torus := TorusMesh.new()
			actor_torus.inner_radius = float(actor_spec["inner"])
			actor_torus.outer_radius = float(actor_spec["outer"])
			_actor_ring.mesh = actor_torus
			_actor_ring_mat = StandardMaterial3D.new()
			_actor_ring_mat.shading_mode = \
				BaseMaterial3D.SHADING_MODE_UNSHADED
			_actor_ring.material_override = _actor_ring_mat
			_world.add_child(_actor_ring)
			_actor_ring_outer = MeshInstance3D.new()
			var outer_torus := TorusMesh.new()
			outer_torus.inner_radius = 0.92
			outer_torus.outer_radius = 1.0
			_actor_ring_outer.mesh = outer_torus
			var outer_mat := StandardMaterial3D.new()
			outer_mat.shading_mode = \
				BaseMaterial3D.SHADING_MODE_UNSHADED
			outer_mat.transparency = \
				BaseMaterial3D.TRANSPARENCY_ALPHA
			_actor_ring_outer.material_override = outer_mat
			_world.add_child(_actor_ring_outer)
			_actor_chevron = MeshInstance3D.new()
			var chev_mesh := CylinderMesh.new()
			chev_mesh.top_radius = 0.0
			chev_mesh.bottom_radius = 0.24
			chev_mesh.height = 0.34
			chev_mesh.radial_segments = 4
			_actor_chevron.mesh = chev_mesh
			_actor_chevron.rotation.x = PI
			_actor_chevron.rotation.y = PI / 4.0
			var chev_mat := StandardMaterial3D.new()
			chev_mat.albedo_color = BattleRead.ACTOR
			chev_mat.shading_mode = \
				BaseMaterial3D.SHADING_MODE_UNSHADED
			chev_mat.no_depth_test = true
			chev_mat.render_priority = 11
			_actor_chevron.material_override = chev_mat
			_world.add_child(_actor_chevron)
		_actor_ring_mat.albedo_color = BattleRead.ACTOR
		(_actor_ring_outer.material_override \
			as StandardMaterial3D).albedo_color = Color(
			BattleRead.side_color(String(
				battle.unit(_actor_ring_id)["team"])), 0.85)
		var actor_unit := battle.unit(_actor_ring_id)
		var actor_at := hex_to_world(actor_unit["pos"],
			battle.level_at(actor_unit["pos"]))
		_actor_ring.position = actor_at + Vector3(0, 0.09, 0)
		_actor_ring.visible = true
		_actor_ring_outer.position = actor_at + Vector3(0, 0.07, 0)
		_actor_ring_outer.visible = true
		_actor_chevron.position = actor_at + Vector3(0, 2.35, 0)
		_actor_chevron.visible = true
	_refresh_orders(actor_id)
	# Turn change: if the new actor sits outside the calm
	# center, glide the camera to them. Fast, small, and
	# only on change, so player pan is never fought.
	if _actor_ring_id != "" and _actor_ring_id != _last_actor_id:
		_last_actor_id = _actor_ring_id
		var actor_body2: Node3D = _bodies.get(_actor_ring_id)
		var actor_unit2: Dictionary = battle.unit(_actor_ring_id)
		if actor_body2 != null and _camera != null \
				and not actor_unit2.is_empty():
			var actor_home := hex_to_world(actor_unit2["pos"],
				battle.level_at(actor_unit2["pos"]))
			var screen := _camera.unproject_position(
				actor_home + Vector3(0, 0.7, 0))
			var view := get_viewport().get_visible_rect().size
			if screen.x < view.x * 0.18 or screen.x > view.x * 0.82 \
					or screen.y < view.y * 0.24 \
					or screen.y > view.y * 0.72:
				var goal := Vector3(actor_home.x, 0,
					actor_home.z)
				if preload("res://src/settings_live.gd") \
						.reduce_motion():
					_cam_target = goal
					_apply_camera()
				else:
					var glide := create_tween()
					glide.tween_method(
						func(v: Vector3) -> void:
							_cam_target = v
							_apply_camera(),
						_cam_target, goal, 0.38) \
						.set_trans(Tween.TRANS_CUBIC) \
						.set_ease(Tween.EASE_OUT)
	var winner := battle.winner()
	if winner != "" and _victory_panel and not _victory_panel.visible:
		var captured := 0
		for u in battle.units:
			if bool(u["captured"]):
				captured += 1
		_victory_label.text = BattleRead.victory_text(
			winner, captured, _gambits_locked_at_start,
			_battle_xp, _battle_level_ups)
		_victory_panel.visible = true
		if winner == "player":
			# The standing squad hops, staggered, never in
			# lockstep; the knocked out rest through it.
			var hop_idx := 0
			for u in battle.units:
				if u["team"] != "player" or u["ko"] or u["dead"]:
					continue
				var winner_body: Node3D = _bodies.get(u["id"])
				if winner_body and winner_body.has_method("play_victory_hop"):
					winner_body.play_victory_hop(0.16 * float(hop_idx))
					hop_idx += 1
			for note in fanfare_notes():
				if float(note["delay"]) <= 0.0:
					_tone(float(note["freq"]),
						float(note["dur"]),
						float(note["slide"]),
						String(note["wave"]), 0.0, true)
				else:
					var fanfare := create_tween()
					fanfare.tween_interval(
						float(note["delay"]))
					fanfare.tween_callback(_tone.bind(
						float(note["freq"]),
						float(note["dur"]),
						float(note["slide"]),
						String(note["wave"]), 0.0, true))
	_title.text = "Nets %d%s" % [
		battle.nets,
		"  Squad wins." if winner == "player" else ("  Wild wins." if winner == "wild" else "")]
