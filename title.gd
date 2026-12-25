extends Node3D
## The front door. A new player walks in here: title, three
## creatures waiting, New Game or Continue. Buttons come from
## the Hero3D ui_kit addon, same toolbox as everything else.

const Screen = preload("res://src/screen_scale.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const Creatures = preload("res://src/creatures.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const TitleBorder = preload("res://addons/title_border/title_border.gd")
const TalkBubble = preload("res://addons/talk_bubble/talk_bubble.gd")
const Chatter = preload("res://src/chatter.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")
const Settings = preload("res://src/settings.gd")

var _bubbles: Array = []
var _chatter_t := 0.0
var _next_chatter := Chatter.FIRST_SEC
var _last_speaker := -1
var _rng := RandomNumberGenerator.new()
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


## A menu button centered sideways, riding the bottom edge.
static func place_menu_button(c: Control, ref_y: float,
		width: float, height: float) -> void:
	place(c, 0.5, 1.0, 0.5, 1.0, -width / 2.0, ref_y - REF_H,
		width / 2.0, ref_y - REF_H + height)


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
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.10, 0.09, 0.24)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.55, 0.75)
	environment.ambient_light_energy = 0.8
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.position = Vector3(0, 3.4, 8.5)
	camera.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	# Etched indigo floor, Jade Cocoon merge-stage mood.
	var floor_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 5.2
	disc.bottom_radius = 5.6
	disc.height = 0.3
	disc.radial_segments = 48
	floor_mesh.mesh = disc
	floor_mesh.position = Vector3(0, -0.15, 0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.16, 0.14, 0.36)
	floor_mesh.material_override = floor_mat
	add_child(floor_mesh)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.4
	torus.outer_radius = 3.55
	ring.mesh = torus
	ring.position = Vector3(0, 0.03, 0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.95, 0.78, 0.35)
	ring.material_override = ring_mat
	add_child(ring)
	# The Astral Spire looms behind.
	var spire := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.15
	cone.bottom_radius = 1.5
	cone.height = 7.0
	cone.radial_segments = 6
	spire.mesh = cone
	spire.position = Vector3(0, 3.5, -4.6)
	var spire_mat := StandardMaterial3D.new()
	spire_mat.albedo_color = Color(0.30, 0.26, 0.55)
	spire.material_override = spire_mat
	add_child(spire)
	# Six bloodlines stand in an arc, alive and breathing.
	var bloodlines := ["kiln", "briar", "shell", "fang", "gale", "mire"]
	for i in range(bloodlines.size()):
		var angle := deg_to_rad(-50.0 + 20.0 * float(i))
		var creature := Creatures.starter(bloodlines[i], Vector2i.ZERO, "title_%s" % bloodlines[i])
		var body := CreatureBody.build(creature, true)
		body.position = Vector3(sin(angle) * 2.55, 0.05, cos(angle) * 0.9 - 0.9)
		body.rotation.y = -angle * 0.6
		body.scale = Vector3.ONE * 0.82
		add_child(body)
		_bubbles.append(TalkBubble.build(body, 2.35))
		# Name the bloodline under its creature, so the arc
		# teaches the six before the first battle does.
		var label := Label3D.new()
		label.text = String(Bloodlines.NAMES.get(bloodlines[i], bloodlines[i]))
		label.font_size = 64
		label.pixel_size = 0.004
		label.modulate = Color(0.98, 0.88, 0.55)
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = body.position + Vector3(0, -0.28, 0.25)
		add_child(label)


## The arc mutters to itself: one runic bubble at a time,
## never the same voice twice running, quiet between.
func _process(delta: float) -> void:
	_chatter_t += delta
	for bubble in _bubbles:
		TalkBubble.tick(bubble, _chatter_t)
	if _chatter_t < _next_chatter:
		return
	var who := Chatter.pick(_bubbles.size(), _last_speaker, _rng)
	if who >= 0:
		_last_speaker = who
		TalkBubble.show_content(_bubbles[who],
			TalkBubble.roll_content(_rng), _chatter_t)
	_next_chatter = _chatter_t + Chatter.gap(_rng)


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
	place(title, 0.0, 0.0, 1.0, 0.0, 40, 70, -40, 260)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 74)
	title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.55))
	Screen.wide(title, 0, 0, 1, 0, 40, 30, -40, 210)
	layer.add_child(title)
	var subtitle := kit.label("Capture. Work. Fuse. Overthrow the Spire.", {})
	place(subtitle, 0.0, 0.0, 1.0, 0.0, 40, 280, -40, 330)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 30)
	Screen.wide(subtitle, 0, 0, 1, 0, 40, 205, -40, 250)
	layer.add_child(subtitle)
	var gs = get_node_or_null("/root/GameState")
	var has_save := FileAccess.file_exists("user://forbidden_bloodlines_save.json")
	var y := 820.0
	if has_save:
		var cont_label := "Continue"
		if gs != null and gs.expedition != null:
			cont_label = "Continue: Day %d, %d creatures" % [gs.expedition.day, gs.roster().size()]
		var cont := kit.button(cont_label, {"variant": "primary"})
		place_menu_button(cont, y, 400, 84)
		cont.add_theme_font_size_override("font_size", 30)
		cont.pressed.connect(func() -> void:
			get_tree().change_scene_to_file("res://expedition.tscn"))
		Screen.wide(cont, 1, 0, 1, 0, -600, 270, -40, 354)
		layer.add_child(cont)
		y += 104.0
	var new_game := kit.button("New Game", {"variant": "primary" if not has_save else "default"})
	place_menu_button(new_game, y, 400, 84)
	new_game.add_theme_font_size_override("font_size", 38)
	new_game.pressed.connect(func() -> void:
		if has_save:
			_show_panel(_confirm_panel)
		else:
			_start_new())
	Screen.wide(new_game, 1, 0, 1, 0, -600, 370, -40, 454)
	layer.add_child(new_game)
	y += 104.0
	var how := kit.button("How to Play", {})
	place_menu_button(how, y, 400, 72)
	how.add_theme_font_size_override("font_size", 32)
	how.pressed.connect(func() -> void: _show_panel(_how_panel))
	Screen.wide(how, 1, 0, 1, 0, -600, 470, -40, 542)
	layer.add_child(how)
	var watch := kit.button("Watch Endgame", {"variant": "ghost"})
	place_menu_button(watch, y + 88, 300, 60)
	watch.add_theme_font_size_override("font_size", 27)
	watch.pressed.connect(func() -> void:
		var gs2 = get_node_or_null("/root/GameState")
		if gs2 != null:
			gs2.set_meta("watch_endgame", true)
			gs2.pending_battle = {}
		get_tree().change_scene_to_file("res://main.tscn"))
	Screen.wide(watch, 1, 0, 1, 0, -470, 558, -170, 618)
	layer.add_child(watch)
	var gift := kit.label("Merry Christmas, Micheal. 🫶", {})
	place(gift, 0.0, 1.0, 1.0, 1.0, 40, -70, -40, -26)
	gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gift.add_theme_font_size_override("font_size", 27)
	gift.add_theme_color_override("font_color", Color(0.85, 0.80, 0.95))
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
