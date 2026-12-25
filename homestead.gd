extends Node3D
## Homestead in 3D. Everything is 3D: plots, crops, hens, mill,
## oven, and worker bodies standing at their chores. Tap a plot
## to do its next chore by hand: till, sow wheat, water, harvest.
## Assign the demo crew and watch chores leave your hands.
## Seasons stay off for v1.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const Backdrop = preload("res://src/backdrop.gd")
const Homestead = preload("res://src/homestead.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const CreatureRig = preload("res://src/creature_rig.gd")
const Creatures = preload("res://src/creatures.gd")
const UiKit = preload("res://addons/ui_kit/ui_kit.gd")
const TalkBubble = preload("res://addons/talk_bubble/talk_bubble.gd")
const Chatter = preload("res://src/chatter.gd")
const Ambience = preload("res://src/ambience.gd")
const Hud = preload("res://addons/hud_kit/hud_kit.gd")
const DawnBanner = preload("res://src/dawn_banner.gd")
const RecipePanel = preload("res://addons/recipe_panel/recipe_panel.gd")
const Bloodlines = preload("res://src/bloodlines.gd")

var farm = Homestead.new()
var _message := "Tap a plot: till, sow, water, harvest."
var _camera: Camera3D
var _world: Node3D
var _title: Label
var _status: Label
var _sow_crop := "wheat"
var _sow_button: Button
var _report_panel: Panel
var _report_label: Label
var _kit = null
var _kitchen_button: Button
var _recipe_panel = null
var _workers_button: Button
var _eggs_button: Button
## Farm life, rebuilt with the world: worker bodies working
## their chores, hens pecking, the mill wheel turning while
## grain waits, oven smoke while something cooks. Entries
## hold the node, its home spot, and a phase so nothing
## moves in lockstep.
var _worker_bodies: Array = []
var _hens: Array = []
var _mill_wheel: MeshInstance3D
var _smoke_puffs: Array = []
var _life_t := 0.0
var _next_chatter := Chatter.FIRST_SEC
var _last_speaker := -1
var _chat_rng := RandomNumberGenerator.new()
var _mill_spin := 0.0
var _amb_clock := 0.0
var _amb_step := 0
# Dawn banner (hud_kit), same gate as the map: queued at
# End Day, fired when the night report is dismissed.
var _hud = null
var _pending_dawn: Dictionary = {}
# Walkable farm (Micheal, 2026-12-25): you are an actor
# on the ground. Tap ground to walk, tap a plot and he
# walks to it and does the chore on arrival.
var _avatar: Node3D
var _avatar_target := Vector3(2.0, 0, 5.2)
var _avatar_leg_l: MeshInstance3D
var _avatar_leg_r: MeshInstance3D
var _pending_plot := -1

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
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.homestead != null:
		farm = gs.homestead
	_build_stage()
	_build_ui()
	_rebuild_world()


## Android Back: close the open panel first, then up
## to the map.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _recipe_panel != null and _recipe_panel.visible:
		_recipe_panel.visible = false
		return
	if _report_panel != null and _report_panel.visible:
		_report_panel.visible = false
		return
	get_tree().change_scene_to_file("res://expedition.tscn")


## A hen at her day: peck, peck, look around, shuffle a
## little circle. Pure math, pinned by the suite. peck is
## 0..1 head dip, offset wanders around her spot, turn is
## her facing. Most of the cycle her head is up: a hen that
## pecks without pause reads as a machine.
static func hen_pose(time: float, phase: float) -> Dictionary:
	var t := time + phase
	var cycle := fposmod(t * 0.45, 1.0)
	var peck := 0.0
	if cycle < 0.36:
		peck = pow(absf(sin(cycle / 0.36 * PI * 2.0)), 1.5)
	return {
		"peck": peck,
		"offset": Vector3(0.18 * sin(t * 0.31), 0.0,
			0.18 * cos(t * 0.23)),
		"turn": 0.9 * sin(t * 0.31 + 1.2),
	}


## Farm life. Workers work their chore pose, hens peck, the
## wheel turns only while the mill queue holds grain, smoke
## rises only while the oven cooks: motion means work is
## really queued, stillness means it is not.
func _process(delta: float) -> void:
	_life_t += delta
	if _avatar != null:
		var to_target := _avatar_target - _avatar.position
		to_target.y = 0.0
		var dist := to_target.length()
		if dist > 0.08:
			var step := minf(dist, delta * 2.6)
			_avatar.position += to_target.normalized() * step
			_avatar.rotation.y = atan2(to_target.x, to_target.z)
			var swing := sin(_life_t * 10.0) * 0.5
			if _avatar_leg_l != null:
				_avatar_leg_l.rotation.x = swing
				_avatar_leg_r.rotation.x = -swing
			_avatar.position.y = absf(sin(_life_t * 10.0)) * 0.05
		else:
			_avatar.position.y = 0.0
			if _avatar_leg_l != null:
				_avatar_leg_l.rotation.x = 0.0
				_avatar_leg_r.rotation.x = 0.0
			if _pending_plot >= 0:
				var index := _pending_plot
				_pending_plot = -1
				var did: String = farm.tend(index, _sow_crop)
				_message = "Plot %d: %s." % [index + 1, did] \
					if did != "" else \
					"Plot %d needs time or seed." % (index + 1)
				_rebuild_world()
		# Camera follows the actor, yard stays framed.
		var cam_goal := _avatar.position + Vector3(8.2, 7.6, 8.2)
		_camera.position = _camera.position.lerp(cam_goal,
			clampf(delta * 2.5, 0.0, 1.0))
		_camera.look_at(_avatar.position + Vector3(-0.6, 0, -0.6),
			Vector3.UP)
	# Ambience: hens cluck, the oven crackles only while it
	# cooks, the mill creaks only while grain waits. The
	# schedule is pure (src/ambience); the farm feeds it
	# the real queues so sound never lies about work.
	_amb_clock += delta
	if _amb_clock >= Ambience.FARM_STEP_SEC:
		_amb_clock = 0.0
		_amb_step += 1
		_play_note(Ambience.farm_note(_amb_step,
			farm.station_queue("oven") > 0,
			farm.station_queue("mill") > 0,
			farm.hens.size()))
	for entry in _worker_bodies:
		var body: Node3D = entry["body"]
		if not is_instance_valid(body):
			continue
		if bool(entry.get("ko", false)):
			continue # down at its post: no chore motion
		var pose := CreatureRig.chore_pose(
			String(entry["job"]), _life_t,
			float(entry["phase"]))
		body.position = (entry["home"] as Vector3) \
			+ (pose["offset"] as Vector3)
		body.rotation = Vector3(0.0,
			-PI / 4.0 + float(pose["turn"]),
			float(pose["lean"]))
	for entry in _worker_bodies:
		if is_instance_valid(entry["bubble"]):
			TalkBubble.tick(entry["bubble"], _life_t)
	if _life_t >= _next_chatter:
		# Only awake workers mutter. Pick among the awake, then
		# map back, so a KO worker never talks in its sleep.
		var awake: Array = []
		for wi in range(_worker_bodies.size()):
			if not bool(_worker_bodies[wi].get("ko", false)):
				awake.append(wi)
		var pick := Chatter.pick(awake.size(),
			awake.find(_last_speaker), _chat_rng)
		var who: int = int(awake[pick]) if pick >= 0 else -1
		if who >= 0 and is_instance_valid(
				_worker_bodies[who]["bubble"]):
			_last_speaker = who
			TalkBubble.show_content(
				_worker_bodies[who]["bubble"],
				TalkBubble.roll_content(_chat_rng), _life_t)
		_next_chatter = _life_t + Chatter.gap(_chat_rng)
	for entry in _hens:
		var hen: Node3D = entry["body"]
		if not is_instance_valid(hen):
			continue
		var pose := hen_pose(_life_t, float(entry["phase"]))
		hen.position = (entry["home"] as Vector3) \
			+ (pose["offset"] as Vector3)
		hen.rotation.y = float(pose["turn"])
		var head: Node3D = entry["head"]
		head.rotation.z = -0.85 * float(pose["peck"])
		head.position.y = 0.48 - 0.22 * float(pose["peck"])
	if _mill_wheel != null and is_instance_valid(_mill_wheel) \
			and farm.station_queue("mill") > 0:
		# The torus axis is Y; stand it up, then spin it in
		# its own plane. Euler angles would tumble it.
		_mill_spin += delta * 1.4
		_mill_wheel.basis = Basis(Vector3.RIGHT, PI / 2.0) \
			* Basis(Vector3.UP, _mill_spin)
	for i in range(_smoke_puffs.size()):
		var puff: MeshInstance3D = _smoke_puffs[i]
		if not is_instance_valid(puff):
			continue
		var k := fposmod(_life_t * 0.35
			+ float(i) / float(maxi(_smoke_puffs.size(), 1)),
			1.0)
		puff.position = Vector3(5.6 + 0.25 * k,
			1.75 + 0.9 * k, 1.9)
		var grow := 0.6 + 1.1 * k
		puff.scale = Vector3.ONE * grow
		var mat := puff.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = 0.55 * (1.0 - k)


func _build_avatar() -> void:
	_avatar = Node3D.new()
	_avatar.position = _avatar_target
	add_child(_avatar)
	_box(_avatar, Vector3(0, 0.78, 0), Vector3(0.42, 0.62, 0.30),
		Color(0.30, 0.42, 0.68))
	_sphere(_avatar, Vector3(0, 1.28, 0), 0.21,
		Color(0.92, 0.72, 0.55))
	_box(_avatar, Vector3(0, 1.46, 0), Vector3(0.58, 0.07, 0.58),
		Color(0.85, 0.68, 0.30))
	_box(_avatar, Vector3(0, 1.56, 0), Vector3(0.34, 0.16, 0.34),
		Color(0.85, 0.68, 0.30))
	_box(_avatar, Vector3(-0.30, 0.82, 0), Vector3(0.14, 0.52, 0.14),
		Color(0.30, 0.42, 0.68))
	_box(_avatar, Vector3(0.30, 0.82, 0), Vector3(0.14, 0.52, 0.14),
		Color(0.30, 0.42, 0.68))
	_avatar_leg_l = _box(_avatar, Vector3(-0.12, 0.26, 0),
		Vector3(0.16, 0.52, 0.16), Color(0.36, 0.28, 0.20))
	_avatar_leg_r = _box(_avatar, Vector3(0.12, 0.26, 0),
		Vector3(0.16, 0.52, 0.16), Color(0.36, 0.28, 0.20))


func _build_stage() -> void:
	Backdrop.install(self, "farm")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.15
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_color = Color(0.40, 0.62, 0.82)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.82, 0.85)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)
	_camera = Camera3D.new()
	_camera.position = Vector3(8.6, 9.2, 8.6)
	add_child(_camera)
	_camera.look_at(Vector3(1.5, 0, 1.5), Vector3.UP)
	_world = Node3D.new()
	add_child(_world)
	# Ground continues past the yard, no slab edge.
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(90, 90)
	ground.mesh = ground_mesh
	ground.position = Vector3(2.5, -0.36, 2.5)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.26, 0.42, 0.22)
	ground.material_override = ground_mat
	add_child(ground)
	_build_avatar()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_title = Label.new()
	place(_title, 0.0, 0.0, 1.0, 0.0, 30, 20, -30, 76)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 36)
	_title.add_theme_color_override("font_color", Color.WHITE)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_title.add_theme_constant_override("shadow_offset_x", 2)
	_title.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_title)
	_status = Label.new()
	place(_status, 0.0, 0.0, 1.0, 0.0, 30, 84, -30, 200)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 27)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(_status, 0, 0, 0, 0, 30, 110, 430, 520)
	layer.add_child(_status)
	_sow_button = _button(layer, "Sow: wheat", Vector2(30, 24), func() -> void:
		_sow_crop = "turnip" if _sow_crop == "wheat" else ("ember_pepper" if _sow_crop == "turnip" else "wheat")
		_sow_button.text = "Sow: " + _sow_crop.replace("_", " "))
	# One Kitchen door instead of seven cost-only buttons: the
	# recipe panel shows have against need, whose favorite a
	# meal is, and what is already queued, before any tap spends.
	_kitchen_button = _button(layer, "Kitchen", Vector2(30, 890), func() -> void:
		_open_kitchen(), 320.0)
	_eggs_button = _button(layer, "Eggs", Vector2(370, 890), func() -> void:
		_message = "Collected %d eggs." % farm.collect_eggs()
		_refresh())
	var hour_button := _button(layer, "+1 hour", Vector2(540, 890), func() -> void:
		farm.advance(30.0)
		_message = "An hour passes."
		_rebuild_world())
	var end_button := _button(layer, "End day", Vector2(30, 980), func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null and gs.homestead == farm:
			var result: Dictionary = gs.end_day()
			_message = "Day %d begins." % int(result["day"])
			_pending_dawn = DawnBanner.spec(int(result["day"]),
				DawnBanner.raided_names(gs.expedition.nodes,
					result["expedition"].get("raided", [])),
				gs.objective())
			_show_report(String(result["report"]))
		else:
			var left: float = 720.0 - farm.clock.seconds_into_day
			farm.advance(left)
			_message = "Day %d. Crops and stations ran." % farm.clock.day
			_pending_dawn = DawnBanner.spec(farm.clock.day, [], "")
			_fire_dawn()
		_rebuild_world())
	_workers_button = _button(layer, "Assign\nworkers", Vector2(200, 980), func() -> void:
		_assign_demo_workers())
	_workers_button.add_theme_font_size_override("font_size", 20)
	var lab_button := _button(layer, "Lab", Vector2(370, 980), func() -> void:
		get_tree().change_scene_to_file("res://fusion_lab.tscn"))
	var map_button := _button(layer, "Map", Vector2(540, 24), func() -> void:
		get_tree().change_scene_to_file("res://expedition.tscn"))
	# The farm teaches standing still: this hint never gets
	# overwritten by the last action's message.
	var hint := Label.new()
	hint.text = "Tap ground to walk. Tap a plot and he works it.\nKitchen queues the mill and oven. End day feeds everyone."
	place(hint, 0.0, 1.0, 1.0, 1.0, 30, -190, -30, -110)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 25)
	hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.70))
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	Screen.wide(hint, 0, 1, 0, 1, 30, -130, 560, -24)
	layer.add_child(hint)
	var title_button := _button(layer, "Title", Vector2(540, 980), func() -> void:
		var gs = get_node_or_null("/root/GameState")
		if gs != null:
			gs.return_to_title(get_tree())
		else:
			get_tree().change_scene_to_file("res://title.tscn"))
	_report_panel = Panel.new()
	place(_report_panel, 0.5, 0.5, 0.5, 0.5, -310, -340, 310, 340)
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
	place(_report_label, 0.0, 0.0, 1.0, 1.0, 32, 28, -32, -140)
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.add_theme_font_size_override("font_size", 30)
	_report_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	_report_panel.add_child(_report_label)
	var ok_button := _kit_button("Morning")
	place(ok_button, 0.5, 1.0, 0.5, 1.0, -130, -120, 130, -44)
	ok_button.add_theme_font_size_override("font_size", 32)
	ok_button.pressed.connect(func() -> void:
		_report_panel.visible = false
		_fire_dawn())
	_report_panel.add_child(ok_button)
	# Kitchen panel (recipe_panel addon, verbatim): rows come
	# from farm.recipe_rows, craft taps queue through the same
	# gate the core spends on. Host theme lifts its desktop
	# fonts to phone size; the addon itself stays untouched.
	_recipe_panel = RecipePanel.install(layer, {"title": "Kitchen"})
	place(_recipe_panel, 0.5, 0.5, 0.5, 0.5, -330, -460, 330, 460)
	var kitchen_theme := Theme.new()
	kitchen_theme.default_font_size = 28
	_recipe_panel.theme = kitchen_theme
	var kitchen_style := StyleBoxFlat.new()
	kitchen_style.bg_color = Color(0.08, 0.10, 0.18, 0.97)
	kitchen_style.border_color = Color(0.72, 0.58, 0.28)
	kitchen_style.set_border_width_all(3)
	kitchen_style.set_corner_radius_all(16)
	kitchen_style.set_content_margin_all(20)
	_recipe_panel.add_theme_stylebox_override("panel", kitchen_style)
	_recipe_panel.visible = false
	Screen.fit(_recipe_panel)
	# One bar, Menu dropdown (Micheal, 2026-12-25): same
	# shape as map and fight. Bar: Sow, Kitchen, Eggs,
	# Menu. Menu: Workers, +1 hour, End Day, Lab, Map,
	# Title. Nothing scattered, title unclipped.
	var menu_panel := Panel.new()
	place(menu_panel, 1.0, 1.0, 1.0, 1.0, -330, -640, -18, -116)
	var menu_style := StyleBoxFlat.new()
	menu_style.bg_color = Color(0.08, 0.10, 0.22, 0.97)
	menu_style.border_color = Color(0.72, 0.58, 0.28)
	menu_style.set_border_width_all(3)
	menu_style.set_corner_radius_all(14)
	menu_panel.add_theme_stylebox_override("panel", menu_style)
	menu_panel.visible = false
	Screen.wide(menu_panel, 1, 1, 1, 1, -330, -640, -18, -116)
	layer.add_child(menu_panel)
	var menu_button := _kit_button("Menu")
	menu_button.pressed.connect(func() -> void:
		menu_panel.visible = not menu_panel.visible)
	layer.add_child(menu_button)
	var bar := [_sow_button, _kitchen_button, _eggs_button, menu_button]
	for i in range(bar.size()):
		var b: Button = bar[i]
		place(b, 0.0, 1.0, 0.0, 1.0, 16 + i * 172, -96,
			16 + i * 172 + 164, -8)
		b.add_theme_font_size_override("font_size", 24)
		b.clip_text = true
		b.custom_minimum_size = Vector2.ZERO
		Screen.wide(b, 0, 1, 0, 1, 16 + i * 312, -96,
			16 + i * 312 + 300, -8)
	var menu_rows := [_workers_button, hour_button, end_button,
		lab_button, map_button, title_button]
	_workers_button.text = "Workers"
	for i in range(menu_rows.size()):
		var b: Button = menu_rows[i]
		b.reparent(menu_panel)
		place(b, 0.0, 0.0, 1.0, 0.0, 14, 14 + i * 84, -14, 14 + i * 84 + 76)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(func() -> void: menu_panel.visible = false)
	_recipe_panel.craft_requested.connect(_on_kitchen_craft)
	_recipe_panel.closed.connect(_refresh)
	_hud = Hud.install(layer)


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


