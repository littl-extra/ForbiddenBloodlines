extends Node3D
## The player body, one body everywhere (Micheal,
## 2026-12-25: one creature start, you fight and net).
## Built by the character_creator addon adopted from the
## clean toolbox; this module only dresses it in Indigo
## Dawn, hangs the coiled net on the throwing arm, and
## poses it: walk on farm and map, fight stance and net
## throw on the field. Presentation only, no rules here.
## Core truth stays in src/expedition.gd (the avatar
## unit) and the farm actor position in homestead.gd.
##
## Wrapper front matches the host scene: farm actors
## face +z, fight and map bodies face +x. The creator
## body faces -z, so the inner yaw table turns it once.
## Feet at y 0 in wrapper space, like creature bodies.

const Creator = preload(
	"res://addons/character_creator/character_creator.gd")
const Palette = preload("res://src/palette.gd")

## One scale per stage, sized against the creatures
## already standing there: farm world is x3 with worker
## bodies at scale 1, fight bodies at 0.85, map warband
## at 0.68 lead and 0.60 file. You stand a head over
## your creature, never a giant, never a child.
const SCALES := {"farm": 2.8, "fight": 0.85, "map": 0.62}
const FRONT_YAW := {"farm": PI, "fight": -PI / 2.0,
	"map": -PI / 2.0}
const POSES := ["idle", "walk", "fight", "net", "stun", "ko"]
const NET_THROW_SEC := 0.62
const WALK_CYCLE_HZ := 1.9

var _inner: Node3D
var _stage := "farm"
var _data := {}
var _joints := {}
var _base_pose := "idle"
var _walk_speed := 0.0
var _phase := 0.0
var _throw_t := -1.0
var _hop_t := -1.0
var _hop_delay := 0.0
var _clock := 0.0


## The default look until the creator panel lands:
## ranger cut (hood, jacket, boots, backpack) recolored
## to the palette, gold trim, no bloodline hue borrowed.
## Saved creator data replaces this dict whole later.
static func default_data() -> Dictionary:
	var d := Creator.preset_data("ranger")
	d["outfit"].merge({
		"primary": "2e3a6e", "secondary": "23234d",
		"trim": "c79e4d", "pattern": "none"}, true)
	return d


## Pure joint angles per pose. Walk and net take a
## phase 0..1 so tests can pin the swing without a
## scene: legs oppose, arms counter-swing, the net arm
## winds back past the shoulder then whips forward.
static func pose_angles(pose: String,
		phase: float = 0.0) -> Dictionary:
	var swing := sin(phase * TAU)
	match pose:
		"walk":
			return {
				"ArmL": Vector3(0.55 * swing, 0, -0.16),
				"ArmR": Vector3(-0.55 * swing, 0, 0.16),
				"LegL": Vector3(-0.62 * swing, 0, 0.03),
				"LegR": Vector3(0.62 * swing, 0, -0.03),
				"Head": Vector3(0.06, 0, 0),
			}
		"fight":
			# Guard up, net arm cocked back, knees bent
			# in a stagger: ready, not posing.
			return {
				"ArmL": Vector3(-0.95, 0, -0.42),
				"ArmR": Vector3(0.72, 0, 0.55),
				"LegL": Vector3(-0.34, 0, 0.06),
				"LegR": Vector3(0.30, 0, -0.06),
				"Head": Vector3(0.10, 0, 0),
			}
		"net":
			# phase 0 windup, 0.45 release, 1 follow.
			var k := clampf(phase, 0.0, 1.0)
			var arm := lerpf(2.35, -1.55,
				smoothstep(0.25, 0.55, k))
			if k < 0.25:
				arm = lerpf(0.72, 2.35, k / 0.25)
			return {
				"ArmL": Vector3(-0.95 + 0.7 * k, 0, -0.42),
				"ArmR": Vector3(arm, 0, 0.35),
				"LegL": Vector3(-0.42, 0, 0.06),
				"LegR": Vector3(0.38, 0, -0.06),
				"Head": Vector3(0.10 - 0.16 * k, 0, 0),
			}
		"stun":
			return {
				"ArmL": Vector3(0.25, 0, -0.55),
				"ArmR": Vector3(0.25, 0, 0.55),
				"LegL": Vector3(-0.10, 0, 0.10),
				"LegR": Vector3(0.10, 0, -0.10),
				"Head": Vector3(0.28, 0, 0.22),
			}
		"ko":
			return {
				"ArmL": Vector3(0.15, 0, -0.85),
				"ArmR": Vector3(0.15, 0, 0.85),
				"LegL": Vector3(0.05, 0, 0.08),
				"LegR": Vector3(-0.05, 0, -0.08),
				"Head": Vector3(0.35, 0, 0.30),
			}
	return {
		"ArmL": Vector3(0, 0, -0.17),
		"ArmR": Vector3(0, 0, 0.17),
		"LegL": Vector3.ZERO,
		"LegR": Vector3.ZERO,
		"Head": Vector3.ZERO,
	}


