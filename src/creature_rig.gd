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
## Identity the composer hands over in configure(): who this
## body is, so idle and gait can read as its bloodline and
## parts instead of one generic rhythm for the whole roster.
var dominant := ""
var second := ""
var parts := {}
var trait_id := ""
var tier := 1
var job := ""
var _sockets := {}
var _joints := {}
var _joints_cached := false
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
var _prev_pos = null
var _speed := 0.0
var _attack_style := ""
var _tail_t := 0.0
var _tail_style := ""
var _tail_target := Vector3.ZERO
var _tell_base := {}
var _capture_t := 99.0
var _reveal_t := 99.0
var _victory_t := 99.0
var _hit_crit := false
var _crack_t := 99.0
var _hold_t := 99.0
var _poise_frac := 0.0
var _sig_t := 99.0
var _sig_name := ""
var _ally_t := 99.0
var _ally_kind := ""
var _ally_yaw := 0.0
## Distance-driven gait clock, radians. One full turn is one
## stride, hop, wing beat, or slither wave for this limbs
## part, so feet plant where the ground says, at any speed.
var _gait_phase := 0.0
## Farm chore this body is working, set by the homestead
## scene. Empty in battle: chore channels only ever ride
## on a body the farm placed at a chore spot.
var _chore_job := ""
var _chore_phase := 0.0

## Seconds from net throw to the prey settling in it, and the
## victory hop's full arc. The scene hides a captured body only
## after CAPTURE_TIME, so the net never lands on an empty hex.
const CAPTURE_TIME := 1.70
const HEAD_TIME := 0.38
const VICTORY_TIME := 1.25
const HIT_TIME := 0.42
const CRACK_TIME := 0.55
const HOLD_TIME := 0.70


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
		elapsed: float, reduce: bool = false) -> Dictionary:
	var pose := {"roll": 0.0, "lift": 0.0, "squash": 1.0,
		"shake": 0.0, "upright": 1.0}
	var total := transition_time(from_state, to_state)
	# Reduce motion: the state still changes on the body
	# (down is down, up is up), the stagger, settle
	# bounce, overshoot, and shake-off wiggle go.
	if reduce:
		var rt := clampf(elapsed / total, 0.0, 1.0) \
			if total > 0.0 else 1.0
		if to_state == "ko":
			pose["roll"] = (PI / 2.2) * pow(rt, 1.7)
			pose["upright"] = 1.0 - rt
		elif from_state == "ko":
			pose["roll"] = (PI / 2.2) * pow(1.0 - rt, 1.5)
			pose["upright"] = rt
		return pose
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


## Standing stun: the entry lurch hands over to a sway
## and a nodding drooped head. Reduce motion settles
## both like the stars and net window already do; the
## droop itself stays, so stunned still reads on the
## body. Junk rests drooped and still.
static func stun_wobble_pose(time: float, phase: float,
		state_t: float, entry_roll: float,
		reduce: bool = false) -> Dictionary:
	if reduce or not is_finite(time) \
			or not is_finite(phase) \
			or not is_finite(state_t) \
			or not is_finite(entry_roll):
		return {"roll": 0.0, "head_pitch": -0.35}
	var wobble := clampf(state_t / 0.5, 0.0, 1.0)
	return {"roll": entry_roll * (1.0 - wobble)
			+ 0.16 * sin(time * 7.0 + phase) * wobble,
		"head_pitch": -0.35 + 0.12 * sin(time * 5.0)}


## The prey fights the net: quiet while it flies (0.55s, the
## scene's arc), then three thrashes that lose strength, then a
## settled crouch. Pure math, pinned by the suite.
static func capture_pose(elapsed: float,
		reduce: bool = false) -> Dictionary:
	var pose := {"roll": 0.0, "lift": 0.0, "squash": 1.0, "shake": 0.0}
	# Reduce motion: no thrash. The prey settles into
	# the same crouch the struggle ends in, so the
	# capture still reads on the body.
	if reduce:
		if elapsed >= 0.55:
			pose["squash"] = lerpf(1.0, 0.86,
				clampf((elapsed - 0.55) / 0.30, 0.0, 1.0))
		return pose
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
## hops in lockstep. Reduce motion stands the winners still;
## the victory panel and tones still read. Pure, pinned.
static func victory_pose(elapsed: float,
		reduce: bool = false) -> Dictionary:
	var pose := {"roll": 0.0, "lift": 0.0, "squash": 1.0, "shake": 0.0}
	if reduce or elapsed < 0.0 or elapsed >= VICTORY_TIME:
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


## Hit reaction per bloodline. Pure math, pinned. One hit,
## six answers: Kiln flares back and up, Briar sways through
## it, Shell barely rocks and settles heavy, Fang snaps
## sideways, Gale lifts and flutters, Mire wobbles low.
## Every peak clears the stills floor; crit scales the whole
## answer up without changing its shape. recoil is rig x,
## lift rig y, roll rotation.z, yaw rotation.y.
static func hit_reaction_pose(bloodline: String,
		elapsed: float, crit: bool = false,
		reduce: bool = false) -> Dictionary:
	var pose := {"recoil": 0.0, "lift": 0.0, "roll": 0.0,
		"yaw": 0.0, "squash": 1.0, "flash": 0.0}
	if elapsed < 0.0 or elapsed >= HIT_TIME:
		return pose
	var k := elapsed / HIT_TIME
	var e := sin(k * PI)
	var decay := 1.0 - k
	pose["flash"] = decay * decay
	# Reduce motion: the flash and the numbers still
	# read, the recoil, roll, and squash go.
	if reduce:
		return pose
	match bloodline:
		"kiln":
			pose["recoil"] = -0.30 * e
			pose["lift"] = 0.16 * e
			pose["roll"] = 0.34 * e
			pose["squash"] = 1.0 + 0.14 * e
		"briar":
			pose["recoil"] = -0.14 * e
			pose["roll"] = 0.30 * sin(k * PI * 2.0) * decay
			pose["yaw"] = 0.22 * sin(k * PI * 2.0 + 0.8) * decay
			pose["squash"] = 1.0 - 0.06 * e
		"shell":
			pose["recoil"] = -0.07 * e
			pose["lift"] = -0.05 * e
			pose["roll"] = 0.10 * e
			pose["squash"] = 1.0 - 0.16 * e
		"fang":
			pose["recoil"] = -0.20 * e
			pose["yaw"] = 0.55 * sin(k * PI * 1.5) * decay
			pose["roll"] = -0.22 * e
			pose["squash"] = 1.0 - 0.08 * e
		"gale":
			pose["recoil"] = -0.18 * e
			pose["lift"] = 0.28 * e
			pose["roll"] = 0.26 * sin(k * PI * 3.0) * decay
			pose["squash"] = 1.0 + 0.10 * e
		"mire":
			pose["recoil"] = -0.12 * e
			pose["lift"] = -0.04 * e
			pose["roll"] = 0.24 * sin(k * PI * 3.0) * decay
			pose["squash"] = 1.0 - 0.18 * e \
				+ 0.08 * sin(k * PI * 4.0) * decay
		_:
			pose["recoil"] = -0.16 * e
			pose["roll"] = 0.18 * e
			pose["squash"] = 1.0 - 0.10 * e
	if crit:
		for key in ["recoil", "lift", "roll", "yaw"]:
			pose[key] = float(pose[key]) * 1.45
		pose["squash"] = 1.0 + (float(pose["squash"]) - 1.0) * 1.45
	return pose


## Poise stress before the break. Pure, pinned: silent under
## 70 percent, then shake and squash grow with the square of
## the remaining climb, so 80 percent trembles and 98 percent
## is visibly about to crack. Junk fractions read calm.
static func poise_stress_pose(frac: float, time: float,
		phase: float, reduce: bool = false) -> Dictionary:
	var pose := {"shake": 0.0, "roll": 0.0, "squash": 1.0,
		"stress": 0.0}
	if is_nan(frac):
		return pose
	var f := clampf(frac, 0.0, 1.0)
	if f <= 0.70:
		return pose
	var stress := pow((f - 0.70) / 0.30, 2.0)
	pose["stress"] = stress
	# Reduce motion: stress still reads for callers,
	# the tremble goes.
	if reduce:
		return pose
	pose["shake"] = 0.16 * stress * sin(time * 26.0 + phase)
	pose["roll"] = 0.09 * stress * sin(time * 19.0 + phase * 2.0)
	pose["squash"] = 1.0 - 0.07 * stress \
		* (0.5 + 0.5 * sin(time * 13.0 + phase))
	return pose


## Poise crack recoil. Pure, pinned: a sharp backward snap
## that overshoots forward as it recovers, ring burst scale
## riding the same clock.
static func crack_pose(elapsed: float,
		reduce: bool = false) -> Dictionary:
	var pose := {"recoil": 0.0, "roll": 0.0, "squash": 1.0,
		"burst": 0.0}
	if elapsed < 0.0 or elapsed >= CRACK_TIME:
		return pose
	# Reduce motion: the crack ring holds at one size,
	# no recoil snap or overshoot.
	if reduce:
		pose["burst"] = 1.2
		return pose
	var k := elapsed / CRACK_TIME
	pose["recoil"] = -0.34 * sin(minf(k * 1.6, 1.0) * PI) \
		+ 0.08 * sin(k * PI * 2.0) * (1.0 - k)
	pose["roll"] = 0.38 * sin(k * PI)
	pose["squash"] = 1.0 - 0.20 * sin(k * PI)
	pose["burst"] = 0.6 + 1.5 * k
	return pose


## Holding ground is a brace, not a freeze. Pure, pinned:
## crouch, lean into the front, settle, release.
static func hold_pose(elapsed: float,
		reduce: bool = false) -> Dictionary:
	var pose := {"lift": 0.0, "lean": 0.0, "squash": 1.0,
		"ring": 0.0}
	if elapsed < 0.0 or elapsed >= HOLD_TIME:
		return pose
	# Reduce motion: chevrons hold steady, no brace dip.
	if reduce:
		pose["ring"] = 1.0
		return pose
	var k := elapsed / HOLD_TIME
	var e := sin(k * PI)
	pose["lift"] = -0.10 * e
	pose["lean"] = -0.20 * e
	pose["squash"] = 1.0 - 0.14 * e
	pose["ring"] = e
	return pose


