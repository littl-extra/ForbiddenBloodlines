extends Node3D
## Fusion lab in 3D. Two bonded parents, the meal decides who
## leads, the child preview stands between them wearing its parts.
## Exact preview, no dice: what you see is what fusion makes.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const IconSet = preload("res://src/icon_set.gd")
const Palette = preload("res://src/palette.gd")
const StageEdges = preload("res://src/stage_edges.gd")
const Backdrop = preload("res://src/backdrop.gd")
const Fusion = preload("res://src/fusion.gd")
const Creatures = preload("res://src/creatures.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const Ambience = preload("res://src/ambience.gd")
const UiMotion = preload("res://src/ui_motion.gd")
const WeatherAir = preload("res://src/weather_air.gd")
const SettingsLive = preload("res://src/settings_live.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")

var _meal := "bread" # Shell favorite: Shell leads
var _world: Node3D
var _weather = null
var _weather_line := "?"
var _status: Label
var _parents: Array = []
var _result: Dictionary = {}
var _roster_label: Label
var _socket_row: HBoxContainer
var _chosen_parts: Dictionary = {}
var _second_btn: Button
var _trait_btn: Button
var _chosen_second := ""
var _second_picked := false
var _chosen_trait := ""
var _trait_picked := false
var _socket_buttons: Array = []
var _fuse_armed := false
var _parent_a_btn: Button
var _parent_b_btn: Button
var _meal_btn: Button
var _kit = null
var _buttons: Array = []
var _parent_bodies: Array = []
var _parent_spots: Array = []
var _child_body: Node3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _reveal_t := -1.0
var _celebrated := false
var _reveal_child: Dictionary = {}
var _burst_rings: Array = []
var _motes: Array = []
var _name_label: Label3D
var _named := false
var _amb_clock := 0.0
var _amb_step := 0
var _accent: Dictionary = {}
var _stamp_panel: Panel
var _stamp_label: Label
var _feed_t := -1.0
var _feed_hearts: Array = []
var _feed_slots: Array = []
var _pause = PauseToolkit.new()
var _settings_panel: Control
var _settings_res: Resource

const REVEAL_TIME := 2.8
const RING_POS := Vector3(0, 0.06, 0.9)
const CHILD_POS := Vector3(0, 0.15, 0.9)
const CHILD_SCALE := 1.65


## The fusion ceremony as pure math, pinned by the suite.
## Gather: parents step to the ring while the preview child
## gathers small. Merge: parents fade into the ring as it
## flares. Reveal: the child pops with a spin, overshoot and
## hop, burst rings and motes flying. Then it settles and
## holds center stage until the next order.
static func reveal_pose(elapsed: float) -> Dictionary:
	var pose := {"parent_in": 0.0, "parent_alpha": 1.0,
		"child_scale": 1.0, "child_lift": 0.0, "child_spin": 0.0,
		"ring_flare": 0.0, "burst": 0.0, "phase": "gather"}
	if elapsed < 0.0:
		return pose
	var t := minf(elapsed, REVEAL_TIME)
	var gather := clampf(t / 1.1, 0.0, 1.0)
	pose["parent_in"] = gather * gather * (3.0 - 2.0 * gather)
	if t > 0.9:
		pose["parent_alpha"] = 1.0 - clampf((t - 0.9) / 0.6, 0.0, 1.0)
	pose["ring_flare"] = sin(clampf(t / 1.5, 0.0, 1.0) * PI * 0.5) \
		* (1.0 - clampf((t - 1.5) / 1.1, 0.0, 1.0))
	if t < 1.5:
		var shrink := clampf((t - 0.9) / 0.6, 0.0, 1.0)
		pose["child_scale"] = lerpf(1.0, 0.22, shrink * shrink)
		pose["phase"] = "gather" if t < 0.9 else "merge"
	else:
		var k := clampf((t - 1.5) / 0.9, 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - k, 3.0)
		pose["child_scale"] = lerpf(0.22, 1.0, ease) \
			+ 0.20 * sin(k * PI) * (1.0 - k)
		pose["child_lift"] = 0.55 * sin(k * PI)
		pose["child_spin"] = TAU * ease
		pose["burst"] = clampf((t - 1.5) / 0.8, 0.0, 1.0)
		pose["phase"] = "reveal" if t < REVEAL_TIME else "done"
	# Reduce motion: the ceremony settles. Parents fade
	# where they stand, the child holds center at rest,
	# no spin, hop, overshoot, or flying burst. The fade,
	# ring gold, name, and tones still read; movement is
	# what the row removes, not the feedback.
	if SettingsLive.reduce_motion():
		pose["parent_in"] = 0.0
		pose["child_scale"] = 1.0
		pose["child_lift"] = 0.0
		pose["child_spin"] = 0.0
		pose["burst"] = 0.0
	return pose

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
	_reset_parents()
	_rebuild()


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


func _build_stage() -> void:
	Backdrop.install(self, "lab")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	Palette.apply_light("lab", sun, environment)
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3.6, 8.6)
	add_child(camera)
	camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)
	_world = Node3D.new()
	add_child(_world)
	_weather = WeatherAir.new()
	add_child(_weather)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "Fusion Lab"
	place(title, 0.0, 0.0, 1.0, 0.0, 30, 24, -540, 84)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Palette.CREAM)
	StageEdges.shadow_label(title)
	layer.add_child(title)
	_roster_label = Label.new()
	place(_roster_label, 0.0, 0.0, 1.0, 0.0, 30, 90, -30, 390)
	_roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roster_label.add_theme_font_size_override("font_size", 26)
	_roster_label.add_theme_color_override("font_color", Color(0.80, 0.90, 1.0))
	_roster_label.add_theme_color_override("font_shadow_color", Palette.TEXT_SHADOW)
	_roster_label.add_theme_constant_override("shadow_offset_x", 2)
	_roster_label.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_roster_label, 0, 0, 0, 0, 30, 110, 430, 440)
	layer.add_child(_roster_label)
	_status = Label.new()
	# Room for the whole preview read: meal, child, stats,
	# part teach, costs. The old box held five lines and
	# the rest hid behind the sockets and parent doors.
	place(_status, 0.0, 1.0, 1.0, 1.0, 30, -640, -30, -388)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 26)
	_status.add_theme_color_override("font_color", Palette.CREAM)
	_status.add_theme_color_override("font_shadow_color", Palette.TEXT_SHADOW)
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	# Landscape top -300: a forbidden preview adds the
	# Core gate line, seven lines whole above the fold.
	Screen.wide(_status, 0, 1, 0, 1, 30, -300, 910, -30)
	layer.add_child(_status)
	_meal_btn = _button(layer, "Meal", Vector2(30, 1140), func() -> void:
		_end_celebration()
		var favorites := _favorite_meals()
		_meal = favorites[1] if _meal == favorites[0] else favorites[0]
		_clear_choices()
		_fuse_armed = false
		_rebuild(), 320.0)
	_button(layer, "Feed", Vector2(370, 1140), func() -> void: _feed())
	_button(layer, "Fuse", Vector2(540, 1140), func() -> void: _fuse())
	# Settings door (TODO 1): the one surface lived on
	# title, farm, map, battle, and roster; the lab had
	# no way to volume or motion. Top row gap between
	# the title and Farm, both orientations; joins
	# _buttons, so the ceremony locks it with the orders.
	_button(layer, "Settings", Vector2(200, 24), func() -> void:
		_pause.open_from("lab", func() -> void:
			_pause.open_settings(_settings_res)))
	_button(layer, "Farm", Vector2(370, 24), func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))
	_button(layer, "Map", Vector2(540, 24), func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))
	# Second and trait doors (TODO 7): the core always
	# took both choices, the lab auto-picked them by meal
	# side, so a second bloodline on the other parent and
	# the non-meal trait were unreachable. Tap cycles the
	# legal options; preview and fuse pay the choice.
	_second_btn = _button(layer, "Second", Vector2(30, 900),
		func() -> void: _cycle_second(), 320.0)
	_second_btn.name = "Choice_second"
	_second_btn.add_theme_font_size_override("font_size", 24)
	Screen.wide(_second_btn, 0, 1, 0, 1, 30, -468, 350, -408)
	_trait_btn = _button(layer, "Trait", Vector2(370, 900),
		func() -> void: _cycle_trait(), 320.0)
	_trait_btn.name = "Choice_trait"
	_trait_btn.add_theme_font_size_override("font_size", 24)
	Screen.wide(_trait_btn, 0, 1, 0, 1, 370, -468, 700, -408)
	_parent_a_btn = _button(layer, "Parent A", Vector2(30, 1040), func() -> void: _cycle_parent(0), 320.0)
	_parent_b_btn = _button(layer, "Parent B", Vector2(370, 1040), func() -> void: _cycle_parent(1), 320.0)
	# Preview sockets: the child's four parts as painted
	# doors above the parent buttons, same faces as the
	# card sockets and the battle order buttons. Tap one
	# to swap that slot to the other parent's part; the
	# preview child and the fuse both pay the choice.
	var socket_panel := PanelContainer.new()
	socket_panel.name = "PreviewSockets"
	socket_panel.add_theme_stylebox_override("panel",
		Palette.panel_style(0.88))
	place(socket_panel, 0.0, 1.0, 1.0, 1.0, 16, -316, -16, -256)
	Screen.wide(socket_panel, 0, 1, 0, 1, 30, -404, 700, -344)
	layer.add_child(socket_panel)
	_socket_row = HBoxContainer.new()
	_socket_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_socket_row.add_theme_constant_override("separation", 8)
	socket_panel.add_child(_socket_row)
	for b in layer.get_children():
		if b is Button and b.text == "Feed":
			IconSet.on_button(b, IconSet.meal_icon("turnip_stew"), 36)
		elif b is Button and b.text == "Fuse":
			IconSet.on_button(b, "icon_action_head_strike", 36)
		elif b is Button and b.text == "Farm":
			IconSet.on_button(b, IconSet.node_icon("homestead"), 36)
		elif b is Button and b.text == "Map":
			IconSet.on_button(b, "icon_ui_march", 36)


	# Result stamp: name and signature land as a panel beat
	# at reveal, gold when forbidden. Hidden until earned.
	_stamp_panel = Panel.new()
	_stamp_panel.name = "MergeStamp"
	place(_stamp_panel, 0.5, 0.0, 0.5, 0.0, -230, 300, 230, 410)
	_stamp_panel.add_theme_stylebox_override("panel",
		Palette.panel_style(0.94))
	_stamp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_panel.visible = false
	Screen.wide(_stamp_panel, 0.5, 0.0, 0.5, 0.0, -470, 250, -30, 350)
	layer.add_child(_stamp_panel)
	_stamp_label = Label.new()
	_stamp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stamp_label.add_theme_font_size_override("font_size", 30)
	_stamp_label.add_theme_color_override("font_color", Palette.CREAM)
	_stamp_panel.add_child(_stamp_label)
	var spots := {_parent_a_btn: Rect2(-350, -348, 320, 72),
		_parent_b_btn: Rect2(-350, -264, 320, 72), _meal_btn: Rect2(-350, -180, 320, 72)}
	for b in layer.get_children():
		if b is Button and b.text == "Feed":
			spots[b] = Rect2(-350, -96, 150, 72)
		elif b is Button and b.text == "Fuse":
			spots[b] = Rect2(-180, -96, 150, 72)
	for b in spots:
		var r: Rect2 = spots[b]
		Screen.wide(b, 1, 1, 1, 1, r.position.x, r.position.y, r.end.x, r.end.y)
	# Own layer over the orders and stamp. Close returns
	# to the lab; Air and Reduce motion refresh the lab
	# air live through the factory, like every host.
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


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable, width := 150.0) -> Button:
	if _kit == null:
		_kit = UiKit.new(Palette.kit_config())
	var button: Button = ButtonStyle.apply(_kit.button(text, {"variant": "primary"}))
	# The top row is a right-hand cluster beside the title;
	# lower rows ride the bottom. Identical at 720x1280.
	var ax := 1.0 if pos.x >= 200.0 else 0.0
	var ay := 1.0 if pos.y > 800.0 else 0.0
	place(button, ax, ay, ax, ay,
		pos.x - ax * REF_W, pos.y - ay * REF_H,
		pos.x + width - ax * REF_W, pos.y + 72.0 - ay * REF_H)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(on_press)
	layer.add_child(button)
	_buttons.append(button)
	return button