## Build the body for one stage. data is creator data;
## empty means the Indigo Dawn default above.
static func build(stage: String,
		data: Dictionary = {}) -> Node3D:
	var avatar = load("res://src/player_avatar.gd").new()
	avatar.name = "PlayerAvatar"
	avatar.scale = Vector3.ONE * float(SCALES.get(stage, 1.0))
	avatar._stage = stage
	avatar._data = (data if not data.is_empty()
		else default_data()).duplicate(true)
	avatar._build_inner()
	avatar._build_ring()
	avatar._build_nameplate(stage)
	avatar.set_pose("fight" if stage == "fight" else "idle")
	return avatar


## Build (or rebuild) the creator body at the Quality
## row's tier and hang the net on its arm. Ring and
## nameplate live outside the inner body and survive.
func _build_inner() -> void:
	# Quality row reaches you too: default keeps the
	# shipped medium body, Best steps down, Maximum up.
	var inner: Node3D = Creator.build(_data,
		preload("res://src/settings_live.gd").creator_tier())
	inner.name = "CreatorBody"
	inner.rotation.y = float(FRONT_YAW.get(_stage, 0.0))
	add_child(inner)
	move_child(inner, 0)
	_inner = inner
	_joints = {}
	var rig := inner.get_node_or_null("Rig")
	if rig != null:
		for joint_name in ["ArmL", "ArmR", "LegL",
				"LegR", "Head"]:
			var joint := rig.get_node_or_null(joint_name)
			if joint != null:
				_joints[joint_name] = joint
	_build_net_prop()


## Quality changed under a body already on screen:
## creature skins refresh in place, but geometry tier
## is baked at build, so you rebuild. Pose, walk, and
## timed beats carry over; an unchanged tier is a
## no-op, so slider ticks never churn the body.
func refresh_quality() -> bool:
	var tier: String = preload(
		"res://src/settings_live.gd").creator_tier()
	if _inner != null and String(
			_inner.get_meta("quality", "")) == tier:
		return false
	var throw_t := _throw_t
	var hop_t := _hop_t
	var hop_delay := _hop_delay
	if _inner != null:
		remove_child(_inner)
		_inner.free()
		_inner = null
	_build_inner()
	set_pose(_base_pose)
	_throw_t = throw_t
	_hop_t = hop_t
	_hop_delay = hop_delay
	if _throw_t >= 0.0:
		_apply("net", clampf(
			_throw_t / NET_THROW_SEC, 0.0, 1.0))
	return true


## The coiled net rides the throwing forearm: two rope
## rings and lead weights, gold-flecked so the capture
## tool reads at phone size before it ever flies. The
## flying net itself stays main.gd's arc visual.
func _build_net_prop() -> void:
	var arm: Node3D = _joints.get("ArmR")
	if arm == null:
		return
	var coil := Node3D.new()
	coil.name = "CoiledNet"
	coil.position = Vector3(0.05, -0.58, 0.02)
	arm.add_child(coil)
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.78, 0.68, 0.48)
	rope.roughness = 0.9
	for i in range(3):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.13 - 0.02 * float(i)
		torus.outer_radius = 0.17 - 0.02 * float(i)
		ring.mesh = torus
		ring.position = Vector3(0, -0.05 * float(i), 0)
		ring.rotation.x = PI / 2.0
		ring.material_override = rope
		coil.add_child(ring)
	var lead := StandardMaterial3D.new()
	lead.albedo_color = Palette.BRIGHT_GOLD
	lead.metallic = 0.55
	lead.roughness = 0.35
	for i in range(6):
		var bead := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.032
		sphere.height = 0.064
		bead.mesh = sphere
		var a := float(i) / 6.0 * TAU
		bead.position = Vector3(cos(a) * 0.15, -0.13,
			sin(a) * 0.15)
		bead.material_override = lead
		coil.add_child(bead)


