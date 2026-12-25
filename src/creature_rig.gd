extends Node3D
## Procedural life for a creature body. No keyframes: breathing,
## head bob, tail wag, wing flap, squash, all math with a per-
## creature phase so a squad never moves in lockstep. States:
## idle, stun, ko. Impulses: attack lunge, hit shake.

var state := "idle"
## Which limbs part this body wears, set by the composer.
## Locomotion reads it: wings hover, slither sways, burrow
## sinks. Empty means the generic walk.
var limbs_part := ""
## Slowest gait this body shows while its scene moves it.
## Map defenders pace a tiny oval: real speed reads near
## zero, so without a floor they glide with still legs.
## Battle and the warband leave it 0; speed tells truth.
var gait_floor := 0.0
## Tier and species-plan scale the composer put on the Rig
## node. Breathing multiplies it, never replaces it: a tier 4
## Apex must stay bigger than a tier 1 wild while it idles.
var base_scale := Vector3.ONE
var _from_state := "idle"
var _state_t := 99.0
var _phase := 0.0
var _time := 0.0
var _attack_t := 0.0
var _hit_t := 0.0
var _prev_pos := Vector3.ZERO
var _speed := 0.0
var _attack_style := ""
var _capture_t := 99.0
var _victory_t := 99.0

## Seconds from net throw to the prey settling in it, and the
## victory hop's full arc. The scene hides a captured body only
## after CAPTURE_TIME, so the net never lands on an empty hex.
const CAPTURE_TIME := 1.70
const VICTORY_TIME := 1.25


func _ready() -> void:
	_phase = float(absi(name.hash()) % 628) / 100.0
	var rig := get_node_or_null("Rig") as Node3D
	if rig:
		base_scale = rig.scale


## State changes are transitions, not teleports. Re-asserting
## the same state (the scene refreshes every frame of truth)
## must never restart the clock.
func set_state(next: String) -> void:
	if next == state:
		return
	_from_state = state
	state = next
	_state_t = 0.0


func transitioning() -> bool:
	return _state_t < transition_time(_from_state, state)


static func transition_time(from_state: String, to_state: String) -> float:
	if to_state == "ko":
		return 0.85
	if from_state == "ko":
		return 0.70
	if to_state == "stun":
		return 0.50
	if from_state == "stun":
		return 0.45
	return 0.0


## The pose of a state change at a moment in it. Pure math, so
## the suite can pin the arc: a KO staggers back, falls faster
## as it goes, and settles with a squash; waking pushes up and
## overshoots a little; a stun lurches and dips; shaking a stun
## off is a decaying wiggle. roll is rig rotation.z, lift rides
## on rig y, squash scales rig y, shake is rig rotation.y,
## upright 0..1 scales breathing so a falling body stops
## idling before it lands.
static func transition_pose(from_state: String, to_state: String,
		elapsed: float) -> Dictionary:
	var pose := {"roll": 0.0, "lift": 0.0, "squash": 1.0,
		"shake": 0.0, "upright": 1.0}
	var total := transition_time(from_state, to_state)
	if to_state == "ko":
		var t := clampf(elapsed / total, 0.0, 1.0)
		if t < 0.25:
			# Stagger: sway back against the fall first.
			var k := t / 0.25
			pose["roll"] = -0.18 * sin(k * PI)
			pose["lift"] = 0.04 * sin(k * PI)
			pose["upright"] = 1.0 - 0.5 * k
		else:
			var k := (t - 0.25) / 0.75
			var fall := pow(k, 1.7)
			pose["roll"] = (PI / 2.2) * fall
			if k > 0.85:
				# Settle bounce, dying out as it lands.
				pose["roll"] -= 0.06 * sin((k - 0.85) / 0.15 * PI) * (1.0 - k)
			pose["lift"] = 0.10 * sin(k * PI) * (1.0 - k)
			pose["squash"] = 1.0 - 0.22 * sin(clampf((k - 0.8) / 0.2, 0.0, 1.0) * PI)
			pose["upright"] = 0.5 * (1.0 - k)
		return pose
	if from_state == "ko":
		var t := clampf(elapsed / total, 0.0, 1.0)
		pose["roll"] = (PI / 2.2) * pow(1.0 - t, 1.5) - 0.12 * sin(t * PI) * t
		pose["lift"] = 0.14 * sin(t * PI)
		pose["squash"] = 1.0 + 0.10 * sin(t * PI)
		pose["upright"] = t
		return pose
	if to_state == "stun":
		var t := clampf(elapsed / total, 0.0, 1.0)
		pose["roll"] = 0.20 * sin(t * PI)
		pose["squash"] = 1.0 - 0.22 * sin(minf(t * 1.6, 1.0) * PI * 0.5) * (1.0 - 0.5 * t)
		pose["lift"] = -0.05 * sin(t * PI)
		return pose
	if from_state == "stun":
		var t := clampf(elapsed / total, 0.0, 1.0)
		pose["shake"] = 0.5 * sin(elapsed * 28.0) * (1.0 - t)
		pose["squash"] = 1.0 + 0.08 * sin(t * PI * 2.0) * (1.0 - t)
		return pose
	return pose