func _favorite_meals() -> Array:
	if _parents.size() < 2:
		return ["bread", "ember_pepper_skewer"]
	return [
		String(Bloodlines.FAVORITE_MEAL.get(_parents[0].get("dominant", ""), "bread")),
		String(Bloodlines.FAVORITE_MEAL.get(_parents[1].get("dominant", ""), "bread")),
	]


func _cycle_parent(slot: int) -> void:
	_end_celebration()
	var gs = get_node_or_null("/root/GameState")
	if gs == null or gs.expedition == null or gs.roster().size() < 2:
		return
	var roster: Array = gs.roster()
	var idx := roster.find(_parents[slot])
	for step in range(1, roster.size() + 1):
		var candidate: Dictionary = roster[(idx + step) % roster.size()]
		if candidate["id"] != _parents[1 - slot]["id"]:
			_parents[slot] = candidate
			break
	_fuse_armed = false
	_chosen_parts = {}
	_clear_choices()
	_meal = _favorite_meals()[1]
	_rebuild()


func _feed() -> void:
	_end_celebration()
	# Daily favorite gift: bond toward the full-bond fusion gate.
	# Every parent gets a named outcome; silence reads as broken.
	var gs = get_node_or_null("/root/GameState")
	var lines: Array = []
	var fed: Array = []
	for slot in range(_parents.size()):
		var parent: Dictionary = _parents[slot]
		var favorite := String(Bloodlines.FAVORITE_MEAL.get(parent.get("dominant", ""), ""))
		var meal_name := Bloodlines.display_name(favorite)
		if int(parent.get("bond", 0)) >= 3:
			lines.append("%s is at full bond already." % parent["name"])
		elif gs != null and gs.expedition != null and int(gs.inventory.get(favorite, 0)) <= 0:
			lines.append("%s wants %s; none in storage. Cook it on the farm." % [
				parent["name"], meal_name])
		else:
			if gs != null and gs.expedition != null:
				gs.inventory[favorite] = int(gs.inventory[favorite]) - 1
			parent["bond"] = int(parent.get("bond", 0)) + 1
			fed.append(slot)
			lines.append("%s ate %s. Bond %d of 3." % [
				parent["name"], meal_name, int(parent["bond"])])
	if gs != null:
		gs.save_game()
	_rebuild()
	_status.text += "\n" + "\n".join(lines)
	if not fed.is_empty():
		_start_feed_beat(fed)


