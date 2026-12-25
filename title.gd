extends Node3D
## The front door. The painted plate is the title screen:
## art full frame, clean menu over it, nothing standing in
## front of the painting. Buttons come from the Hero3D
## ui_kit addon, same toolbox as everything else.

const Screen = preload("res://src/screen_scale.gd")
const Backdrop = preload("res://src/backdrop.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const TitleBorder = preload("res://addons/title_border/title_border.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")
const Settings = preload("res://src/settings.gd")

var _how_panel: PanelContainer
var _confirm_panel: PanelContainer
var _dim: ColorRect
var _pause = PauseToolkit.new()
var _settings_panel: PanelContainer

## Reference portrait frame; stretch aspect is expand, so the
## canvas can grow past 720x1280. Title controls anchor to
## their edges and center, identical at the reference size.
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


## Android Back: close the open panel first; at the root
## it saves and quits, the way the platform expects.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if (_how_panel != null and _how_panel.visible) \
			or (_confirm_panel != null and _confirm_panel.visible) \
			or (_settings_panel != null and _settings_panel.visible):
		_show_panel(null)
		return
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.empire_live:
		gs.save_game()
	get_tree().quit()


func _build_stage() -> void:
	# Art only. The plate carries the Spire, the sky, and
	# the mood; no stage, no arc, nothing in front of it.
	Backdrop.install(self, "title")
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_color = Color(0.10, 0.09, 0.24)
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	add_child(camera)


func _build_ui() -> void:
	var kit := UiKit.new({"preset": "dark"})
	var layer := CanvasLayer.new()
	add_child(layer)
	# Toolbox title_border frames the front door: gold vine and
	# indigo gems over the arc, under every control and modal.
	# Pure draw, eats no taps; layout already lives inside it.
	var border = TitleBorder.new()
	border.name = "TitleBorder"
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.inset = 16.0
	border.gold = Color(0.95, 0.78, 0.35)
	border.gold_dark = Color(0.55, 0.40, 0.14)
	border.gold_light = Color(0.98, 0.88, 0.55)
	border.leaf = Color(0.22, 0.52, 0.42)
	border.leaf_dark = Color(0.10, 0.30, 0.26)
	border.leaf_light = Color(0.45, 0.78, 0.62)
	border.gem = Color(0.42, 0.36, 0.92)
	border.gem_dark = Color(0.24, 0.20, 0.58)
	border.gem_light = Color(0.72, 0.68, 1.0)
	layer.add_child(border)
	var title := kit.label("FORBIDDEN\nBLOODLINES", {"size": "title"})
	place(title, 0.0, 0.0, 1.0, 0.0, 40, 56, -40, 236)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.55))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	# Landscape: title and menu take the left, the painted
	# Spire keeps the right half of the frame.
	Screen.wide(title, 0, 0, 0, 0, 52, 36, 720, 200)
	layer.add_child(title)
	var subtitle := kit.label("Capture. Work. Fuse. Overthrow the Spire.", {})
	place(subtitle, 0.0, 0.0, 1.0, 0.0, 40, 248, -40, 292)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 29)
	subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	subtitle.add_theme_constant_override("shadow_offset_x", 2)
	subtitle.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(subtitle, 0, 0, 0, 0, 56, 218, 720, 260)
	layer.add_child(subtitle)
	var gs = get_node_or_null("/root/GameState")
	var has_save := FileAccess.file_exists("user://forbidden_bloodlines_save.json")
	var menu: Array = []
	if has_save:
		var cont_label := "Continue"
		if gs != null and gs.expedition != null:
			cont_label = "Continue: Day %d, %d creatures" % [gs.expedition.day, gs.roster().size()]
		var cont := kit.button(cont_label, {"variant": "primary"})
		cont.add_theme_font_size_override("font_size", 29)
		cont.pressed.connect(func() -> void:
			get_tree().change_scene_to_file("res://expedition.tscn"))
		menu.append(cont)
	var new_game := kit.button("New Game", {"variant": "primary" if not has_save else "default"})
	new_game.add_theme_font_size_override("font_size", 34)
	new_game.pressed.connect(func() -> void:
		if has_save:
			_show_panel(_confirm_panel)
		else:
			_start_new())
	menu.append(new_game)
	var how := kit.button("How to Play", {})
	how.add_theme_font_size_override("font_size", 32)
	how.pressed.connect(func() -> void: _show_panel(_how_panel))
	menu.append(how)
	var watch := kit.button("Watch Endgame", {"variant": "ghost"})
	watch.add_theme_font_size_override("font_size", 27)
	watch.pressed.connect(func() -> void:
		var gs2 = get_node_or_null("/root/GameState")
		if gs2 != null:
			gs2.set_meta("watch_endgame", true)
			gs2.pending_battle = {}
		get_tree().change_scene_to_file("res://main.tscn"))
	menu.append(watch)
	# One stack, both orientations. Portrait rides the
	# bottom center; landscape rides the left under the
	# title. Last button is the small ghost, sized down.
	var heights := [84.0, 84.0, 76.0, 60.0]
	var bottom := -80.0
	for i in range(menu.size() - 1, -1, -1):
		var b: Button = menu[i]
		var h: float = heights[i] if has_save else heights[i + 1]
		var w := 300.0 if i == menu.size() - 1 else 440.0
		place(b, 0.5, 1.0, 0.5, 1.0, -w / 2.0, bottom - h, w / 2.0, bottom)
		bottom -= h + 16.0
		layer.add_child(b)
	var top := 296.0
	for i in range(menu.size()):
		var b: Button = menu[i]
		var h: float = heights[i] if has_save else heights[i + 1]
		var w := 300.0 if i == menu.size() - 1 else 430.0
		Screen.wide(b, 0, 0, 0, 0, 56, top, 56 + w, top + h)
		top += h + 14.0
	var gift := kit.label("Merry Christmas, Micheal. 🫶", {})
	place(gift, 0.0, 1.0, 1.0, 1.0, 40, -64, -40, -28)
	gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gift.add_theme_font_size_override("font_size", 26)
	gift.add_theme_color_override("font_color", Color(0.92, 0.88, 1.0))
	gift.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	gift.add_theme_constant_override("shadow_offset_x", 2)
	gift.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(gift, 0, 1, 0, 1, 56, -64, 560, -28)
	layer.add_child(gift)
	# Sound door, top right inside the border: the game
	# found its voice before its volume knob, and a new
	# player should find the knob before the first battle.
	var sound_button := kit.button("Sound", {"variant": "ghost"})
	place(sound_button, 1.0, 0.0, 1.0, 0.0, -196, 24, -36, 84)
	sound_button.add_theme_font_size_override("font_size", 27)
	sound_button.pressed.connect(func() -> void:
		_pause.open_from("title", func() -> void:
			_pause.open_settings(_settings())
			_how_panel.visible = false
			_confirm_panel.visible = false
			_dim.visible = true))
	layer.add_child(sound_button)
	# Modal discipline: a dim layer eats every tap outside the
	# open panel, panels never stack, and each panel carries its
	# own buttons inside its frame.
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.02, 0.08, 0.72)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.visible = false
	layer.add_child(_dim)
	_how_panel = _panel(kit, layer, Vector2(60, 240), Vector2(600, 780))
	Screen.fit(_how_panel)
	Screen.wide(_how_panel, .5, .5, .5, .5, -300, -390, 300, 390)
	var how_box := VBoxContainer.new()
	how_box.add_theme_constant_override("separation", 24)
	_how_panel.add_child(how_box)
	var how_text := kit.label("Your empire starts with three creatures.\n\n1. March the map. Tap a hex, confirm March, then tap Fight. Marching spends move; End Day refills it.\n2. In battle, the turn order strip shows who acts next; faster creatures come up sooner. Your turn waits for you. Tap a foe, give Head or Tail orders. Painted hexes (fire, briar, bog) wear an owner ring: gold is yours, red is theirs. Pips over a hex count the turns it has left; a tall crown never fades. Fire spreads through briar, and bog puts fire out.\n3. Fill a wild creature's poise pips (the gold row over its head, labeled poise) to stun it; they turn green when it is stunned, then Keep it and throw a Net. Captured creatures join you. A rare trait (about 1 in 20 wilds) shows on the body and names itself on the plate: fins, belly stone, stride bands, voice rings, a sprout, or a crescent. That one is worth the Net.\n4. Claim the farmstead, sawmill and mine. They pay every day, but an unguarded node can be raided in the night. Put a Fang on Guard and Hunt work at the Farm: it guards one claimed node per job rank, and a steel ring marks a guarded node.\n5. End Day: everyone eats. Favorite meals build bond.\n6. Full bond? Fuse two creatures into a chimera with a signature.\n7. Take both strongholds. Then the Astral Spire.\n\nAutomation is earned. Gambits come later; hands first.", {})
	how_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how_text.add_theme_font_size_override("font_size", 29)
	how_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	how_box.add_child(how_text)
	var how_close := kit.button("Got it", {"variant": "primary"})
	how_close.custom_minimum_size = Vector2(300, 72)
	how_close.add_theme_font_size_override("font_size", 32)
	how_close.pressed.connect(func() -> void: _show_panel(null))
	how_box.add_child(how_close)
	_confirm_panel = _panel(kit, layer, Vector2(80, 420), Vector2(560, 400))
	var confirm_box := VBoxContainer.new()
	confirm_box.add_theme_constant_override("separation", 24)
	_confirm_panel.add_child(confirm_box)
	var confirm_text := kit.label("Start over? Your current empire will be replaced.", {})
	confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_text.add_theme_font_size_override("font_size", 32)
	confirm_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	confirm_box.add_child(confirm_text)
	var yes := kit.button("Yes, new empire", {"variant": "primary"})
	yes.custom_minimum_size = Vector2(480, 76)
	yes.add_theme_font_size_override("font_size", 34)
	yes.pressed.connect(_start_new)
	confirm_box.add_child(yes)
	var cancel := kit.button("Keep my empire", {})
	cancel.custom_minimum_size = Vector2(480, 76)
	cancel.add_theme_font_size_override("font_size", 34)
	cancel.pressed.connect(func() -> void: _show_panel(null))
	confirm_box.add_child(cancel)
	# PauseToolkit hosts the sound panel: bind on open so
	# it shows saved values, closed returns to the title.
	_settings_panel = SettingsPanel.new()
	_pause.build_settings_ui(layer, _settings_panel,
		_settings(), Callable(), func() -> void:
			_dim.visible = false
			_pause.take_origin())

