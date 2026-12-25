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
	print("RESULT animation %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