func _reset_parents() -> void:
	_chosen_parts = {}
	_clear_choices()
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition != null and gs.roster().size() >= 2:
		_parents = [gs.roster()[0], gs.roster()[1]]
		_meal = _favorite_meals()[1]
		return
	var kiln = Creatures.starter("kiln", Vector2i.ZERO, "lab_kiln")
	kiln["name"] = "Ember Pup"
	kiln["bond"] = 3
	kiln["trait"] = "quickblood"
	var shell = Creatures.starter("shell", Vector2i.ZERO, "lab_shell")
	shell["name"] = "Crag Turtle"
	shell["bond"] = 3
	shell["trait"] = "stonebelly"
	_parents = [kiln, shell]


## One gate for real against demo: these exact parents
## stand in the roster, or the staged pair prices and
## fuses against its own shelves. Without it a demo pair
## inherited the real empire's roster size and pantry the
## moment the save loaded, and its preview refused for
## creatures it never claimed to own.
func _parents_in_roster() -> bool:
	var gs = get_node_or_null("/root/GameState")
	if gs == null or gs.expedition == null or _parents.size() < 2:
		return false
	var ids: Array = []
	for creature in gs.roster():
		ids.append(String(creature["id"]))
	return ids.has(String(_parents[0]["id"])) \
		and ids.has(String(_parents[1]["id"]))


## The pantry the preview prices against: the real empire's,
## or the demo pair's. One gate, so cost words and the fuse
## itself always read the same shelves.
func _inventory() -> Dictionary:
	if _parents_in_roster():
		return get_node("/root/GameState").inventory
	return {"bread": 1, "ember_pepper_skewer": 1}


