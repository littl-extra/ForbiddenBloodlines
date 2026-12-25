extends Node3D
## The front door. The painted plate is the title screen:
## art full frame, clean menu over it, nothing standing in
## front of the painting. Buttons come from the Hero3D
## ui_kit addon, same toolbox as everything else.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const Palette = preload("res://src/palette.gd")
const StageEdges = preload("res://src/stage_edges.gd")
const Backdrop = preload("res://src/backdrop.gd")
const WeatherAir = preload("res://src/weather_air.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const TitleBorder = preload("res://addons/title_border/title_border.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://addons/save/settings_ui.gd")
const SettingsRes = preload("res://addons/save/settings.gd")
const Settings = preload("res://src/settings.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const UiMotion = preload("res://src/ui_motion.gd")
const DevNews = preload("res://addons/dev_news/dev_news.gd")
const ReleaseGate = preload("res://addons/release_gate/release_gate.gd")
const COMPLIANCE := {
	"Privacy": "Privacy Policy\n\nForbidden Bloodlines collects nothing. There is no account, no advertising, no analytics, and no tracking, and this version does not connect to the internet.\n\nYour empire, settings, and creatures are saved only on this device, in the app's private storage, and are never sent anywhere. Uninstalling deletes that data. Starting a New Game replaces your empire.\n\nIf a future version adds accounts, purchases, ads, or any data collection, this policy will be updated before that version is released.\n\nContact: " + ReleaseGate.PRIVACY_CONTACT,
	"Terms": "Terms of Use\n\nForbidden Bloodlines is provided as-is for your personal, non-commercial play. Your empire lives on this device; uninstalling deletes it.\n\nDo not redistribute, sell, or pass off the game, its art, or its music as your own.\n\nPlay fair, feed your creatures, and mind the Warlords.",
	"Credits": "Credits\n\nForbidden Bloodlines\n\nDesign and direction\nMicheal Langille\n\nPartner in crime\nRook\n\nEngine: Godot\n\nFor everyone building an empire by hand.",
}
var _compliance_panel: PanelContainer

var _confirm_panel: PanelContainer
var _dim: ColorRect
var _pause = PauseToolkit.new()
var _settings_panel: Control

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
	SettingsRes.load_and_apply()
	CreatureBody.warm_skins()
	_build_stage()
	_build_ui()


## Android Back: close the open panel first; at the root
## it saves and quits, the way the platform expects.
func _process(_delta: float) -> void:
	CreatureBody.poll_skins()


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if (_confirm_panel != null and _confirm_panel.visible) \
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
	Palette.apply_light("title", null, environment)
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	add_child(camera)
	# Night motes over the terrace, near-still, behind UI.
	var weather = WeatherAir.new()
	add_child(weather)
	weather.configure("title", "", 0.97, 1, 20261224,
		Vector3(0, 1.2, -3.0), Vector3(5.0, 1.8, 1.0))


func _build_ui() -> void:
	var kit := UiKit.new(Palette.kit_config())
	var layer := CanvasLayer.new()
	add_child(layer)
	# Toolbox title_border frames the front door: gold vine and
	# indigo gems over the arc, under every control and modal.
	# Pure draw, eats no taps; layout already lives inside it.
	# Footer ground: night rises from the lower edge so
	# footer doors and build number sit on indigo, not
	# on the bright terrace paint.
	StageEdges.bottom_gradient(layer)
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
	# The title is art, not text (Micheal, 2026-12-25):
	# painted gold lockup from the art channel, alpha over
	# the plate. Width-driven slot, aspect 2.02:1.
	var logo := TextureRect.new()
	logo.texture = load("res://assets/title_logo.webp")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(logo, 0.0, 0.0, 1.0, 0.0, 40, 72, -40, 389)
	Screen.wide(logo, 0, 0, 0, 0, 40, 24, 600, 301)
	layer.add_child(logo)
	var gs = get_node_or_null("/root/GameState")
	var has_save := FileAccess.file_exists("user://forbidden_bloodlines_save.json")
	var menu: Array = []
	if has_save:
		var cont_label := "Continue"
		var cont := ButtonStyle.apply(kit.button(cont_label, {"variant": "primary"}))
		cont.add_theme_font_size_override("font_size", 28)
		cont.pressed.connect(func() -> void:
			get_tree().change_scene_to_file("res://homestead.tscn"))
		menu.append(cont)
	var new_game := ButtonStyle.apply(kit.button("New Game", {"variant": "primary" if not has_save else "default"}))
	new_game.add_theme_font_size_override("font_size", 23)
	new_game.pressed.connect(func() -> void:
		if has_save:
			_show_panel(_confirm_panel)
		else:
			_start_new())
	menu.append(new_game)
	var settings_button := ButtonStyle.apply(kit.button("Settings", {}))
	settings_button.add_theme_font_size_override("font_size", 23)
	settings_button.pressed.connect(func() -> void:
		_pause.open_from("title", func() -> void:
			_pause.open_settings(_settings())
			_confirm_panel.visible = false
			_dim.visible = true))
	menu.append(settings_button)
	# One stack, both orientations. Portrait rides the
	# bottom center; landscape rides the left under the
	# title. Watch Endgame came off the door by Micheal's
	# word, 2026-12-25; the demo stays in code, unlisted.
	var heights := [64.0, 50.0, 50.0]
	var bottom := -124.0
	for i in range(menu.size() - 1, -1, -1):
		var b: Button = menu[i]
		var h: float = heights[i] if has_save else heights[i + 1]
		var w := 340.0
		place(b, 0.5, 1.0, 0.5, 1.0, -w / 2.0, bottom - h, w / 2.0, bottom)
		bottom -= h + 10.0
		layer.add_child(b)
	var wide_bottom := -124.0
	for i in range(menu.size() - 1, -1, -1):
		var b: Button = menu[i]
		var h: float = heights[i] if has_save else heights[i + 1]
		var w := 340.0
		Screen.wide(b, 0, 1, 0, 1, 56, wide_bottom - h, 56 + w, wide_bottom)
		wide_bottom -= h + 10.0
	# Starter greet: the three who wait at the farm say
	# hello under the menu, medallions only, staggered rise.
	# Nothing stands in front of the painting; these ride
	# the menu ground and eat no taps.
	var greet_x := -132.0
	for gi in range(3):
		var bloodline: String = ["kiln", "shell", "gale"][gi]
		var medallion := TextureRect.new()
		medallion.name = "StarterGreet"
		medallion.texture = load(
			"res://assets/icons/emblem_%s.webp" % bloodline)
		medallion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		medallion.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place(medallion, 0.5, 1.0, 0.5, 1.0,
			greet_x, -452.0, greet_x + 84.0, -368.0)
		Screen.wide(medallion, 0, 1, 0, 1,
			56.0 + 96.0 * gi, -452.0,
			140.0 + 96.0 * gi, -368.0)
		layer.add_child(medallion)
		UiMotion.greet(medallion, gi)
		greet_x += 96.0
	# Compliance footer inside the frame, Scavenger
	# standard: Privacy / Terms / Credits / Dev News.
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	place(footer, 0.0, 1.0, 1.0, 1.0, 40, -108, -40, -64)
	for entry in [["Privacy Policy", "Privacy"], ["Terms of Use", "Terms"], ["Credits", "Credits"], ["Dev News", "DevNews"]]:
		var fb := ButtonStyle.apply(kit.button(entry[0], {"variant": "ghost"}))
		fb.custom_minimum_size = Vector2(152, 44)
		fb.add_theme_font_size_override("font_size", 17)
		var key: String = entry[1]
		fb.pressed.connect(func() -> void: _show_compliance(key))
		footer.add_child(fb)
	layer.add_child(footer)
	var build_label := Label.new()
	build_label.text = "v" + String(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	build_label.add_theme_font_size_override("font_size", 15)
	build_label.add_theme_color_override("font_color",
		Palette.MUTED_CREAM)
	StageEdges.shadow_label(build_label)
	place(build_label, 1.0, 1.0, 1.0, 1.0, -120, -52, -40, -28)
	build_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(build_label)
	# Modal discipline: a dim layer eats every tap outside the
	# open panel, panels never stack, and each panel carries its
	# own buttons inside its frame.
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.02, 0.08, 0.72)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.visible = false
	layer.add_child(_dim)
	_confirm_panel = _panel(kit, layer, Vector2(80, 420), Vector2(560, 400))
	var confirm_box := VBoxContainer.new()
	confirm_box.add_theme_constant_override("separation", 24)
	_confirm_panel.add_child(confirm_box)
	var confirm_text := kit.label("Start over? Your current empire will be replaced.", {})
	confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_text.add_theme_font_size_override("font_size", 32)
	confirm_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	confirm_box.add_child(confirm_text)
	var yes := ButtonStyle.apply(kit.button("Yes, new empire", {"variant": "primary"}))
	yes.custom_minimum_size = Vector2(480, 76)
	yes.add_theme_font_size_override("font_size", 34)
	yes.pressed.connect(_start_new)
	confirm_box.add_child(yes)
	var cancel := ButtonStyle.apply(kit.button("Keep my empire", {}))
	cancel.custom_minimum_size = Vector2(480, 76)
	cancel.add_theme_font_size_override("font_size", 34)
	cancel.pressed.connect(func() -> void: _show_panel(null))
	confirm_box.add_child(cancel)
	# PauseToolkit hosts the sound panel: bind on open so
	# it shows saved values, closed returns to the title.
	_settings_panel = SettingsPanel.new()
	var res = SettingsRes.new()
	res.load_settings()
	_pause.build_settings_ui(layer, _settings_panel,
		res, func() -> void:
			res.apply()
			preload("res://src/settings_live.gd").refresh()
			var sound = get_node_or_null("/root/UiSound")
			if sound != null and sound.settings != null:
				sound.settings.set_volume(res.sfx_volume),
		func() -> void:
			_dim.visible = false
			_pause.take_origin())
	var privacy := Label.new()
	privacy.name = "PrivacySummary"
	privacy.text = ReleaseGate.PRIVACY_SUMMARY
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_panel.add_extra_row(privacy)
	var air := ButtonStyle.apply(kit.button("Air: Full", {}))
	air.custom_minimum_size = Vector2(300, 56)
	air.pressed.connect(func() -> void:
		var own = _settings()
		own.cycle_weather_air()
		air.text = own.weather_word())
	air.text = _settings().weather_word()
	_settings_panel.add_extra_row(air)
	var title_door := ButtonStyle.apply(kit.button("Title Screen", {}))
	title_door.custom_minimum_size = Vector2(300, 56)
	title_door.pressed.connect(func() -> void:
		_dim.visible = false
		_settings_panel.visible = false)
	_settings_panel.add_extra_row(title_door)

func _show_panel(panel: Control) -> void:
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
	_show_intro()


func _show_intro() -> void:
	_dim.visible = true
	var kit := UiKit.new(Palette.kit_config())
	var panel := _panel(kit, _dim.get_parent(), Vector2(60, 200), Vector2(600, 860))
	Screen.fit(panel)
	Screen.wide(panel, .5, .5, .5, .5, -320, -330, 320, 330)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	var text := kit.label("Your empire starts at the farm.\n\nThree creatures, four plots, a house. Tend the field, feed everyone, sleep.\n\nWhen the farm can spare you, take the Menu to the Map. March the fog, fight wild dens by hand, fill their poise, net what you stun.\n\nCaptured creatures work the farm, guard your nodes, and fuse into new bloodlines. Automation is earned. Hands first.", {})
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 30)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(text)
	var go := ButtonStyle.apply(kit.button("To the Farm", {"variant": "primary"}))
	go.custom_minimum_size = Vector2(340, 80)
	go.add_theme_font_size_override("font_size", 34)
	go.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))
	box.add_child(go)
	panel.visible = true


func _show_compliance(key: String) -> void:
	_dim.visible = true
	if _compliance_panel != null:
		_compliance_panel.queue_free()
	var kit := UiKit.new(Palette.kit_config())
	_compliance_panel = _panel(kit, _dim.get_parent(), Vector2(30, 240), Vector2(660, 630))
	Screen.fit(_compliance_panel)
	Screen.wide(_compliance_panel, .5, .5, .5, .5, -330, -315, 330, 315)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	_compliance_panel.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var body := kit.label("", {})
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 580
	body.add_theme_font_size_override("font_size", 21)
	if key == "DevNews":
		body.text = DevNews.text(String(ProjectSettings.get_setting("application/config/version", "0.1.0")))
	else:
		body.text = COMPLIANCE[key]
		if key == "Privacy":
			body.text += "\n\n" + ReleaseGate.PRIVACY_SUMMARY
	scroll.add_child(body)
	var close := ButtonStyle.apply(kit.button("Close", {"variant": "primary"}))
	close.custom_minimum_size = Vector2(240, 56)
	close.add_theme_font_size_override("font_size", 24)
	close.pressed.connect(func() -> void:
		_compliance_panel.visible = false
		_dim.visible = false)
	box.add_child(close)
	_compliance_panel.visible = true