## Trait beat: rare reads rare on a slow clock. Pure,
## pinned. Each trait flares its tell once per cycle at its
## own phase; between beats the tell rests at scale 1.
## tell_scale, tell_lift and tell_spin drive the tell node;
## squash and lean let the body join its own tell.
static func trait_beat_pose(trait_name: String, time: float,
		phase: float, reduce: bool = false) -> Dictionary:
	var pose := {"tell_scale": 1.0, "tell_lift": 0.0,
		"tell_spin": 0.0, "squash": 1.0, "lean": 0.0,
		"beat": 0.0}
	# Reduce motion: the tell rests visible, no flare.
	if trait_name == "" or reduce or not is_finite(time):
		return pose
	var cycle := fposmod(time * 0.31 + phase * 0.37, 1.0)
	if cycle > 0.22:
		return pose
	var e := sin(cycle / 0.22 * PI)
	pose["beat"] = e
	match trait_name:
		"quickblood":
			pose["tell_scale"] = 1.0 + 0.55 * e
			pose["lean"] = -0.14 * e
		"stonebelly":
			pose["tell_scale"] = 1.0 + 0.22 * e
			pose["squash"] = 1.0 - 0.12 * e
		"longstride":
			pose["tell_scale"] = 1.0 + 0.45 * e
			pose["tell_lift"] = 0.08 * e
		"far_voice":
			pose["tell_scale"] = 1.0 + 0.70 * e
			pose["tell_lift"] = 0.06 * e
		"green_thumb":
			pose["tell_scale"] = 1.0 + 0.40 * e
			pose["tell_spin"] = 0.35 * sin(cycle / 0.22 * PI * 2.0)
		"tireless":
			pose["tell_scale"] = 1.0 + 0.25 * e
			pose["tell_lift"] = 0.10 * e
			pose["squash"] = 1.0 + 0.04 * e
		_:
			pose["beat"] = 0.0
	return pose


## Status tell motion while the status persists. Pure,
## pinned: every status moves like itself, shape and motion
## together, never color alone. scale, lift, spin and sway
## drive the tell node from its rest transform.
static func status_tell_pose(status: String, time: float,
		phase: float, stacks: int = 1,
		reduce: bool = false) -> Dictionary:
	var pose := {"scale": 1.0, "lift": 0.0, "spin": 0.0,
		"sway": 0.0}
	# Reduce motion: the tell rests visible at its rest
	# transform; the status still reads, the motion goes.
	if reduce or not is_finite(time):
		return pose
	var t := time + phase
	match status:
		"burn":
			pose["scale"] = 1.0 + 0.20 * sin(t * 11.0)
			pose["spin"] = 0.6 * sin(t * 3.0)
			pose["lift"] = 0.05 * sin(t * 7.0)
		"poison":
			var rate := 2.4 + 1.1 * float(clampi(stacks, 1, 3))
			pose["lift"] = 0.10 * sin(t * rate)
			pose["scale"] = 1.0 + 0.12 * sin(t * rate * 1.7)
		"bleed":
			var drip := fposmod(t * 0.55, 1.0)
			pose["lift"] = -0.16 * drip
			pose["scale"] = 1.0 - 0.25 * drip
		"root":
			pose["scale"] = 1.0 + 0.10 * sin(t * 2.2)
			pose["sway"] = 0.08 * sin(t * 2.2 + 1.0)
		"mark":
			pose["spin"] = -t * 1.6
			pose["lift"] = 0.07 * sin(t * 3.0)
			pose["scale"] = 1.0 + 0.12 * sin(t * 4.0)
		"smoke_veil":
			pose["spin"] = t * 0.45
			pose["scale"] = 1.0 + 0.06 * sin(t * 1.6)
			pose["lift"] = 0.04 * sin(t * 1.1)
		"slow":
			pose["spin"] = t * 0.7
			pose["lift"] = -0.05 * (0.5 + 0.5 * sin(t * 1.4))
			pose["scale"] = 1.0 + 0.05 * sin(t * 1.4)
		"hold":
			pose["scale"] = 1.0 + 0.08 * sin(t * 2.6)
			pose["lift"] = 0.03 * sin(t * 2.6)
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


## Ground covered by one full gait cycle, world units. A hop
## is one hex pitch; wings beat once per long glide; slither
## sends one wave per body length. Pure, pinned.
static func stride_length(limbs: String) -> float:
	match limbs:
		"blast_hop":
			return 0.97
		"rootstride":
			return 0.85
		"burrow":
			return 0.60
		"pounce":
			return 1.10
		"wings":
			return 1.40
		"slither":
			return 0.90
		_:
			return 0.70


## Timed-move cruise speed per limbs part, world units a
## second. Heavy limbs lumber, wings and pounce rush. The
## battle step clock never waits on these numbers.
static func move_speed(limbs: String) -> float:
	match limbs:
		"blast_hop":
			return 3.2
		"rootstride":
			return 2.2
		"burrow":
			return 2.0
		"pounce":
			return 3.6
		"wings":
			return 3.8
		"slither":
			return 2.4
		_:
			return 2.8


## Seconds a timed move of this distance takes: distance over
## cruise speed, floored so a shuffle still reads, capped
## under the 0.9 second battle step so presentation never
## gates the next order. Zero distance takes zero time.
static func move_duration(limbs: String, distance: float) -> float:
	if distance <= 0.001:
		return 0.0
	return clampf(distance / move_speed(limbs), 0.28, 0.85)