func _clear_choices() -> void:
	_chosen_second = ""
	_second_picked = false
	_chosen_trait = ""
	_trait_picked = false


## Who leads, mirroring the core: higher tier on a graft,
## else the meal's parent. A shared meal leaves the core
## refusing until a leader is chosen; labels still read.
func _dominant_index() -> int:
	if _parents.size() < 2:
		return 0
	var tier_a := int(_parents[0].get("tier", 1))
	var tier_b := int(_parents[1].get("tier", 1))
	if tier_a != tier_b:
		return 0 if tier_a > tier_b else 1
	var favorites := _favorite_meals()
	if _meal == favorites[0] and _meal != favorites[1]:
		return 0
	return 1


## Legal seconds: the other parent's dominant, then its
## own second when it carries a different one.
func _second_options() -> Array:
	if _parents.size() < 2:
		return []
	var other: Dictionary = _parents[1 - _dominant_index()]
	var options: Array = [String(other.get("dominant", ""))]
	var own := String(other.get("second", ""))
	if own != "" and not options.has(own):
		options.append(own)
	return options


## Legal traits: each parent's, then none. Keeping no
## trait is a choice the core honors, not a missing pick.
func _trait_options() -> Array:
	var options: Array = []
	for parent in _parents:
		var trait_id := String(parent.get("trait", ""))
		if trait_id != "" and not options.has(trait_id):
			options.append(trait_id)
	options.append("")
	return options


func _displayed_second() -> String:
	if _second_picked:
		return _chosen_second
	var options := _second_options()
	return String(options[0]) if not options.is_empty() else ""


func _displayed_trait() -> String:
	if _trait_picked:
		return _chosen_trait
	if _parents.size() < 2:
		return ""
	return String(_parents[1].get("trait", "")) \
		if _meal == _favorite_meals()[1] \
		else String(_parents[0].get("trait", ""))


func _cycle_second() -> void:
	_end_celebration()
	var options := _second_options()
	if options.size() < 2:
		return
	var idx := options.find(_displayed_second())
	_chosen_second = String(options[(idx + 1) % options.size()])
	_second_picked = true
	_fuse_armed = false
	_rebuild()


func _cycle_trait() -> void:
	_end_celebration()
	var options := _trait_options()
	if options.size() < 2:
		return
	var idx := options.find(_displayed_trait())
	_chosen_trait = String(options[(idx + 1) % options.size()])
	_trait_picked = true
	_fuse_armed = false
	_rebuild()


func _refresh_choices() -> void:
	if _second_btn:
		_second_btn.text = "Second: " + Bloodlines.display_name(
			_displayed_second())
	if _trait_btn:
		var trait_id := _displayed_trait()
		_trait_btn.text = "Trait: " + (Bloodlines.display_name(
			trait_id) if trait_id != "" else "none")


func _preview() -> Dictionary:
	var gs = get_node_or_null("/root/GameState")
	var real := _parents_in_roster()
	var trait_id := _displayed_trait()
	var opts := {
		"meal": _meal,
		"trait": trait_id,
		"roster_size": gs.roster().size() if real else 4,
		"inventory": _inventory(),
		"child_id": "chimera_%d" % (gs.codex.size() + gs.roster().size() if real else 1),
	}
	if not _chosen_parts.is_empty():
		opts["parts"] = _chosen_parts.duplicate()
	if _second_picked:
		opts["second"] = _chosen_second
	return Fusion.preview(_parents[0], _parents[1], opts)


func _fuse() -> void:
	_end_celebration()
	if bool(_result.get("ok", false)) and not _fuse_armed:
		_fuse_armed = true
		_status.text = "Fuse %s and %s forever? Parents leave the roster, child joins. %s Tap Fuse again to confirm." % [
			_parents[0]["name"], _parents[1]["name"],
			Fusion.cost_line(_result.get("costs", {}), _inventory())]
		return
	_fuse_armed = false
	if not bool(_result.get("ok", false)):
		_status.text = "Cannot fuse: %s" % ", ".join(_result.get("errors", []))
		var refused_costs := Fusion.cost_line(
			_result.get("costs", {}), _inventory())
		if refused_costs != "":
			_status.text += "\n" + refused_costs
		return
	var gs = get_node_or_null("/root/GameState")
	var done: Dictionary
	# Real fuse only when these exact parents stand in the
	# roster; a demo pair on stage must never fuse ghost ids
	# against the real empire and fail in silence.
	if _parents_in_roster():
		done = gs.fuse(_parents[0]["id"], _parents[1]["id"],
			{"meal": _meal,
			"second": String(_result["child"].get("second", "")),
			"trait": String(_result["child"].get("trait", "")),
			"parts": Dictionary(
				_result["child"].get("parts", {})).duplicate()})
	else:
		var roster: Array = _parents.duplicate()
		roster.append({"id": "spare_one"})
		roster.append({"id": "spare_two"})
		var inventory := {"bread": 1, "ember_pepper_skewer": 1}
		done = Fusion.confirm(roster, inventory, _result)
	if bool(done["ok"]):
		_start_reveal(done["child"])
	else:
		_status.text = "Cannot fuse: %s" % ", ".join(
			done.get("errors", ["the ring refused"]))


## Ceremony motes in the light pool, accent from the
## first parent's bloodline. Rebuilds only on a line change.
func _refresh_weather() -> void:
	if _weather == null or _parents.is_empty():
		return
	var line := String(_parents[0].get("dominant", ""))
	if line == _weather_line:
		return
	_weather_line = line
	_weather.configure("lab", line, 0.92, 1, 20261224,
		Vector3(0, 1.4, -0.5), Vector3(3.2, 1.6, 1.6))