## The prey fights the net: quiet while it flies (0.55s, the
## scene's arc), then three thrashes that lose strength, then a
## settled crouch. Pure math, pinned by the suite.
static func capture_pose(elapsed: float) -> Dictionary:
	var pose := {"roll": 0.0, "lift": 0.0, "squash": 1.0, "shake": 0.0}
	if elapsed < 0.55 or elapsed >= CAPTURE_TIME:
		if elapsed >= CAPTURE_TIME:
			pose["squash"] = 0.86
		return pose
	var k := (elapsed - 0.55) / (CAPTURE_TIME - 0.55)
	var fight := sin(k * PI) * (1.0 - 0.55 * k)
	pose["roll"] = 0.38 * sin(elapsed * 13.0) * fight
	pose["shake"] = 0.55 * sin(elapsed * 17.0 + 1.0) * fight
	pose["lift"] = 0.13 * absf(sin(elapsed * 9.0)) * fight
	pose["squash"] = 1.0 - 0.16 * fight + 0.10 * sin(elapsed * 13.0) * fight
	if k > 0.8:
		pose["squash"] = lerpf(float(pose["squash"]), 0.86, (k - 0.8) / 0.2)
	return pose


## Winners hop: a crouch, two hops (second smaller), land
## neutral. Delay is the caller's stagger, so a squad never
## hops in lockstep. Pure math, pinned by the suite.
static func victory_pose(elapsed: float) -> Dictionary:
	var pose := {"roll": 0.0, "lift": 0.0, "squash": 1.0, "shake": 0.0}
	if elapsed < 0.0 or elapsed >= VICTORY_TIME:
		return pose
	var k := elapsed / VICTORY_TIME
	if k < 0.16:
		pose["squash"] = 1.0 - 0.20 * sin(k / 0.16 * PI * 0.5)
		return pose
	var hop := (k - 0.16) / 0.84
	var arc := absf(sin(hop * PI * 2.0))
	pose["lift"] = 0.42 * arc * (1.0 - 0.35 * hop)
	pose["squash"] = 1.0 + 0.14 * arc - 0.12 * (1.0 - arc) * sin(hop * PI)
	pose["roll"] = 0.10 * sin(hop * PI * 4.0) * (1.0 - hop)
	return pose


## How each limbs part moves, idle and travelling. Pure math,
## pinned by the suite. moving is 0..1 travel speed. lift
## rides rig y, lean is rig rotation.z, sway is rig
## rotation.y, squash scales rig y, flap and swing turn the
## Limbs socket. Wings never touch ground; ground limbs are
## still at rest; slither travels by sway, not bob.
## Pure: travel speed to gait amount. 2.5 u/s is a full
## stride; a scene-set floor keeps slow patrols stepping.
static func moving_amount(speed: float, floor_amount: float) -> float:
	return clampf(maxf(speed / 2.5, floor_amount), 0.0, 1.0)


