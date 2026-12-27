extends SceneTree
## Slice 1 gates: matchup wheel, poise math, capture window,
## gambits, lock limits, knockout, clock. Numbers are the design
## doc's starting values, pinned so a balance change is a decision,
## not an accident. Run:
## godot --headless --fixed-fps 60 -s tests/test_battle_slice.gd

const Bloodlines = preload("res://src/bloodlines.gd")
const Battle = preload("res://src/battle.gd")
const Creatures = preload("res://src/creatures.gd")
const Clock = preload("res://src/clock.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const CreatureRig = preload("res://src/creature_rig.gd")
const UiSound = preload("res://src/ui_sound.gd")
const SettingsLive = preload("res://src/settings_live.gd")

var fails := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if ok:
		passes += 1
	else:
		fails += 1


func duel(attacker: String, defender: String) -> Dictionary:
	var battle = Battle.new()
	battle.setup([
		Creatures.starter(attacker, Vector2i(3, 2), "att"),
		Creatures.wild(defender, Vector2i(4, 2), _fixed_rng(), "def"),
	], 8, 6)
	battle.unit("def")["stats"] = Bloodlines.BASE_STATS.duplicate()
	var def := battle.unit("def")
	def["max_hp"] = 67
	def["hp"] = 67
	def["guard"] = 10
	def["poise_max"] = 42.0
	return {"battle": battle, "att": battle.unit("att"), "def": def}


func _fixed_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func _init() -> void:
	# Matchup wheel: beats next two, loses to previous two, even opposite.
	check("kiln beats briar", Bloodlines.matchup("kiln", "briar") == 1)
	check("kiln beats shell", Bloodlines.matchup("kiln", "shell") == 1)
	check("kiln even fang (opposite)", Bloodlines.matchup("kiln", "fang") == 0)
	check("kiln loses gale", Bloodlines.matchup("kiln", "gale") == -1)
	check("kiln loses mire", Bloodlines.matchup("kiln", "mire") == -1)
	check("mire beats kiln (wheel wraps)", Bloodlines.matchup("mire", "kiln") == 1)
	check("strong damage x1.25", Bloodlines.damage_mult("kiln", "briar") == 1.25)
	check("weak poise x0.7 capture math", Bloodlines.poise_mult("kiln", "mire") == 0.7)

	# Signatures: 21 pairs, forbidden are the opposites.
	check("21 signatures", Bloodlines.SIGNATURES.size() == 21)
	check("kiln+fang is Blood Furnace, forbidden",
		Bloodlines.signature_for("kiln", "fang")["name"] == "Blood Furnace"
		and Bloodlines.signature_for("fang", "kiln")["forbidden"])
	check("briar+gale forbidden", Bloodlines.signature_for("briar", "gale")["forbidden"])
	check("shell+mire forbidden", Bloodlines.signature_for("shell", "mire")["forbidden"])
	check("kiln apex Everburn", Bloodlines.signature_for("kiln", "kiln")["name"] == "Everburn")
	check("wild has no signature", Bloodlines.signature_for("kiln", "").is_empty())
	check("mire second grants poison immunity", Bloodlines.immunity_for("mire") == "poison")

	# Poise math at base stats, capture tune: 2 strong, 2 neutral, 3 weak hits.
	var strong := duel("kiln", "shell")
	strong["battle"].head_attack("att", "def", {"no_crit": true})
	var broke2: Dictionary = strong["battle"].head_attack("att", "def", {"no_crit": true})
	check("strong head breaks poise in 2", bool(broke2["broke"]))
	check("filling hit cannot kill", int(strong["def"]["hp"]) >= 1)
	check("broken wild stunned two turns", int(strong["def"]["stun_turns"]) == 2)

	var neutral := duel("shell", "fang") # shell even with fang... ram is shell type
	# Ram reach 1, adjacent already. Shell vs fang is strong on the
	# wheel, so use gale vs shell (weak) and kiln vs fang (even).
	neutral = duel("kiln", "fang")
	neutral["battle"].head_attack("att", "def", {"no_crit": true})
	var broke3: Dictionary = neutral["battle"].head_attack("att", "def", {"no_crit": true})
	check("neutral head breaks poise in 2", bool(broke3["broke"]))

	var weak := duel("gale", "shell")
	var broke_at := 0
	for i in range(1, 8):
		var hit: Dictionary = weak["battle"].head_attack("att", "def", {"no_crit": true})
		if bool(hit["broke"]):
			broke_at = i
			break
	check("weak head breaks poise in 3", broke_at == 3)
	check("weak attacker did not kill first", int(weak["def"]["hp"]) >= 1)

	# Damage: Ember power lean 27, guard 10. Neutral 17, strong 23, weak 8.
	var dmg_neutral := duel("kiln", "fang")
	check("neutral damage 22", dmg_neutral["battle"].damage_preview(dmg_neutral["att"], dmg_neutral["def"]) == 22)
	var dmg_strong := duel("kiln", "briar")
	check("strong damage 30", dmg_strong["battle"].damage_preview(dmg_strong["att"], dmg_strong["def"]) == 30)
	var dmg_weak := duel("gale", "fang")
	check("weak damage 7", dmg_weak["battle"].damage_preview(dmg_weak["att"], dmg_weak["def"]) == 7)
	var dmg_plating := duel("gale", "shell")
	check("weak into frontal plating damage 3", dmg_plating["battle"].damage_preview(dmg_plating["att"], dmg_plating["def"]) == 3)

	# Capture: net only into the stun window, sure thing, spends a net.
	var cap := duel("kiln", "shell")
	var early: Dictionary = cap["battle"].throw_net("att", "def")
	check("net refused before poise break", not bool(early["ok"]))
	cap["battle"].head_attack("att", "def", {"no_crit": true})
	cap["battle"].head_attack("att", "def", {"no_crit": true})
	var nets_before: int = cap["battle"].nets
	var netted: Dictionary = cap["battle"].throw_net("att", "def")
	check("net captures stunned wild", bool(netted["ok"]) and bool(cap["def"]["captured"]))
	check("net spent", cap["battle"].nets == nets_before - 1)

	# CT: shift_ct goes negative, floored at -50. Shock lands once
	# between the victim's turns.
	var ct_battle = Battle.new()
	ct_battle.setup([
		Creatures.starter("gale", Vector2i(3, 2), "g1"),
		Creatures.starter("gale", Vector2i(3, 3), "g2"),
		Creatures.wild("shell", Vector2i(4, 2), _fixed_rng(), "def"),
	], 8, 6)
	ct_battle.unit("def")["ct"] = 0.0
	ct_battle.head_attack("g1", "def", {"no_crit": true})
	check("shock knocks CT to -20", float(ct_battle.unit("def")["ct"]) == -20.0)
	ct_battle.head_attack("g2", "def", {"no_crit": true})
	check("second shock locked out", float(ct_battle.unit("def")["ct"]) == -20.0)
	ct_battle.shift_ct("def", -100.0)
	check("CT floors at -50", float(ct_battle.unit("def")["ct"]) == -50.0)
	ct_battle.shift_ct("g1", 25.0)
	check("tailwind-size shift lands", float(ct_battle.unit("g1")["ct"]) == 25.0)

	# Turn order: speed decides, ties go to insertion order.
	var order = Battle.new()
	order.setup([
		Creatures.starter("shell", Vector2i(1, 1), "slow"),
		Creatures.starter("gale", Vector2i(1, 3), "fast"),
		Creatures.wild("kiln", Vector2i(6, 2), _fixed_rng(), "foe"),
	], 8, 6)
	order.unit("slow")["speed"] = 8
	order.unit("fast")["speed"] = 12
	order.unit("foe")["speed"] = 10
	check("fastest acts first", order.next_actor() == "fast")

	# Stun gate: after losing a turn to stun, one normal turn must
	# pass before poise can fill again.
	var gate := duel("kiln", "shell")
	gate["battle"].head_attack("att", "def", {"no_crit": true})
	gate["battle"].head_attack("att", "def", {"no_crit": true})
	gate["def"]["ct"] = 100.0
	gate["att"]["ct"] = 0.0
	gate["def"]["speed"] = 10
	gate["att"]["speed"] = 10
	var actor: String = gate["battle"].next_actor()
	check("stunned wild loses its turn, window holds",
		actor == "att" and int(gate["def"]["stun_turns"]) == 1)
	gate["def"]["ct"] = 100.0
	gate["att"]["ct"] = 0.0
	actor = gate["battle"].next_actor()
	check("stunned wild loses second turn", actor == "att" and int(gate["def"]["stun_turns"]) == 0)
	check("stun gate armed after stun", bool(gate["def"]["stun_gate"]))
	gate["def"]["hp"] = 67
	gate["battle"].head_attack("att", "def", {"no_crit": true})
	gate["battle"].head_attack("att", "def", {"no_crit": true})
	check("poise cannot refill during gate turn", int(gate["def"]["stun_turns"]) == 0)

	# Gambits: tier + 1 lines. Stunned foe means net, not hit.
	var tier1 = Creatures.starter("kiln", Vector2i(1, 1), "t1")
	var gambit_battle = Battle.new()
	gambit_battle.setup([tier1], 8, 6)
	check("tier 1 reads 2 gambit lines", gambit_battle.unit("t1")["gambits"].size() == 2)
	var tier3 = Creatures.starter("kiln", Vector2i(1, 1), "t3")
	tier3["tier"] = 3
	var gambit_battle3 = Battle.new()
	gambit_battle3.setup([tier3], 8, 6)
	check("tier 3 reads 4 gambit lines", gambit_battle3.unit("t3")["gambits"].size() == 4)
	# Line cap: tier + 1, full bond adds one, ceiling 6. Lines
	# past the cap stay written but never fire.
	check("cap tier 1 no bond", Battle.gambit_line_cap(
		{"tier": 1, "bond": 0}) == 2)
	check("cap tier 1 full bond", Battle.gambit_line_cap(
		{"tier": 1, "bond": 3}) == 3)
	check("cap tier 4 full bond is ceiling", Battle.gambit_line_cap(
		{"tier": 4, "bond": 3}) == 6)
	var capped = duel("kiln", "briar")
	capped["att"]["gambits"] = [
		{"if": "foe_stunned", "do": "wait"},
		{"if": "foe_stunned", "do": "wait"},
		{"if": "always_nearest", "do": "wait"},
	]
	var capped_result: Dictionary = capped["battle"].act("att")
	check("locked line past cap does not fire",
		int(capped_result.get("gambit_line", -1)) == -1
		and String(capped_result.get("kind", "")) != "wait")
	capped["att"]["bond"] = 3
	var bonded_result: Dictionary = capped["battle"].act("att")
	check("full bond line fires",
		int(bonded_result.get("gambit_line", -1)) == 2)

	var keep_battle = Battle.new()
	var keep_wild = Creatures.wild("shell", Vector2i(4, 2), _fixed_rng(), "keep_foe")
	keep_wild["keep"] = true
	keep_wild["stats"] = Bloodlines.BASE_STATS.duplicate()
	keep_battle.setup([
		Creatures.starter("kiln", Vector2i(3, 2), "hunter"),
		keep_wild,
	], 8, 6)
	keep_battle.head_attack("hunter", "keep_foe", {"no_crit": true})
	keep_battle.head_attack("hunter", "keep_foe", {"no_crit": true})
	var hp_before_net := int(keep_battle.unit("keep_foe")["hp"])
	keep_battle.unit("hunter")["ct"] = 100.0
	var keep_action: Dictionary = keep_battle.act("hunter")
	check("gambit nets stunned foe", keep_action["kind"] == "net" and bool(keep_battle.unit("keep_foe")["captured"]))
	check("stunned foe took no extra damage", int(keep_battle.unit("keep_foe")["hp"]) == hp_before_net)

	# Knockout, never death, for your creatures. Wake next day.
	var ko_battle = Battle.new()
	ko_battle.setup([
		Creatures.starter("shell", Vector2i(3, 2), "mine"),
		Creatures.wild("briar", Vector2i(4, 2), _fixed_rng(), "foe"),
	], 8, 6)
	ko_battle.unit("mine")["hp"] = 3
	ko_battle.unit("foe")["power"] = 60
	ko_battle.head_attack("foe", "mine", {"no_crit": true})
	check("your creature is KO, not dead", bool(ko_battle.unit("mine")["ko"]) and not bool(ko_battle.unit("mine")["dead"]))
	ko_battle.recover_next_day()
	check("KO wakes next day at half HP", not bool(ko_battle.unit("mine")["ko"]) and int(ko_battle.unit("mine")["hp"]) == 38)

	# Height and facing.
	var height_battle = Battle.new()
	height_battle.setup([
		Creatures.starter("kiln", Vector2i(3, 2), "att"),
		Creatures.wild("fang", Vector2i(4, 2), _fixed_rng(), "def"),
	], 8, 6, {Vector2i(3, 2): 2})
	var flat := duel("kiln", "fang")
	check("height adds damage", height_battle.damage_preview(height_battle.unit("att"), height_battle.unit("def"))
		> flat["battle"].damage_preview(flat["att"], flat["def"]))
	var behind = duel("kiln", "fang")
	behind["def"]["facing"] = Vector2i(1, 0) # facing away from attacker at x=3
	check("behind hits harder", behind["battle"].damage_preview(behind["att"], behind["def"])
		> flat["battle"].damage_preview(flat["att"], flat["def"]))

	# Hex facing: six axial directions, same read on every row.
	# A diagonal neighbor used to read front on even rows and
	# side-on on odd rows under cardinal facing.
	var hex_ok := true
	for center in [Vector2i(4, 2), Vector2i(4, 3)]:
		for next in Battle.neighbors(center):
			if Battle.hex_direction(center, next) != Battle._axial(next) - Battle._axial(center):
				hex_ok = false
	check("hex_direction names every neighbor exactly", hex_ok)
	for row in [2, 3]:
		var fb = Battle.new()
		var def_pos := Vector2i(4, row)
		var ne: Vector2i = def_pos + (Vector2i(0, -1) if row % 2 == 0 else Vector2i(1, -1))
		var sw: Vector2i = def_pos + (Vector2i(-1, 1) if row % 2 == 0 else Vector2i(0, 1))
		fb.setup([
			Creatures.starter("kiln", ne, "att"),
			Creatures.wild("fang", def_pos, _fixed_rng(), "def"),
		], 8, 6)
		fb.unit("def")["facing"] = Vector2i(1, 0) # facing east
		check("diagonal front reads front on row %d" % row,
			bool(fb._facing_bonus(fb.unit("att"), fb.unit("def"))["front"]))
		fb.unit("att")["pos"] = sw
		check("diagonal behind reads behind on row %d" % row,
			bool(fb._facing_bonus(fb.unit("att"), fb.unit("def"))["behind"]))
	var step_battle = Battle.new()
	step_battle.setup([
		Creatures.starter("kiln", Vector2i(2, 2), "att"),
		Creatures.wild("fang", Vector2i(6, 2), _fixed_rng(), "def"),
	], 8, 6)
	step_battle.move_unit("att", Vector2i(2, 1))
	check("moving diagonally faces the hex direction walked",
		step_battle.unit("att")["facing"] == Vector2i(1, -1))
	var tail_battle = Battle.new()
	tail_battle.setup([
		Creatures.starter("fang", Vector2i(2, 2), "att"),
		Creatures.wild("kiln", Vector2i(2, 1), _fixed_rng(), "def"),
	], 8, 6)
	tail_battle.tail_skill("att", "def")
	check("tail cast faces its target in hex directions",
		tail_battle.unit("att")["facing"] == Vector2i(1, -1))

	# Synergies: 3 aerial opens at +25 CT, 2 heavy cuts poise taken.
	var aerial = Battle.new()
	aerial.setup([
		Creatures.starter("gale", Vector2i(1, 0), "a1"),
		Creatures.starter("gale", Vector2i(1, 2), "a2"),
		Creatures.starter("gale", Vector2i(1, 4), "a3"),
		Creatures.wild("kiln", Vector2i(6, 2), _fixed_rng(), "foe"),
	], 8, 6)
	check("3 aerial synergy active", aerial.synergy_active("player", "aerial"))
	check("aerial opens at +25 CT", float(aerial.unit("a1")["ct"]) == 25.0)
	var heavy = Battle.new()
	heavy.setup([
		Creatures.starter("kiln", Vector2i(3, 2), "att"),
		Creatures.wild("shell", Vector2i(4, 2), _fixed_rng(), "d1"),
		Creatures.wild("shell", Vector2i(5, 2), _fixed_rng(), "d2"),
	], 8, 6)
	var solo = duel("kiln", "shell")
	check("2 heavy cuts poise taken", heavy.poise_preview(heavy.unit("att"), heavy.unit("d1"))
		< solo["battle"].poise_preview(solo["att"], solo["def"]))

	# Movement: wings move 4, others 3, occupancy blocks landing.
	var move_battle = Battle.new()
	move_battle.setup([
		Creatures.starter("gale", Vector2i(0, 0), "flyer"),
		Creatures.starter("shell", Vector2i(0, 2), "walker"),
		Creatures.wild("kiln", Vector2i(7, 5), _fixed_rng(), "foe"),
	], 8, 6)
	check("wings reach 4 tiles", move_battle.reachable(move_battle.unit("flyer")).has(Vector2i(4, 0)))
	check("walker reaches 3 tiles", move_battle.reachable(move_battle.unit("walker")).has(Vector2i(3, 2)))
	check("walker cannot reach 4", not move_battle.reachable(move_battle.unit("walker")).has(Vector2i(4, 2)))

	# Clock: 720-second days, seasons off for v1.
	var clock = Clock.new()
	check("seasons off v1", clock.season() == "off" and not clock.seasons_enabled)
	check("one day is 720 seconds", clock.advance(720.0) == 1 and clock.day == 2)
	clock.end_day()
	check("end day advances", clock.day == 3 and clock.seconds_into_day == 0.0)

	# Wild factory shape.
	var wild_one = Creatures.wild("mire", Vector2i(2, 2), _fixed_rng(), "w1")
	check("wild has no second bloodline", wild_one["second"] == "" and wild_one["tier"] == 1)
	check("wild wears its own parts", wild_one["parts"]["head"] == "bile_spit")

	# Hex math: six neighbors, axial distance, one-step approach.
	check("hex has six neighbors", Battle.neighbors(Vector2i(4, 5)).size() == 6)
	check("hex neighbors are distance 1",
		Battle.neighbors(Vector2i(4, 5)).all(func(p): return Battle.dist(Vector2i(4, 5), p) == 1))
	check("hex distance counts hexes", Battle.dist(Vector2i(1, 5), Vector2i(7, 5)) == 6)
	check("step toward closes distance",
		Battle.dist(Battle.step_toward(Vector2i(1, 5), Vector2i(7, 5)), Vector2i(7, 5)) == 5)

	# Procedural terrain: deterministic, tiered, spawn-safe.
	var terrain_a := Battle.generate_levels(4242, 9, 12)
	var terrain_b := Battle.generate_levels(4242, 9, 12)
	check("procgen terrain deterministic", terrain_a == terrain_b)
	check("procgen terrain differs by seed",
		Battle.generate_levels(777, 9, 12) != terrain_a)
	var max_level := 0
	var spawn_high := false
	for pos in terrain_a:
		max_level = maxi(max_level, int(terrain_a[pos]))
		if (pos.x <= 1 or pos.x >= 7) and int(terrain_a[pos]) > 1:
			spawn_high = true
	check("procgen terrain reaches high ground", max_level >= 2)
	check("procgen spawn columns stay low", not spawn_high)

	# Full demo battle runs to a winner on gambits alone.
	var demo = Battle.new()
	demo.set_seed(20261224)
	demo.setup(Creatures.demo_squad(), Battle.FIELD_W, Battle.FIELD_H, {Vector2i(4, 5): 3, Vector2i(4, 4): 2, Vector2i(4, 6): 2})
	var steps := 0
	while demo.winner() == "" and steps < 400:
		var next := demo.next_actor()
		if next == "":
			break
		demo.act(next)
		steps += 1
	check("demo battle reaches a winner", demo.winner() != "")
	check("demo battle terminates in bounds", steps < 400)
	var captured_any := false
	for u in demo.units:
		if u["captured"]:
			captured_any = true
	check("demo nets a stunned foe", captured_any)

	# Balance pin: across varied seeds (wild rolls and crits both
	# move) the squad must win clearly more than it loses, and the
	# Capture must usually land. Micheal's phone verdict on
	# the first build was wild won every round; that was a fixed
	# seed replay plus damage spread across three healthy foes.
	var player_wins := 0
	var captures := 0
	for s in range(1, 41):
		var seed_value := 20261224 + s * 7919
		var sim = Battle.new()
		sim.set_seed(seed_value)
		sim.setup(Creatures.demo_squad(seed_value), Battle.FIELD_W, Battle.FIELD_H, Battle.generate_levels(seed_value))
		var sim_steps := 0
		while sim.winner() == "" and sim_steps < 400:
			var sim_next := sim.next_actor()
			if sim_next == "":
				break
			sim.act(sim_next)
			sim_steps += 1
		if sim.winner() == "player":
			player_wins += 1
		for u in sim.units:
			if u["captured"]:
				captures += 1
	# Micheal, 2026-12-25: not meant to win them all, not
	# at the beginning, and gambits/Auto are not even
	# earned yet. Auto is a dumb pilot; smart manual play
	# is the early edge. Pin only that Auto sometimes wins
	# and capture usually lands.
	check("auto pilot wins some demo seeds (%d/40)" % player_wins, player_wins >= 8)
	# Edge starts (2026-12-25) lengthen the close; dumb
	# Auto captures in a majority, smart hands do better.
	check("capture lands (%d/40)" % captures, captures >= 20)

	# Main scene loads and builds.
	var main_scene = load("res://main.tscn").instantiate()
	root.add_child(main_scene)
	await process_frame
	check("main scene builds a battle", main_scene.battle != null and main_scene.battle.units.size() == 6)
	check("main scene is 3D", main_scene is Node3D)
	check("creature bodies built in 3D", main_scene._bodies.size() == 6)
	var battle_cam: Camera3D = null
	for child in main_scene.get_children():
		if child is Camera3D:
			battle_cam = child
	var hex_tile: Node3D = main_scene._world.get_node_or_null("Tile_4_5")
	check("hex tiles unrotated, gapless pointy-top",
		hex_tile != null and absf(hex_tile.rotation.y) < 0.001)
	main_scene._cam_zoom = 99.0
	main_scene._apply_camera()
	check("battle zoom clamps", main_scene._cam_zoom == 3.6)
	var before_pan: Vector3 = main_scene._cam_target
	main_scene._pan(Vector2(60, 0))
	check("battle drag pans camera", main_scene._cam_target != before_pan)
	check("manual first, auto off", not main_scene.auto_mode)
	var manual_battle = Battle.new()
	manual_battle.set_seed(7)
	manual_battle.setup(Creatures.demo_squad(7), Battle.FIELD_W, Battle.FIELD_H, {})
	var manual_actor: String = manual_battle.next_actor()
	var ct_before: float = manual_battle.unit(manual_actor)["ct"]
	var waited: Dictionary = manual_battle.act(manual_actor, "wait")
	check("manual wait order", waited["kind"] == "wait" and manual_battle.unit(manual_actor)["ct"] < ct_before)
	check("gambit catalog drafted", Battle.GAMBIT_CONDITIONS.size() >= 14 and Battle.GAMBIT_ACTIONS.size() >= 5)
	main_scene._refresh_editor()
	check("gambit editor builds", main_scene._editor.get_child_count() > 3)
	check("editor shows gambit warnings label",
		main_scene._editor.get_node_or_null("GambitWarnings") != null)
	main_scene._endgame()
	check("endgame watch mode", main_scene.auto_mode and main_scene._player_units()[0]["gambits"].size() == 6)
	var rig_body: Node3D = main_scene._bodies.values()[0]
	check("creature rig sockets", rig_body.get_node_or_null("Rig/Head") != null and rig_body.get_node_or_null("Rig/Tail") != null and rig_body.has_method("play_attack"))
	rig_body.set_state("stun")
	check("rig states", rig_body.state == "stun")
	rig_body.set_state("idle")
	# KO/stun transitions are arcs, not teleports: stagger back,
	# fall accelerating, land squashed, wake overshooting, and
	# re-asserting a state never restarts its clock.
	var stagger: Dictionary = CreatureRig.transition_pose("idle", "ko", 0.1)
	var mid_fall: Dictionary = CreatureRig.transition_pose("idle", "ko", 0.45)
	var landed: Dictionary = CreatureRig.transition_pose("idle", "ko", 2.0)
	check("ko staggers then falls then lands",
		float(stagger["roll"]) < 0.0
		and float(mid_fall["roll"]) > 0.0
		and float(mid_fall["roll"]) < PI / 2.2
		and absf(float(landed["roll"]) - PI / 2.2) < 0.001
		and float(landed["upright"]) == 0.0)
	var impact: Dictionary = CreatureRig.transition_pose("idle", "ko", 0.79)
	check("ko impact squashes", float(impact["squash"]) < 0.9)
	var waking: Dictionary = CreatureRig.transition_pose("ko", "idle", 0.35)
	var awake: Dictionary = CreatureRig.transition_pose("ko", "idle", 2.0)
	check("wake pushes up and settles upright",
		float(waking["roll"]) > 0.0 and float(waking["roll"]) < PI / 2.2
		and float(waking["lift"]) > 0.0
		and absf(float(awake["roll"])) < 0.13
		and float(awake["upright"]) == 1.0)
	var lurch: Dictionary = CreatureRig.transition_pose("idle", "stun", 0.25)
	var shake_off: Dictionary = CreatureRig.transition_pose("stun", "idle", 0.05)
	check("stun lurches, shake-off wiggles",
		float(lurch["roll"]) > 0.1 and float(lurch["squash"]) < 1.0
		and absf(float(shake_off["shake"])) > 0.1)
	rig_body.set_state("ko")
	var clock_before: float = rig_body._state_t
	rig_body.set_state("ko")
	check("re-asserted state keeps its clock",
		rig_body.transitioning() and rig_body._state_t == clock_before)
	rig_body.set_state("idle")
	check("state sounds match the body",
		float(main_scene.state_tone("idle", "ko")["delay"]) > 0.5
		and float(main_scene.state_tone("ko", "idle")["slide"]) > 0.0
		and float(main_scene.state_tone("idle", "stun")["slide"]) < 0.0
		and main_scene.state_tone("idle", "idle").is_empty())
	# Movement sounds like the limbs: six distinct gaits, the
	# off foot a touch lower, unknown limbs still step plainly.
	var gaits := {}
	for limbs_id in ["blast_hop", "rootstride", "burrow",
			"pounce", "wings", "slither"]:
		var gait: Dictionary = main_scene.move_tone(limbs_id, 0)
		gaits["%s_%s_%s_%s" % [gait["freq"], gait["dur"],
			gait["slide"], gait["wave"]]] = limbs_id
	check("all six limbs move with distinct sounds",
		gaits.size() == 6)
	check("alternate step sits lower, unknown limbs step plain",
		float(main_scene.move_tone("rootstride", 1)["freq"])
			< float(main_scene.move_tone("rootstride", 0)["freq"])
		and float(main_scene.move_tone("nope", 0)["freq"]) > 0.0)
	# Battle pulse: deterministic sixteen-step loop with rests,
	# quiet under part sounds; tense adds off-beat pings only.
	check("battle pulse loops with rests and stays quiet",
		main_scene.pulse_note(0, false) == main_scene.pulse_note(16, false)
		and main_scene.pulse_note(1, false).is_empty()
		and float(main_scene.pulse_note(0, false)["volume_db"]) <= -20.0
		and main_scene.pulse_note(-1, true).is_empty())
	# Victory fanfare pays the Music row (TODO 1); part
	# tones stay effects, the positive control.
	var fanfare: Array = main_scene.fanfare_notes()
	check("victory fanfare pays music row, parts stay sfx",
		fanfare.size() == 2
		and bool(fanfare[0]["music"])
		and bool(fanfare[1]["music"])
		and float(fanfare[1]["delay"]) > 0.0
		and not main_scene.part_tone("ram").has("music"))
	check("tense pulse pings off beats, calm pulse rests there",
		main_scene.pulse_note(3, false).is_empty()
		and not main_scene.pulse_note(3, true).is_empty()
		and main_scene.pulse_note(3, true)["freq"]
			> main_scene.pulse_note(0, true)["freq"])
	# Haptics: the big beats buzz in a climbing ladder, capture
	# longest, ordinary and unknown events never buzz.
	check("haptic ladder climbs to the netted capture",
		main_scene.haptic_ms("crit") > 0
		and main_scene.haptic_ms("crit")
		< main_scene.haptic_ms("poise_broken")
		and main_scene.haptic_ms("poise_broken")
		< main_scene.haptic_ms("down")
		and main_scene.haptic_ms("down")
		< main_scene.haptic_ms("netted")
		and main_scene.haptic_ms("net_failed")
		< main_scene.haptic_ms("netted"))
	check("unknown haptic events stay silent",
		main_scene.haptic_ms("head") == 0
		and main_scene.haptic_ms("") == 0)
	main_scene._buzz("crit")
	check("buzz rides the toolbox haptics node",
		main_scene._haptics != null
		and main_scene._haptics.get_parent() == main_scene)
	# Hitstop: time catches on crit, holds longer on a break,
	# longest on a knockout. The capture ceremony and ordinary
	# hits never freeze; unknown events never freeze.
	check("hitstop ladder climbs crit to knockout",
		main_scene.hitstop_frames("crit") > 0
		and main_scene.hitstop_frames("crit")
			< main_scene.hitstop_frames("poise_broken")
		and main_scene.hitstop_frames("poise_broken")
			< main_scene.hitstop_frames("down"))
	check("capture and ordinary hits never freeze time",
		main_scene.hitstop_frames("netted") == 0
		and main_scene.hitstop_frames("net_failed") == 0
		and main_scene.hitstop_frames("head") == 0
		and main_scene.hitstop_frames("") == 0)
	# Bursts wear the floater colors and climb with the beat; a
	# failed net puffs smaller than a catch; unknown throws none.
	check("burst counts climb with the beat",
		int(main_scene.burst_spec("net_failed")["count"])
			< int(main_scene.burst_spec("crit")["count"])
		and int(main_scene.burst_spec("crit")["count"])
			< int(main_scene.burst_spec("poise_broken")["count"])
		and int(main_scene.burst_spec("poise_broken")["count"])
			< int(main_scene.burst_spec("down")["count"])
		and int(main_scene.burst_spec("netted")["count"]) > 0
		and main_scene.burst_spec("head").is_empty()
		and main_scene.burst_spec("").is_empty())
	# Reduce motion throws no burst particles, big beat or
	# move dust; row off keeps the authored count (positive
	# control), junk count never goes negative.
	check("burst count settles under reduce motion",
		main_scene.burst_count(18, true) == 0
		and main_scene.burst_count(18, false) == 18
		and main_scene.burst_count(-4, false) == 0)
	var saved_burst_reduce: bool = \
		SettingsLive.res().reduce_motion
	var burst_nodes := func() -> int:
		return main_scene._world.get_children().filter(
			func(c): return c is GPUParticles3D).size()
	SettingsLive.res().reduce_motion = true
	var bursts_before: int = burst_nodes.call()
	main_scene._big_beat("netted", Vector3.ZERO)
	main_scene._move_splat("kiln", "", Vector3.ZERO, true)
	check("big beat and move dust throw no particles "
			+ "under reduce motion",
		burst_nodes.call() == bursts_before)
	SettingsLive.res().reduce_motion = false
	main_scene._big_beat("netted", Vector3.ZERO)
	check("big beat bursts again with the row off",
		burst_nodes.call() == bursts_before + 1)
	SettingsLive.res().reduce_motion = saved_burst_reduce
	# Part-effect geometry settles under reduce motion:
	# impact ring and burst motes rest at readable size
	# and place from frame one; row off starts small at
	# the target and expands/flies (positive control).
	# Roots freed after: later pins count effect geometry.
	SettingsLive.res().reduce_motion = true
	main_scene._effect_impact("ring", Vector3(10, 0, 10),
		Color.WHITE)
	var settled_root = main_scene._world.get_child(-1)
	var settled_ring: Node3D = settled_root.get_child(0)
	check("impact ring rests under reduce motion",
		settled_ring.scale.x > 0.9)
	settled_root.free()
	SettingsLive.res().reduce_motion = false
	main_scene._effect_impact("ring", Vector3(12, 0, 10),
		Color.WHITE)
	var live_root = main_scene._world.get_child(-1)
	var live_ring: Node3D = live_root.get_child(0)
	check("impact ring starts small with the row off",
		live_ring.scale.x < 0.6)
	live_root.free()
	SettingsLive.res().reduce_motion = true
	main_scene._part_effect_visual("ram", Vector3.ZERO,
		Vector3(14, 0, 10))
	var burst_root = main_scene._world.get_child(-1)
	var burst_mote: Node3D = burst_root.get_child(0)
	check("part burst motes rest under reduce motion",
		burst_mote.position.distance_to(
			Vector3(14, 0, 10)) > 0.3
		and burst_mote.scale.x > 0.5)
	burst_root.free()
	SettingsLive.res().reduce_motion = false
	main_scene._part_effect_visual("ram", Vector3.ZERO,
		Vector3(16, 0, 10))
	var live_burst_root = main_scene._world.get_child(-1)
	var live_mote: Node3D = live_burst_root.get_child(0)
	check("part burst motes start at target row off",
		live_mote.position.distance_to(
			Vector3(16, 0, 10)) < 0.001)
	live_burst_root.free()
	# The ram impact callback rides a tween; free its
	# pending roots by name prefix so nothing lands later.
	for c in main_scene._world.get_children():
		if String(c.name).begins_with("Part"):
			c.free()
	SettingsLive.res().reduce_motion = saved_burst_reduce
	# Actor ring: blue for yours, red for a wild, outside the
	# gold target ring (0.55 to 0.66) so both read on one hex;
	# an unknown team earns no ring.
	check("actor ring colors split by team",
		main_scene.actor_ring_spec("player")["color"]
			!= main_scene.actor_ring_spec("wild")["color"]
		and main_scene.actor_ring_spec("player")["color"].b
			> main_scene.actor_ring_spec("player")["color"].r
		and main_scene.actor_ring_spec("wild")["color"].r
			> main_scene.actor_ring_spec("wild")["color"].b)
	check("actor ring sits outside the target ring",
		float(main_scene.actor_ring_spec("player")["inner"]) > 0.66
		and float(main_scene.actor_ring_spec("wild")["outer"])
			> float(main_scene.actor_ring_spec("wild")["inner"]))
	check("unknown team earns no actor ring",
		main_scene.actor_ring_spec("").is_empty()
		and main_scene.actor_ring_spec("spectator").is_empty())
	# The breath is bounded whatever clock it is fed, and a
	# junk clock holds still instead of snapping.
	check("actor ring pulse breathes within bounds",
		main_scene.actor_ring_pulse(0.0) == 1.0
		and main_scene.actor_ring_pulse(PI / 8.0) > 1.04
		and main_scene.actor_ring_pulse(-PI / 8.0) < 0.96
		and main_scene.actor_ring_pulse(INF) == 1.0
		and main_scene.actor_ring_pulse(NAN) == 1.0)
	check("actor ring holds still under reduce motion",
		main_scene.actor_ring_pulse(PI / 8.0, true) == 1.0)
	# Target brackets spin like every other marker, but
	# they were the one marker Reduce motion froze
	# mid-spin: the ring, chevron, and beacon settle to
	# rest, the brackets kept whatever angle the toggle
	# caught them at, corners off the hex. A spun angle
	# settles square under the row; row off keeps
	# spinning as the positive control.
	check("target brackets settle square under reduce motion",
		main_scene.has_method("bracket_angle")
		and main_scene.bracket_angle(1.2, 0.016, true) == 0.0
		and main_scene.bracket_angle(1.2, 0.5, false) > 1.2
		and main_scene.bracket_angle(NAN, 0.5, false) == 0.0)
	# The toolbox hitstop guards: freeze(0) cannot strand
	# time_scale, a real freeze slows, leaving the tree restores.
	var Hitstop = load("res://addons/fx/hitstop.gd")
	var stopper = Hitstop.new()
	root.add_child(stopper)
	stopper.freeze(0)
	stopper.freeze(-3)
	check("freeze of zero or less leaves time alone",
		Engine.time_scale == 1.0)
	stopper.freeze(3)
	check("a real freeze slows time", Engine.time_scale < 1.0)
	root.remove_child(stopper)
	check("leaving the tree mid-freeze restores time",
		Engine.time_scale == 1.0)
	stopper.free()
	# Splat rides the height it is given, so a mark on a raised
	# hex top is not buried under the tile.
	var FX = load("res://addons/fx/fx.gd")
	var mark_host := Node3D.new()
	root.add_child(mark_host)
	var mark = FX.splat(mark_host, Vector3(1, 1.02, 2),
		Color(0.85, 0.78, 0.65), 0.42)
	check("splat sits on the raised hex it was given",
		absf(mark.global_position.y - 1.05) < 0.001)
	mark_host.free()
	# Steps counted are hexes really walked this act: a far
	# advance reports them, a wait reports none even after an
	# earlier direct move left a count on the unit.
	var march = Battle.new()
	march.setup([
		Creatures.starter("kiln", Vector2i(0, 3), "att"),
		Creatures.wild("shell", Vector2i(8, 3), _fixed_rng(), "def"),
	], 9, 7)
	var march_result: Dictionary = march.act("att", "head")
	check("act reports hexes really walked",
		int(march_result.get("moved_hexes", 0)) > 0
		and march.unit("att")["pos"] != Vector2i(0, 3))
	var wait_result: Dictionary = march.act("att", "wait")
	check("waiting walks no hexes and stays silent",
		int(wait_result.get("moved_hexes", -1)) == 0)
	# Capture is a struggle, not a vanish: quiet while the net
	# flies, thrashing once it lands, settled crouch at the end.
	var cap_fly: Dictionary = CreatureRig.capture_pose(0.3)
	var cap_fight: Dictionary = CreatureRig.capture_pose(0.95)
	var cap_done: Dictionary = CreatureRig.capture_pose(2.0)
	check("capture struggle thrashes then settles",
		float(cap_fly["shake"]) == 0.0
		and absf(float(cap_fight["shake"])) > 0.1
		and float(cap_done["shake"]) == 0.0
		and float(cap_done["squash"]) < 0.9)
	# Victory hop: crouch, airborne, land neutral; a delayed
	# hop has not started yet.
	var win_crouch: Dictionary = CreatureRig.victory_pose(0.1)
	var win_air: Dictionary = CreatureRig.victory_pose(0.55)
	var win_done: Dictionary = CreatureRig.victory_pose(2.0)
	check("victory hop crouches, flies, lands",
		float(win_crouch["squash"]) < 1.0
		and float(win_air["lift"]) > 0.15
		and float(win_done["lift"]) == 0.0
		and float(CreatureRig.victory_pose(-0.3)["lift"]) == 0.0)
	# Reduce motion stands winners still and holds floater
	# numbers in place; row off keeps both (positive control
	# is the hop and rise above).
	var win_still: Dictionary = CreatureRig.victory_pose(0.55, true)
	check("victory hop settles under reduce motion",
		float(win_still["lift"]) == 0.0
		and float(win_still["squash"]) == 1.0
		and float(win_still["roll"]) == 0.0)
	check("floater holds still under reduce motion",
		main_scene.floater_rise(true) == 0.0
		and main_scene.floater_rise(false) > 0.0)
	# A captured body stays on the field while it fights the
	# net, and only leaves once the struggle is over.
	var prey: Dictionary = {}
	for u in main_scene.battle.units:
		if u["team"] == "wild":
			prey = u
			break
	prey["captured"] = true
	main_scene._capture_pending[prey["id"]] = 1.0
	main_scene._refresh()
	check("captured prey visible during struggle",
		main_scene._bodies[prey["id"]].visible)
	main_scene._capture_pending.erase(prey["id"])
	main_scene._refresh()
	check("captured prey leaves after struggle",
		not main_scene._bodies[prey["id"]].visible)
	prey["captured"] = false
	main_scene._refresh()
	var think_battle = Battle.new()
	think_battle.set_seed(11)
	think_battle.setup(Creatures.demo_squad(11), Battle.FIELD_W, Battle.FIELD_H, {})
	var think_actor: String = think_battle.next_actor()
	var think_result: Dictionary = think_battle.act(think_actor)
	check("watch it think reports line", think_result.has("gambit_line"))
	# FFXII on/off: a switched-off line is skipped whole.
	var off_battle = Battle.new()
	off_battle.set_seed(11)
	off_battle.setup(Creatures.demo_squad(11), Battle.FIELD_W, Battle.FIELD_H, {})
	var off_actor: String = off_battle.next_actor()
	for line in off_battle.unit(off_actor)["gambits"]:
		line["on"] = false
	var off_result: Dictionary = off_battle.act(off_actor)
	check("all lines off means no gambit fires",
		int(off_result.get("gambit_line", -2)) == -1)
	# Audit regressions: lying rules.
	var audit = Battle.new()
	audit.set_seed(3)
	audit.setup(Creatures.demo_squad(3), Battle.FIELD_W, Battle.FIELD_H, {})
	var rooted: Dictionary = audit.units[0]
	audit.apply_status(rooted, "root", 1)
	var root_pos: Vector2i = rooted["pos"]
	audit.act(String(rooted["id"]), "head")
	check("root blocks the move it should", rooted["pos"] == root_pos)
	var bleeder: Dictionary = audit.units[1]
	audit.apply_status(bleeder, "bleed", 2)
	var hp_before: int = bleeder["hp"]
	var dest: Vector2i = bleeder["pos"] + Vector2i(1, 0)
	audit.move_unit(String(bleeder["id"]), dest)
	check("bleed hurts on move", int(bleeder["hp"]) < hp_before)
	var poised_foe: Dictionary = audit.foes_of(audit.units[0])[0]
	poised_foe["poise"] = float(poised_foe["poise_max"]) * 0.9
	check("foe_poised reads poise_max", not audit._gambit_target(audit.units[0], audit.foes_of(audit.units[0]), "foe_poised", "kiln").is_empty())
	check("battle camera pitches down at the field",
		battle_cam != null and -battle_cam.global_transform.basis.z.y < -0.35)
	# Order truth: Net fires on any stunned wild foe, and
	# the button reads the same rule the core fires on.
	var net_battle = Battle.new()
	net_battle.setup([
		Creatures.starter("shell", Vector2i(3, 2), "netter"),
		Creatures.wild("briar", Vector2i(4, 2), _fixed_rng(), "prey"),
	], 8, 6)
	check("net not ready: awake foe", net_battle.net_ready_foe().is_empty())
	var early_net: Dictionary = net_battle.act("netter", "net")
	check("manual net with no ready foe waits, keeps nets",
		early_net["kind"] == "wait" and net_battle.nets == 3)
	check("net not ready: awake, no flag step", net_battle.net_ready_foe().is_empty())
	net_battle.unit("prey")["stun_turns"] = 2
	check("net ready: stunned, unflagged",
		String(net_battle.net_ready_foe().get("id", "")) == "prey")
	var manual_net: Dictionary = net_battle.act("netter", "net")
	check("manual net order captures the ready foe",
		manual_net["kind"] == "net" and bool(net_battle.unit("prey")["captured"])
		and net_battle.nets == 2)
	main_scene.auto_mode = false
	for u in main_scene.battle.units:
		u["ct"] = 10000.0 if u["team"] == "player" else 0.0
		u["keep"] = false
		u["stun_turns"] = 0
	main_scene._selected_target = ""
	main_scene._refresh_orders()
	check("orders live, net gated stun first, no keep button",
		not main_scene._head_button.disabled and not main_scene._tail_button.disabled
		and main_scene._net_button.disabled
		and main_scene.get("_keep_button") == null
		and main_scene._order_state(main_scene._net_button).text
			== "stun a foe first")
	var acting: Dictionary = main_scene.battle.unit(main_scene.battle.next_actor())
	check("order buttons name the real parts",
		main_scene._order_title(main_scene._head_button).text
			== "Head · " + main_scene._part_name(acting, "head")
		and main_scene._order_title(main_scene._tail_button).text
			== "Tail · " + main_scene._part_name(acting, "tail")
		and main_scene._order_icon(main_scene._head_button).size.x >= 56.0)
	# Actor truth scene pin (Micheal screenshot): wait
	# math crowns Ember, core clock crowns You. NOW card,
	# strip, and Strike/Club must all name You.
	var squad: Array = main_scene.battle.units.filter(
		func(u): return u["team"] == "player")
	var ember_u: Dictionary = squad[0]
	var you_u: Dictionary = squad[1]
	var ember_name := String(ember_u["name"])
	var you_name := String(you_u["name"])
	for u in main_scene.battle.units:
		u["ct"] = 0.0
		u["speed"] = 1
		u["keep"] = false
		u["stun_turns"] = 0
		u["moved_by_hand"] = false
	ember_u["name"] = "Ember"
	ember_u["ct"] = 99.0
	ember_u["speed"] = 10
	ember_u["player_avatar"] = false
	you_u["name"] = "You"
	you_u["ct"] = 95.0
	you_u["speed"] = 30
	you_u["player_avatar"] = true
	main_scene._selected_target = ""
	main_scene._refresh()
	check("actor line and buttons same actor you",
		main_scene._card.text.contains("You")
		and main_scene._order_title(main_scene._head_button).text
			== "Strike"
		and main_scene._order_title(main_scene._tail_button).text
			== "Club")
	var prey_u: Dictionary = main_scene.battle.units.filter(
		func(u): return bool(u["wild"]))[0]
	prey_u["keep"] = false
	prey_u["stun_turns"] = 2
	main_scene._selected_target = ""
	main_scene._refresh_orders()
	check("net ready any stunned foe, catch named",
		not main_scene._net_button.disabled
		and main_scene._order_state(main_scene._net_button).text
			.contains("catch"))
	check("stunned foe net moment no flag step",
		main_scene._order_state(main_scene._net_button).text
			.contains(String(prey_u["name"]).split(" ")[0])
		and not bool(prey_u["keep"]))
	ember_u["name"] = ember_name
	you_u["name"] = you_name
	you_u["player_avatar"] = false
	prey_u["keep"] = false
	prey_u["stun_turns"] = 0
	main_scene._selected_target = ""
	# Layout truth: orders ride the bottom stack, panels
	# center, title wraps inside the frame. No log or
	# hint bar in the stack.
	check("order buttons ride one bottom stack",
		main_scene._head_button.get_parent() == main_scene._action_bar
		and main_scene._net_button.get_parent() == main_scene._action_bar
		and main_scene._action_bar.anchor_top == 1.0
		and main_scene._action_bar.anchor_bottom == 1.0
		and (main_scene._head_button.offset_bottom
				<= main_scene._net_button.offset_top
			or main_scene._head_button.offset_top
				== main_scene._net_button.offset_top)
		and main_scene._pause_button.anchor_top == 0.0)
	check("battle panels center on any frame",
		main_scene._victory_panel.anchor_left == 0.5
		and main_scene._retreat_panel.anchor_top == 0.5
		and main_scene._editor.anchor_right == 0.5)
	check("battle title wraps inside the frame",
		main_scene._title.anchor_right == 1.0
		and main_scene._title.autowrap_mode != TextServer.AUTOWRAP_OFF)
	check("no log or hint bar in bottom stack",
		main_scene.get("_hint_panel") == null
		and main_scene.get("_log_label") == null
		and main_scene.get("_think_label") == null)
	var title_scene = load("res://title.tscn").instantiate()
	root.add_child(title_scene)
	var menu_anchored := true
	var logo_art := false
	var sound_cornered := false
	for child in title_scene.get_children():
		if child is CanvasLayer:
			for control in child.get_children():
				if control is Button and control.text == "Settings":
					# Settings is a menu row, Scavenger
					# standard 2026-12-25, not a Sound
					# corner button.
					sound_cornered = control.anchor_left == 0.5 \
						and control.anchor_top == 1.0
				elif control is Button:
					menu_anchored = menu_anchored \
						and control.anchor_left == 0.5 \
						and control.anchor_top == 1.0
				if control is TextureRect and control.texture != null:
					# Title is art, not text (Micheal,
					# 2026-12-25); the gift line retired
					# the same morning.
					# OR, never assign: starter medallions ride
					# the bottom and would overwrite the logo
					# verdict when their textures load.
					logo_art = logo_art or (control.anchor_top == 0.0 \
						and control.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	check("title menu buttons center and ride the bottom",
		menu_anchored and logo_art and sound_cornered)
	var border = null
	for child in title_scene.get_children():
		if child is CanvasLayer:
			border = child.get_node_or_null("TitleBorder")
	check("title border frames the door and eats no taps",
		border != null
		and border.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and border.anchor_right == 1.0
		and border.anchor_bottom == 1.0
		and border.inset > 0.0 and border.inset < 40.0
		and border.gem.b > border.gem.r
		and border.gold.r > border.gold.b)
	# Back closes Settings first and saves like Close on
	# title and battle pause: a bare hide dropped slider
	# intent and live apply (TODO 1).
	title_scene._dim.visible = true
	title_scene._pause.open_settings(
		title_scene._settings_res)
	title_scene._settings_panel._frames.selected = \
		0 if title_scene._settings_res.frame_cap == 60 else 1
	var title_cap: int = title_scene._settings_panel \
		._frames.get_selected_id()
	title_scene._notification(
		Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("title Back saves Settings, dim lifts",
		not title_scene._settings_panel.visible
		and not title_scene._dim.visible
		and title_scene._settings_res.frame_cap == title_cap
		and Engine.max_fps == title_cap)
	# Panel swap under open Settings saves like Back: a
	# bare hide in _show_panel dropped slider intent.
	title_scene._dim.visible = true
	title_scene._pause.open_settings(
		title_scene._settings_res)
	title_scene._settings_panel._frames.selected = \
		0 if title_scene._settings_res.frame_cap == 60 else 1
	var swap_cap: int = title_scene._settings_panel \
		._frames.get_selected_id()
	title_scene._show_panel(null)
	check("title panel swap saves Settings, dim lifts",
		not title_scene._settings_panel.visible
		and not title_scene._dim.visible
		and title_scene._settings_res.frame_cap == swap_cap
		and Engine.max_fps == swap_cap)
	title_scene.queue_free()
	main_scene._set_paused(true)
	main_scene._pause_panel.visible = false
	main_scene._pause_toolkit.open_from("pause",
		func() -> void:
			main_scene._pause_toolkit.open_settings(
				main_scene._settings_res))
	main_scene._settings_panel._frames.selected = \
		0 if main_scene._settings_res.frame_cap == 60 else 1
	var battle_cap: int = main_scene._settings_panel \
		._frames.get_selected_id()
	main_scene._notification(
		Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("battle Back saves Settings, returns to pause",
		not main_scene._settings_panel.visible
		and main_scene._pause_panel.visible
		and main_scene._settings_res.frame_cap == battle_cap
		and Engine.max_fps == battle_cap)
	# Unpause under open Settings saves like Back and
	# resumes: a bare hide dropped slider intent, and the
	# origin return must not resurface pause over play.
	main_scene._pause_panel.visible = false
	main_scene._pause_toolkit.open_from("pause",
		func() -> void:
			main_scene._pause_toolkit.open_settings(
				main_scene._settings_res))
	main_scene._settings_panel._frames.selected = \
		0 if main_scene._settings_res.frame_cap == 60 else 1
	var unpause_cap: int = main_scene._settings_panel \
		._frames.get_selected_id()
	main_scene._set_paused(false)
	check("battle unpause saves Settings, resumes play",
		not main_scene._settings_panel.visible
		and not main_scene._pause_panel.visible
		and not main_scene.paused
		and main_scene._settings_res.frame_cap == unpause_cap
		and Engine.max_fps == unpause_cap)
	# Unpause respects a refused close like the title
	# swap does: a failed save holds Settings open
	# reading Save failed, and resuming under that
	# warning ran the fight behind the panel. First
	# unpause stays paused; the second leaves anyway,
	# so a full disk warns but never traps. Good-path
	# unpause above is the positive control.
	main_scene._set_paused(true)
	main_scene._pause_panel.visible = false
	main_scene._pause_toolkit.open_from("pause",
		func() -> void:
			main_scene._pause_toolkit.open_settings(
				main_scene._settings_res))
	main_scene._settings_panel._save_path = \
		"user://settings.json/watchdog/settings.json"
	main_scene._set_paused(false)
	var held_paused: bool = main_scene.paused \
		and main_scene._settings_panel.visible \
		and not main_scene._pause_panel.visible \
		and (main_scene._settings_panel.find_child(
			"Save", true, false) as Button).text \
			== "Save failed"
	main_scene._set_paused(false)
	var left_anyway: bool = not main_scene.paused \
		and not main_scene._settings_panel.visible \
		and not main_scene._pause_panel.visible
	main_scene._settings_panel._save_path = ""
	check("battle unpause holds on failed Settings save",
		held_paused and left_anyway)
	Engine.max_fps = 30
	main_scene._set_paused(false)
	# Two-finger pinch is the phone zoom path (magnify
	# alone never reached it): spread moves closer and
	# the gesture can never read as a select tap.
	main_scene._cam_zoom = 2.0
	var touch_a := InputEventScreenTouch.new()
	touch_a.index = 0
	touch_a.pressed = true
	touch_a.position = Vector2(100, 100)
	main_scene._unhandled_input(touch_a)
	var touch_b := InputEventScreenTouch.new()
	touch_b.index = 1
	touch_b.pressed = true
	touch_b.position = Vector2(200, 100)
	main_scene._unhandled_input(touch_b)
	var spread := InputEventScreenDrag.new()
	spread.index = 1
	spread.position = Vector2(300, 100)
	main_scene._unhandled_input(spread)
	check("fight two-finger pinch zooms, never selects",
		main_scene._cam_zoom < 2.0
		and not main_scene._dragging
		and main_scene._press_drag > 16.0)
	touch_a.pressed = false
	main_scene._unhandled_input(touch_a)
	touch_b.pressed = false
	main_scene._unhandled_input(touch_b)
	# Wheel zoom pays Sensitivity like farm (flat 0.9
	# was dead there): at sensitivity 2 the step beats
	# the authored step, both directions.
	var saved_sens: float = SettingsLive.res().sensitivity
	SettingsLive.res().sensitivity = 2.0
	main_scene._cam_zoom = 2.0
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	main_scene._unhandled_input(wheel)
	var wheel_up_zoom: float = main_scene._cam_zoom
	main_scene._cam_zoom = 2.0
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	main_scene._unhandled_input(wheel)
	check("fight wheel zoom pays sensitivity",
		wheel_up_zoom < 1.8 and main_scene._cam_zoom > 2.2)
	SettingsLive.res().sensitivity = saved_sens
	# Terrain truth: Upheave raises data, the hex mesh must grow.
	var raise_pos := Vector2i(2, 2)
	main_scene.battle.levels[raise_pos] = 3
	main_scene._refresh()
	var cliff = main_scene._world.get_node_or_null("Cliff_2_2")
	var tile = main_scene._world.get_node_or_null("Tile_2_2")
	check("raised hex grows its cliff and tile",
		cliff != null and tile != null
		and absf((cliff.mesh as CylinderMesh).height - 1.32) < 0.01
		and absf(tile.position.y - (0.34 * 3.0 - 0.02)) < 0.01)
	# Smoke truth: veil status shows a translucent shell.
	var veiled: Dictionary = main_scene.battle.units[0]
	veiled["statuses"]["smoke_veil"] = 2
	main_scene._refresh()
	var shell = main_scene._bodies[veiled["id"]].get_node_or_null("SmokeShell")
	check("smoke veil shows a translucent shell",
		shell != null and shell.visible
		and (shell.material_override as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
		and (shell.material_override as StandardMaterial3D).albedo_color.a < 0.6)
	# Net truth: the thrown net is a visible arc, ends exact,
	# middle high, and the visual node really enters the world.
	var arc_from := Vector3(0, 1, 0)
	var arc_to := Vector3(3, 1, 0)
	check("net arc ends meet thrower and prey",
		main_scene.net_arc_point(arc_from, arc_to, 0.0) == arc_from
		and main_scene.net_arc_point(arc_from, arc_to, 1.0) == arc_to)
	check("net arc rides high in the middle",
		main_scene.net_arc_point(arc_from, arc_to, 0.5).y > 2.0)
	main_scene._throw_net_visual(arc_from, arc_to, true)
	var net_node = main_scene._world.get_node_or_null("NetArc")
	check("thrown net enters the world as a weighted dome",
		net_node != null and net_node.get_child_count() == 21)
	# Sound truth: every head and tail part sounds like itself,
	# no two share a pitch/length/slide/wave, all playable.
	var heard := {}
	var parts_heard := 0
	for part_id in Bloodlines.PARTS:
		if Bloodlines.PARTS[part_id]["slot"] in ["head", "tail"]:
			var tone: Dictionary = main_scene.part_tone(part_id)
			heard["%s_%s_%s_%s" % [tone["freq"], tone["dur"],
				tone["slide"], tone["wave"]]] = part_id
			parts_heard += 1
	check("all twelve head and tail parts sound distinct",
		parts_heard == 12 and heard.size() == 12)
	check("unknown part falls back to a plain tone",
		float(main_scene.part_tone("nope")["freq"]) == 440.0)
	# Every part wave renders through the one synth gate:
	# square and noise keep their shape, triangle reads sine.
	var waves_ok := true
	for part_id in Bloodlines.PARTS:
		if Bloodlines.PARTS[part_id]["slot"] in ["head", "tail"]:
			var tone: Dictionary = main_scene.part_tone(part_id)
			var params: Dictionary = UiSound.synth_params(
				float(tone["freq"]), float(tone["dur"]),
				float(tone["slide"]), String(tone["wave"]),
				0.0, 0.275)
			if params["wave"] not in ["sine", "square", "noise"] \
					or float(params["volume"]) <= 0.0 \
					or float(params["volume"]) > 0.9:
				waves_ok = false
	check("every part tone renders through the synth gate",
		waves_ok)
	# Cache truth: same pitch and length, different slide, is a
	# different banked sound, not a replay of the first.
	var cache_before: int = root.get_node("UiSound").cached_tones()
	main_scene._tone(440.0, 0.10, 900.0)
	main_scene._tone(440.0, 0.10, -900.0)
	check("tone bank keys on slide, not pitch alone",
		root.get_node("UiSound").cached_tones() == cache_before + 2)
	# Effect truth: every head and tail part shows itself with
	# its own geometry and color, unknown parts get nothing.
	var seen_fx := {}
	var parts_seen := 0
	for part_id in Bloodlines.PARTS:
		if Bloodlines.PARTS[part_id]["slot"] in ["head", "tail"]:
			var fx: Dictionary = main_scene.part_effect(part_id)
			seen_fx["%s_%s_%s" % [fx["kind"], fx["color"],
				fx["dur"]]] = part_id
			parts_seen += 1
	check("all twelve head and tail parts show distinct effects",
		parts_seen == 12 and seen_fx.size() == 12)
	check("unknown part has no effect",
		main_scene.part_effect("nope").is_empty())
	check("effect arc ends exact and rides its lift",
		main_scene.effect_arc_point(arc_from, arc_to, 0.0, 1.1)
			== arc_from
		and main_scene.effect_arc_point(arc_from, arc_to, 1.0, 1.1)
			== arc_to
		and absf(main_scene.effect_arc_point(
			arc_from, arc_to, 0.5, 1.1).y - 2.1) < 0.001)
	main_scene._part_effect_visual("ember_lob", arc_from, arc_to)
	var fx_node = main_scene._world.get_node_or_null("PartEffect")
	check("lobbed ember enters the world",
		fx_node != null and fx_node.get_child_count() == 1)
	main_scene._part_effect_visual("siphon", arc_from, arc_to)
	check("siphon beam enters the world",
		main_scene._world.get_children().filter(
			func(c): return "PartEffect" in String(c.name)
			).size() >= 2)
	main_scene._part_effect_visual("nope", arc_from, arc_to)
	check("unknown part throws no geometry",
		main_scene._world.get_children().filter(
			func(c): return "PartEffect" in String(c.name)
			).size() == 2)
	main_scene.queue_free()
	await process_frame
	# Limbs truth: Wings fly over anything, Burrow under bog.
	# Enemy briar wall across the whole field.
	var briar_wall = Battle.new()
	briar_wall.setup([
		Creatures.starter("gale", Vector2i(1, 2), "flyer"),
		Creatures.starter("kiln", Vector2i(1, 4), "walker"),
		Creatures.wild("briar", Vector2i(7, 2), _fixed_rng(), "thorn"),
	], 8, 6)
	for row in range(6):
		briar_wall._briar[Vector2i(2, row)] = {"turns": 2, "maker": "thorn", "team": "wild"}
	var fly_reach: Dictionary = briar_wall.reachable(briar_wall.unit("flyer"))
	check("wings cross enemy briar", fly_reach.has(Vector2i(3, 2)))
	check("wings do not land in enemy briar", not fly_reach.has(Vector2i(2, 2)))
	check("ground limbs stopped by briar wall",
		not briar_wall.reachable(briar_wall.unit("walker")).has(Vector2i(3, 4)))
	# Bog columns: doubled cost on the ground, free above/below.
	var bog_field = Battle.new()
	bog_field.setup([
		Creatures.starter("gale", Vector2i(1, 1), "flyer"),
		Creatures.starter("shell", Vector2i(1, 3), "digger"),
		Creatures.starter("kiln", Vector2i(1, 5), "walker"),
		Creatures.wild("mire", Vector2i(7, 2), _fixed_rng(), "swamp"),
	], 8, 6)
	for col in [2, 3]:
		for row in range(6):
			bog_field._bog[Vector2i(col, row)] = {"turns": 2, "maker": "swamp"}
	check("wings ignore bog cost",
		int(bog_field.reachable(bog_field.unit("flyer")).get(Vector2i(4, 1), 99)) == 3)
	check("burrow ignores bog cost",
		int(bog_field.reachable(bog_field.unit("digger")).get(Vector2i(4, 3), 99)) == 3)
	check("ground limbs pay bog cost",
		not bog_field.reachable(bog_field.unit("walker")).has(Vector2i(4, 5)))
	# Pounce truth: the leap crosses bodies, briar, and bog,
	# and still lands like a ground creature.
	var leap_field = Battle.new()
	leap_field.setup([
		Creatures.starter("fang", Vector2i(1, 2), "pouncer"),
		Creatures.starter("kiln", Vector2i(2, 2), "blocker"),
		Creatures.wild("briar", Vector2i(7, 2), _fixed_rng(), "thorn"),
	], 8, 6)
	for row in range(6):
		leap_field._briar[Vector2i(3, row)] = {"turns": 2, "maker": "thorn", "team": "wild"}
	var leap_reach: Dictionary = leap_field.reachable(leap_field.unit("pouncer"))
	check("pounce leaps over body and briar onto the foe side",
		leap_reach.has(Vector2i(4, 2)))
	check("pounce does not land on a body or in enemy briar",
		not leap_reach.has(Vector2i(2, 2)) and not leap_reach.has(Vector2i(3, 2)))
	leap_field._bog[Vector2i(4, 2)] = {"turns": 2, "maker": "thorn"}
	check("pounce ignores bog cost",
		int(leap_field.reachable(leap_field.unit("pouncer")).get(Vector2i(4, 2), 99)) == 3)
	# High ground truth: the condition names a real tile.
	var flat_field = Battle.new()
	flat_field.setup([
		Creatures.starter("shell", Vector2i(3, 2), "att"),
		Creatures.wild("fang", Vector2i(5, 2), _fixed_rng(), "def"),
	], 8, 6)
	check("high ground does not fire on a flat field",
		flat_field._gambit_target(flat_field.unit("att"), flat_field.foes_of(flat_field.unit("att")),
			"high_ground_in_reach", "shell").is_empty())
	var raised = Battle.new()
	raised.setup([
		Creatures.starter("shell", Vector2i(3, 2), "att"),
		Creatures.wild("fang", Vector2i(5, 2), _fixed_rng(), "def"),
	], 8, 6, {Vector2i(4, 2): 2})
	raised.unit("att")["gambits"] = [{"if": "high_ground_in_reach", "do": "take_ground"}]
	var took: Dictionary = raised.act("att")
	check("take ground climbs and heads",
		raised.unit("att")["pos"] == Vector2i(4, 2) and took["kind"] == "head")

	# Trail truth: limbs paint every hex crossed, landing clean.
	var trail = Battle.new()
	trail.setup([
		Creatures.starter("kiln", Vector2i(1, 2), "hopper"),
		Creatures.starter("briar", Vector2i(1, 4), "rooter"),
		Creatures.starter("mire", Vector2i(1, 6), "slider"),
		Creatures.wild("shell", Vector2i(7, 4), _fixed_rng(), "prey"),
	], 9, 8)
	trail.move_unit("hopper", Vector2i(4, 2))
	check("blast hop trails fire across crossed hexes",
		trail.fire_tiles().has(Vector2i(1, 2))
		and trail.fire_tiles().has(Vector2i(2, 2))
		and trail.fire_tiles().has(Vector2i(3, 2))
		and not trail.fire_tiles().has(Vector2i(4, 2)))
	trail.move_unit("rooter", Vector2i(4, 4))
	check("rootstride trails briar across crossed hexes",
		trail.briar_tiles().size() == 3
		and not trail.briar_tiles().has(Vector2i(4, 4)))
	trail.move_unit("slider", Vector2i(4, 6))
	check("slither trails bog across crossed hexes",
		trail.bog_tiles().size() == 3
		and not trail.bog_tiles().has(Vector2i(4, 6)))
	# Seedstorm sprouts along the hex path actually walked:
	# a connected chain, start to landing, no interpolated gaps.
	var storm = Battle.new()
	var stormer := Creatures.starter("gale", Vector2i(1, 1), "stormer")
	stormer["second"] = "briar"
	storm.setup([stormer,
		Creatures.wild("shell", Vector2i(8, 6), _fixed_rng(), "prey")], 9, 8)
	storm.move_unit("stormer", Vector2i(4, 4))
	var chain_ok := storm.briar_tiles().has(Vector2i(1, 1)) \
		and storm.briar_tiles().has(Vector2i(4, 4)) \
		and storm.briar_tiles().size() == Battle.dist(Vector2i(1, 1), Vector2i(4, 4)) + 1
	for pos in storm.briar_tiles():
		var linked := false
		for next in Battle.neighbors(pos):
			if storm.briar_tiles().has(next):
				linked = true
		chain_ok = chain_ok and linked
	check("seedstorm briar is the walked hex path", chain_ok)

	# Grove truth: healing +25% is every heal, not just pollen.
	var grove = Battle.new()
	grove.setup([
		Creatures.starter("briar", Vector2i(1, 2), "sapling"),
		Creatures.starter("briar", Vector2i(1, 4), "grovekin"),
		Creatures.wild("shell", Vector2i(7, 4), _fixed_rng(), "prey"),
	], 9, 8)
	grove.unit("sapling")["max_hp"] = 100
	grove.unit("sapling")["hp"] = 10
	grove._tick_statuses(grove.unit("sapling"))
	check("grove boosts sap skin regen", int(grove.unit("sapling")["hp"]) == 16)
	var iron = Battle.new()
	var ironroot := Creatures.starter("briar", Vector2i(2, 2), "ironroot")
	ironroot["second"] = "shell"
	iron.setup([ironroot,
		Creatures.starter("briar", Vector2i(2, 4), "grovekin"),
		Creatures.wild("shell", Vector2i(7, 4), _fixed_rng(), "prey")], 9, 8)
	iron.unit("ironroot")["max_hp"] = 100
	iron.unit("ironroot")["hp"] = 10
	iron.unit("ironroot")["moved_this_turn"] = false
	iron._end_turn_tiles(iron.unit("ironroot"))
	check("grove boosts ironroot regen", int(iron.unit("ironroot")["hp"]) == 16)

	# Blaze truth: burn +1 turn is every burn the squad lays.
	var blaze = Battle.new()
	blaze.setup([
		Creatures.starter("kiln", Vector2i(3, 2), "ember_a"),
		Creatures.starter("kiln", Vector2i(1, 4), "ember_b"),
		Creatures.wild("fang", Vector2i(4, 2), _fixed_rng(), "biter"),
	], 9, 8)
	blaze.head_attack("biter", "ember_a", {"no_crit": true})
	check("blaze lengthens char skin burn",
		int(blaze.unit("biter")["statuses"].get("burn", 0)) == 3)
	blaze._fire[Vector2i(4, 2)] = {"turns": 2, "maker": "ember_a"}
	blaze.unit("biter")["statuses"].erase("burn")
	blaze._end_turn_tiles(blaze.unit("biter"))
	check("blaze lengthens fire tile burn",
		int(blaze.unit("biter")["statuses"].get("burn", 0)) == 3)
	var firestorm = Battle.new()
	var storm_head := Creatures.starter("gale", Vector2i(3, 2), "firestorm")
	storm_head["second"] = "kiln"
	firestorm.setup([storm_head,
		Creatures.starter("kiln", Vector2i(1, 4), "ember_a"),
		Creatures.starter("kiln", Vector2i(1, 6), "ember_b"),
		Creatures.wild("shell", Vector2i(4, 2), _fixed_rng(), "prey")], 9, 8)
	firestorm.head_attack("firestorm", "prey", {"no_crit": true})
	check("blaze lengthens firestorm burn",
		int(firestorm.unit("prey")["statuses"].get("burn", 0)) == 3)

	# Status tell truth: every status the core lays reads on
	# the body, hidden until earned, stars for stun and KO.
	var tell_body := CreatureBody.build(
		Creatures.starter("kiln", Vector2i(0, 0), "tell"))
	var tells_built := true
	for status in CreatureBody.STATUS_TELLS:
		var tell = tell_body.get_node_or_null(
			CreatureBody.STATUS_TELLS[status])
		tells_built = tells_built and tell != null and not tell.visible
	check("every status has a hidden body tell", tells_built
		and CreatureBody.STATUS_TELLS.size() == 8)
	CreatureBody.apply_status_tells(tell_body,
		{"burn": 2, "root": 1}, false)
	check("active statuses show, inactive stay hidden",
		tell_body.get_node("BurnTell").visible
		and tell_body.get_node("RootTell").visible
		and not tell_body.get_node("PoisonTell").visible
		and not tell_body.get_node("MarkTell").visible
		and not tell_body.get_node("StunTell").visible)
	CreatureBody.apply_status_tells(tell_body, {}, true)
	check("stun stars show and cleared statuses hide",
		tell_body.get_node("StunTell").visible
		and not tell_body.get_node("BurnTell").visible)
	check("stun tell carries three orbiting stars",
		tell_body.get_node("StunTell").get_child_count() == 3
		and tell_body.get_node("MarkTell").get_child_count() == 4)
	# Persistent state tells: heat stacks, shield pool and
	# poison stacks read as counts on the body, clamped to
	# what the core can hold, hidden at zero.
	check("heat and shield tells start hidden",
		not tell_body.get_node("HeatTell").visible
		and not tell_body.get_node("ShieldTell").visible)
	CreatureBody.apply_state_tells(tell_body, 2, 10, 3)
	var heat_tell = tell_body.get_node("HeatTell")
	check("heat pips count the real stacks",
		heat_tell.visible
		and heat_tell.get_child(0).visible
		and heat_tell.get_child(1).visible
		and not heat_tell.get_child(2).visible)
	check("poison bubbles count the real stacks",
		tell_body.get_node("PoisonTell").get_child(2).visible)
	CreatureBody.apply_state_tells(tell_body, 9, 40, 1)
	check("tells clamp to what the core can hold",
		heat_tell.get_child(2).visible
		and not tell_body.get_node("PoisonTell").get_child(1).visible
		and is_equal_approx(CreatureBody.shield_scale(40),
			CreatureBody.shield_scale(20)))
	check("shield dome grows with the pool and hides at zero",
		tell_body.get_node("ShieldTell").visible
		and CreatureBody.shield_scale(20)
			> CreatureBody.shield_scale(5)
		and CreatureBody.shield_scale(5)
			> CreatureBody.shield_scale(0))
	CreatureBody.apply_state_tells(tell_body, 0, 0, 0)
	check("spent state hides its tells again",
		not heat_tell.visible
		and not tell_body.get_node("ShieldTell").visible)
	# Poise pips are real geometry, not font glyphs: the
	# block characters rendered as tofu, hiding the capture
	# meter. Hidden until battle, five pips, count honest.
	var poise_tell = tell_body.get_node_or_null("PoiseTell")
	check("poise pip row built hidden with five pips",
		poise_tell != null and not poise_tell.visible
		and poise_tell.get_child_count() == CreatureBody.POISE_PIPS
		and CreatureBody.POISE_PIPS == 5)
	check("poise pip count tracks the real fraction",
		CreatureBody.poise_filled(0.0, 40.0) == 0
		and CreatureBody.poise_filled(20.0, 40.0) == 3
		and CreatureBody.poise_filled(40.0, 40.0) == 5
		and CreatureBody.poise_filled(99.0, 40.0) == 5)
	check("junk poise invents no pips",
		CreatureBody.poise_filled(-5.0, 40.0) == 0
		and CreatureBody.poise_filled(10.0, 0.0) == 0
		and CreatureBody.poise_filled(NAN, 40.0) == 0
		and CreatureBody.poise_filled(10.0, NAN) == 0)
	CreatureBody.apply_poise_tell(tell_body, 16.0, 40.0, false)
	var pip0 = poise_tell.get_child(0)
	var pip4 = poise_tell.get_child(4)
	check("applied pips show filled tall, empty flat",
		poise_tell.visible
		and pip0.scale.y > pip4.scale.y
		and pip0.material_override.albedo_color
			!= pip4.material_override.albedo_color)
	CreatureBody.apply_poise_tell(tell_body, 0.0, 40.0, true)
	check("stunned pips turn green for the capture window",
		pip4.material_override.albedo_color.g
			> pip4.material_override.albedo_color.r
		and CreatureBody.poise_pip_spec(0, 5, true)["color"].g
			> CreatureBody.poise_pip_spec(0, 5, false)["color"].g)
	tell_body.free()

	# Starter identity: every bloodline's starter is its first
	# species by name, species field set for the body plan, and
	# no player ever meets a creature called a starter.
	var starters_named := true
	for bloodline in Creatures.SPECIES:
		var s = Creatures.starter(bloodline, Vector2i(0, 0))
		starters_named = starters_named \
			and String(s["name"]) == String(Creatures.SPECIES[bloodline][0]["name"]) \
			and String(s["species"]) == String(s["name"]) \
			and not String(s["name"]).to_lower().contains("starter")
	check("starters carry species names, never the word starter",
		starters_named)
	check("opening squad reads as creatures, not placeholders",
		Creatures.starter("kiln", Vector2i.ZERO)["name"] == "Ember Pup"
		and Creatures.starter("shell", Vector2i.ZERO)["name"] == "Crag Turtle"
		and Creatures.starter("gale", Vector2i.ZERO)["name"] == "Squall Jay")
	check("starters carry species identity, not one stat block",
		int(Creatures.starter("kiln", Vector2i.ZERO)["stats"]["power"]) > 24
		and int(Creatures.starter("shell", Vector2i.ZERO)["stats"]["guard"]) > 10
		and int(Creatures.starter("gale", Vector2i.ZERO)["stats"]["speed"]) > 10)

	# Locomotion is per limbs part, not one glide for all six:
	# wings hover at rest, ground limbs are still at rest,
	# slither travels by sway with no bob, blast hop out-jumps
	# burrow, and an unknown part keeps the generic walk.
	var wing_idle := CreatureRig.locomotion_pose("wings", 0.0, 1.0, 0.5)
	var ground_idle := CreatureRig.locomotion_pose("burrow", 0.0, 1.0, 0.5)
	check("wings hover at rest, ground limbs rest on ground",
		float(wing_idle["lift"]) > 0.1
		and float(ground_idle["lift"]) == 0.0
		and float(ground_idle["swing"]) == 0.0)
	var hop_peak := 0.0
	var burrow_peak := -1.0
	var slither_lift := 0.0
	var slither_sway := 0.0
	for i in range(120):
		var tt := float(i) * 0.05
		hop_peak = maxf(hop_peak, float(
			CreatureRig.locomotion_pose("blast_hop", 1.0, tt, 0.5)["lift"]))
		burrow_peak = maxf(burrow_peak, float(
			CreatureRig.locomotion_pose("burrow", 1.0, tt, 0.5)["lift"]))
		var sl := CreatureRig.locomotion_pose("slither", 1.0, tt, 0.5)
		slither_lift = maxf(slither_lift, absf(float(sl["lift"])))
		slither_sway = maxf(slither_sway, absf(float(sl["sway"])))
	check("blast hop arcs, burrow stays low, slither weaves",
		hop_peak > 0.25 and burrow_peak < 0.05
		and slither_lift == 0.0 and slither_sway > 0.2)
	# Slow patrols still step: the gait floor keeps legs
	# moving at near-zero real speed, never past full stride,
	# and no floor means speed alone tells the truth.
	check("gait floor keeps a slow patrol stepping",
		CreatureRig.moving_amount(0.1, 0.45) == 0.45
		and CreatureRig.moving_amount(0.1, 0.0) < 0.1)
	check("gait amount clamps at full stride",
		CreatureRig.moving_amount(9.0, 0.0) == 1.0
		and CreatureRig.moving_amount(0.0, 2.0) == 1.0)
	check("unknown limbs keep the generic walk",
		float(CreatureRig.locomotion_pose("", 0.0, 1.0, 0.5)["lift"]) == 0.0
		and float(CreatureRig.locomotion_pose("rootstride", 1.0, 0.4, 0.5)["swing"]) != 0.0)
	# Tier size survives the rig: the composer scales the Rig
	# node and breathing must multiply that, never replace it.
	var apex := CreatureBody.build({"id": "apex", "name": "Apex",
		"dominant": "kiln", "second": "", "tier": 4,
		"parts": {"head": "ember_lob", "limbs": "blast_hop",
			"hide": "char_skin", "tail": "smoke_veil"}})
	check("tier 4 body is built bigger and knows its limbs",
		apex.get_node("Rig").scale.x > 1.3
		and String(apex.get("limbs_part")) == "blast_hop")
	apex.free()
	# Torso blend truth: a chimera's build and skin carry its
	# second bloodline at the genome ratio, pure creatures
	# keep the dominant build exactly, and a stray ratio
	# clamps instead of inverting the body.
	var pure_scale: Vector3 = CreatureBody.TORSO_SCALES["kiln"]
	var blend_scale := CreatureBody.torso_scale("kiln", "shell", 0.34)
	check("chimera torso blends toward the second build",
		blend_scale.x > pure_scale.x and blend_scale.y < pure_scale.y
		and blend_scale.z > pure_scale.z
		and blend_scale.x < CreatureBody.TORSO_SCALES["shell"].x)
	check("pure and unknown-second torsos stay exact",
		CreatureBody.torso_scale("kiln", "", 0.34) == pure_scale
		and CreatureBody.torso_scale("kiln", "nope", 0.34) == pure_scale
		and CreatureBody.torso_scale("nope", "shell", 0.34) == Vector3.ONE)
	check("blend ratio clamps to the second build, never past",
		CreatureBody.torso_scale("kiln", "shell", 5.0)
			== CreatureBody.TORSO_SCALES["shell"]
		and CreatureBody.torso_scale("kiln", "shell", -1.0) == pure_scale)
	var pure_tint: Color = CreatureBody.COLORS["kiln"]
	var blend_tint := CreatureBody.body_tint("kiln", "gale", 0.34)
	check("chimera skin tints toward the second bloodline",
		blend_tint.b > pure_tint.b and blend_tint.r < pure_tint.r
		and blend_tint.b < CreatureBody.COLORS["gale"].b)
	check("pure skin keeps the dominant color exact",
		CreatureBody.body_tint("kiln", "", 0.34) == pure_tint
		and CreatureBody.body_tint("kiln", "nope", 0.34) == pure_tint
		and CreatureBody.body_tint("nope", "gale", 0.34) == Color.WHITE)
	var chimera_body := CreatureBody.build({"id": "blend", "name": "Blend",
		"dominant": "kiln", "second": "shell", "tier": 1,
		"look": {"pattern_ratio": 0.34},
		"parts": {"head": "ember_lob", "limbs": "blast_hop",
			"hide": "char_skin", "tail": "smoke_veil"}})
	check("built chimera wears the blended torso",
		chimera_body.get_node("Rig/Torso").scale == blend_scale)
	chimera_body.free()

	# Hide tells: every hide passive reads on the body while
	# live, by the core's own activation rules. Conditional
	# hides stay dark outside their window; a lit tell never
	# claims a passive that is not working.
	var hide_body := CreatureBody.build(
		Creatures.starter("kiln", Vector2i(0, 0), "hide"))
	var hide_tells_built := true
	for hide in CreatureBody.HIDE_TELLS:
		var htell = hide_body.get_node_or_null(
			CreatureBody.HIDE_TELLS[hide])
		hide_tells_built = hide_tells_built and htell != null \
			and not htell.visible and htell.get_child_count() >= 3
	check("every hide has a hidden body tell", hide_tells_built
		and CreatureBody.HIDE_TELLS.size() == 6)
	CreatureBody.apply_hide_tell(hide_body, "char_skin", true)
	check("live hide shows only its own tell",
		hide_body.get_node("CharTell").visible
		and not hide_body.get_node("SapTell").visible
		and not hide_body.get_node("SlipstreamTell").visible)
	CreatureBody.apply_hide_tell(hide_body, "char_skin", false)
	check("inactive hide hides its tell again",
		not hide_body.get_node("CharTell").visible)
	CreatureBody.apply_hide_tell(hide_body, "no_such_hide", true)
	check("unknown hide shows nothing",
		not hide_body.get_node("CharTell").visible
		and not hide_body.get_node("OozeTell").visible)
	hide_body.free()
	# Trait tell truth: a rare trait reads on the body at all
	# times, one shape per trait, and only the held trait shows.
	var trait_tells_ok := CreatureBody.TRAIT_TELLS.size() == 6
	for trait_id in CreatureBody.TRAIT_TELLS:
		var trait_creature := Creatures.starter(
			"kiln", Vector2i(0, 0), "trait_" + trait_id)
		trait_creature["trait"] = trait_id
		var trait_body := CreatureBody.build(trait_creature)
		for other in CreatureBody.TRAIT_TELLS:
			var ttell = trait_body.get_node_or_null(
				CreatureBody.TRAIT_TELLS[other])
			trait_tells_ok = trait_tells_ok and ttell != null \
				and ttell.visible == (other == trait_id) \
				and ttell.get_child_count() >= 2
		trait_body.free()
	check("every rare trait shows only its own body tell",
		trait_tells_ok)
	var plain_body := CreatureBody.build(
		Creatures.starter("kiln", Vector2i(0, 0), "plain"))
	var plain_dark := true
	for trait_id in CreatureBody.TRAIT_TELLS:
		plain_dark = plain_dark and not plain_body.get_node(
			CreatureBody.TRAIT_TELLS[trait_id]).visible
	check("no trait, no trait tell", plain_dark)
	CreatureBody.apply_trait_tell(plain_body, "tireless")
	check("trait gate lights exactly the named trait",
		plain_body.get_node("TirelessTell").visible
		and not plain_body.get_node("QuickbloodTell").visible)
	CreatureBody.apply_trait_tell(plain_body, "no_such_trait")
	check("unknown trait shows nothing",
		not plain_body.get_node("TirelessTell").visible)
	plain_body.free()
	var scent := duel("fang", "kiln")
	check("blood scent dark while foe is healthy",
		not scent["battle"].hide_passive_active(scent["att"]))
	scent["def"]["hp"] = 33 # 33*2 < 67: under half
	check("blood scent lights under half, same threshold as damage",
		scent["battle"].hide_passive_active(scent["att"]))
	scent["def"]["hp"] = 34 # 34*2 > 67: over half again
	check("blood scent darks again over half",
		not scent["battle"].hide_passive_active(scent["att"]))
	var slip := duel("gale", "kiln")
	check("slipstream dark outside its window",
		not slip["battle"].hide_passive_active(slip["att"]))
	slip["att"]["slipstream_active"] = true
	check("slipstream lights inside its window",
		slip["battle"].hide_passive_active(slip["att"]))
	var char_duel := duel("kiln", "briar")
	var down: Dictionary = char_duel["att"].duplicate()
	down["ko"] = true
	check("always-on hide lights while standing, dark when down",
		char_duel["battle"].hide_passive_active(char_duel["att"])
		and not char_duel["battle"].hide_passive_active(down))

	# Tile tells: painted hexes name kind, owner, and time left.
	var tt := duel("kiln", "briar")
	var tb = tt["battle"]
	check("bare hex has no tile tells",
		tb.tile_tells(Vector2i(0, 0)).is_empty())
	tb.fire_tiles()[Vector2i(2, 2)] = {"turns": 2, "maker": "att"}
	tb.briar_tiles()[Vector2i(2, 2)] = {"turns": 1, "maker": "def",
		"team": "wild"}
	tb.bog_tiles()[Vector2i(2, 2)] = {"turns": 2, "maker": "def"}
	var tells: Array = tb.tile_tells(Vector2i(2, 2))
	check("overlapping paints all show, none hidden by recolor",
		tells.size() == 3 and tells[0]["kind"] == "fire"
		and tells[1]["kind"] == "briar" and tells[2]["kind"] == "bog")
	check("tile owner resolves through maker and team field",
		tells[0]["team"] == "player" and tells[1]["team"] == "wild"
		and tells[2]["team"] == "wild")
	var spec2: Dictionary = Battle.tile_tell_spec(tells[0])
	var spec1: Dictionary = Battle.tile_tell_spec(tells[1])
	check("pips count maker-turns left, ring color names owner",
		int(spec2["pips"]) == 2 and int(spec1["pips"]) == 1
		and spec2["ring"] != spec1["ring"]
		and not bool(spec2["crown"]))
	tb.fire_tiles()[Vector2i(2, 2)] = {"turns": 999, "maker": "att",
		"permanent": true}
	var perm: Dictionary = Battle.tile_tell_spec(
		tb.tile_tells(Vector2i(2, 2))[0])
	check("permanent fire wears a crown, not 999 pips",
		bool(perm["crown"]) and int(perm["pips"]) == 0)


	# Gambit catalog completion: every drafted stage 3-6
	# condition names a real target, and a line that cannot
	# fire as written is skipped, never half fired.
	check("gambit catalog complete", Battle.GAMBIT_CONDITIONS.size() == 37
		and Battle.GAMBIT_ACTIONS.size() == 8)
	var gc = Battle.new()
	gc.setup([
		Creatures.starter("briar", Vector2i(2, 2), "healer"),
		Creatures.starter("shell", Vector2i(2, 4), "ally"),
		Creatures.wild("fang", Vector2i(5, 2), _fixed_rng(), "prey"),
		Creatures.wild("mire", Vector2i(6, 4), _fixed_rng(), "other"),
	], 9, 7)
	var gc_healer: Dictionary = gc.unit("healer")
	var gc_prey: Dictionary = gc.unit("prey")
	var gc_other: Dictionary = gc.unit("other")
	var gc_foes: Array = gc.foes_of(gc_healer)
	gc.unit("ally")["poise"] = float(gc.unit("ally")["poise_max"]) * 0.9
	check("ally_ko_risk names the poised ally",
		String(gc._gambit_target(gc_healer, gc_foes, "ally_ko_risk", "briar").get("id", "")) == "ally")
	gc.apply_status(gc_prey, "mark", 2)
	check("foe_unmarked skips the marked foe",
		String(gc._gambit_target(gc_healer, gc_foes, "foe_unmarked", "briar").get("id", "")) == "other")
	gc.apply_status(gc_prey, "poison", 2)
	check("foe_unpoisoned skips the poisoned foe",
		String(gc._gambit_target(gc_healer, gc_foes, "foe_unpoisoned", "briar").get("id", "")) == "other")
	gc.apply_status(gc.unit("ally"), "burn", 2)
	gc.unit("ally")["statuses"]["smoke_veil"] = 2
	check("ally_statused counts harm, not the veil",
		String(gc._gambit_target(gc_healer, gc_foes, "ally_statused", "briar").get("id", "")) == "ally")
	gc_prey["keep"] = true
	gc_prey["poise"] = float(gc_prey["poise_max"]) * 0.9
	check("foe conditions read any foe",
		String(gc._gambit_target(gc_healer, gc_foes, "keep_foe_poised", "briar").get("id", "")) == "prey"
		and String(gc._gambit_target(gc_healer, gc_foes, "keep_foe_healthy", "briar").get("id", "")) == "prey")
	check("no_nets_left waits while nets remain",
		gc._gambit_target(gc_healer, gc_foes, "no_nets_left", "briar").is_empty())
	gc.nets = 0
	check("no_nets_left fires at zero nets",
		not gc._gambit_target(gc_healer, gc_foes, "no_nets_left", "briar").is_empty())
	gc_other["trait"] = "quickblood"
	check("rare_trait_foe finds the trait",
		String(gc._gambit_target(gc_healer, gc_foes, "rare_trait_foe", "briar").get("id", "")) == "other")
	gc.fire_tiles()[gc_prey["pos"]] = {"turns": 2, "maker": "healer"}
	gc.briar_tiles()[gc_other["pos"]] = {"turns": 2, "maker": "healer", "team": "player"}
	check("tile conditions read painted hexes",
		String(gc._gambit_target(gc_healer, gc_foes, "foe_on_fire_tile", "briar").get("id", "")) == "prey"
		and String(gc._gambit_target(gc_healer, gc_foes, "foe_in_briar", "briar").get("id", "")) == "other")
	gc.unit("ally")["ct"] = 80.0
	gc_other["ct"] = 90.0
	check("acts-soon conditions read the turn counter",
		String(gc._gambit_target(gc_healer, gc_foes, "ally_next_turn_soon", "briar").get("id", "")) == "ally"
		and String(gc._gambit_target(gc_healer, gc_foes, "foe_next_turn_soon", "briar").get("id", "")) == "other")
	gc.fire_tiles()[gc_healer["pos"]] = {"turns": 2, "maker": "prey"}
	check("self_on_fire_tile names self",
		String(gc._gambit_target(gc_healer, gc_foes, "self_on_fire_tile", "briar").get("id", "")) == "healer")
	gc_other["warlord"] = true
	check("foe_is_warlord finds the warlord creature",
		String(gc._gambit_target(gc_healer, gc_foes, "foe_is_warlord", "briar").get("id", "")) == "other")
	check("squad conditions stay quiet while even",
		gc._gambit_target(gc_healer, gc_foes, "only_keep_left", "briar").is_empty()
		and gc._gambit_target(gc_healer, gc_foes, "foes_outnumber_us", "briar").is_empty()
		and gc._gambit_target(gc_healer, gc_foes, "ally_count_down", "briar").is_empty())
	gc.unit("ally")["ko"] = true
	check("ally_count_down and outnumbered fire together",
		not gc._gambit_target(gc_healer, gc_foes, "ally_count_down", "briar").is_empty()
		and not gc._gambit_target(gc_healer, gc_foes, "foes_outnumber_us", "briar").is_empty())
	gc_other["ko"] = true
	check("only_keep_left when one foe stands alone",
		String(gc._gambit_target(gc_healer, gc.foes_of(gc_healer), "only_keep_left", "briar").get("id", "")) == "prey")
	# Tail-side truth: gc_healer's Pollen Puff serves allies.
	check("tail warning names the mismatch",
		gc.gambit_line_warning(gc_healer, {"if": "foe_weakest", "do": "tail"}) != ""
		and gc.gambit_line_warning(gc_healer, {"if": "ally_under_half", "do": "tail"}) == ""
		and gc.gambit_line_warning(gc_healer, {"if": "foe_weakest", "do": "net"}) != "")
	var skip = Battle.new()
	skip.setup([
		Creatures.starter("briar", Vector2i(2, 2), "healer"),
		Creatures.wild("fang", Vector2i(3, 2), _fixed_rng(), "prey"),
	], 8, 6)
	skip.unit("healer")["gambits"] = [
		{"if": "foe_weakest", "do": "tail"},
		{"if": "always_nearest", "do": "head"},
	]
	var prey_hp: int = skip.unit("prey")["hp"]
	var skipped: Dictionary = skip.act("healer")
	check("mismatched tail line skipped, next line fires",
		skipped["kind"] == "head" and int(skipped["gambit_line"]) == 1
		and int(skip.unit("prey")["hp"]) < prey_hp)
	var net_skip = Battle.new()
	net_skip.setup([
		Creatures.starter("shell", Vector2i(2, 2), "netter"),
		Creatures.wild("fang", Vector2i(3, 2), _fixed_rng(), "prey"),
	], 8, 6)
	net_skip.unit("prey")["keep"] = true
	net_skip.unit("netter")["gambits"] = [{"if": "stunned_keep_foe", "do": "net"}]
	net_skip.unit("prey")["stun_turns"] = 1
	net_skip.nets = 0
	var netless: Dictionary = net_skip.act("netter")
	check("net line without nets falls back, think label honest",
		netless["kind"] == "wait" and int(netless["gambit_line"]) == -1)
	# Retreat leaves fire and gains distance from every foe.
	var flee = Battle.new()
	flee.setup([
		Creatures.starter("kiln", Vector2i(4, 3), "runner"),
		Creatures.wild("fang", Vector2i(5, 3), _fixed_rng(), "chaser"),
	], 9, 7)
	flee.fire_tiles()[Vector2i(4, 3)] = {"turns": 2, "maker": "chaser"}
	flee.unit("runner")["gambits"] = [{"if": "self_on_fire_tile", "do": "retreat"}]
	var fled: Dictionary = flee.act("runner")
	check("retreat off fire, away from the foe",
		fled["kind"] == "retreat"
		and not flee.fire_tiles().has(flee.unit("runner")["pos"])
		and Battle.dist(flee.unit("runner")["pos"], flee.unit("chaser")["pos"]) > 1)


	# Tile interaction truth (DESIGN): fire spreads into briar,
	# bog puts out fire. One paint_tile gate owns every paint.
	var tiles_b = Battle.new()
	tiles_b.setup([
		Creatures.starter("kiln", Vector2i(1, 1), "pyro"),
		Creatures.wild("mire", Vector2i(7, 5), _fixed_rng(), "soaker"),
	], 9, 7)
	# Connected briar patch catches hex to hex; a lone patch
	# across a gap does not.
	tiles_b.paint_tile("briar", Vector2i(3, 2), "soaker", "wild")
	tiles_b.paint_tile("briar", Vector2i(4, 2), "soaker", "wild")
	tiles_b.paint_tile("briar", Vector2i(5, 2), "soaker", "wild")
	tiles_b.paint_tile("briar", Vector2i(7, 2), "soaker", "wild")
	tiles_b.paint_tile("fire", Vector2i(2, 2), "pyro")
	check("fire spreads through connected briar, not across a gap",
		tiles_b.fire_tiles().has(Vector2i(3, 2))
		and tiles_b.fire_tiles().has(Vector2i(5, 2))
		and not tiles_b.fire_tiles().has(Vector2i(7, 2)))
	check("ignited briar fire is ordinary and pyro owned",
		int(tiles_b.fire_tiles()[Vector2i(4, 2)]["turns"]) == 2
		and not bool(tiles_b.fire_tiles()[Vector2i(4, 2)].get("permanent", false))
		and String(tiles_b.fire_tiles()[Vector2i(4, 2)]["maker"]) == "pyro")
	# Bog erases fire on its hex, permanent included, and fire
	# will not take on bogged ground.
	tiles_b.paint_tile("fire", Vector2i(2, 4), "pyro", "", true)
	tiles_b.paint_tile("bog", Vector2i(2, 4), "soaker")
	check("bog puts out even permanent fire",
		not tiles_b.fire_tiles().has(Vector2i(2, 4))
		and tiles_b.bog_tiles().has(Vector2i(2, 4)))
	check("fire will not take on bog",
		not tiles_b.paint_tile("fire", Vector2i(2, 4), "pyro")
		and not tiles_b.fire_tiles().has(Vector2i(2, 4)))
	# Wet briar never catches and breaks the chain.
	tiles_b.paint_tile("briar", Vector2i(3, 5), "soaker", "wild")
	tiles_b.paint_tile("bog", Vector2i(3, 5), "soaker")
	tiles_b.paint_tile("briar", Vector2i(4, 5), "soaker", "wild")
	tiles_b.paint_tile("fire", Vector2i(2, 5), "pyro")
	check("wet briar breaks the fire chain",
		not tiles_b.fire_tiles().has(Vector2i(3, 5))
		and not tiles_b.fire_tiles().has(Vector2i(4, 5)))
	# Briar planted beside fire catches, owned by the fire maker.
	tiles_b.paint_tile("briar", Vector2i(1, 5), "soaker", "wild")
	check("briar planted beside fire catches",
		tiles_b.fire_tiles().has(Vector2i(1, 5))
		and String(tiles_b.fire_tiles()[Vector2i(1, 5)]["maker"]) == "pyro")
	# Integration: Ember Lob on bogged ground still burns the
	# creature, but leaves no fire tile behind.
	var bog_duel := duel("kiln", "mire")
	bog_duel["battle"].paint_tile("bog", Vector2i(4, 2), "def")
	bog_duel["battle"].head_attack("att", "def", {"no_crit": true})
	check("ember on bog burns creature, leaves no fire tile",
		bog_duel["def"]["statuses"].has("burn")
		and not bog_duel["battle"].fire_tiles().has(Vector2i(4, 2)))

	# Cleanse tail: Pollen Puff heals and washes every harmful
	# status off, keeps the veil, and ally_statused then rests.
	var cl := Battle.new()
	cl.setup([
		Creatures.starter("briar", Vector2i(2, 2), "healer"),
		Creatures.starter("shell", Vector2i(2, 4), "ally"),
		Creatures.wild("fang", Vector2i(5, 2), _fixed_rng(), "prey"),
	], 9, 7)
	var cl_ally: Dictionary = cl.unit("ally")
	cl_ally["hp"] = int(cl_ally["max_hp"]) - 30
	for status in Battle.HARMFUL_STATUSES:
		cl.apply_status(cl_ally, status, 2)
	cl_ally["statuses"]["smoke_veil"] = 2
	var cl_result := cl.tail_skill("healer", "ally")
	check("pollen puff cleanses every harmful status, keeps the veil",
		bool(cl_result["ok"])
		and (cl_result["cleansed"] as Array).size() == Battle.HARMFUL_STATUSES.size()
		and cl_ally["statuses"].has("smoke_veil")
		and cl_ally["statuses"].size() == 1)
	check("pollen puff still heals while it cleanses",
		int(cl_result["healed"]) > 0
		and int(cl_ally["hp"]) > int(cl_ally["max_hp"]) - 30)
	check("ally_statused rests after the cleanse",
		cl._gambit_target(cl.unit("healer"), cl.foes_of(cl.unit("healer")),
			"ally_statused", "briar").is_empty())
	var cl_clean := cl.tail_skill("healer", "ally")
	check("pollen on a clean ally cleanses nothing, still lands",
		bool(cl_clean["ok"]) and (cl_clean["cleansed"] as Array).is_empty())

	# Compound gambits: AND binds to the named foe, NOT vetoes,
	# squad and ally clauses gate on the field.
	var comp = Battle.new()
	comp.setup([
		Creatures.starter("kiln", Vector2i(2, 2), "att"),
		Creatures.wild("fang", Vector2i(3, 2), _fixed_rng(), "prey"),
		Creatures.wild("mire", Vector2i(5, 2), _fixed_rng(), "other"),
	], 9, 7)
	comp.apply_status(comp.unit("prey"), "poison", 2)
	comp.unit("prey")["poise"] = float(comp.unit("prey")["poise_max"]) * 0.9
	comp.unit("att")["gambits"] = [
		{"if": "foe_poisoned", "and": "foe_poised", "do": "head"},
		{"if": "always_nearest", "do": "wait"},
	]
	var comp_hit: Dictionary = comp.act("att")
	check("AND fires when one foe is poisoned and poised",
		int(comp_hit["gambit_line"]) == 0
		and String(comp_hit["target"]) == "prey"
		and String(comp_hit["gambit_text"]).contains(" and "))
	var split = Battle.new()
	split.setup([
		Creatures.starter("kiln", Vector2i(2, 2), "att"),
		Creatures.wild("fang", Vector2i(3, 2), _fixed_rng(), "prey"),
		Creatures.wild("mire", Vector2i(5, 2), _fixed_rng(), "other"),
	], 9, 7)
	split.apply_status(split.unit("prey"), "poison", 2)
	split.unit("other")["poise"] = float(split.unit("other")["poise_max"]) * 0.9
	split.unit("att")["gambits"] = [
		{"if": "foe_poisoned", "and": "foe_poised", "do": "head"},
		{"if": "always_nearest", "do": "wait"},
	]
	var split_hit: Dictionary = split.act("att")
	check("AND does not borrow the clause from another foe",
		int(split_hit["gambit_line"]) == 1
		and String(split_hit["kind"]) == "wait")
	var veto = Battle.new()
	veto.setup([
		Creatures.starter("kiln", Vector2i(2, 2), "att"),
		Creatures.wild("fang", Vector2i(3, 2), _fixed_rng(), "prey"),
	], 9, 7)
	veto.apply_status(veto.unit("prey"), "mark", 2)
	veto.unit("att")["gambits"] = [
		{"if": "foe_weakest", "not": "foe_marked", "do": "head"},
		{"if": "always_nearest", "do": "wait"},
	]
	var veto_hit: Dictionary = veto.act("att")
	check("NOT vetoes the marked foe, next line reads",
		int(veto_hit["gambit_line"]) == 1)
	veto.unit("prey")["statuses"].erase("mark")
	var veto_clear: Dictionary = veto.act("att")
	check("NOT lets the unmarked foe through",
		int(veto_clear["gambit_line"]) == 0
		and String(veto_clear["gambit_text"]).contains("and not"))
	var gate_b = Battle.new()
	gate_b.setup([
		Creatures.starter("kiln", Vector2i(2, 2), "att"),
		Creatures.starter("shell", Vector2i(2, 4), "ally"),
		Creatures.wild("fang", Vector2i(3, 2), _fixed_rng(), "prey"),
	], 9, 7)
	var gateb_att: Dictionary = gate_b.unit("att")
	var gateb_foes: Array = gate_b.foes_of(gateb_att)
	var gateb_target: Dictionary = gate_b.unit("prey")
	check("squad AND clause gates on the field",
		not gate_b.gambit_line_fires(gateb_att, gateb_foes, gateb_target,
			{"if": "foe_weakest", "and": "no_nets_left", "do": "head"}, "kiln"))
	gate_b.nets = 0
	check("squad AND clause opens at zero nets",
		gate_b.gambit_line_fires(gateb_att, gateb_foes, gateb_target,
			{"if": "foe_weakest", "and": "no_nets_left", "do": "head"}, "kiln"))
	gate_b.unit("ally")["hp"] = int(gate_b.unit("ally")["max_hp"]) / 4
	check("ally AND clause gates on the field",
		gate_b.gambit_line_fires(gateb_att, gateb_foes, gateb_target,
			{"if": "foe_weakest", "and": "ally_under_half", "do": "head"}, "kiln")
		and not gate_b.gambit_line_fires(gateb_att, gateb_foes, gateb_target,
			{"if": "foe_weakest", "not": "ally_under_half", "do": "head"}, "kiln"))
	var drainer = Battle.new()
	drainer.setup([
		Creatures.starter("mire", Vector2i(2, 2), "att"),
		Creatures.starter("fang", Vector2i(2, 4), "marker"),
		Creatures.wild("shell", Vector2i(3, 2), _fixed_rng(), "prey"),
	], 9, 7)
	check("siphon is sound when the AND clause names poison",
		drainer.gambit_line_warning(drainer.unit("att"),
			{"if": "foe_weakest", "and": "foe_poisoned", "do": "tail"}) == ""
		and drainer.gambit_line_warning(drainer.unit("att"),
			{"if": "foe_weakest", "do": "tail"}) != "")
	check("mark warns when the AND clause names a marked foe",
		drainer.gambit_line_warning(drainer.unit("marker"),
			{"if": "foe_weakest", "and": "foe_marked", "do": "tail"}) != ""
		and drainer.gambit_line_warning(drainer.unit("marker"),
			{"if": "foe_weakest", "not": "foe_marked", "do": "tail"}) == "")
	check("unknown and trivial clauses warn in plain words",
		drainer.gambit_line_warning(drainer.unit("att"),
			{"if": "foe_weakest", "and": "foe_sparkly", "do": "head"}) != ""
		and drainer.gambit_line_warning(drainer.unit("att"),
			{"if": "foe_weakest", "not": "always_nearest", "do": "head"}) != ""
		and drainer.gambit_line_warning(drainer.unit("att"),
			{"if": "foe_weakest", "and": "foe_poised", "do": "head"}) == "")
	check("compound line reads as one sentence",
		Battle.gambit_line_text({"if": "foe_poisoned", "and": "foe_poised", "do": "tail"})
			== "Foe: poisoned and Foe: poise over 70%")

	# Eyes live: idle blinks briefly and rarely, phases never
	# share a rhythm, KO sleeps shut, capture stares, stun
	# flutters half-lidded, victory squints.
	var eye_min := 1.0
	var eye_open_samples := 0
	var eye_samples := 0
	var phases_desync := false
	for i in range(600):
		var et := float(i) * 0.02
		var eo := CreatureRig.eye_open(et, 0.5, "idle")
		eye_min = minf(eye_min, eo)
		eye_samples += 1
		if eo > 0.95:
			eye_open_samples += 1
		if absf(eo - CreatureRig.eye_open(et, 3.1, "idle")) > 0.5:
			phases_desync = true
	check("idle eyes blink shut briefly, open most of the time",
		eye_min < 0.2
		and float(eye_open_samples) / float(eye_samples) > 0.85)
	check("creatures never blink in lockstep", phases_desync)
	check("ko eyes shut, capture eyes wide",
		CreatureRig.eye_open(1.0, 0.5, "ko") < 0.15
		and CreatureRig.eye_open(1.0, 0.5, "capture") == 1.0)
	var stun_ok := true
	var victory_ok := true
	for i in range(120):
		var et2 := float(i) * 0.05
		var so := CreatureRig.eye_open(et2, 0.5, "stun")
		var vo := CreatureRig.eye_open(et2, 0.5, "victory")
		stun_ok = stun_ok and so > 0.25 and so < 0.75
		victory_ok = victory_ok and vo > 0.4 and vo < 0.75
	check("stun flutters half-lidded, victory squints",
		stun_ok and victory_ok)
	check("unknown eye mode blinks like idle",
		CreatureRig.eye_open(3.3, 0.5, "sparkly")
		== CreatureRig.eye_open(3.3, 0.5, "idle"))
	var eyed := CreatureBody.build({"id": "eyed", "name": "Eyed",
		"dominant": "gale", "second": "mire", "tier": 1,
		"parts": {"head": "arc_beak", "limbs": "wings",
			"hide": "slipstream", "tail": "tailwind"}})
	var eye_l = eyed.get_node_or_null("Rig/Head/EyeL")
	var eye_r = eyed.get_node_or_null("Rig/Head/EyeR")
	check("built body carries blinkable eye pivots",
		eye_l != null and eye_r != null
		and eye_l.get_child_count() == 4
		and eye_r.get_child_count() == 4)
	eyed.free()
	# A body built for a knocked out creature is already down:
	# settled KO state and stars, wherever it is shown. An
	# awake body builds idle with stars hidden.
	var downed := CreatureBody.build({"id": "downed", "name": "Downed",
		"dominant": "kiln", "second": "", "tier": 1, "ko_days": 1,
		"parts": {"head": "ember_lob", "limbs": "blast_hop",
			"hide": "char_skin", "tail": "smoke_veil"}})
	check("knocked out body builds down with stars",
		String(downed.get("state")) == "ko"
		and downed.get_node("StunTell").visible)
	downed.free()
	var awake_body := CreatureBody.build({"id": "awake", "name": "Awake",
		"dominant": "kiln", "second": "", "tier": 1, "ko_days": 0,
		"parts": {"head": "ember_lob", "limbs": "blast_hop",
			"hide": "char_skin", "tail": "smoke_veil"}})
	check("awake body builds idle, stars hidden",
		String(awake_body.get("state")) == "idle"
		and not awake_body.get_node("StunTell").visible)
	awake_body.free()

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