## The parts on show: the player's choice once they tap,
## else the preview child's, else parent A's. A refused
## combo keeps showing the choice, never a child that
## does not exist, so tapping back is always possible.
func _displayed_parts() -> Dictionary:
	if not _chosen_parts.is_empty():
		return _chosen_parts.duplicate()
	if bool(_result.get("ok", false)):
		return Dictionary(
			_result["child"].get("parts", {})).duplicate()
	return Dictionary(_parents[0].get("parts", {})).duplicate()


## Tap a socket: that slot swaps to the other parent's
## part. The core still judges the combo (two from who
## leads, one from the other on a tier up) and its words
## land in the status; nothing here pre-refuses a tap.
func _swap_part(slot: String) -> void:
	_end_celebration()
	if _parents.size() < 2:
		return
	var parts := _displayed_parts()
	var current := String(parts.get(slot, ""))
	var a_part := String(_parents[0].get("parts", {}).get(slot, ""))
	var b_part := String(_parents[1].get("parts", {}).get(slot, ""))
	parts[slot] = b_part if current == a_part else a_part
	_chosen_parts = parts
	_fuse_armed = false
	_rebuild()


## Socket doors wear the displayed parts. Same painted
## faces as before, now buttons in the one scheme.
func _refresh_sockets() -> void:
	if _socket_row == null or _parents.is_empty():
		return
	for child in _socket_row.get_children():
		_socket_row.remove_child(child)
		child.queue_free()
	_socket_buttons = []
	if _kit == null:
		_kit = UiKit.new(Palette.kit_config())
	var parts := _displayed_parts()
	for slot in ["head", "limbs", "hide", "tail"]:
		var part_id := String(parts.get(slot, ""))
		var part_name := String(Bloodlines.part(part_id).get(
			"name", slot.capitalize()))
		var door: Button = ButtonStyle.apply(
			_kit.button(part_name, {"variant": "primary"}))
		door.name = "Socket_" + slot
		door.add_theme_font_size_override("font_size", 18)
		door.custom_minimum_size = Vector2(0, 52)
		IconSet.on_button(door,
			IconSet.part_icon(part_id, slot), 30, true)
		door.pressed.connect(_swap_part.bind(slot))
		_socket_row.add_child(door)
		_socket_buttons.append(door)