static func locomotion_pose(limbs: String, moving: float,
		time: float, phase: float) -> Dictionary:
	var m := clampf(moving, 0.0, 1.0)
	var pose := {"lift": 0.0, "lean": 0.0, "sway": 0.0,
		"squash": 1.0, "flap": 0.0, "swing": 0.0}
	match limbs:
		"wings":
			# Hover always, higher and leaning in when travelling,
			# wings beating harder the faster it goes.
			pose["lift"] = 0.16 + 0.10 * m \
				+ (0.035 + 0.03 * m) * sin(time * (5.0 + 5.0 * m) + phase)
			pose["lean"] = -0.22 * m
			pose["flap"] = (0.35 + 0.55 * m) * sin(time * (6.0 + 7.0 * m) + phase)
		"blast_hop":
			# Hop arcs: airborne most of the stride, squash on
			# landing, still and crouched at rest.
			var hop := absf(sin(time * 5.2 + phase))
			pose["lift"] = m * 0.34 * hop
			pose["squash"] = 1.0 - 0.10 * m * (1.0 - hop) \
				+ 0.08 * m * hop
			pose["lean"] = m * 0.18 * sin(time * 5.2 + phase)
			pose["swing"] = m * 0.35 * sin(time * 5.2 + phase)
		"burrow":
			# Low and heavy: sinks between steps, waddles, never
			# leaves the ground it digs through.
			pose["lift"] = m * (-0.05 + 0.03 * absf(sin(time * 4.4 + phase)))
			pose["sway"] = m * 0.10 * sin(time * 4.4 + phase)
			pose["squash"] = 1.0 - 0.05 * m
			pose["swing"] = m * 0.22 * sin(time * 4.4 + phase)
		"rootstride":
			# Slow deliberate steps, body swaying over planted
			# roots, a lean into each stride.
			pose["lift"] = m * 0.05 * absf(sin(time * 3.2 + phase))
			pose["sway"] = m * 0.14 * sin(time * 3.2 + phase)
			pose["lean"] = m * 0.08 * sin(time * 3.2 + phase + 1.0)
			pose["swing"] = m * 0.28 * sin(time * 3.2 + phase)
		"pounce":
			# Crouch, spring, land: a long low gather, then a
			# fast arc. Squash leads, lift follows.
			var cycle := fposmod(time * 2.6 + phase, TAU) / TAU
			if cycle < 0.45:
				pose["squash"] = 1.0 - m * 0.16 * sin(cycle / 0.45 * PI)
				pose["lean"] = m * 0.14 * sin(cycle / 0.45 * PI)
			else:
				var arc := sin((cycle - 0.45) / 0.55 * PI)
				pose["lift"] = m * 0.30 * arc
				pose["squash"] = 1.0 + m * 0.10 * arc
				pose["lean"] = -m * 0.20 * arc
			pose["swing"] = m * 0.30 * sin(time * 5.2 + phase)
		"slither":
			# No bob at all: the whole body weaves side to side,
			# a slow sway even at rest, wider when travelling.
			pose["sway"] = (0.06 + 0.30 * m) * sin(time * (1.8 + 2.6 * m) + phase)
			pose["squash"] = 1.0 + 0.04 * sin(time * (1.8 + 2.6 * m) + phase + 1.2)
		_:
			pose["lift"] = m * 0.07 * absf(sin(time * 9.0 + phase))
			pose["lean"] = m * 0.06 * sin(time * 9.0 + phase)
			pose["flap"] = (0.10 + 0.35 * m) * sin(time * 7.5 + phase)
			pose["swing"] = m * 0.30 * sin(time * 9.0 + phase)
	return pose


## How open the eyes are, 0.08 shut to 1.0 wide. Pure math,
## pinned by the suite. Idle blinks on its own clock: the
## period and offset both come from the creature's phase, so
## a squad never blinks in lockstep and no two creatures
## share a rhythm. The lid is shut only a blink's width of
## each cycle. KO eyes stay shut (down, not dead: sleeping),
## stun flutters half-lidded, capture stares wide, victory
## squints happy. Unknown modes blink like idle.
static func eye_open(time: float, phase: float,
		mode: String) -> float:
	match mode:
		"ko":
			return 0.08
		"capture":
			return 1.0
		"stun":
			return 0.48 + 0.18 * sin(time * 9.0 + phase)
		"victory":
			return 0.55 + 0.10 * sin(time * 6.0 + phase)
	var period := 2.8 + 2.2 * fposmod(phase * 0.618, 1.0)
	var local := fposmod(time + phase * 1.7, period)
	var blink := 0.24
	if local < period - blink:
		return 1.0
	var k := (local - (period - blink)) / blink
	return 1.0 - 0.92 * pow(sin(k * PI), 1.5)


