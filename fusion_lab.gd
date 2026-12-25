extends Node3D
## Fusion lab in 3D. Two bonded parents, the meal decides who
## leads, the child preview stands between them wearing its parts.
## Exact preview, no dice: what you see is what fusion makes.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const Backdrop = preload("res://src/backdrop.gd")
const Fusion = preload("res://src/fusion.gd")
const Creatures = preload("res://src/creatures.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const Ambience = preload("res://src/ambience.gd")

var _meal := "bread" # Shell favorite: Shell leads
var _world: Node3D
var _status: Label
var _parents: Array = []
var _result: Dictionary = {}
var _roster_label: Label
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


## Android Back goes up a screen: to the map.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://expedition.tscn")


func _build_stage() -> void:
	Backdrop.install(self, "lab")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.86, 0.64)
	sun.light_energy = 1.1
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_color = Color(0.16, 0.14, 0.34)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.52, 0.82)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3.6, 8.6)
	add_child(camera)
	camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)
	_world = Node3D.new()
	add_child(_world)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "Fusion Lab"
	place(title, 0.0, 0.0, 1.0, 0.0, 30, 24, -540, 84)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(title)
	_roster_label = Label.new()
	place(_roster_label, 0.0, 0.0, 1.0, 0.0, 30, 90, -30, 390)
	_roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roster_label.add_theme_font_size_override("font_size", 26)
	_roster_label.add_theme_color_override("font_color", Color(0.80, 0.90, 1.0))
	_roster_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_roster_label.add_theme_constant_override("shadow_offset_x", 2)
	_roster_label.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_roster_label, 0, 0, 0, 0, 30, 110, 430, 440)
	layer.add_child(_roster_label)
	_status = Label.new()
	place(_status, 0.0, 1.0, 1.0, 1.0, 30, -450, -30, -255)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 27)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_status, 0, 1, 0, 1, 30, -260, 460, -30)
	layer.add_child(_status)
	_meal_btn = _button(layer, "Meal", Vector2(30, 1140), func() -> void:
		_end_celebration()
		var favorites := _favorite_meals()
		_meal = favorites[1] if _meal == favorites[0] else favorites[0]
		_fuse_armed = false
		_rebuild(), 320.0)
	_button(layer, "Feed", Vector2(370, 1140), func() -> void: _feed())
	_button(layer, "Fuse", Vector2(540, 1140), func() -> void: _fuse())
	_button(layer, "Title", Vector2(200, 24), func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null:
			gs.return_to_title(get_tree())
		else:
			get_tree().change_scene_to_file("res://title.tscn"))
	_button(layer, "Farm", Vector2(370, 24), func() -> void:
		get_tree().change_scene_to_file("res://homestead.tscn"))
	_button(layer, "Map", Vector2(540, 24), func() -> void:
		get_tree().change_scene_to_file("res://expedition.tscn"))
	_parent_a_btn = _button(layer, "Parent A", Vector2(30, 1040), func() -> void: _cycle_parent(0), 320.0)
	_parent_b_btn = _button(layer, "Parent B", Vector2(370, 1040), func() -> void: _cycle_parent(1), 320.0)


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


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable, width := 150.0) -> Button:
	if _kit == null:
		_kit = UiKit.new({"preset": "dark"})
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
	_meal = _favorite_meals()[1]
	_rebuild()


func _feed() -> void:
	_end_celebration()
	# Daily favorite gift: bond toward the full-bond fusion gate.
	# Every parent gets a named outcome; silence reads as broken.
	var gs = get_node_or_null("/root/GameState")
	var lines: Array = []
	for parent in _parents:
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
			lines.append("%s ate %s. Bond %d of 3." % [
				parent["name"], meal_name, int(parent["bond"])])
	if gs != null:
		gs.save_game()
	_rebuild()
	_status.text += "\n" + "\n".join(lines)


func _reset_parents() -> void:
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


## The pantry the preview prices against: the real empire's,
## or the demo pair's. One gate, so cost words and the fuse
## itself always read the same shelves.
func _inventory() -> Dictionary:
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition != null:
		return gs.inventory
	return {"bread": 1, "ember_pepper_skewer": 1}


func _preview() -> Dictionary:
	var gs = get_node_or_null("/root/GameState")
	var trait_id := String(_parents[1].get("trait", "")) if _meal == _favorite_meals()[1] else String(_parents[0].get("trait", ""))
	return Fusion.preview(_parents[0], _parents[1], {
		"meal": _meal,
		"trait": trait_id,
		"roster_size": gs.roster().size() if gs != null and gs.expedition != null else 4,
		"inventory": _inventory(),
		"child_id": "chimera_%d" % (gs.codex.size() + gs.roster().size() if gs != null and gs.expedition != null else 1),
	})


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
	var in_roster := false
	if gs != null and gs.expedition != null:
		var ids: Array = []
		for creature in gs.roster():
			ids.append(String(creature["id"]))
		in_roster = ids.has(String(_parents[0]["id"])) \
			and ids.has(String(_parents[1]["id"]))
	if in_roster:
		done = gs.fuse(_parents[0]["id"], _parents[1]["id"],
			{"meal": _meal, "trait": String(_result["child"].get("trait", ""))})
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