func _rebuild() -> void:
	_refresh_weather()
	if _stamp_panel != null:
		_stamp_panel.visible = false
	_feed_t = -1.0
	_feed_hearts = []
	for child in _world.get_children():
		child.queue_free()
	var floor_mesh := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(8.8, 0.35, 6.4)
	floor_mesh.mesh = slab
	floor_mesh.position = Vector3(0, -0.2, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Palette.INDIGO_STONE.lightened(0.08)
	floor_mesh.material_override = mat
	_world.add_child(floor_mesh)
	# Dais, not a floating slab: a wider lower step, a
	# quiet gold trim on the top edge, and a gradient
	# skirt melting the stone into the painted floor.
	var step := MeshInstance3D.new()
	var step_mesh := BoxMesh.new()
	step_mesh.size = Vector3(10.4, 0.22, 8.0)
	step.mesh = step_mesh
	step.position = Vector3(0, -0.46, 0)
	var step_mat := StandardMaterial3D.new()
	step_mat.albedo_color = Palette.DEEP_INDIGO.lightened(0.10)
	step.material_override = step_mat
	_world.add_child(step)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Palette.GOLD.darkened(0.15)
	trim_mat.metallic = 0.5
	trim_mat.roughness = 0.4
	for edge in [
			[Vector3(0, -0.01, -3.2), Vector3(8.8, 0.05, 0.09)],
			[Vector3(0, -0.01, 3.2), Vector3(8.8, 0.05, 0.09)],
			[Vector3(-4.4, -0.01, 0), Vector3(0.09, 0.05, 6.4)],
			[Vector3(4.4, -0.01, 0), Vector3(0.09, 0.05, 6.4)]]:
		var trim := MeshInstance3D.new()
		var trim_mesh := BoxMesh.new()
		trim_mesh.size = edge[1]
		trim.mesh = trim_mesh
		trim.position = edge[0]
		trim.material_override = trim_mat
		_world.add_child(trim)
	StageEdges.dress(_world, "lab")
	# Etched ring under the result, Jade Cocoon center stage.
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.1
	_ring.mesh = torus
	_ring.position = RING_POS
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(0.55, 0.85, 0.90)
	_ring.material_override = _ring_mat
	_world.add_child(_ring)
	_parent_bodies = []
	_child_body = null
	_burst_rings = []
	_motes = []
	_name_label = null
	_result = _preview()
	if _parent_a_btn:
		_parent_a_btn.text = "A: " + String(_parents[0]["name"])
	if _parent_b_btn:
		_parent_b_btn.text = "B: " + String(_parents[1]["name"])
	if _meal_btn:
		_meal_btn.text = "Meal: " + Bloodlines.display_name(_meal)
		IconSet.on_button(_meal_btn, IconSet.meal_icon(_meal), 36)
	_refresh_choices()
	_refresh_sockets()
	var gs = get_node_or_null("/root/GameState")
	if _parents_in_roster():
		var lines: Array = ["Stored"]
		for creature in gs.roster():
			lines.append("%s  T%d bond %d" % [creature["name"], 5 - int(creature.get("tier", 1)), int(creature.get("bond", 0))])
		_roster_label.text = "\n".join(lines)
	else:
		_roster_label.text = "Stored\n%s\n%s" % [_parents[0]["name"], _parents[1]["name"]]
	_parent_spots = [Vector3(-2.1, 0, 0), Vector3(2.1, 0, 0)]
	for i in range(2):
		var body := CreatureBody.build(_parents[i], true)
		body.scale = Vector3.ONE * 1.35
		body.position = _parent_spots[i]
		body.rotation.y = -0.5 if i == 0 else PI + 0.5
		_world.add_child(body)
		_parent_bodies.append(body)
	if bool(_result.get("ok", false)):
		_child_body = CreatureBody.build(_result["child"], true)
		_child_body.position = CHILD_POS
		_child_body.scale = Vector3.ONE * CHILD_SCALE
		_world.add_child(_child_body)
		var child: Dictionary = _result["child"]
		var dominant_parent: Dictionary = _parents[0] if _result["dominant_id"] == _parents[0]["id"] else _parents[1]
		var stat_names := {"hp": "HP", "power": "Power", "guard": "Guard",
			"speed": "Speed", "poise": "Poise"}
		# One stat read, value and change together. The
		# old status printed every stat twice, once plain
		# and once as deltas, and the costs fell off the
		# bottom behind the parent doors.
		var stat_words: Array = []
		for key in ["hp", "power", "guard", "speed", "poise"]:
			var before := int(dominant_parent.get("stats", {}).get(key, 0))
			var after := int(child["stats"][key])
			if after != before:
				stat_words.append("%s %d (%+d)" % [
					stat_names[key], after, after - before])
			else:
				stat_words.append("%s %d" % [stat_names[key], after])
		var child_sig := Bloodlines.signature_for(
			String(child.get("dominant", "")),
			String(child.get("second", "")))
		var forbidden := bool(child_sig.get("forbidden", false))
		_status.text = "Meal: %s. %s leads.\nChild: %s, tier %d, %s signature%s, immune to %s. Trait: %s.\n%s.\nTap a part to swap whose it is. Tap Second or Trait to choose." % [
			Bloodlines.display_name(_meal), dominant_parent["name"],
			child["name"], 5 - int(child["tier"]),
			child["signature"], " FORBIDDEN" if forbidden else "",
			Bloodlines.display_name(child["immunity"]),
			Bloodlines.trait_line(child["trait"]),
			"  ".join(stat_words)]
		var costs := Fusion.cost_line(
			_result.get("costs", {}), _inventory())
		if costs != "":
			_status.text += "\n" + costs
		# The Core gate in plain words before confirming:
		# first obtain pays, a parent already carrying the
		# signature has paid it.
		if forbidden:
			_status.text += "\nHeirloom Core pays the first time this forbidden pair is made." \
				if _result.get("costs", {}).has("heirloom_core") \
				else "\nNo Heirloom Core: a parent already carries it."
	else:
		_status.text = "Cannot fuse: %s" % ", ".join(_result.get("errors", []))
		# A refused pair still prices itself: have against need
		# says what to go get, not only that something is short.
		var refused := Fusion.cost_line(
			_result.get("costs", {}), _inventory())
		if refused != "":
			_status.text += "\n" + refused
		_status.text += "\nTap a part to swap whose it is. Tap Second or Trait to choose."


## The confirmed fuse plays out instead of swapping bodies in
## a blink. State already saved by the core; this is the eyes
## and ears catching up with what the roster already knows.
func _start_reveal(child: Dictionary) -> void:
	_reveal_child = child
	_reveal_t = 0.0
	_named = false
	_celebrated = false
	for button in _buttons:
		button.disabled = true
	for door in _socket_buttons:
		door.disabled = true
	_status.text = "%s and %s step into the ring..." % [
		_parents[0]["name"], _parents[1]["name"]]
	var sig := Bloodlines.signature_for(
		String(child.get("dominant", "")),
		String(child.get("second", "")))
	_accent = UiMotion.merge_accent(
		bool(sig.get("forbidden", false)),
		String(child.get("dominant", "")) != ""
		and String(child.get("dominant", ""))
		== String(child.get("second", "")))
	var dominant: Color = CreatureBody.COLORS.get(
		String(child.get("dominant", "")), Color.WHITE)
	var second: Color = CreatureBody.COLORS.get(
		String(child.get("second", "")), Color(1.0, 0.84, 0.25))
	for i in range(int(_accent.get("rings", 2))):
		var burst := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.92
		torus.outer_radius = 1.0
		burst.mesh = torus
		burst.position = RING_POS + Vector3(0, 0.05 + 0.3 * i, 0)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var ring_color := second
		if bool(sig.get("forbidden", false)) and i > 0:
			ring_color = Palette.BRIGHT_GOLD
		mat.albedo_color = Color(dominant if i == 0 else ring_color, 0.0)
		burst.material_override = mat
		_world.add_child(burst)
		_burst_rings.append(burst)
	for i in range(int(_accent.get("motes", 16))):
		var mote := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.055
		ball.height = 0.11
		mote.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var mote_color := dominant if i % 2 == 0 else second
		if bool(sig.get("forbidden", false)) and i % 3 == 0:
			mote_color = Palette.BRIGHT_GOLD
		mat.albedo_color = Color(mote_color, 0.0)
		mote.material_override = mat
		mote.position = CHILD_POS
		_world.add_child(mote)
		_motes.append(mote)
	for note in reveal_notes(
			float(_accent.get("tone", 1046.0)),
			String(_reveal_child.get("second", "")) != ""):
		var delay := float(note["delay"])
		if delay <= 0.0:
			_tone(float(note["freq"]), float(note["dur"]),
				float(note["slide"]), 0.0, true)
		else:
			var answer := create_tween()
			answer.tween_interval(delay)
			answer.tween_callback(_tone.bind(
				float(note["freq"]), float(note["dur"]),
				float(note["slide"]), 0.0, true))


## The reveal arpeggio is music, not an effect: every
## note pays the Music row like ambience and the battle
## pulse, so a player who turned music down is not
## blasted by the ceremony. Pure table, pinned; junk
## accent reads the plain signature tone.
static func reveal_notes(accent_tone: float,
		has_second: bool) -> Array:
	var accent := accent_tone if is_finite(accent_tone) \
		and accent_tone > 0.0 else 1046.0
	var notes := [
		{"freq": 220.0, "dur": 0.9, "slide": 330.0,
			"delay": 0.0, "music": true},
		{"freq": 330.0, "dur": 0.9, "slide": 440.0,
			"delay": 0.0, "music": true},
		{"freq": 523.0, "dur": 0.35, "slide": 0.0,
			"delay": 1.5, "music": true},
		{"freq": 659.0, "dur": 0.35, "slide": 0.0,
			"delay": 1.5, "music": true},
		{"freq": 784.0, "dur": 0.4, "slide": 0.0,
			"delay": 1.66, "music": true},
		{"freq": accent, "dur": 0.55, "slide": 0.0,
			"delay": 1.82, "music": true},
	]
	if has_second:
		notes.append({"freq": 1318.0, "dur": 0.7,
			"slide": 0.0, "delay": 1.82, "music": true})
	return notes


func _process(delta: float) -> void:
	_process_feed(delta)
	# Ambience: the ring bubbles under play and shimmers
	# only while the staged preview can really fuse. The
	# ceremony owns the ear while it runs, so the clock
	# holds instead of bursting a note out after it.
	if _reveal_t < 0.0:
		_amb_clock += delta
		if _amb_clock >= Ambience.LAB_STEP_SEC:
			_amb_clock = 0.0
			_amb_step += 1
			_play_note(Ambience.lab_note(_amb_step,
				bool(_result.get("ok", false))))
	else:
		_amb_clock = 0.0
	if _reveal_t < 0.0:
		return
	_reveal_t += delta
	var pose := reveal_pose(_reveal_t)
	var ring_spots := [Vector3(-0.55, 0, 0.9), Vector3(0.55, 0, 0.9)]
	for i in range(_parent_bodies.size()):
		var body: Node3D = _parent_bodies[i]
		if not is_instance_valid(body):
			continue
		body.position = _parent_spots[i].lerp(
			ring_spots[i], float(pose["parent_in"]))
		body.visible = float(pose["parent_alpha"]) > 0.01
		_set_alpha(body, float(pose["parent_alpha"]))
	if _child_body != null and is_instance_valid(_child_body):
		var scale_v := CHILD_SCALE * float(pose["child_scale"])
		_child_body.scale = Vector3.ONE * scale_v
		_child_body.position = CHILD_POS + Vector3(
			0, float(pose["child_lift"]), 0)
		_child_body.rotation.y = float(pose["child_spin"])
	if _ring != null and is_instance_valid(_ring):
		var flare := float(pose["ring_flare"])
		var accent_flare := float(_accent.get("flare", 0.6))
		# Reduce motion keeps the gold, drops the swell.
		_ring.scale = Vector3.ONE if SettingsLive.reduce_motion() \
			else Vector3.ONE * (1.0 + 0.35 * flare * accent_flare)
		_ring_mat.albedo_color = Color(0.55, 0.85, 0.90).lerp(
			Palette.BRIGHT_GOLD,
			flare * (0.35 + 0.65 * float(_accent.get("gold", 0.25))))
	var burst := float(pose["burst"])
	for i in range(_burst_rings.size()):
		var ring: MeshInstance3D = _burst_rings[i]
		if not is_instance_valid(ring):
			continue
		var k := clampf(burst * 1.25 - 0.2 * i, 0.0, 1.0)
		ring.scale = Vector3.ONE * (0.6 + 2.6 * k)
		var mat := ring.material_override as StandardMaterial3D
		var color := mat.albedo_color
		color.a = 0.85 * sin(k * PI) if k > 0.0 else 0.0
		mat.albedo_color = color
	for i in range(_motes.size()):
		var mote: MeshInstance3D = _motes[i]
		if not is_instance_valid(mote):
			continue
		var angle := TAU * float(i) / _motes.size()
		var reach := 1.5 * burst
		mote.position = CHILD_POS + Vector3(
			cos(angle) * reach, 0.4 + 1.6 * burst
			+ 0.25 * sin(angle * 3.0), sin(angle) * reach * 0.6)
		var mat := mote.material_override as StandardMaterial3D
		var color := mat.albedo_color
		color.a = sin(clampf(burst, 0.0, 1.0) * PI)
		mat.albedo_color = color
	if _reveal_t >= 1.5 and not _named:
		_named = true
		_name_label = Label3D.new()
		_name_label.text = String(_reveal_child.get("name", ""))
		_name_label.position = CHILD_POS + Vector3(0, 2.3, 0)
		_name_label.font_size = 96
		_name_label.pixel_size = 0.006
		_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_name_label.no_depth_test = true
		_name_label.modulate = Color(1.0, 0.92, 0.60)
		_name_label.outline_size = 16
		_world.add_child(_name_label)
		_status.text = "Fused. %s joins the squad. Parents stay in the lineage codex." % _reveal_child["name"]
		var sig := Bloodlines.signature_for(
			String(_reveal_child.get("dominant", "")),
			String(_reveal_child.get("second", "")))
		var sig_line := String(sig.get("name", ""))
		if bool(sig.get("forbidden", false)):
			sig_line += "  FORBIDDEN"
			_stamp_panel.add_theme_stylebox_override("panel",
				Palette.panel_style(0.96, Palette.BRIGHT_GOLD))
			_stamp_label.add_theme_color_override("font_color",
				Palette.BRIGHT_GOLD)
		else:
			_stamp_panel.add_theme_stylebox_override("panel",
				Palette.panel_style(0.94))
			_stamp_label.add_theme_color_override("font_color",
				Palette.CREAM)
		_stamp_label.text = "%s\n%s" % [
			String(_reveal_child.get("name", "")), sig_line]
		_stamp_panel.visible = true
		if _name_label != null and is_instance_valid(_name_label):
			_name_label.visible = false
		UiMotion.stamp(_stamp_panel)
	if _name_label != null and is_instance_valid(_name_label):
		_name_label.position.y = CHILD_POS.y + 2.3 \
			+ (0.0 if SettingsLive.reduce_motion() else \
			0.3 * clampf((_reveal_t - 1.5) / 1.3, 0.0, 1.0))
	if _reveal_t >= REVEAL_TIME:
		_reveal_t = -1.0
		_celebrated = true
		for button in _buttons:
			button.disabled = false
		_status.text += "\nPick a parent or meal for the next pair."


## Bond feed beat: fed parents hop, hearts rise over them.
## Presentation only, bond already saved by the core path.
func _start_feed_beat(slots: Array) -> void:
	_feed_slots = slots.duplicate()
	_feed_hearts = []
	_feed_t = 0.0
	for slot in slots:
		var heart := Node3D.new()
		heart.name = "FeedHeart"
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.98, 0.45, 0.62, 0.0)
		for lobe_x in [-0.14, 0.14]:
			var lobe := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = 0.17
			ball.height = 0.34
			lobe.mesh = ball
			lobe.position = Vector3(lobe_x, 0.08, 0)
			lobe.material_override = mat
			heart.add_child(lobe)
		var point := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.24
		cone.bottom_radius = 0.0
		cone.height = 0.42
		point.mesh = cone
		point.position = Vector3(0, -0.12, 0)
		point.material_override = mat
		heart.add_child(point)
		heart.position = _parent_spots[slot] + Vector3(0, 2.2, 0)
		_world.add_child(heart)
		_feed_hearts.append(heart)


