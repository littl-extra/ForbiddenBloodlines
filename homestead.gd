extends Node3D
## Homestead in 3D. Everything is 3D: plots, crops, hens, mill,
## oven, and worker bodies standing at their chores. Tap a plot
## to do its next chore by hand: till, sow wheat, water, harvest.
## Assign the demo crew and watch chores leave your hands.
## Seasons stay off for v1.

const Screen = preload("res://src/screen_scale.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const IconSet = preload("res://src/icon_set.gd")
const Palette = preload("res://src/palette.gd")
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
const UiMotion = preload("res://src/ui_motion.gd")
const RecipePanel = preload("res://addons/recipe_panel/recipe_panel.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const FarmDressing = preload("res://src/farm_dressing.gd")
const FarmBuildings = preload("res://src/farm_buildings.gd")
const PlayerAvatar = preload("res://src/player_avatar.gd")
const FarmLife = preload("res://src/farm_life.gd")
const WeatherAir = preload("res://src/weather_air.gd")
const FarmYard = preload("res://src/farm_yard.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")
const SettingsLive = preload("res://src/settings_live.gd")
const FatScrollbar = preload(
	"res://addons/fat_scrollbar/fat_scrollbar.gd")
const Textures = preload("res://addons/skins/textures.gd")

var farm = Homestead.new()
var _message := "Tap ground to walk. Tap a plot to tend, the coop for eggs."
var _camera: Camera3D
var _cam_zoom := 1.0
var _cam_target := Vector3(0, 0, 2.0)
var _cam_wide := false
var _dragging := false
var _drag_dist := 0.0
## Live touch points by index, for two-finger pinch.
## Magnify gestures alone never reached the phone
## (Micheal: cannot zoom), so pinch is tracked from
## raw touches here; magnify and wheel stay as
## desktop paths into the same zoom.
var _touches := {}
var _pinch_dist := 0.0
var _world: Node3D
var _weather = null
var _title: Label
var _status: Label
var _objective: Label
var _sow_crop := "wheat"
var _sow_button: Button
var _report_panel: Panel
var _report_scroll: ScrollContainer
var _report_label: Label
var _kit = null
var _kitchen_button: Button
var _recipe_panel = null
var _workers_button: Button
var _eggs_button: Button
var _menu_panel: Panel
var _pause = PauseToolkit.new()
var _settings_panel: Control
var _settings_res: Resource
## Farm life, rebuilt with the world: worker bodies working
## their chores, hens pecking, the mill wheel turning while
## grain waits, oven smoke while something cooks. Entries
## hold the node, its home spot, and a phase so nothing
## moves in lockstep.
var _worker_bodies: Array = []
var _hens: Array = []
var _mill_wheel: MeshInstance3D
var _smoke_puffs: Array = []
var _crop_stalks: Array = []
var _ripples: Array = []
var _ember_glow: MeshInstance3D
var _wheel_speed := 0.0
var _sun: DirectionalLight3D
var _environment: Environment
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
var _avatar_target := Vector3(0, 0, 12.6)
var _pending_plot := -1
var _pending_eggs := false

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
	# After the peck burst she scratches: one foot scrapes
	# back, then the other, head up watching what turned
	# up. Then a look-around with tail flicks. Peck,
	# scratch, look: the whole hen day in one cycle.
	var scratch := 0.0
	var scratch_side := 1.0
	if cycle >= 0.42 and cycle < 0.64:
		var k := (cycle - 0.42) / 0.22
		scratch = sin(k * PI) * absf(sin(k * PI * 4.0))
		scratch_side = 1.0 if k < 0.5 else -1.0
	var look := 0.0
	if cycle >= 0.68:
		look = sin((cycle - 0.68) / 0.32 * PI)
	return {
		"peck": peck,
		"scratch": scratch,
		"scratch_side": scratch_side,
		"look": look,
		"tail_flick": look * pow(absf(sin(t * 3.1)), 3.0),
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
	if _weather != null:
		_weather.set_fraction(farm.clock.fraction(),
			farm.clock.day)
	# Day-phase warmth: dawn and dusk run rose and low,
	# midday is the palette farm row, late day deepens
	# toward indigo. The clock is core truth; light only
	# answers it.
	if _sun != null and _environment != null:
		var dl := FarmLife.day_light(farm.clock.fraction())
		_sun.light_color = dl["sun"]
		_sun.light_energy = float(dl["sun_energy"])
		_sun.rotation_degrees.x = float(dl["sun_pitch_deg"])
		_environment.ambient_light_color = dl["ambient"]
		_environment.ambient_light_energy = \
			float(dl["ambient_energy"])
	if _avatar != null:
		var to_target := _avatar_target - _avatar.position
		to_target.y = 0.0
		var dist := to_target.length()
		if dist > 0.08:
			var step := minf(dist, delta * 4.2)
			_avatar.position += to_target.normalized() * step
			_avatar.rotation.y = atan2(to_target.x, to_target.z)
			_avatar.set_walk_speed(1.0)
		else:
			_avatar.position.y = 0.0
			_avatar.set_walk_speed(0.0)
			if _pending_eggs:
				_pending_eggs = false
				_collect_eggs_by_hand()
			elif _pending_plot >= 0:
				var index := _pending_plot
				_pending_plot = -1
				if not bool(farm.plots[index].get(
						"unlocked", index < 4)):
					# Core owns the price and the payment;
					# the screen only says what happened.
					if farm.clear_plot(index):
						_message = "Cleared plot %d. Room to grow." % (index + 1)
					else:
						_message = "Locked land. Clear a plot for %d wood." % Homestead.CLEAR_WOOD_COST
					_rebuild_world()
					return
				var did: String = farm.tend(index, _sow_crop)
				_message = "Plot %d: %s." % [index + 1, did] \
					if did != "" else \
					"Plot %d needs time or seed." % (index + 1)
				_rebuild_world()
		_apply_camera()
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
		# Honest effective job: miller and cook only work
		# while their queue holds something, like the
		# wheel, smoke, and ambience already tell it.
		var effective := FarmLife.effective_job(
			String(entry["job"]),
			farm.station_queue("mill"),
			farm.station_queue("oven"))
		if effective != String(entry.get("effective", "")):
			entry["effective"] = effective
			body.call("set_chore", effective,
				float(entry["phase"]), _life_t)
			var prop: Node3D = entry.get("prop")
			if prop != null and is_instance_valid(prop):
				prop.visible = effective == String(entry["job"])
		var pose := CreatureRig.chore_pose(
			effective, _life_t, float(entry["phase"]))
		body.position = (entry["home"] as Vector3) \
			+ (pose["offset"] as Vector3)
		body.rotation = Vector3(0.0,
			float(entry["facing"]) + float(pose["turn"]),
			float(pose["lean"]))
		_animate_prop(entry, pose)
	for entry in _worker_bodies:
		if is_instance_valid(entry["bubble"]):
			TalkBubble.tick(entry["bubble"], _life_t,
				SettingsLive.reduce_motion())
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
				TalkBubble.roll_content(_chat_rng), _life_t,
				SettingsLive.reduce_motion())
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
		head.rotation.z = -0.85 * float(pose["peck"]) \
			+ 0.18 * float(pose["look"])
		head.rotation.y = 0.55 * float(pose["look"]) \
			* sin(_life_t * 1.7 + float(entry["phase"]))
		head.position.y = 0.48 - 0.22 * float(pose["peck"]) \
			+ 0.05 * float(pose["look"])
		var tail: Node3D = entry.get("tail")
		if tail != null:
			tail.rotation.z = -0.55 \
				- 0.45 * float(pose["tail_flick"]) \
				+ 0.25 * float(pose["peck"])
		# Scratch: the working foot scrapes back fast,
		# the other plants. Body rocks toward the plant.
		var scratch := float(pose["scratch"])
		var side := float(pose["scratch_side"])
		hen.rotation.z = 0.10 * scratch * side
		for foot_name in ["foot_l", "foot_r"]:
			var foot: Node3D = entry.get(foot_name)
			if foot == null:
				continue
			var mine: bool = (String(foot_name) == "foot_l") \
				== (side > 0.0)
			foot.position.x = -0.28 * scratch if mine else 0.0
			foot.position.y = 0.03 + 0.05 * scratch if mine else 0.03
	if _mill_wheel != null and is_instance_valid(_mill_wheel):
		# The torus axis is Y; stand it up, then spin it in
		# its own plane. Euler angles would tumble it.
		# Speed eases toward its truth: turning while
		# grain waits, settling still when it empties.
		# Spokes make the spin read; a bare torus turning
		# is invisible.
		_wheel_speed = FarmLife.wheel_speed(_wheel_speed,
			farm.station_queue("mill") > 0, delta)
		_mill_spin += delta * _wheel_speed
		_mill_wheel.basis = Basis(Vector3.RIGHT, PI / 2.0) \
			* Basis(Vector3.UP, _mill_spin)
	# Ambient life pays the Reduce motion row like UI
	# and weather air already do; work motion (chores,
	# hens, wheel) is the farm telling its truth and
	# stays.
	var reduce := SettingsLive.reduce_motion()
	for i in range(_smoke_puffs.size()):
		var puff: MeshInstance3D = _smoke_puffs[i]
		if not is_instance_valid(puff):
			continue
		# Born at the chimney top (FarmLife.SMOKE_ORIGIN).
		# The old constant floated the smoke two and a
		# half units south of the oven it claimed.
		var sp := FarmLife.smoke_pose(_life_t, i,
			_smoke_puffs.size(), reduce)
		puff.position = sp["pos"]
		puff.scale = Vector3.ONE * float(sp["scale"])
		var mat := puff.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = float(sp["alpha"])
	if _ember_glow != null and is_instance_valid(_ember_glow):
		var energy := FarmLife.ember_energy(_life_t,
			farm.station_queue("oven") > 0, reduce)
		_ember_glow.visible = energy > 0.0
		var emat := _ember_glow.material_override \
			as StandardMaterial3D
		if emat != null:
			emat.emission_energy_multiplier = energy
	for entry in _crop_stalks:
		var stalk: Node3D = entry["node"]
		if not is_instance_valid(stalk):
			continue
		var sway := FarmLife.crop_sway(_life_t,
			float(entry["phase"]), String(entry["stage"]),
			reduce)
		stalk.rotation.z = sway
		stalk.rotation.x = sway * 0.6
	for i in range(_ripples.size()):
		var ring: MeshInstance3D = _ripples[i]
		if not is_instance_valid(ring):
			continue
		var rp := FarmLife.ripple_pose(_life_t, i, reduce)
		var radius := float(rp["radius"])
		ring.scale = Vector3(radius, 1.0, radius)
		var rmat := ring.material_override as StandardMaterial3D
		if rmat != null:
			rmat.albedo_color.a = float(rp["alpha"])


## Chore props ride the pose channels: the hoe swings
## with the bite, spray arcs while pouring, the spoon
## circles, the crate sways, feed dots scatter. Props
## hide when the effective job is idle or rest: no tool
## in hand, no work claimed.
func _animate_prop(entry: Dictionary, pose: Dictionary) -> void:
	var prop: Node3D = entry.get("prop")
	if prop == null or not is_instance_valid(prop) \
			or not prop.visible:
		return
	match String(entry["job"]):
		"farm", "coop":
			prop.rotation.z = -0.35 \
				+ 0.65 * float(pose["prop_swing"])
		"cook":
			prop.rotation.y = 0.7 * float(pose["prop_swing"])
			prop.rotation.z = -0.5 \
				+ 0.18 * float(pose["prop_swing"])
		"haul_mine":
			prop.rotation.z = float(pose["prop_swing"])
		"water_brew":
			var spray := float(pose["spray"])
			for i in range(prop.get_child_count()):
				var drop := prop.get_child(i) as Node3D
				var k := float(i) / float(maxi(
					prop.get_child_count() - 1, 1))
				drop.position = Vector3(0.55 + 1.05 * k,
					0.95 + 0.38 * sin(k * PI) - 0.95 * k * k,
					0.22 * sin(k * PI)
					* float(pose["prop_swing"]))
				var ds := spray * (1.0 - 0.45 * k)
				drop.scale = Vector3.ONE * maxf(ds, 0.001)
				drop.visible = spray > 0.08


## Camera mechanism (src/farm_yard.gd owns the spec):
## target, offset, and pan are yard-local; the world
## node is scaled by FarmYard.WORLD_SCALE, so the
## conversion happens exactly once, here. Deeper
## three-quarter angle, pinch zoom over a wide
## range, pan locked to the farm at every zoom.
func _apply_camera() -> void:
	if _camera == null:
		return
	var size := get_viewport().get_visible_rect().size
	var wide := size.x > size.y
	if wide != _cam_wide:
		_cam_wide = wide
		_cam_target = FarmYard.camera_spec(wide)["target"]
	_cam_zoom = clampf(_cam_zoom, FarmYard.ZOOM_MIN,
		FarmYard.ZOOM_MAX)
	# Effective zoom is the true zoom: pinch times the
	# Camera distance factor. Bounds read it too, like
	# map and fight pan speed already did; raw pinch
	# zoom let a far camera park the target in a corner
	# it already shows whole, and a near camera could
	# not reach the corners it cropped.
	var effective := _cam_zoom \
		* preload("res://src/settings_live.gd").camera_factor()
	_cam_target = FarmYard.clamp_target(_cam_target,
		effective)
	var zoom := float(FarmYard.camera_spec(wide)["zoom"]) \
		* effective
	_camera.fov = float(FarmYard.camera_spec(wide).get(
		"fov", 60.0))
	_camera.position = (_cam_target
		+ FarmYard.CAM_OFFSET * zoom) \
		* FarmYard.WORLD_SCALE
	_camera.look_at(_cam_target * FarmYard.WORLD_SCALE,
		Vector3.UP)


func _build_avatar() -> void:
	# You, built by the character creator, net coiled
	# on the throwing arm. One body farm, map, fight;
	# table and poses in src/player_avatar.gd.
	_avatar = PlayerAvatar.build("farm")
	_avatar.position = _avatar_target
	add_child(_avatar)


func _build_stage() -> void:
	Backdrop.install(self, "farm")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	add_child(sun)
	_sun = sun
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	Palette.apply_light("farm", sun, environment)
	_environment = environment
	env.environment = environment
	add_child(env)
	_camera = Camera3D.new()
	_camera.position = Vector3(8.6, 9.2, 8.6)
	add_child(_camera)
	_camera.look_at(Vector3(1.5, 0, 1.5), Vector3.UP)
	_world = Node3D.new()
	_world.scale = Vector3.ONE * FarmYard.WORLD_SCALE
	add_child(_world)
	# Phase air over pond, fields, and stations. Nothing
	# sits on a plot; air drifts above the yard only.
	_weather = WeatherAir.new()
	add_child(_weather)
	_weather.configure("farm", "", farm.clock.fraction(),
		farm.clock.day, 20261224, Vector3(0, 1.3, 0),
		Vector3(7.0, 1.5, 6.0))
	# Ground lives in the yard table (src/farm_yard.gd):
	# textured meadow past the fence to the horizon.
	# No island slab, no skirt, no dead green extension.
	_build_avatar()
	_apply_camera()


func _build_ui() -> void:
	# One clean surface (Micheal, 2026-12-25: menu UI
	# mess; docs/STANDARDS.md same type, same height,
	# plain words). Top panel carries day, stores, and
	# the objective line. One bottom bar: Sow, Kitchen,
	# Creatures, Menu, icons beside words. Menu rows
	# open above the bar. No floating hint, no overlap.
	var layer := CanvasLayer.new()
	add_child(layer)
	var top_panel := Panel.new()
	place(top_panel, 0.0, 0.0, 1.0, 0.0, 14, 12, -14,
		12 + FarmYard.UI["top_panel_height"])
	top_panel.add_theme_stylebox_override("panel",
		Palette.panel_style(0.88))
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Screen.wide(top_panel, 0, 0, 0, 0, 14, 12, 634,
		12 + FarmYard.UI["top_panel_height"])
	layer.add_child(top_panel)
	_title = Label.new()
	place(_title, 0.0, 0.0, 1.0, 0.0, 22, 6, -22, 42)
	_title.add_theme_font_size_override("font_size", 29)
	_title.add_theme_color_override("font_color", Palette.CREAM)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.add_child(_title)
	# Objective line (TODO 2): same words map and dawn
	# read, gold under the title, two wrapped lines
	# reserved so the status line never jumps. Status
	# stays one plain cream line under it: what just
	# happened, or the tap hint before anything has.
	_objective = Label.new()
	place(_objective, 0.0, 0.0, 1.0, 0.0, 22, 42, -22, 94)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.add_theme_font_size_override("font_size", 21)
	_objective.add_theme_color_override("font_color",
		Palette.BRIGHT_GOLD)
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.add_child(_objective)
	_status = Label.new()
	place(_status, 0.0, 0.0, 1.0, 0.0, 22, 94, -22, 126)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 20)
	_status.add_theme_color_override("font_color", Palette.CREAM)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.add_child(_status)
	_sow_button = _kit_button("Sow: wheat")
	_sow_button.pressed.connect(func() -> void:
		if _report_open():
			return
		_sow_crop = "turnip" if _sow_crop == "wheat" else ("ember_pepper" if _sow_crop == "turnip" else "wheat")
		_sow_button.text = "Sow: " + _sow_crop.replace("_", " ")
		IconSet.on_button(_sow_button, IconSet.item_icon(
			_sow_crop + "_seed"), FarmYard.UI["icon_size"], true))
	# One Kitchen door instead of seven cost-only buttons: the
	# recipe panel shows have against need, whose favorite a
	# meal is, and what is already queued, before any tap spends.
	_kitchen_button = _kit_button("Kitchen")
	_kitchen_button.pressed.connect(func() -> void:
		_open_kitchen())
	_eggs_button = _kit_button("Creatures")
	_eggs_button.pressed.connect(func() -> void:
		if _report_open():
			return
		get_tree().change_scene_to_file("res://roster.tscn"))
	var hour_button := _kit_button("Wait an hour")
	hour_button.pressed.connect(func() -> void:
		if _report_open():
			return
		_message = "An hour passes." if farm.wait_hour() \
			else "Evening settles. Sleep when you are ready."
		_rebuild_world())
	var end_button := _kit_button("Sleep: new day")
	end_button.pressed.connect(func() -> void:
		if _report_open():
			return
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
	_workers_button = _kit_button("Put creatures to work")
	_workers_button.pressed.connect(func() -> void:
		if _report_open():
			return
		_assign_demo_workers())
	var lab_button := _kit_button("Fusion Lab")
	lab_button.pressed.connect(func() -> void:
		if _report_open():
			return
		get_tree().change_scene_to_file("res://fusion_lab.tscn"))
	var map_button := _kit_button("Map")
	map_button.pressed.connect(func() -> void:
		if _report_open():
			return
		get_tree().change_scene_to_file("res://expedition.tscn"))
	var settings_button := _kit_button("Settings")
	settings_button.pressed.connect(func() -> void:
		if _report_open():
			return
		_pause.open_from("menu", func() -> void:
			_pause.open_settings(_settings_res)))
	_report_panel = Panel.new()
	place(_report_panel, 0.5, 0.5, 0.5, 0.5, -310, -340, 310, 340)
	var report_style := StyleBoxFlat.new()
	report_style.bg_color = Color(Palette.DEEP_INDIGO, 0.97)
	report_style.border_color = Palette.GOLD
	report_style.set_border_width_all(3)
	report_style.set_corner_radius_all(16)
	_report_panel.add_theme_stylebox_override("panel", report_style)
	_report_panel.visible = false
	Screen.fit(_report_panel)
	# Landscape: 520 tall centered ends above the bottom
	# bar, so Morning never clips under it.
	Screen.wide(_report_panel, 0.5, 0.5, 0.5, 0.5,
		-310, -260, 310, 260)
	layer.add_child(_report_panel)
	# Long report scrolls (TODO 3): a full roster writes
	# a line per bonded, hungry, and rested creature
	# plus raids, respawns, and wakes, past the panel
	# height, and the tail clipped unseen. The words
	# scroll in the fat-scrollbar gutter Settings uses;
	# Morning stays below, outside the scroll. Label
	# width is the scroll width less the reserved
	# gutter, so wrap height is the true height.
	_report_scroll = ScrollContainer.new()
	place(_report_scroll, 0.0, 0.0, 1.0, 1.0, 32, 28, -32, -140)
	_report_panel.add_child(_report_scroll)
	_report_label = Label.new()
	_report_label.custom_minimum_size.x = 500.0
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.add_theme_font_size_override("font_size", 30)
	_report_label.add_theme_color_override("font_color", Palette.CREAM)
	FatScrollbar.wrap(_report_scroll, _report_label)
	_report_scroll.vertical_scroll_mode = \
		ScrollContainer.SCROLL_MODE_AUTO
	var ok_button := _kit_button("Morning")
	place(ok_button, 0.5, 1.0, 0.5, 1.0, -130, -120, 130, -44)
	ok_button.add_theme_font_size_override("font_size", 32)
	ok_button.pressed.connect(func() -> void:
		_dismiss_report())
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
	kitchen_style.bg_color = Color(Palette.DEEP_INDIGO, 0.97)
	kitchen_style.border_color = Palette.GOLD
	kitchen_style.set_border_width_all(3)
	kitchen_style.set_corner_radius_all(16)
	kitchen_style.set_content_margin_all(20)
	_recipe_panel.add_theme_stylebox_override("panel", kitchen_style)
	_recipe_panel.visible = false
	Screen.fit(_recipe_panel)
	# Bottom bar panel plus four equal doors. Landscape
	# stretches the same bar across the wide frame; the
	# buttons stay one height, one font, icons beside
	# words in both orientations.
	var bar_panel := Panel.new()
	place(bar_panel, 0.0, 1.0, 1.0, 1.0, 0,
		-FarmYard.UI["bar_height"], 0, 0)
	bar_panel.add_theme_stylebox_override("panel",
		Palette.panel_style(0.94))
	bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Screen.wide(bar_panel, 0, 1, 1, 1, 0,
		-FarmYard.UI["bar_height"], 0, 0)
	layer.add_child(bar_panel)
	var menu_panel := Panel.new()
	_menu_panel = menu_panel
	place(menu_panel, 1.0, 1.0, 1.0, 1.0, -392,
		-FarmYard.UI["bar_height"] - 332, -14,
		-FarmYard.UI["bar_height"] - 10)
	menu_panel.add_theme_stylebox_override("panel",
		Palette.panel_style(0.97))
	menu_panel.visible = false
	layer.add_child(menu_panel)
	var menu_button := _kit_button("Menu")
	menu_button.pressed.connect(func() -> void:
		if _report_open():
			return
		menu_panel.visible = not menu_panel.visible)
	layer.add_child(menu_button)
	var bar := [_sow_button, _kitchen_button, _eggs_button,
		menu_button]
	for i in range(bar.size()):
		var b: Button = bar[i]
		if b.get_parent() == null:
			layer.add_child(b)
		var x := 14.0 + float(i) * 174.0
		place(b, 0.0, 1.0, 0.0, 1.0, x,
			-FarmYard.UI["bar_height"] + 12, x + 162,
			-12)
		b.add_theme_font_size_override("font_size",
			FarmYard.UI["button_font"])
		b.clip_text = true
		b.custom_minimum_size = Vector2.ZERO
		var wx := 18.0 + float(i) * 314.0
		Screen.wide(b, 0, 1, 0, 1, wx,
			-FarmYard.UI["bar_height"] + 12, wx + 296, -12)
	var _gs = get_node_or_null("/root/GameState")
	lab_button.visible = _gs != null and _gs.expedition != null and _gs.roster().size() >= 3
	var menu_rows := [_workers_button, hour_button, end_button,
		lab_button, map_button, settings_button]
	# Hidden doors leave no gap: rows pack from the top
	# and the panel height follows the visible count.
	menu_rows = menu_rows.filter(func(b: Button) -> bool:
		return b.visible)
	var menu_h := 28.0 + float(menu_rows.size()) \
		* (FarmYard.UI["menu_row_height"] + 6.0) - 6.0
	place(menu_panel, 1.0, 1.0, 1.0, 1.0, -392,
		-FarmYard.UI["bar_height"] - 10.0 - menu_h, -14,
		-FarmYard.UI["bar_height"] - 10.0)
	Screen.wide(menu_panel, 1, 1, 1, 1, -392,
		-FarmYard.UI["bar_height"] - 10.0 - menu_h, -14,
		-FarmYard.UI["bar_height"] - 10.0)
	layer.move_child(menu_panel, -1)
	for i in range(menu_rows.size()):
		var b: Button = menu_rows[i]
		menu_panel.add_child(b)
		place(b, 0.0, 0.0, 1.0, 0.0, 14,
			14 + i * (FarmYard.UI["menu_row_height"] + 6),
			-14,
			14 + i * (FarmYard.UI["menu_row_height"] + 6)
			+ FarmYard.UI["menu_row_height"])
		b.add_theme_font_size_override("font_size",
			FarmYard.UI["menu_font"])
		b.pressed.connect(func() -> void:
			menu_panel.visible = false)
	# Painted faces beside the plain words: sow crop,
	# oven, creatures, menu rows wear the job they open.
	IconSet.on_button(_sow_button, IconSet.item_icon("wheat_seed"),
		FarmYard.UI["icon_size"], true)
	IconSet.on_button(_kitchen_button, IconSet.tool_icon("ladle"),
		FarmYard.UI["icon_size"], true)
	IconSet.on_button(_eggs_button, IconSet.gear_icon("egg_basket"),
		FarmYard.UI["icon_size"], true)
	IconSet.on_button(menu_button, "icon_ui_settings",
		FarmYard.UI["icon_size"], true)
	IconSet.on_button(_workers_button, IconSet.job_icon("haul"), 36)
	IconSet.on_button(hour_button, IconSet.action_icon("wait"), 36)
	IconSet.on_button(end_button, "icon_ui_end_day", 36)
	IconSet.on_button(lab_button, "icon_action_head_strike", 36)
	IconSet.on_button(map_button, "icon_ui_march", 36)
	IconSet.on_button(settings_button, "icon_ui_settings", 36)
	_recipe_panel.craft_requested.connect(_on_kitchen_craft)
	_recipe_panel.closed.connect(_refresh)
	_hud = Hud.install(layer)
	# Dawn banner arrival (TODO 1): banner_in was built
	# and reduce-motion gated but never wired, so the
	# banner popped in at full size on both hosts.
	_hud.banner_shown.connect(func(_text: String) -> void:
		var panel = _hud.find_child("Banner", true, false)
		if panel != null:
			UiMotion.banner_in(panel))
	# The one Settings surface (TODO 1), same as title
	# and battle pause: farm Menu is where the player
	# lives, so the door lives here too. Close returns
	# to the Menu it opened from and reapplies camera.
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
## doors refuse behind it, so no second Sleep ends another
## day under the report, and every dismissal (Morning,
## Back) fires the queued dawn exactly once.
func _report_open() -> bool:
	return _report_panel != null and _report_panel.visible


func _dismiss_report() -> void:
	if not _report_open():
		return
	_report_panel.visible = false
	_fire_dawn()


func _kit_button(text: String) -> Button:
	if _kit == null:
		_kit = UiKit.new(Palette.kit_config())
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
	if _report_open():
		return
	_recipe_panel.set_recipes(farm.recipe_rows())
	_bump_panel_fonts(_recipe_panel)


## A craft tap queues at its station and the rows refresh in
## place: have-counts drop, the queued count rises, and a
## recipe the pantry can no longer pay disables itself.
func _on_kitchen_craft(recipe_id: String) -> void:
	if _report_open():
		return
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
			and not gs.workers_unlocked():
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
		# Keep at least one marching so Fight is never a
		# trap. Marching is awake: a knocked out squad
		# creature cannot be the one kept back, or the
		# only awake creature goes to a chore and nobody
		# can march until tomorrow.
		var squad_size := 0
		for creature in gs.roster():
			if String(creature.get("assignment", "squad")) == "squad" \
					and int(creature.get("ko_days", 0)) <= 0:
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


## Android Back closes the open panel first (TODO 1):
## Settings through close() so Back saves and applies
## like Close, then Menu, Kitchen, report. At the farm
## root Back does nothing; home is not an exit.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _settings_panel != null and _settings_panel.visible:
		_settings_panel.close()
		return
	if _report_open():
		_dismiss_report()
		return
	if _menu_panel != null and _menu_panel.visible:
		_menu_panel.visible = false
		return
	if _recipe_panel != null and _recipe_panel.visible:
		_recipe_panel.visible = false
		return


## Camera input, one mechanism per gesture, tap
## never fights camera: two raw touches pinch zoom
## (the phone path), magnify and wheel zoom on
## desktop, one-finger drag pans locked to the farm,
## a short tap walks or tends. Only what no button
## or panel took reaches here.
func _unhandled_input(event: InputEvent) -> void:
	# Panels own the ground: tap, drag, and pinch refuse
	# behind Settings, Menu, Kitchen, and report alike.
	# A touch release still clears its track, so a panel
	# opening mid-touch never leaves a stale finger
	# blocking the next tap.
	if (_settings_panel != null and _settings_panel.visible) \
			or (_menu_panel != null and _menu_panel.visible) \
			or (_recipe_panel != null and _recipe_panel.visible) \
			or (_report_panel != null and _report_panel.visible):
		if event is InputEventScreenTouch and not event.pressed:
			_touches.erase(event.index)
			if _touches.size() < 2:
				_pinch_dist = 0.0
		_dragging = false
		return
	var live = preload("res://src/settings_live.gd")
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
				_cam_zoom = FarmYard.pinch_zoom(
					_cam_zoom, dist / _pinch_dist,
					live.sensitivity())
				_pinch_dist = dist
				_apply_camera()
			return
		# One finger: touch also arrives as emulated
		# mouse, which owns pan and tap below.
		return
	if event is InputEventMagnifyGesture:
		_drag_dist = 999.0
		_cam_zoom = FarmYard.pinch_zoom(_cam_zoom,
			event.factor, live.sensitivity())
		_apply_camera()
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [
				MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN]:
		var step := 1.12 if event.button_index \
			== MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12
		_cam_zoom = FarmYard.pinch_zoom(_cam_zoom, step,
			live.sensitivity())
		_apply_camera()
		return
	if event is InputEventMouseMotion and _dragging:
		if _touches.size() >= 2:
			return
		_drag_dist += event.relative.length()
		if _drag_dist > 24.0:
			_cam_target += FarmYard.pan_delta(
				event.relative,
				_cam_zoom * live.camera_factor(),
				live.sensitivity())
			_apply_camera()
		return
	if not (event is InputEventMouseButton
			and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		_dragging = _touches.size() < 2
		if _dragging:
			_drag_dist = 0.0
		return
	_dragging = false
	if _drag_dist > 48.0 or _touches.size() >= 2:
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
	var local := hit / FarmYard.WORLD_SCALE
	var cell := Vector2i(floori((local.x + 8.2) / 2.1 + 0.5), floori((local.z + 2.2) / 2.1 + 0.5))
	if tap_is_coop(Vector2(local.x, local.z)):
		_pending_plot = -1
		_pending_eggs = true
		_avatar_target = Vector3(5.0, 0, 5.6) \
			* FarmYard.WORLD_SCALE
	elif cell.x >= 0 and cell.x < 4 and cell.y >= 0 and cell.y < 4:
		_pending_eggs = false
		_pending_plot = cell.y * 4 + cell.x
		_avatar_target = Vector3(-8.2 + cell.x * 2.1, 0, -2.2 + cell.y * 2.1 + 1.45) * FarmYard.WORLD_SCALE
	else:
		_pending_plot = -1
		_pending_eggs = false
		_avatar_target = Vector3(
			clampf(hit.x, -30.0, 30.0), 0, clampf(hit.z, -27.0, 27.0))


## The coop and its run, yard-local: tap here and you
## walk in and collect. Pond east of the run is not
## the coop; plots west are not either.
static func tap_is_coop(local: Vector2) -> bool:
	return local.x >= 3.9 and local.x <= 7.5 \
		and local.y >= 3.4 and local.y <= 7.9


## Collect eggs by hand (TODO 3): one press gathers
## every nest into the pantry through the core gate
## workers already use. Empty nests say so plainly.
func _collect_eggs_by_hand() -> int:
	var got: int = farm.collect_eggs()
	_message = "Collected %d eggs." % got if got > 0 \
		else "No eggs yet. Hens are working."
	_rebuild_world()
	return got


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


## Every creature body standing on the farm, pure: workers
## at their chores, squad creatures idle beside you (first
## minute, TODO 2: one creature and you, both visible).
## A working roster creature stands once, at its chore.
static func farm_bodies(workers: Array,
		roster: Array) -> Array:
	var entries: Array = []
	var standing := {}
	for worker in workers:
		var job := String(worker.get("assigned_job", ""))
		entries.append({"creature": worker, "job": job,
			"home": FarmLife.worker_spot(job)})
		standing[String(worker.get("id", ""))] = true
	var squad_i := 0
	for creature in roster:
		if String(creature.get("assignment", "squad")) \
				!= "squad":
			continue
		if standing.has(String(creature.get("id", ""))):
			continue
		entries.append({"creature": creature, "job": "idle",
			"home": FarmLife.squad_spot(squad_i)})
		squad_i += 1
	return entries


func _rebuild_world() -> void:
	# Plots read healed, like stations: the field never
	# paints a record core would refuse.
	farm.heal_plots()
	for child in _world.get_children():
		_world.remove_child(child)
		child.queue_free()
	_worker_bodies.clear()
	_hens.clear()
	_smoke_puffs.clear()
	_crop_stalks.clear()
	_ripples.clear()
	_ember_glow = null
	_mill_wheel = null
	# Yard from scratch (src/farm_yard.gd): textured
	# ground past the fence, zone pads, paths, fence,
	# hedge, trees, gate. No slab, no mow lines.
	FarmYard.build(_world)
	# Coop east-south, hens live here.
	_box(_world, Vector3(6.2, 0.55, 4.6), Vector3(2.2, 1.1, 1.6), Color(0.66, 0.48, 0.30))
	_box(_world, Vector3(6.2, 1.25, 4.6), Vector3(2.5, 0.18, 1.9), Color(0.50, 0.32, 0.20))
	_box(_world, Vector3(5.6, 0.4, 5.45), Vector3(0.6, 0.8, 0.08), Color(0.30, 0.20, 0.12))
	# Dirt path gate to plots to stations, farmhouse north,
	# pond east: the yard reads as a place, not a slab.
	_box(_world, Vector3(-6.0, 1.0, -7.0), Vector3(4.6, 2.0, 2.6),
		Color(0.85, 0.76, 0.60))
	var roof := MeshInstance3D.new()
	var roof_mesh := CylinderMesh.new()
	roof_mesh.top_radius = 0.0
	roof_mesh.bottom_radius = 3.0
	roof_mesh.height = 1.1
	roof_mesh.radial_segments = 4
	roof.mesh = roof_mesh
	roof.position = Vector3(-6.0, 2.7, -7.0)
	roof.rotation.y = PI / 4.0
	roof.scale = Vector3(1.15, 1.0, 0.62)
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.62, 0.30, 0.22)
	roof.material_override = roof_mat
	_world.add_child(roof)
	_box(_world, Vector3(-6.0, 0.75, -5.65), Vector3(0.9, 1.5, 0.08),
		Color(0.40, 0.28, 0.18))
	var pond := MeshInstance3D.new()
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = FarmYard.POND_RADIUS
	pond_mesh.bottom_radius = FarmYard.POND_RADIUS
	pond_mesh.height = 0.08
	pond_mesh.radial_segments = 20
	pond.mesh = pond_mesh
	pond.position = Vector3(FarmYard.POND_CENTER.x, 0.0, FarmYard.POND_CENTER.y)
	var pond_mat := StandardMaterial3D.new()
	pond_mat.albedo_color = Palette.POND_WATER
	pond_mat.roughness = 0.22
	# A breath of emission so the blue reads as water
	# in shade and at distance, never grey-green.
	pond_mat.emission_enabled = true
	pond_mat.emission = Palette.POND_WATER
	pond_mat.emission_energy_multiplier = 0.38
	pond.material_override = pond_mat
	_world.add_child(pond)
	# Pond ripples: three rings born at the center,
	# growing and fading in stagger. Water that moves
	# reads as water; the reeds already mark the bank.
	for ri in range(3):
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.90
		ring_mesh.outer_radius = 1.0
		ring.mesh = ring_mesh
		ring.position = FarmLife.POND_CENTER \
			+ Vector3(0, 0.0, 0)
		var ring_mat := StandardMaterial3D.new()
		ring_mat.albedo_color = Palette.POND_RIPPLE
		ring_mat.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.shading_mode = \
			BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = ring_mat
		_world.add_child(ring)
		_ripples.append(ring)
	# Plots: soil state and crop growth worn in 3D.
	for i in range(farm.plots.size()):
		var plot: Dictionary = farm.plots[i]
		var pos := Vector3(-8.2 + float(i % 4) * 2.1, 0, -2.2 + float(i / 4) * 2.1)
		var soil := Palette.PLOT_SOIL
		match String(plot["state"]):
			"tilled":
				soil = Palette.PLOT_TILLED
			"growing":
				soil = Palette.PLOT_WET if bool(plot["watered"]) else Palette.PLOT_DRY
			"ready":
				soil = Palette.PLOT_READY
		if i >= 4 and not bool(plot.get("unlocked", false)):
			# Locked land is dry grass at ground level,
			# palest read in the field, tufts and sign
			# name it room to grow. No mow lines, no
			# slab. Tap it with 2 wood to clear a plot.
			var locked := _box(_world,
				pos + Vector3(0, -0.01, 0),
				Vector3(1.98, 0.08, 1.98),
				Palette.LOCKED_GRASS)
			locked.material_override = Textures.material(
				"grass", Palette.LOCKED_GRASS, 1.6, false)
			continue
		var bed := _box(_world, pos + Vector3(0, 0.02, 0),
			Vector3(1.95, 0.20, 1.95), soil)
		bed.material_override = Textures.material(
			"dirt", soil, 1.6, false)
		if plot["state"] in ["growing", "ready"]:
			# Growth stages read at phone size: sprout
			# leaves, green cone, tall with a head, ready
			# in crop color. Frac is core growth over the
			# crop's own grow time, pepper included.
			var crop := String(plot.get("crop", "wheat"))
			var grow_total := float(Homestead.CROPS.get(
				crop, {"grow_seconds": 720.0})["grow_seconds"])
			var frac := 1.0 if plot["state"] == "ready" else clampf(float(plot["growth"]) / grow_total, 0.0, 1.0)
			var stage := FarmLife.crop_stage(
				String(plot["state"]), frac)
			var height := FarmLife.crop_height(stage, frac)
			var crop_color := FarmLife.crop_color(crop, stage)
			var stalk_i := 0
			for offset in [Vector3(-0.45, 0, -0.45), Vector3(0.45, 0, -0.4), Vector3(0, 0, 0.45), Vector3(-0.4, 0, 0.4), Vector3(0.45, 0, 0.45), Vector3(-0.45, 0, 0.05)]:
				var stalk := Node3D.new()
				stalk.position = pos + offset + Vector3(0, 0.12, 0)
				_world.add_child(stalk)
				if stage == "sprout":
					_sphere(stalk, Vector3(-0.09, height, 0),
						0.11, crop_color, Vector3(1.3, 0.55, 0.8))
					_sphere(stalk, Vector3(0.09, height + 0.04, 0),
						0.11, crop_color, Vector3(1.3, 0.55, 0.8))
				else:
					var cone := MeshInstance3D.new()
					var cone_mesh := CylinderMesh.new()
					cone_mesh.top_radius = 0.0
					cone_mesh.bottom_radius = 0.16
					cone_mesh.height = height
					cone.mesh = cone_mesh
					cone.position = Vector3(0, height * 0.5, 0)
					var mat := StandardMaterial3D.new()
					mat.albedo_color = crop_color
					cone.material_override = mat
					stalk.add_child(cone)
					if stage in ["tall", "ready"]:
						# The head names the crop: wheat
						# grain, turnip shoulder, pepper
						# fruit.
						var head_color := crop_color
						if crop == "wheat":
							head_color = Color(0.92, 0.74, 0.28) \
								if stage == "ready" \
								else Color(0.72, 0.72, 0.34)
						elif crop == "turnip":
							head_color = Color(0.55, 0.42, 0.68)
						elif crop == "ember_pepper":
							head_color = Color(0.88, 0.30, 0.14)
						_sphere(stalk, Vector3(0, height + 0.05, 0),
							0.13, head_color,
							Vector3(0.85, 1.25, 0.85))
				_crop_stalks.append({"node": stalk,
					"stage": stage,
					"phase": float(i) * 0.9 + float(stalk_i) * 0.55})
				stalk_i += 1
	# Hens beside the plots, eggs waiting shown as white
	# spheres. Each hen is one body with a head that pecks;
	# her eggs stay put while she wanders her little circle.
	for h in range(farm.hens.size()):
		var hen_pos := Vector3(4.8 + float(h % 2) * 1.1, 0, 6.2 + float(h / 2) * 1.0)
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
		# Tail up at the back, feet under her: the
		# scratch and the flick need somewhere to live.
		var tail := Node3D.new()
		tail.position = Vector3(-0.26, 0.38, 0)
		hen.add_child(tail)
		var tail_mesh := MeshInstance3D.new()
		var tail_cone := CylinderMesh.new()
		tail_cone.top_radius = 0.0
		tail_cone.bottom_radius = 0.13
		tail_cone.height = 0.42
		tail_mesh.mesh = tail_cone
		tail_mesh.position = Vector3(-0.10, 0.16, 0)
		tail_mesh.rotation.z = 0.7
		var tail_mat := StandardMaterial3D.new()
		tail_mat.albedo_color = Color(0.88, 0.84, 0.78)
		tail_mesh.material_override = tail_mat
		tail.add_child(tail_mesh)
		var foot_l := _box(hen, Vector3(0, 0.03, 0.11),
			Vector3(0.20, 0.05, 0.07), Color(0.90, 0.60, 0.20))
		var foot_r := _box(hen, Vector3(0, 0.03, -0.11),
			Vector3(0.20, 0.05, 0.07), Color(0.90, 0.60, 0.20))
		_hens.append({"body": hen, "head": head,
			"tail": tail, "foot_l": foot_l, "foot_r": foot_r,
			"home": hen_pos, "phase": float(h) * 1.7})
		for e in range(mini(int(farm.hens[h]["eggs_waiting"]), 3)):
			_sphere(_world, hen_pos + Vector3(-0.35, 0.1, -0.18 + 0.18 * e), 0.09, Color.WHITE, Vector3(0.85, 1.1, 0.85))
	# Mill and oven structures.
	_box(_world, Vector3(5.8, 0.7, -3.2), Vector3(1.5, 1.4, 1.5), Color(0.55, 0.42, 0.30))
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.32
	torus.outer_radius = 0.48
	wheel.mesh = torus
	wheel.position = Vector3(5.8, 1.85, -3.2)
	wheel.basis = Basis(Vector3.RIGHT, PI / 2.0) \
		* Basis(Vector3.UP, _mill_spin)
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.45, 0.33, 0.22)
	wheel.material_override = wheel_mat
	_world.add_child(wheel)
	# Spokes and hub: a bare torus spinning is invisible,
	# the cross is what the eye reads as turning.
	_box(wheel, Vector3.ZERO, Vector3(0.92, 0.07, 0.10),
		Color(0.52, 0.38, 0.24))
	_box(wheel, Vector3.ZERO, Vector3(0.10, 0.07, 0.92),
		Color(0.52, 0.38, 0.24))
	_sphere(wheel, Vector3.ZERO, 0.13, Color(0.38, 0.27, 0.17))
	_mill_wheel = wheel
	_box(_world, Vector3(5.8, 0.65, -0.6), Vector3(1.5, 1.3, 1.5), Color(0.45, 0.38, 0.34))
	_box(_world, Vector3(5.8, 1.6, -0.6), Vector3(0.4, 0.7, 0.4), Color(0.35, 0.30, 0.28))
	if farm.station_queue("oven") > 0:
		for puff_i in range(4):
			var puff := _sphere(_world,
				FarmLife.SMOKE_ORIGIN, 0.18,
				Color(0.8, 0.8, 0.82, 0.55))
			var puff_mat := puff.material_override \
				as StandardMaterial3D
			puff_mat.transparency = \
				BaseMaterial3D.TRANSPARENCY_ALPHA
			_smoke_puffs.append(puff)
	# Creature bodies: workers at their chores, squad
	# idle beside you. Spots and facing match the zones:
	# field hands face the plots from the path edge,
	# miller and cook face their station, the hauler
	# paces between stations, the guard holds the gate.
	var facings := {
		"farm": 2.7, "water_brew": 2.7, "mill": -0.45,
		"cook": -0.45, "haul_mine": 0.0, "guard_hunt": 2.9,
		"coop": 0.6, "idle": -0.8, "rest": -0.8,
	}
	var worker_i := 0
	var gs_bodies = get_node_or_null("/root/GameState")
	var roster: Array = []
	if gs_bodies != null and gs_bodies.homestead == farm:
		roster = gs_bodies.roster()
	for entry in farm_bodies(farm.workers, roster):
		var worker: Dictionary = entry["creature"]
		var body := CreatureBody.build(worker)
		body.scale = Vector3.ONE * 1.0
		var job := String(entry["job"])
		var home: Vector3 = entry["home"]
		body.position = home
		body.rotation.y = float(facings.get(job, -PI / 4.0))
		_world.add_child(body)
		var phase := float(worker_i) * 2.3
		var effective := FarmLife.effective_job(job,
			farm.station_queue("mill"),
			farm.station_queue("oven"))
		body.call("set_chore", effective, phase, _life_t)
		if int(worker.get("ko_days", 0)) > 0:
			body.call("set_state", "ko")
		var prop := _build_prop(job)
		if prop != null:
			body.add_child(prop)
			prop.visible = effective == job
		_worker_bodies.append({"body": body, "home": home,
			"id": String(worker.get("id", "")),
			"bubble": TalkBubble.build(body, 2.35),
			"job": job, "effective": effective,
			"facing": float(facings.get(job, -PI / 4.0)),
			"prop": prop,
			"ko": int(worker.get("ko_days", 0)) > 0,
			"phase": phase})
		worker_i += 1
	# Purposeful dressing only: windows, porch, coop
	# ramp and perch, station faces, path stones,
	# gate mark, meadow shade, pond reeds, locked
	# mow line. Table and law in src/farm_dressing.gd.
	FarmDressing.build(_world)
	FarmBuildings.build(_world)
	# Scan by meta, not name: a rebuild queues the old
	# world for deletion, so duplicate dressing names
	# uniquify and a name lookup finds the dying copy.
	_ember_glow = null
	for child in _world.get_children():
		if String(child.get_meta("piece_name", "")) \
				== "oven_ember_glow" \
				and not child.is_queued_for_deletion():
			_ember_glow = child as MeshInstance3D
	_refresh()


## One bounded prop per chore, built once with the
## body: hoe for the field hand, spray droplets for
## the waterer, spoon for the cook, crate for the
## hauler, feed dots at the coop. Nothing on a plot:
## props ride the worker, spray lands on the path edge
## side the worker already stands on.
func _build_prop(job: String) -> Node3D:
	var prop := Node3D.new()
	prop.name = "ChoreProp"
	match job:
		"farm":
			prop.position = Vector3(0.42, 0.72, 0)
			var handle := MeshInstance3D.new()
			var handle_mesh := CylinderMesh.new()
			handle_mesh.top_radius = 0.035
			handle_mesh.bottom_radius = 0.035
			handle_mesh.height = 0.95
			handle.mesh = handle_mesh
			handle.position = Vector3(0.18, -0.30, 0)
			handle.rotation.z = 0.5
			var handle_mat := StandardMaterial3D.new()
			handle_mat.albedo_color = Color(0.50, 0.36, 0.22)
			handle.material_override = handle_mat
			prop.add_child(handle)
			_box(prop, Vector3(0.42, -0.68, 0),
				Vector3(0.30, 0.07, 0.20),
				Color(0.55, 0.58, 0.62))
		"water_brew":
			for i in range(7):
				var drop := _sphere(prop, Vector3.ZERO, 0.055,
					Color(0.45, 0.70, 0.95, 0.75))
				var dmat := drop.material_override \
					as StandardMaterial3D
				dmat.transparency = \
					BaseMaterial3D.TRANSPARENCY_ALPHA
				dmat.shading_mode = \
					BaseMaterial3D.SHADING_MODE_UNSHADED
		"cook":
			prop.position = Vector3(0.45, 0.78, 0)
			var spoon := MeshInstance3D.new()
			var spoon_mesh := CylinderMesh.new()
			spoon_mesh.top_radius = 0.03
			spoon_mesh.bottom_radius = 0.03
			spoon_mesh.height = 0.80
			spoon.mesh = spoon_mesh
			spoon.position = Vector3(0.16, -0.28, 0)
			spoon.rotation.z = 0.45
			var spoon_mat := StandardMaterial3D.new()
			spoon_mat.albedo_color = Color(0.62, 0.46, 0.30)
			spoon.material_override = spoon_mat
			prop.add_child(spoon)
			_sphere(prop, Vector3(0.34, -0.62, 0), 0.09,
				Color(0.70, 0.52, 0.34), Vector3(1.2, 0.5, 0.9))
		"haul_mine":
			prop.position = Vector3(-0.18, 1.02, 0)
			_box(prop, Vector3.ZERO, Vector3(0.58, 0.52, 0.58),
				Color(0.58, 0.44, 0.29))
			_box(prop, Vector3(0, 0.28, 0),
				Vector3(0.64, 0.08, 0.64),
				Color(0.45, 0.33, 0.21))
		"coop":
			prop.position = Vector3(0.55, 0.06, 0)
			for i in range(5):
				_sphere(prop, Vector3(0.12 * float(i % 3),
					0.0, 0.16 * float(i / 3) - 0.08), 0.045,
					Color(0.92, 0.78, 0.42))
		_:
			return null
	return prop


func _refresh() -> void:
	if _recipe_panel != null and _recipe_panel.visible:
		_recipe_panel.set_recipes(farm.recipe_rows())
		_bump_panel_fonts(_recipe_panel)
	if _eggs_button != null:
		var waiting := 0
		for hen in farm.hens:
			waiting += int(hen["eggs_waiting"])
		_eggs_button.text = "Creatures"
		_eggs_button.disabled = false
	if _workers_button != null:
		var working: int = farm.workers.size()
		var gs = get_node_or_null("/root/GameState")
		if gs != null and gs.homestead == farm:
			working = 0
			for creature in gs.roster():
				if String(creature.get("assignment", "squad")) != "squad":
					working += 1
		_workers_button.text = "Recall all workers" if working > 0 else "Put creatures to work"
		_workers_button.add_theme_font_size_override("font_size", FarmYard.UI["menu_font"])
	_title.text = "Day %d · Seed %d · Bread %d · Meals %d" % [
		farm.clock.day, farm.count("wheat_seed"),
		farm.count("bread"), farm.meals_available()]
	_status.text = _message
	if _objective != null:
		var gs_obj = get_node_or_null("/root/GameState")
		_objective.text = gs_obj.objective() \
			if gs_obj != null and gs_obj.homestead == farm else ""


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
		sound.play_tone(freq, dur, slide, "sine", volume_db,
			0.244, true) # farm ambience is music