func _show_panel(panel: PanelContainer) -> void:
	_how_panel.visible = panel == _how_panel
	_confirm_panel.visible = panel == _confirm_panel
	if _settings_panel != null:
		_settings_panel.visible = panel == _settings_panel
	_dim.visible = panel != null


## The one settings resource: UiSound's, so the panel
## edits what every tone reads. Fallback only if the
## autoload is missing (headless scene probes).
func _settings() -> Resource:
	var sound = get_node_or_null("/root/UiSound")
	if sound != null and sound.settings != null:
		return sound.settings
	var fresh = Settings.new()
	fresh.load_settings()
	return fresh


func _panel(kit: UiKit, layer: CanvasLayer, pos: Vector2, size: Vector2) -> PanelContainer:
	var panel := kit.panel({})
	place(panel, 0.5, 0.5, 0.5, 0.5, pos.x - REF_W / 2.0,
		pos.y - REF_H / 2.0, pos.x + size.x - REF_W / 2.0,
		pos.y + size.y - REF_H / 2.0)
	panel.visible = false
	layer.add_child(panel)
	return panel


func _start_new() -> void:
	var gs = get_node_or_null("/root/GameState")
	if gs != null:
		gs.new_game()
		gs.save_game()
	get_tree().change_scene_to_file("res://expedition.tscn")
