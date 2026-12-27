extends SceneTree
## Farm life pins: chore cycles phased with bite, hens
## peck scratch look, crop stages readable, pond and
## smoke and ember honest, wheel eases to truth, day
## light warms at the ends. Motion means work is really
## queued; every check here guards that sentence.

const FarmLife = preload("res://src/farm_life.gd")
const Rig = preload("res://src/creature_rig.gd")
const FarmScene = preload("res://homestead.gd")
const Palette = preload("res://src/palette.gd")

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


func _run() -> void:
	# Field sub-beats rotate till, sow, harvest, each
	# with its own shape and a bite moment.
	var beats := {}
	var till_bite := 0.0
	var till_lift_lean := -1.0
	for i in range(240):
		var pose := Rig.chore_pose("farm", float(i) * 0.04, 0.0)
		beats[String(pose["sub_beat"])] = true
		if String(pose["sub_beat"]) == "till":
			till_bite = maxf(till_bite, float(pose["bite"]))
			till_lift_lean = maxf(till_lift_lean,
				float(pose["lean"]))
	check("field work rotates till sow harvest",
		beats.has("till") and beats.has("sow")
		and beats.has("harvest"))
	check("till anticipates then bites",
		till_lift_lean > 0.05 and till_bite > 0.9)
	# Every chore carries socket channels, bounded.
	var bounded := true
	var channels := true
	for job in ["farm", "water_brew", "mill", "cook",
			"haul_mine", "guard_hunt", "coop", "idle",
			"rest"]:
		for i in range(200):
			var pose := Rig.chore_pose(job,
				float(i) * 0.11, 1.3)
			if (pose["offset"] as Vector3).length() > 0.75 \
					or absf(float(pose["lean"])) > 0.45 \
					or absf(float(pose["head_pitch"])) > 0.6 \
					or float(pose["squash"]) < 0.85 \
					or float(pose["squash"]) > 1.1:
				bounded = false
			for key in ["head_pitch", "head_yaw", "tail_yaw",
					"tail_pitch", "limb_swing", "squash",
					"bite", "spray", "prop_swing"]:
				if not pose.has(key):
					channels = false
	check("every chore stays bounded at its spot", bounded)
	check("every chore carries socket channels", channels)
	# Water sprays while pouring, rest settles low,
	# idle wanders, guard head scans wider than body.
	var spray_peak := 0.0
	for i in range(120):
		spray_peak = maxf(spray_peak, float(
			Rig.chore_pose("water_brew",
				float(i) * 0.1, 0.0)["spray"]))
	check("watering spray arcs while pouring", spray_peak > 0.9)
	var rest := Rig.chore_pose("rest", 1.0, 0.0)
	check("rest settles low and calm",
		float(rest["squash"]) < 0.97
		and float(rest["head_pitch"]) < -0.15)
	var idle_a := Rig.chore_pose("idle", 0.0, 0.0)
	var idle_b := Rig.chore_pose("idle", 4.5, 0.0)
	check("idle wanders its oval",
		(idle_a["offset"] as Vector3).distance_to(
			idle_b["offset"] as Vector3) > 0.25)
	var guard_head := 0.0
	var guard_body := 0.0
	for i in range(200):
		var pose := Rig.chore_pose("guard_hunt",
			float(i) * 0.1, 0.0)
		guard_head = maxf(guard_head,
			absf(float(pose["head_yaw"])))
		guard_body = maxf(guard_body,
			absf(float(pose["turn"])))
	check("guard head scans wider than body",
		guard_head > guard_body)
	# Honest effective job: station workers only work
	# while their queue holds something.
	check("miller rests on empty queue",
		FarmLife.effective_job("mill", 0, 3) == "rest"
		and FarmLife.effective_job("mill", 2, 0) == "mill")
	check("cook idles on empty queue",
		FarmLife.effective_job("cook", 3, 0) == "idle"
		and FarmLife.effective_job("cook", 0, 1) == "cook")
	check("field and guard always keep their ground",
		FarmLife.effective_job("farm", 0, 0) == "farm"
		and FarmLife.effective_job("guard_hunt", 0, 0)
		== "guard_hunt")
	# Worker spots match the zones, none on a plot.
	var spots_ok := true
	for job in ["farm", "water_brew", "mill", "cook",
			"haul_mine", "guard_hunt", "coop"]:
		var spot := FarmLife.worker_spot(job)
		if spot.x > -9.2 and spot.x < -0.9 \
				and spot.z > -3.2 and spot.z < 5.1:
			spots_ok = false
	check("no worker spot sits on the fields", spots_ok)
	check("miller stands at the mill, cook at the oven",
		FarmLife.worker_spot("mill").distance_to(
			Vector3(5.8, 0, -3.2)) < 2.0
		and FarmLife.worker_spot("cook").distance_to(
			Vector3(5.8, 0, -0.6)) < 2.0)
	# Hens: peck, scratch both feet, look with flicks.
	var scratch_peak := 0.0
	var sides := {}
	var flick_peak := 0.0
	for i in range(300):
		var hen := FarmScene.hen_pose(float(i) * 0.04, 0.0)
		scratch_peak = maxf(scratch_peak,
			float(hen["scratch"]))
		if float(hen["scratch"]) > 0.3:
			sides[float(hen["scratch_side"])] = true
		flick_peak = maxf(flick_peak,
			float(hen["tail_flick"]))
	check("hens scratch after pecking", scratch_peak > 0.7)
	check("hens scratch with both feet",
		sides.has(1.0) and sides.has(-1.0))
	check("hens look around with tail flicks",
		flick_peak > 0.4)
	# Crop stages: four silhouettes, heights climb,
	# colors name the crop at ready.
	check("crop stages split by growth",
		FarmLife.crop_stage("growing", 0.1) == "sprout"
		and FarmLife.crop_stage("growing", 0.5) == "growing"
		and FarmLife.crop_stage("growing", 0.8) == "tall"
		and FarmLife.crop_stage("ready", 1.0) == "ready"
		and FarmLife.crop_stage("bare", 0.0) == "none")
	check("crop heights climb with stage",
		FarmLife.crop_height("sprout", 0.15)
		< FarmLife.crop_height("growing", 0.5)
		and FarmLife.crop_height("growing", 0.5)
		< FarmLife.crop_height("tall", 0.8)
		and FarmLife.crop_height("tall", 0.8)
		< FarmLife.crop_height("ready", 1.0))
	check("ready crops wear their own color",
		FarmLife.crop_color("wheat", "ready")
		!= FarmLife.crop_color("turnip", "ready")
		and FarmLife.crop_color("turnip", "ready")
		!= FarmLife.crop_color("ember_pepper", "ready"))
	check("sprouts are green whatever the crop",
		FarmLife.crop_color("wheat", "sprout")
		== FarmLife.crop_color("ember_pepper", "sprout"))
	var sway_peak := 0.0
	for i in range(120):
		sway_peak = maxf(sway_peak, absf(
			FarmLife.crop_sway(float(i) * 0.1, 0.7, "ready")))
	check("ready crops sway, bounded",
		sway_peak > 0.06 and sway_peak < 0.2)
	# Pond ripples grow and fade, staggered.
	var young := FarmLife.ripple_pose(0.0, 0)
	var old := FarmLife.ripple_pose(0.0, 2)
	check("ripples stagger young and old",
		float(young["radius"]) != float(old["radius"])
		and float(young["radius"]) < 1.35
		and float(old["radius"]) < 1.35)
	# Smoke is born at the chimney and rises fading.
	var born := FarmLife.smoke_pose(0.0, 0, 4)
	var risen := FarmLife.smoke_pose(1.2, 0, 4)
	check("smoke born at the chimney top",
		(born["pos"] as Vector3).distance_to(
			FarmLife.SMOKE_ORIGIN) < 0.35)
	check("smoke rises grows and drifts",
		(risen["pos"] as Vector3).y
		> (born["pos"] as Vector3).y
		and float(risen["scale"]) > float(born["scale"]))
	check("chimney sits over the oven",
		absf(FarmLife.SMOKE_ORIGIN.x - 5.8) < 0.1
		and absf(FarmLife.SMOKE_ORIGIN.z + 0.6) < 0.1)
	# Ember only while cooking, breathing.
	check("ember dark on empty oven",
		FarmLife.ember_energy(1.0, false) == 0.0)
	var ember_a := FarmLife.ember_energy(0.0, true)
	var ember_b := FarmLife.ember_energy(0.6, true)
	check("ember breathes while cooking",
		ember_a > 0.8 and ember_b > 0.8
		and absf(ember_a - ember_b) > 0.1)
	# Wheel eases toward truth both ways.
	var spun := FarmLife.wheel_speed(0.0, true, 1.0)
	var settled := FarmLife.wheel_speed(1.5, false, 1.0)
	check("wheel spins up and settles down",
		spun > 0.8 and spun <= 1.5
		and settled < 0.7 and settled >= 0.0)
	# Reduce motion settles the farm's ambient life:
	# UI, weather air, and creature bob already read
	# the row, but crops kept swaying, ripples kept
	# growing, smoke kept rising, and the ember kept
	# breathing under it. Settled poses hold still
	# across time and still read (smoke present,
	# ember lit while cooking); the unreduced poses
	# above are the positive controls.
	check("reduce motion settles farm ambient life",
		FarmLife.crop_sway(0.0, 0.7, "ready", true) == 0.0
		and FarmLife.crop_sway(2.3, 0.7, "ready", true) == 0.0
		and FarmLife.ripple_pose(0.0, 1, true)
			== FarmLife.ripple_pose(3.7, 1, true)
		and FarmLife.smoke_pose(0.0, 1, 4, true)
			== FarmLife.smoke_pose(3.7, 1, 4, true)
		and float(FarmLife.smoke_pose(0.0, 1, 4, true)["alpha"])
			> 0.0
		and FarmLife.ember_energy(0.0, true, true)
			== FarmLife.ember_energy(2.9, true, true)
		and FarmLife.ember_energy(0.0, true, true) > 0.8
		and FarmLife.ember_energy(0.0, false, true) == 0.0
		and sway_peak > 0.06
		and absf(ember_a - ember_b) > 0.1)
	# Day light: midday is the palette row, ends warm
	# and low, dusk deepens.
	var noon := FarmLife.day_light(0.5)
	var dawn := FarmLife.day_light(0.0)
	var dusk := FarmLife.day_light(1.0)
	check("midday light is the palette farm row",
		(noon["sun"] as Color) == Palette.SUN_GOLD
		and absf(float(noon["warmth"])) < 0.01)
	check("dawn and dusk run warm and low",
		float(dawn["warmth"]) > 0.9
		and float(dusk["warmth"]) > 0.9
		and float(dawn["sun_pitch_deg"])
		> float(noon["sun_pitch_deg"]))
	check("dusk ambient deepens past dawn",
		float(dusk["ambient_energy"])
		<= float(dawn["ambient_energy"]))
	# Scene truth: workers carry props and chore state,
	# crops and ripples tracked, ember findable.
	var packed: PackedScene = load("res://homestead.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	for i in range(5):
		await process_frame
	scene.farm.inventory["wheat"] = 3
	scene.farm.inventory["flour"] = 2
	scene.farm.queue_recipe("flour")
	scene.farm.queue_recipe("bread")
	scene.farm.plots[0] = {"state": "growing",
		"crop": "wheat", "growth": 100.0,
		"watered": true, "unlocked": true}
	scene.farm.plots[1] = {"state": "ready",
		"crop": "ember_pepper", "growth": 1440.0,
		"watered": true, "unlocked": true}
	scene._assign_demo_workers()
	scene._rebuild_world()
	for i in range(5):
		await process_frame
	check("scene tracks crop stalks and ripples",
		scene._crop_stalks.size() == 12
		and scene._ripples.size() == 3)
	check("scene finds the ember glow",
		scene._ember_glow != null)
	check("smoke puffs ride the cooking oven",
		scene._smoke_puffs.size() == 4)
	var props := 0
	var chores := 0
	for entry in scene._worker_bodies:
		if entry.get("prop") != null:
			props += 1
		if String(entry["body"].call("chore_job")) != "":
			chores += 1
	check("workers carry props and chore state",
		props >= 4 and chores == scene._worker_bodies.size()
		and chores >= 5)
	var miller_ok := false
	for entry in scene._worker_bodies:
		if String(entry["job"]) == "mill":
			miller_ok = String(entry["effective"]) == "mill" \
				and (entry["home"] as Vector3).distance_to(
					Vector3(5.8, 0, -3.2)) < 2.0
	check("miller works at the mill while grain waits",
		miller_ok)
	scene.queue_free()
	await process_frame
	print("RESULT farm_life %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