func _process_feed(delta: float) -> void:
	if _feed_t < 0.0:
		return
	_feed_t += delta
	var pose := UiMotion.feed_pose(_feed_t)
	for i in range(_feed_hearts.size()):
		var heart: Node3D = _feed_hearts[i]
		if not is_instance_valid(heart):
			continue
		var slot: int = _feed_slots[i]
		heart.position = _parent_spots[slot] + Vector3(
			0, 2.2 + float(pose["heart_y"]), 0)
		heart.scale = Vector3.ONE * float(pose["heart_scale"])
		for part in heart.get_children():
			var mat := (part as MeshInstance3D).material_override \
				as StandardMaterial3D
			var color := mat.albedo_color
			color.a = float(pose["heart_alpha"])
			mat.albedo_color = color
		if slot < _parent_bodies.size() \
				and is_instance_valid(_parent_bodies[slot]):
			_parent_bodies[slot].position.y = float(pose["hop"])
	if _feed_t >= UiMotion.FEED_TIME:
		_feed_t = -1.0
		for heart in _feed_hearts:
			if is_instance_valid(heart):
				heart.queue_free()
		_feed_hearts = []
		for body in _parent_bodies:
			if is_instance_valid(body):
				body.position.y = 0.0


## First order after the ceremony clears the stage to a fresh
## pair, then that order runs on the fresh pair as tapped.
func _end_celebration() -> void:
	if not _celebrated:
		return
	_celebrated = false
	_reset_parents()
	_rebuild()


