extends SceneTree
## Fusion gates: meal dominance, grafts, parts, stats, costs,
## lineage. Exact preview, no dice. Rules from docs/DESIGN.md.
## Run: godot --headless --fixed-fps 60 -s tests/test_fusion.gd

const Fusion = preload("res://src/fusion.gd")
const Creatures = preload("res://src/creatures.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Ambience = preload("res://src/ambience.gd")
const SettingsLive = preload("res://src/settings_live.gd")

var fails := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if ok:
		passes += 1
	else:
		fails += 1


func bonded(bloodline: String, id: String, tier: int = 1, second: String = "") -> Dictionary:
	var creature = Creatures.starter(bloodline, Vector2i.ZERO, id)
	creature["tier"] = tier
	creature["second"] = second
	creature["bond"] = 3
	return creature


func _init() -> void:
	# Meal decides who leads at same tier.
	var kiln = bonded("kiln", "k1")
	var shell = bonded("shell", "s1")
	var shell_leads := Fusion.preview(kiln, shell, {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1}})
	check("bread makes shell lead", bool(shell_leads["ok"]) and shell_leads["dominant_id"] == "s1")
	check("child tier up to 2", int(shell_leads["child"]["tier"]) == 2)
	check("child dominant shell, second kiln",
		shell_leads["child"]["dominant"] == "shell" and shell_leads["child"]["second"] == "kiln")
	check("kiln+shell signature Heat Sink", shell_leads["child"]["signature"] == "Heat Sink")
	check("kiln second grants burn immunity", shell_leads["child"]["immunity"] == "burn")
	var kiln_leads := Fusion.preview(kiln, shell, {
		"meal": "ember_pepper_skewer", "roster_size": 4,
		"inventory": {"ember_pepper_skewer": 1}})
	check("skewer makes kiln lead", bool(kiln_leads["ok"]) and kiln_leads["dominant_id"] == "k1")
	var wrong_meal := Fusion.preview(kiln, shell, {
		"meal": "omelet", "roster_size": 4, "inventory": {"omelet": 1}})
	check("wrong meal refused", not bool(wrong_meal["ok"]))

	# Stats: +20% all but speed on tier up, one stat from other.
	var strong_shell = bonded("shell", "s2")
	var fast_kiln = bonded("kiln", "k2")
	fast_kiln["stats"]["speed"] = 14
	var stat_child := Fusion.preview(fast_kiln, strong_shell, {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1}})
	check("tier up HP identity 77 to 92", int(stat_child["child"]["stats"]["hp"]) == 92)
	check("power taken from Kiln parent identity", int(stat_child["child"]["stats"]["power"]) == 32)
	check("one stat only, speed stays dominant", int(stat_child["child"]["stats"]["speed"]) == 10)

	# Bond gate and roster lock.
	var unbonded = bonded("kiln", "k3")
	unbonded["bond"] = 1
	var bond_result := Fusion.preview(unbonded, shell, {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1}})
	check("full bond required", not bool(bond_result["ok"]))
	var locked := Fusion.preview(kiln, shell, {
		"meal": "bread", "roster_size": 2, "inventory": {"bread": 1}})
	check("fusion locks at two creatures", not bool(locked["ok"]))

	# Graft: higher tier leads and keeps its tier, respec path.
	var tier3 = bonded("fang", "f3", 3, "mire")
	var tier1 = bonded("gale", "g1", 1)
	tier1["parts"]["limbs"] = "wings"
	var graft := Fusion.preview(tier1, tier3, {
		"meal": "roast_meat", "roster_size": 4, "inventory": {"roast_meat": 1},
		"second": "gale",
		"parts": {"head": "rend", "limbs": "wings", "hide": "blood_scent", "tail": "mark"}})
	check("graft higher tier leads", bool(graft["ok"]) and graft["dominant_id"] == "f3")
	check("graft keeps tier 3", int(graft["child"]["tier"]) == 3)
	check("graft child fang/gale Raptor", graft["child"]["signature"] == "Raptor")
	var graft_wrong_meal := Fusion.preview(tier1, tier3, {
		"meal": "omelet", "roster_size": 4, "inventory": {"omelet": 1}})
	check("graft meal must be leader favorite", not bool(graft_wrong_meal["ok"]))

	# Forbidden pair costs a Core. Kiln opposite Fang.
	var fang = bonded("fang", "f1")
	var forbidden := Fusion.preview(kiln, fang, {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1}})
	check("forbidden needs leader meal first", not bool(forbidden["ok"]))
	forbidden = Fusion.preview(kiln, fang, {
		"meal": "roast_meat", "roster_size": 4,
		"inventory": {"roast_meat": 1, "heirloom_core": 1}})
	check("forbidden pair Blood Furnace", bool(forbidden["ok"]) and forbidden["child"]["signature"] == "Blood Furnace")
	check("forbidden costs one core", int(forbidden["costs"].get("heirloom_core", 0)) == 1)
	var no_core := Fusion.preview(kiln, fang, {
		"meal": "roast_meat", "roster_size": 4, "inventory": {"roast_meat": 1}})
	check("missing core refused", not bool(no_core["ok"]))
	# First obtain only (DESIGN rule 10): a parent who
	# already carries the forbidden signature has paid
	# the Core, whichever side leads. Kiln leads here,
	# the Fang parent carries Blood Furnace, so the
	# same child costs no second Core.
	var kiln_lead = bonded("kiln", "k_lead", 2, "briar")
	var fang_carrier = bonded("fang", "f_carry", 2, "kiln")
	var carried := Fusion.preview(kiln_lead, fang_carrier, {
		"meal": "ember_pepper_skewer", "roster_size": 4,
		"second": "fang",
		"inventory": {"ember_pepper_skewer": 1}})
	check("forbidden already carried by other parent costs no core",
		bool(carried["ok"])
		and carried["child"]["signature"] == "Blood Furnace"
		and not carried["costs"].has("heirloom_core"))
	var carried_lead := Fusion.preview(kiln_lead, fang_carrier, {
		"meal": "roast_meat", "roster_size": 4, "second": "kiln",
		"inventory": {"roast_meat": 1}})
	check("forbidden carried by the leader costs no core",
		bool(carried_lead["ok"])
		and carried_lead["child"]["signature"] == "Blood Furnace"
		and not carried_lead["costs"].has("heirloom_core"))

	# Two tier 3s need a Catalyst. Two tier 4s cannot fuse.
	var t3a = bonded("kiln", "k_t3", 3, "shell")
	var t3b = bonded("gale", "g_t3", 3, "mire")
	var catalyst := Fusion.preview(t3a, t3b, {
		"meal": "ember_pepper_skewer", "roster_size": 4,
		"inventory": {"ember_pepper_skewer": 1, "pristine_catalyst": 1}})
	check("two tier 3s fuse to tier 4 with catalyst",
		bool(catalyst["ok"]) and int(catalyst["child"]["tier"]) == 4)
	check("catalyst in costs", int(catalyst["costs"].get("pristine_catalyst", 0)) == 1)
	var t4a = bonded("kiln", "k_t4", 4, "shell")
	var t4b = bonded("gale", "g_t4", 4, "mire")
	var capped := Fusion.preview(t4a, t4b, {
		"meal": "ember_pepper_skewer", "roster_size": 4,
		"inventory": {"ember_pepper_skewer": 1, "pristine_catalyst": 1}})
	check("two tier 4s cannot fuse", not bool(capped["ok"]))

	# Parts rules.
	var bad_parts := Fusion.preview(kiln, shell, {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1},
		"parts": {"head": "ember_lob", "limbs": "blast_hop", "hide": "char_skin", "tail": "smoke_veil"}})
	check("parts need two from dominant parent", not bool(bad_parts["ok"]))
	var foreign_part := Fusion.preview(kiln, shell, {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1},
		"parts": {"head": "ram", "limbs": "wings", "hide": "plating", "tail": "upheave"}})
	check("parts must come from parents", not bool(foreign_part["ok"]))

	# Trait keep, station warning, confirm and lineage.
	kiln["trait"] = "quickblood"
	shell["trait"] = "stonebelly"
	shell["assignment"] = "working"
	shell["assigned_job"] = "haul_mine"
	var warned := Fusion.preview(kiln, shell, {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1},
		"trait": "stonebelly", "staffed_jobs": []})
	check("trait kept from parent", bool(warned["ok"]) and warned["child"]["trait"] == "stonebelly")
	check("unstaffed station warned", warned["warnings"].size() == 1)
	var roster: Array = [kiln, shell, {"id": "spare_one"}, {"id": "spare_two"}]
	var inventory := {"bread": 1}
	var done := Fusion.confirm(roster, inventory, warned)
	check("confirm fuses", bool(done["ok"]))
	check("parents in codex, child on roster",
		done["codex"].size() == 2 and done["roster"].size() == 3)
	check("child lineage names parents", done["child"]["lineage"] == ["k1", "s1"])
	check("meal spent on confirm", int(inventory["bread"]) == 0)

	# Look genome truth (TODO 7): pattern bleed is the
	# second bloodline the body wears, so choosing the
	# other parent's second must move the genome word
	# with it; the default choice keeps the old word.
	var shell_gale = bonded("shell", "sg1", 1, "gale")
	var kiln_plain = bonded("kiln", "kp1")
	var gale_second := Fusion.preview(kiln_plain, shell_gale, {
		"meal": "ember_pepper_skewer", "roster_size": 4,
		"inventory": {"ember_pepper_skewer": 1},
		"second": "gale"})
	check("look pattern pays chosen second",
		bool(gale_second["ok"])
		and gale_second["child"]["second"] == "gale"
		and gale_second["child"]["look"]["pattern"] == "gale"
		and gale_second["child"]["look"]["iris"] == "gale")
	var shell_second := Fusion.preview(kiln_plain, shell_gale, {
		"meal": "ember_pepper_skewer", "roster_size": 4,
		"inventory": {"ember_pepper_skewer": 1}})
	check("look pattern default second unchanged",
		bool(shell_second["ok"])
		and shell_second["child"]["look"]["pattern"] == "shell")

	# Fusion lab scene loads in 3D.
	var scene = load("res://fusion_lab.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	# Reveal arpeggio pays the Music row (TODO 1): every
	# note music, second bloodline adds the high note,
	# junk accent reads the plain tone, delays ordered.
	var reveal_plain: Array = scene.reveal_notes(1046.0, false)
	var reveal_second: Array = scene.reveal_notes(NAN, true)
	var reveal_music := reveal_plain.size() == 6 \
		and reveal_second.size() == 7
	var reveal_delay := 0.0
	for note in reveal_second:
		reveal_music = reveal_music and bool(note["music"]) \
			and float(note["delay"]) >= reveal_delay
		reveal_delay = float(note["delay"])
	check("fusion reveal notes pay music row",
		reveal_music
		and float(reveal_second[5]["freq"]) == 1046.0
		and float(reveal_second[6]["freq"]) == 1318.0)
	check("fusion lab builds", scene._result.get("ok", false))
	check("fusion lab is 3D", scene is Node3D)
	var lab_cam: Camera3D = null
	for child in scene.get_children():
		if child is Camera3D:
			lab_cam = child
	check("lab camera pitches down at the stage",
		lab_cam != null and -lab_cam.global_transform.basis.z.y < -0.3)
	# Lab speaks in words, never ids (audit 21).
	check("lab status has no snake_case", not scene._status.text.contains("_"))
	# Layout truth (audit 18 remainder): lab orders ride the
	# bottom, the wide meal and parent buttons keep their
	# reference width against their edges.
	check("lab orders anchor to the bottom",
		scene._meal_btn.anchor_top == 1.0
		and scene._meal_btn.offset_left == 30.0
		and scene._meal_btn.offset_right == 350.0
		and scene._parent_b_btn.anchor_left == 1.0
		and scene._parent_b_btn.offset_right == -30.0)
	check("lab status rides above the orders and wraps",
		scene._status.anchor_top == 1.0
		and scene._status.anchor_right == 1.0
		and scene._status.autowrap_mode != TextServer.AUTOWRAP_OFF)
	check("lab meal button names the meal",
		scene._meal_btn.text.begins_with("Meal: ")
		and not scene._meal_btn.text.contains("_"))
	# Part picker (TODO 7): sockets are doors, not pictures.
	# Tap swaps that slot to the other parent's part in the
	# preview child; tap again swaps back. A combo the core
	# refuses still shows the chosen parts, so the player
	# can tap their way back instead of guessing.
	var socket_limbs: Button = scene.find_child(
		"Socket_limbs", true, false) as Button
	check("lab sockets are tappable part doors",
		socket_limbs != null
		and scene._status.text.contains("Tap a part"))
	var limbs_before := String(
		scene._result["child"]["parts"]["limbs"])
	if socket_limbs != null:
		socket_limbs.pressed.emit()
		await process_frame
		await process_frame
	check("tapping a part swaps it in the preview child",
		bool(scene._result.get("ok", false))
		and String(scene._result["child"]["parts"]["limbs"])
			!= limbs_before)
	socket_limbs = scene.find_child(
		"Socket_limbs", true, false) as Button
	if socket_limbs != null:
		socket_limbs.pressed.emit()
		await process_frame
		await process_frame
	check("tapping again swaps the part back",
		bool(scene._result.get("ok", false))
		and String(scene._result["child"]["parts"]["limbs"])
			== limbs_before)
	for slot in ["head", "hide"]:
		var socket: Button = scene.find_child(
			"Socket_" + slot, true, false) as Button
		if socket != null:
			socket.pressed.emit()
			await process_frame
			await process_frame
	var socket_head: Button = scene.find_child(
		"Socket_head", true, false) as Button
	check("refused combo shows chosen parts and the rule",
		not bool(scene._result.get("ok", true))
		and scene._status.text.contains(
			"at least two parts from the dominant parent")
		and socket_head != null
		and socket_head.text.contains("Ember Lob"))
	for slot in ["head", "hide"]:
		var socket: Button = scene.find_child(
			"Socket_" + slot, true, false) as Button
		if socket != null:
			socket.pressed.emit()
			await process_frame
			await process_frame
	check("tapping back recovers a legal preview",
		bool(scene._result.get("ok", false)))
	# Second and trait doors (TODO 7): core always took
	# both choices, the lab auto-picked them by meal side.
	# Give parent A a second bloodline so the other
	# parent offers two seconds; tap cycles, tap back.
	scene._parents[0]["second"] = "gale"
	scene._rebuild()
	await process_frame
	var second_door: Button = scene.find_child(
		"Choice_second", true, false) as Button
	var trait_door: Button = scene.find_child(
		"Choice_trait", true, false) as Button
	check("lab second and trait are tappable doors",
		second_door != null and trait_door != null
		and second_door.text == "Second: Kiln"
		and trait_door.text == "Trait: Stonebelly"
		and scene._status.text.contains("Tap Second or Trait"))
	if second_door != null:
		second_door.pressed.emit()
		await process_frame
		await process_frame
	check("tapping Second takes the other parent's second",
		bool(scene._result.get("ok", false))
		and String(scene._result["child"]["second"]) == "gale"
		and String(scene._result["child"]["immunity"]) == "shock")
	second_door = scene.find_child(
		"Choice_second", true, false) as Button
	if second_door != null:
		second_door.pressed.emit()
		await process_frame
		await process_frame
	check("tapping Second again cycles back",
		second_door != null
		and second_door.text == "Second: Kiln"
		and bool(scene._result.get("ok", false))
		and String(scene._result["child"]["second"]) == "kiln")
	# Trait cycles meal-side default, none, other parent.
	if trait_door != null:
		trait_door.pressed.emit()
		await process_frame
		await process_frame
	check("tapping Trait can keep no trait",
		bool(scene._result.get("ok", false))
		and String(scene._result["child"]["trait"]) == "")
	trait_door = scene.find_child(
		"Choice_trait", true, false) as Button
	if trait_door != null:
		trait_door.pressed.emit()
		await process_frame
		await process_frame
	check("tapping Trait again takes the other parent's",
		bool(scene._result.get("ok", false))
		and String(scene._result["child"]["trait"])
			== "quickblood")
	scene._parents[0]["second"] = ""
	scene._reset_parents()
	scene._rebuild()
	await process_frame
	# Settings door in the lab (TODO 1): same surface,
	# Close returns to the lab, Back saves like Close.
	var lab_settings: Button = null
	for control in scene.find_children("*", "Button",
			true, false):
		if control.text == "Settings":
			lab_settings = control
	check("lab carries Settings, panel hidden",
		lab_settings != null
		and not scene._settings_panel.visible)
	lab_settings.pressed.emit()
	check("lab Settings opens the one surface",
		scene._settings_panel.visible)
	scene._settings_panel.close()
	check("lab Settings close returns to lab",
		not scene._settings_panel.visible)
	lab_settings.pressed.emit()
	scene._settings_panel._frames.selected = \
		0 if scene._settings_res.frame_cap == 60 else 1
	var lab_cap: int = scene._settings_panel._frames \
		.get_selected_id()
	scene._notification(
		Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("lab Back saves Settings, stays in lab",
		not scene._settings_panel.visible
		and scene._settings_res.frame_cap == lab_cap
		and Engine.max_fps == lab_cap)
	Engine.max_fps = 30
	# Fusion reveal ceremony: pure timeline, then the real
	# confirmed fuse drives it to a held celebration.
	var saved_reduce: bool = SettingsLive.res().reduce_motion
	SettingsLive.res().reduce_motion = false
	var pose0: Dictionary = scene.reveal_pose(0.0)
	var pose_merge: Dictionary = scene.reveal_pose(1.5)
	var pose_pop: Dictionary = scene.reveal_pose(1.95)
	var pose_end: Dictionary = scene.reveal_pose(2.8)
	check("reveal starts neutral",
		float(pose0["parent_alpha"]) == 1.0
		and float(pose0["child_scale"]) == 1.0
		and String(pose0["phase"]) == "gather")
	check("reveal parents fade into the ring",
		float(pose_merge["parent_in"]) == 1.0
		and float(pose_merge["parent_alpha"]) == 0.0
		and float(pose_merge["ring_flare"]) > 0.9)
	check("reveal child gathers small then overshoots",
		float(pose_merge["child_scale"]) < 0.3
		and float(pose_pop["child_scale"]) > 1.0
		and float(pose_pop["child_lift"]) > 0.3
		and float(pose_pop["burst"]) > 0.0)
	check("reveal settles facing front, done",
		absf(float(pose_end["child_scale"]) - 1.0) < 0.001
		and absf(float(pose_end["child_spin"]) - TAU) < 0.001
		and String(pose_end["phase"]) == "done")
	# Reduce motion settles the ceremony: no step-in,
	# shrink, spin, hop, or burst at any beat, while the
	# parent fade and ring flare still read. Positive
	# control above: row off, all of it moves. Row state
	# on disk is whatever the player saved, so pin both.
	SettingsLive.res().reduce_motion = true
	var calm_merge: Dictionary = scene.reveal_pose(1.5)
	var calm_pop: Dictionary = scene.reveal_pose(1.95)
	check("reduce motion settles fusion reveal, fade reads",
		float(calm_merge["parent_in"]) == 0.0
		and float(calm_merge["parent_alpha"]) == 0.0
		and float(calm_merge["ring_flare"]) > 0.9
		and float(calm_merge["child_scale"]) == 1.0
		and float(calm_pop["child_scale"]) == 1.0
		and float(calm_pop["child_lift"]) == 0.0
		and float(calm_pop["child_spin"]) == 0.0
		and float(calm_pop["burst"]) == 0.0
		and String(calm_pop["phase"]) == "reveal")
	SettingsLive.res().reduce_motion = false
	check("fusion reveal moves with reduce motion off",
		float(scene.reveal_pose(1.95)["child_spin"]) > 1.0
		and float(scene.reveal_pose(1.95)["burst"]) > 0.0)
	SettingsLive.res().reduce_motion = saved_reduce
	scene._fuse()
	scene._fuse()
	check("confirmed fuse starts the ceremony, orders locked",
		scene._reveal_t >= 0.0 and scene._meal_btn.disabled)
	scene._process(1.6)
	check("ceremony names the child at the pop",
		scene._status.text.contains("joins the squad")
		and scene._name_label != null)
	scene._process(1.3)
	check("ceremony holds center stage, orders back",
		scene._celebrated and not scene._meal_btn.disabled
		and not scene._parent_bodies[0].visible)
	scene._end_celebration()
	check("next order clears to a fresh pair",
		not scene._celebrated and scene._parent_bodies[0].visible)
	# Lab words for the Core gate: preview names FORBIDDEN
	# and says why no Core is charged when a parent
	# already carries the signature.
	scene._parents = [kiln_lead, fang_carrier]
	scene._meal = "ember_pepper_skewer"
	scene._chosen_parts = {}
	scene._chosen_second = "fang"
	scene._second_picked = true
	scene._chosen_trait = ""
	scene._trait_picked = false
	scene._rebuild()
	await process_frame
	await process_frame
	check("lab preview names forbidden and the waived core",
		bool(scene._result.get("ok", false))
		and scene._status.text.contains("Blood Furnace signature FORBIDDEN")
		and scene._status.text.contains(
			"No Heirloom Core: a parent already carries it."))
	scene.queue_free()

	# Display names cover every id the player can meet.
	var ids_clean := true
	for meal in Bloodlines.FAVORITE_MEAL.values():
		ids_clean = ids_clean and not Bloodlines.display_name(meal).contains("_")
	for trait_id in Bloodlines.TRAITS:
		ids_clean = ids_clean and not Bloodlines.trait_line(trait_id).contains("_")
	for immunity in Bloodlines.IMMUNITY.values():
		ids_clean = ids_clean and not Bloodlines.display_name(immunity).contains("_")
	for job in Bloodlines.JOBS.values():
		ids_clean = ids_clean and not Bloodlines.display_name(job).contains("_")
	for part_id in Bloodlines.PARTS:
		ids_clean = ids_clean and not Bloodlines.display_name(part_id).contains("_")
	check("every meal/trait/immunity/job/part reads as words", ids_clean)
	check("unknown id title-cases", Bloodlines.display_name("some_new_thing") == "Some New Thing")
	var missing := Fusion.preview(bonded("kiln", "m1"), bonded("shell", "m2"), {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 0}})
	check("missing meal error in words",
		", ".join(missing["errors"]).contains("missing Bread"))

	# Lab ambience: the ring bubbles under play and shimmers
	# only while the staged preview can really fuse, so the
	# ear never promises a pair the ring would refuse.
	var lab_kinds := {}
	var lab_silent := 0
	for step in range(64):
		var note := Ambience.lab_note(step, true)
		if note.is_empty():
			lab_silent += 1
		else:
			lab_kinds[String(note["kind"])] = true
	check("legal preview bubbles and shimmers",
		lab_kinds.has("bubble") and lab_kinds.has("shimmer"))
	check("most lab ambience steps are silence",
		lab_silent > 32)
	var shimmer_lies := false
	for step in range(64):
		var note := Ambience.lab_note(step, false)
		if String(note.get("kind", "")) == "shimmer":
			shimmer_lies = true
	check("no shimmer for a refused preview", not shimmer_lies)
	check("lab ambience is deterministic and junk-safe",
		Ambience.lab_note(6, true) == Ambience.lab_note(6, true)
		and Ambience.lab_note(-1, true).is_empty())

	# Cost truth: have against need, missing named, meal first.
	# The lab prices a refused pair too, so the player learns
	# what to go get instead of only that something is short.
	var cost_rows := Fusion.cost_rows(
		{"bread": 1, "pristine_catalyst": 1},
		{"bread": 2, "pristine_catalyst": 0})
	check("cost rows keep preview order, meal first",
		cost_rows.size() == 2
		and String(cost_rows[0]["item"]) == "bread"
		and String(cost_rows[1]["item"]) == "pristine_catalyst")
	check("cost rows read have against need",
		int(cost_rows[0]["have"]) == 2
		and int(cost_rows[0]["need"]) == 1
		and not bool(cost_rows[0]["missing"])
		and int(cost_rows[1]["have"]) == 0
		and bool(cost_rows[1]["missing"]))
	check("cost line names the missing item in words",
		Fusion.cost_line({"bread": 1, "pristine_catalyst": 1},
			{"bread": 1}) == "Fuse costs, have/need: Bread 1/1; "
			+ "Pristine Catalyst 0/1 missing.")
	check("paid costs carry no missing word",
		not Fusion.cost_line({"bread": 1}, {"bread": 3})
			.contains("missing"))
	check("empty costs read as no line",
		Fusion.cost_line({}, {"bread": 1}) == ""
		and Fusion.cost_rows({}, {}).is_empty())
	check("junk counts clamp at zero, never negative have",
		int(Fusion.cost_rows({"bread": 1}, {"bread": -4})[0]["have"]) == 0)
	# A real tier 3 pair prices its catalyst through preview.
	var tier3_cost := Fusion.preview(bonded("kiln", "c1", 3),
		bonded("shell", "c2", 3), {
			"meal": "bread", "roster_size": 4,
			"inventory": {"bread": 1}})
	check("tier 3 pair cost line shows the missing catalyst",
		Fusion.cost_line(tier3_cost["costs"], {"bread": 1})
			.contains("Pristine Catalyst 0/1 missing"))
	# A knocked out parent cannot fuse until it wakes, and the
	# refusal names the reason in words the lab can show.
	var ko_parent = bonded("kiln", "ko1")
	ko_parent["ko_days"] = 1
	var ko_preview := Fusion.preview(ko_parent, bonded("shell", "ko2"), {
		"meal": "bread", "roster_size": 4, "inventory": {"bread": 1}})
	check("knocked out parent cannot fuse",
		not bool(ko_preview["ok"])
		and ", ".join(ko_preview["errors"]).contains("wakes tomorrow"))
	await process_frame

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