func _kit_button(text: String) -> Button:
	if _kit == null:
		_kit = UiKit.new({"preset": "dark"})
	var button: Button = ButtonStyle.apply(_kit.button(text, {"variant": "primary"}))
	button.add_theme_font_size_override("font_size", 29)
	return button


func _button(layer: CanvasLayer, text: String, pos: Vector2, on_press: Callable, width: float = 150.0) -> Button:
	var button := _kit_button(text)
	var ax := 1.0 if pos.x >= 370.0 else 0.0
	var ay := 1.0 if pos.y > 800.0 else 0.0
	place(button, ax, ay, ax, ay,
		pos.x - ax * REF_W, pos.y - ay * REF_H,
		pos.x + width - ax * REF_W, pos.y + 72.0 - ay * REF_H)
	button.pressed.connect(on_press)
	layer.add_child(button)
	return button


## Open the kitchen on fresh rows. The panel keeps the last
## selection, so queueing bread twice is two taps, not a hunt.
func _open_kitchen() -> void:
	_recipe_panel.set_recipes(farm.recipe_rows())
	_bump_panel_fonts(_recipe_panel)


## A craft tap queues at its station and the rows refresh in
## place: have-counts drop, the queued count rises, and a
## recipe the pantry can no longer pay disables itself.
func _on_kitchen_craft(recipe_id: String) -> void:
	if farm.queue_recipe(recipe_id):
		var station := "mill" if recipe_id == "flour" else "oven"
		_message = "Queued %s at the %s." % [
			Bloodlines.display_name(recipe_id), station]
	_refresh()