func _set_alpha(root: Node, alpha: float) -> void:
	if root is MeshInstance3D:
		var mat := (root as MeshInstance3D).material_override \
			as StandardMaterial3D
		if mat != null:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var color := mat.albedo_color
			color.a = alpha
			mat.albedo_color = color
	for child in root.get_children():
		_set_alpha(child, alpha)


## Play one ambience note (and its answer, when it has one).
## Silent steps arrive as empty dictionaries and stay silent.
func _play_note(note: Dictionary) -> void:
	if note.is_empty():
		return
	_tone(float(note["freq"]), float(note["dur"]),
		float(note["slide"]), float(note["volume_db"]), true)
	if note.has("answer"):
		var answer := create_tween()
		answer.tween_interval(float(note["answer_delay"]))
		answer.tween_callback(_tone.bind(
			float(note["answer"]), float(note["dur"]),
			float(note["slide"]),
			float(note["volume_db"]) - 2.0, true))


## Tones play through the one bank in UiSound; this
## scene keeps only its note tables.
func _tone(freq: float, dur: float, slide: float,
		volume_db := 0.0, music := false) -> void:
	var sound = get_node_or_null("/root/UiSound")
	if sound:
		sound.play_tone(freq, dur, slide, "sine", volume_db,
			0.244, music)
