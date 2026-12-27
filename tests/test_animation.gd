extends SceneTree
## Animation depth first slice: rig identity, per-bloodline
## idle signatures, per-limb gait joints. Pure pose pins
## plus built-body integration: joints exist where the
## limbs part earns them, junk identity reads generic, tier
## scale survives idle, blink differs by bloodline.

const Rig = preload("res://src/creature_rig.gd")
const Body = preload("res://src/creature_body.gd")
const Creatures = preload("res://src/creatures.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const MainScene = preload("res://main.gd")
const UiMotion = preload("res://src/ui_motion.gd")
const ButtonStyle = preload("res://src/button_style.gd")
const RosterScene = preload("res://roster.gd")
const SettingsLive = preload("res://src/settings_live.gd")

var passes := 0
var fails := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
		print("PASS ", label)
	else:
		fails += 1
		print("FAIL ", label)


func _init() -> void:
	_run()


func _peak(bloodline: String, key: String) -> float:
	var best := 0.0
	for i in range(240):
		var pose := Rig.idle_pose(bloodline, float(i) * 0.05, 0.7)
		best = maxf(best, absf(float(pose[key])))
	return best


func _find(node: Node, node_name: String) -> Node:
	if node.name == node_name:
		return node
	for child in node.get_children():
		var found := _find(child, node_name)
		if found:
			return found
	return null


func _run() -> void:
	# Idle signatures clear the stills floor per bloodline.
	check("kiln idle pulses lift and head",
		_peak("kiln", "lift") > 0.06
		and _peak("kiln", "head_pitch") > 0.15)
	check("briar idle sways body and head",
		_peak("briar", "lean") > 0.15
		and _peak("briar", "head_yaw") > 0.15)
	check("shell idle settles squash and head",
		_peak("shell", "head_pitch") > 0.15
		and _peak("shell", "lift") > 0.04)
	check("fang idle scans in snaps",
		_peak("fang", "head_yaw") > 0.45)
	check("gale idle shuffles wings",
		_peak("gale", "flap") > 0.35
		and _peak("gale", "lift") > 0.06)
	check("mire idle weaves",
		_peak("mire", "sway") > 0.18
		and _peak("mire", "head_yaw") > 0.2)
	check("junk bloodline idles generic, never crashes",
		_peak("nonsense", "head_yaw") > 0.0
		and _peak("nonsense", "flap") == 0.0)
	check("six idle signatures all differ",
		_peak("kiln", "flap") == 0.0
		and _peak("gale", "flap") > 0.0
		and _peak("fang", "sway") == 0.0
		and _peak("mire", "sway") > 0.0)
	# Trait trims.
	var calm := Rig.idle_pose("fang", 1.0, 0.0, "tireless")
	var plain := Rig.idle_pose("fang", 1.0, 0.0, "")
	check("tireless trims the signature",
		absf(float(calm["head_yaw"]))
		< absf(float(plain["head_yaw"])))
	var quick := Rig.idle_pose("fang", 1.0, 0.0, "quickblood")
	check("quickblood sharpens the signature",
		absf(float(quick["head_yaw"]))
		> absf(float(plain["head_yaw"])))
	# Blink by bloodline: shell shut longer, fang brief.
	var shell_shut := 0
	var fang_shut := 0
	for i in range(2000):
		var t := float(i) * 0.01
		if Rig.eye_open(t, 0.5, "idle", "shell") < 0.5:
			shell_shut += 1
		if Rig.eye_open(t, 0.5, "idle", "fang") < 0.5:
			fang_shut += 1
	check("shell blinks longer than fang",
		shell_shut > fang_shut and fang_shut > 0)
	check("blink still full close",
		Rig.eye_open(0.0, 0.5, "ko", "shell") < 0.1)

	# Per-limb gait pins.
	for limbs in ["rootstride", "burrow", "pounce"]:
		var pose := Rig.limb_pose(limbs, 1.0, 0.31, 0.0)
		check(limbs + " diagonal pairs step together",
			pose["LegFL"] == pose["LegBR"]
			and pose["LegFR"] == pose["LegBL"]
			and pose["LegFL"] != pose["LegFR"])
		var rest := Rig.limb_pose(limbs, 0.0, 0.31, 0.0)
		check(limbs + " legs rest when still",
			(rest["LegFL"] as Vector3) == Vector3.ZERO)
	var hop := Rig.limb_pose("blast_hop", 1.0, 0.31, 0.0)
	check("blast hop hind pair drives as one piston",
		hop["LegBL"] == hop["LegBR"]
		and hop["LegFL"] == hop["LegFR"]
		and signf((hop["LegBL"] as Vector3).z)
			!= signf((hop["LegFL"] as Vector3).z))
	var wings := Rig.limb_pose("wings", 1.0, 0.31, 0.0)
	check("wing inner segments mirror",
		(wings["WingLInner"] as Vector3).x
			== -(wings["WingRInner"] as Vector3).x)
	check("wing outer fan lags the inner",
		(wings["WingLOuter"] as Vector3).x
			!= (wings["WingLInner"] as Vector3).x)
	var wing_idle := Rig.limb_pose("wings", 0.0, 0.31, 0.0)
	check("wings keep a small idle beat",
		absf((wing_idle["WingLInner"] as Vector3).x) > 0.0
		and absf((wing_idle["WingLInner"] as Vector3).x) < 0.2)
	var slither := Rig.limb_pose("slither", 1.0, 0.31, 0.0)
	check("slither wave travels the fin ridge",
		slither["Fin0"] != slither["Fin1"]
		and slither["Fin1"] != slither["Fin2"]
		and slither["Fin2"] != slither["Fin3"])
	check("junk limbs gait generic",
		Rig.limb_pose("nonsense", 1.0, 0.31, 0.0).has("LegFL"))
	check("gait amount clamps junk speed",
		Rig.limb_pose("pounce", 99.0, 0.31, 0.0)["LegFL"]
			== Rig.limb_pose("pounce", 1.0, 0.31, 0.0)["LegFL"])

	# Built bodies: identity, joints, tier scale.
	for bloodline in Bloodlines.WHEEL:
		var body := Body.build(
			Creatures.starter(bloodline, Vector2i.ZERO))
		check(bloodline + " rig knows its dominant",
			String(body.get("dominant")) == bloodline)
		check(bloodline + " rig knows its limbs part",
			String(body.get("limbs_part"))
			== String(Bloodlines.OWN_PARTS[bloodline]["limbs"]))
		body.free()
	var gale := Body.build(Creatures.starter("gale", Vector2i.ZERO))
	for joint_name in ["WingLInner", "WingRInner",
			"WingLOuter", "WingROuter", "LegFL", "LegBR"]:
		check("gale body has joint " + joint_name,
			_find(gale, joint_name) != null)
	gale.free()
	var mire := Body.build(Creatures.starter("mire", Vector2i.ZERO))
	for joint_name in ["Fin0", "Fin1", "Fin2", "Fin3",
			"SideFinL", "SideFinR"]:
		check("mire body has joint " + joint_name,
			_find(mire, joint_name) != null)
	check("mire body has no legs", _find(mire, "LegFL") == null)
	mire.free()
	var fang := Body.build(Creatures.starter("fang", Vector2i.ZERO))
	for joint_name in ["LegFL", "LegFR", "LegBL", "LegBR"]:
		check("fang body has joint " + joint_name,
			_find(fang, joint_name) != null)
	fang.free()
	# Junk identity never crashes the rig.
	var junk := Body.build({"id": "junk", "dominant": "nonsense",
		"parts": "not a dict", "tier": -3})
	check("junk creature builds generic",
		String(junk.get("dominant")) == "nonsense"
		and int(junk.get("tier")) == 1)
	junk.free()
	# Tier 4 stays tier 4 after idle frames run.
	var apex_creature := Creatures.starter("shell", Vector2i.ZERO)
	apex_creature["tier"] = 4
	var apex := Body.build(apex_creature)
	var rig_node := apex.get_node("Rig") as Node3D
	var base: Vector3 = apex.get("base_scale")
	for i in range(120):
		apex.call("_process", 1.0 / 60.0)
	check("tier 4 scale survives idle breathing",
		absf(rig_node.scale.y - base.y) < base.y * 0.12
		and base.x > 1.4)
	apex.free()
	# Joints actually move under gait floor travel.
	var runner := Body.build(Creatures.starter("fang", Vector2i.ZERO))
	runner.set("gait_floor", 1.0)
	var moved := false
	for i in range(60):
		runner.call("_process", 1.0 / 60.0)
		var leg := _find(runner, "LegFL") as Node3D
		if leg and absf(leg.rotation.z) > 0.2:
			moved = true
	check("fang legs swing per joint while travelling", moved)
	runner.free()

	# Slice 2: timed move cadence and departure splats.
	check("move duration grows with distance",
		Rig.move_duration("rootstride", 2.0)
			> Rig.move_duration("rootstride", 1.0))
	check("move duration caps under the step clock",
		Rig.move_duration("burrow", 40.0) <= 0.85
		and Rig.move_duration("wings", 40.0) <= 0.85)
	check("zero distance takes zero time",
		Rig.move_duration("pounce", 0.0) == 0.0)
	check("heavy limbs lumber, wings rush",
		Rig.move_duration("burrow", 2.0)
			> Rig.move_duration("wings", 2.0)
		and Rig.move_speed("pounce") > Rig.move_speed("rootstride"))
	check("junk limbs move at generic speed",
		Rig.move_speed("nonsense") > 0.0
		and Rig.stride_length("nonsense") > 0.0)
	check("move ease endpoints and midpoint exact",
		Rig.move_ease(0.0) == 0.0 and Rig.move_ease(1.0) == 1.0
		and absf(Rig.move_ease(0.5) - 0.5) < 0.001
		and Rig.move_ease(-3.0) == 0.0 and Rig.move_ease(9.0) == 1.0)
	check("cadence is speed over stride",
		absf(Rig.cadence_hz("blast_hop", 3.2)
			- 3.2 / Rig.stride_length("blast_hop")) < 0.001
		and Rig.cadence_hz("wings", 0.0) == 0.0
		and Rig.cadence_hz("wings", -2.0) == 0.0)
	check("faster glide, faster gait, same stride",
		Rig.cadence_hz("slither", 4.0)
			== 2.0 * Rig.cadence_hz("slither", 2.0))
	check("one hop covers one hex pitch",
		absf(Rig.stride_length("blast_hop") - 0.97) < 0.001)
	# Hop timing: crouch, airborne stretch, landing squash.
	var crouch := Rig.hop_pose(0.12)
	var air := Rig.hop_pose(0.50)
	var land := Rig.hop_pose(0.91)
	check("hop crouches before launch",
		float(crouch["squash"]) < 0.92
		and float(crouch["lift"]) == 0.0)
	check("hop airborne stretch at arc peak",
		bool(air["airborne"]) and float(air["lift"]) > 0.30
		and float(air["squash"]) > 1.05)
	check("hop landing squash after arc",
		float(land["squash"]) < 0.90
		and float(land["lift"]) == 0.0)
	check("hop cycle wraps clean",
		Rig.hop_pose(1.5)["lift"] == Rig.hop_pose(0.5)["lift"])
	# Wing beat and slither wave ride gait phase.
	var beat_a := Rig.limb_pose("wings", 1.0, 0.0, 0.0)
	var beat_b := Rig.limb_pose("wings", 1.0, PI, 0.0)
	check("wing beat flips across half a cycle",
		signf((beat_a["WingLInner"] as Vector3).x)
			!= signf((beat_b["WingLInner"] as Vector3).x)
		or absf((beat_b["WingLInner"] as Vector3).x) > 0.3)
	var wave_a := Rig.locomotion_pose("slither", 1.0, 0.0, 0.0)
	var wave_b := Rig.locomotion_pose("slither", 1.0, PI, 0.0)
	check("slither sway flips across half a wave",
		signf(float(wave_a["sway"])) != signf(float(wave_b["sway"]))
		or absf(float(wave_b["sway"])) > 0.2)
	# Splats: bloodline colors distinct, landing heavier.
	var seen := {}
	for bloodline in Bloodlines.WHEEL:
		var style := Rig.splat_style(bloodline, false,
			String(Bloodlines.OWN_PARTS[bloodline]["limbs"]))
		seen[style["color"]] = true
		check(bloodline + " departure splat sized",
			float(style["radius"]) > 0.15
			and int(style["count"]) >= 3)
	check("six bloodline splat colors all differ", seen.size() == 6)
	check("landing splat bigger than departure",
		float(Rig.splat_style("kiln", true, "blast_hop")["radius"])
			> float(Rig.splat_style("kiln", false, "blast_hop")["radius"])
		and int(Rig.splat_style("kiln", true, "blast_hop")["count"])
			> int(Rig.splat_style("kiln", false, "blast_hop")["count"]))
	check("wings kick wider dust than slither sheen",
		float(Rig.splat_style("gale", true, "wings")["radius"])
			> float(Rig.splat_style("mire", true, "slither")["radius"]))
	check("junk bloodline splat reads generic dust",
		float(Rig.splat_style("nonsense", true)["radius"]) > 0.0)
	# Cadence integration: a travelling body advances phase
	# by distance, faster travel turns the gait faster.
	var traveller := Body.build(Creatures.starter("fang", Vector2i.ZERO))
	root.add_child(traveller)
	for i in range(30):
		traveller.position.x += 3.6 / 60.0
		traveller.call("_process", 1.0 / 60.0)
	var fast_phase := float(traveller.get("_gait_phase"))
	traveller.set("_gait_phase", 0.0)
	traveller.set("_speed", 0.0)
	traveller.set("_prev_pos", traveller.position)
	for i in range(30):
		traveller.position.x += 1.8 / 60.0
		traveller.call("_process", 1.0 / 60.0)
	var slow_phase := float(traveller.get("_gait_phase"))
	check("gait phase tracks travel speed",
		fast_phase > slow_phase * 1.4 and slow_phase > 0.5)
	root.remove_child(traveller)
	traveller.free()

	# Slice 3: head tells, jaw, tail beats.
	var head_parts := ["ember_lob", "vine_lash", "ram",
		"rend", "arc_beak", "bile_spit"]
	for part in head_parts:
		var peak_pitch := 0.0
		var peak_scale := 0.0
		var peak_jaw := 0.0
		for i in range(240):
			var pose := Rig.head_tell_pose(part,
				float(i) * 0.05, 0.7, 0.0)
			peak_pitch = maxf(peak_pitch,
				absf(float(pose["head_pitch"])))
			peak_scale = maxf(peak_scale,
				float(pose["tell_scale"]))
			peak_jaw = maxf(peak_jaw, float(pose["jaw"]))
		check(part + " idle tell clears stills floor",
			peak_pitch > 0.14 or peak_scale > 1.24)
		var strike := Rig.head_tell_pose(part, 0.4, 0.7, 1.0)
		check(part + " strike tell bigger than idle",
			float(strike["tell_scale"]) > peak_scale
			or absf(float(strike["head_pitch"])) > peak_pitch)
	check("ember throat swells and jaw opens",
		float(Rig.head_tell_pose("ember_lob", 0.4, 0.0, 1.0)["tell_scale"]) > 1.6
		and float(Rig.head_tell_pose("ember_lob", 0.4, 0.0, 1.0)["jaw"]) > 0.5)
	check("bile sac inflates past floor",
		float(Rig.head_tell_pose("bile_spit", 0.4, 0.0, 1.0)["tell_scale"]) > 1.5)
	check("arc beak crackle spins",
		absf(float(Rig.head_tell_pose("arc_beak", 0.4, 0.0, 1.0)["tell_spin"])) > 1.0)
	check("junk head tell neutral",
		float(Rig.head_tell_pose("nonsense", 1.0, 0.0, 1.0)["tell_scale"]) == 1.0)
	# Reduce motion: the head tell's idle pulse settles.
	# Status and trait tells rest under the row, but the
	# throat, sac, coil, and crackle kept swelling and
	# spinning forever. Idle pose holds one rest read at
	# any time, spin rests even on the strike, and the
	# strike jaw and swell still read. Row-off pulse is
	# the positive control.
	var head_tell_settled := true
	for part in head_parts:
		var rest_a := Rig.head_tell_pose(part, 0.4, 0.7,
			0.0, true)
		var rest_b := Rig.head_tell_pose(part, 2.9, 0.7,
			0.0, true)
		for key in rest_a:
			if float(rest_a[key]) != float(rest_b[key]):
				head_tell_settled = false
		if float(Rig.head_tell_pose(part, 0.4, 0.7,
				1.0, true)["tell_spin"]) != 0.0:
			head_tell_settled = false
	var head_pulse := 0.0
	for i in range(120):
		head_pulse = maxf(head_pulse, absf(float(
			Rig.head_tell_pose("ember_lob",
				float(i) * 0.05, 0.7, 0.0, false)["tell_scale"])
			- 1.0))
	check("reduce motion head tell settles, strike reads",
		head_tell_settled
		and float(Rig.head_tell_pose("ember_lob", 0.4, 0.0,
			1.0, true)["tell_scale"]) > 1.5
		and float(Rig.head_tell_pose("ember_lob", 0.4, 0.0,
			1.0, true)["jaw"]) > 0.5
		and head_pulse > 0.2)
	var tail_parts := ["smoke_veil", "pollen_puff", "upheave",
		"mark", "tailwind", "siphon"]
	var tail_sigs := {}
	for part in tail_parts:
		check(part + " tail beat quicker than head",
			Rig.tail_duration(part) < Rig.HEAD_TIME
			and Rig.tail_duration(part) > 0.15)
		var mid := Rig.tail_beat_pose(part, 0.5)
		var sig := "%.2f/%.2f/%.2f/%.2f" % [
			float(mid["lift"]), float(mid["lean"]),
			float(mid["tail_yaw"]), float(mid["tip_scale"])]
		tail_sigs[sig] = true
		check(part + " tail peak clears floor",
			absf(float(mid["lean"])) > 0.12
			or absf(float(mid["tail_yaw"])) > 0.4
			or float(mid["tip_scale"]) > 1.3)
		var rest := Rig.tail_beat_pose(part, 0.0)
		check(part + " tail beat starts and ends neutral",
			absf(float(rest["lean"])) < 0.01
			and absf(float(Rig.tail_beat_pose(part, 1.0)["tip_scale"]) - 1.0) < 0.35)
	check("six tail beats all differ", tail_sigs.size() == 6)
	check("smoke blooms biggest tip",
		float(Rig.tail_beat_pose("smoke_veil", 0.5)["tip_scale"])
			> float(Rig.tail_beat_pose("mark", 0.5)["tip_scale"]))
	check("mark whip points hardest",
		absf(float(Rig.tail_beat_pose("mark", 0.5)["tail_yaw"]))
			> absf(float(Rig.tail_beat_pose("siphon", 0.5)["tail_yaw"])))
	# Built bodies carry jaw and tell nodes where earned.
	for bloodline in Bloodlines.WHEEL:
		var body := Body.build(
			Creatures.starter(bloodline, Vector2i.ZERO))
		var head_part := String(
			Bloodlines.OWN_PARTS[bloodline]["head"])
		var tell_names := {"ember_lob": "ThroatGlow",
			"vine_lash": "VineCoil", "ram": "HeadPartMesh",
			"rend": "ScarL", "arc_beak": "ArcTell",
			"bile_spit": "HeadPartMesh"}
		check(bloodline + " head tell node built",
			_find(body, String(tell_names[head_part])) != null)
		check(bloodline + " tail tip built",
			_find(body, "TailPartMesh") != null)
		body.free()
	for bloodline in ["kiln", "fang", "gale"]:
		var jawed := Body.build(
			Creatures.starter(bloodline, Vector2i.ZERO))
		check(bloodline + " jaw joint built",
			_find(jawed, "Jaw") != null)
		jawed.free()
	# Jaw actually opens on attack, tail beat moves the tail.
	var striker := Body.build(Creatures.starter("kiln", Vector2i.ZERO))
	root.add_child(striker)
	striker.call("play_attack", "ember_lob")
	var jaw_open := 0.0
	for i in range(14):
		striker.call("_process", 1.0 / 60.0)
		var jaw := _find(striker, "Jaw") as Node3D
		if jaw:
			jaw_open = maxf(jaw_open, absf(jaw.rotation.z))
	check("ember jaw opens on strike", jaw_open > 0.25)
	root.remove_child(striker)
	striker.free()
	var whipper := Body.build(Creatures.starter("fang", Vector2i.ZERO))
	root.add_child(whipper)
	whipper.call("play_tail", "mark", Vector3(2, 0, 1))
	var tail_swing := 0.0
	for i in range(16):
		whipper.call("_process", 1.0 / 60.0)
		var tail_socket := whipper.get_node_or_null(
			"Rig/Tail") as Node3D
		if tail_socket:
			tail_swing = maxf(tail_swing,
				absf(tail_socket.rotation.y))
	check("mark tail beat swings the whip", tail_swing > 0.5)
	root.remove_child(whipper)
	whipper.free()

	# Slice 4: reactions, status and trait tells.
	# Hit reactions: six distinct answers, peaks past floor.
	var reaction_sigs := {}
	for bloodline in Bloodlines.WHEEL:
		var peak_recoil := 0.0
		var peak_roll := 0.0
		var peak_lift := 0.0
		var peak_yaw := 0.0
		for i in range(60):
			var rp := Rig.hit_reaction_pose(bloodline,
				float(i) / 60.0 * Rig.HIT_TIME)
			peak_recoil = maxf(peak_recoil,
				absf(float(rp["recoil"])))
			peak_roll = maxf(peak_roll, absf(float(rp["roll"])))
			peak_lift = maxf(peak_lift, absf(float(rp["lift"])))
			peak_yaw = maxf(peak_yaw, absf(float(rp["yaw"])))
		check(bloodline + " hit reaction clears stills floor",
			peak_recoil > 0.06 and peak_roll > 0.09)
		var mid := Rig.hit_reaction_pose(bloodline,
			Rig.HIT_TIME * 0.5)
		var sig := "%.2f/%.2f/%.2f/%.2f" % [
			float(mid["recoil"]), float(mid["lift"]),
			float(mid["roll"]), float(mid["yaw"])]
		reaction_sigs[sig] = true
		check(bloodline + " hit reaction ends neutral",
			float(Rig.hit_reaction_pose(bloodline,
				Rig.HIT_TIME)["recoil"]) == 0.0)
	check("six hit reactions all differ",
		reaction_sigs.size() == 6)
	check("shell rocks least, kiln recoils hardest",
		absf(float(Rig.hit_reaction_pose("shell",
			Rig.HIT_TIME * 0.5)["recoil"]))
		< absf(float(Rig.hit_reaction_pose("kiln",
			Rig.HIT_TIME * 0.5)["recoil"])))
	check("gale lifts highest off a hit",
		float(Rig.hit_reaction_pose("gale",
			Rig.HIT_TIME * 0.5)["lift"]) > 0.2)
	check("crit is the same answer bigger",
		absf(float(Rig.hit_reaction_pose("fang",
			Rig.HIT_TIME * 0.5, true)["yaw"]))
		> absf(float(Rig.hit_reaction_pose("fang",
			Rig.HIT_TIME * 0.5)["yaw"])))
	check("junk bloodline hit reads generic",
		float(Rig.hit_reaction_pose("nonsense",
			Rig.HIT_TIME * 0.5)["recoil"]) < 0.0)
	check("hit flash decays from full",
		float(Rig.hit_reaction_pose("kiln", 0.0)["flash"]) > 0.9
		and float(Rig.hit_reaction_pose("kiln",
			Rig.HIT_TIME * 0.9)["flash"]) < 0.05)
	# Poise stress: silent under 70, grows to the crack.
	check("poise calm under seventy percent",
		float(Rig.poise_stress_pose(0.69, 1.0, 0.5)["stress"]) == 0.0
		and float(Rig.poise_stress_pose(0.0, 1.0, 0.5)["shake"]) == 0.0)
	var stress80 := 0.0
	var stress98 := 0.0
	for i in range(120):
		stress80 = maxf(stress80, absf(float(
			Rig.poise_stress_pose(0.80, float(i) * 0.05, 0.5)["shake"])))
		stress98 = maxf(stress98, absf(float(
			Rig.poise_stress_pose(0.98, float(i) * 0.05, 0.5)["shake"])))
	check("poise shake grows toward the crack",
		stress98 > stress80 * 3.0 and stress80 > 0.0)
	check("poise junk fraction reads calm",
		float(Rig.poise_stress_pose(NAN, 1.0, 0.0)["stress"]) == 0.0)
	check("crack recoil and burst peak mid beat",
		float(Rig.crack_pose(Rig.CRACK_TIME * 0.4)["recoil"]) < -0.2
		and float(Rig.crack_pose(Rig.CRACK_TIME * 0.9)["burst"])
		> float(Rig.crack_pose(0.0)["burst"]))
	check("crack ends neutral",
		float(Rig.crack_pose(Rig.CRACK_TIME)["burst"]) == 0.0)
	check("hold braces down and releases",
		float(Rig.hold_pose(Rig.HOLD_TIME * 0.5)["squash"]) < 0.9
		and float(Rig.hold_pose(Rig.HOLD_TIME)["squash"]) == 1.0)
	# Reduce motion: combat impulses settle. Flash, stress,
	# crack ring, and hold chevrons still read; recoil,
	# tremble, snap, and brace go. Row off above is the
	# positive control (every pose moves there).
	var hit_still := Rig.hit_reaction_pose("kiln",
		Rig.HIT_TIME * 0.5, true, true)
	check("reduce motion hit keeps flash, drops body",
		float(hit_still["flash"]) > 0.2
		and float(hit_still["recoil"]) == 0.0
		and float(hit_still["roll"]) == 0.0
		and float(hit_still["squash"]) == 1.0)
	var stress_still := Rig.poise_stress_pose(0.98, 1.0, 0.5, true)
	check("reduce motion poise keeps stress, drops tremble",
		float(stress_still["stress"]) > 0.8
		and float(stress_still["shake"]) == 0.0
		and float(stress_still["squash"]) == 1.0)
	var crack_still := Rig.crack_pose(Rig.CRACK_TIME * 0.4, true)
	check("reduce motion crack ring holds, no snap",
		float(crack_still["burst"]) > 0.0
		and float(crack_still["burst"])
			== float(Rig.crack_pose(Rig.CRACK_TIME * 0.9,
				true)["burst"])
		and float(crack_still["recoil"]) == 0.0)
	var hold_still := Rig.hold_pose(Rig.HOLD_TIME * 0.5, true)
	check("reduce motion hold chevrons steady, no brace",
		float(hold_still["ring"]) == 1.0
		and float(hold_still["squash"]) == 1.0
		and float(hold_still["lean"]) == 0.0)
	var ko_still := Rig.transition_pose("idle", "ko", 2.0, true)
	var ko_mid := Rig.transition_pose("idle", "ko", 0.1, true)
	var wake_still := Rig.transition_pose("ko", "idle", 2.0, true)
	var shake_still := Rig.transition_pose("stun", "idle",
		0.05, true)
	check("reduce motion KO still falls, no stagger or bounce",
		absf(float(ko_still["roll"]) - PI / 2.2) < 0.001
		and float(ko_still["squash"]) == 1.0
		and float(ko_mid["roll"]) >= 0.0
		and float(ko_mid["lift"]) == 0.0
		and float(wake_still["roll"]) == 0.0
		and float(shake_still["shake"]) == 0.0
		and absf(float(Rig.transition_pose("stun", "idle",
			0.05)["shake"])) > 0.0)
	# Reduce motion: the standing stun wobble settles.
	# Stars and the net window already hold still, but
	# the body kept swaying and the head kept nodding
	# under the row. Drooped head still reads stunned;
	# row-off sway is the positive control.
	var stun_still := Rig.stun_wobble_pose(1.3, 0.7, 2.0,
		0.0, true)
	var stun_still_later := Rig.stun_wobble_pose(2.9, 0.7,
		3.0, 0.0, true)
	var stun_sway := 0.0
	for i in range(60):
		stun_sway = maxf(stun_sway, absf(float(
			Rig.stun_wobble_pose(float(i) * 0.05, 0.7,
				2.0, 0.0, false)["roll"])))
	check("reduce motion stun wobble settles, droop reads",
		float(stun_still["roll"]) == 0.0
		and float(stun_still_later["roll"]) == 0.0
		and float(stun_still["head_pitch"]) == -0.35
		and float(stun_still_later["head_pitch"]) == -0.35
		and stun_sway > 0.1)
	# Reduce motion: stun eyes flutter and victory eyes
	# pulse through the row while body, stars, and hop
	# settle. Half-lidded and squint hold steady; the
	# row-off flutter is the positive control. Idle
	# blink is world life and keeps blinking.
	var eye_flutter := 0.0
	for i in range(60):
		eye_flutter = maxf(eye_flutter, absf(
			Rig.eye_open(float(i) * 0.05, 0.7, "stun")
			- 0.48))
	check("reduce motion stun and victory eyes hold steady",
		Rig.eye_open(1.3, 0.7, "stun", "", "", true) == 0.48
		and Rig.eye_open(2.9, 0.7, "stun", "", "", true)
			== 0.48
		and Rig.eye_open(1.3, 0.7, "victory", "", "", true)
			== 0.55
		and Rig.eye_open(2.9, 0.7, "victory", "", "", true)
			== 0.55
		and eye_flutter > 0.1)
	# Status tell motion: each status moves like itself.
	for status in ["burn", "poison", "bleed", "root", "mark",
			"smoke_veil", "slow", "hold"]:
		var tell_moved := false
		for i in range(120):
			var sp := Rig.status_tell_pose(status,
				float(i) * 0.05, 0.7, 2)
			if absf(float(sp["scale"]) - 1.0) > 0.04 \
					or absf(float(sp["lift"])) > 0.04 \
					or absf(float(sp["spin"])) > 0.04:
				tell_moved = true
		check(status + " tell moves while it persists", tell_moved)
	check("poison bubbles faster per stack",
		absf(float(Rig.status_tell_pose("poison", 0.31, 0.0, 3)["lift"])
			- float(Rig.status_tell_pose("poison", 0.31, 0.0, 1)["lift"]))
		> 0.001)
	check("junk status tell rests",
		float(Rig.status_tell_pose("nonsense", 1.0, 0.0)["scale"]) == 1.0)
	# Reduce motion: every status tell rests visible; the
	# moves-while-it-persists checks above are row-off proof.
	for status in ["burn", "poison", "bleed", "root", "mark",
			"smoke_veil", "slow", "hold"]:
		var status_calm := true
		for i in range(120):
			var sp := Rig.status_tell_pose(status,
				float(i) * 0.05, 0.7, 2, true)
			if float(sp["scale"]) != 1.0 \
					or float(sp["lift"]) != 0.0 \
					or float(sp["spin"]) != 0.0 \
					or float(sp["sway"]) != 0.0:
				status_calm = false
		check(status + " tell settles under reduce motion", status_calm)
	# Trait beats: every trait flares, then rests.
	for trait_name in ["quickblood", "stonebelly", "longstride",
			"far_voice", "green_thumb", "tireless"]:
		var peak := 1.0
		var rests := false
		for i in range(400):
			var tp := Rig.trait_beat_pose(trait_name,
				float(i) * 0.05, 0.7)
			peak = maxf(peak, float(tp["tell_scale"]))
			if float(tp["beat"]) == 0.0:
				rests = true
		check(trait_name + " trait beat flares and rests",
			peak > 1.18 and rests)
	check("no trait, no beat",
		float(Rig.trait_beat_pose("", 1.0, 0.0)["beat"]) == 0.0
		and float(Rig.trait_beat_pose("nonsense", 1.0, 0.0)["beat"]) == 0.0)
	# Reduce motion: trait tells rest, no flare, no body join.
	for trait_name in ["quickblood", "stonebelly", "longstride",
			"far_voice", "green_thumb", "tireless"]:
		var trait_calm := true
		for i in range(400):
			var tp := Rig.trait_beat_pose(trait_name,
				float(i) * 0.05, 0.7, true)
			if float(tp["beat"]) != 0.0 \
					or float(tp["tell_scale"]) != 1.0 \
					or float(tp["tell_lift"]) != 0.0 \
					or float(tp["tell_spin"]) != 0.0 \
					or float(tp["squash"]) != 1.0 \
					or float(tp["lean"]) != 0.0:
				trait_calm = false
		check(trait_name + " trait settles under reduce motion",
			trait_calm)
	# Built bodies: every slice 4 tell exists, clean shows none.
	var clean := Body.build(Creatures.starter("briar", Vector2i.ZERO))
	for tell_name in ["HitFlashTell", "PoiseCrackTell", "KeepTell",
			"KoTell", "SlowTell", "HoldTell", "CaptureTell",
			"VictoryTell", "SmokePuffs"]:
		check("body builds " + tell_name,
			_find(clean, tell_name) != null)
	for tell_name in ["BurnTell", "PoisonTell", "BleedTell",
			"RootTell", "MarkTell", "SmokeShell", "SlowTell",
			"HoldTell", "KeepTell", "KoTell", "ShieldTell"]:
		var tell := _find(clean, tell_name) as Node3D
		check("clean creature shows no " + tell_name,
			tell != null and not tell.visible)
	# Persistence: exactly the earned tells show, then clear.
	Body.apply_status_tells(clean, {"mark": 2, "smoke_veil": 2,
		"burn": 1, "slow": 1, "hold": 1}, false)
	for tell_name in ["MarkTell", "SmokeShell", "BurnTell",
			"SlowTell", "HoldTell"]:
		check(tell_name + " persists while status holds",
			(_find(clean, tell_name) as Node3D).visible)
	check("unearned poison stays hidden",
		not (_find(clean, "PoisonTell") as Node3D).visible)
	Body.apply_status_tells(clean, {}, true)
	check("status tells clear with the status",
		not (_find(clean, "MarkTell") as Node3D).visible
		and (_find(clean, "StunTell") as Node3D).visible)
	Body.apply_keep_tell(clean, true)
	check("keep heart shows while flagged",
		(_find(clean, "KeepTell") as Node3D).visible)
	Body.apply_keep_tell(clean, false)
	check("keep heart clears with the flag",
		not (_find(clean, "KeepTell") as Node3D).visible)
	Body.apply_state_tells(clean, 0, 12, 2)
	check("shield dome persists while pool holds",
		(_find(clean, "ShieldTell") as Node3D).visible)
	Body.apply_state_tells(clean, 0, 0, 0)
	check("shield dome clears at zero pool",
		not (_find(clean, "ShieldTell") as Node3D).visible)
	# Reduce motion, behavioral: persistent tells stay
	# visible and hold still; row off they move again.
	# Row pinned both ways so a saved row cannot fake it.
	var saved_tell_reduce: bool = \
		SettingsLive.res().reduce_motion
	root.add_child(clean)
	Body.apply_status_tells(clean, {"mark": 2, "burn": 1}, true)
	Body.apply_keep_tell(clean, true)
	Body.apply_state_tells(clean, 3, 12, 2)
	SettingsLive.res().reduce_motion = true
	for i in range(30):
		clean.call("_process", 1.0 / 60.0)
	var calm_rots := {}
	for tell_name in ["MarkTell", "StunTell", "ShieldTell",
			"HeatTell"]:
		calm_rots[tell_name] = \
			(_find(clean, tell_name) as Node3D).rotation.y
	for i in range(60):
		clean.call("_process", 1.0 / 60.0)
	var tells_calm := true
	for tell_name in calm_rots:
		var tell := _find(clean, tell_name) as Node3D
		if not tell.visible \
				or tell.rotation.y != float(calm_rots[tell_name]):
			tells_calm = false
	check("persistent tells hold still under reduce motion",
		tells_calm
		and (_find(clean, "KeepTell") as Node3D).scale \
			== Vector3.ONE)
	SettingsLive.res().reduce_motion = false
	var mark_before := \
		(_find(clean, "MarkTell") as Node3D).rotation.y
	for i in range(60):
		clean.call("_process", 1.0 / 60.0)
	check("persistent tells move with reduce motion off",
		(_find(clean, "MarkTell") as Node3D).rotation.y \
			!= mark_before)
	SettingsLive.res().reduce_motion = saved_tell_reduce
	root.remove_child(clean)
	clean.free()
	# Overlay flash never mutates a body material.
	var victim := Body.build(Creatures.starter("kiln", Vector2i.ZERO))
	root.add_child(victim)
	var torso_mesh := _find(victim, "TorsoMesh") as MeshInstance3D
	if torso_mesh == null:
		# Fall back to any mesh with a material.
		var stack: Array = [victim]
		while not stack.is_empty() and torso_mesh == null:
			var node: Node = stack.pop_back()
			if node is MeshInstance3D and \
					(node as MeshInstance3D).material_override != null:
				torso_mesh = node
			for child in node.get_children():
				stack.append(child)
	var albedo_before: Color = (torso_mesh.material_override \
		as StandardMaterial3D).albedo_color
	victim.call("play_hit", true)
	victim.call("play_hit", true)
	var flash_seen := false
	for i in range(30):
		victim.call("_process", 1.0 / 60.0)
		if (_find(victim, "HitFlashTell") as Node3D).visible:
			flash_seen = true
	check("hit flash overlay shows", flash_seen)
	check("overlapping hits never wash the coat",
		(torso_mesh.material_override as StandardMaterial3D).albedo_color
		== albedo_before)
	check("hit flash hides after the beat",
		not (_find(victim, "HitFlashTell") as Node3D).visible)
	root.remove_child(victim)
	victim.free()
	# Ceremony beats drive their tells.
	var prey := Body.build(Creatures.starter("mire", Vector2i.ZERO))
	root.add_child(prey)
	prey.call("play_capture_struggle")
	var cinch_seen := false
	for i in range(90):
		prey.call("_process", 1.0 / 60.0)
		if (_find(prey, "CaptureTell") as Node3D).visible:
			cinch_seen = true
	check("capture cinch rings ride the struggle", cinch_seen)
	var saved_win_reduce: bool = SettingsLive.res().reduce_motion
	SettingsLive.res().reduce_motion = false
	prey.call("play_victory_hop", 0.0)
	var motes_seen := false
	for i in range(60):
		prey.call("_process", 1.0 / 60.0)
		if (_find(prey, "VictoryTell") as Node3D).visible:
			motes_seen = true
	check("victory motes ride the hop", motes_seen)
	# Reduce motion: winners stand still, motes stay home.
	# Row pinned both ways so a saved row cannot fake it;
	# the motes above are the row-off positive control.
	SettingsLive.res().reduce_motion = true
	prey.call("play_victory_hop", 0.0)
	var calm_motes := false
	for i in range(60):
		prey.call("_process", 1.0 / 60.0)
		if (_find(prey, "VictoryTell") as Node3D).visible:
			calm_motes = true
	check("victory motes settle under reduce motion",
		not calm_motes)
	SettingsLive.res().reduce_motion = saved_win_reduce
	prey.call("set_state", "ko")
	for i in range(90):
		prey.call("_process", 1.0 / 60.0)
	check("ko Z drift shows while down",
		(_find(prey, "KoTell") as Node3D).visible)
	prey.call("set_state", "idle")
	prey.call("_process", 1.0 / 60.0)
	check("ko Z drift clears on waking",
		not (_find(prey, "KoTell") as Node3D).visible)
	root.remove_child(prey)
	prey.free()
	# Slice 5: capture net arc, drape, cinch, reveal, window.
	var flight := MainScene.net_pose(0.30, true)
	check("net opens and spins in flight",
		flight["phase"] == "flight"
		and float(flight["open"]) > 1.0
		and float(flight["spin"]) > 2.0
		and float(flight["drape"]) == 0.0)
	var drape := MainScene.net_pose(0.85, true)
	check("net drapes full over prey",
		drape["phase"] == "struggle"
		and float(drape["drape"]) == 1.0)
	var struggle := MainScene.net_pose(1.20, true)
	var settled := MainScene.net_pose(1.63, true)
	check("cinch closes through struggle",
		float(struggle["cinch"]) > 0.2
		and float(settled["cinch"]) == 1.0
		and float(settled["open"]) < float(struggle["open"]))
	var shake_peak := 0.0
	for i in range(80):
		shake_peak = maxf(shake_peak, absf(float(
			MainScene.net_pose(0.85 + float(i) * 0.01,
				true)["shake"])))
	check("struggle shake reads in a still", shake_peak > 0.04)
	var reveal := MainScene.net_pose(2.05, true)
	check("net cords fade into reveal",
		reveal["phase"] == "reveal"
		and float(reveal["alpha"]) < 0.05)
	var failed := MainScene.net_pose(0.80, false)
	check("failed net bounces slack",
		failed["phase"] == "bounce"
		and float(failed["bounce"]) > 0.5
		and float(failed["alpha"]) < 0.6)
	check("net pose junk time is flight start",
		MainScene.net_pose(-3.0, true)["phase"] == "flight")
	var ui_stamp0 := MainScene.reveal_card_pose(0.0)
	var stamp1 := MainScene.reveal_card_pose(0.16)
	var stamp2 := MainScene.reveal_card_pose(0.60)
	var stamp3 := MainScene.reveal_card_pose(1.75)
	check("reveal card stamps oversize to settle",
		float(ui_stamp0["scale"]) > 1.4
		and float(stamp1["scale"]) < 1.0
		and absf(float(stamp2["scale"]) - 1.0) < 0.01
		and float(stamp2["alpha"]) == 1.0)
	check("reveal card fades clean",
		float(stamp3["alpha"]) < 0.05)
	# Reduce motion settles the capture ceremony: net
	# spin/shake/bounce, card stamp, prey thrash and
	# proud pop. Row-off pins above are the positive
	# control; arc, cinch, crouch, and fade still read.
	var calm_flight := MainScene.net_pose(0.30, true, true)
	var calm_struggle := MainScene.net_pose(1.20, true, true)
	var calm_failed := MainScene.net_pose(0.80, false, true)
	check("reduce motion settles net, cinch reads",
		float(calm_flight["spin"]) == 0.0
		and float(calm_struggle["shake"]) == 0.0
		and float(calm_struggle["cinch"]) > 0.2
		and float(calm_failed["bounce"]) == 0.0
		and float(calm_failed["alpha"]) < 0.6)
	var netted_calm_card := MainScene.reveal_card_pose(0.08, true)
	var netted_calm_card_end := MainScene.reveal_card_pose(1.75, true)
	check("reduce motion holds reveal card, fade reads",
		float(netted_calm_card["scale"]) == 1.0
		and float(netted_calm_card["rot"]) == 0.0
		and float(netted_calm_card["alpha"]) == 1.0
		and float(netted_calm_card_end["alpha"]) < 0.05)
	var calm_cap := Rig.capture_pose(1.20, true)
	var calm_rev := Rig.reveal_pose(0.40, true)
	check("reduce motion settles prey, crouch reads",
		float(calm_cap["shake"]) == 0.0
		and float(calm_cap["roll"]) == 0.0
		and float(calm_cap["lift"]) == 0.0
		and absf(float(calm_cap["squash"]) - 0.86) < 0.01
		and float(calm_rev["lift"]) == 0.0
		and float(calm_rev["yaw"]) == 0.0
		and float(calm_rev["squash"]) == 1.0)
	var rev_peak := 0.0
	for i in range(60):
		rev_peak = maxf(rev_peak, float(
			Rig.reveal_pose(float(i) * 0.02)["lift"]))
	check("reveal ceremony pop clears stills floor",
		rev_peak > 0.25
		and float(Rig.reveal_pose(99.0)["lift"]) == 0.0)
	check("net window shut when not ready",
		not bool(Body.net_window_spec(false, 3)["visible"]))
	var win_calm := Body.net_window_spec(true, 3)
	var win_last := Body.net_window_spec(true, 1)
	check("net window urgency climbs as stun ends",
		bool(win_calm["visible"])
		and float(win_last["urgency"]) > float(win_calm["urgency"])
		and float(win_last["pulse_hz"]) > float(win_calm["pulse_hz"])
		and win_last["color"].g < win_calm["color"].g)
	var prey2 := Body.build(Creatures.starter("gale", Vector2i.ZERO))
	root.add_child(prey2)
	check("net window hidden until earned",
		not (_find(prey2, "NetWindowTell") as Node3D).visible)
	Body.apply_net_window(prey2, true, 1)
	check("net window shows on ready prey",
		(_find(prey2, "NetWindowTell") as Node3D).visible
		and float((_find(prey2, "NetWindowTell") as Node3D)
			.get_meta("urgency")) == 1.0)
	prey2.call("_process", 1.0 / 60.0)
	Body.apply_net_window(prey2, false, 0)
	check("net window clears when window shuts",
		not (_find(prey2, "NetWindowTell") as Node3D).visible)
	prey2.call("play_reveal_ceremony")
	var rev_seen := false
	for i in range(60):
		prey2.call("_process", 1.0 / 60.0)
		if (_find(prey2, "VictoryTell") as Node3D).visible:
			rev_seen = true
	check("reveal ceremony motes orbit the pop", rev_seen)
	root.remove_child(prey2)
	prey2.free()
	# Signature beats: all 21, one grammar, distinct shapes.
	var sig_names: Array = []
	var sig_shapes := {}
	var sig_families := {}
	var sig_all_fit := true
	var sig_apex := 0
	var sig_forbidden := 0
	for pair in Bloodlines.SIGNATURES:
		var entry: Dictionary = Bloodlines.SIGNATURES[pair]
		var sig_name := String(entry["name"])
		sig_names.append(sig_name)
		var spec := Rig.signature_beat_spec(sig_name)
		if spec.is_empty() or float(spec["dur"]) > 0.85 \
				or float(spec["dur"]) <= 0.0 \
				or int(spec["motes"]) < 5 \
				or int(spec["motes"]) > 14:
			sig_all_fit = false
		sig_shapes[String(spec.get("shape", ""))] = true
		sig_families[String(spec.get("family", ""))] = true
		if bool(spec.get("apex", false)):
			sig_apex += 1
		if bool(spec.get("forbidden", false)):
			sig_forbidden += 1
		if bool(spec.get("forbidden", false)) != bool(entry["forbidden"]):
			sig_all_fit = false
	check("all 21 signatures have a beat", sig_names.size() == 21)
	check("signature beats fit step clock and mote budget",
		sig_all_fit)
	check("signature shapes distinct, color never alone",
		sig_shapes.size() == 21 and not sig_shapes.has(""))
	check("signature families grouped",
		sig_families.size() >= 4)
	check("apex six and forbidden three in beat table",
		sig_apex == 6 and sig_forbidden == 3)
	check("junk signature has no beat",
		Rig.signature_beat_spec("Nope").is_empty()
		and float(Rig.signature_beat_pose("Nope", 0.2)["ring"]) == 0.0)
	var ring_peak := 0.0
	var crown_peak := 0.0
	for i in range(90):
		var sp := Rig.signature_beat_pose("Tar Pit",
			float(i) * 0.01)
		ring_peak = maxf(ring_peak, float(sp["ring"]))
		crown_peak = maxf(crown_peak, float(sp["crown"]))
	check("forbidden beat flares ring and glints crown",
		ring_peak > 0.95 and crown_peak > 0.95)
	check("signature beat lands back at rest",
		float(Rig.signature_beat_pose("Tar Pit", 5.0)["ring"]) == 0.0
		and float(Rig.signature_beat_pose("Everburn", -1.0)["ring"]) == 0.0)
	var rider_lean := absf(float(Rig.signature_beat_pose(
		"Wildfire", 0.275)["lean"]))
	var tile_squash := float(Rig.signature_beat_pose(
		"World-Root", 0.35)["squash"])
	var move_lift := float(Rig.signature_beat_pose(
		"Seedstorm", 0.4)["lift"])
	check("family poses separate rider tile move",
		rider_lean > 0.15 and tile_squash < 0.92
		and move_lift > 0.10)
	# Built forbidden body: crown glints, ring flares, restores.
	var forb := Creatures.starter("kiln", Vector2i.ZERO)
	forb["second"] = "fang"
	var forb_body := Body.build(forb)
	root.add_child(forb_body)
	var forb_ring := _find(forb_body, "SignatureRing") as Node3D
	var forb_crown := _find(forb_body, "ForbiddenCrown") as Node3D
	check("forbidden body wears ring and crown",
		forb_ring != null and forb_crown != null)
	forb_body.call("play_signature", "Blood Furnace")
	var flare_seen := 0.0
	var glint_seen := 0.0
	for i in range(90):
		forb_body.call("_process", 1.0 / 60.0)
		flare_seen = maxf(flare_seen, forb_ring.scale.x)
		glint_seen = maxf(glint_seen, forb_crown.scale.x)
	check("forbidden beat flares ring and crown on body",
		flare_seen > 1.35 and glint_seen > 1.25)
	check("signature ring restores after beat",
		absf(forb_ring.scale.x - 1.0) < 0.08)
	root.remove_child(forb_body)
	forb_body.free()
	# Apex body wears both rings.
	var thunder_creature := Creatures.starter("gale", Vector2i.ZERO)
	thunder_creature["second"] = "gale"
	var apex_body := Body.build(thunder_creature)
	root.add_child(apex_body)
	check("apex body wears double ring",
		_find(apex_body, "SignatureRing") != null
		and _find(apex_body, "SignatureRing2") != null)
	root.remove_child(apex_body)
	apex_body.free()
	# Signature beat pays Reduce motion: body stills in
	# every family, ring and crown rest at worn size with
	# no spin; envelopes keep timing so the beat reads.
	# Row-off poses above are the positive control.
	var sig_still := true
	for sig_case in [["Wildfire", 0.275],
			["World-Root", 0.35], ["Seedstorm", 0.4],
			["Immovable", 0.35], ["Tar Pit", 0.4]]:
		var sp := Rig.signature_beat_pose(
			String(sig_case[0]), float(sig_case[1]), true)
		if float(sp["lift"]) != 0.0 \
				or float(sp["lean"]) != 0.0 \
				or float(sp["yaw"]) != 0.0 \
				or float(sp["squash"]) != 1.0 \
				or float(sp["ring"]) <= 0.5:
			sig_still = false
	check("signature beat stills under reduce motion",
		sig_still)
	check("forbidden crown envelope keeps timing reduced",
		float(Rig.signature_beat_pose("Tar Pit", 0.4,
			true)["crown"]) > 0.5)
	var saved_sig_reduce: bool = \
		SettingsLive.res().reduce_motion
	SettingsLive.res().reduce_motion = true
	var still_body := Body.build(forb)
	root.add_child(still_body)
	var still_ring := _find(still_body,
		"SignatureRing") as Node3D
	var still_crown := _find(still_body,
		"ForbiddenCrown") as Node3D
	still_body.call("play_signature", "Blood Furnace")
	var still_flare := 0.0
	var still_glint := 0.0
	var still_spin := 0.0
	for i in range(90):
		still_body.call("_process", 1.0 / 60.0)
		still_flare = maxf(still_flare, still_ring.scale.x)
		still_glint = maxf(still_glint, still_crown.scale.x)
		still_spin = maxf(still_spin,
			absf(still_ring.rotation.y)
				+ absf(still_crown.rotation.y))
	check("reduced beat ring and crown rest unspun",
		still_flare < 1.08 and still_glint < 1.08
			and still_spin == 0.0)
	SettingsLive.res().reduce_motion = saved_sig_reduce
	root.remove_child(still_body)
	still_body.free()
	# Word floaters off the field in main.
	var main_source := FileAccess.get_file_as_string(
		"res://main.gd")
	check("no crit word floater", not main_source.contains("\"CRIT\""))
	check("no poise broken word floater",
		not main_source.contains("\"POISE BROKEN\""))
	check("no down word floater", not main_source.contains("\"DOWN\""))
	check("netted word lives on reveal card only",
		main_source.contains("CaptureRevealCard"))
	check("no net failed word floater",
		not main_source.contains("\"NET FAILED\""))
	check("no signature word floater",
		not main_source.contains("_floater(body.position + Vector3(0, 0.85, 0), sig_name"))
	# Slice 8 UI motion: press settle, panel stamp, card
	# flip slide, bond feed, merge accent. Pure poses land
	# back at exact rest and never block input.
	var ui_press_mid := UiMotion.press_pose(UiMotion.PRESS_TIME * 0.5)
	check("press dips and sinks mid settle",
		float(ui_press_mid["scale"]) < 0.98
		and float(ui_press_mid["sink"]) > 1.0)
	check("press rests exact at both ends",
		float(UiMotion.press_pose(-1.0)["scale"]) == 1.0
		and float(UiMotion.press_pose(9.0)["scale"]) == 1.0
		and float(UiMotion.press_pose(9.0)["sink"]) == 0.0)
	var panel_stamp0 := UiMotion.stamp_pose(0.0)
	var panel_stamp_end := UiMotion.stamp_pose(9.0)
	check("stamp arrives oversized and tilted",
		float(panel_stamp0["scale"]) > 1.1
		and float(panel_stamp0["alpha"]) == 0.0
		and float(panel_stamp0["tilt"]) < 0.0)
	check("stamp rests exact and opaque",
		float(panel_stamp_end["scale"]) == 1.0
		and float(panel_stamp_end["alpha"]) == 1.0
		and float(panel_stamp_end["tilt"]) == 0.0)
	var ui_card_next := UiMotion.card_pose(0.0, 1)
	var ui_card_prev := UiMotion.card_pose(0.0, -1)
	var ui_card_mid := UiMotion.card_pose(UiMotion.CARD_TIME * 0.5, 1)
	check("card slides from travel side both ways",
		float(ui_card_next["slide"]) > 40.0
		and float(ui_card_prev["slide"]) < -40.0)
	check("card flip never edge-on or invisible",
		float(ui_card_mid["scale_x"]) >= 0.7
		and float(ui_card_mid["alpha"]) > 0.3)
	check("card rests exact after slide",
		float(UiMotion.card_pose(9.0, 1)["slide"]) == 0.0
		and float(UiMotion.card_pose(9.0, -1)["scale_x"]) == 1.0)
	var ui_feed_mid := UiMotion.feed_pose(UiMotion.FEED_TIME * 0.5)
	check("feed hop and hearts peak mid beat",
		float(ui_feed_mid["hop"]) > 0.15
		and float(ui_feed_mid["heart_alpha"]) > 0.9
		and float(ui_feed_mid["heart_y"]) > 0.3)
	check("feed rests clean outside beat",
		float(UiMotion.feed_pose(-1.0)["heart_alpha"]) == 0.0
		and float(UiMotion.feed_pose(9.0)["hop"]) == 0.0)
	# Reduce motion settles card, feed, and the roster
	# turntable like every other UI pose. Positive
	# control above: with the row off all three move.
	var saved_reduce: bool = SettingsLive.res().reduce_motion
	SettingsLive.res().reduce_motion = true
	var calm_net_card := UiMotion.card_pose(0.0, 1)
	var calm_feed := UiMotion.feed_pose(
		UiMotion.FEED_TIME * 0.5)
	check("reduce motion settles card flip",
		float(calm_net_card["slide"]) == 0.0
		and float(calm_net_card["scale_x"]) == 1.0
		and float(calm_net_card["alpha"]) == 1.0)
	check("reduce motion settles feed, hearts still read",
		float(calm_feed["hop"]) == 0.0
		and float(calm_feed["heart_y"]) == 0.0
		and float(calm_feed["heart_scale"]) == 1.0
		and float(calm_feed["heart_alpha"]) > 0.9)
	check("reduce motion stills idle turntable",
		UiMotion.idle_turn_rate() == 0.0)
	SettingsLive.res().reduce_motion = false
	check("turntable turns with reduce motion off",
		UiMotion.idle_turn_rate() > 0.0)
	SettingsLive.res().reduce_motion = saved_reduce
	var forb_accent := UiMotion.merge_accent(true, false)
	var apex_accent := UiMotion.merge_accent(false, true)
	var plain_accent := UiMotion.merge_accent(false, false)
	check("forbidden merge golds hardest",
		float(forb_accent["gold"]) == 1.0
		and float(forb_accent["flare"])
		> float(apex_accent["flare"])
		and float(apex_accent["flare"])
		> float(plain_accent["flare"]))
	check("merge accent rings and motes bounded",
		int(forb_accent["rings"]) == 2
		and int(plain_accent["rings"]) == 1
		and int(forb_accent["motes"]) <= 24)
	# Built button wears press settle, idempotent attach.
	var probe_btn := Button.new()
	probe_btn.text = "Probe"
	root.add_child(probe_btn)
	ButtonStyle.apply(probe_btn)
	ButtonStyle.apply(probe_btn)
	check("button style attaches press settle once",
		probe_btn.has_meta("ui_motion_press"))
	root.remove_child(probe_btn)
	probe_btn.free()
	# Lab and roster wiring present, preview stays instant:
	# merge beat hooks reveal only, card motion on arrows.
	var lab_source := FileAccess.get_file_as_string(
		"res://fusion_lab.gd")
	check("lab merge stamp and feed hearts wired",
		lab_source.contains("MergeStamp")
		and lab_source.contains("FeedHeart")
		and lab_source.contains("merge_accent"))
	var roster_source := FileAccess.get_file_as_string(
		"res://roster.gd")
	# Card swipe spin pays Sensitivity through real
	# input events: same drag turns twice as far at 2
	# as at 1 (flat 0.012 was dead to the row there).
	var saved_sens: float = SettingsLive.res().sensitivity
	var swipe = RosterScene.new()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(100.0, 0.0)
	SettingsLive.res().sensitivity = 1.0
	swipe._unhandled_input(press)
	swipe._unhandled_input(drag)
	var spin_one: float = swipe._card_spin
	swipe._card_spin = 0.0
	SettingsLive.res().sensitivity = 2.0
	swipe._unhandled_input(drag)
	check("card swipe spin pays sensitivity",
		absf(spin_one - 1.2) < 0.001
		and absf(swipe._card_spin - 2.4) < 0.001)
	SettingsLive.res().sensitivity = saved_sens
	swipe.free()
	check("roster card motion wired both arrows",
		roster_source.contains("_start_card_motion(-1)")
		and roster_source.contains("_start_card_motion(1)"))
	# Card window framing: wing span shrinks most, plinth
	# inside window both orientations, junk plan safe.
	var wing_wide := RosterScene.frame_pose(true, "wings", "tailwind")
	var plain_wide := RosterScene.frame_pose(true, "blast_hop", "smoke_veil")
	var wing_tall := RosterScene.frame_pose(false, "wings", "tailwind")
	check("wings frame smaller than plain plan",
		float(wing_wide["body_scale"])
		< float(plain_wide["body_scale"]) - 0.1)
	# Landscape canvas is shorter, so the body scales up
	# to fill the centered card window like portrait.
	check("landscape body fills window like portrait",
		float(wing_wide["body_scale"])
		> float(wing_tall["body_scale"])
		and float(wing_wide["plinth_scale"])
		> float(wing_tall["plinth_scale"]))
	check("plinth scale leaves window margin both ways",
		float(wing_wide["plinth_scale"]) <= 1.10
		and float(RosterScene.frame_pose(false, "", "")["plinth_scale"]) <= 0.90)
	check("slither and mark tail earn shrink",
		float(RosterScene.frame_pose(true, "slither", "siphon")["body_scale"])
		< float(plain_wide["body_scale"])
		and float(RosterScene.frame_pose(true, "pounce", "mark")["body_scale"])
		< float(RosterScene.frame_pose(true, "pounce", "")["body_scale"]))
	check("junk plan frames generic centered",
		float(RosterScene.frame_pose(true, "nonsense", "junk")["root_x"]) == 0.0
		and float(RosterScene.frame_pose(false, "", "")["cam_h"]) == 0.0
		and float(RosterScene.frame_pose(true, "wings", "tailwind")["cam_h"]) == 0.0)
	# Card sub line fit: the longest worker words shrink
	# to their zone whole, short words keep full size.
	var long_sub := "Crag Turtle Shell · bond 0/3 · " \
		+ "Guard and Hunt, hungry, half work"
	var fitted := RosterScene.fit_font_size(long_sub, 20, 384.0)
	check("long card sub line fits its zone whole",
		fitted >= 8 and fitted < 20
		and ThemeDB.fallback_font.get_string_size(long_sub,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x <= 384.0)
	var fitted_wide := RosterScene.fit_font_size(long_sub, 14, 261.6)
	check("long card sub line fits landscape zone whole",
		fitted_wide >= 8
		and ThemeDB.fallback_font.get_string_size(long_sub,
			HORIZONTAL_ALIGNMENT_LEFT, -1, fitted_wide).x <= 261.6)
	check("short card sub line keeps full size",
		RosterScene.fit_font_size("Kiln · bond 0/3 · marching",
			20, 384.0) == 20)
	# Dressing gaps: greet stagger, banner arrival, ally
	# answer reads, painted capture frame, feather taper.
	check("greet staggers and rests exact",
		float(UiMotion.greet_pose(0.0, 2)["alpha"]) == 0.0
		and float(UiMotion.greet_pose(9.0, 2)["alpha"]) == 1.0
		and float(UiMotion.greet_pose(9.0, 2)["rise"]) == 0.0)
	# Greet is parked with evidence, not wired: its title
	# medallions are gone and the pinned plate gains no
	# motion to feed it. The note and the absent caller
	# are the pin; a silent rewire or a dropped note fails.
	var greet_title := FileAccess.get_file_as_string(
		"res://title.gd")
	var greet_motion := FileAccess.get_file_as_string(
		"res://src/ui_motion.gd")
	check("greet parked, title carries no greet caller",
		not greet_title.contains("UiMotion.greet")
		and greet_motion.contains("Parked 2026-12-25")
		and greet_motion.contains("banner_in"))
	check("banner drops in and rests exact",
		float(UiMotion.banner_pose(0.0)["drop"]) < 0.0
		and float(UiMotion.banner_pose(9.0)["drop"]) == 0.0
		and float(UiMotion.banner_pose(9.0)["alpha"]) == 1.0)
	var alpha_pose := Rig.ally_answer_pose(
		"alpha", 0.3, 0.6)
	var counter_pose := Rig.ally_answer_pose(
		"counterbite", 0.3, -0.6)
	check("alpha heads turn, counterbite snaps",
		float(alpha_pose["head_yaw"]) > 0.4
		and float(counter_pose["head_yaw"]) < -0.4
		and float(counter_pose["head_pitch"])
		< float(alpha_pose["head_pitch"]))
	check("ally answer junk and rest are calm",
		float(Rig.ally_answer_pose(
			"junk", 0.3, 0.6)["head_yaw"]) == 0.0
		and float(Rig.ally_answer_pose(
			"alpha", 9.0, 0.6)["head_yaw"]) == 0.0)
	check("answer yaw faces the point, clamped",
		absf(Rig.answer_yaw(Vector3.ZERO,
			Vector3(1, 0, 0), 0.0)) < 0.01
		and Rig.answer_yaw(Vector3.ZERO,
			Vector3(-1, 0, 0), 0.0) <= 0.85)
	var dressing_main := FileAccess.get_file_as_string(
		"res://main.gd")
	var body_source := FileAccess.get_file_as_string(
		"res://src/creature_body.gd")
	check("wing feathers layered taper",
		body_source.contains("range(4)")
		and body_source.contains("0.34 + 0.11"))
	var title_source := FileAccess.get_file_as_string(
		"res://title.gd")
	var expedition_source := FileAccess.get_file_as_string(
		"res://expedition.gd")
	print("RESULT animation %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