## How a worker body works its chore on the farm. Pure math,
## pinned by the suite. offset is added to the chore spot,
## lean tips the body into the work (rotation.z, negative
## dips the head toward local +x, as travelling lean does),
## turn offsets the scene's base facing (rotation.y). Every job reads differently at a glance:
## digging dips, pouring holds a lean, milling pushes a
## circle, cooking stirs a small one, hauling paces a line
## and turns at the ends, guarding scans slow and still.
## Unknown jobs idle in place: no invented work.
static func chore_pose(job: String, time: float,
		phase: float) -> Dictionary:
	var pose := {"offset": Vector3.ZERO, "lean": 0.0,
		"turn": 0.0}
	var t := time + phase
	match job:
		"farm":
			# Dig, lift, dig: a deep dip with a short shove.
			var dig := pow(maxf(sin(t * 2.4), 0.0), 1.5)
			pose["lean"] = -0.38 * dig
			pose["offset"] = Vector3(0.10 * dig,
				-0.06 * dig, 0.0)
		"water_brew":
			# Pouring: lean held, swaying slow side to side
			# as the water walks the row.
			pose["lean"] = -0.26 - 0.05 * sin(t * 1.1)
			pose["turn"] = 0.30 * sin(t * 0.55)
			pose["offset"] = Vector3(0.0, 0.0,
				0.16 * sin(t * 0.55))
		"mill":
			# Pushing the wheel round: the body walks a
			# small circle, leaning into the push.
			pose["offset"] = Vector3(0.22 * sin(t * 1.6),
				0.03 * absf(sin(t * 3.2)),
				0.22 * cos(t * 1.6))
			pose["lean"] = -0.20
			pose["turn"] = fposmod(t * 1.6 + PI * 0.25, TAU)
		"cook":
			# Stirring the pot: a tight circle, head-down
			# lean, never leaving the stove.
			pose["offset"] = Vector3(0.07 * sin(t * 2.8),
				0.0, 0.07 * cos(t * 2.8))
			pose["lean"] = -0.30 - 0.04 * sin(t * 2.8)
			pose["turn"] = 0.18 * sin(t * 1.4)
		"haul_mine":
			# Pacing the haul line, turning at each end.
			# The turn eases through the ends of the line
			# instead of snapping.
			var pace := sin(t * 0.9)
			pose["offset"] = Vector3(0.55 * pace,
				0.05 * absf(sin(t * 4.5)), 0.0)
			pose["lean"] = -0.12
			pose["turn"] = PI * 0.25 - PI * 0.5 \
				* (1.0 - tanh(3.0 * cos(t * 0.9)) / tanh(3.0))
		"guard_hunt":
			# On watch: planted, scanning slow, a small
			# alert rise now and then. Stillness is the tell.
			pose["turn"] = 0.65 * sin(t * 0.45)
			pose["offset"] = Vector3(0.0,
				0.05 * pow(maxf(sin(t * 0.9), 0.0), 6.0),
				0.0)
	return pose


func play_capture_struggle() -> void:
	_capture_t = 0.0


func play_victory_hop(delay: float = 0.0) -> void:
	_victory_t = -delay


func play_attack(style: String = "") -> void:
	_attack_style = style
	_attack_t = 0.38


func play_hit() -> void:
	_hit_t = 0.32
	_flash(0.18)


func _flash(dur: float) -> void:
	var meshes: Array = []
	_collect_meshes(self, meshes)
	for mesh in meshes:
		var mat := mesh.material_override as StandardMaterial3D
		if mat == null:
			continue
		var original := mat.albedo_color
		mat.albedo_color = original.lightened(0.75)
		var tween := create_tween()
		tween.tween_interval(dur)
		tween.tween_callback(func() -> void:
			if is_instance_valid(mat):
				mat.albedo_color = original)


func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_meshes(child, out)


func _socket(socket_name: String) -> Node3D:
	return get_node_or_null("Rig/" + socket_name) as Node3D