## The addon ships desktop font sizes and rebuilds its list
## rows on every refresh; lift every control to phone size
## after each rebuild. Host-side only, addon stays verbatim.
func _bump_panel_fonts(node: Node) -> void:
	if node is Control:
		var control := node as Control
		if control.has_theme_font_size_override("font_size") \
				and control.get_theme_font_size("font_size") < 28:
			control.add_theme_font_size_override("font_size", 28)
		if control is Button and control.custom_minimum_size.y < 56.0:
			control.custom_minimum_size.y = 56.0
	for child in node.get_children():
		_bump_panel_fonts(child)


func _assign_demo_workers() -> void:
	var gs = get_node_or_null("/root/GameState")
	# Workers earned (FB-21): farm by hand until first
	# capture grows the roster beyond the starters.
	if gs != null and gs.homestead == farm \
			and gs.roster().size() <= 3 and gs.codex.is_empty():
		_message = "Workers come after your first capture. Hands first."
		_refresh()
		return
	if gs != null and gs.homestead == farm:
		var working := 0
		for creature in gs.roster():
			if String(creature.get("assignment", "squad")) != "squad":
				working += 1
		if working > 0:
			for creature in gs.roster():
				gs.assign_to_squad(creature["id"])
			_message = "Workers recalled to the squad."
			gs.save_game()
			_rebuild_world()
			return
		var assigned := 0
		# Keep at least one marching so Fight is never a trap.
		var squad_size := 0
		for creature in gs.roster():
			if String(creature.get("assignment", "squad")) == "squad":
				squad_size += 1
		for creature in gs.roster():
			if String(creature.get("assignment", "squad")) == "squad" and assigned < 5 and squad_size - assigned > 1:
				if gs.assign_to_work(creature["id"]):
					assigned += 1
		_message = "Assigned %d roster creatures to work." % assigned if assigned > 0 else "Nobody free to work."
		gs.save_game()
		_rebuild_world()
		return
	if not farm.workers.is_empty():
		_message = "Workers already assigned."
		_refresh()
		return
	var demo: Array = [
		Creatures.wild("briar", Vector2i.ZERO, _rng(), "w_briar"),
		Creatures.wild("mire", Vector2i.ZERO, _rng(), "w_mire"),
		Creatures.wild("gale", Vector2i.ZERO, _rng(), "w_gale"),
		Creatures.wild("kiln", Vector2i.ZERO, _rng(), "w_kiln"),
		Creatures.wild("shell", Vector2i.ZERO, _rng(), "w_shell"),
	]
	for creature in demo:
		creature["wild"] = false
		farm.assign_worker(creature)
	_message = "Five workers assigned. Advance time and watch."
	_rebuild_world()


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	return rng


