extends Node3D
## Fusion lab in 3D. Two bonded parents, the meal decides who
## leads, the child preview stands between them wearing its parts.
## Exact preview, no dice: what you see is what fusion makes.

const Fusion = preload("res://src/fusion.gd")
const Creatures = preload("res://src/creatures.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")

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


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.15
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.16, 0.14, 0.34)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.75, 0.85)
	environment.ambient_light_energy = 0.75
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
	layer.add_child(_roster_label)
	_status = Label.new()
	place(_status, 0.0, 1.0, 1.0, 1.0, 30, -450, -30, -255)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 27)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_status)
	_meal_btn = _button(layer, "Meal", Vector2(30, 1140), func() -> void:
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


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable, width := 150.0) -> Button:
	if _kit == null:
		_kit = UiKit.new({"preset": "dark"})
	var button: Button = _kit.button(text, {"variant": "primary"})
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
	return button


func _favorite_meals() -> Array:
	if _parents.size() < 2:
		return ["bread", "ember_pepper_skewer"]
	return [
		String(Bloodlines.FAVORITE_MEAL.get(_parents[0].get("dominant", ""), "bread")),
		String(Bloodlines.FAVORITE_MEAL.get(_parents[1].get("dominant", ""), "bread")),
	]


func _cycle_parent(slot: int) -> void:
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


func _preview() -> Dictionary:
	var gs = get_node_or_null("/root/GameState")
	var trait_id := String(_parents[1].get("trait", "")) if _meal == _favorite_meals()[1] else String(_parents[0].get("trait", ""))
	return Fusion.preview(_parents[0], _parents[1], {
		"meal": _meal,
		"trait": trait_id,
		"roster_size": gs.roster().size() if gs != null and gs.expedition != null else 4,
		"inventory": gs.inventory if gs != null and gs.expedition != null else {"bread": 1, "ember_pepper_skewer": 1},
		"child_id": "chimera_%d" % (gs.codex.size() + gs.roster().size() if gs != null and gs.expedition != null else 1),
	})


func _fuse() -> void:
	if bool(_result.get("ok", false)) and not _fuse_armed:
		_fuse_armed = true
		_status.text = "Fuse %s and %s forever? Parents leave the roster, child joins. Tap Fuse again to confirm." % [_parents[0]["name"], _parents[1]["name"]]
		return
	_fuse_armed = false
	if not bool(_result.get("ok", false)):
		_status.text = "Cannot fuse: %s" % ", ".join(_result.get("errors", []))
		return
	var gs = get_node_or_null("/root/GameState")
	var done: Dictionary
	if gs != null and gs.expedition != null:
		done = gs.fuse(_parents[0]["id"], _parents[1]["id"],
			{"meal": _meal, "trait": String(_result["child"].get("trait", ""))})
	else:
		var roster: Array = _parents.duplicate()
		roster.append({"id": "spare_one"})
		roster.append({"id": "spare_two"})
		var inventory := {"bread": 1, "ember_pepper_skewer": 1}
		done = Fusion.confirm(roster, inventory, _result)
	if bool(done["ok"]):
		_status.text = "Fused. %s joins the squad. Parents stay in the lineage codex." % done["child"]["name"]
		_reset_parents()
		_rebuild()
		_status.text += "\nFresh bonded pair ready."


func _rebuild() -> void:
	for child in _world.get_children():
		child.queue_free()
	var floor_mesh := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(40.0, 0.35, 24.0)
	floor_mesh.mesh = slab
	floor_mesh.position = Vector3(0, -0.2, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.22, 0.42)
	floor_mesh.material_override = mat
	_world.add_child(floor_mesh)
	# Etched ring under the result, Jade Cocoon center stage.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.1
	ring.mesh = torus
	ring.position = Vector3(0, 0.06, 0.9)
	ring.rotation.x = PI / 2.0
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.55, 0.85, 0.90)
	ring.material_override = ring_mat
	_world.add_child(ring)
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
	var spots := [Vector3(-2.1, 0, 0), Vector3(2.1, 0, 0)]
	for i in range(2):
		var body := CreatureBody.build(_parents[i], true)
		body.scale = Vector3.ONE * 1.35
		body.position = spots[i]
		body.rotation.y = -0.5 if i == 0 else PI + 0.5
		_world.add_child(body)
	if bool(_result.get("ok", false)):
		var child_body := CreatureBody.build(_result["child"], true)
		child_body.position = Vector3(0, 0.15, 0.9)
		child_body.scale = Vector3.ONE * 1.65
		_world.add_child(child_body)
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
		var cost_words: Array = []
		for item in _result.get("costs", {}):
			cost_words.append("%s x%d" % [Bloodlines.display_name(item),
				int(_result["costs"][item])])
		if not cost_words.is_empty():
			_status.text += "\nFuse costs: " + ", ".join(cost_words) + "."
	else:
		_status.text = "Cannot fuse: %s" % ", ".join(_result.get("errors", []))