func _process(delta: float) -> void:
	_time += delta
	_state_t += delta
	_capture_t += delta
	_victory_t += delta
	if delta > 0.0:
		_speed = lerpf(_speed, global_position.distance_to(_prev_pos) / delta, delta * 8.0)
	_prev_pos = global_position
	var rig := get_node_or_null("Rig") as Node3D
	if rig == null:
		return
	var t := _time * 2.2 + _phase
	# Eyes blink, flutter, shut, stare, or squint by mode.
	# Applied before the KO early return so a downed body
	# sleeps with its eyes shut instead of staring.
	var eye_mode := state
	if _capture_t < CAPTURE_TIME + 0.3:
		eye_mode = "capture"
	elif _victory_t >= 0.0 and _victory_t < VICTORY_TIME:
		eye_mode = "victory"
	var open_amount := eye_open(_time, _phase, eye_mode)
	var head_socket := _socket("Head")
	if head_socket:
		for eye_name in ["EyeL", "EyeR"]:
			var eye := head_socket.get_node_or_null(eye_name) as Node3D
			if eye:
				eye.scale.y = open_amount
	# Status tells live on the root, outside the rig, so a KO
	# fall never buries the stars. Each moves like its status.
	var stars := get_node_or_null("StunTell") as Node3D
	if stars and stars.visible:
		stars.rotation.y = _time * 3.2 + _phase
		stars.position.y = 1.35 + 0.06 * sin(_time * 5.0 + _phase)
	var mark := get_node_or_null("MarkTell") as Node3D
	if mark and mark.visible:
		mark.rotation.y = -_time * 1.6
		mark.position.y = 1.45 + 0.05 * sin(_time * 3.0 + _phase)
	var burn := get_node_or_null("BurnTell") as Node3D
	if burn and burn.visible:
		burn.scale = Vector3.ONE * (1.0 + 0.16 * sin(_time * 11.0 + _phase))
	var poison := get_node_or_null("PoisonTell") as Node3D
	if poison and poison.visible:
		poison.position.y = 0.08 * sin(_time * 2.4 + _phase)
	# Heat pips orbit the shoulders, faster as the stack grows
	# hotter in feel; the shield dome breathes around the size
	# apply_state_tells set from the real pool.
	var heat := get_node_or_null("HeatTell") as Node3D
	if heat and heat.visible:
		heat.rotation.y = _time * 2.6 + _phase
		heat.position.y = 0.05 * sin(_time * 6.0 + _phase)
	var shield_dome := get_node_or_null("ShieldTell") as Node3D
	if shield_dome and shield_dome.visible:
		var base := float(shield_dome.get_meta("base_scale", 1.0))
		shield_dome.scale = Vector3.ONE * base \
			* (1.0 + 0.03 * sin(_time * 2.0 + _phase))
	# Hide tells move like their passive: char flickers fast,
	# sap motes rise and settle, plating glints in a slow
	# breath, scent wisps reach and pull back, the slipstream
	# afterimage trails and sways, ooze drips sink and recover.
	var char_tell := get_node_or_null("CharTell") as Node3D
	if char_tell and char_tell.visible:
		char_tell.scale = Vector3.ONE \
			* (1.0 + 0.22 * sin(_time * 13.0 + _phase))
	var sap_tell := get_node_or_null("SapTell") as Node3D
	if sap_tell and sap_tell.visible:
		sap_tell.position.y = 0.10 * (0.5 + 0.5 * sin(_time * 1.8 + _phase))
		sap_tell.scale = Vector3.ONE \
			* (1.0 + 0.15 * sin(_time * 3.6 + _phase))
	var plating_tell := get_node_or_null("PlatingTell") as Node3D
	if plating_tell and plating_tell.visible:
		plating_tell.scale = Vector3.ONE \
			* (1.0 + 0.04 * sin(_time * 2.0 + _phase))
	var scent_tell := get_node_or_null("BloodScentTell") as Node3D
	if scent_tell and scent_tell.visible:
		scent_tell.position.x = 0.10 * sin(_time * 2.8 + _phase)
		scent_tell.position.y = 0.05 * sin(_time * 4.2 + _phase)
	var slip_tell := get_node_or_null("SlipstreamTell") as Node3D
	if slip_tell and slip_tell.visible:
		slip_tell.position.x = -0.08 * (0.5 + 0.5 * sin(_time * 5.0 + _phase))
		slip_tell.position.y = 0.04 * sin(_time * 6.0 + _phase)
	var ooze_tell := get_node_or_null("OozeTell") as Node3D
	if ooze_tell and ooze_tell.visible:
		ooze_tell.position.y = -0.08 * (0.5 + 0.5 * sin(_time * 1.4 + _phase))
		ooze_tell.scale = Vector3(1.0,
			1.0 + 0.25 * sin(_time * 1.4 + _phase), 1.0)
	# Trait tells that hang in the air drift gently; the ones
	# worn on the body (belly plates, stride bands) stay put.
	var voice_tell := get_node_or_null("FarVoiceTell") as Node3D
	if voice_tell and voice_tell.visible:
		voice_tell.position.x = 0.06 * sin(_time * 3.0 + _phase)
		voice_tell.scale = Vector3.ONE \
			* (1.0 + 0.08 * sin(_time * 3.0 + _phase))
	var thumb_tell := get_node_or_null("GreenThumbTell") as Node3D
	if thumb_tell and thumb_tell.visible:
		thumb_tell.rotation.z = 0.10 * sin(_time * 1.6 + _phase)
	var tireless_tell := get_node_or_null("TirelessTell") as Node3D
	if tireless_tell and tireless_tell.visible:
		tireless_tell.position.y = 0.05 * sin(_time * 1.2 + _phase)
	var quick_tell := get_node_or_null("QuickbloodTell") as Node3D
	if quick_tell and quick_tell.visible:
		quick_tell.scale = Vector3(
			1.0 + 0.10 * sin(_time * 7.0 + _phase), 1.0, 1.0)
	var pose := transition_pose(_from_state, state, _state_t)
	if state == "ko":
		# Down, not dead: the fall arc, then slow shallow
		# breathing on the ground, head and tail limp.
		rig.rotation.z = float(pose["roll"])
		rig.position.y = 0.05 + float(pose["lift"])
		var slow := sin(_time * 1.1 + _phase)
		rig.scale = base_scale * Vector3(1.0, float(pose["squash"]) * (1.0 + 0.015 * slow), 1.0)
		var ko_head := _socket("Head")
		if ko_head:
			ko_head.rotation.z = lerpf(ko_head.rotation.z, -0.45, delta * 5.0)
			ko_head.rotation.y = lerpf(ko_head.rotation.y, 0.0, delta * 5.0)
		var ko_tail := _socket("Tail")
		if ko_tail:
			ko_tail.rotation.y = lerpf(ko_tail.rotation.y, 0.0, delta * 4.0)
			ko_tail.rotation.z = lerpf(ko_tail.rotation.z, -0.2, delta * 4.0)
		return
	rig.rotation.z = float(pose["roll"])
	# Breathing bob and squash: alive, never still. Upright
	# scales it, so a body still getting up does not idle yet.
	var breathe := sin(t) * float(pose["upright"])
	var moving := moving_amount(_speed, gait_floor)
	# The limbs part owns the gait; breathing rides under it.
	var gait := locomotion_pose(limbs_part, moving, _time, _phase)
	rig.position.y = 0.03 + 0.035 * breathe + float(gait["lift"]) + float(pose["lift"])
	rig.rotation.z += float(gait["lean"])
	rig.scale = base_scale * Vector3(1.0 - 0.02 * breathe,
		(1.0 + 0.03 * breathe) * float(pose["squash"]) * float(gait["squash"]),
		1.0 - 0.02 * breathe)
	var head := _socket("Head")
	if head:
		head.rotation.z = 0.07 * sin(t * 1.4)
		head.rotation.y = 0.10 * sin(t * 0.6)
	var tail := _socket("Tail")
	if tail:
		tail.rotation.y = (0.28 + 0.30 * moving) * sin(t * 2.6 + moving * _time * 4.0)
		tail.rotation.z = 0.08 * sin(t * 2.6 + 1.2)
	var limbs := _socket("Limbs")
	if limbs:
		limbs.rotation.x = float(gait["flap"])
		limbs.rotation.z = 0.03 * sin(t) + float(gait["swing"])
	var hide := _socket("Hide")
	if hide:
		hide.scale = Vector3.ONE * (1.0 + 0.02 * sin(t + 0.5))
	if state == "stun":
		# The entry lurch hands over to the standing wobble.
		var wobble := clampf(_state_t / 0.5, 0.0, 1.0)
		rig.rotation.z = float(pose["roll"]) * (1.0 - wobble) \
			+ 0.16 * sin(_time * 7.0 + _phase) * wobble
		if head:
			head.rotation.z = -0.35 + 0.12 * sin(_time * 5.0)
	rig.rotation.y = float(pose["shake"]) + float(gait["sway"])
	if _attack_t > 0.0:
		_attack_t -= delta
		var k := sin(clampf(_attack_t / 0.38, 0.0, 1.0) * PI)
		match _attack_style:
			"ram": # full charge, head down
				rig.position.x = 0.55 * k
				rig.rotation.z -= 0.35 * k
			"ember_lob", "bile_spit": # ranged lob, hop and recoil
				rig.position.x = -0.12 * k
				rig.position.y += 0.30 * k
				rig.rotation.z += 0.25 * k
			"vine_lash": # stretch long
				rig.scale.x *= 1.0 + 0.35 * k
				rig.position.x = 0.20 * k
			"rend": # slash twist
				rig.position.x = 0.40 * k
				rig.rotation.y += 0.7 * k
			"arc_beak": # double peck
				rig.position.x = 0.30 * absf(sin(clampf(_attack_t / 0.38, 0.0, 1.0) * PI * 2.0))
				rig.rotation.z -= 0.30 * k
			"smoke_veil": # crouch down into the smoke
				rig.position.y -= 0.16 * k
				rig.scale.y *= 1.0 - 0.18 * k
			"pollen_puff": # rear up and shake the pollen loose
				rig.position.y += 0.14 * k
				rig.rotation.z += 0.18 * k + 0.06 * sin(_time * 30.0) * k
			"upheave": # slam down, the ground answers
				rig.position.y += 0.28 * k - 0.20 * k * k
				rig.rotation.z -= 0.30 * k
			"mark": # lean in and point the target out
				rig.position.x = 0.22 * k
				rig.rotation.z -= 0.12 * k
				if tail:
					tail.rotation.y += 0.6 * k
			"tailwind": # lean into the gust, tail streaming
				rig.position.x = 0.30 * k
				rig.rotation.z -= 0.28 * k
				if tail:
					tail.rotation.z += 0.5 * k
			"siphon": # lean back and pull the life in
				rig.position.x = -0.26 * k
				rig.rotation.z += 0.30 * k
			_: # net: rear up
				rig.position.x = 0.34 * k
				rig.rotation.z -= 0.22 * k
	else:
		rig.position.x = lerpf(rig.position.x, 0.0, delta * 10.0)
	if _hit_t > 0.0:
		_hit_t -= delta
		var k := _hit_t / 0.32
		rig.position.x -= 0.16 * k
		rig.rotation.y = 0.25 * sin(_time * 40.0) * k
	else:
		# Shaking a stun off lives here when nothing hit it.
		rig.rotation.y = float(pose["shake"]) + float(gait["sway"])
	if _capture_t < CAPTURE_TIME + 0.3:
		# The net wins slowly: thrash overrides the stun wobble,
		# head and tail fight hardest, then everything settles.
		var cap := capture_pose(_capture_t)
		rig.rotation.z = float(cap["roll"])
		rig.rotation.y = float(cap["shake"])
		rig.position.y = 0.03 + float(cap["lift"])
		rig.scale.y = base_scale.y * float(cap["squash"])
		if head:
			head.rotation.y = 0.6 * float(cap["shake"])
		if tail:
			tail.rotation.y = 1.2 * float(cap["shake"])
	elif _victory_t >= 0.0 and _victory_t < VICTORY_TIME:
		var win := victory_pose(_victory_t)
		rig.position.y += float(win["lift"])
		rig.rotation.z += float(win["roll"])
		rig.scale.y *= float(win["squash"])
		if tail:
			tail.rotation.y += 0.5 * sin(_victory_t * 14.0)