## Gold ground ring: you are the one human in a field
## of creatures, the ring says so without a word.
func _build_ring() -> void:
	var ring := MeshInstance3D.new()
	ring.name = "YouRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.42
	ring.mesh = torus
	ring.position = Vector3(0, 0.03, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Palette.BRIGHT_GOLD
	mat.emission_enabled = true
	mat.emission = Palette.GOLD
	mat.emission_energy_multiplier = 0.55
	ring.material_override = mat
	add_child(ring)


## Same Nameplate node creature bodies carry, so map
## and fight code that reads plates works unchanged.
func _build_nameplate(stage: String) -> void:
	var label := Label3D.new()
	label.name = "Nameplate"
	label.text = "You"
	label.position = Vector3(0, 2.08, 0)
	label.font_size = 48
	label.pixel_size = 0.0042
	# On the farm you need no label over your own head,
	# and at yard scale it would shout. Map and fight
	# keep the plate creature bodies carry.
	label.visible = stage != "farm"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.modulate = Color(1.0, 0.88, 0.45)
	label.outline_size = 12
	add_child(label)


func _apply(pose: String, phase: float = 0.0) -> void:
	var angles := pose_angles(pose, phase)
	for joint_name in angles:
		var joint: Node3D = _joints.get(joint_name)
		if joint != null:
			joint.rotation = angles[joint_name]


## Hold one pose. Walk holds mid-stride, net holds the
## release frame; hosts that move call set_walk_speed
## and let _process run the cycle instead.
func set_pose(pose: String) -> void:
	_base_pose = pose if pose in POSES else "idle"
	_throw_t = -1.0
	if _inner != null:
		_inner.rotation.x = -1.35 if _base_pose == "ko" \
			else 0.0
		_inner.position.y = 0.22 if _base_pose == "ko" \
			else 0.0
	_apply(_base_pose, 0.18 if _base_pose == "walk" \
		else 0.5)


## Fight interface, same calls creature rigs answer:
## idle holds the fight stance, stun sways, ko falls.
func set_state(next: String) -> void:
	match next:
		"stun":
			set_pose("stun")
		"ko":
			set_pose("ko")
		_:
			set_pose("fight")


## Head is a shoulder strike, net is the throw. Both
## ride the same timed beat the flying net uses.
func play_attack(kind: String) -> void:
	if kind == "net":
		_throw_t = 0.0
	else:
		_throw_t = 0.30


func play_victory_hop(delay: float = 0.0) -> void:
	# Reduce motion: you stand with the squad, no hop.
	if preload("res://src/settings_live.gd").reduce_motion():
		_hop_t = -1.0
		if _inner != null:
			_inner.position.y = 0.0
		return
	_hop_delay = delay
	_hop_t = 0.0


## 0 still, 1 full stride. Farm and map feed real
## movement here; the cycle speed follows the feet.
func set_walk_speed(speed01: float) -> void:
	_walk_speed = clampf(speed01, 0.0, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	if _throw_t >= 0.0:
		_throw_t += delta
		var k := _throw_t / NET_THROW_SEC
		if k >= 1.0:
			_throw_t = -1.0
			_apply(_base_pose)
		else:
			_apply("net", k)
		return
	if _hop_t >= 0.0:
		_hop_t += delta
		var t := _hop_t - _hop_delay
		if t >= 0.0:
			var k := clampf(t / 0.45, 0.0, 1.0)
			if _inner != null:
				_inner.position.y = sin(k * PI) * 0.22
			if k >= 1.0:
				_hop_t = -1.0
				if _inner != null:
					_inner.position.y = 0.0
		return
	if _walk_speed > 0.02 and _base_pose != "ko":
		_phase = fposmod(_phase + delta * WALK_CYCLE_HZ
			* (0.55 + 0.45 * _walk_speed), 1.0)
		_apply("walk", _phase)
		if _inner != null:
			_inner.position.y = absf(sin(_phase * TAU)) \
				* 0.045 * _walk_speed
	elif _base_pose in ["idle", "fight"]:
		# Breath: shoulders rise a hair, never a puppet
		# freeze, never a dance.
		var breath := sin(_clock * 1.7) * 0.035
		_apply(_base_pose)
		for joint_name in ["ArmL", "ArmR"]:
			var joint: Node3D = _joints.get(joint_name)
			if joint != null:
				joint.rotation.x += breath
		if _inner != null:
			_inner.position.y = 0.0