## Mouse only (touch arrives emulated), and only what no
## button or panel took: one tap tends one plot once.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _report_panel.visible or _recipe_panel.visible:
		return
	var at: Vector2 = event.position
	# Ray onto the ground plane, then to a plot cell.
	var origin := _camera.project_ray_origin(at)
	var direction := _camera.project_ray_normal(at)
	if absf(direction.y) < 0.0001:
		return
	var t := -origin.y / direction.y
	if t < 0.0:
		return
	var hit := origin + direction * t
	var cell := Vector2i(floori(hit.x / 1.9 + 0.5), floori(hit.z / 1.9 + 0.5))
	if cell.x >= 0 and cell.x < 4 and cell.y >= 0 and cell.y < 4:
		_pending_plot = cell.y * 4 + cell.x
		_avatar_target = Vector3(cell.x * 1.9, 0, cell.y * 1.9 + 1.55)
	else:
		_pending_plot = -1
		_avatar_target = Vector3(
			clampf(hit.x, -4.0, 13.0), 0, clampf(hit.z, -4.0, 13.0))


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	instance.material_override = mat
	parent.add_child(instance)
	return instance


func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color,
		scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	instance.mesh = mesh
	instance.position = pos
	instance.scale = scale_v
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	instance.material_override = mat
	parent.add_child(instance)
	return instance