## Ease for a timed move: gentle launch, honest middle,
## soft arrival. Endpoints exact, midpoint exact.
static func move_ease(t: float) -> float:
	var k := clampf(t, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Gait cycles a second at a real travel speed. This is the
## sync law: cadence is speed over stride, never wall time.
static func cadence_hz(limbs: String, speed: float) -> float:
	return maxf(speed, 0.0) / stride_length(limbs)


## Blast Hop timing inside one hop cycle, 0..1: crouch and
## compress, launch stretch, airborne arc, landing squash,
## recover. Squash leads lift at both ends, pinned.
static func hop_pose(cycle: float) -> Dictionary:
	var k := fposmod(cycle, 1.0)
	var lift := 0.0
	var squash := 1.0
	if k < 0.18:
		var c := sin(k / 0.18 * PI * 0.5)
		squash = 1.0 - 0.16 * c
	elif k < 0.82:
		var a := (k - 0.18) / 0.64
		lift = 0.36 * sin(a * PI)
		squash = 1.0 + 0.13 * sin(a * PI) \
			+ 0.05 * sin(a * PI * 2.0)
	else:
		var c := sin((k - 0.82) / 0.18 * PI)
		squash = 1.0 - 0.18 * c
	return {"lift": lift, "squash": squash,
		"airborne": lift > 0.02}


## Departure and landing ground marks per bloodline, terrain
## agnostic: the mark says who left or landed, never what
## the tile is. Landing reads bigger and heavier than
## departure; wings kick dust wide and pale, slither leaves
## a wet sheen, burrow throws dirt. Pure, pinned.
static func splat_style(bloodline: String, landing: bool,
		limbs: String = "") -> Dictionary:
	var color := Color(0.85, 0.78, 0.65)
	match bloodline:
		"kiln":
			color = Color(1.0, 0.45, 0.12)
		"briar":
			color = Color(0.35, 0.80, 0.30)
		"shell":
			color = Color(0.78, 0.66, 0.45)
		"fang":
			color = Color(0.70, 0.40, 0.95)
		"gale":
			color = Color(0.75, 0.92, 1.0)
		"mire":
			color = Color(0.25, 0.85, 0.55)
	var radius := 0.40 if landing else 0.30
	var count := 10 if landing else 7
	if limbs == "wings":
		radius *= 1.25
		count += 3
	elif limbs == "burrow":
		radius *= 1.15
		count += 4
	elif limbs == "slither":
		radius *= 0.9
		count = maxi(count - 3, 3)
	return {"color": color, "radius": radius, "count": count}


## Identity plumbing from the composer. Junk reads as a
## generic creature, never a crash: unknown bloodlines get
## the generic idle, missing parts the generic gait.
func configure(identity: Dictionary) -> void:
	dominant = String(identity.get("dominant", ""))
	second = String(identity.get("second", ""))
	var given_parts = identity.get("parts", {})
	parts = given_parts.duplicate() if given_parts is Dictionary else {}
	limbs_part = String(parts.get("limbs", limbs_part))
	trait_id = String(identity.get("trait", ""))
	tier = maxi(int(identity.get("tier", 1)), 1)
	job = String(identity.get("job", ""))


## Per-bloodline idle signature. Pure math, pinned by the
## suite. Amplitudes clear the stills floor: head or body
## rotation peaks past 0.15 rad, lift past 0.06, so six
## idling starters name themselves from a burst still with
## color ignored. Kiln pulses like a coal, Briar sways like
## a tree, Shell settles slow and heavy, Fang scans in
## snaps, Gale shuffles its wings, Mire weaves and bobs.
static func idle_pose(bloodline: String, time: float,
		phase: float, trait_name: String = "") -> Dictionary:
	var pose := {"lift": 0.0, "lean": 0.0, "sway": 0.0,
		"squash": 1.0, "head_yaw": 0.0, "head_pitch": 0.0,
		"tail_amp": 0.0, "flap": 0.0}
	var t := time + phase
	match bloodline:
		"kiln":
			var pulse := pow(maxf(sin(t * 2.6), 0.0), 3.0)
			pose["lift"] = 0.075 * pulse
			pose["squash"] = 1.0 + 0.06 * pulse
			pose["head_pitch"] = -0.20 * pulse
			pose["tail_amp"] = 0.20 * pulse
		"briar":
			pose["lean"] = 0.17 * sin(t * 0.9)
			pose["sway"] = 0.13 * sin(t * 0.9 + 0.6)
			pose["head_yaw"] = 0.20 * sin(t * 0.9 - 0.8)
			pose["lift"] = 0.03 * sin(t * 1.8)
			pose["tail_amp"] = 0.25
		"shell":
			var settle := 0.5 + 0.5 * sin(t * 0.7)
			pose["lift"] = -0.045 * settle
			pose["squash"] = 1.0 - 0.055 * settle
			pose["head_pitch"] = 0.18 * settle
			pose["lean"] = 0.05 * sin(t * 0.7)
		"fang":
			pose["head_yaw"] = 0.55 * tanh(2.4 * sin(t * 1.25))
			pose["lean"] = -0.09 - 0.05 * sin(t * 2.5)
			pose["lift"] = -0.03 + 0.025 * sin(t * 5.0)
			pose["tail_amp"] = 0.45
		"gale":
			var shuffle := pow(maxf(sin(t * 1.7), 0.0), 2.0)
			pose["flap"] = 0.42 * shuffle
			pose["lift"] = 0.07 * shuffle
			pose["head_yaw"] = 0.22 * sin(t * 2.1)
			pose["lean"] = -0.08 * shuffle
		"mire":
			pose["sway"] = 0.21 * sin(t * 1.4)
			pose["lift"] = 0.055 * sin(t * 2.8)
			pose["head_yaw"] = 0.26 * sin(t * 1.4 + 1.1)
			pose["squash"] = 1.0 + 0.04 * sin(t * 2.8 + 0.7)
			pose["tail_amp"] = 0.35
		_:
			pose["head_yaw"] = 0.10 * sin(t * 0.8)
			pose["lift"] = 0.02 * sin(t * 2.2)
	# Trait trims the signature, never replaces it.
	var amp := 1.0
	if trait_name == "quickblood":
		amp = 1.18
	elif trait_name == "tireless":
		amp = 0.55
	elif trait_name == "stonebelly":
		pose["squash"] = float(pose["squash"]) - 0.03
		pose["lift"] = float(pose["lift"]) - 0.02
	if amp != 1.0:
		for key in ["lift", "lean", "sway", "head_yaw",
				"head_pitch", "tail_amp", "flap"]:
			pose[key] = float(pose[key]) * amp
		pose["squash"] = 1.0 + (float(pose["squash"]) - 1.0) * amp
	return pose


## Per-limb gait: one rotation per named joint the composer
## built. Pure math, pinned by the suite. Diagonal pairs
## step together for rootstride, burrow and pounce; blast
## hop drives both hind legs as one piston pair against the
## front pair; wings beat inner first with the outer fan
## lagging and folding; slither sends a wave down the fin
## ridge head to tail. Legs rest at zero when still, wings
## and fins keep a small idle motion. Unknown limbs and
## missing joints read as no motion, never a crash.
static func limb_pose(limbs: String, moving: float,
		time: float, phase: float) -> Dictionary:
	# time is the distance-driven gait phase in radians: one
	# full turn per stride, hop, beat, or wave. Cadence comes
	# from cadence_hz against real speed in _process, so a
	# slow patrol and a battle rush plant feet honestly.
	var m := clampf(moving, 0.0, 1.0)
	var out := {}
	var t := time + phase
	match limbs:
		"wings":
			var amp := 0.14 + 0.34 * m
			var inner := amp * sin(t)
			var outer := amp * 0.45 * sin(t - 0.75)
			out["WingLInner"] = Vector3(inner, 0, 0)
			out["WingRInner"] = Vector3(-inner, 0, 0)
			out["WingLOuter"] = Vector3(outer, 0, 0)
			out["WingROuter"] = Vector3(-outer, 0, 0)
			_leg_swing(out, m, 0.18, 1.0, t)
		"slither":
			for i in range(4):
				out["Fin%d" % i] = Vector3(0,
					(0.14 + 0.30 * m) * sin(t - float(i) * 0.9), 0)
			out["SideFinL"] = Vector3((0.10 + 0.25 * m) * sin(t), 0, 0)
			out["SideFinR"] = Vector3(-(0.10 + 0.25 * m) * sin(t), 0, 0)
		"blast_hop":
			var hop := hop_pose(fposmod(t, TAU) / TAU)
			var drive := m * 0.55 * sin(t)
			if bool(hop["airborne"]):
				drive = -m * 0.40
			out["LegBL"] = Vector3(0, 0, drive)
			out["LegBR"] = Vector3(0, 0, drive)
			out["LegFL"] = Vector3(0, 0, -0.65 * drive)
			out["LegFR"] = Vector3(0, 0, -0.65 * drive)
		"rootstride":
			_leg_swing(out, m, 0.48, 1.0, t)
		"burrow":
			_leg_swing(out, m, 0.38, 1.0, t)
		"pounce":
			_leg_swing(out, m, 0.58, 1.0, t)
		_:
			_leg_swing(out, m, 0.42, 1.0, t)
	return out


static func _leg_swing(out: Dictionary, m: float,
		amp: float, freq: float, t: float) -> void:
	var a := m * amp * sin(t * freq)
	out["LegFL"] = Vector3(0, 0, a)
	out["LegBR"] = Vector3(0, 0, a)
	out["LegFR"] = Vector3(0, 0, -a)
	out["LegBL"] = Vector3(0, 0, -a)


static func locomotion_pose(limbs: String, moving: float,
		time: float, phase: float) -> Dictionary:
	# time is gait phase in radians, advanced by distance in
	# _process. Idle wings and slither still breathe on it
	# because _process feeds a slow idle rate at rest.
	var m := clampf(moving, 0.0, 1.0)
	var pose := {"lift": 0.0, "lean": 0.0, "sway": 0.0,
		"squash": 1.0, "flap": 0.0, "swing": 0.0}
	var t := time + phase
	match limbs:
		"wings":
			# Hover always, higher and leaning in when
			# travelling, one beat per stride of glide.
			pose["lift"] = 0.16 + 0.10 * m \
				+ (0.035 + 0.03 * m) * sin(t)
			pose["lean"] = -0.22 * m
			pose["flap"] = (0.35 + 0.55 * m) * sin(t)
		"blast_hop":
			# One hop per hex pitch: crouch, launch stretch,
			# airborne arc, landing squash. See hop_pose.
			var hop := hop_pose(fposmod(t, TAU) / TAU)
			pose["lift"] = m * float(hop["lift"])
			pose["squash"] = lerpf(1.0, float(hop["squash"]), m)
			pose["lean"] = m * 0.18 * sin(t)
			pose["swing"] = m * 0.35 * sin(t)
		"burrow":
			# Low and heavy: sinks between steps, waddles,
			# never leaves the ground it digs through.
			pose["lift"] = m * (-0.05 + 0.03 * absf(sin(t)))
			pose["sway"] = m * 0.10 * sin(t)
			pose["squash"] = 1.0 - 0.05 * m
			pose["swing"] = m * 0.22 * sin(t)
		"rootstride":
			# Slow deliberate steps, body swaying over planted
			# roots, a lean into each stride.
			pose["lift"] = m * 0.05 * absf(sin(t))
			pose["sway"] = m * 0.14 * sin(t)
			pose["lean"] = m * 0.08 * sin(t + 1.0)
			pose["swing"] = m * 0.28 * sin(t)
		"pounce":
			# Coil, spring, land inside one stride cycle.
			var cycle := fposmod(t, TAU) / TAU
			if cycle < 0.25:
				pose["squash"] = 1.0 - m * 0.16 * sin(cycle / 0.25 * PI)
				pose["lean"] = m * 0.14 * sin(cycle / 0.25 * PI)
			else:
				var arc := sin((cycle - 0.25) / 0.75 * PI)
				pose["lift"] = m * 0.30 * arc
				pose["squash"] = 1.0 + m * 0.10 * arc
				pose["lean"] = -m * 0.20 * arc
			pose["swing"] = m * 0.30 * sin(t)
		"slither":
			# No bob at all: the whole body weaves side to
			# side, one wave per body length travelled.
			pose["sway"] = (0.06 + 0.30 * m) * sin(t)
			pose["squash"] = 1.0 + 0.04 * sin(t + 1.2)
		_:
			pose["lift"] = m * 0.07 * absf(sin(t))
			pose["lean"] = m * 0.06 * sin(t)
			pose["flap"] = (0.10 + 0.35 * m) * sin(t)
			pose["swing"] = m * 0.30 * sin(t)
	return pose


## How open the eyes are, 0.08 shut to 1.0 wide. Pure math,
## pinned by the suite. Idle blinks on its own clock: the
## period and offset both come from the creature's phase, so
## a squad never blinks in lockstep and no two creatures
## share a rhythm. The lid is shut only a blink's width of
## each cycle. KO eyes stay shut (down, not dead: sleeping),
## stun flutters half-lidded, capture stares wide, victory
## squints happy. Unknown modes blink like idle. Reduce
## motion holds the stun flutter and victory pulse steady
## at their rest reads, like the wobble and hop already
## settle; idle blink is world life and keeps blinking.
static func eye_open(time: float, phase: float,
		mode: String, bloodline: String = "",
		trait_name: String = "",
		reduce: bool = false) -> float:
	match mode:
		"ko":
			return 0.08
		"capture":
			return 1.0
		"stun":
			if reduce or not is_finite(time):
				return 0.48
			return 0.48 + 0.18 * sin(time * 9.0 + phase)
		"victory":
			if reduce or not is_finite(time):
				return 0.55
			return 0.55 + 0.10 * sin(time * 6.0 + phase)
	var period := 2.8 + 2.2 * fposmod(phase * 0.618, 1.0)
	# Shell blinks slow and long, Fang rare and fast,
	# Tireless half-lidded calm stretches the period out.
	var blink := 0.24
	if bloodline == "shell":
		period *= 1.7
		blink = 0.42
	elif bloodline == "fang":
		period *= 1.45
		blink = 0.15
	if trait_name == "tireless":
		period *= 1.5
	var local := fposmod(time + phase * 1.7, period)
	if local < period - blink:
		return 1.0
	var k := (local - (period - blink)) / blink
	return 1.0 - 0.92 * pow(sin(k * PI), 1.5)


## Smooth 0..1 ramp across a cycle window, for phased
## chore cycles: anticipation, strike, bite, recover.
static func _phase_k(cycle: float, start: float,
		end: float) -> float:
	return smoothstep(start, end, cycle)


## How a worker body works its chore on the farm. Pure math,
## pinned by the suite. offset is added to the chore spot,
## lean tips the body into the work (rotation.z, negative
## dips the head toward local +x, as travelling lean does),
## turn offsets the scene's base facing (rotation.y).
## Socket channels ride on top in _process when the farm
## sets a chore: head_pitch, head_yaw, tail_yaw,
## tail_pitch, limb_swing, squash. bite is the strike
## moment 0..1, spray the watering pour, prop_swing drives
## the scene's hoe, spoon, or crate. Cycles are phased
## with anticipation and bite, never sine wobble (the
## hoe_tend_anim and watering_pose pattern). Field work
## rotates till, sow, harvest sub-beats. Unknown jobs
## idle in place: no invented work.
static func chore_pose(job: String, time: float,
		phase: float) -> Dictionary:
	var pose := {"offset": Vector3.ZERO, "lean": 0.0,
		"turn": 0.0, "head_pitch": 0.0, "head_yaw": 0.0,
		"tail_yaw": 0.0, "tail_pitch": 0.0,
		"limb_swing": 0.0, "squash": 1.0, "bite": 0.0,
		"spray": 0.0, "prop_swing": 0.0, "sub_beat": ""}
	var t := time + phase
	match job:
		"farm":
			# One 1.6 second cycle, three sub-beats in
			# turn: till chop, sow scatter, harvest
			# gather. The field hand does the whole
			# plot loop, each beat shaped differently.
			var cycle := fposmod(t / 1.6, 1.0)
			var beat := int(floor(t / 1.6)) % 3
			var lift := _phase_k(cycle, 0.0, 0.35) \
				* (1.0 - _phase_k(cycle, 0.35, 0.5))
			var strike := _phase_k(cycle, 0.35, 0.5) \
				* (1.0 - _phase_k(cycle, 0.65, 0.95))
			pose["bite"] = strike
			match beat:
				0:
					pose["sub_beat"] = "till"
					pose["lean"] = 0.12 * lift - 0.40 * strike
					pose["offset"] = Vector3(
						0.12 * strike, 0.05 * lift
						- 0.06 * strike, 0.0)
					pose["head_pitch"] = -0.35 * strike \
						+ 0.15 * lift
					pose["prop_swing"] = -1.1 * lift \
						+ 1.3 * strike
					pose["squash"] = 1.0 - 0.07 * strike
					pose["tail_pitch"] = 0.3 * lift
				1:
					pose["sub_beat"] = "sow"
					var scatter := sin(cycle * PI)
					pose["lean"] = -0.18 * scatter
					pose["turn"] = 0.45 * sin(cycle * TAU)
					pose["head_yaw"] = 0.5 * sin(cycle * TAU)
					pose["head_pitch"] = -0.25 * scatter
					pose["prop_swing"] = 0.8 * sin(cycle * TAU)
					pose["bite"] = scatter * 0.5
				_:
					pose["sub_beat"] = "harvest"
					var gather := _phase_k(cycle, 0.1, 0.45) \
						* (1.0 - _phase_k(cycle, 0.6, 0.9))
					pose["lean"] = -0.34 * gather \
						+ 0.08 * _phase_k(cycle, 0.6, 0.8) \
						* (1.0 - _phase_k(cycle, 0.85, 1.0))
					pose["offset"] = Vector3(0.08 * gather,
						-0.05 * gather, 0.0)
					pose["head_pitch"] = -0.4 * gather
					pose["prop_swing"] = 0.9 * gather
					pose["squash"] = 1.0 - 0.05 * gather
					pose["tail_yaw"] = 0.4 * sin(cycle * TAU)
		"water_brew":
			# Pouring: lean held, swaying slow side to side
			# as the water walks the row. Spray breathes
			# with the sweep, strongest mid-pass.
			var sweep := sin(t * 0.55)
			pose["lean"] = -0.26 - 0.05 * sin(t * 1.1)
			pose["turn"] = 0.30 * sweep
			pose["offset"] = Vector3(0.0, 0.0, 0.16 * sweep)
			pose["head_pitch"] = -0.30
			pose["head_yaw"] = 0.35 * sweep
			pose["spray"] = 0.55 + 0.45 * cos(t * 0.55)
			pose["prop_swing"] = 0.35 * sweep
			pose["tail_yaw"] = 0.3 * sin(t * 1.4)
		"mill":
			# Pushing the wheel round: the body walks a
			# small circle, leaning into the push, steps
			# landing with the circle.
			pose["offset"] = Vector3(0.22 * sin(t * 1.6),
				0.03 * absf(sin(t * 3.2)),
				0.22 * cos(t * 1.6))
			pose["lean"] = -0.20
			pose["turn"] = fposmod(t * 1.6 + PI * 0.25, TAU)
			pose["head_pitch"] = -0.22
			pose["limb_swing"] = 0.45 * sin(t * 3.2)
			pose["squash"] = 1.0 - 0.03 * absf(sin(t * 3.2))
		"cook":
			# Stirring the pot: a tight circle, head-down
			# lean, spoon circling, never leaving the stove.
			pose["offset"] = Vector3(0.07 * sin(t * 2.8),
				0.0, 0.07 * cos(t * 2.8))
			pose["lean"] = -0.30 - 0.04 * sin(t * 2.8)
			pose["turn"] = 0.18 * sin(t * 1.4)
			pose["head_pitch"] = -0.38 - 0.06 * sin(t * 2.8)
			pose["prop_swing"] = sin(t * 2.8)
			pose["tail_yaw"] = 0.25 * sin(t * 2.8)
		"haul_mine":
			# Pacing the haul line under a crate, turning
			# at each end. The turn eases through the ends
			# of the line instead of snapping.
			var pace := sin(t * 0.9)
			pose["offset"] = Vector3(0.55 * pace,
				0.05 * absf(sin(t * 4.5)), 0.0)
			pose["lean"] = -0.12
			pose["turn"] = PI * 0.25 - PI * 0.5 \
				* (1.0 - tanh(3.0 * cos(t * 0.9)) / tanh(3.0))
			pose["limb_swing"] = 0.5 * sin(t * 4.5)
			pose["head_pitch"] = -0.15
			pose["tail_pitch"] = -0.2
			pose["squash"] = 1.0 - 0.04 * absf(sin(t * 4.5))
			pose["prop_swing"] = 0.12 * sin(t * 4.5)
		"guard_hunt":
			# On watch: planted, head scanning in snaps
			# wider than the body turn, a small alert rise
			# now and then. Stillness is the tell.
			pose["turn"] = 0.65 * sin(t * 0.45)
			pose["offset"] = Vector3(0.0,
				0.05 * pow(maxf(sin(t * 0.9), 0.0), 6.0),
				0.0)
			pose["head_yaw"] = 0.75 * tanh(2.2 * sin(t * 0.45 + 0.4))
			pose["head_pitch"] = 0.08
			pose["tail_yaw"] = 0.15 * sin(t * 0.9)
		"coop":
			# Scattering feed and watching the hens take
			# it: dip, scatter sweep, head down following
			# the flock, then up again.
			var cycle := fposmod(t / 2.2, 1.0)
			var scatter := _phase_k(cycle, 0.15, 0.35) \
				* (1.0 - _phase_k(cycle, 0.55, 0.85))
			pose["lean"] = -0.28 * scatter
			pose["turn"] = 0.4 * sin(cycle * TAU)
			pose["head_pitch"] = -0.45 * scatter
			pose["head_yaw"] = 0.4 * sin(cycle * TAU + 0.6)
			pose["prop_swing"] = 1.0 * scatter
			pose["bite"] = scatter
			pose["tail_yaw"] = 0.35 * sin(t * 2.0)
		"idle":
			# Off the clock near its station: a slow
			# wander oval, looking around, no work claimed.
			pose["offset"] = Vector3(0.30 * sin(t * 0.35),
				0.02 * absf(sin(t * 1.4)),
				0.22 * cos(t * 0.35))
			pose["turn"] = 0.8 * sin(t * 0.35 + 1.1)
			pose["head_yaw"] = 0.45 * sin(t * 0.7)
			pose["tail_yaw"] = 0.4 * sin(t * 1.8)
			pose["limb_swing"] = 0.25 * sin(t * 1.4)
		"rest":
			# Settled in the shade: squash low, slow
			# breath, head down, tail barely moving.
			var breath := sin(t * 0.9)
			pose["squash"] = 0.93 + 0.02 * breath
			pose["lean"] = -0.06
			pose["head_pitch"] = -0.28 + 0.05 * breath
			pose["offset"] = Vector3(0.0, -0.04, 0.0)
			pose["tail_yaw"] = 0.12 * sin(t * 0.9)
	return pose


## The farm places this body at a chore. Socket channels
## from chore_pose ride over the bloodline idle in
## _process; body offset, lean, and turn stay the scene's
## write, so the spot truth lives in one place.
func set_chore(job: String, phase: float,
		time_now: float = -1.0) -> void:
	_chore_job = job
	_chore_phase = phase
	# The scene's life clock and the rig clock must agree
	# or the hoe bites after the body dips. Rebuilt bodies
	# restart their rig clock; the scene hands its own over.
	if time_now >= 0.0:
		_time = time_now


func chore_job() -> String:
	return _chore_job


func play_capture_struggle() -> void:
	_capture_t = 0.0


## The reveal ceremony: the caught creature pops up out of
## the settled crouch, turns a proud quarter, motes orbit.
## Pure pose below, pinned; never a KO shape.
const REVEAL_TIME := 0.95


static func reveal_pose(elapsed: float,
		reduce: bool = false) -> Dictionary:
	var pose := {"lift": 0.0, "squash": 1.0, "yaw": 0.0,
		"roll": 0.0}
	# Reduce motion: no proud pop or quarter turn; the
	# card, ring, and tones carry the reveal.
	if reduce:
		return pose
	if elapsed < 0.0 or elapsed >= REVEAL_TIME:
		return pose
	var k := elapsed / REVEAL_TIME
	var arc := sin(k * PI)
	pose["lift"] = 0.38 * arc
	pose["squash"] = 0.86 + 0.30 * arc - 0.16 * k * k
	pose["yaw"] = 0.55 * sin(k * PI * 0.5) * (1.0 - 0.4 * k)
	pose["roll"] = 0.12 * sin(k * PI * 2.0) * (1.0 - k)
	return pose


func play_reveal_ceremony() -> void:
	_reveal_t = 0.0
	_victory_t = 0.0


func play_victory_hop(delay: float = 0.0) -> void:
	_victory_t = -delay


func play_attack(style: String = "") -> void:
	_attack_style = style
	_attack_t = HEAD_TIME


## Tail skills are quick: every tail beat runs shorter than
## the head beat, matching 50 CT against 100. Pure, pinned.
static func tail_duration(style: String) -> float:
	match style:
		"smoke_veil":
			return 0.34
		"pollen_puff":
			return 0.30
		"upheave":
			return 0.34
		"mark":
			return 0.26
		"tailwind":
			return 0.28
		"siphon":
			return 0.32
	return 0.30


## Head wind-up tell per head part. Pure math, pinned.
## attack_k is the strike envelope 0..1, zero at idle.
## Throat brightens and swells, vine coils and tastes,
## brow lowers, fangs bare with a weave, beak arcs crackle,
## sac inflates. Amplitudes clear the stills floor: head
## rotation past 0.15 rad or tell scale past 1.25 at peak.
## Reduce motion settles the idle pulse like every other
## tell: posture, strike jaw, and strike swell still read,
## the perpetual swell and spin rest.
static func head_tell_pose(part: String, time: float,
		phase: float, attack_k: float = 0.0,
		reduce: bool = false) -> Dictionary:
	var pose := {"head_pitch": 0.0, "head_yaw": 0.0,
		"jaw": 0.0, "tell_scale": 1.0, "tell_spin": 0.0}
	var t := time + phase
	var k := clampf(attack_k, 0.0, 1.0)
	var sway := 0.0 if reduce else 1.0
	match part:
		"ember_lob":
			var pulse := (0.5 + 0.5 * sin(t * 3.4)) * sway
			pose["head_pitch"] = 0.16 * pulse + 0.30 * k
			pose["jaw"] = 0.18 * pulse + 0.55 * k
			pose["tell_scale"] = 1.0 + 0.35 * pulse + 0.65 * k
		"vine_lash":
			pose["head_yaw"] = 0.22 * sin(t * 1.7) * sway + 0.18 * k
			pose["head_pitch"] = -0.17 - 0.22 * k
			pose["tell_scale"] = 1.0 + 0.32 * (0.5 + 0.5 * sin(t * 2.6)) * sway + 0.45 * k
			pose["tell_spin"] = (0.9 * sin(t * 1.3) + 2.2 * k) * sway
		"ram":
			var paw := pow(maxf(sin(t * 2.2), 0.0), 2.0) * sway
			pose["head_pitch"] = -0.18 - 0.14 * paw - 0.30 * k
			pose["tell_scale"] = 1.0 + 0.10 * paw + 0.22 * k
		"rend":
			pose["head_yaw"] = 0.30 * sin(t * 2.9) * (1.0 - 0.6 * k) * sway
			pose["head_pitch"] = -0.16 - 0.18 * k
			pose["jaw"] = 0.12 + 0.30 * (0.5 + 0.5 * sin(t * 2.9 + 1.2)) * sway + 0.45 * k
			pose["tell_scale"] = 1.12 + 0.16 * (0.5 + 0.5 * sin(t * 2.9)) * sway + 0.30 * k
		"arc_beak":
			var crackle := pow(maxf(sin(t * 7.0), 0.0), 3.0) * sway
			pose["head_pitch"] = 0.10 * sin(t * 5.0) * sway - 0.26 * k
			pose["jaw"] = 0.10 * crackle + 0.35 * k
			pose["tell_scale"] = 0.55 + 0.85 * crackle + 0.9 * k
			pose["tell_spin"] = (1.4 * sin(t * 7.0) + 3.0 * k) * sway
		"bile_spit":
			var swell := (0.5 + 0.5 * sin(t * 2.0)) * sway
			pose["head_pitch"] = 0.14 * swell + 0.24 * k
			pose["jaw"] = 0.08 * swell + 0.30 * k
			pose["tell_scale"] = 1.0 + 0.38 * swell + 0.55 * k
	return pose


## Tail skill beat at progress k 0..1. Pure math, pinned.
## Smoke crouches and blooms, pollen rears and shakes,
## club drags then slams, whip points and holds, vanes
## beat once, bulb pulls and fills. No tail uses the
## default rear-up; every peak clears the stills floor.
static func tail_beat_pose(style: String, k: float) -> Dictionary:
	var pose := {"lift": 0.0, "lean": 0.0, "yaw": 0.0,
		"tail_yaw": 0.0, "tail_pitch": 0.0,
		"tip_scale": 1.0, "squash": 1.0}
	var e := sin(clampf(k, 0.0, 1.0) * PI)
	match style:
		"smoke_veil":
			pose["lift"] = -0.14 * e
			pose["squash"] = 1.0 - 0.16 * e
			pose["tail_pitch"] = 0.45 * e
			pose["tip_scale"] = 1.0 + 0.85 * e
		"pollen_puff":
			pose["lift"] = 0.13 * e
			pose["lean"] = 0.20 * e
			pose["tail_yaw"] = 0.55 * sin(k * PI * 4.0) * e
			pose["tip_scale"] = 1.0 + 0.45 * e
		"upheave":
			var slam := sin(clampf(k, 0.0, 1.0) * PI * 0.5)
			pose["lift"] = 0.24 * e - 0.10 * slam * slam
			pose["lean"] = -0.34 * e
			pose["tail_pitch"] = 0.85 * e - 0.55 * slam
			pose["tip_scale"] = 1.0 + 0.30 * e
			pose["squash"] = 1.0 - 0.12 * slam * e
		"mark":
			pose["lean"] = -0.14 * e
			pose["yaw"] = 0.30 * e
			pose["tail_yaw"] = 0.95 * e
			pose["tail_pitch"] = -0.35 * e
			pose["tip_scale"] = 1.0 + 0.40 * e
		"tailwind":
			pose["lift"] = 0.10 * e
			pose["lean"] = -0.30 * e
			pose["tail_pitch"] = 0.70 * sin(k * PI * 2.0) * e
			pose["tip_scale"] = 1.0 + 0.35 * e
		"siphon":
			pose["lean"] = 0.32 * e
			pose["tail_yaw"] = -0.45 * e
			pose["tail_pitch"] = -0.40 * e
			pose["tip_scale"] = 1.0 + 0.75 * e
			pose["squash"] = 1.0 + 0.08 * e
	return pose


## A tail skill beat, distinct from the head attack.
## target_local is the foe direction in body space; the
## whip and vanes lean toward it. Presentation only.
func play_tail(style: String, target_local: Vector3 = Vector3.ZERO) -> void:
	_tail_style = style
	_tail_target = target_local
	_tail_t = tail_duration(style)


## Named tell node for the worn head part, cached with its
## rest transform so scale and spin never drift.
func _head_tell() -> Node3D:
	var head_socket := _socket("Head")
	if head_socket == null:
		return null
	var tell_name := ""
	match String(parts.get("head", "")):
		"ember_lob":
			tell_name = "ThroatGlow"
		"vine_lash":
			tell_name = "VineCoil"
		"ram", "bile_spit":
			tell_name = "HeadPartMesh"
		"rend":
			tell_name = "ScarL"
		"arc_beak":
			tell_name = "ArcTell"
	if tell_name == "":
		return null
	return head_socket.get_node_or_null(tell_name) as Node3D


func _tell_rest(node: Node3D) -> Dictionary:
	var key := String(node.get_path())
	if not _tell_base.has(key):
		_tell_base[key] = {"scale": node.scale,
			"rotation": node.rotation, "position": node.position}
	return _tell_base[key]


## A hit lands as this bloodline answers it. Crit is the
## same answer bigger. The flash is an overlay shell the
## body built; no body material is ever mutated, so hits
## can overlap without capturing a lightened albedo.
func play_hit(crit: bool = false) -> void:
	_hit_t = HIT_TIME
	_hit_crit = crit


func play_poise_break() -> void:
	_crack_t = 0.0


func play_hold() -> void:
	_hold_t = 0.0

## Signature beats, all 21. One grammar: the ring flares in
## the signature color, forbidden pairs glint gold through
## the crown, apex pairs flare both rings. Shape and family
## differ per signature so color is never the only channel.
## Pure table, pinned: every name in the bloodline table has
## exactly one beat, every beat fits the 0.85 second step.
static func signature_beat_spec(sig_name: String) -> Dictionary:
	match sig_name:
		"Everburn":
			return {"family": "tile", "shape": "ignite_ring",
				"color": Color(1.0, 0.42, 0.10), "dur": 0.70,
				"motes": 10, "apex": true, "forbidden": false}
		"World-Root":
			return {"family": "tile", "shape": "sprout_ring",
				"color": Color(0.35, 0.90, 0.35), "dur": 0.70,
				"motes": 8, "apex": true, "forbidden": false}
		"Immovable":
			return {"family": "passive", "shape": "plate_lock",
				"color": Color(0.75, 0.78, 0.95), "dur": 0.55,
				"motes": 6, "apex": true, "forbidden": false}
		"Alpha":
			return {"family": "rider", "shape": "alpha_ring",
				"color": Color(1.0, 0.30, 0.35), "dur": 0.60,
				"motes": 8, "apex": true, "forbidden": false}
		"Thunderhead":
			return {"family": "storm", "shape": "arc_fan",
				"color": Color(0.60, 0.85, 1.0), "dur": 0.60,
				"motes": 9, "apex": true, "forbidden": false}
		"Plaguebearer":
			return {"family": "passive", "shape": "spore_puff",
				"color": Color(0.55, 0.95, 0.40), "dur": 0.65,
				"motes": 12, "apex": true, "forbidden": false}
		"Wildfire":
			return {"family": "rider", "shape": "flame_fan",
				"color": Color(1.0, 0.55, 0.15), "dur": 0.55,
				"motes": 10, "apex": false, "forbidden": false}
		"Heat Sink":
			return {"family": "passive", "shape": "drink_glow",
				"color": Color(1.0, 0.65, 0.25), "dur": 0.50,
				"motes": 6, "apex": false, "forbidden": false}
		"Firestorm":
			return {"family": "rider", "shape": "ember_column",
				"color": Color(1.0, 0.48, 0.12), "dur": 0.65,
				"motes": 14, "apex": false, "forbidden": false}
		"Marsh Gas":
			return {"family": "rider", "shape": "gas_cloud",
				"color": Color(0.45, 0.95, 0.45), "dur": 0.60,
				"motes": 8, "apex": false, "forbidden": false}
		"Ironroot":
			return {"family": "tile", "shape": "root_grip",
				"color": Color(0.40, 0.75, 0.40), "dur": 0.65,
				"motes": 6, "apex": false, "forbidden": false}
		"Snare Hunter":
			return {"family": "rider", "shape": "vine_snap",
				"color": Color(0.30, 0.85, 0.30), "dur": 0.50,
				"motes": 6, "apex": false, "forbidden": false}
		"Overgrowth":
			return {"family": "move", "shape": "sprout_bloom",
				"color": Color(0.55, 1.0, 0.55), "dur": 0.60,
				"motes": 9, "apex": false, "forbidden": false}
		"Counterbite":
			return {"family": "rider", "shape": "snap_lunge",
				"color": Color(0.95, 0.90, 0.85), "dur": 0.45,
				"motes": 5, "apex": false, "forbidden": false}
		"Meteor":
			return {"family": "rider", "shape": "meteor_streak",
				"color": Color(1.0, 0.70, 0.30), "dur": 0.60,
				"motes": 10, "apex": false, "forbidden": false}
		"Raptor":
			return {"family": "rider", "shape": "dive_streak",
				"color": Color(0.75, 0.95, 1.0), "dur": 0.50,
				"motes": 7, "apex": false, "forbidden": false}
		"Septic Bite":
			return {"family": "rider", "shape": "bubble_burst",
				"color": Color(0.65, 0.95, 0.35), "dur": 0.50,
				"motes": 10, "apex": false, "forbidden": false}
		"Miasma":
			return {"family": "move", "shape": "haze_trail",
				"color": Color(0.50, 0.85, 0.55), "dur": 0.65,
				"motes": 10, "apex": false, "forbidden": false}
		"Blood Furnace":
			return {"family": "rider", "shape": "drain_stream",
				"color": Color(1.0, 0.78, 0.25), "dur": 0.80,
				"motes": 12, "apex": false, "forbidden": true}
		"Seedstorm":
			return {"family": "move", "shape": "seed_scatter",
				"color": Color(1.0, 0.85, 0.30), "dur": 0.80,
				"motes": 14, "apex": false, "forbidden": true}
		"Tar Pit":
			return {"family": "tile", "shape": "tar_drag",
				"color": Color(0.95, 0.72, 0.22), "dur": 0.80,
				"motes": 8, "apex": false, "forbidden": true}
	return {}


## Body pose of a signature beat. Pure math, pinned. Rider
## beats lean in, tile beats plant and widen, passive beats
## brace, move and storm beats lift. ring is the flare
## envelope, crown the forbidden glint, both peak mid beat
## and land back at rest inside the step clock. Reduce
## motion stills the body: no lift, lean, yaw, or squash.
## The ring and crown envelopes keep their timing so the
## beat still reads; the caller rests their scale and spin
## under the row, like the fusion ring keeps its gold.
static func signature_beat_pose(sig_name: String,
		elapsed: float, reduce: bool = false) -> Dictionary:
	var pose := {"lift": 0.0, "lean": 0.0, "yaw": 0.0,
		"squash": 1.0, "ring": 0.0, "crown": 0.0}
	var spec := signature_beat_spec(sig_name)
	if spec.is_empty() or elapsed < 0.0:
		return pose
	var dur := float(spec["dur"])
	if elapsed >= dur:
		return pose
	var k := elapsed / dur
	var e := sin(k * PI)
	pose["ring"] = e
	if bool(spec["forbidden"]):
		pose["crown"] = e
	if reduce:
		return pose
	match String(spec["family"]):
		"rider":
			pose["lean"] = -0.22 * e
			pose["lift"] = 0.10 * e
			pose["yaw"] = 0.18 * sin(k * PI * 2.0) * e
		"tile":
			pose["squash"] = 1.0 - 0.14 * e
			pose["lift"] = -0.05 * e
		"passive":
			pose["squash"] = 1.0 - 0.08 * e
			pose["lean"] = 0.12 * e
		_:
			pose["lift"] = 0.16 * e
			pose["lean"] = -0.14 * e
			pose["yaw"] = 0.25 * e
	return pose


## A signature fired; the core said so, the body shows it.
## Junk names play nothing, never a crash, never a fake beat.
func play_signature(sig_name: String) -> void:
	if signature_beat_spec(sig_name).is_empty():
		return
	_sig_name = sig_name
	_sig_t = 0.0


## Ally answer read: Alpha squad heads turn to the Alpha,
## the Counterbite ally snaps its head at the attacker.
## Event data names only the firing unit; the scene passes
## who to answer from battle state and result context, so
## nothing here invents a mechanic. Pure pose, pinned.
static func ally_answer_pose(kind: String, t: float,
		yaw: float) -> Dictionary:
	var pose := {"head_yaw": 0.0, "head_pitch": 0.0,
		"lift": 0.0}
	if kind not in ["alpha", "counterbite"] or t < 0.0 \
			or t >= 0.6:
		return pose
	var e := sin(t / 0.6 * PI)
	pose["head_yaw"] = clampf(yaw, -0.85, 0.85) * e
	if kind == "alpha":
		pose["lift"] = 0.05 * e
		pose["head_pitch"] = -0.10 * e
	else:
		pose["head_pitch"] = -0.28 * e
		pose["lift"] = 0.03 * e
	return pose


## Head yaw that faces a world point from a body yaw.
## Forward is local +x, matching body construction.
static func answer_yaw(from_pos: Vector3, to_pos: Vector3,
		body_yaw: float) -> float:
	var delta := to_pos - from_pos
	if delta.length() < 0.01:
		return 0.0
	var want := atan2(-delta.z, delta.x)
	return clampf(wrapf(want - body_yaw, -PI, PI),
		-0.85, 0.85)


func play_ally_answer(kind: String, yaw: float) -> void:
	if kind not in ["alpha", "counterbite"]:
		return
	_ally_kind = kind
	_ally_yaw = yaw
	_ally_t = 0.0


## Scene refresh hands over real poise; stress reads from
## 70 percent to the crack. Junk reads calm.
func set_poise_stress(frac: float) -> void:
	_poise_frac = 0.0 if is_nan(frac) else clampf(frac, 0.0, 1.0)


func _socket(socket_name: String) -> Node3D:
	if not _sockets.has(socket_name):
		_sockets[socket_name] = get_node_or_null(
			"Rig/" + socket_name) as Node3D
	return _sockets[socket_name]


## Named limb joints under the Limbs socket, cached once.
## Bodies built before joints existed simply have none and
## the socket gait carries them, as it always did.
func _joint(joint_name: String) -> Node3D:
	if not _joints_cached:
		_joints_cached = true
		var limbs := _socket("Limbs")
		if limbs:
			for joint_name2 in ["LegFL", "LegFR", "LegBL",
					"LegBR", "WingLInner", "WingRInner",
					"SideFinL", "SideFinR",
					"Fin0", "Fin1", "Fin2", "Fin3"]:
				var found := limbs.get_node_or_null(joint_name2) as Node3D
				if found:
					_joints[joint_name2] = found
			for side_name in ["WingLOuter", "WingROuter"]:
				var inner_name: String = String(side_name).replace("Outer", "Inner")
				var inner := _joints.get(inner_name) as Node3D
				if inner:
					var outer := inner.get_node_or_null(side_name) as Node3D
					if outer:
						_joints[side_name] = outer
	return _joints.get(joint_name) as Node3D


func _process(delta: float) -> void:
	_time += delta
	_state_t += delta
	_capture_t += delta
	_reveal_t += delta
	_victory_t += delta
	_crack_t += delta
	_hold_t += delta
	_sig_t += delta
	_ally_t += delta
	var here := global_position if is_inside_tree() else position
	if delta > 0.0 and _prev_pos != null:
		_speed = lerpf(_speed, minf(here.distance_to(_prev_pos) / delta, 4.0), delta * 8.0)
	_prev_pos = here
	var rig := get_node_or_null("Rig") as Node3D
	if rig == null:
		return
	var t := _time * 2.2 + _phase
	var reduce: bool = preload(
		"res://src/settings_live.gd").reduce_motion()
	# Eyes blink, flutter, shut, stare, or squint by mode.
	# Applied before the KO early return so a downed body
	# sleeps with its eyes shut instead of staring.
	var eye_mode := state
	if _capture_t < CAPTURE_TIME + 0.3:
		eye_mode = "capture"
	elif _reveal_t < REVEAL_TIME:
		eye_mode = "victory"
	elif _victory_t >= 0.0 and _victory_t < VICTORY_TIME:
		eye_mode = "victory"
	var open_amount := eye_open(_time, _phase, eye_mode,
		dominant, trait_id, reduce)
	var head_socket := _socket("Head")
	if head_socket:
		for eye_name in ["EyeL", "EyeR"]:
			var eye := head_socket.get_node_or_null(eye_name) as Node3D
			if eye:
				eye.scale.y = open_amount
	# Status tells live on the root, outside the rig, so a KO
	# fall never buries the stars. Each moves like its status.
	# Reduce motion settles every persistent tell below to
	# rest, visible: markers hold still like the net window,
	# world life (breathing, gait) keeps breathing.
	var stars := get_node_or_null("StunTell") as Node3D
	if stars and stars.visible:
		stars.rotation.y = 0.0 if reduce \
			else _time * 3.2 + _phase
		stars.position.y = 1.35 if reduce else 1.35 \
			+ 0.06 * sin(_time * 5.0 + _phase)
	# Every persistent status moves like itself for exactly
	# as long as it persists: mark spins and points, smoke
	# cloud turns, burn licks, poison bubbles faster per
	# stack, bleed drips, roots tighten, slow bands drag,
	# hold chevrons breathe. Rest transforms are cached, so
	# motion never drifts.
	var status_nodes := {
		"mark": "MarkTell", "burn": "BurnTell",
		"poison": "PoisonTell", "bleed": "BleedTell",
		"root": "RootTell", "slow": "SlowTell",
		"hold": "HoldTell"}
	for status in status_nodes:
		var tell := get_node_or_null(
			String(status_nodes[status])) as Node3D
		if tell == null or not tell.visible:
			continue
		# Hold chevrons also serve the hold beat; while the
		# beat runs it owns the node, persistence resumes after.
		if status == "hold" and _hold_t < HOLD_TIME:
			continue
		var stacks := int(tell.get_meta("stacks", 1))
		var sp := status_tell_pose(String(status), _time,
			_phase, stacks, reduce)
		var rest := _tell_rest(tell)
		tell.scale = (rest["scale"] as Vector3) \
			* float(sp["scale"])
		tell.position = (rest["position"] as Vector3) \
			+ Vector3(float(sp["sway"]), float(sp["lift"]), 0)
		if status == "mark" or status == "slow":
			tell.rotation.y = float(sp["spin"])
		else:
			tell.rotation = (rest["rotation"] as Vector3) \
				+ Vector3(0, float(sp["spin"]), 0)
	var smoke := get_node_or_null("SmokeShell") as Node3D
	if smoke and smoke.visible:
		var smoke_pose := status_tell_pose("smoke_veil",
			_time, _phase, 1, reduce)
		var puffs := smoke.get_node_or_null("SmokePuffs") as Node3D
		if puffs:
			puffs.rotation.y = float(smoke_pose["spin"])
			puffs.position.y = float(smoke_pose["lift"])
		smoke.scale = Vector3(1.0, 1.08, 1.0) * float(smoke_pose["scale"])
	# Keep heart pulses double-time, a heartbeat promise.
	var keep_heart := get_node_or_null("KeepTell") as Node3D
	if keep_heart and keep_heart.visible:
		var beat := 0.0 if reduce else pow(
			absf(sin(_time * 3.4 + _phase)), 3.0)
		keep_heart.scale = Vector3.ONE * (1.0 + 0.28 * beat)
		keep_heart.position.y = 1.78 + 0.06 * beat
	# Net window ring pulses at the urgency the body set:
	# slow gold while the stun is fat, fast and red on the
	# last turn, bobbing down toward the prey it names.
	var net_window := get_node_or_null("NetWindowTell") as Node3D
	if net_window and net_window.visible and preload(
			"res://src/settings_live.gd").reduce_motion():
		# Marker holds still; urgency still reads in
		# its color and cords, set by apply_net_window.
		net_window.scale = Vector3.ONE
		net_window.rotation.y = 0.0
		net_window.position.y = 2.05
	elif net_window and net_window.visible:
		var hz := float(net_window.get_meta("pulse_hz", 2.0))
		var urgency := float(net_window.get_meta("urgency", 0.0))
		var pulse := 0.5 + 0.5 * sin(_time * TAU * hz)
		var nw_s := 1.0 + (0.10 + 0.16 * urgency) * pulse
		net_window.scale = Vector3(nw_s, 1.0, nw_s)
		net_window.rotation.y = _time * (1.2 + 2.2 * urgency)
		net_window.position.y = 2.05 - 0.16 * pulse \
			- 0.10 * urgency
	# KO Z drift: shapes rise, shrink and fade in turn.
	var ko_tell := get_node_or_null("KoTell") as Node3D
	if ko_tell:
		ko_tell.visible = state == "ko"
		if ko_tell.visible:
			for i in range(ko_tell.get_child_count()):
				var zed := ko_tell.get_child(i) as Node3D
				# Reduce motion: Zs hold their staggered
				# rest spots instead of drifting up.
				var zk := fposmod((0.0 if reduce \
					else _time * 0.28) \
					+ float(i) / 3.0 + _phase * 0.1, 1.0)
				zed.position = Vector3(0.35 + 0.25 * zk,
					1.05 + 0.85 * zk, 0.15 * sin(zk * PI))
				zed.scale = Vector3.ONE \
					* (0.7 + 0.6 * zk) * sin(zk * PI)
	# Capture cinch rings close as the struggle settles;
	# victory motes orbit the hop. Both hide with their beat.
	var capture_tell := get_node_or_null("CaptureTell") as Node3D
	if capture_tell:
		capture_tell.visible = _capture_t < CAPTURE_TIME + 0.3
		if capture_tell.visible:
			var cinch_k := clampf(
				(_capture_t - 0.55) / (CAPTURE_TIME - 0.55),
				0.0, 1.0)
			var cinch_s := lerpf(1.45, 0.92, cinch_k)
			capture_tell.scale = Vector3(cinch_s, 1.0, cinch_s)
			capture_tell.rotation.y = 0.0 if preload(
				"res://src/settings_live.gd") \
				.reduce_motion() else _time * 1.2
	var victory_tell := get_node_or_null("VictoryTell") as Node3D
	if victory_tell:
		victory_tell.visible = _victory_t >= 0.0 \
			and _victory_t < VICTORY_TIME \
			and not preload("res://src/settings_live.gd") \
				.reduce_motion()
		if victory_tell.visible:
			victory_tell.rotation.y = _time * 4.0
			victory_tell.position.y = 0.18 \
				* sin(_victory_t / VICTORY_TIME * PI)
	# Hit flash overlay and poise crack burst ride their
	# reaction clocks, then hide clean.
	var flash_tell := get_node_or_null("HitFlashTell") as Node3D
	if flash_tell:
		var flash_k := 0.0
		if _hit_t > 0.0:
			flash_k = float(hit_reaction_pose(dominant,
				HIT_TIME - _hit_t, _hit_crit, reduce)["flash"])
		flash_tell.visible = flash_k > 0.01
		if flash_tell.visible:
			var shell := flash_tell.get_node_or_null(
				"FlashShell") as MeshInstance3D
			if shell:
				var fmat := shell.material_override \
					as StandardMaterial3D
				if fmat:
					fmat.albedo_color.a = 0.20 * flash_k
			flash_tell.scale = Vector3.ONE * (1.0 if reduce \
				else 1.0 + 0.10 * (1.0 - flash_k))
	var crack_tell := get_node_or_null("PoiseCrackTell") as Node3D
	if crack_tell:
		crack_tell.visible = _crack_t < CRACK_TIME
		if crack_tell.visible:
			var burst := float(crack_pose(_crack_t, reduce)["burst"])
			crack_tell.scale = Vector3.ONE * burst
			crack_tell.rotation.y = 0.0 if reduce else _crack_t * 5.0
	# Hold beat chevrons flare even without a hold status.
	var hold_tell := get_node_or_null("HoldTell") as Node3D
	if hold_tell and _hold_t < HOLD_TIME:
		hold_tell.visible = true
		var hold_k := float(hold_pose(_hold_t, reduce)["ring"])
		hold_tell.scale = Vector3.ONE * (0.85 + 0.35 * hold_k)
	# Heat pips orbit the shoulders, faster as the stack grows
	# hotter in feel; the shield dome breathes around the size
	# apply_state_tells set from the real pool.
	var heat := get_node_or_null("HeatTell") as Node3D
	if heat and heat.visible:
		heat.rotation.y = 0.0 if reduce \
			else _time * 2.6 + _phase
		heat.position.y = 0.0 if reduce else 0.05 \
			* sin(_time * 6.0 + _phase)
	var shield_dome := get_node_or_null("ShieldTell") as Node3D
	if shield_dome and shield_dome.visible:
		var base := float(shield_dome.get_meta("base_scale", 1.0))
		shield_dome.scale = Vector3.ONE * base \
			* (1.0 if reduce else 1.0 \
			+ 0.03 * sin(_time * 2.0 + _phase))
		shield_dome.rotation.y = 0.0 if reduce \
			else _time * 0.8 + _phase
	# Hide tells move like their passive: char flickers fast,
	# sap motes rise and settle, plating glints in a slow
	# breath, scent wisps reach and pull back, the slipstream
	# afterimage trails and sways, ooze drips sink and recover.
	var char_tell := get_node_or_null("CharTell") as Node3D
	if char_tell and char_tell.visible:
		char_tell.scale = Vector3.ONE \
			* (1.0 if reduce else 1.0 \
			+ 0.22 * sin(_time * 13.0 + _phase))
	var sap_tell := get_node_or_null("SapTell") as Node3D
	if sap_tell and sap_tell.visible:
		sap_tell.position.y = 0.05 if reduce else 0.10 \
			* (0.5 + 0.5 * sin(_time * 1.8 + _phase))
		sap_tell.scale = Vector3.ONE \
			* (1.0 if reduce else 1.0 \
			+ 0.15 * sin(_time * 3.6 + _phase))
	var plating_tell := get_node_or_null("PlatingTell") as Node3D
	if plating_tell and plating_tell.visible:
		plating_tell.scale = Vector3.ONE \
			* (1.0 if reduce else 1.0 \
			+ 0.04 * sin(_time * 2.0 + _phase))
	var scent_tell := get_node_or_null("BloodScentTell") as Node3D
	if scent_tell and scent_tell.visible:
		scent_tell.position.x = 0.0 if reduce else 0.10 \
			* sin(_time * 2.8 + _phase)
		scent_tell.position.y = 0.0 if reduce else 0.05 \
			* sin(_time * 4.2 + _phase)
	var slip_tell := get_node_or_null("SlipstreamTell") as Node3D
	if slip_tell and slip_tell.visible:
		slip_tell.position.x = -0.04 if reduce else -0.08 \
			* (0.5 + 0.5 * sin(_time * 5.0 + _phase))
		slip_tell.position.y = 0.0 if reduce else 0.04 \
			* sin(_time * 6.0 + _phase)
	var ooze_tell := get_node_or_null("OozeTell") as Node3D
	if ooze_tell and ooze_tell.visible:
		ooze_tell.position.y = -0.04 if reduce else -0.08 \
			* (0.5 + 0.5 * sin(_time * 1.4 + _phase))
		ooze_tell.scale = Vector3(1.0,
			1.0 if reduce else 1.0 \
			+ 0.25 * sin(_time * 1.4 + _phase), 1.0)
	# Trait tells beat on a slow clock: the tell flares and
	# the body joins it below. Rest transforms cached, so a
	# beat always lands back exactly where it started.
	var trait_nodes := {
		"quickblood": "QuickbloodTell",
		"stonebelly": "StonebellyTell",
		"longstride": "LongstrideTell",
		"far_voice": "FarVoiceTell",
		"green_thumb": "GreenThumbTell",
		"tireless": "TirelessTell"}
	var trait_beat := trait_beat_pose(trait_id, _time,
		_phase, reduce)
	if trait_nodes.has(trait_id):
		var trait_tell := get_node_or_null(
			String(trait_nodes[trait_id])) as Node3D
		if trait_tell and trait_tell.visible:
			var trest := _tell_rest(trait_tell)
			trait_tell.scale = (trest["scale"] as Vector3) \
				* float(trait_beat["tell_scale"])
			trait_tell.position = (trest["position"] as Vector3) \
				+ Vector3(0, float(trait_beat["tell_lift"]), 0)
			trait_tell.rotation = (trest["rotation"] as Vector3) \
				+ Vector3(0, 0, float(trait_beat["tell_spin"]))
	var pose := transition_pose(_from_state, state, _state_t,
		reduce)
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
	# Cadence sync: gait phase advances by ground covered,
	# speed over stride, so feet, hops, beats, and waves
	# match the actual glide at any speed. A gait floor
	# patrol steps at its floor speed; wings and slither
	# keep a slow idle beat at rest.
	var eff_speed := maxf(_speed, gait_floor * 2.5)
	if eff_speed > 0.02:
		_gait_phase += delta * cadence_hz(limbs_part, eff_speed) * TAU
	elif limbs_part == "wings" or limbs_part == "slither":
		_gait_phase += delta * 1.6
	# The limbs part owns the gait; breathing rides under it.
	var gait := locomotion_pose(limbs_part, moving, _gait_phase, _phase)
	# Bloodline idle signature rides under the gait and
	# hands over as travel takes the body.
	var idle := idle_pose(dominant, _time, _phase, trait_id)
	var idle_weight := (1.0 - moving) * float(pose["upright"]) \
		if state == "idle" else 0.0
	rig.position.y = 0.03 + 0.035 * breathe + float(gait["lift"]) + float(pose["lift"]) \
		+ float(idle["lift"]) * idle_weight
	rig.rotation.z += float(gait["lean"]) \
		+ float(idle["lean"]) * idle_weight
	rig.scale = base_scale * Vector3(1.0 - 0.02 * breathe,
		(1.0 + 0.03 * breathe) * float(pose["squash"]) * float(gait["squash"]) \
			* lerpf(1.0, float(idle["squash"]), idle_weight)
			* float(trait_beat["squash"]),
		1.0 - 0.02 * breathe)
	rig.rotation.z += float(trait_beat["lean"]) * idle_weight
	# Poise stress trembles under everything short of the
	# crack; the crack and hold beats land on top.
	var stress := poise_stress_pose(_poise_frac, _time, _phase,
		reduce)
	if state == "idle":
		rig.rotation.y += float(stress["shake"])
		rig.rotation.z += float(stress["roll"])
		rig.scale.y *= float(stress["squash"])
	if _hold_t < HOLD_TIME:
		var brace := hold_pose(_hold_t, reduce)
		rig.position.y += float(brace["lift"])
		rig.rotation.z += float(brace["lean"])
		rig.scale.y *= float(brace["squash"])
	var head := _socket("Head")
	if head:
		head.rotation.z = 0.07 * sin(t * 1.4) \
			+ float(idle["head_pitch"]) * idle_weight
		head.rotation.y = 0.10 * sin(t * 0.6) \
			+ float(idle["head_yaw"]) * idle_weight
	# Head tell: idle wind-up signature plus strike envelope.
	# Jaw opens on the same clock; tell node swells or spins
	# from its cached rest transform, never drifting.
	var attack_k := 0.0
	if _attack_t > 0.0:
		attack_k = sin(clampf(1.0 - _attack_t / HEAD_TIME,
			0.0, 1.0) * PI)
	var head_part := String(parts.get("head", ""))
	if head and head_part != "":
		var tell := head_tell_pose(head_part, _time, _phase,
			attack_k, reduce)
		var tell_weight := maxf(idle_weight, attack_k)
		head.rotation.z += float(tell["head_pitch"]) * tell_weight
		head.rotation.y += float(tell["head_yaw"]) * tell_weight
		var jaw := head.get_node_or_null("Jaw") as Node3D
		if jaw:
			jaw.rotation.z = -float(tell["jaw"]) * tell_weight
		var tell_node := _head_tell()
		if tell_node:
			var rest := _tell_rest(tell_node)
			var swell := lerpf(1.0, float(tell["tell_scale"]),
				tell_weight)
			tell_node.scale = (rest["scale"] as Vector3) * swell
			tell_node.rotation = (rest["rotation"] as Vector3) \
				+ Vector3(0, float(tell["tell_spin"]) * tell_weight, 0)
			if head_part == "rend":
				var scar_r := head.get_node_or_null("ScarR") as Node3D
				if scar_r:
					var rest_r := _tell_rest(scar_r)
					scar_r.scale = (rest_r["scale"] as Vector3) * swell
			if head_part == "arc_beak":
				var arc_r := head.get_node_or_null("ArcTell2") as Node3D
				if arc_r:
					var rest_a := _tell_rest(arc_r)
					arc_r.scale = (rest_a["scale"] as Vector3) * swell
	if head and _ally_t < 0.6:
		var answer := ally_answer_pose(_ally_kind,
			_ally_t, _ally_yaw)
		head.rotation.y += float(answer["head_yaw"])
		head.rotation.z += float(answer["head_pitch"])
		rig.position.y += float(answer["lift"])
	var tail := _socket("Tail")
	if tail:
		tail.rotation.y = (0.28 + 0.30 * moving
			+ float(idle["tail_amp"]) * idle_weight) \
			* sin(t * 2.6 + moving * _time * 4.0)
		tail.rotation.z = 0.08 * sin(t * 2.6 + 1.2)
	var limbs := _socket("Limbs")
	if limbs:
		# Wing joints carry the beat now; the socket keeps a
		# quarter of it as body language. Legs swing per
		# joint, so the socket swing retires to a sway.
		var has_wings := _joint("WingLInner") != null
		limbs.rotation.x = float(gait["flap"]) * (0.25 if has_wings else 1.0)
		limbs.rotation.z = 0.03 * sin(t) + float(gait["swing"]) * 0.3
		var limb_rotations := limb_pose(limbs_part, moving, _gait_phase, _phase)
		if has_wings and idle_weight > 0.0:
			var shuffle := float(idle["flap"]) * idle_weight
			limb_rotations["WingLInner"] = Vector3(
				float((limb_rotations["WingLInner"] as Vector3).x) + shuffle, 0, 0)
			limb_rotations["WingRInner"] = Vector3(
				float((limb_rotations["WingRInner"] as Vector3).x) - shuffle, 0, 0)
		for joint_name in limb_rotations:
			var joint := _joint(String(joint_name))
			if joint:
				joint.rotation = limb_rotations[joint_name]
	var hide := _socket("Hide")
	if hide:
		hide.scale = Vector3.ONE * (1.0 + 0.02 * sin(t + 0.5))
	# Farm chore socket channels ride over the idle: the
	# head works the chore, the tail answers, limbs swing
	# the step, squash carries the effort. Battle bodies
	# never carry a chore, so this is farm-only by state.
	if _chore_job != "" and state == "idle":
		var chore := chore_pose(_chore_job, _time, _chore_phase)
		if head:
			head.rotation.z += float(chore["head_pitch"])
			head.rotation.y += float(chore["head_yaw"])
		if tail:
			tail.rotation.y += float(chore["tail_yaw"])
			tail.rotation.z += float(chore["tail_pitch"])
		if limbs:
			limbs.rotation.z += float(chore["limb_swing"]) * 0.5
			limbs.rotation.x += float(chore["limb_swing"]) * 0.3
		rig.scale.y *= float(chore["squash"])
	if state == "stun":
		var stun_pose := stun_wobble_pose(_time, _phase,
			_state_t, float(pose["roll"]), reduce)
		rig.rotation.z = float(stun_pose["roll"])
		if head:
			head.rotation.z = float(
				stun_pose["head_pitch"])
	rig.rotation.y = float(pose["shake"]) + float(gait["sway"]) \
		+ float(idle["sway"]) * idle_weight
	if _attack_t > 0.0:
		_attack_t -= delta
		var k := sin(clampf(_attack_t / HEAD_TIME, 0.0, 1.0) * PI)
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
				rig.position.x = 0.30 * absf(sin(clampf(_attack_t / HEAD_TIME, 0.0, 1.0) * PI * 2.0))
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
	if _tail_t > 0.0:
		_tail_t -= delta
		var tail_dur := tail_duration(_tail_style)
		var tk := clampf(1.0 - _tail_t / tail_dur, 0.0, 1.0)
		var beat := tail_beat_pose(_tail_style, tk)
		rig.position.y += float(beat["lift"])
		rig.rotation.z += float(beat["lean"])
		rig.rotation.y += float(beat["yaw"])
		rig.scale.y *= float(beat["squash"])
		if tail:
			var aim := 0.0
			if _tail_target.length() > 0.01:
				aim = clampf(_tail_target.normalized().z,
					-1.0, 1.0) * 0.35
			tail.rotation.y += float(beat["tail_yaw"]) + aim
			tail.rotation.z += float(beat["tail_pitch"])
			var tip := tail.get_node_or_null("TailPartMesh") as Node3D
			if tip:
				var tip_rest := _tell_rest(tip)
				tip.scale = (tip_rest["scale"] as Vector3) \
					* float(beat["tip_scale"])
	if _crack_t < CRACK_TIME:
		var crack := crack_pose(_crack_t, reduce)
		rig.position.x += float(crack["recoil"])
		rig.rotation.z += float(crack["roll"])
		rig.scale.y *= float(crack["squash"])
	if _hit_t > 0.0:
		_hit_t -= delta
		var reaction := hit_reaction_pose(dominant,
			HIT_TIME - _hit_t, _hit_crit, reduce)
		rig.position.x += float(reaction["recoil"])
		rig.position.y += float(reaction["lift"])
		rig.rotation.z += float(reaction["roll"])
		rig.rotation.y += float(reaction["yaw"])
		rig.scale.y *= float(reaction["squash"])
	else:
		# Shaking a stun off lives here when nothing hit it.
		rig.rotation.y = float(pose["shake"]) + float(gait["sway"]) \
			+ float(idle["sway"]) * idle_weight
	if _capture_t < CAPTURE_TIME + 0.3 and _reveal_t >= REVEAL_TIME:
		# The net wins slowly: thrash overrides the stun wobble,
		# head and tail fight hardest, then everything settles.
		var cap := capture_pose(_capture_t,
			preload("res://src/settings_live.gd")
				.reduce_motion())
		rig.rotation.z = float(cap["roll"])
		rig.rotation.y = float(cap["shake"])
		rig.position.y = 0.03 + float(cap["lift"])
		rig.scale.y = base_scale.y * float(cap["squash"])
		if head:
			head.rotation.y = 0.6 * float(cap["shake"])
		if tail:
			tail.rotation.y = 1.2 * float(cap["shake"])
	elif _reveal_t < REVEAL_TIME:
		var rev := reveal_pose(_reveal_t,
			preload("res://src/settings_live.gd")
				.reduce_motion())
		rig.position.y = 0.03 + float(rev["lift"])
		rig.rotation.z = float(rev["roll"])
		rig.rotation.y = float(rev["yaw"])
		rig.scale.y = base_scale.y * float(rev["squash"])
		if head:
			head.rotation.y = -0.4 * float(rev["yaw"])
		if tail and not preload(
				"res://src/settings_live.gd").reduce_motion():
			tail.rotation.y = 0.8 * sin(_reveal_t * 16.0) \
				* (1.0 - _reveal_t / REVEAL_TIME)
	elif _victory_t >= 0.0 and _victory_t < VICTORY_TIME:
		var win := victory_pose(_victory_t,
			preload("res://src/settings_live.gd")
				.reduce_motion())
		rig.position.y += float(win["lift"])
		rig.rotation.z += float(win["roll"])
		rig.scale.y *= float(win["squash"])
		if tail and not preload(
				"res://src/settings_live.gd").reduce_motion():
			tail.rotation.y += 0.5 * sin(_victory_t * 14.0)
	# Signature beat rides on top, then hands the body back.
	# The aura ring flares from its cached rest scale; apex
	# flares both rings, forbidden glints the crown gold.
	if _sig_name != "":
		var sig_pose := signature_beat_pose(_sig_name,
			_sig_t, reduce)
		var ring_k := float(sig_pose["ring"])
		if ring_k > 0.0:
			rig.position.y += float(sig_pose["lift"])
			rig.rotation.z += float(sig_pose["lean"])
			rig.rotation.y += float(sig_pose["yaw"])
			rig.scale.y *= float(sig_pose["squash"])
			for ring_name in ["SignatureRing", "SignatureRing2"]:
				var sig_ring := get_node_or_null(ring_name) as Node3D
				if sig_ring:
					var rest := _tell_rest(sig_ring)
					# Reduce motion: ring rests at worn size,
					# no flare swell, no spin.
					var flare := 1.0 if reduce \
						else 1.0 + 0.55 * ring_k
					sig_ring.scale = Vector3(
						(rest["scale"] as Vector3).x * flare,
						(rest["scale"] as Vector3).y,
						(rest["scale"] as Vector3).z * flare)
					sig_ring.rotation.y = 0.0 if reduce \
						else _sig_t * 3.0
			var crown_k := float(sig_pose["crown"])
			if crown_k > 0.0 and head:
				var crown := head.get_node_or_null(
					"ForbiddenCrown") as Node3D
				if crown:
					var crest := _tell_rest(crown)
					crown.scale = (crest["scale"] as Vector3) \
						* (1.0 if reduce
							else 1.0 + 0.45 * crown_k)
					crown.rotation.y = 0.0 if reduce \
						else _sig_t * 6.0