func _rebuild() -> void:
	for child in _world.get_children():
		child.queue_free()
	var floor_mesh := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(10.0, 0.35, 7.0)
	floor_mesh.mesh = slab
	floor_mesh.position = Vector3(0, -0.2, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.22, 0.42)
	floor_mesh.material_override = mat
	_world.add_child(floor_mesh)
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
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.expedition != null:
		var lines: Array = ["Stored"]
		for creature in gs.roster():
			lines.append("%s  T%d bond %d" % [creature["name"], int(creature.get("tier", 1)), int(creature.get("bond", 0))])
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
		var deltas: Array = []
		for key in ["hp", "power", "guard", "speed", "poise"]:
			var before := int(dominant_parent.get("stats", {}).get(key, 0))
			var after := int(child["stats"][key])
			if after != before:
				deltas.append("%s %d (%+d)" % [stat_names[key], after, after - before])
		var delta_text := "  ".join(deltas) if not deltas.is_empty() else "stats held"
		_status.text = "%s + %s, result in the ring.\nMeal: %s. %s leads.\nChild: %s, tier %d, %s signature, immune to %s.\nHP %d Power %d Guard %d Speed %d Poise %d. Trait: %s." % [
			_parents[0]["name"], _parents[1]["name"],
			Bloodlines.display_name(_meal), dominant_parent["name"],
			child["name"], child["tier"],
			child["signature"], Bloodlines.display_name(child["immunity"]),
			child["stats"]["hp"], child["stats"]["power"], child["stats"]["guard"],
			child["stats"]["speed"], child["stats"]["poise"],
			Bloodlines.trait_line(child["trait"])]
		_status.text += "\n" + delta_text
		var costs := Fusion.cost_line(
			_result.get("costs", {}), _inventory())
		if costs != "":
			_status.text += "\n" + costs
	else:
		_status.text = "Cannot fuse: %s" % ", ".join(_result.get("errors", []))
		# A refused pair still prices itself: have against need
		# says what to go get, not only that something is short.
		var refused := Fusion.cost_line(
			_result.get("costs", {}), _inventory())
		if refused != "":
			_status.text += "\n" + refused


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
	_status.text = "%s and %s step into the ring..." % [
		_parents[0]["name"], _parents[1]["name"]]
	var dominant: Color = CreatureBody.COLORS.get(
		String(child.get("dominant", "")), Color.WHITE)
	var second: Color = CreatureBody.COLORS.get(
		String(child.get("second", "")), Color(1.0, 0.84, 0.25))
	for i in range(2):
		var burst := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.92
		torus.outer_radius = 1.0
		burst.mesh = torus
		burst.position = RING_POS + Vector3(0, 0.05 + 0.3 * i, 0)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(dominant if i == 0 else second, 0.0)
		burst.material_override = mat
		_world.add_child(burst)
		_burst_rings.append(burst)
	for i in range(16):
		var mote := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.055
		ball.height = 0.11
		mote.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(dominant if i % 2 == 0 else second, 0.0)
		mote.material_override = mat
		mote.position = CHILD_POS
		_world.add_child(mote)
		_motes.append(mote)
	_tone(220.0, 0.9, 330.0)
	_tone(330.0, 0.9, 440.0)
	var tween := create_tween()
	tween.tween_interval(1.5)
	tween.tween_callback(func() -> void:
		_tone(523.0, 0.35, 0.0)
		_tone(659.0, 0.35, 0.0))
	tween.tween_interval(0.16)
	tween.tween_callback(func() -> void: _tone(784.0, 0.4, 0.0))
	tween.tween_interval(0.16)
	tween.tween_callback(func() -> void:
		_tone(1046.0, 0.55, 0.0)
		if String(_reveal_child.get("second", "")) != "":
			_tone(1318.0, 0.7, 0.0))


func _process(delta: float) -> void:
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
		_ring.scale = Vector3.ONE * (1.0 + 0.35 * flare)
		_ring_mat.albedo_color = Color(0.55, 0.85, 0.90).lerp(
			Color(1.0, 0.84, 0.25), flare)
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
	if _name_label != null and is_instance_valid(_name_label):
		_name_label.position.y = CHILD_POS.y + 2.3 \
			+ 0.3 * clampf((_reveal_t - 1.5) / 1.3, 0.0, 1.0)
	if _reveal_t >= REVEAL_TIME:
		_reveal_t = -1.0
		_celebrated = true
		for button in _buttons:
			button.disabled = false
		_status.text += "\nPick a parent or meal for the next pair."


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
		float(note["slide"]), float(note["volume_db"]))
	if note.has("answer"):
		var answer := create_tween()
		answer.tween_interval(float(note["answer_delay"]))
		answer.tween_callback(_tone.bind(
			float(note["answer"]), float(note["dur"]),
			float(note["slide"]),
			float(note["volume_db"]) - 2.0))


## Tones play through the one bank in UiSound; this
## scene keeps only its note tables.
func _tone(freq: float, dur: float, slide: float,
		volume_db := 0.0) -> void:
	var sound = get_node_or_null("/root/UiSound")
	if sound:
		sound.play_tone(freq, dur, slide, "sine", volume_db)