func _rebuild_world() -> void:
	for child in _world.get_children():
		child.queue_free()
	_worker_bodies.clear()
	_hens.clear()
	_smoke_puffs.clear()
	_mill_wheel = null
	_box(_world, Vector3(1.5, -0.32, 1.5), Vector3(12.0, 0.4, 12.0), Color(0.32, 0.48, 0.24))
	# Dirt path gate to plots to stations, farmhouse north,
	# pond east: the yard reads as a place, not a slab.
	_box(_world, Vector3(2.0, -0.10, 5.6), Vector3(1.1, 0.06, 3.4),
		Color(0.55, 0.44, 0.30))
	_box(_world, Vector3(4.2, -0.10, 4.35), Vector3(5.4, 0.06, 1.0),
		Color(0.55, 0.44, 0.30))
	_box(_world, Vector3(1.5, 0.75, -2.6), Vector3(3.4, 1.5, 1.8),
		Color(0.78, 0.68, 0.52))
	var roof := MeshInstance3D.new()
	var roof_mesh := CylinderMesh.new()
	roof_mesh.top_radius = 0.0
	roof_mesh.bottom_radius = 2.2
	roof_mesh.height = 1.1
	roof_mesh.radial_segments = 4
	roof.mesh = roof_mesh
	roof.position = Vector3(1.5, 2.05, -2.6)
	roof.rotation.y = PI / 4.0
	roof.scale = Vector3(1.15, 1.0, 0.62)
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.62, 0.30, 0.22)
	roof.material_override = roof_mat
	_world.add_child(roof)
	_box(_world, Vector3(1.5, 0.55, -1.68), Vector3(0.7, 1.1, 0.08),
		Color(0.40, 0.28, 0.18))
	var pond := MeshInstance3D.new()
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = 1.15
	pond_mesh.bottom_radius = 1.15
	pond_mesh.height = 0.08
	pond_mesh.radial_segments = 20
	pond.mesh = pond_mesh
	pond.position = Vector3(7.6, -0.08, 5.8)
	var pond_mat := StandardMaterial3D.new()
	pond_mat.albedo_color = Color(0.25, 0.50, 0.72)
	pond.material_override = pond_mat
	_world.add_child(pond)
	for fx in range(-1, 8):
		_box(_world, Vector3(fx, 0.25, -1.2), Vector3(0.12, 0.5, 0.12), Color(0.45, 0.33, 0.22))
	_box(_world, Vector3(3.0, 0.38, -1.2), Vector3(9.0, 0.08, 0.08), Color(0.50, 0.38, 0.25))
	for spot in [Vector3(-1.6, 0, 2.0), Vector3(7.2, 0, 0.5), Vector3(7.0, 0, 4.6)]:
		_sphere(_world, spot + Vector3(0, 1.15, 0), 0.62, Color(0.24, 0.48, 0.24))
		_box(_world, spot + Vector3(0, 0.35, 0), Vector3(0.18, 0.7, 0.18), Color(0.40, 0.28, 0.18))
	# Yard density (Micheal, 2026-12-25): no empty, no
	# plain. Fences ring the yard, scatter breaks every
	# flat stretch, props name each corner's job.
	for fx in range(-2, 10):
		_box(_world, Vector3(fx, 0.25, 7.4), Vector3(0.12, 0.5, 0.12),
			Color(0.45, 0.33, 0.22))
	_box(_world, Vector3(3.5, 0.38, 7.4), Vector3(12.0, 0.08, 0.08),
		Color(0.50, 0.38, 0.25))
	for fz in range(-1, 8):
		_box(_world, Vector3(-2.2, 0.25, fz), Vector3(0.12, 0.5, 0.12),
			Color(0.45, 0.33, 0.22))
		_box(_world, Vector3(9.2, 0.25, fz), Vector3(0.12, 0.5, 0.12),
			Color(0.45, 0.33, 0.22))
	_box(_world, Vector3(-2.2, 0.38, 3.5), Vector3(0.08, 0.08, 9.0),
		Color(0.50, 0.38, 0.25))
	_box(_world, Vector3(9.2, 0.38, 3.5), Vector3(0.08, 0.08, 9.0),
		Color(0.50, 0.38, 0.25))
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 777
	for i in range(90):
		var sx := scatter.randf_range(-4.5, 11.5)
		var sz := scatter.randf_range(-4.5, 10.5)
		if sx > -0.8 and sx < 4.0 and sz > -0.8 and sz < 4.2:
			continue
		if sx > 4.2 and sx < 6.6 and sz > 0.8 and sz < 4.4:
			continue
		var roll := scatter.randf()
		if roll < 0.35:
			_sphere(_world, Vector3(sx, 0.22, sz),
				scatter.randf_range(0.22, 0.42),
				Color(0.22, 0.46, 0.22).darkened(scatter.randf() * 0.2))
		elif roll < 0.55:
			_sphere(_world, Vector3(sx, 0.12, sz),
				scatter.randf_range(0.10, 0.20),
				Color(0.55, 0.53, 0.50))
		elif roll < 0.80:
			var tuft := MeshInstance3D.new()
			var tuft_mesh := CylinderMesh.new()
			tuft_mesh.top_radius = 0.0
			tuft_mesh.bottom_radius = 0.16
			tuft_mesh.height = scatter.randf_range(0.3, 0.55)
			tuft.mesh = tuft_mesh
			tuft.position = Vector3(sx, 0.2, sz)
			var tuft_mat := StandardMaterial3D.new()
			tuft_mat.albedo_color = Color(0.30, 0.58, 0.26)
			tuft.material_override = tuft_mat
			_world.add_child(tuft)
		else:
			_sphere(_world, Vector3(sx, 0.16, sz), 0.09,
				[Color(0.95, 0.55, 0.65), Color(0.98, 0.85, 0.35),
				Color(0.75, 0.60, 0.95)][i % 3])
	for spot in [Vector3(-1.8, 0, 6.4), Vector3(8.4, 0, -1.4),
			Vector3(-3.4, 0, 1.0), Vector3(10.6, 0, 3.4),
			Vector3(6.8, 0, 8.8), Vector3(-2.8, 0, -2.8)]:
		_sphere(_world, spot + Vector3(0, 1.35, 0), 0.85,
			Color(0.20, 0.44, 0.20))
		_sphere(_world, spot + Vector3(0.45, 1.0, 0.2), 0.55,
			Color(0.26, 0.52, 0.24))
		_box(_world, spot + Vector3(0, 0.45, 0),
			Vector3(0.24, 0.9, 0.24), Color(0.40, 0.28, 0.18))
	# Well, coop, crates, barrels, hay, scarecrow.
	var well := MeshInstance3D.new()
	var well_mesh := CylinderMesh.new()
	well_mesh.top_radius = 0.42
	well_mesh.bottom_radius = 0.48
	well_mesh.height = 0.55
	well.mesh = well_mesh
	well.position = Vector3(4.6, 0.28, 5.6)
	var well_mat := StandardMaterial3D.new()
	well_mat.albedo_color = Color(0.52, 0.50, 0.48)
	well.material_override = well_mat
	_world.add_child(well)
	_box(_world, Vector3(4.6, 0.95, 5.6), Vector3(1.0, 0.08, 0.7),
		Color(0.62, 0.30, 0.22))
	_box(_world, Vector3(6.9, 0.45, -0.6), Vector3(1.5, 0.9, 1.1),
		Color(0.66, 0.48, 0.30))
	_box(_world, Vector3(6.9, 1.05, -0.6), Vector3(1.7, 0.14, 1.3),
		Color(0.50, 0.32, 0.20))
	_box(_world, Vector3(6.55, 0.32, 0.02), Vector3(0.5, 0.64, 0.08),
		Color(0.30, 0.20, 0.12))
	for crate_pos in [Vector3(3.9, 0.28, -1.5), Vector3(4.5, 0.28, -1.5),
			Vector3(4.2, 0.82, -1.5), Vector3(-1.5, 0.28, 4.9)]:
		_box(_world, crate_pos, Vector3(0.55, 0.55, 0.55),
			Color(0.62, 0.48, 0.30))
	for barrel_pos in [Vector3(5.2, 0.35, -1.4), Vector3(-1.6, 0.35, -0.9),
			Vector3(7.8, 0.35, 2.2)]:
		var barrel := MeshInstance3D.new()
		var barrel_mesh := CylinderMesh.new()
		barrel_mesh.top_radius = 0.26
		barrel_mesh.bottom_radius = 0.26
		barrel_mesh.height = 0.7
		barrel.mesh = barrel_mesh
		barrel.position = barrel_pos
		var barrel_mat := StandardMaterial3D.new()
		barrel_mat.albedo_color = Color(0.48, 0.34, 0.20)
		barrel.material_override = barrel_mat
		_world.add_child(barrel)
	for hay_pos in [Vector3(-1.7, 0.32, 2.9), Vector3(8.2, 0.32, 6.6)]:
		var hay := MeshInstance3D.new()
		var hay_mesh := CylinderMesh.new()
		hay_mesh.top_radius = 0.34
		hay_mesh.bottom_radius = 0.34
		hay_mesh.height = 0.8
		hay.mesh = hay_mesh
		hay.position = hay_pos
		hay.rotation.z = PI / 2.0
		var hay_mat := StandardMaterial3D.new()
		hay_mat.albedo_color = Color(0.88, 0.72, 0.32)
		hay.material_override = hay_mat
		_world.add_child(hay)
	_box(_world, Vector3(4.35, 0.75, 1.5), Vector3(0.10, 1.5, 0.10),
		Color(0.45, 0.33, 0.22))
	_box(_world, Vector3(4.35, 1.15, 1.5), Vector3(1.0, 0.09, 0.09),
		Color(0.45, 0.33, 0.22))
	_box(_world, Vector3(4.35, 1.02, 1.5), Vector3(0.44, 0.55, 0.26),
		Color(0.55, 0.38, 0.55))
	_sphere(_world, Vector3(4.35, 1.48, 1.5), 0.17,
		Color(0.88, 0.74, 0.45))
	_box(_world, Vector3(4.35, 1.62, 1.5), Vector3(0.5, 0.06, 0.5),
		Color(0.85, 0.68, 0.30))
	# No dead green (Micheal, 2026-12-25): fields,
	# orchard, pasture fill everything past the fence.
	# The yard is small because you start small; the
	# land around it is already a working countryside
	# waiting to be yours.
	for strip in range(6):
		var strip_color := Color(0.78, 0.62, 0.28) if strip % 2 == 0 \
			else Color(0.42, 0.58, 0.26)
		_box(_world, Vector3(-6.5 + strip * 1.15, -0.18, 3.5),
			Vector3(1.05, 0.10, 13.0), strip_color)
	for strip in range(5):
		var strip_color := Color(0.50, 0.62, 0.30) if strip % 2 == 0 \
			else Color(0.66, 0.52, 0.32)
		_box(_world, Vector3(3.5, -0.18, 10.5 + strip * 1.15),
			Vector3(15.0, 0.10, 1.05), strip_color)
	for ox in range(4):
		for oz in range(3):
			var tree_pos := Vector3(12.0 + ox * 2.2, 0, -1.0 + oz * 2.4)
			_sphere(_world, tree_pos + Vector3(0, 1.25, 0), 0.80,
				Color(0.24, 0.50, 0.24))
			_box(_world, tree_pos + Vector3(0, 0.45, 0),
				Vector3(0.22, 0.9, 0.22), Color(0.40, 0.28, 0.18))
			for fruit in range(4):
				_sphere(_world, tree_pos + Vector3(
					0.5 * sin(float(fruit) * 1.7), 1.15 + 0.25 * cos(float(fruit)),
					0.5 * cos(float(fruit) * 1.7)), 0.09,
					Color(0.92, 0.35, 0.30))
	_box(_world, Vector3(3.5, -0.16, -6.5), Vector3(16.0, 0.10, 5.0),
		Color(0.38, 0.56, 0.28))
	for bale in range(5):
		var bale_node := MeshInstance3D.new()
		var bale_mesh := CylinderMesh.new()
		bale_mesh.top_radius = 0.42
		bale_mesh.bottom_radius = 0.42
		bale_mesh.height = 0.9
		bale_node.mesh = bale_mesh
		bale_node.position = Vector3(-2.0 + bale * 2.8, 0.30,
			-6.8 + float(bale % 2) * 1.6)
		bale_node.rotation.z = PI / 2.0
		var bale_mat := StandardMaterial3D.new()
		bale_mat.albedo_color = Color(0.88, 0.72, 0.32)
		bale_node.material_override = bale_mat
		_world.add_child(bale_node)
	_box(_world, Vector3(2.0, -0.12, 9.6), Vector3(1.2, 0.08, 4.6),
		Color(0.55, 0.44, 0.30))
	# Buildings with faces (farm love, 2026-12-25):
	# windows glow, chimneys, windmill sails, furrows.
	for win_pos in [Vector3(5.6, 0.85, -1.62), Vector3(7.4, 0.85, -1.62)]:
		_box(_world, win_pos, Vector3(0.55, 0.55, 0.08),
			Color(1.0, 0.82, 0.42))
		_box(_world, win_pos + Vector3(0, 0, -0.03),
			Vector3(0.65, 0.08, 0.05), Color(0.45, 0.33, 0.22))
	_box(_world, Vector3(7.6, 2.0, -2.6), Vector3(0.42, 1.1, 0.42),
		Color(0.55, 0.38, 0.32))
	for puff in range(3):
		_sphere(_world, Vector3(7.6 + puff * 0.22, 2.75 + puff * 0.34,
			-2.6), 0.20 + puff * 0.07, Color(0.92, 0.92, 0.95, 0.75))
	# Windmill tower with sails east of the house.
	_box(_world, Vector3(8.6, 1.5, 1.2), Vector3(0.9, 3.0, 0.9),
		Color(0.72, 0.62, 0.50))
	var mill_roof := MeshInstance3D.new()
	var mill_roof_mesh := CylinderMesh.new()
	mill_roof_mesh.top_radius = 0.05
	mill_roof_mesh.bottom_radius = 0.85
	mill_roof_mesh.height = 0.8
	mill_roof.mesh = mill_roof_mesh
	mill_roof.position = Vector3(8.6, 3.35, 1.2)
	var mill_roof_mat := StandardMaterial3D.new()
	mill_roof_mat.albedo_color = Color(0.62, 0.30, 0.22)
	mill_roof.material_override = mill_roof_mat
	_world.add_child(mill_roof)
	for sail in range(4):
		var angle := float(sail) * PI / 2.0 + 0.4
		_box(_world, Vector3(8.6 + cos(angle) * 0.85, 2.9 + sin(angle) * 0.85,
			0.62), Vector3(1.5, 0.30, 0.06), Color(0.94, 0.90, 0.80))
	_sphere(_world, Vector3(8.6, 2.9, 0.58), 0.16,
		Color(0.45, 0.33, 0.22))
	# Ground patches break the flat green everywhere.
	var patch_rng := RandomNumberGenerator.new()
	patch_rng.seed = 4242
	for i in range(70):
		var patch := MeshInstance3D.new()
		var patch_mesh := CylinderMesh.new()
		patch_mesh.top_radius = patch_rng.randf_range(0.5, 1.3)
		patch_mesh.bottom_radius = patch_mesh.top_radius
		patch_mesh.height = 0.04
		patch.mesh = patch_mesh
		patch.position = Vector3(patch_rng.randf_range(-8.0, 14.0),
			-0.30, patch_rng.randf_range(-8.0, 14.0))
		var patch_mat := StandardMaterial3D.new()
		patch_mat.albedo_color = Color(0.30, 0.48, 0.24).darkened(
			patch_rng.randf() * 0.22)
		patch.material_override = patch_mat
		_world.add_child(patch)
	# Path stones.
	for stone in range(9):
		_sphere(_world, Vector3(-0.5 + stone * 0.55, -0.24,
			4.55 + sin(float(stone)) * 0.14), 0.17,
			Color(0.62, 0.60, 0.56))
	# Pond reeds and lily pads.
	for reed in range(7):
		var reed_angle := float(reed) * 0.9
		_box(_world, Vector3(8.3 + cos(reed_angle) * 1.15, 0.35,
			5.6 + sin(reed_angle) * 1.15), Vector3(0.06, 0.7, 0.06),
			Color(0.30, 0.55, 0.32))
	for lily in range(4):
		_sphere(_world, Vector3(7.9 + lily * 0.4, -0.20,
			5.3 + float(lily % 2) * 0.55), 0.20,
			Color(0.28, 0.52, 0.30))
	# Dead green dies (Micheal, 2026-12-25): countryside
	# fills to every edge. Forest ring, hills, river,
	# distant houses, field quilt. No flat sheet.
	var world_rng := RandomNumberGenerator.new()
	world_rng.seed = 20261225
	for i in range(46):
		var angle := float(i) / 46.0 * TAU
		var dist := world_rng.randf_range(15.0, 21.0)
		var tree_at := Vector3(3.5 + cos(angle) * dist, 0,
			3.5 + sin(angle) * dist)
		var tree_sc := world_rng.randf_range(1.3, 2.3)
		_sphere(_world, tree_at + Vector3(0, 1.6 * tree_sc, 0),
			0.95 * tree_sc, Color(0.18, 0.40, 0.19).darkened(
			world_rng.randf() * 0.18))
		_box(_world, tree_at + Vector3(0, 0.6 * tree_sc, 0),
			Vector3(0.3, 1.2 * tree_sc, 0.3), Color(0.38, 0.27, 0.17))
	for hill in range(7):
		var hill_angle := -2.4 + hill * 0.42
		var hill_at := Vector3(3.5 + cos(hill_angle) * 24.0, -1.2,
			3.5 + sin(hill_angle) * 24.0)
		_sphere(_world, hill_at, world_rng.randf_range(3.4, 5.2),
			Color(0.30, 0.46, 0.28).darkened(world_rng.randf() * 0.15))
	for quilt_x in range(5):
		for quilt_z in range(4):
			if quilt_x >= 1 and quilt_x <= 3 and quilt_z >= 1 and quilt_z <= 2:
				continue
			var quilt_color: Color = [Color(0.72, 0.58, 0.26),
				Color(0.44, 0.58, 0.28), Color(0.58, 0.46, 0.30),
				Color(0.36, 0.52, 0.30)][(quilt_x + quilt_z * 2) % 4]
			_box(_world, Vector3(-13.0 + quilt_x * 7.0, -0.28,
				-9.0 + quilt_z * 7.0), Vector3(6.8, 0.10, 6.8),
				quilt_color.darkened(world_rng.randf() * 0.12))
	for house_i in range(4):
		var house_at := Vector3(-9.0 + house_i * 7.5, 0, -7.5)
		_box(_world, house_at + Vector3(0, 0.7, 0),
			Vector3(1.9, 1.4, 1.6), Color(0.84, 0.76, 0.62))
		_box(_world, house_at + Vector3(0, 1.65, 0),
			Vector3(2.2, 0.5, 1.9), Color(0.62, 0.32, 0.24))
		_box(_world, house_at + Vector3(0.4, 0.75, 0.85),
			Vector3(0.4, 0.4, 0.08), Color(1.0, 0.82, 0.42))
	for river_i in range(16):
		_box(_world, Vector3(13.5 + sin(float(river_i) * 0.5) * 1.6,
			-0.26, -10.0 + river_i * 1.7), Vector3(1.7, 0.08, 1.8),
			Color(0.28, 0.52, 0.78))
	_box(_world, Vector3(3.5, -0.24, -5.2), Vector3(26.0, 0.08, 1.1),
		Color(0.58, 0.47, 0.33))
	# Plots: soil state and crop growth worn in 3D.
	for i in range(farm.plots.size()):
		var plot: Dictionary = farm.plots[i]
		var pos := Vector3(float(i % 4) * 1.9, 0, float(i / 4) * 1.9)
		var soil := Color(0.42, 0.32, 0.20)
		match String(plot["state"]):
			"tilled":
				soil = Color(0.35, 0.24, 0.14)
			"growing":
				soil = Color(0.30, 0.22, 0.13) if bool(plot["watered"]) else Color(0.45, 0.35, 0.22)
			"ready":
				soil = Color(0.38, 0.28, 0.15)
		_box(_world, pos + Vector3(0, 0.02, 0), Vector3(1.78, 0.20, 1.78), soil)
		if plot["state"] in ["growing", "ready"]:
			var frac := 1.0 if plot["state"] == "ready" else clampf(float(plot["growth"]) / 720.0, 0.08, 1.0)
			var crop_color := Color(0.85, 0.70, 0.25) if plot["state"] == "ready" else Color(0.35, 0.65, 0.28)
			for offset in [Vector3(-0.45, 0, -0.45), Vector3(0.45, 0, -0.4), Vector3(0, 0, 0.45), Vector3(-0.4, 0, 0.4), Vector3(0.45, 0, 0.45), Vector3(-0.45, 0, 0.05)]:
				var stalk := MeshInstance3D.new()
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.16
				cone.height = 1.05 * frac
				stalk.mesh = cone
				stalk.position = pos + offset + Vector3(0, 0.1 + 0.32 * frac, 0)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = crop_color
				stalk.material_override = mat
				_world.add_child(stalk)
	# Hens beside the plots, eggs waiting shown as white
	# spheres. Each hen is one body with a head that pecks;
	# her eggs stay put while she wanders her little circle.
	for h in range(farm.hens.size()):
		var hen_pos := Vector3(4.6, 0, 0.4 + 0.8 * h)
		var hen := Node3D.new()
		hen.position = hen_pos
		_world.add_child(hen)
		_sphere(hen, Vector3(0, 0.28, 0), 0.26,
			Color(0.95, 0.93, 0.88), Vector3(1.15, 0.9, 0.85))
		var head := Node3D.new()
		head.position = Vector3(0.28, 0.48, 0)
		hen.add_child(head)
		_sphere(head, Vector3.ZERO, 0.14,
			Color(0.95, 0.93, 0.88))
		_sphere(head, Vector3(0, 0.16, 0), 0.07,
			Color(0.85, 0.2, 0.2))
		_hens.append({"body": hen, "head": head,
			"home": hen_pos, "phase": float(h) * 1.7})
		for e in range(mini(int(farm.hens[h]["eggs_waiting"]), 3)):
			_sphere(_world, hen_pos + Vector3(-0.35, 0.1, -0.18 + 0.18 * e), 0.09, Color.WHITE, Vector3(0.85, 1.1, 0.85))
	# Mill and oven structures.
	_box(_world, Vector3(5.6, 0.55, 3.4), Vector3(1.1, 1.1, 1.1), Color(0.55, 0.42, 0.30))
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.32
	torus.outer_radius = 0.48
	wheel.mesh = torus
	wheel.position = Vector3(5.6, 1.45, 3.4)
	wheel.basis = Basis(Vector3.RIGHT, PI / 2.0) \
		* Basis(Vector3.UP, _mill_spin)
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.45, 0.33, 0.22)
	wheel.material_override = wheel_mat
	_world.add_child(wheel)
	_mill_wheel = wheel
	_box(_world, Vector3(5.6, 0.5, 1.9), Vector3(1.1, 1.0, 1.1), Color(0.45, 0.38, 0.34))
	_box(_world, Vector3(5.6, 1.25, 1.9), Vector3(0.34, 0.55, 0.34), Color(0.35, 0.30, 0.28))
	if farm.station_queue("oven") > 0:
		for puff_i in range(3):
			var puff := _sphere(_world,
				Vector3(5.6, 1.75, 1.9), 0.18,
				Color(0.8, 0.8, 0.82, 0.55))
			var puff_mat := puff.material_override \
				as StandardMaterial3D
			puff_mat.transparency = \
				BaseMaterial3D.TRANSPARENCY_ALPHA
			_smoke_puffs.append(puff)
	# Worker bodies at their chores.
	var spots := {
		"farm": Vector3(-0.9, 0, 2.2), "water_brew": Vector3(1.2, 0, 4.7),
		"mill": Vector3(4.1, 0, 3.9), "cook": Vector3(4.5, 0, 0.7),
		"haul_mine": Vector3(3.0, 0, 4.9), "guard_hunt": Vector3(-1.1, 0, 0.4),
	}
	var worker_i := 0
	for worker in farm.workers:
		var body := CreatureBody.build(worker)
		body.scale = Vector3.ONE * 1.0
		var home: Vector3 = spots.get(
			String(worker.get("assigned_job", "")),
			Vector3(1.5, 0, 4.6))
		body.position = home
		body.rotation.y = -PI / 4.0
		_world.add_child(body)
		_worker_bodies.append({"body": body, "home": home,
			"bubble": TalkBubble.build(body, 2.35),
			"job": String(worker.get("assigned_job", "")),
			"ko": int(worker.get("ko_days", 0)) > 0,
			"phase": float(worker_i) * 2.3})
		worker_i += 1
	_refresh()


func _refresh() -> void:
	if _recipe_panel != null and _recipe_panel.visible:
		_recipe_panel.set_recipes(farm.recipe_rows())
		_bump_panel_fonts(_recipe_panel)
	if _eggs_button != null:
		var waiting := 0
		for hen in farm.hens:
			waiting += int(hen["eggs_waiting"])
		_eggs_button.text = "Eggs x%d" % waiting if waiting > 0 else "Eggs"
		_eggs_button.disabled = waiting <= 0
	if _workers_button != null:
		var working: int = farm.workers.size()
		var gs = get_node_or_null("/root/GameState")
		if gs != null and gs.homestead == farm:
			working = 0
			for creature in gs.roster():
				if String(creature.get("assignment", "squad")) != "squad":
					working += 1
		_workers_button.text = "Recall workers" if working > 0 else "Workers"
		_workers_button.add_theme_font_size_override("font_size", 25)
	_title.text = "Homestead  Day %d  %d%%" % [farm.clock.day, int(farm.clock.fraction() * 100.0)]
	_status.text = "Seed %d  Wheat %d  Flour %d  Bread %d  Eggs %d  Meals %d\nMill queue %d  Oven queue %d  Workers %d\n%s" % [
		farm.count("wheat_seed"), farm.count("wheat"), farm.count("flour"),
		farm.count("bread"), farm.count("egg"), farm.meals_available(),
		farm.station_queue("mill"), farm.station_queue("oven"),
		farm.workers.size(), _message]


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
