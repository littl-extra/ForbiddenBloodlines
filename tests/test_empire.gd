extends SceneTree
## Empire state gates: one roster and pantry across map, farm and
## lab; capture to worker to fusion; save and load round trip.
## Run: godot --headless --fixed-fps 60 -s tests/test_empire.gd

const GameState = preload("res://src/game_state.gd")
const Creatures = preload("res://src/creatures.gd")
const UiSound = preload("res://src/ui_sound.gd")
const Settings = preload("res://src/settings.gd")
const SettingsPanel = preload("res://src/settings_panel.gd")
const SettingsLive = preload("res://src/settings_live.gd")
const PauseToolkit = preload(
	"res://addons/pause_toolkit/pause_toolkit.gd")
const ScreenScale = preload("res://src/screen_scale.gd")
const CreatureBody = preload("res://src/creature_body.gd")
const Textures = preload("res://addons/skins/textures.gd")
const PlayerAvatar = preload("res://src/player_avatar.gd")
const Haptics = preload("res://addons/haptics/haptics.gd")
const WeatherAir = preload("res://src/weather_air.gd")
const MarchChip = preload("res://src/march_chip.gd")
const Battle = preload("res://src/battle.gd")

class FakeTree:
	extends RefCounted
	var scene := ""
	func change_scene_to_file(path: String) -> int:
		scene = path
		return OK


var fails := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if ok:
		passes += 1
	else:
		fails += 1


func _catch(gs) -> String:
	var den: Dictionary = gs.expedition.node_by_id("den_briar")
	var wild: Dictionary = gs.expedition.battle_roster(den).filter(
		func(u): return u.get("wild", false))[0]
	gs.expedition.warband_pos = den["pos"]
	gs.expedition.resolve_battle(den, false, [wild], 0)
	return String(wild["id"])


func _init() -> void:
	var gs = GameState.new()
	gs.new_game(42)
	check("one shared pantry object",
		gs.homestead.inventory == gs.inventory and gs.expedition.inventory == gs.inventory)
	check("pantry holds nets and seeds",
		int(gs.inventory["net"]) == 3 and int(gs.inventory["wheat_seed"]) > 0)
	check("roster starts at one", gs.roster().size() == 1)
	# Workers are earned at first capture (FB-21), in core:
	# no door (farm bulk, roster toggle) may assign before it.
	check("work refuses before first capture",
		not gs.assign_to_work(String(gs.roster()[0]["id"])))
	check("refused worker stays marching, no post held",
		String(gs.roster()[0].get("assignment", "squad")) == "squad"
		and gs.homestead.workers.is_empty())

	# Capture on the map, put it to work on the farm.
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	var den: Dictionary = gs.expedition.node_by_id("den_briar")
	var captured: Dictionary = Creatures.wild("briar", Vector2i(6, 2), rng, "cap_briar")
	gs.expedition.warband_pos = den["pos"]
	gs.expedition.resolve_battle(den, true, [captured], 0)
	check("capture joins empire roster", gs.roster().size() == 2)
	check("first capture unlocks workers", gs.workers_unlocked())
	check("locked toggle names its earn source",
		GameState.work_toggle_text(false, "squad", false)
		== "Capture to work")
	check("toggle names the tap it makes, recall plain",
		GameState.work_toggle_text(true, "squad", false)
		== "Send to work"
		and GameState.work_toggle_text(true, "working", false)
		== "Recall to squad"
		and GameState.work_toggle_text(false, "working", false)
		== "Recall to squad")
	# Second bloodline job has a door (TODO 8): the card
	# toggle cycles squad, dominant job, second job, recall.
	# Rank for the second job existed in core with no way
	# for the player to pick it, so a hybrid could never
	# fill the missing chore. Pure and rankless-second
	# creatures keep the plain two-state toggle.
	var hybrid := {"id": "hy_briar", "name": "Thorn Hare",
		"dominant": "briar", "second": "mire", "tier": 2,
		"assignment": "squad"}
	check("toggle cycle starts at dominant job",
		GameState.next_work_job(hybrid) == "farm")
	hybrid["assignment"] = "working"
	hybrid["assigned_job"] = "farm"
	check("toggle cycle offers second job next",
		GameState.next_work_job(hybrid) == "water_brew"
		and GameState.work_toggle_text_for(true, hybrid, false)
		== "Work: Water and Brew")
	hybrid["assigned_job"] = "water_brew"
	check("toggle cycle recalls after second job",
		GameState.next_work_job(hybrid) == ""
		and GameState.work_toggle_text_for(true, hybrid, false)
		== "Recall to squad")
	var pure := {"id": "pu_briar", "dominant": "briar",
		"second": "", "tier": 2, "assignment": "working",
		"assigned_job": "farm"}
	var rankless := {"id": "rk_briar", "dominant": "briar",
		"second": "mire", "tier": 1, "assignment": "working",
		"assigned_job": "farm"}
	check("pure and rankless second keep plain recall",
		GameState.next_work_job(pure) == ""
		and GameState.next_work_job(rankless) == "")
	check("capture assigned to farm work", gs.assign_to_work("cap_briar"))
	check("worker stands on homestead roster", gs.homestead.workers.size() == 1)
	check("worker job is farm", String(gs.roster()[1]["assigned_job"]) == "farm")
	check("assign log names the job in plain words",
		gs.homestead.log_lines.any(func(line): return \
			String(line).ends_with("assigned to Farm.")))
	check("back to squad", gs.assign_to_squad("cap_briar") and gs.homestead.workers.is_empty())

	# End day feeds everyone and grows bond on favorites.
	gs.inventory["bread"] = 10
	gs.inventory["ember_pepper_skewer"] = 10
	gs.inventory["omelet"] = 10
	gs.inventory["turnip_stew"] = 10
	var result: Dictionary = gs.end_day()
	check("end day feeds the roster", result["feeding"]["fed"].size() == 2)
	check("favorite meals grow bond", int(gs.roster()[0]["bond"]) >= 1)

	# Night report names consequences, never raw counts or ids.
	var report := String(result["report"])
	check("night report titled", report.begins_with("Night report, day "))
	check("night report names a bonded creature",
		report.contains("ate a favorite") and report.contains("Bond +1"))
	check("night report hides raw ids",
		not report.contains("p_kiln") and not report.contains("{"))
	var den_node: Dictionary = gs.expedition.node_by_id("den_briar")
	den_node["respawn_days"] = 1
	gs.roster()[1]["ko_days"] = 1
	gs.inventory["bread"] = 0
	gs.inventory["ember_pepper_skewer"] = 0
	gs.inventory["omelet"] = 0
	gs.inventory["turnip_stew"] = 0
	gs.inventory["roast_meat"] = 0
	gs.inventory["elixir"] = 0
	var night2: Dictionary = gs.end_day()
	var report2 := String(night2["report"])
	check("night report names the hungry", report2.contains("went hungry"))
	check("night report names who woke", report2.contains("woke up"))
	check("night report names refilled den",
		report2.contains("Wild creatures returned to"))
	check("expedition reports respawn and woke",
		night2["expedition"]["respawned"].has("den_briar")
		and night2["expedition"]["woke"].size() == 1)

	gs.inventory["turnip_stew"] = 10
	# Fusion locks at two owned: capture a third first.
	# The third is a foe the Bog Den fields (mire);
	# naming a Gale at the Briar den was the bypass
	# core now refuses.
	var bog: Dictionary = gs.expedition.node_by_id("den_mire")
	var cap2: Dictionary = Creatures.wild("mire", Vector2i(6, 3), rng, "cap_mire")
	gs.expedition.warband_pos = bog["pos"]
	gs.expedition.resolve_battle(bog, true, [cap2], 0)
	# Fuse from the roster once bond is full.
	for creature in gs.roster():
		creature["bond"] = 3
	var fuse_result: Dictionary = gs.fuse("cap_briar", "p_kiln", {"meal": "turnip_stew"})
	check("fusion from roster works", bool(fuse_result["ok"]))
	check("child on roster, parents in codex",
		gs.roster().size() == 2 and gs.codex.size() == 2)
	check("bread spent from shared pantry", int(gs.inventory["turnip_stew"]) < 10)
	var child: Dictionary = fuse_result["child"]
	check("child is briar kiln tier 2",
		child["dominant"] == "briar" and child["second"] == "kiln" and int(child["tier"]) == 2)

	# Save and load round trip. Two Cores stand only
	# where they were paid (2026-12-29 watchdog:
	# cores are earned at load), so the round trip
	# earns them first: both strongholds claimed
	# and one Spire win pay exactly two.
	gs.expedition.warband_pos = Vector2i(4, 4)
	gs.expedition.node_by_id("stronghold_swarm")["claimed"] = true
	gs.expedition.node_by_id("stronghold_wall")["claimed"] = true
	gs.expedition.ascension_wins = 1
	gs.inventory["heirloom_core"] = 2
	# Retired parents stand at nights lived
	# (2026-12-30 watchdog): the round trip earns
	# its codex nights first. The road stands at
	# days marched too (same day): both strongholds
	# and a Spire win are 355 hexes of road, so the
	# round trip earns its march first, day 12.
	# Restated 2026-12-31: wins stand at road
	# marched together, and the tree through home,
	# the warband at 4,4, both holds, and the Spire
	# runs 394, so the march stands day 14.
	gs.expedition.day = 14
	gs.homestead.clock.day = 14
	var saved := gs.save_game("user://test_empire_save.json")
	check("save writes", saved)
	var gs2 = GameState.new()
	check("load reads", gs2.load_game("user://test_empire_save.json"))
	check("loaded roster matches", gs2.roster().size() == gs.roster().size())
	check("loaded codex matches", gs2.codex.size() == 2)
	check("loaded warband position", gs2.expedition.warband_pos == Vector2i(4, 4))
	check("loaded inventory", int(gs2.inventory["heirloom_core"]) == 2)
	check("loaded child keeps parts",
		String(gs2.roster()[1]["parts"].get("head", "")) != "")
	DirAccess.remove_absolute("user://test_empire_save.json")

	# Roster summary counts real states, never a blanket claim.
	var gs3 = GameState.new()
	gs3.new_game(9)
	check("summary all marching at start",
		gs3.roster_summary() == "Roster: 1 marching.")
	gs3.roster().append(Creatures.starter("shell", Vector2i(1, 3), "p_shell"))
	gs3.roster().append(Creatures.starter("gale", Vector2i(1, 5), "p_gale"))
	gs3.roster().append(Creatures.starter("briar", Vector2i(1, 7), "p_briar"))
	gs3.assign_to_work(String(gs3.roster()[0]["id"]))
	gs3.roster()[1]["ko_days"] = 1
	gs3.roster()[2]["hungry"] = true
	check("summary splits working, KO, hungry",
		gs3.roster_summary() == "Roster: 2 marching, 1 working, 1 knocked out, 1 hungry.")
	check("state word KO outranks assignment",
		GameState.state_word(gs3.roster()[1]) == "knocked out, wakes tomorrow")
	check("state word names the job in plain words",
		GameState.state_word(gs3.roster()[0]) == "Cook")
	check("state word never prints a raw job id",
		GameState.state_word({"assignment": "working",
			"assigned_job": "haul_mine"})
		== "Haul and Mine"
		and GameState.state_word({"assignment": "working",
			"assigned_job": "guard_hunt"})
		== "Guard and Hunt"
		and GameState.state_word({"assignment": "working",
			"assigned_job": "water_brew"})
		== "Water and Brew")
	check("hungry worker word says half work",
		GameState.state_word({"assignment": "working",
			"assigned_job": "farm", "hungry": true})
		== "Farm, hungry, half work")
	check("state word flags hungry",
		GameState.state_word(gs3.roster()[2])
		== "marching, hungry, slower")

	# Objective marker target: the ring points where the words
	# point, and nowhere when the next step is not a place.
	var gs4 = GameState.new()
	gs4.new_game(11)
	check("day one ring on Thorn Den", gs4.objective_target() == "den_briar")
	check("day one words name the live Thorn Den",
		"Thorn Den" in gs4.objective())
	gs4.expedition.node_by_id("den_briar")["respawn_days"] = 2
	# Won day one without a capture: the Thorn Den stands
	# empty, so the words stop naming it and agree with
	# the ring on a live den instead of sending the
	# player to a Fight the empty den refuses.
	check("empty Thorn Den stops naming itself day one",
		"Thorn Den" not in gs4.objective()
		and "capture a wild creature" in gs4.objective()
		and gs4.objective_target() in ["den_mire", "den_fang"])
	gs4.expedition.day = 2
	check("empty den ring moves to a live den",
		gs4.objective_target() in ["den_mire", "den_fang"])
	gs4.expedition.move_left = 0
	check("out of march, no ring", gs4.objective_target() == "")
	gs4.expedition.move_left = 6
	gs4.codex.append({"id": "past"})
	check("after capture ring on farmstead",
		gs4.objective_target() == "farmstead")
	gs4.expedition.node_by_id("farmstead")["claimed"] = true
	check("then ring on sawmill", gs4.objective_target() == "sawmill")
	gs4.expedition.node_by_id("sawmill")["claimed"] = true
	gs4.expedition.node_by_id("mine")["claimed"] = true
	check("fused empire rings a stronghold, not the Lab",
		gs4.objective_target() in ["stronghold_swarm", "stronghold_wall"])
	check("fused words stop asking for a fuse",
		"take a stronghold" in gs4.objective())

	# Objective truth: words and ring read real state, not a
	# count. Netless, raided, order-free claims, empty dens,
	# and a full KO each name the step that can actually run.
	var gs4b = GameState.new()
	gs4b.new_game(31)
	gs4b.inventory["net"] = 0
	check("netless day one routes to fiber, not a bare craft",
		"Old Farmstead" in gs4b.objective()
		and gs4b.objective_target() == "farmstead")
	gs4b.expedition.node_by_id("farmstead")["claimed"] = true
	check("netless with fiber source routes to wood",
		"Sawmill" in gs4b.objective()
		and gs4b.objective_target() == "sawmill")
	gs4b.expedition.node_by_id("sawmill")["claimed"] = true
	check("netless with both sources waits for the pay",
		"End Day" in gs4b.objective() and gs4b.objective_target() == "")
	gs4b.inventory["wood"] = 1
	gs4b.inventory["fiber"] = 1
	gs4b.expedition.move_left = 0
	check("craftable net outranks End Day, it costs no march",
		"craft a Net" in gs4b.objective())
	gs4b.inventory["net"] = 1
	gs4b.expedition.move_left = 6
	for den_id in ["den_briar", "den_mire", "den_fang", "den_kiln", "den_shell", "den_gale", "den_fang_east"]:
		gs4b.expedition.node_by_id(den_id)["respawn_days"] = 1
	check("empty dens say so instead of pointing at nothing",
		"dens are empty" in gs4b.objective()
		and gs4b.objective_target() == "")
	gs4b.expedition.node_by_id("den_briar")["respawn_days"] = 0
	gs4b.codex.append({"id": "past"})
	gs4b.expedition.node_by_id("farmstead")["raided"] = true
	check("a raid outranks the next claim and rings itself",
		"win back the Old Farmstead" in gs4b.objective()
		and gs4b.objective_target() == "farmstead")
	gs4b.expedition.node_by_id("farmstead")["raided"] = false
	check("order-free claims name only what is missing",
		"claim the Crag Mine" in gs4b.objective()
		and "Sawmill" not in gs4b.objective()
		and gs4b.objective_target() == "mine")
	gs4b.expedition.node_by_id("mine")["claimed"] = true
	check("already fused, objective is the stronghold",
		"take a stronghold" in gs4b.objective())
	var gs4c = GameState.new()
	gs4c.new_game(37)
	for creature in gs4c.roster():
		creature["ko_days"] = 1
	check("full KO says End Day, never recall nobody",
		"knocked out" in gs4c.objective()
		and "Recall" not in gs4c.objective())
	gs4c.roster()[0]["ko_days"] = 0
	# Workers are earned (FB-21): this recall read needs a
	# past capture in the codex, not a day-one assignment.
	gs4c.codex.append({"id": "past_capture"})
	check("codex alone keeps workers unlocked",
		gs4c.workers_unlocked()
		and gs4c.assign_to_work(String(gs4c.roster()[0]["id"])))
	check("awake worker with nobody marching says recall",
		"Recall workers" in gs4c.objective())
	var gs4d = GameState.new()
	gs4d.new_game(41)
	gs4d.codex.append({"id": "past"})
	for node_id in ["farmstead", "sawmill", "mine"]:
		gs4d.expedition.node_by_id(node_id)["claimed"] = true
	gs4d.expedition.node_by_id("stronghold_swarm")["claimed"] = true
	check("last stronghold is named, ring agrees",
		"Artillery Stronghold" in gs4d.objective()
		and gs4d.objective_target() == "stronghold_wall")

	# Retreat resolves as driven off: netted stay yours, the
	# ground does not change hands, no claim is paid.
	var gs5 = GameState.new()
	gs5.new_game(13)
	var rng5 = RandomNumberGenerator.new()
	rng5.seed = 3
	var farmstead: Dictionary = gs5.expedition.node_by_id("farmstead")
	var netted: Dictionary = Creatures.wild("shell", Vector2i(6, 2), rng5, "cap_shell") # farmstead fields briar/shell
	gs5.expedition.warband_pos = farmstead["pos"]
	var retreat: Dictionary = gs5.expedition.resolve_battle(farmstead, false, [netted], 1)
	check("retreat keeps netted creature", gs5.roster().size() == 2)
	check("retreat claims nothing", not bool(retreat["claimed"]) and not bool(farmstead.get("claimed", false)))
	check("retreat still pays meat for the dead", int(gs5.inventory.get("raw_meat", 0)) == 1)

	# Title return saves first and routes to the title scene,
	# so Continue picks up exactly where the player left.
	var fake_tree := FakeTree.new()
	var gs6 = GameState.new()
	gs6.new_game(21)
	gs6.expedition.day = 7
	check("title return saves", gs6.return_to_title(fake_tree, "user://test_title_save.json"))
	check("title return routes to title", fake_tree.scene == "res://title.tscn")
	var gs7 = GameState.new()
	check("title save holds the day left",
		gs7.load_game("user://test_title_save.json") and gs7.expedition.day == 7)
	DirAccess.remove_absolute("user://test_title_save.json")

	# Save hardening (addon audit): atomic write leaves no
	# temp file, a torn save refuses without touching live
	# state, and junk fields fall back to playable defaults
	# instead of script-erroring Continue.
	var gs8 = GameState.new()
	gs8.new_game(31)
	gs8.expedition.day = 9
	check("atomic save writes", gs8.save_game("user://test_hard_save.json"))
	check("atomic save leaves no temp file",
		not FileAccess.file_exists("user://test_hard_save.json.tmp"))
	var torn := FileAccess.open("user://test_torn_save.json", FileAccess.WRITE)
	torn.store_string("{\"version\": 1, \"expedition\": {\"day\":")
	torn.close()
	check("torn save refuses", not gs8.load_game("user://test_torn_save.json"))
	check("refused load keeps live state", gs8.expedition.day == 9)
	var junk := FileAccess.open("user://test_junk_save.json", FileAccess.WRITE)
	junk.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"net": 3, "wood": "lots", "evil": {"x": 1}},
		"codex": "nope",
		"expedition": {"day": "x", "move_left": 9999,
			"warband_pos": {"__v2i": "bad"}, "roster": [42, "junk"],
			"nodes": [], "ascension_wins": -5,
			"explored": {"20,100": true, "3,4": "yes",
				"9999,-50": true, "evil": true, "250,0": true}},
		"homestead": {"plots": null, "day": {}, "seconds_into_day": 99999},
	}))
	junk.close()
	var gs9 = GameState.new()
	check("junk save still loads playable", gs9.load_game("user://test_junk_save.json"))
	# Pantry holds the named items (2026-12-29 watchdog):
	# a junk-typed count stands at zero, present, because
	# battle, map, and craft read pantry keys directly and
	# a missing key is a script error, not an empty shelf.
	check("junk inventory keeps only real counts",
		int(gs9.inventory.get("net", 0)) == 3
		and gs9.inventory.has("wood")
		and int(gs9.inventory.get("wood", -1)) == 0)
	# March purse clamps to the day's grant (2026-12-29
	# watchdog): 99 named in a save is three days of road.
	# Restated 2026-12-31: move stands at explored
	# ground together, and this record explores
	# 20,100, eight hexes of road past sight, so the
	# clamped purse stands at twenty-two, not thirty.
	check("junk day and march fall back clamped",
		gs9.expedition.day == 1 and gs9.expedition.move_left == 22)
	check("junk roster keeps the starters", gs9.roster().size() == 1)
	# Restated 2026-12-29: load also reveals the
	# ground under the warband, so the kept true
	# cell stands beside the home reveal, junk and
	# off-map cells still gone. Restated 2026-12-30:
	# fog stands at days marched, so the kept cell
	# stands on ground day 1 sight can reach.
	check("junk explored keeps only true cells on the map",
		gs9.expedition.is_explored(Vector2i(20, 100))
		and not gs9.expedition.is_explored(Vector2i(3, 4))
		and gs9.expedition.is_explored(
			gs9.expedition.warband_pos))
	# Codex rows are real retired parents (2026-12-29
	# watchdog): a junk row alone unlocked gambits and
	# workers before any capture, and a duplicate parent
	# stood twice. An honest pair still stands and
	# keeps the earn as control (restated 2026-12-29:
	# parents retire in pairs at full bond).
	var codex_file := FileAccess.open(
		"user://test_codex_save.json", FileAccess.WRITE)
	codex_file.store_string(JSON.stringify({
		"version": 1,
		"codex": [{"id": "past"},
			{"id": "fake", "name": "Fake", "dominant": "void"},
			{"id": "parent_a", "name": "Ember Pup",
				"species": "Ember Pup", "dominant": "kiln",
				"bond": 3},
			{"id": "parent_a", "name": "Ember Pup",
				"species": "Ember Pup", "dominant": "kiln",
				"bond": 3},
			{"id": "parent_b", "name": "Moss Pup",
				"species": "Moss Pup", "dominant": "briar",
				"bond": 3}],
		"expedition": {"day": 4},
		"homestead": {"day": 4}}))
	codex_file.close()
	var gs_codex = GameState.new()
	check("codex keeps only the real parents once",
		gs_codex.load_game("user://test_codex_save.json")
		and gs_codex.codex.size() == 2
		and String(gs_codex.codex[0].get("id", "")) == "parent_a"
		and gs_codex.gambits_unlocked())
	codex_file = FileAccess.open(
		"user://test_codex_save.json", FileAccess.WRITE)
	codex_file.store_string(JSON.stringify({
		"version": 1, "codex": [{"id": "past"}],
		"expedition": {}, "homestead": {}}))
	codex_file.close()
	var gs_junk_codex = GameState.new()
	check("junk codex unlocks nothing",
		gs_junk_codex.load_game("user://test_codex_save.json")
		and gs_junk_codex.codex.is_empty()
		and not gs_junk_codex.gambits_unlocked()
		and not gs_junk_codex.workers_unlocked())
	DirAccess.remove_absolute("user://test_codex_save.json")
	# Pantry holds the named items (2026-12-29 watchdog):
	# load replaced the fresh pantry wholesale, so a
	# partial record left named items missing where
	# battle, map, and craft read keys directly (script
	# error), and an invented item stood in the pantry.
	# Missing named items stand at zero, never refilled
	# to the starter grant; an honest count stands.
	var pantry_file := FileAccess.open(
		"user://test_pantry_save.json", FileAccess.WRITE)
	pantry_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wood": 5, "void_gem": 7,
			"net": "lots"},
		"expedition": {}, "homestead": {}}))
	pantry_file.close()
	var gs_fresh_pantry = GameState.new()
	gs_fresh_pantry.new_game(31)
	var gs_pantry = GameState.new()
	check("pantry holds only the named items",
		gs_pantry.load_game("user://test_pantry_save.json")
		and int(gs_pantry.inventory.get("wood", 0)) == 5
		and not gs_pantry.inventory.has("void_gem")
		and gs_pantry.inventory.size()
			== gs_fresh_pantry.inventory.size()
		and int(gs_pantry.inventory.get("net", -1)) == 0
		and int(gs_pantry.inventory.get("stone", -1)) == 0
		and int(gs_pantry.inventory.get(
			"heirloom_core", -1)) == 0
		and int(gs_pantry.inventory.get(
			"wheat_seed", -1)) == 0)
	DirAccess.remove_absolute("user://test_pantry_save.json")
	# Taken caches stand only on real cache cells
	# (2026-12-29 watchdog): taken keys loaded as named,
	# so junk words, off-map cells, and ground holding
	# no cache stood in the set and could crowd the cap
	# ahead of an honest taken cache, refilling it. Only
	# canonical cells cache_at pays on stand; the honest
	# road cache at 18,100 still stands as control.
	var taken_file := FileAccess.open(
		"user://test_taken_save.json", FileAccess.WRITE)
	taken_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"caches_taken": {
			"18,100": true, "evil": true,
			"9999,-50": true, "8,100": true,
			"19,100": "yes"}},
		"homestead": {}}))
	taken_file.close()
	var gs_taken = GameState.new()
	check("taken caches stand only on real cache cells",
		gs_taken.load_game("user://test_taken_save.json")
		and gs_taken.expedition.caches_taken.size() == 1
		and gs_taken.expedition.caches_taken.has("18,100"))
	DirAccess.remove_absolute("user://test_taken_save.json")
	# Roster rows are real creatures (2026-12-29
	# watchdog): codex rows were real retired parents,
	# but roster dicts loaded as named, so two junk rows
	# unlocked gambits and workers before any capture
	# and stood as creatures with no bloodline. Only
	# named creatures of a real bloodline stand; the
	# honest starter stands as control, and a roster
	# with no real creature keeps the fresh starter.
	var roster_file := FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [{"id": "past"}, {},
			{"id": "fake", "name": "Fake",
				"dominant": "void"},
			{"id": "p_kiln", "name": "Ember Pup",
				"species": "Ember Pup",
				"dominant": "kiln"}]},
		"homestead": {}}))
	roster_file.close()
	var gs_roster = GameState.new()
	check("roster keeps only the real creature",
		gs_roster.load_game("user://test_roster_save.json")
		and gs_roster.roster().size() == 1
		and String(gs_roster.roster()[0].get("id", ""))
			== "p_kiln"
		and not gs_roster.gambits_unlocked()
		and not gs_roster.workers_unlocked())
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [{"id": "past"}, {}]},
		"homestead": {}}))
	roster_file.close()
	var gs_junk_roster = GameState.new()
	check("junk roster keeps the fresh starter",
		gs_junk_roster.load_game(
			"user://test_roster_save.json")
		and gs_junk_roster.roster().size() == 1
		and String(gs_junk_roster.roster()[0].get(
			"dominant", "")) == "kiln"
		and not gs_junk_roster.gambits_unlocked())
	DirAccess.remove_absolute("user://test_roster_save.json")
	# Creature fields stand at earned bounds (2026-12-29
	# watchdog): roster rows were real creatures, but
	# their fields loaded as named, so a mangled record
	# stood tier 99 with bond 99, level 99, a second
	# bloodline at tier 1, a job it cannot hold, and
	# stats no fusion or level can reach. Fields heal
	# to the caps fusion, bond, and levels actually
	# pay; an honest tier 2 hybrid stands as control.
	# The record earns its tier 4 cap first (both
	# strongholds, one Spire win), or the tier 4
	# earn bound below stands it at tier 3. It
	# earns its nights too (day 10), or the bond
	# bound below stands full bond at zero.
	# Restated 2026-12-30: fused stats stand at
	# generations lived, so the mangled speed
	# caps at the fastest roll (12), not 20;
	# speed never scales with tier or level.
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 10, "ascension_wins": 1,
			"nodes": [
			{"id": "stronghold_swarm", "claimed": true},
			{"id": "stronghold_wall", "claimed": true}],
			"roster": [
			{"id": "mangled", "name": "Mangled",
				"dominant": "kiln", "tier": 99,
				"bond": 99, "level": 99, "xp": 99999,
				"second": "void",
				"assignment": "working",
				"assigned_job": "mill",
				"stats": {"hp": 999999, "power": -5,
					"speed": 999, "invented": 7}},
			{"id": "honest", "name": "Honest",
				"dominant": "kiln", "tier": 2,
				"bond": 2, "level": 5, "xp": 40,
				"second": "shell",
				"assignment": "working",
				"assigned_job": "haul_mine",
				"stats": {"hp": 90, "power": 30,
					"guard": 12, "speed": 11,
					"poise": 50}}]},
		"homestead": {}}))
	roster_file.close()
	var gs_fields = GameState.new()
	var fields_ok: bool = gs_fields.load_game(
		"user://test_roster_save.json")
	var mangled: Dictionary = gs_fields.roster()[0] \
		if fields_ok and gs_fields.roster().size() == 2 \
		else {}
	var honest: Dictionary = gs_fields.roster()[1] \
		if fields_ok and gs_fields.roster().size() == 2 \
		else {}
	check("creature fields stand at earned bounds",
		fields_ok
		and int(mangled.get("tier", 0)) == 4
		and int(mangled.get("bond", 0)) == 3
		and int(mangled.get("level", 0)) == 10
		and int(mangled.get("xp", -1)) == 0
		and String(mangled.get("second", "x")) == ""
		and String(mangled.get("assignment", ""))
			== "squad"
		and int((mangled.get("stats", {}) as Dictionary)
			.get("hp", 0)) == 268
		and int((mangled.get("stats", {}) as Dictionary)
			.get("power", 0)) == 1
		and int((mangled.get("stats", {}) as Dictionary)
			.get("speed", 0)) == 12
		and not (mangled.get("stats", {}) as Dictionary)
			.has("invented")
		and int(honest.get("tier", 0)) == 2
		and int(honest.get("bond", 0)) == 2
		and int(honest.get("level", 0)) == 5
		and int(honest.get("xp", 0)) == 40
		and String(honest.get("second", "")) == "shell"
		and String(honest.get("assignment", ""))
			== "working"
		and String(honest.get("assigned_job", ""))
			== "haul_mine"
		and int((honest.get("stats", {}) as Dictionary)
			.get("hp", 0)) == 90)
	DirAccess.remove_absolute("user://test_roster_save.json")
	# Parts are real parts in their own slots (2026-12-29
	# watchdog): fields stood at earned bounds, but parts
	# loaded as named, so a mangled record wore an
	# invented head, a head part on its limbs, a number
	# for hide, and no tail at all, and a second record's
	# parts were a bare word. Battle reads parts as a
	# slot map and fusion indexes all four slots, so
	# junk parts crash both. Each slot heals to the
	# dominant bloodline's own part unless the named
	# part is real and belongs in that slot; deep
	# lineage can carry a grandparent's part, so a real
	# part in its slot stands whatever its bloodline.
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 7, "roster": [
			{"id": "mangled", "name": "Mangled",
				"dominant": "kiln", "tier": 1,
				"parts": {"head": "void_fang",
					"limbs": "ember_lob", "hide": 7}},
			{"id": "wordy", "name": "Wordy",
				"dominant": "briar", "tier": 1,
				"parts": "wings"},
			{"id": "honest", "name": "Honest",
				"dominant": "kiln", "tier": 3,
				"second": "shell",
				"parts": {"head": "ram",
					"limbs": "wings",
					"hide": "plating",
					"tail": "smoke_veil"}}]},
		"homestead": {}}))
	roster_file.close()
	var gs_parts = GameState.new()
	var parts_ok: bool = gs_parts.load_game(
		"user://test_roster_save.json")
	var parts_mangled: Dictionary = \
		gs_parts.roster()[0].get("parts", {}) \
		if parts_ok and gs_parts.roster().size() == 3 \
			and gs_parts.roster()[0].get("parts") \
				is Dictionary else {}
	var parts_wordy: Dictionary = \
		gs_parts.roster()[1].get("parts", {}) \
		if parts_ok and gs_parts.roster().size() == 3 \
			and gs_parts.roster()[1].get("parts") \
				is Dictionary else {}
	var parts_honest: Dictionary = \
		gs_parts.roster()[2].get("parts", {}) \
		if parts_ok and gs_parts.roster().size() == 3 \
			and gs_parts.roster()[2].get("parts") \
				is Dictionary else {}
	check("parts are real parts in their own slots",
		parts_ok
		and String(parts_mangled.get("head", ""))
			== "ember_lob"
		and String(parts_mangled.get("limbs", ""))
			== "blast_hop"
		and String(parts_mangled.get("hide", ""))
			== "char_skin"
		and String(parts_mangled.get("tail", ""))
			== "smoke_veil"
		and String(parts_wordy.get("head", ""))
			== "vine_lash"
		and String(parts_wordy.get("limbs", ""))
			== "rootstride"
		and String(parts_wordy.get("hide", ""))
			== "sap_skin"
		and String(parts_wordy.get("tail", ""))
			== "pollen_puff"
		and String(parts_honest.get("head", ""))
			== "ram"
		and String(parts_honest.get("limbs", ""))
			== "wings"
		and String(parts_honest.get("hide", ""))
			== "plating"
		and String(parts_honest.get("tail", ""))
			== "smoke_veil")
	DirAccess.remove_absolute("user://test_roster_save.json")
	# Identity is real identity (2026-12-29 watchdog):
	# parts stood in their slots, but species, trait,
	# signature, immunity, lineage, and the look genome
	# loaded as named, so a tier 1 record (mangled save)
	# stood as an invented species with an invented
	# trait, a signature and immunity no fusion paid,
	# three parents, and a bare word for its look, which
	# the body builder reads as a map. Species heals to
	# a real species of its bloodlines, trait to a real
	# trait or none, signature and immunity restate from
	# the bloodlines, lineage keeps at most the two
	# parents fusion pays and only past tier 1, and the
	# look genome heals field by field. An honest
	# hybrid keeps its species, trait, parents, and look.
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "roster": [
			{"id": "mangled", "name": "Mangled",
				"dominant": "kiln", "tier": 1,
				"species": "Void Dragon",
				"trait": "godmode",
				"signature": "void_nova",
				"immunity": "burn",
				"lineage": ["a", "b", "c"],
				"look": "shiny"},
			{"id": "hybrid", "name": "Hybrid",
				"dominant": "kiln", "tier": 2,
				"second": "shell",
				"species": "Cinder Boar",
				"trait": "quickblood",
				"lineage": ["papa", "mama"],
				"look": {"posture_species": "Void Dragon",
					"skin_species": "Crag Turtle",
					"ear_source": 7,
					"pattern": "void", "iris": "void",
					"pattern_ratio": 99,
					"tail_tip": "void_fang",
					"forbidden_vein": true,
					"ancestry": ["Cinder Boar",
						"Void Dragon", "extra"]}}]},
		"homestead": {}}))
	roster_file.close()
	var gs_identity = GameState.new()
	var identity_ok: bool = gs_identity.load_game(
		"user://test_roster_save.json")
	var identity_mangled: Dictionary = \
		gs_identity.roster()[0] \
		if identity_ok \
			and gs_identity.roster().size() == 2 else {}
	var identity_hybrid: Dictionary = \
		gs_identity.roster()[1] \
		if identity_ok \
			and gs_identity.roster().size() == 2 else {}
	var identity_look: Dictionary = \
		identity_hybrid.get("look", {}) \
		if identity_hybrid.get("look") is Dictionary \
		else {}
	check("identity is real identity",
		identity_ok
		and String(identity_mangled.get("species", ""))
			== "Ember Pup"
		and String(identity_mangled.get("trait", "?")) == ""
		and String(identity_mangled.get("signature", "?"))
			== ""
		and String(identity_mangled.get("immunity", "?"))
			== ""
		and (identity_mangled.get("lineage", ["?"])
			as Array).is_empty()
		and identity_mangled.get("look", "?") is Dictionary
		and (identity_mangled.get("look", {}) as Dictionary)
			.is_empty()
		and String(identity_hybrid.get("species", ""))
			== "Cinder Boar"
		and String(identity_hybrid.get("trait", ""))
			== "quickblood"
		and String(identity_hybrid.get("immunity", ""))
			== "push_pull"
		and (identity_hybrid.get("lineage", []) as Array)
			== ["papa", "mama"]
		and String(identity_look.get(
			"posture_species", "")) == "Cinder Boar"
		and String(identity_look.get(
			"skin_species", "")) == "Crag Turtle"
		and String(identity_look.get("ear_source", ""))
			== "Cinder Boar"
		and String(identity_look.get("pattern", ""))
			== "shell"
		and String(identity_look.get("iris", ""))
			== "shell"
		and float(identity_look.get(
			"pattern_ratio", -1.0)) >= 0.0
		and float(identity_look.get(
			"pattern_ratio", 99.0)) <= 1.0
		and String(identity_look.get("tail_tip", ""))
			== String((identity_hybrid.get("parts", {})
				as Dictionary).get("tail", "?"))
		and not bool(identity_look.get(
			"forbidden_vein", true))
		and (identity_look.get("ancestry", []) as Array)
			== ["Cinder Boar"])
	DirAccess.remove_absolute("user://test_roster_save.json")
	# Gambit lines are real lines (2026-12-29 watchdog):
	# identity stood real, but gambits loaded as named, so
	# a bare word for the program, junk rows among the
	# lines, a line missing its if/do (the editor indexes
	# both directly), junk clause and on fields, and more
	# lines than the editor can ever write (mangled save)
	# crashed battle and the editor. Load keeps at most
	# the six written lines, dict rows only, text if/do
	# with the plain fallback, text clause, bool on. An
	# honest compound line switched off stands as control.
	# The six-line creature stands at day 20 tier 4 full
	# bond past a Spire win, so all six lines are earned
	# (lines past the earn cap leave, pin at file end).
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20, "ascension_wins": 1,
			"nodes": [
				{"id": "stronghold_swarm",
					"claimed": true},
				{"id": "stronghold_wall",
					"claimed": true}],
			"roster": [
			{"id": "wordy", "name": "Wordy",
				"dominant": "kiln", "gambits": "attack"},
			{"id": "mangled", "name": "Mangled",
				"dominant": "briar", "tier": 4,
				"second": "gale", "bond": 3,
				"gambits": [
					"junk", 7,
					{"do": "tail"},
					{"if": 9, "do": 9, "and": 9,
						"on": "yes"},
					{"if": "foe_poisoned",
						"and": "foe_poised",
						"do": "head", "on": false},
					{"if": "always_nearest", "do": "head"},
					{"if": "always_nearest", "do": "head"},
					{"if": "always_nearest", "do": "head"},
					{"if": "always_nearest", "do": "head"},
					{"if": "always_nearest", "do": "head"}]}]},
		"homestead": {}}))
	roster_file.close()
	var gs_gambits = GameState.new()
	var gambits_ok: bool = gs_gambits.load_game(
		"user://test_roster_save.json")
	var gambits_wordy: Variant = gs_gambits.roster()[0] \
		.get("gambits") if gambits_ok \
			and gs_gambits.roster().size() == 2 else null
	var gambits_lines: Array = gs_gambits.roster()[1] \
		.get("gambits", []) if gambits_ok \
			and gs_gambits.roster().size() == 2 \
			and gs_gambits.roster()[1].get("gambits") \
				is Array else []
	var gambits_shape := gambits_lines.size() == 6
	if gambits_shape:
		for line in gambits_lines:
			if not line is Dictionary \
					or not line.get("if") is String \
					or not line.get("do") is String:
				gambits_shape = false
	check("gambit lines are real lines",
		gambits_ok
		and gambits_wordy is Array
		and (gambits_wordy as Array).is_empty()
		and gambits_shape
		and String(gambits_lines[0].get("if", ""))
			== "always_nearest"
		and String(gambits_lines[0].get("do", ""))
			== "tail"
		and String(gambits_lines[1].get("if", ""))
			== "always_nearest"
		and String(gambits_lines[1].get("do", ""))
			== "head"
		and not gambits_lines[1].has("and")
		and not gambits_lines[1].has("on")
		and String(gambits_lines[2].get("if", ""))
			== "foe_poisoned"
		and String(gambits_lines[2].get("and", ""))
			== "foe_poised"
		and String(gambits_lines[2].get("do", ""))
			== "head"
		and gambits_lines[2].get("on") == false)
	DirAccess.remove_absolute("user://test_roster_save.json")
	# Knockout is a day, hunger is a fact (2026-12-29
	# watchdog): gambit lines stood real, but ko_days and
	# hungry loaded as named, so a record naming 99
	# (mangled save) benched a creature for a season
	# against the knockout-a-day law, a dict ko_days
	# crashed every int() read of it, and junk hungry
	# read as starving. Load clamps ko_days to the one
	# day battle pays, junk types stand at zero, and
	# hungry stands only as a real bool. An honest
	# knocked-out hungry creature stands as control.
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "seasoned", "name": "Seasoned",
				"dominant": "kiln", "ko_days": 99,
				"hungry": "yes"},
			{"id": "junked", "name": "Junked",
				"dominant": "briar", "ko_days": {"x": 1},
				"hungry": 7},
			{"id": "honestko", "name": "Honestko",
				"dominant": "shell", "ko_days": 1,
				"hungry": true}]},
		"homestead": {}}))
	roster_file.close()
	var gs_koday = GameState.new()
	var koday_ok: bool = gs_koday.load_game(
		"user://test_roster_save.json")
	check("knockout is a day, hunger is a fact",
		koday_ok
		and gs_koday.roster().size() == 3
		and gs_koday.roster()[0].get("ko_days") == 1
		and gs_koday.roster()[0].get("hungry") == false
		and gs_koday.roster()[1].get("ko_days") == 0
		and gs_koday.roster()[1].get("hungry") == false
		and gs_koday.roster()[2].get("ko_days") == 1
		and gs_koday.roster()[2].get("hungry") == true)
	gs_koday.free()
	DirAccess.remove_absolute("user://test_roster_save.json")
	# Day state is real day state (2026-12-29 watchdog):
	# ko_days and hungry stood honest, but meal_rest,
	# work_toggle, and hunt_timer loaded as named, so a
	# junk meal_rest rested a Tireless creature unfed, a
	# junk work_toggle flipped the hungry half-work
	# phase, and a hunt_timer past a day paid free meat
	# on the first step (a dict timer crashed float()).
	# Meal rest stands only as a real bool on a Tireless
	# creature, work_toggle only as a real bool, and the
	# hunt timer inside the day it counts. An honest
	# resting Tireless hunter mid-day stands as control.
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "rested", "name": "Rested",
				"dominant": "kiln", "trait": "tireless",
				"meal_rest": "yes", "work_toggle": 7,
				"hunt_timer": 99999.0},
			{"id": "plainrest", "name": "Plainrest",
				"dominant": "briar",
				"meal_rest": true, "work_toggle": {"x": 1},
				"hunt_timer": {"x": 1}},
			{"id": "honestday", "name": "Honestday",
				"dominant": "fang", "trait": "tireless",
				"meal_rest": true, "work_toggle": true,
				"hunt_timer": 360.0}]},
		"homestead": {"day": 1,
			"seconds_into_day": 360.0}}))
	roster_file.close()
	var gs_daystate = GameState.new()
	var daystate_ok: bool = gs_daystate.load_game(
		"user://test_roster_save.json")
	check("day state is real day state",
		daystate_ok
		and gs_daystate.roster().size() == 3
		and gs_daystate.roster()[0].get("meal_rest") == false
		and gs_daystate.roster()[0].get("work_toggle") == false
		and float(gs_daystate.roster()[0].get(
			"hunt_timer", -1.0)) < 720.0
		and gs_daystate.roster()[1].get("meal_rest") == false
		and gs_daystate.roster()[1].get("work_toggle") == false
		and gs_daystate.roster()[1].get("hunt_timer") == 0.0
		and gs_daystate.roster()[2].get("meal_rest") == true
		and gs_daystate.roster()[2].get("work_toggle") == true
		and gs_daystate.roster()[2].get("hunt_timer") == 360.0)
	gs_daystate.free()
	DirAccess.remove_absolute("user://test_roster_save.json")
	# Battle shape cannot unheal (2026-12-29 watchdog):
	# day state stood honest, but an old battle-shaped
	# record healed after every field heal, rebuilding
	# stats from flat battle fields with raw int()
	# reads, so a dict max_hp crashed Continue and a
	# named power of 99999 stood past every cap the
	# field heal had just paid, with an xp pile back
	# on a level 10. The rebuild pays the same bounds:
	# junk types stand at base, real numbers clamp to
	# four times base (speed near base), xp inside
	# its threshold. An honest old record stands as
	# control, battle keys gone. Restated 2026-12-30:
	# tier 1 stats stand at the species roll, so the
	# shaped kiln's power caps at its grown roll (44),
	# not four times base, and the honest briar holds
	# stats a tier 1 level 3 can actually carry.
	roster_file = FileAccess.open(
		"user://test_roster_save.json", FileAccess.WRITE)
	roster_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "battleshaped", "name": "Battleshaped",
				"dominant": "kiln", "captured": true,
				"max_hp": {"x": 1}, "power": 99999,
				"guard": "yes", "speed": {"x": 1},
				"poise_max": [1], "level": 10,
				"xp": 500},
			{"id": "honestold", "name": "Honestold",
				"dominant": "briar", "captured": true,
				"max_hp": 80, "power": 24, "guard": 11,
				"speed": 11, "poise_max": 50,
				"level": 3, "xp": 40}]},
		"homestead": {}}))
	roster_file.close()
	var gs_battleshape = GameState.new()
	var battleshape_ok: bool = gs_battleshape.load_game(
		"user://test_roster_save.json")
	var shaped_stats: Dictionary = {}
	var honest_stats: Dictionary = {}
	if battleshape_ok and gs_battleshape.roster().size() == 2:
		shaped_stats = gs_battleshape.roster()[0].get(
			"stats", {})
		honest_stats = gs_battleshape.roster()[1].get(
			"stats", {})
	check("battle shape cannot unheal",
		battleshape_ok
		and gs_battleshape.roster().size() == 2
		and shaped_stats.get("hp") == 67
		and shaped_stats.get("power") == 44
		and shaped_stats.get("guard") == 10
		and shaped_stats.get("speed") == 10
		and shaped_stats.get("poise") == 42
		and gs_battleshape.roster()[0].get("xp") == 0
		and not gs_battleshape.roster()[0].has("captured")
		and honest_stats.get("hp") == 80
		and honest_stats.get("power") == 24
		and honest_stats.get("guard") == 11
		and honest_stats.get("speed") == 11
		and honest_stats.get("poise") == 50
		and gs_battleshape.roster()[1].get("xp") == 40)
	gs_battleshape.free()
	DirAccess.remove_absolute("user://test_roster_save.json")
	# 720 is the whole day elapsed, not a time inside it:
	# clamping to 720 froze the farm forever, because Sleep
	# advances 720 minus the clock, zero every night, while
	# nodes raid and bellies empty. A full day wraps to dawn.
	check("junk farm clock wraps a full day to dawn",
		gs9.homestead.clock.seconds_into_day == 0.0)
	gs9.end_day()
	check("sleep after a wrapped clock runs the farm",
		gs9.homestead.collect_eggs() == 12
		and gs9.homestead.clock.seconds_into_day == 0.0)
	DirAccess.remove_absolute("user://test_hard_save.json")
	DirAccess.remove_absolute("user://test_torn_save.json")
	DirAccess.remove_absolute("user://test_junk_save.json")

	# Layout truth: the painted monster card is a centered
	# 640x910 frame in portrait and its words live inside
	# it, anchored by frame-zone fractions.
	var cards = load("res://roster.tscn").instantiate()
	root.add_child(cards)
	await process_frame
	check("monster card is the centered painted frame",
		cards._card.anchor_left == 0.5 and cards._card.anchor_right == 0.5
		and cards._card.offset_left == -320.0
		and cards._card.offset_right == 320.0
		and cards._frame != null
		and cards._frame.texture.resource_path
			== "res://assets/cards/card_frame_window.webp")
	var card_words_inside: bool = not cards._labels.is_empty()
	for entry in cards._labels:
		card_words_inside = card_words_inside and (entry.get_parent() == cards._card or entry.name == "Counter")
	check("card words live inside the card", card_words_inside)
	# Settings door on the card page (TODO 1): same
	# surface, Close returns to the card, Back saves.
	var card_settings: Button = null
	for control in cards.find_children("*", "Button",
			true, false):
		if control.text == "Settings":
			card_settings = control
	check("roster carries Settings, panel hidden",
		card_settings != null
		and not cards._settings_panel.visible)
	card_settings.pressed.emit()
	check("roster Settings opens the one surface",
		cards._settings_panel.visible)
	cards._settings_panel.close()
	check("roster Settings close returns to card",
		not cards._settings_panel.visible)
	card_settings.pressed.emit()
	cards._settings_panel._frames.selected = \
		0 if cards._settings_res.frame_cap == 60 else 1
	var card_cap: int = cards._settings_panel._frames \
		.get_selected_id()
	cards._notification(
		Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("roster Back saves Settings, stays on card",
		not cards._settings_panel.visible
		and cards._settings_res.frame_cap == card_cap
		and Engine.max_fps == card_cap)
	Engine.max_fps = 30
	cards.queue_free()
	await process_frame

	# UI sound (queue 4): every button clicks, backing out
	# clicks lower, the map chirps sparse and deterministic.
	check("back words click back",
		UiSound.click_kind("Cancel") == "back"
		and UiSound.click_kind("Retreat") == "back")
	check("forward words click tap",
		UiSound.click_kind("March") == "tap"
		and UiSound.click_kind("New Game") == "tap")
	check("back click sits lower than tap",
		float(UiSound.click_tone("back")["freq"])
			< float(UiSound.click_tone("tap")["freq"]))
	check("map ambience is sparse and deterministic",
		UiSound.ambience_note(0).is_empty()
		and UiSound.ambience_note(1).is_empty()
		and not UiSound.ambience_note(2).is_empty()
		and UiSound.ambience_note(2) == UiSound.ambience_note(2))
	var ui_sound = UiSound.new()
	root.add_child(ui_sound)
	await process_frame
	var probe := Button.new()
	probe.text = "March"
	root.add_child(probe)
	await process_frame
	ui_sound._hook(probe) # second hook must not double-click
	probe.pressed.emit()
	check("one press is one click", ui_sound._clicks == 1)
	# One sound bank (toolbox audio): table slide is Hz per
	# second, the synth wants an end frequency.
	var rising: Dictionary = UiSound.synth_params(
		440.0, 0.5, 440.0, "sine", 0.0, 0.25)
	check("slide translates to an end frequency",
		float(rising["slide"]) == 660.0
		and float(rising["volume"]) == 0.25)
	check("flat tone stays flat, hard dive floors low",
		float(UiSound.synth_params(440.0, 0.5, 0.0,
			"sine", 0.0, 0.25)["slide"]) == 0.0
		and float(UiSound.synth_params(200.0, 0.5, -900.0,
			"sine", 0.0, 0.25)["slide"]) == 20.0)
	check("square scales, triangle and junk read sine",
		absf(float(UiSound.synth_params(440.0, 0.2, 0.0,
			"square", 0.0, 0.25)["volume"]) - 0.1375) < 0.001
		and UiSound.synth_params(440.0, 0.2, 0.0,
			"triangle", 0.0, 0.25)["wave"] == "sine"
		and UiSound.synth_params(440.0, 0.2, 0.0,
			"kazoo", 0.0, 0.25)["wave"] == "sine")
	check("volume folds dB into the baked sample",
		float(UiSound.synth_params(440.0, 0.2, 0.0,
			"sine", -16.0, 0.25)["volume"])
			< float(UiSound.synth_params(440.0, 0.2, 0.0,
				"sine", 0.0, 0.25)["volume"]))
	check("bank id separates slide, wave, and volume",
		UiSound.tone_id(UiSound.synth_params(440.0, 0.2,
			900.0, "sine", 0.0, 0.25))
			!= UiSound.tone_id(UiSound.synth_params(440.0,
				0.2, -900.0, "sine", 0.0, 0.25))
		and UiSound.tone_id(UiSound.synth_params(440.0, 0.2,
			0.0, "sine", 0.0, 0.25))
			!= UiSound.tone_id(UiSound.synth_params(440.0,
				0.2, 0.0, "sine", -16.0, 0.25)))
	probe.queue_free()
	ui_sound.queue_free()
	await process_frame

	# Sound settings: one knob every scene pays, kept apart
	# from the empire save so a new empire never unmutes.
	var junk_settings: Dictionary = Settings.clean(
		{"volume": 7.0, "muted": "true"})
	check("junk settings read honest",
		float(junk_settings["volume"]) == 1.0
		and bool(junk_settings["muted"]) == false
		and bool(junk_settings["vibration"]) == true
		and bool(Settings.clean(
			{"vibration": false})["vibration"]) == false
		and float(Settings.clean(
			{"volume": "loud"})["volume"]) == 1.0)
	check("gain is mute and volume in one gate",
		Settings.gain_for(0.8, true) == 0.0
		and Settings.gain_for(0.5, false) == 0.5
		and Settings.gain_for(NAN, false) == 0.0)
	var scratch = Settings.new()
	scratch.path = "user://test_settings_probe.json"
	scratch.set_volume(0.25)
	scratch.set_muted(true)
	scratch.set_vibration(false)
	var reloaded = Settings.new()
	reloaded.path = scratch.path
	reloaded.load_settings()
	check("settings survive a reload apart from the save",
		reloaded.volume == 0.25 and reloaded.muted
		and not reloaded.vibration
		and reloaded.sound_word() == "Sound: off")
	var quiet = UiSound.new()
	quiet.settings = reloaded
	root.add_child(quiet)
	await process_frame
	quiet.play_tone(660.0, 0.1, 0.0)
	check("muted renders nothing", quiet.cached_tones() == 0)
	reloaded.set_muted(false)
	quiet.play_tone(660.0, 0.1, 0.0)
	check("unmuted tone renders at set volume",
		quiet.cached_tones() == 1)
	quiet.queue_free()
	# The one Settings surface: title and pause build the
	# same panel through the factory, extra rows included,
	# and Close saves and applies live (frame cap proof).
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var surface_pause = PauseToolkit.new()
	var closed_flag := [false]
	var door_flag := [false]
	var built: Dictionary = SettingsPanel.build(
		root, layer, surface_pause,
		func() -> void: closed_flag[0] = true,
		func() -> void: door_flag[0] = true)
	var panel = built["panel"]
	var surface_res = built["res"]
	await process_frame
	check("settings surface builds hidden with its resource",
		not panel.visible and surface_res != null
		and surface_res.frame_cap in [30, 60, 0])
	# Every scene builds a fresh resource from the file,
	# but the live cache kept pointing at the last
	# scene's panel resource: preview or failed-save
	# values the file never took kept paying consumers
	# while the new panel showed saved truth, until a
	# row change or close re-adopted. Build adopts its
	# resource, so panel and consumers share one truth
	# from scene entry. First surface is the stale
	# positive control; restore it after.
	SettingsLive.adopt(surface_res)
	var layer2 := CanvasLayer.new()
	root.add_child(layer2)
	var built2: Dictionary = SettingsPanel.build(
		root, layer2, PauseToolkit.new(),
		func() -> void: pass, func() -> void: pass)
	check("new scene settings build adopts live truth",
		SettingsLive.res() == built2["res"]
		and SettingsLive.res() != surface_res)
	SettingsLive.adopt(surface_res)
	layer2.queue_free()
	# Adopting only moved the cache pointer: side-effect
	# consumers (Engine frame cap, UiSound volume cache,
	# quality tier) kept paying preview or failed-save
	# values the file never took, while the new scene's
	# panel showed saved truth. Open had the same split:
	# it reloads the rows from the file and reapplies
	# nothing. Build and open apply saved truth, not
	# just point at it. A stale 999 cap neither build
	# nor open may leave standing is the control.
	Engine.max_fps = 999
	var layer3 := CanvasLayer.new()
	root.add_child(layer3)
	var built3: Dictionary = SettingsPanel.build(
		root, layer3, PauseToolkit.new(),
		func() -> void: pass, func() -> void: pass)
	var build_applies: bool = Engine.max_fps \
		== int(built3["res"].frame_cap)
	SettingsLive.adopt(surface_res)
	layer3.queue_free()
	Engine.max_fps = 999
	surface_pause.open_settings(surface_res)
	var open_applies: bool = panel.visible \
		and Engine.max_fps == int(surface_res.frame_cap)
	panel.close()
	check("settings build and open apply saved truth",
		build_applies and open_applies)
	check("settings surface carries air, privacy, title door",
		panel.find_child("SoundRow", true, false) != null
		and panel.find_child("VibrationRow", true, false) != null
		and panel.find_child("AirRow", true, false) != null
		and panel.find_child("PrivacySummary", true, false) != null
		and panel.find_child("TitleDoor", true, false) != null)
	# Privacy is the panel footnote, not a row: it sat
	# between Reduce motion and Sound/Vibration, splitting
	# the controls the player operates with three lines of
	# small print. It rests below the last control row and
	# above Save, where a footnote belongs. Air above it
	# is the positive control the order already kept.
	var footnote_row := panel.find_child("PrivacySummary",
		true, false) as Control
	var air_ctrl := panel.find_child("AirRow",
		true, false) as Control
	var door_ctrl := panel.find_child("TitleDoor",
		true, false) as Control
	var save_ctrl := panel.find_child("Save",
		true, false) as Control
	check("settings privacy rests below the control rows",
		footnote_row != null and air_ctrl != null
		and door_ctrl != null and save_ctrl != null
		and air_ctrl.get_index() < footnote_row.get_index()
		and door_ctrl.get_index() < footnote_row.get_index()
		and footnote_row.get_index() < save_ctrl.get_index())
	# The footnote rested in the right place and muted
	# ink, but _apply_sizes sized every label alike, so
	# the small print read at full row size, three lines
	# competing with the controls above it. Footnote
	# words run smaller than row words; the Sound row
	# and the title are the positive controls.
	var footnote_label := footnote_row as Label
	var sound_ctrl := panel.find_child("SoundRow",
		true, false) as Button
	var title_label := panel.find_child("Title",
		true, false) as Label
	check("settings privacy reads as small print",
		footnote_label != null and sound_ctrl != null
		and title_label != null
		and footnote_label.get_theme_font_size("font_size")
			< sound_ctrl.get_theme_font_size("font_size")
		and sound_ctrl.get_theme_font_size("font_size")
			< title_label.get_theme_font_size("font_size"))
	# Quality words read in plain order: the lowest
	# tier wore the internal name "Best quality" under
	# Ultra and Maximum, so the bottom of the row read
	# as the top. Player words climb High, Ultra,
	# Maximum; internal tier names and ids stay put,
	# Frame cap ids are the positive control.
	check("settings quality words climb in plain order",
		panel._quality.get_item_text(0) == "High quality"
		and panel._quality.get_item_text(1) == "Ultra quality"
		and panel._quality.get_item_text(2) == "Maximum quality"
		and panel._quality.get_item_id(0) == 0
		and panel._quality.get_item_id(2) == 2
		and panel._frames.get_item_id(0) == 30)
	# Same type, same size: Quality and Frame cap are
	# sibling dropdowns, but each sized to its longest
	# word, so their left edges ragged against each
	# other while every other row aligned. One shared
	# width, wider than either longest word, and it
	# holds at the landscape fit floor: the panel width
	# never shrinks there, only row height and fonts,
	# so a width paying the shrink fell back under
	# each dropdown's own longest word and ragged
	# again. Equal heights are the positive control.
	var dropdown_widths := absf(
		panel._quality.get_combined_minimum_size().x
		- panel._frames.get_combined_minimum_size().x) < 0.5
	panel._apply_sizes(0.65)
	dropdown_widths = dropdown_widths and absf(
		panel._quality.get_combined_minimum_size().x
		- panel._frames.get_combined_minimum_size().x) < 0.5 \
		and absf(panel._quality.get_combined_minimum_size().y
			- panel._frames.get_combined_minimum_size().y) \
			< 0.5
	panel._apply_sizes(1.0)
	check("settings dropdown rows share one width",
		dropdown_widths)
	# The header title centers in the space Back leaves,
	# not the panel: Back takes its width on the left
	# and nothing balances it on the right, so Settings
	# sat visibly right of center. A spacer matching
	# Back at full size and at the landscape fit floor
	# centers it; Back's own word is the positive
	# control the header already kept.
	var back_ctrl := panel.find_child("Back",
		true, false) as Button
	var header_spacer := panel.find_child("HeaderSpacer",
		true, false) as Control
	var header_centered := back_ctrl != null \
		and back_ctrl.text == "< Back" \
		and header_spacer != null \
		and absf(header_spacer.custom_minimum_size.x
			- back_ctrl.custom_minimum_size.x) < 0.5
	panel._apply_sizes(0.65)
	header_centered = header_centered \
		and header_spacer != null \
		and absf(header_spacer.custom_minimum_size.x
			- back_ctrl.custom_minimum_size.x) < 0.5
	panel._apply_sizes(1.0)
	check("settings header title centers on the panel",
		header_centered)
	# One button scheme: extra rows wore indigo/gold
	# while toolbox rows stayed plain default. Every
	# button now matches the Sound row's style, the
	# positive control that was already styled.
	var styled_sound := panel.find_child("SoundRow",
		true, false) as Button
	var sound_style := styled_sound.get_theme_stylebox(
		"normal") as StyleBoxFlat
	var all_styled := sound_style != null
	# BaseButton: Quality, Frame cap, and Reduce motion
	# are option/check siblings the Button loop missed.
	for node in panel.find_children("*", "BaseButton",
			true, false):
		var b := node as BaseButton
		if not b.has_meta("ui_motion_press"):
			all_styled = false
		var style := b.get_theme_stylebox(
			"normal") as StyleBoxFlat \
			if b.has_theme_stylebox_override("normal") \
			else null
		if style == null \
				or style.bg_color != sound_style.bg_color \
				or style.border_color \
					!= sound_style.border_color:
			all_styled = false
	check("settings buttons share one scheme", all_styled)
	# Ground and words join the scheme: controls wore
	# indigo and gold on a generic near-black panel,
	# row labels and title in engine white beside the
	# buttons' cream (the positive control). Panel
	# stays deep indigo with the buttons' gold border;
	# no label stays white, title warms to gold,
	# privacy rests muted under the rows.
	var ground_scheme := false
	for node in panel.find_children("*", "PanelContainer",
			true, false):
		var ground := (node as PanelContainer) \
			.get_theme_stylebox("panel") as StyleBoxFlat
		if ground != null \
				and ground.border_color \
					== sound_style.border_color \
				and ground.bg_color.b \
					> ground.bg_color.r * 1.8 \
				and ground.bg_color.get_luminance() \
					< sound_style.bg_color.get_luminance():
			ground_scheme = true
	var labels_scheme := true
	var label_count := 0
	var title_ink := Color.WHITE
	var privacy_ink := Color.WHITE
	for node in panel.find_children("*", "Label",
			true, false):
		var label := node as Label
		label_count += 1
		if not label.has_theme_color_override("font_color") \
				or label.get_theme_color("font_color") \
					== Color.WHITE:
			labels_scheme = false
		if label.name == "Title":
			title_ink = label.get_theme_color("font_color")
		elif label.name == "PrivacySummary":
			privacy_ink = label.get_theme_color("font_color")
	check("settings panel and labels share the scheme",
		ground_scheme and labels_scheme and label_count >= 10
		and title_ink.r > title_ink.g
		and title_ink.g > title_ink.b
		and privacy_ink.get_luminance()
			< styled_sound.get_theme_color("font_color")
				.get_luminance())
	# Scrollbar joins the scheme: landscape overflow
	# showed a pale blue fat bar beside the indigo/gold
	# panel. Grabber pays the buttons' gold border (the
	# positive control above), track stays deep.
	var settings_scroll = panel.find_children("*",
		"ScrollContainer", true, false)
	var scroll_bar: VScrollBar = (settings_scroll[0]
		as ScrollContainer).get_v_scroll_bar() \
		if not settings_scroll.is_empty() else null
	var grabber_style := scroll_bar.get_theme_stylebox(
		"grabber") as StyleBoxFlat if scroll_bar else null
	var track_style := scroll_bar.get_theme_stylebox(
		"scroll") as StyleBoxFlat if scroll_bar else null
	check("settings scrollbar shares the scheme",
		grabber_style != null and track_style != null
		and Color(grabber_style.bg_color,
			sound_style.border_color.a)
			== sound_style.border_color
		and track_style.bg_color.get_luminance()
			< grabber_style.bg_color.get_luminance()
		and scroll_bar.custom_minimum_size.x >= 48.0)
	# Sliders join the scheme: the toolbox default filled
	# sage green, the only green on the indigo/gold panel.
	# Every slider fill pays the buttons' gold border (the
	# positive control above), track stays deep, fat
	# grabber icon still rides.
	var sliders_scheme := true
	var slider_count := 0
	for node in panel.find_children("*", "HSlider",
			true, false):
		var slider := node as HSlider
		slider_count += 1
		var area_style := slider.get_theme_stylebox(
			"grabber_area") as StyleBoxFlat
		var slider_track := slider.get_theme_stylebox(
			"slider") as StyleBoxFlat
		if area_style == null or slider_track == null \
				or Color(area_style.bg_color,
					sound_style.border_color.a) \
					!= sound_style.border_color \
				or slider_track.bg_color.get_luminance() \
					>= area_style.bg_color.get_luminance() \
				or not slider.has_theme_icon_override(
					"grabber"):
			sliders_scheme = false
	check("settings sliders share the scheme",
		sliders_scheme and slider_count == 4)
	# Slider remainder reads: the track paid the panel's
	# own deep indigo, so past the knob the slider
	# vanished into the ground and its range did not
	# read at a glance (Camera distance at 9 of 30
	# looked finished). Remainder lifts off the panel
	# ground, fill still outshines it (positive control
	# is the gold fill above).
	var panel_ground := (panel.find_children("*",
		"PanelContainer", true, false)[0] as PanelContainer) \
		.get_theme_stylebox("panel") as StyleBoxFlat
	var remainder_reads := panel_ground != null
	for node in panel.find_children("*", "HSlider",
			true, false):
		var slider := node as HSlider
		var rest := slider.get_theme_stylebox(
			"slider") as StyleBoxFlat
		var fill := slider.get_theme_stylebox(
			"grabber_area") as StyleBoxFlat
		if rest == null or fill == null \
				or rest.bg_color.get_luminance() \
					<= panel_ground.bg_color \
						.get_luminance() + 0.05 \
				or rest.bg_color.get_luminance() \
					>= fill.bg_color.get_luminance():
			remainder_reads = false
	check("settings slider remainder reads off the panel",
		remainder_reads and slider_count == 4)
	# Slider focus joins the scheme: buttons, options,
	# and the check row pay a styled focus face, but a
	# slider grabs focus on the touch that drags it and
	# kept the engine's grey outline after release, the
	# one plain ring on the panel. Focus border pays
	# the buttons' gold (positive control), center stays
	# clear so the track reads through it.
	var slider_focus_scheme := true
	for node in panel.find_children("*", "HSlider",
			true, false):
		var slider := node as HSlider
		var focus_style := slider.get_theme_stylebox(
			"focus") as StyleBoxFlat \
			if slider.has_theme_stylebox_override("focus") \
			else null
		if focus_style == null \
				or focus_style.border_color \
					!= sound_style.border_color \
				or focus_style.draw_center:
			slider_focus_scheme = false
	(panel._sfx as HSlider).grab_focus()
	check("settings slider focus shares the scheme",
		slider_focus_scheme
		and (panel._sfx as HSlider).has_focus()
		and styled_sound.has_theme_stylebox_override(
			"focus"))
	# Scrollbar focus joins the scheme: track and
	# grabber wore indigo and gold and every slider
	# paid a gold focus ring, but the bar itself kept
	# the engine's grey outline, so dragging it on a
	# short screen left the one plain ring on the
	# panel standing after release. Focus border pays
	# the buttons' gold (positive control above),
	# center stays clear so the grabber reads through.
	var bar_focus := scroll_bar.get_theme_stylebox(
		"focus") as StyleBoxFlat \
		if scroll_bar != null \
			and scroll_bar.has_theme_stylebox_override(
				"focus") \
		else null
	check("settings scrollbar focus shares the scheme",
		bar_focus != null
		and bar_focus.border_color
			== sound_style.border_color
		and not bar_focus.draw_center
		and slider_focus_scheme)
	# Focused words join the scheme: every button face
	# wore indigo and gold and the words spoke cream,
	# but the scheme never paid the focus or
	# hover-pressed word colors, so a focused row's
	# words fell back to engine grey-white and Reduce
	# motion switched on under the finger spoke plain
	# white, the one plain ink left on the panel.
	# Both states pay the hover words (positive
	# control), never the engine fallback.
	var focus_words_scheme := true
	var focus_word_count := 0
	for node in panel.find_children("*", "BaseButton",
			true, false):
		var row_button := node as BaseButton
		focus_word_count += 1
		if not row_button.has_theme_color_override(
				"font_focus_color") \
				or not row_button.has_theme_color_override(
					"font_hover_pressed_color") \
				or row_button.get_theme_color(
					"font_focus_color") \
					!= styled_sound.get_theme_color(
						"font_hover_color") \
				or row_button.get_theme_color(
					"font_hover_pressed_color") \
					!= styled_sound.get_theme_color(
						"font_hover_color"):
			focus_words_scheme = false
	check("settings focused words share the scheme",
		focus_words_scheme and focus_word_count >= 10
		and styled_sound.get_theme_color("font_color")
			!= styled_sound.get_theme_color(
				"font_hover_color"))
	# Icon states join the scheme: faces and words pay
	# every state, but a button's icon kept the
	# engine's white in hover, pressed, and focus and
	# white at 0.4 alpha disabled, so a disabled Fight
	# icon washed toward the dim face while its words
	# paid muted cream. Bright states pay the hover
	# words and disabled pays the disabled words
	# (positive controls); normal stays white, the
	# painted art untinted.
	var icon_states_scheme := true
	var icon_state_count := 0
	for node in panel.find_children("*", "BaseButton",
			true, false):
		var row_button := node as BaseButton
		icon_state_count += 1
		for state in ["icon_hover_color",
				"icon_pressed_color",
				"icon_focus_color",
				"icon_hover_pressed_color"]:
			if not row_button.has_theme_color_override(
					state) \
					or row_button.get_theme_color(state) \
						!= styled_sound.get_theme_color(
							"font_hover_color"):
				icon_states_scheme = false
		if not row_button.has_theme_color_override(
				"icon_disabled_color") \
				or row_button.get_theme_color(
					"icon_disabled_color") \
					!= styled_sound.get_theme_color(
						"font_disabled_color"):
			icon_states_scheme = false
	check("settings icon states share the scheme",
		icon_states_scheme and icon_state_count >= 10
		and styled_sound.get_theme_color(
			"icon_normal_color") == Color.WHITE
		and styled_sound.get_theme_color(
			"font_disabled_color")
			!= styled_sound.get_theme_color("font_color"))
	# Dropdowns join the scheme: Quality and Frame cap
	# wore it closed, but the open menu was default
	# grey. Every option popup panel pays the buttons'
	# gold border (the positive control above), stays
	# deep, and speaks cream.
	var popups_scheme := true
	var popup_count := 0
	for node in panel.find_children("*", "OptionButton",
			true, false):
		var popup := (node as OptionButton).get_popup()
		popup_count += 1
		var popup_panel := popup.get_theme_stylebox(
			"panel") as StyleBoxFlat
		var popup_hover := popup.get_theme_stylebox(
			"hover") as StyleBoxFlat
		if popup_panel == null or popup_hover == null \
				or popup_panel.border_color \
					!= sound_style.border_color \
				or popup_panel.bg_color.get_luminance() \
					>= sound_style.bg_color \
						.get_luminance() \
				or popup.get_theme_color("font_color") \
					!= styled_sound.get_theme_color(
						"font_color"):
			popups_scheme = false
	check("settings dropdowns share the scheme",
		popups_scheme and popup_count >= 2)
	# Radio marks join the scheme: the open menu wore
	# indigo and gold, but its choice marks stayed the
	# engine's: unselected a near-black dot lost on the
	# indigo ground, selected a grey-white ring. Gold
	# ring both ways now, cream center only on the
	# chosen row, so state reads at a glance. Checked
	# ring pays the buttons' gold border (the positive
	# control above); unselected center stays clear.
	var radios_scheme := true
	for node in panel.find_children("*", "OptionButton",
			true, false):
		var popup := (node as OptionButton).get_popup()
		for mark in ["radio_checked", "radio_unchecked",
				"checked", "unchecked"]:
			if not popup.has_theme_icon_override(mark):
				radios_scheme = false
		var chosen := popup.get_theme_icon(
			"radio_checked").get_image() \
			if popup.has_theme_icon_override(
				"radio_checked") else null
		var unchosen := popup.get_theme_icon(
			"radio_unchecked").get_image() \
			if popup.has_theme_icon_override(
				"radio_unchecked") else null
		if chosen == null or unchosen == null \
				or chosen.get_width() < 24 \
				or absf(chosen.get_pixel(14, 2).r
					- sound_style.border_color.r) >= 0.01 \
				or absf(chosen.get_pixel(14, 2).g
					- sound_style.border_color.g) >= 0.01 \
				or chosen.get_pixel(14, 14).get_luminance() \
					< 0.7 \
				or unchosen.get_pixel(14, 14).a > 0.01 \
				or unchosen.get_pixel(14, 2).a < 0.5:
			radios_scheme = false
	check("settings dropdown radio marks share scheme",
		radios_scheme)
	# Closed row, same class: the chevron stayed the
	# engine's thin grey arrow, and _apply_sizes shrank
	# Button and CheckButton rows but walked past the
	# OptionButton sibling, so Quality and Frame cap
	# kept default words on a short screen. Fat gold
	# chevron now, words pay the Sound row's size (the
	# positive control), height pays the check row's.
	var arrows_scheme := true
	for node in panel.find_children("*", "OptionButton",
			true, false):
		var option := node as OptionButton
		var arrow := option.get_theme_icon("arrow") \
			if option.has_theme_icon_override("arrow") \
			else null
		var arrow_img := arrow.get_image() if arrow else null
		if arrow_img == null \
				or arrow_img.get_width() < 28 \
				or arrow_img.get_height() < 18 \
				or absf(arrow_img.get_pixel(15, 15).r
					- sound_style.border_color.r) >= 0.01 \
				or absf(arrow_img.get_pixel(15, 15).g
					- sound_style.border_color.g) >= 0.01 \
				or arrow_img.get_pixel(0, 0).a > 0.01 \
				or option.get_theme_font_size("font_size") \
					!= styled_sound.get_theme_font_size(
						"font_size") \
				or option.custom_minimum_size.y \
					!= (panel._motion as CheckButton) \
						.custom_minimum_size.y:
			arrows_scheme = false
	check("settings dropdown arrows and words share scheme",
		arrows_scheme)
	# Switch joins the scheme: Reduce motion wore it as
	# a row, but the toggle stayed the engine's small
	# grey pill. Fat faces now, on pays the buttons'
	# gold border (positive control above) with a cream
	# knob home right, off stays deep with knob left.
	var motion_check := panel._motion as CheckButton
	var on_icon := motion_check.get_theme_icon("checked") \
		if motion_check.has_theme_icon_override("checked") \
		else null
	var off_icon := motion_check.get_theme_icon("unchecked") \
		if motion_check.has_theme_icon_override("unchecked") \
		else null
	var on_img := on_icon.get_image() if on_icon else null
	var off_img := off_icon.get_image() if off_icon else null
	# Image pixels quantize to 8 bits, so scheme colors
	# read near, never exact: channel distance decides.
	var on_track_near := on_img != null \
		and absf(on_img.get_pixel(8, 15).r
			- sound_style.border_color.r) < 0.01 \
		and absf(on_img.get_pixel(8, 15).g
			- sound_style.border_color.g) < 0.01 \
		and absf(on_img.get_pixel(8, 15).b
			- sound_style.border_color.b) < 0.01
	var on_knob_near := on_img != null \
		and absf(on_img.get_pixel(41, 15).r
			- styled_sound.get_theme_color(
				"font_color").r) < 0.01 \
		and absf(on_img.get_pixel(41, 15).g
			- styled_sound.get_theme_color(
				"font_color").g) < 0.01
	check("settings switch shares the scheme",
		on_img != null and off_img != null
		and motion_check.has_theme_icon_override(
			"checked_disabled")
		and motion_check.has_theme_icon_override(
			"unchecked_disabled")
		and on_img.get_width() >= 52
		and on_img.get_height() >= 28
		and on_track_near and on_knob_near
		and off_img.get_pixel(48, 15).get_luminance() \
			< on_img.get_pixel(8, 15).get_luminance()
		and off_img.get_pixel(15, 15).get_luminance() \
			> off_img.get_pixel(48, 15).get_luminance())
	# Click hook, same sibling class: option and check
	# rows pressed silent while Buttons clicked. Real
	# nodes through the autoload hook, Button as the
	# positive control that already clicked.
	var hook_probe := CheckButton.new()
	var hook_option := OptionButton.new()
	var hook_button := Button.new()
	root.add_child(hook_probe)
	root.add_child(hook_option)
	root.add_child(hook_button)
	await process_frame
	var hook_id: int = root.get_node("UiSound") \
		.get_instance_id()
	check("option and check rows click like buttons",
		int(hook_probe.get_meta("ui_sound_hooked", 0)) \
			== hook_id
		and int(hook_option.get_meta(
			"ui_sound_hooked", 0)) == hook_id
		and int(hook_button.get_meta(
			"ui_sound_hooked", 0)) == hook_id)
	hook_probe.queue_free()
	hook_option.queue_free()
	hook_button.queue_free()
	surface_pause.open_settings(surface_res)
	check("settings surface opens on saved truth",
		panel.visible
		and absf(panel._sfx.value - surface_res.sfx_volume) < 0.001)
	# Slider readouts: every slider row says its value
	# in plain words on open, and the number rides the
	# drag live. Junk reads as no value, never invented.
	var sfx_value := panel.find_child("SfxValue", true,
		false) as Label
	var music_value := panel.find_child("MusicValue",
		true, false) as Label
	var sens_value := panel.find_child("SensitivityValue",
		true, false) as Label
	var camera_value := panel.find_child("CameraValue",
		true, false) as Label
	var saved_sfx: float = panel._sfx.value
	panel._sfx.value = 0.35
	var dragged_word: String = sfx_value.text \
		if sfx_value != null else ""
	panel._sfx.value = saved_sfx
	check("slider readouts say saved values plain",
		sfx_value != null and music_value != null
		and sens_value != null and camera_value != null
		and sfx_value.text == panel.value_word(
			surface_res.sfx_volume, "percent")
		and music_value.text == panel.value_word(
			surface_res.music_volume, "percent")
		and sens_value.text == panel.value_word(
			surface_res.sensitivity, "times")
		and camera_value.text == panel.value_word(
			surface_res.camera_distance, "plain"))
	check("slider readout rides the drag live",
		dragged_word == "35%"
		and panel.value_word(NAN, "percent") == "--"
		and panel.value_word(1.05, "times") == "1.05x"
		and panel.value_word(9.5, "plain") == "9.5")
	# Rows preview live while open: dragging volume is
	# audible before Close, like Sound and Air already
	# were. Restore both rows and the consumer cache.
	var own_preview = root.get_node("UiSound").settings
	var prior_own_volume: float = own_preview.volume
	var saved_music: float = panel._music.value
	panel._sfx.value = 0.35
	panel._music.value = 0.3
	var preview_live: bool = panel.visible \
		and absf(own_preview.volume - 0.35) < 0.001 \
		and absf(SettingsLive.music_gain() - 0.5) < 0.001
	panel._sfx.value = saved_sfx
	panel._music.value = saved_music
	own_preview.set_volume(prior_own_volume)
	check("volume rows preview live before close",
		preview_live
		and absf(SettingsLive.music_gain()
			- SettingsLive.music_gain_for(saved_music))
			< 0.001)
	# Preview writes no file: the live apply persisted
	# the own volume cache on every drag tick, so SFX
	# alone survived an app kill mid-preview while every
	# other row reverted, and a failed Save face could
	# stand over a volume that had already landed. Live
	# gain moves, disk holds, Save persists (positive
	# control). Rows and cache restored.
	var disk_preview = Settings.new()
	disk_preview.load_settings()
	var disk_before: float = disk_preview.volume
	var preview_target := 0.35 \
		if absf(disk_before - 0.35) > 0.01 else 0.45
	panel._sfx.value = preview_target
	disk_preview.load_settings()
	var preview_unwritten: bool = \
		absf(own_preview.volume - preview_target) < 0.001 \
		and absf(disk_preview.volume - disk_before) < 0.001
	# _save directly, not the button: its click would
	# cache the blip voice the next check counts.
	panel._save()
	disk_preview.load_settings()
	var save_persists: bool = \
		absf(disk_preview.volume - preview_target) < 0.001
	panel._sfx.value = saved_sfx
	own_preview.set_volume(prior_own_volume)
	check("preview writes no file, save persists volume",
		preview_unwritten and save_persists)
	# Gain preview alone is still blind: nothing sounds
	# while a volume slider drags. Releasing the drag
	# plays one tone at the new gain, each row paying
	# its own slider; Sound Off still mutes both.
	var ui_live = root.get_node("UiSound")
	var prior_muted_preview: bool = own_preview.muted
	own_preview.set_muted(false)
	panel._sfx.value = 0.35
	var tones_before: int = ui_live.cached_tones()
	panel._sfx.drag_ended.emit(true)
	var sfx_blip: bool = ui_live.cached_tones() > tones_before
	panel._music.value = 0.3
	tones_before = ui_live.cached_tones()
	panel._music.drag_ended.emit(true)
	var music_blip: bool = ui_live.cached_tones() > tones_before
	own_preview.set_muted(true)
	panel._sfx.value = 0.4
	tones_before = ui_live.cached_tones()
	panel._sfx.drag_ended.emit(true)
	var muted_blip_silent: bool = \
		ui_live.cached_tones() == tones_before
	panel._sfx.value = saved_sfx
	panel._music.value = saved_music
	own_preview.set_muted(prior_muted_preview)
	own_preview.set_volume(prior_own_volume)
	check("volume release blips at the new gain",
		sfx_blip and music_blip and muted_blip_silent
		and not bool(SettingsPanel.preview_tone(false)["music"])
		and bool(SettingsPanel.preview_tone(true)["music"]))
	# Dropdown choices answer too: opening Quality or
	# Frame cap clicks, but choosing from the menu
	# committed silent, and neither row changes anything
	# visible in the panel, so the choice landed with no
	# reply at all. Selection tones in the click voice;
	# Sound Off still mutes it (negative control).
	own_preview.set_muted(false)
	panel._sfx.value = 0.35
	var tones_choice_before: int = ui_live.tones_played()
	panel._quality.item_selected.emit(panel._quality.selected)
	var quality_choice_tones: bool = \
		ui_live.tones_played() == tones_choice_before + 1
	tones_choice_before = ui_live.tones_played()
	panel._frames.item_selected.emit(panel._frames.selected)
	var frames_choice_tones: bool = \
		ui_live.tones_played() == tones_choice_before + 1
	own_preview.set_muted(true)
	tones_choice_before = ui_live.tones_played()
	panel._quality.item_selected.emit(panel._quality.selected)
	var muted_choice_silent: bool = \
		ui_live.tones_played() == tones_choice_before
	panel._sfx.value = saved_sfx
	own_preview.set_muted(prior_muted_preview)
	own_preview.set_volume(prior_own_volume)
	check("dropdown choices answer in the click voice",
		quality_choice_tones and frames_choice_tones
		and muted_choice_silent)
	# Sensitivity and Camera distance releases answer
	# too: volume releases blip and dropdown choices
	# tone, but these two drags committed silent, and
	# sensitivity changes nothing visible in the panel
	# at all. Release tones in the click voice paying
	# SFX; an unchanged release and Sound Off stay
	# silent (negative controls).
	own_preview.set_muted(false)
	panel._sfx.value = 0.35
	var tones_drag_before: int = ui_live.tones_played()
	panel._sens.drag_ended.emit(true)
	var sens_release_tones: bool = \
		ui_live.tones_played() == tones_drag_before + 1
	tones_drag_before = ui_live.tones_played()
	panel._dist.drag_ended.emit(true)
	var dist_release_tones: bool = \
		ui_live.tones_played() == tones_drag_before + 1
	tones_drag_before = ui_live.tones_played()
	panel._sens.drag_ended.emit(false)
	var unchanged_release_silent: bool = \
		ui_live.tones_played() == tones_drag_before
	own_preview.set_muted(true)
	panel._dist.drag_ended.emit(true)
	var muted_release_silent: bool = \
		ui_live.tones_played() == tones_drag_before
	panel._sfx.value = saved_sfx
	own_preview.set_muted(prior_muted_preview)
	own_preview.set_volume(prior_own_volume)
	check("sensitivity and camera releases answer",
		sens_release_tones and dist_release_tones
		and unchanged_release_silent
		and muted_release_silent)
	# Key steps answer too: a focused slider steps on
	# arrow keys with no drag and no drag_ended, so
	# every release blip walked past it and the value
	# landed silent, volume unjudgeable. A key step
	# tones in the row's own voice (Music at SFX zero
	# is the positive control); a step that cannot
	# move the row stays silent.
	own_preview.set_muted(false)
	panel._sfx.value = 0.35
	var sens_key_before: float = panel._sens.value
	(panel._sens as HSlider).grab_focus()
	var tones_key_before: int = ui_live.tones_played()
	var key_right := InputEventKey.new()
	key_right.keycode = KEY_RIGHT
	key_right.pressed = true
	Input.parse_input_event(key_right)
	await process_frame
	await process_frame
	var sens_key_tones: bool = \
		panel._sens.value > sens_key_before \
		and ui_live.tones_played() == tones_key_before + 1
	panel._sens.value = sens_key_before
	panel._sfx.value = 0.0
	panel._music.value = 0.3
	(panel._music as HSlider).grab_focus()
	tones_key_before = ui_live.tones_played()
	Input.parse_input_event(key_right)
	await process_frame
	await process_frame
	var music_key_tones: bool = \
		ui_live.tones_played() == tones_key_before + 1
	panel._music.value = saved_music
	panel._sfx.value = 0.35
	panel._sens.value = panel._sens.max_value
	(panel._sens as HSlider).grab_focus()
	tones_key_before = ui_live.tones_played()
	Input.parse_input_event(key_right)
	await process_frame
	await process_frame
	var stuck_key_silent: bool = \
		panel._sens.value == panel._sens.max_value \
		and ui_live.tones_played() == tones_key_before
	panel._sens.value = sens_key_before
	panel._sfx.value = saved_sfx
	own_preview.set_muted(prior_muted_preview)
	own_preview.set_volume(prior_own_volume)
	check("slider key steps answer in the row voice",
		sens_key_tones and music_key_tones
		and stuck_key_silent)
	# Wheel steps answer too: a wheel notch over a
	# slider steps it with no drag and no key, so the
	# release and key answers both walked past it and
	# the value landed silent. A notch tones in the
	# row's own voice (Music at SFX zero is the
	# positive control); a notch that cannot move the
	# row stays silent. Headless mouse routing is
	# dead, so the seam emits like the drag_ended
	# pins above and the step lands by hand.
	own_preview.set_muted(false)
	panel._sfx.value = 0.35
	var sens_wheel_before: float = panel._sens.value
	var tones_wheel_before: int = ui_live.tones_played()
	var wheel_up := InputEventMouseButton.new()
	wheel_up.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_up.pressed = true
	wheel_up.factor = 1.0
	(panel._sens as HSlider).gui_input.emit(wheel_up)
	panel._sens.value = sens_wheel_before \
		+ panel._sens.step
	await process_frame
	await process_frame
	var sens_wheel_tones: bool = \
		panel._sens.value > sens_wheel_before \
		and ui_live.tones_played() \
			== tones_wheel_before + 1
	panel._sens.value = sens_wheel_before
	panel._sfx.value = 0.0
	panel._music.value = 0.3
	tones_wheel_before = ui_live.tones_played()
	(panel._music as HSlider).gui_input.emit(wheel_up)
	panel._music.value = 0.3 + panel._music.step
	await process_frame
	await process_frame
	var music_wheel_tones: bool = \
		ui_live.tones_played() == tones_wheel_before + 1
	panel._music.value = saved_music
	panel._sfx.value = 0.35
	panel._sens.value = panel._sens.max_value
	tones_wheel_before = ui_live.tones_played()
	(panel._sens as HSlider).gui_input.emit(wheel_up)
	await process_frame
	await process_frame
	var stuck_wheel_silent: bool = \
		panel._sens.value == panel._sens.max_value \
		and ui_live.tones_played() == tones_wheel_before
	panel._sens.value = sens_wheel_before
	panel._sfx.value = saved_sfx
	own_preview.set_muted(prior_muted_preview)
	own_preview.set_volume(prior_own_volume)
	check("slider wheel steps answer in the row voice",
		sens_wheel_tones and music_wheel_tones
		and stuck_wheel_silent)
	# Save answers on its face: a click was the only
	# reply, so Sound Off showed nothing and a failed
	# write looked saved. Press reads Saved, a row
	# change restores the action word, failure reads
	# failed. Restore the row before Close saves.
	var save_button := panel.find_child("Save", true,
		false) as Button
	save_button.pressed.emit()
	var save_answered: bool = save_button.text == "Saved"
	panel._sfx.value = 0.35
	var save_rearmed: bool = save_button.text == "Save"
	panel._sfx.value = saved_sfx
	own_preview.set_volume(prior_own_volume)
	# The extra rows are rows too: Sound, Vibration, and
	# Air live in the own file, so their presses walked
	# past the rearm and Save kept reading Saved (or Save
	# failed) over a change it never answered for. Each
	# press restores the action word; states restored.
	var extra_rearmed := true
	for extra_name in ["SoundRow", "VibrationRow",
			"AirRow"]:
		save_button.pressed.emit()
		(panel.find_child(extra_name, true, false)
			as Button).pressed.emit()
		extra_rearmed = extra_rearmed \
			and save_button.text == "Save"
	(panel.find_child("SoundRow", true, false) as Button) \
		.pressed.emit()
	(panel.find_child("VibrationRow", true, false)
		as Button).pressed.emit()
	(panel.find_child("AirRow", true, false) as Button) \
		.pressed.emit()
	(panel.find_child("AirRow", true, false) as Button) \
		.pressed.emit()
	check("save button answers, row change rearms it",
		save_answered and save_rearmed and extra_rearmed
		and panel.save_word(true) == "Saved"
		and panel.save_word(false) == "Save failed")
	panel._frames.selected = 1
	panel.close()
	check("close saves, applies frame cap, and reports",
		not panel.visible and bool(closed_flag[0])
		and surface_res.frame_cap == 60
		and Engine.max_fps == 60)
	# Title door is an exit like Back/Close: it saves
	# and applies slider intent before the host leaves
	# the scene (farm/map/battle change scene on it).
	surface_pause.open_settings(surface_res)
	panel._frames.selected = 0
	door_flag[0] = false
	(panel.find_child("TitleDoor", true, false) as Button) \
		.pressed.emit()
	check("title door saves, applies, reaches the host",
		bool(door_flag[0]) and not panel.visible
		and surface_res.frame_cap == 30
		and Engine.max_fps == 30)
	# Exits answer a failed save like Save does: the
	# first Close stays open reading Save failed and
	# reports nothing closed, a row change disarms so
	# the next Close tries the write again, and a
	# second exit with no change leaves anyway, so a
	# full disk warns but never traps. Good-path close
	# above is the positive control.
	surface_pause.open_settings(surface_res)
	panel._save_path = "user://settings.json/watchdog/settings.json"
	closed_flag[0] = false
	var first_exit: bool = panel.close()
	var stayed_reading: bool = panel.visible \
		and save_button.text == "Save failed" \
		and not bool(closed_flag[0])
	var sens_before: float = panel._sens.value
	panel._sens.value = sens_before + 0.05 \
		if sens_before < 1.9 else sens_before - 0.05
	var retry_exit: bool = panel.close()
	var second_exit: bool = panel.close()
	panel._save_path = ""
	surface_pause.open_settings(surface_res)
	panel._sens.value = sens_before
	panel.close()
	# Extra rows are row changes here too: Sound rearmed
	# Save's face but not the exit disarm, so after a
	# failed Close a Sound press let the next exit leave
	# without retrying the write it never answered for.
	surface_pause.open_settings(surface_res)
	panel._save_path = "user://settings.json/watchdog/settings.json"
	var muted_before_extra: bool = own_preview.muted
	var extra_first: bool = panel.close()
	(panel.find_child("SoundRow", true, false) as Button) \
		.pressed.emit()
	var extra_retry: bool = panel.close()
	var extra_second: bool = panel.close()
	panel._save_path = ""
	own_preview.set_muted(muted_before_extra)
	# Reset changes every row at once, so it is a row
	# change here too: it restated Save's face through
	# _refresh but left a failed exit armed, so Close
	# after Reset left over a failed write of the reset
	# values with no warning.
	surface_pause.open_settings(surface_res)
	panel._save_path = "user://settings.json/watchdog/settings.json"
	var reset_first: bool = panel.close()
	(panel.find_child("Reset", true, false) as Button) \
		.pressed.emit()
	var reset_retry: bool = panel.close()
	var reset_second: bool = panel.close()
	panel._save_path = ""
	check("failed save holds first exit, second leaves",
		not first_exit and stayed_reading
		and not retry_exit and second_exit
		and not extra_first and not extra_retry
		and extra_second
		and not reset_first and not reset_retry
		and reset_second and not panel.visible)
	# Reset writes the toolbox file on its own press,
	# and that write's failure was swallowed whole:
	# reset() saved and dropped the answer, so the rows
	# read defaults under a plain Save face while the
	# file kept the old values, reverting next launch
	# if the app died before Close retried. A failed
	# Reset reads Save failed at once, Close holds
	# once like any failed save, second exit leaves.
	# Good-path Reset below is the positive control.
	surface_pause.open_settings(surface_res)
	panel._save_path = "user://settings.json/watchdog/settings.json"
	(panel.find_child("Reset", true, false) as Button) \
		.pressed.emit()
	var reset_warned: bool = \
		save_button.text == "Save failed" and panel.visible
	var reset_held: bool = not panel.close() \
		and panel.visible \
		and save_button.text == "Save failed"
	var reset_left: bool = panel.close()
	panel._save_path = ""
	surface_pause.open_settings(surface_res)
	panel.close()
	check("reset save failure warns and holds exit",
		reset_warned and reset_held
		and reset_left and not panel.visible)
	# A Save that lands disarms the failed exit too:
	# Close failed and armed the leave-anyway press,
	# then Save succeeded, but the arm survived it, so
	# a later write failure let Close leave over rows
	# no warning ever answered for. The failed-exit
	# sequence above is the positive control.
	surface_pause.open_settings(surface_res)
	panel._save_path = "user://settings.json/watchdog/settings.json"
	var landed_first: bool = panel.close()
	panel._save_path = ""
	save_button.pressed.emit()
	var landed_saved: bool = save_button.text == "Saved"
	panel._save_path = "user://settings.json/watchdog/settings.json"
	var landed_retry: bool = panel.close()
	var landed_second: bool = panel.close()
	panel._save_path = ""
	surface_pause.open_settings(surface_res)
	panel.close()
	check("landed save disarms the failed exit",
		not landed_first and landed_saved
		and not landed_retry and landed_second
		and not panel.visible)
	# The extra rows write their own file on the press,
	# and that write's failure was swallowed whole: the
	# label flipped, Save read plain, Close left over a
	# toolbox save that never touched the own file, and
	# the row silently reverted next launch. A failed
	# extra press reads Save failed at once, Close
	# retries the own write and holds while it fails,
	# and leaves once it lands. Good-path extra presses
	# above are the positive control.
	surface_pause.open_settings(surface_res)
	var own_path_before: String = own_preview.path
	own_preview.save_settings()
	own_preview.path = own_path_before \
		+ "/watchdog/settings.json"
	var muted_before_own_fail: bool = own_preview.muted
	(panel.find_child("SoundRow", true, false) as Button) \
		.pressed.emit()
	var own_press_warned: bool = \
		save_button.text == "Save failed" and panel.visible
	var own_first_exit: bool = panel.close()
	var own_held: bool = not own_first_exit \
		and panel.visible \
		and save_button.text == "Save failed"
	own_preview.path = own_path_before
	var own_retry_exit: bool = panel.close()
	own_preview.set_muted(muted_before_own_fail)
	check("extra row save failure warns and holds exit",
		own_press_warned and own_held
		and own_retry_exit and not panel.visible)
	# Reopening starts at the top row: the scroll
	# position survived Close, so a player who scrolled
	# to Close on a short screen reopened mid-list with
	# the first rows above the fold and no sign they
	# existed. A tall row forces the overflow a short
	# screen makes; scroll down (positive control),
	# close, reopen at the top.
	var tall_row := Control.new()
	tall_row.custom_minimum_size = Vector2(0, 800)
	panel.add_extra_row(tall_row)
	surface_pause.open_settings(surface_res)
	await process_frame
	await process_frame
	var reopen_scroll := panel.find_children("*",
		"ScrollContainer", true, false)[0] as ScrollContainer
	reopen_scroll.scroll_vertical = 160
	await process_frame
	var scrolled_down: bool = \
		reopen_scroll.scroll_vertical > 0
	panel.close()
	surface_pause.open_settings(surface_res)
	await process_frame
	await process_frame
	var reopened_at_top: bool = \
		reopen_scroll.scroll_vertical == 0
	panel.close()
	await process_frame
	check("settings scrolls down when rows overflow",
		scrolled_down)
	check("settings reopen at the top row",
		reopened_at_top and not panel.visible)
	# Focus follows into view: on a short screen the
	# fit floor leaves rows below the fold, and a
	# keyboard or pad player stepping focus to Close
	# landed on a button the scroll never showed.
	# The tall row still overflows; focusing Close
	# must scroll it into view.
	surface_pause.open_settings(surface_res)
	await process_frame
	await process_frame
	var focus_close := panel.find_child(
		"Close", true, false) as Button
	focus_close.grab_focus()
	await process_frame
	await process_frame
	check("settings scroll follows focus to Close",
		reopen_scroll.follow_focus
		and reopen_scroll.scroll_vertical > 0)
	panel.close()
	panel._box.remove_child(tall_row)
	tall_row.free()
	await process_frame
	# On the title itself the door is a dead button:
	# the player is already home and a press only
	# closes the panel. The title host builds without
	# it; every other row still ships. The check above
	# is the positive control: default builds carry it.
	var home_pause = PauseToolkit.new()
	var home_built: Dictionary = SettingsPanel.build(
		root, layer, home_pause,
		func() -> void: pass,
		func() -> void: pass, false)
	var home_panel = home_built["panel"]
	await process_frame
	check("title host carries no dead title door",
		home_panel.find_child("TitleDoor", true, false) == null
		and home_panel.find_child("SoundRow", true, false) != null
		and home_panel.find_child("AirRow", true, false) != null
		and home_panel.find_child("PrivacySummary", true, false) != null)
	# Backdrop joins the scheme: title dims behind the
	# panel, other hosts floated it over the bright live
	# scene. Default build carries the dim behind the
	# panel eating outside taps; title build skips it,
	# its own dim already pays (positive control pair).
	var dim = panel.find_child("SettingsDim", true,
		false) as ColorRect
	check("settings backdrop dims off-title hosts only",
		dim != null
		and panel.get_child(0) == dim
		and dim.color.a > 0.5 and dim.color.a < 0.8
		and dim.mouse_filter == Control.MOUSE_FILTER_STOP
		and home_panel.find_child("SettingsDim", true,
			false) == null)
	# One SFX truth at boot: the row value syncs into the
	# consumer cache, mute and air untouched, no write
	# when already equal, junk reads the row default.
	var sync_probe = Settings.new()
	sync_probe.path = "user://test_settings_probe.json"
	sync_probe.volume = 1.0
	sync_probe.muted = true
	sync_probe.weather_air = "off"
	var synced := UiSound.sync_sfx_volume(sync_probe, 0.8)
	var resynced := UiSound.sync_sfx_volume(sync_probe, 0.8)
	sync_probe.volume = 0.3
	var junk_synced := UiSound.sync_sfx_volume(
		sync_probe, NAN)
	check("boot sync pays the row, keeps mute and air",
		synced and not resynced and junk_synced
		and absf(sync_probe.volume - 0.8) < 0.0001
		and sync_probe.muted
		and sync_probe.weather_air == "off")
	# Reset to Defaults covers the extra rows: Air back
	# to Full and mute lifted, not just the toolbox rows.
	var own_live = root.get_node("UiSound").settings
	var prior_air: String = own_live.weather_air
	var prior_muted: bool = own_live.muted
	var prior_volume: float = own_live.volume
	own_live.weather_air = "off"
	own_live.muted = true
	own_live.save_settings()
	surface_pause.open_settings(surface_res)
	(panel.find_child("Reset", true, false) as Button) \
		.pressed.emit()
	var air_row := panel.find_child("AirRow", true, false) \
		as Button
	var sound_row := panel.find_child("SoundRow", true,
		false) as Button
	check("reset defaults air and mute too",
		own_live.weather_air == "full"
		and not own_live.muted
		and sound_row.text == "Sound: On"
		and air_row.text == "Air: Full"
		and absf(surface_res.sfx_volume - 0.8) < 0.0001
		and absf(own_live.volume - 0.8) < 0.0001)
	# Sound answers in the ear like Vibration answers
	# in the hand: turning it back On clicks once (the
	# factory handler unmutes before the click hook,
	# connected when the row entered the tree, fires),
	# turning it Off stays silent. Unpinned, a reorder
	# would mute the On press exactly as Reset's click
	# was muted before its blip.
	var ui_sound_row = root.get_node("UiSound")
	var tones_sound_before: int = \
		ui_sound_row.tones_played()
	sound_row.pressed.emit()
	var muted_live: bool = own_live.muted \
		and sound_row.text == "Sound: Off" \
		and own_live.gain() == 0.0 \
		and ui_sound_row.tones_played() \
			== tones_sound_before
	tones_sound_before = ui_sound_row.tones_played()
	sound_row.pressed.emit()
	check("sound row mutes and unmutes live",
		muted_live and not own_live.muted
		and sound_row.text == "Sound: On"
		and ui_sound_row.tones_played()
			== tones_sound_before + 1)
	panel.close()
	own_live.set_muted(true)
	surface_pause.open_settings(surface_res)
	check("sound label refreshes on open",
		sound_row.text == "Sound: Off")
	panel.close()
	# Reset answers like the rows it resets: a volume
	# release blips and Vibration On buzzes, but Reset
	# lifting mute and restoring vibration said nothing.
	# Its click fires while still muted (the extras
	# unmute after it) and no buzz followed, so the
	# player could not tell sound was back.
	var ui_reset = root.get_node("UiSound")
	var prior_vibration_reset: bool = own_live.vibration
	own_live.set_muted(true)
	own_live.set_vibration(false)
	Haptics.enabled = false
	surface_pause.open_settings(surface_res)
	var tones_reset_before: int = ui_reset.tones_played()
	var pulses_reset_before: int = Haptics.pulse_count()
	(panel.find_child("Reset", true, false) as Button) \
		.pressed.emit()
	var reset_answers: bool = not own_live.muted \
		and own_live.vibration \
		and ui_reset.tones_played() \
			== tones_reset_before + 1 \
		and Haptics.pulse_count() \
			== pulses_reset_before + 1 \
		and Haptics.last_pulse_ms() == 30
	# Already at defaults, Reset is just its click: no
	# second blip and no buzz for a state that never
	# changed (positive control above, this the negative).
	tones_reset_before = ui_reset.tones_played()
	pulses_reset_before = Haptics.pulse_count()
	(panel.find_child("Reset", true, false) as Button) \
		.pressed.emit()
	check("reset answers when it brings sound and buzz back",
		reset_answers
		and ui_reset.tones_played() \
			== tones_reset_before + 1 \
		and Haptics.pulse_count() == pulses_reset_before)
	# Volume restored from silence answers in its own
	# voice too: Reset lifting mute blips and restoring
	# vibration buzzes, but Music at zero came back to
	# 60% under an SFX click only, so the row the player
	# silenced never spoke its return. SFX at zero is
	# answered by the click itself (the toolbox reset
	# restores the gain before the click hook fires), so
	# the whole press is click plus one music note, never
	# a second SFX blip. Already-default Reset below is
	# the negative control: click only.
	panel._sfx.value = 0.0
	panel._music.value = 0.0
	var reset_button := panel.find_child("Reset",
		true, false) as Button
	tones_reset_before = ui_reset.tones_played()
	reset_button.button_down.emit()
	reset_button.pressed.emit()
	var reset_volume_answers: bool = \
		absf(surface_res.sfx_volume - 0.8) < 0.0001 \
		and absf(surface_res.music_volume - 0.6) < 0.0001 \
		and ui_reset.tones_played() \
			== tones_reset_before + 2
	tones_reset_before = ui_reset.tones_played()
	reset_button.button_down.emit()
	reset_button.pressed.emit()
	check("reset answers volume it brings back from zero",
		reset_volume_answers
		and ui_reset.tones_played() \
			== tones_reset_before + 1)
	panel.close()
	own_live.set_vibration(prior_vibration_reset)
	Haptics.enabled = prior_vibration_reset
	# Vibration is its own door: battle big beats and
	# confirmed marches buzzed with no row to stop them,
	# Sound Off included, and pulse() bypassed the
	# haptics enabled gate play() already paid. Toggle
	# flips the saved word, the gate, and the buzz itself;
	# label refreshes on open like Sound and Air.
	var vibration_row := panel.find_child("VibrationRow",
		true, false) as Button
	var prior_vibration: bool = own_live.vibration
	own_live.set_vibration(true)
	Haptics.enabled = true
	var buzz_probe = Haptics.new()
	surface_pause.open_settings(surface_res)
	var vibration_on: bool = vibration_row.text \
		== "Vibration: On" and buzz_probe.pulse(30)
	var pulses_before: int = Haptics.pulse_count()
	vibration_row.pressed.emit()
	var vibration_off: bool = not own_live.vibration \
		and vibration_row.text == "Vibration: Off" \
		and not Haptics.enabled \
		and not buzz_probe.pulse(85) \
		and Haptics.pulse_count() == pulses_before
	# Turning it on answers in the hand like a volume
	# release blip answers in the ear; the press that
	# stops the buzz never buzzes (off above is the
	# negative control, on below the positive).
	vibration_row.pressed.emit()
	var vibration_preview: bool = own_live.vibration \
		and vibration_row.text == "Vibration: On" \
		and Haptics.pulse_count() == pulses_before + 1 \
		and Haptics.last_pulse_ms() == 30 \
		and SettingsPanel.vibration_preview_ms(true) == 30 \
		and SettingsPanel.vibration_preview_ms(false) == 0
	check("vibration on buzzes once, off stays silent",
		vibration_preview)
	vibration_row.pressed.emit()
	panel.close()
	own_live.set_vibration(true)
	surface_pause.open_settings(surface_res)
	var vibration_refresh: bool = vibration_row.text \
		== "Vibration: On"
	(panel.find_child("Reset", true, false) as Button) \
		.pressed.emit()
	check("vibration row gates the buzz live",
		vibration_on and vibration_off
		and vibration_refresh
		and own_live.vibration and Haptics.enabled
		and vibration_row.text == "Vibration: On"
		and not buzz_probe.pulse(0))
	panel.close()
	own_live.set_vibration(prior_vibration)
	Haptics.enabled = prior_vibration
	buzz_probe.free()
	own_live.weather_air = prior_air
	own_live.muted = prior_muted
	own_live.set_volume(prior_volume)
	# Air label reads effective truth: Reduce motion caps
	# Full at Reduced, so Air: Full lied and the first
	# press changed nothing visible. Capped Full names
	# its cap, toggling motion restates the row live,
	# and uncapped states read plain (positive control).
	own_live.weather_air = "full"
	own_live.save_settings()
	surface_pause.open_settings(surface_res)
	var air_plain: bool = air_row.text == "Air: Full"
	panel._motion.button_pressed = true
	var air_capped: bool = air_row.text == \
		"Air: Reduced (Reduce motion)"
	air_row.pressed.emit()
	var air_pressed: bool = own_live.weather_air == "reduced" \
		and air_row.text == "Air: Reduced"
	panel._motion.button_pressed = false
	air_row.pressed.emit()
	air_row.pressed.emit()
	check("air label names the reduce motion cap",
		air_plain and air_capped and air_pressed
		and own_live.weather_air == "full"
		and air_row.text == "Air: Full"
		and SettingsLive.air_word_for("off", true)
			== "Air: Off")
	panel.close()
	own_live.weather_air = prior_air
	own_live.muted = prior_muted
	own_live.set_volume(prior_volume)
	# Air pays live truth like Sound and Vibration: a
	# failed Air write flips the label and the own
	# resource, but the refresh read the file, so the
	# air kept running the old mode under an Off label
	# until a retry landed. Emitters before the presses
	# are the positive control.
	own_live.weather_air = "full"
	own_live.save_settings()
	var air_probe = WeatherAir.new()
	air_probe.name = "WeatherAir"
	root.add_child(air_probe)
	air_probe.configure("fight", "kiln", 0.79, 3,
		20261224, Vector3.ZERO, Vector3(6, 1.5, 5),
		"", "ember")
	var air_live_before: bool = air_probe.emitter_count() > 0
	surface_pause.open_settings(surface_res)
	var air_path_before: String = own_live.path
	own_live.path = air_path_before + "/watchdog/settings.json"
	air_row.pressed.emit()
	air_row.pressed.emit()
	var air_failed_live: bool = air_live_before \
		and own_live.weather_air == "off" \
		and air_row.text == "Air: Off" \
		and air_probe.emitter_count() == 0
	own_live.path = air_path_before
	panel.close()
	check("failed air write still pays live air",
		air_failed_live)
	air_probe.free()
	own_live.weather_air = prior_air
	own_live.muted = prior_muted
	own_live.set_volume(prior_volume)
	# Reset resets live, not just the widgets and file:
	# the refresh after reset must not preview the stale
	# pre-reset rows back over the defaults. Quality,
	# frame cap, and reduce motion set silently in the
	# refresh were the rows left stale until Close.
	surface_pause.open_settings(surface_res)
	panel._quality.selected = 2
	panel._frames.selected = 1
	panel._motion.button_pressed = true
	panel.close()
	var pre_reset_live: bool = surface_res.quality == 2 \
		and surface_res.frame_cap == 60 \
		and surface_res.reduce_motion \
		and Engine.max_fps == 60
	surface_pause.open_settings(surface_res)
	(panel.find_child("Reset", true, false) as Button) \
		.pressed.emit()
	check("reset defaults quality frames motion live",
		pre_reset_live
		and surface_res.quality == 1
		and surface_res.frame_cap == 30
		and not surface_res.reduce_motion
		and Engine.max_fps == 30
		and panel._quality.selected == 1
		and panel._frames.get_selected_id() == 30
		and not panel._motion.button_pressed)
	panel.close()
	own_live.weather_air = prior_air
	own_live.muted = prior_muted
	own_live.set_volume(prior_volume)
	# Landscape fit (TODO 1): every row on screen without
	# scrolling, Close inside the viewport, both ways up.
	# The scroll viewport is the truth, not the panel:
	# panel height includes its margins, so the old pin
	# passed while content ran 5px past the scroll area,
	# Close clipped at the fold and the fat bar showed
	# full-height for a 5px scroll on off-title hosts
	# (the Title Screen row title itself does not carry).
	surface_pause.open_settings(surface_res)
	root.size = Vector2i(1280, 720)
	for i in 4:
		await process_frame
	var close_btn := panel.find_child(
		"Close", true, false) as Button
	var fit_scroll := panel.find_children("*",
		"ScrollContainer", true, false)[0] \
		as ScrollContainer
	check("settings fits landscape, close on screen",
		panel._box.get_combined_minimum_size().y
			<= fit_scroll.size.y + 1.0
		and close_btn.get_global_rect().end.y
			<= fit_scroll.get_global_rect().end.y + 1.0
		and not fit_scroll.get_v_scroll_bar().visible
		and panel.separation_for(1.0) == 4
		and panel.separation_for(0.65) < 4
		and panel.separation_for(0.1) >= 2)
	root.size = Vector2i(720, 1280)
	for i in 4:
		await process_frame
	check("settings fits portrait, close on screen",
		panel._box.get_combined_minimum_size().y
			<= fit_scroll.size.y + 1.0
		and close_btn.get_global_rect().end.y
			<= fit_scroll.get_global_rect().end.y + 1.0
		and not fit_scroll.get_v_scroll_bar().visible)
	panel.close()
	Engine.max_fps = 30
	layer.queue_free()
	# Every Settings row has a consumer (TODO 1): music
	# slider gains pulse/ambience at authored default 1,
	# sensitivity scales pinch symmetrically, reduce
	# motion caps full air. Pure helpers, positive and
	# negative controls both.
	check("music slider default is authored gain, zero silent",
		absf(SettingsLive.music_gain_for(0.6) - 1.0) < 0.001
		and SettingsLive.music_gain_for(0.0) == 0.0
		and SettingsLive.music_gain_for(1.0) > 1.0
		and SettingsLive.music_gain_for(NAN) == 1.0)
	# SFX at zero used to silence music too, because every
	# tone paid the SFX cache first. Music pays only its
	# slider (authored default exact: 0.8), effects pay
	# SFX, Sound Off still mutes both, junk is silence.
	check("music pays its slider, not SFX; mute pays both",
		absf(UiSound.tone_gain_for(0.0, false, true, 1.0)
			- 0.8) < 0.001
		and UiSound.tone_gain_for(0.0, false, false, 1.0)
			== 0.0
		and absf(UiSound.tone_gain_for(0.5, false, false,
			0.0) - 0.5) < 0.001
		and UiSound.tone_gain_for(1.0, true, true, 1.0)
			== 0.0
		and UiSound.tone_gain_for(1.0, true, false, 1.0)
			== 0.0
		and UiSound.tone_gain_for(0.0, false, true, NAN)
			== 0.0)
	var saved_music_row: float = SettingsLive.res().music_volume
	SettingsLive.res().music_volume = 0.6
	var sfx_zero = UiSound.new()
	sfx_zero.settings = Settings.new()
	sfx_zero.settings.path = "user://test_settings_probe.json"
	sfx_zero.settings.volume = 0.0
	sfx_zero.settings.muted = false
	root.add_child(sfx_zero)
	await process_frame
	sfx_zero.play_tone(660.0, 0.1, 0.0)
	var effects_silent: bool = sfx_zero.cached_tones() == 0
	sfx_zero.play_tone(660.0, 0.1, 0.0, "sine", 0.0,
		0.244, true)
	check("SFX zero still renders music, effects silent",
		effects_silent and sfx_zero.cached_tones() == 1)
	sfx_zero.queue_free()
	SettingsLive.res().music_volume = saved_music_row
	check("pinch sensitivity symmetric, junk is identity",
		absf(SettingsLive.pinch_factor_for(1.2, 1.0) - 1.2) < 0.001
		and SettingsLive.pinch_factor_for(1.2, 2.0) > 1.2
		and absf(SettingsLive.pinch_factor_for(1.2, 2.0)
			* SettingsLive.pinch_factor_for(1.0 / 1.2, 2.0)
			- 1.0) < 0.001
		and SettingsLive.pinch_factor_for(0.0, 2.0) == 1.0)
	# Wheel zoom pays sensitivity on map and fight like
	# farm: authored 0.9/1.1 step exact at sensitivity 1,
	# bigger step at 2, symmetric up then down.
	check("wheel sensitivity authored step, symmetric",
		absf(2.0 / SettingsLive.wheel_factor_for(true, 1.0)
			- 1.8) < 0.001
		and absf(2.0 / SettingsLive.wheel_factor_for(false, 1.0)
			- 2.2) < 0.001
		and 2.0 / SettingsLive.wheel_factor_for(true, 2.0) < 1.8
		and 2.0 / SettingsLive.wheel_factor_for(false, 2.0) > 2.2
		and absf(SettingsLive.wheel_factor_for(true, 2.0)
			* SettingsLive.wheel_factor_for(false, 2.0)
			- pow(1.0 / 0.99, 2.0)) < 0.001)
	# Card swipe pays sensitivity like camera drags:
	# authored 0.012 rate exact at 1, doubles at 2,
	# junk drag or junk row is still, never a spin.
	check("card swipe sensitivity authored rate, junk still",
		absf(SettingsLive.drag_turn_for(100.0, 1.0)
			- 1.2) < 0.001
		and absf(SettingsLive.drag_turn_for(100.0, 2.0)
			- 2.4) < 0.001
		and SettingsLive.drag_turn_for(NAN, 1.0) == 0.0
		and SettingsLive.drag_turn_for(100.0, NAN) == 0.0)
	check("reduce motion caps full air only",
		SettingsLive.air_mode_for("full", true) == "reduced"
		and SettingsLive.air_mode_for("full", false) == "full"
		and SettingsLive.air_mode_for("off", true) == "off"
		and SettingsLive.air_mode_for("reduced", true)
			== "reduced")
	# Camera distance applies live in _apply_camera on
	# farm, map, and fight: default distance is identity,
	# farther pulls back, junk distance is identity.
	check("camera distance zoom live, default identity",
		absf(SettingsLive.zoom_for(1.55, 9.0) - 1.55) < 0.001
		and SettingsLive.zoom_for(1.55, 18.0) > 3.0
		and SettingsLive.zoom_for(1.55, 4.5) < 1.55
		and absf(SettingsLive.zoom_for(1.55, NAN) - 1.55)
			< 0.001)
	# No dead travel: every step of the 6..30 slider moves
	# the camera, including past the old 18 saturation.
	check("camera distance slider has no dead travel",
		SettingsLive.zoom_for(1.55, 30.0)
			> SettingsLive.zoom_for(1.55, 24.0)
		and SettingsLive.zoom_for(1.55, 24.0)
			> SettingsLive.zoom_for(1.55, 18.0)
		and SettingsLive.zoom_for(1.55, 6.0)
			< SettingsLive.zoom_for(1.55, 9.0)
		and SettingsLive.zoom_for(1.55, 1000.0)
			== SettingsLive.zoom_for(1.55, 30.0))
	# Quality re-pin warms the new tier like boot: with
	# the best tier cleared from every cache, repin must
	# queue it again, not leave the next body paying
	# synchronous generation. Cleared-absent is the
	# positive control; saved row restored after.
	var saved_quality: int = SettingsLive.res().quality
	for cache in [Textures._textures, Textures._normals,
			Textures._async_images, Textures._async_tasks]:
		for key in cache.keys():
			if String(key).contains("|best"):
				cache.erase(key)
	var cleared: bool = not Textures._async_tasks.has(
		"scale|best") and not Textures._textures.has(
		"scale|best")
	SettingsLive.res().quality = 0
	CreatureBody.repin_quality()
	check("quality repin warms the new tier",
		cleared and Textures.quality == "best"
		and (Textures._async_tasks.has("scale|best")
			or Textures._async_images.has("scale|best")
			or Textures._textures.has("scale|best")))
	SettingsLive.res().quality = saved_quality
	Textures.set_quality(SettingsLive.quality_name())
	# Quality reaches the player body: it built at a
	# hardcoded medium whatever the row said. Default
	# row keeps medium exact (positive control), Best
	# steps down, Maximum steps up, junk clamps.
	SettingsLive.res().quality = 1
	var avatar_default = PlayerAvatar.build("fight")
	SettingsLive.res().quality = 2
	var avatar_max = PlayerAvatar.build("fight")
	SettingsLive.res().quality = 0
	var avatar_best = PlayerAvatar.build("fight")
	check("quality row builds the player body tier",
		String(avatar_default.get_node("CreatorBody")
			.get_meta("quality")) == "medium"
		and String(avatar_max.get_node("CreatorBody")
			.get_meta("quality")) == "high"
		and String(avatar_best.get_node("CreatorBody")
			.get_meta("quality")) == "low"
		and SettingsLive.creator_tier_for(-9) == "low"
		and SettingsLive.creator_tier_for(99) == "high")
	avatar_default.free()
	avatar_max.free()
	avatar_best.free()
	SettingsLive.res().quality = saved_quality
	# Quality applies to bodies already on screen, like
	# Camera distance previews live: repin only dressed
	# the next body built, so choosing a tier on the farm
	# changed nothing visible until the next scene. The
	# one apply path refreshes skin textures under the
	# host when the tier actually changes; an unchanged
	# apply leaves the texture object alone.
	SettingsLive.res().quality = 1
	CreatureBody.repin_quality()
	var quality_host := Node3D.new()
	root.add_child(quality_host)
	var quality_body = CreatureBody.build(
		Creatures.starter("kiln", Vector2i.ZERO))
	quality_host.add_child(quality_body)
	# Your body stands on the same screen: creature
	# skins refreshed under the host, but the avatar
	# kept its build tier until the next scene.
	var quality_avatar = PlayerAvatar.build("fight")
	quality_host.add_child(quality_avatar)
	var avatar_inner: Node = quality_avatar \
		.get_node("CreatorBody")
	var avatar_tier := String(
		avatar_inner.get_meta("quality"))
	var torso := quality_body.find_child(
		"TorsoMesh", true, false) as MeshInstance3D
	var torso_mat := torso.material_override \
		as StandardMaterial3D
	var ultra_width: int = torso_mat.albedo_texture \
		.get_width()
	SettingsLive.res().quality = 0
	SettingsPanel._apply_live(quality_host,
		SettingsLive.res())
	var best_tex := torso_mat.albedo_texture
	var best_inner: Node = quality_avatar \
		.get_node("CreatorBody")
	SettingsPanel._apply_live(quality_host,
		SettingsLive.res())
	check("quality applies to bodies on screen",
		ultra_width == 512
		and best_tex.get_width() == 256
		and torso_mat.albedo_texture == best_tex
		and torso_mat.roughness_texture == best_tex
		and avatar_tier == "medium"
		and best_inner != avatar_inner
		and String(best_inner.get_meta("quality"))
			== "low"
		and quality_avatar.get_node("CreatorBody")
			== best_inner
		and best_inner.find_child("CoiledNet",
			true, false) != null
		and quality_avatar._base_pose == "fight")
	quality_host.free()
	SettingsLive.res().quality = saved_quality
	CreatureBody.repin_quality()
	await process_frame
	var pause_kit = PauseToolkit.new()
	var opened := [false]
	var entries: Array = pause_kit.pause_entries({
		"resume": func() -> void: pass,
		"settings": func() -> void: opened[0] = true,
	}, [{"label": "Settings", "key": "settings"}], [])
	check("pause entries resume first, no dead exits",
		entries.size() == 2
		and String(entries[0][0]) == "Resume"
		and String(entries[1][0]) == "Settings")
	(entries[1][1] as Callable).call()
	check("settings subpanel remembers pause origin",
		bool(opened[0])
		and pause_kit.take_origin() == "pause"
		and pause_kit.take_origin() == "")
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(scratch.path))
	await process_frame

	# One scale rule: exact 1 at the reference frame and
	# on a tall phone canvas, grow-only and capped on a
	# wide canvas, junk reads as reference. The sweep
	# scales from authored, never from scaled, and
	# shrinking back restores the authored word.
	check("scale is exact one at reference and tall phone",
		ScreenScale.factor_for(Vector2(720, 1280)) == 1.0
		and ScreenScale.factor_for(Vector2(720, 1600)) == 1.0
		and ScreenScale.font_for(30, Vector2(720, 1600)) == 30)
	check("wide canvas grows text, capped, never shrinks",
		ScreenScale.font_for(30, Vector2(960, 1280)) == 39
		and ScreenScale.font_for(30, Vector2(4000, 4000)) == 39
		and ScreenScale.font_for(30, Vector2(360, 640)) == 30)
	check("junk size and junk font read honest",
		ScreenScale.factor_for(Vector2(NAN, NAN)) == 1.0
		and ScreenScale.factor_for(Vector2.ZERO) == 1.0
		and ScreenScale.font_for(0, Vector2(960, 1280)) == 0)
	var scale_root := VBoxContainer.new()
	var scaled_label := Label.new()
	scaled_label.add_theme_font_size_override("font_size", 30)
	var plain_label := Label.new()
	var pinned_label := Label.new()
	pinned_label.add_theme_font_size_override("font_size", 30)
	pinned_label.set_meta("no_screen_scale", true)
	scale_root.add_child(scaled_label)
	scale_root.add_child(plain_label)
	scale_root.add_child(pinned_label)
	root.add_child(scale_root)
	ScreenScale.apply_to(scale_root, Vector2(960, 1280))
	ScreenScale.apply_to(scale_root, Vector2(960, 1280))
	check("sweep scales from authored once, opt-out pinned",
		scaled_label.get_theme_font_size("font_size") == 39
		and pinned_label.get_theme_font_size("font_size") == 30
		and not plain_label.has_theme_font_size_override(
			"font_size"))
	ScreenScale.apply_to(scale_root, Vector2(720, 1280))
	check("shrinking back restores the authored word",
		scaled_label.get_theme_font_size("font_size") == 30)
	scale_root.queue_free()
	await process_frame


	# Tireless night report: the rested creature is named, so a
	# missing meal never reads as a bug.
	var gs_tireless = GameState.new()
	gs_tireless.new_game(42)
	gs_tireless.roster()[0]["trait"] = "tireless"
	gs_tireless.roster()[0]["meal_rest"] = true
	for meal in ["bread", "ember_pepper_skewer", "omelet",
			"turnip_stew", "roast_meat", "elixir"]:
		gs_tireless.inventory[meal] = 5
	var tireless_night: Dictionary = gs_tireless.end_day()
	check("night report names the tireless rest",
		String(tireless_night["report"]).contains(
			"is Tireless and needed no meal tonight")
		and tireless_night["feeding"]["rested"].size() == 1)

	# Guarding is a real post: a Fang on Guard and Hunt work
	# covers claimed nodes, recall and KO uncover them.
	var gs_guard = GameState.new()
	gs_guard.new_game(42)
	for nid in ["farmstead", "sawmill"]:
		gs_guard.expedition.node_by_id(nid)["claimed"] = true
	var fang_rng = RandomNumberGenerator.new()
	fang_rng.seed = 11
	var fang: Dictionary = Creatures.wild(
		"fang", Vector2i(6, 2), fang_rng, "cap_fang")
	gs_guard.expedition.warband_pos = gs_guard.expedition.node_by_id("den_fang")["pos"]
	gs_guard.expedition.resolve_battle(
		gs_guard.expedition.node_by_id("den_fang"), true, [fang], 0)
	check("claimed nodes start unguarded",
		not bool(gs_guard.expedition.node_by_id("farmstead")["guarded"]))
	check("fang takes the guard post",
		gs_guard.assign_to_work("cap_fang")
		and String(gs_guard.roster()[1]["assigned_job"]) == "guard_hunt")
	check("posted fang guards the first claimed node",
		bool(gs_guard.expedition.node_by_id("farmstead")["guarded"])
		and not bool(gs_guard.expedition.node_by_id("sawmill")["guarded"]))
	gs_guard.roster()[1]["ko_days"] = 1
	gs_guard.refresh_guards()
	check("knocked out guard covers nothing",
		not bool(gs_guard.expedition.node_by_id("farmstead")["guarded"]))
	gs_guard.roster()[1]["ko_days"] = 0
	gs_guard.refresh_guards()
	check("woken guard stands watch again",
		bool(gs_guard.expedition.node_by_id("farmstead")["guarded"]))
	# Hungry is half work on every post, guard included:
	# a tier 2 watch covers two nodes fed, one hungry,
	# never the full rank on an empty stomach.
	gs_guard.roster()[1]["tier"] = 2
	gs_guard.refresh_guards()
	check("fed tier two guard covers both claims",
		bool(gs_guard.expedition.node_by_id("farmstead")["guarded"])
		and bool(gs_guard.expedition.node_by_id("sawmill")["guarded"]))
	gs_guard.roster()[1]["hungry"] = true
	gs_guard.refresh_guards()
	check("hungry guard covers half its rank",
		bool(gs_guard.expedition.node_by_id("farmstead")["guarded"])
		and not bool(gs_guard.expedition.node_by_id("sawmill")["guarded"]))
	gs_guard.roster()[1]["hungry"] = false
	gs_guard.roster()[1]["tier"] = 1
	gs_guard.refresh_guards()
	var fiber_before := int(gs_guard.inventory.get("fiber", 0))
	for d in range(30):
		gs_guard.end_day()
	check("guarded node is never raided across thirty nights",
		not bool(gs_guard.expedition.node_by_id("farmstead")["raided"])
		and int(gs_guard.inventory.get("fiber", 0)) > fiber_before)
	check("recall uncovers the node",
		gs_guard.assign_to_squad("cap_fang")
		and not bool(gs_guard.expedition.node_by_id("farmstead")["guarded"]))

	# A claim lands under the watch already posted: guard
	# coverage refreshes at resolve, not only at sleep, so
	# the map never calls a guarded claim unguarded all day.
	var gs_claim = GameState.new()
	gs_claim.new_game(42)
	var claim_rng = RandomNumberGenerator.new()
	claim_rng.seed = 11
	var claim_fang: Dictionary = Creatures.wild(
		"fang", Vector2i(6, 2), claim_rng, "claim_fang")
	gs_claim.expedition.warband_pos = gs_claim.expedition.node_by_id("den_fang")["pos"]
	gs_claim.expedition.resolve_battle(
		gs_claim.expedition.node_by_id("den_fang"), true, [claim_fang], 0)
	check("claim fang takes the post before any claim",
		gs_claim.assign_to_work("claim_fang"))
	var claim_node: Dictionary = gs_claim.expedition.node_by_id("farmstead")
	gs_claim.expedition.warband_pos = claim_node["pos"]
	var claim_result: Dictionary = gs_claim.resolve_battle(
		claim_node, true, [], 0)
	check("new claim is guarded the same day",
		bool(claim_result.get("claimed", false))
		and bool(claim_node["guarded"])
		and String(claim_node.get("guard_name", "")) != "")
	check("new claim preview names its guard",
		gs_claim.expedition.node_preview(claim_node["pos"]).contains("Guarded by"))
	var claim_sawmill: Dictionary = gs_claim.expedition.node_by_id("sawmill")
	gs_claim.expedition.warband_pos = claim_sawmill["pos"]
	gs_claim.resolve_battle(claim_sawmill, true, [], 0)
	check("rank one watch still leaves the second claim open",
		bool(claim_sawmill["claimed"])
		and not bool(claim_sawmill["guarded"]))
	gs_claim.free()

	# The watch follows tonight's feeding by morning: guard
	# coverage refreshed before feed_day and never after, so a
	# guard fed tonight still covered half rank on the map all
	# next day, and a guard who went hungry still read guarded
	# over both claims until the next night's raid roll.
	var gs_watch = GameState.new()
	# Seed 7: the unguarded sawmill survives the hungry
	# night unraided, so coverage is the only variable.
	gs_watch.new_game(7)
	for nid in ["farmstead", "sawmill"]:
		gs_watch.expedition.node_by_id(nid)["claimed"] = true
	var watch_rng = RandomNumberGenerator.new()
	watch_rng.seed = 11
	var watch_fang: Dictionary = Creatures.wild(
		"fang", Vector2i(6, 2), watch_rng, "watch_fang")
	gs_watch.expedition.warband_pos = gs_watch.expedition.node_by_id("den_fang")["pos"]
	gs_watch.expedition.resolve_battle(
		gs_watch.expedition.node_by_id("den_fang"), true, [watch_fang], 0)
	# Capture duplicates into the roster; the post is the
	# roster entry, not the wild dictionary handed over.
	watch_fang = gs_watch.roster()[1]
	watch_fang["tier"] = 2
	watch_fang["hungry"] = true
	gs_watch.assign_to_work("watch_fang")
	check("hungry watch covers one claim before sleep",
		bool(gs_watch.expedition.node_by_id("farmstead")["guarded"])
		and not bool(gs_watch.expedition.node_by_id("sawmill")["guarded"]))
	for meal in ["bread", "ember_pepper_skewer", "omelet",
			"turnip_stew", "roast_meat", "elixir"]:
		gs_watch.inventory[meal] = 5
	gs_watch.end_day()
	check("fed watch widens by morning, no repost",
		not bool(watch_fang.get("hungry", true))
		and bool(gs_watch.expedition.node_by_id("farmstead")["guarded"])
		and bool(gs_watch.expedition.node_by_id("sawmill")["guarded"]))
	for meal in ["bread", "ember_pepper_skewer", "omelet",
			"turnip_stew", "roast_meat", "elixir"]:
		gs_watch.inventory[meal] = 0
	gs_watch.end_day()
	check("hungry watch narrows by morning, no repost",
		bool(watch_fang.get("hungry", false))
		and bool(gs_watch.expedition.node_by_id("farmstead")["guarded"])
		and not bool(gs_watch.expedition.node_by_id("sawmill")["guarded"]))
	gs_watch.free()

	# Night order: the farm runs the day that just ended
	# before anyone wakes for tomorrow, so a knocked out
	# worker does no work that night and wakes ready for
	# the next day. Waking first let it hunt retroactively.
	var gs_ko_night = GameState.new()
	gs_ko_night.new_game(1)
	var ko_rng = RandomNumberGenerator.new()
	ko_rng.seed = 11
	gs_ko_night.roster().append(Creatures.wild(
		"fang", Vector2i(6, 2), ko_rng, "ko_fang"))
	gs_ko_night.expedition.node_by_id("farmstead")["claimed"] = true
	check("ko night fang takes the post",
		gs_ko_night.assign_to_work("ko_fang"))
	gs_ko_night.inventory["bread"] = 10
	gs_ko_night.inventory["raw_meat"] = 0
	gs_ko_night.roster()[1]["ko_days"] = 1
	var ko_night: Dictionary = gs_ko_night.end_day()
	check("knocked out worker does no work the night it wakes",
		int(gs_ko_night.inventory.get("raw_meat", 0)) == 0
		and int(gs_ko_night.roster()[1]["ko_days"]) == 0
		and ko_night["expedition"]["woke"].has("ko_fang"))
	check("night report wakes a worker to its post",
		String(ko_night["report"]).contains(
			"woke up and returns to work"))
	check("woken guard covers again by morning",
		bool(gs_ko_night.expedition.node_by_id(
			"farmstead")["guarded"]))
	gs_ko_night.end_day()
	check("woken worker hunts the next day",
		int(gs_ko_night.inventory.get("raw_meat", 0)) == 1)
	gs_ko_night.free()

	# A catch after Continue must never reuse an owned id.
	var id_path := "user://test_ids.json"
	var first = GameState.new()
	first.new_game()
	var first_id := _catch(first)
	first.save_game(id_path)
	var again = GameState.new()
	again.load_game(id_path)
	check("catch after reload gets a fresh id", _catch(again) != first_id)

	# Old saves: no serial stored, duplicate already on the roster.
	var old = GameState.new()
	old.new_game()
	_catch(old)
	old.roster().append(old.roster()[1].duplicate(true))
	old.save_game(id_path)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(id_path))
	raw["expedition"].erase("capture_serial")
	FileAccess.open(id_path, FileAccess.WRITE).store_string(JSON.stringify(raw))
	var fixed = GameState.new()
	fixed.load_game(id_path)
	check("old duplicate ids are repaired on load",
		fixed.roster()[1]["id"] != fixed.roster()[2]["id"])
	var ids: Array = fixed.roster().map(func(c): return c["id"])
	check("old save catches stay fresh", not ids.has(_catch(fixed)))
	DirAccess.remove_absolute(id_path)
	for state in [first, again, old, fixed]:
		state.free()

	# Random stays random: dice continue across Continue,
	# never replay from the seed, so reload cannot scum.
	var dice_path := "user://test_dice.json"
	var rolled = GameState.new()
	rolled.new_game()
	for i in 7:
		rolled.expedition._rng.randf()
		rolled.homestead._rng.randf()
	rolled.save_game(dice_path)
	var want_exp: float = rolled.expedition._rng.randf()
	var want_farm: float = rolled.homestead._rng.randf()
	var continued = GameState.new()
	continued.load_game(dice_path)
	check("expedition dice continue after reload",
		continued.expedition._rng.randf() == want_exp)
	check("farm dice continue after reload",
		continued.homestead._rng.randf() == want_farm)
	DirAccess.remove_absolute(dice_path)
	rolled.free()
	continued.free()

	# A cache pays once, ever (TODO 8): the taken set is
	# empire state, so Continue must not refill a cache
	# the road already paid. Old saves without the field
	# still load playable.
	var cache_path := "user://test_cache_save.json"
	var gatherer = GameState.new()
	gatherer.new_game(42)
	var gathered: Dictionary = gatherer.expedition.move_to(
		Vector2i(28, 100))
	check("road cache gathers before save, control",
		bool(gathered.get("ok", false))
		and int(gatherer.inventory.get("wood", 0)) == 2
		and gatherer.expedition.caches_taken.has("18,100"))
	gatherer.save_game(cache_path)
	var returned = GameState.new()
	returned.load_game(cache_path)
	returned.expedition.move_left = 30
	var rewalked: Dictionary = returned.expedition.move_to(
		Vector2i(8, 100))
	check("taken cache stays taken after reload",
		bool(rewalked.get("ok", false))
		and rewalked.get("found_all", [1]).is_empty()
		and int(returned.inventory.get("wood", 0)) == 2)
	var cache_raw: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(cache_path))
	cache_raw["expedition"].erase("caches_taken")
	FileAccess.open(cache_path, FileAccess.WRITE).store_string(
		JSON.stringify(cache_raw))
	var legacy = GameState.new()
	check("old save without cache field still loads",
		legacy.load_game(cache_path)
		and legacy.expedition.caches_taken.is_empty())
	DirAccess.remove_absolute(cache_path)
	gatherer.free()
	returned.free()
	legacy.free()

	# Claimed node words (TODO 6): the night report must not
	# tell a player to claim nodes they already own raided,
	# yields read in display names, and the march preview
	# names the nightly raid and one-node-per-rank watch.
	var gs_nodes = GameState.new()
	gs_nodes.new_game(42)
	var empty_night: String = gs_nodes.night_report(
		{"day": 2, "yields": {}, "raided": [],
			"respawned": [], "woke": []}, {})
	check("no claims night report teaches claiming",
		empty_night.contains(
			"Claim a farmstead, sawmill, or mine"))
	gs_nodes.expedition.node_by_id("farmstead")["claimed"] = true
	gs_nodes.expedition.node_by_id("farmstead")["raided"] = true
	var raided_night: String = gs_nodes.night_report(
		{"day": 3, "yields": {}, "raided": ["farmstead"],
			"respawned": [], "woke": []}, {})
	check("raided night report never says claim it",
		raided_night.contains(
			"Raided nodes pay again once you win them back")
		and not raided_night.contains("Claim the farmstead"))
	check("raid line names the lost pay and the guard fix",
		raided_night.contains("paid nothing tonight")
		and raided_night.contains("Guard and Hunt"))
	var paid_night: String = gs_nodes.night_report(
		{"day": 4, "yields": {"wheat_seed": 2, "wood": 3},
			"raided": [], "respawned": [], "woke": []}, {})
	check("node yields read in display names",
		paid_night.contains("2 Wheat Seed")
		and paid_night.contains("3 Wood")
		and not paid_night.contains("wheat seed"))
	var raided_preview: String = gs_nodes.expedition.node_preview(
		Vector2i(30, 100))
	check("raided preview warns the raid can return",
		raided_preview.contains("or a raid can stop it again"))
	gs_nodes.expedition.node_by_id("farmstead")["raided"] = false
	var open_preview: String = gs_nodes.expedition.node_preview(
		Vector2i(30, 100))
	check("unguarded preview names nightly raid and rank cover",
		open_preview.contains("each night")
		and open_preview.contains(
			"one guard rank covers one claimed node"))
	# The chip is where those words reach the player: daily
	# pay and guard state in the factual state line, short
	# enough for the strip Micheal pinned.
	var chip_node: Dictionary = gs_nodes.expedition \
		.node_by_id("farmstead")
	var open_chip: Dictionary = MarchChip.spec({
		"node": chip_node, "explored": true, "cost": 5,
		"move_left": 30, "preview": open_preview})
	check("chip state names unguarded daily pay",
		String(open_chip["state"]).contains("Unguarded")
		and String(open_chip["state"]).contains(
			"2 Fiber + 2 Wheat Seed/day"))
	chip_node["guarded"] = true
	var safe_chip: Dictionary = MarchChip.spec({
		"node": chip_node, "explored": true, "cost": 5,
		"move_left": 30, "preview": ""})
	check("chip state names guarded daily pay",
		String(safe_chip["state"]).begins_with("Guarded")
		and String(safe_chip["state"]).contains("/day"))
	chip_node["guarded"] = false
	chip_node["raided"] = true
	var raided_chip: Dictionary = MarchChip.spec({
		"node": chip_node, "explored": true, "cost": 5,
		"move_left": 30, "preview": raided_preview})
	check("chip state names raided pays nothing",
		String(raided_chip["state"]) == "Raided · pays nothing")
	chip_node["raided"] = false
	chip_node["claimed"] = false
	var wild_chip: Dictionary = MarchChip.spec({
		"node": chip_node, "explored": true, "cost": 5,
		"move_left": 30, "preview": ""})
	check("chip state names unclaimed daily pay",
		String(wild_chip["state"]).begins_with("Wild held")
		and String(wild_chip["state"]).contains("/day"))
	gs_nodes.free()

	# Squad cap grows with strongholds (TODO 7): cap is
	# one truth for battle, XP and the marching file.
	var gs_cap = GameState.new()
	gs_cap.new_game(7)
	for i in range(5):
		var extra: Dictionary = Creatures.starter(
			"briar", Vector2i.ZERO, "cap_%d" % i)
		extra["assignment"] = "squad"
		gs_cap.expedition.roster.append(extra)
	check("cap starts at four marching",
		gs_cap.expedition.squad_cap() == 4
		and gs_cap.expedition.has_method("marching_squad")
		and gs_cap.expedition.marching_squad().size() == 4)
	# Benched past the cap reads benched, never marching:
	# the card word and the summary pay the same
	# marching_squad truth battle, XP and the warband do.
	check("summary splits marching and benched",
		gs_cap.roster_summary()
			== "Roster: 4 marching, 2 benched.")
	check("benched card word names the full squad",
		gs_cap.has_method("state_word_for")
		and gs_cap.state_word_for(gs_cap.roster()[5])
			== "benched, squad full"
		and gs_cap.state_word_for(gs_cap.roster()[0])
			== "marching")
	gs_cap.roster()[5]["hungry"] = true
	check("hungry benched is not slower in a fight it misses",
		gs_cap.has_method("state_word_for")
		and gs_cap.state_word_for(gs_cap.roster()[5])
			== "benched, squad full, hungry")
	gs_cap.roster()[5]["hungry"] = false
	# Night report hungry line pays the same post truth
	# as the card word: marching slower, worker half
	# work, benched plain (no fight missed slower).
	gs_cap.roster()[4]["assignment"] = "working"
	var hungry_report := gs_cap.night_report({}, {"hungry": [
		gs_cap.roster()[0]["id"], gs_cap.roster()[4]["id"],
		gs_cap.roster()[5]["id"]]})
	check("hungry report names each post's cost",
		hungry_report.contains("went hungry. Slower until fed.")
		and hungry_report.contains(
			"went hungry. Half work until fed.")
		and hungry_report.count("Slower until fed.") == 1
		and hungry_report.count("went hungry.") == 3)
	gs_cap.roster()[4]["assignment"] = "squad"
	# Woke line pays the same cap truth: benched wakes
	# benched, never "can march again" past the cap.
	var woke_report := gs_cap.night_report(
		{"woke": [gs_cap.roster()[0]["id"],
			gs_cap.roster()[5]["id"]]}, {})
	check("woke report names benched, marching control marches",
		woke_report.contains("woke up, benched, squad full.")
		and woke_report.count("can march again") == 1)
	var cap_den: Dictionary = gs_cap.expedition.node_by_id(
		"den_briar")
	var cap_fielded := 0
	for unit in gs_cap.expedition.battle_roster(cap_den):
		if (not unit.get("wild", false)
				and not unit.get("player_avatar", false)):
			cap_fielded += 1
	check("battle fields the capped squad only",
		cap_fielded == 4)
	var benched_xp := int(gs_cap.expedition.roster[5].get(
		"xp", 0))
	gs_cap.expedition.warband_pos = cap_den["pos"]
	gs_cap.expedition.resolve_battle(cap_den, true, [], 0)
	check("benched past cap earns no fight XP",
		int(gs_cap.expedition.roster[0].get("xp", 0)) > 0
		and int(gs_cap.expedition.roster[5].get("xp", 0))
			== benched_xp)
	# XP pays who fought (TODO 8): the battle marks its
	# knocked out before resolve, so a marching read at
	# resolve dropped the KO'd fighter and pulled the
	# first benched creature into the cap slice, paying
	# the bench for a fight it missed. The caller names
	# the fighters; the KO'd one earns, the bench does not.
	var gs_ko = GameState.new()
	gs_ko.new_game(7)
	for i in range(5):
		var ko_extra: Dictionary = Creatures.starter(
			"briar", Vector2i.ZERO, "koxp_%d" % i)
		ko_extra["assignment"] = "squad"
		gs_ko.expedition.roster.append(ko_extra)
	var ko_den: Dictionary = gs_ko.expedition.node_by_id("den_briar")
	var ko_fielded: Array = []
	for unit in gs_ko.expedition.battle_roster(ko_den):
		if not unit.get("wild", false) \
				and not unit.get("player_avatar", false):
			ko_fielded.append(String(unit["id"]))
	gs_ko.roster()[0]["ko_days"] = 1
	gs_ko.expedition.warband_pos = ko_den["pos"]
	gs_ko.resolve_battle(ko_den, true, [], 0, ko_fielded)
	check("knocked out fighter earns, bench does not",
		ko_fielded.size() == 4
		and int(gs_ko.roster()[0].get("xp", 0)) > 0
		and int(gs_ko.roster()[1].get("xp", 0)) > 0
		and int(gs_ko.roster()[4].get("xp", 0)) == 0
		and int(gs_ko.roster()[5].get("xp", 0)) == 0)
	gs_ko.free()
	var strong_a: Dictionary = gs_cap.expedition.node_by_id(
		"stronghold_swarm")
	gs_cap.expedition.warband_pos = strong_a["pos"]
	var strong_result: Dictionary = gs_cap.expedition.resolve_battle(strong_a, true, [], 0)
	check("grown cap marches the fifth, sixth still benched",
		gs_cap.has_method("state_word_for")
		and gs_cap.state_word_for(gs_cap.roster()[4])
			== "marching"
		and gs_cap.state_word_for(gs_cap.roster()[5])
			== "benched, squad full"
		and gs_cap.roster_summary()
			== "Roster: 5 marching, 1 benched.")
	check("first stronghold grows squad to five",
		gs_cap.expedition.squad_cap() == 5
		and int(strong_result["rewards"].get(
			"squad_cap", 0)) == 5
		and gs_cap.expedition.marching_squad().size() == 5)
	var strong_b: Dictionary = gs_cap.expedition.node_by_id(
		"stronghold_wall")
	gs_cap.expedition.warband_pos = strong_b["pos"]
	gs_cap.expedition.resolve_battle(strong_b, true, [], 0)
	check("second stronghold grows squad to six",
		gs_cap.expedition.squad_cap() == 6
		and gs_cap.expedition.marching_squad().size() == 6)
	gs_cap.free()

	# A capture joins as itself (TODO 8): the real flow hands
	# resolve a battle unit, not the wild record, and the unit
	# shape used to strip species and rolled stats while
	# keeping the netted HP, so the new worker marched every
	# later fight at the HP it was netted at, on flat base
	# stats, species blank on its card. Identity crosses the
	# net; battle state does not.
	var gs_net = GameState.new()
	gs_net.new_game(11)
	var net_rng = RandomNumberGenerator.new()
	net_rng.seed = 3
	var prey: Dictionary = Creatures.wild("fang", Vector2i(20, 10),
		net_rng, "net_fang")
	# Restated 2026-12-28: the old fixture stats
	# (91/31/7/13/44) were numbers no wild Fang rolls,
	# and core now bands a capture to its species roll.
	# These sit at the band edge, still distinct from
	# base, so identity crossing the net still proves.
	prey["stats"] = {"hp": 63, "power": 32, "guard": 7,
		"speed": 11, "poise": 40}
	prey["trait"] = "quickblood"
	var net_battle = Battle.new()
	var prey_unit: Dictionary = net_battle.add_unit(prey)
	prey_unit["hp"] = 9
	prey_unit["captured"] = true
	prey_unit["statuses"] = {"poison": 2}
	var net_den: Dictionary = gs_net.expedition.node_by_id("den_fang")
	gs_net.expedition.warband_pos = net_den["pos"]
	gs_net.expedition.resolve_battle(net_den, false, [prey_unit], 0)
	var joined: Dictionary = gs_net.roster()[1]
	check("capture keeps its species and rolled stats",
		String(joined.get("species", "")) == String(prey["species"])
		and joined.get("stats", {}) == prey["stats"])
	check("capture leaves battle state in the battle",
		not joined.has("hp") and not joined.has("statuses")
		and not bool(joined.get("captured", false))
		and String(joined.get("assignment", "")) == "squad"
		and int(joined.get("bond", -1)) == 0)
	var next_battle = Battle.new()
	var joined_unit: Dictionary = next_battle.add_unit(joined)
	check("capture marches next fight whole, trait paid once",
		int(joined_unit["hp"]) == 63
		and int(joined_unit["max_hp"]) == 63
		and int(joined_unit["speed"]) == 12)
	# An old save holding the battle shape heals on load,
	# earned bond and post kept. Bond 2 earns its two
	# nights first (day 3), or the nights bound stands
	# it at zero.
	gs_net.expedition.day = 3
	gs_net.homestead.clock.day = 3
	joined["bond"] = 2
	joined["assignment"] = "working"
	joined["assigned_job"] = "guard_hunt"
	joined.erase("stats")
	joined.erase("species")
	joined["hp"] = 9
	joined["max_hp"] = 63
	joined["power"] = 32
	joined["guard"] = 7
	joined["speed"] = 12
	joined["poise_max"] = 40.0
	joined["captured"] = true
	joined["statuses"] = {"poison": 1}
	var net_path := "user://fb_net_heal_test.json"
	gs_net.save_game(net_path)
	var gs_healed = GameState.new()
	var healed_ok: bool = gs_healed.load_game(net_path)
	var healed: Dictionary = gs_healed.roster()[1] if healed_ok else {}
	check("old battle-shaped save heals, bond and post kept",
		healed_ok
		and healed.get("stats", {}) == prey["stats"]
		and String(healed.get("species", "")) == String(prey["name"])
		and not healed.has("hp") and not healed.has("captured")
		and int(healed.get("bond", -1)) == 2
		and String(healed.get("assignment", "")) == "working")
	DirAccess.remove_absolute(net_path)
	gs_healed.free()
	gs_net.free()

	# A knocked out worker keeps its post, it does not take
	# a fresh one: the card toggle reads Knocked out, and
	# the gate lives in core, so a repost below the button
	# refuses too. Same-post rejoin stays open (save
	# restore rejoins a KO worker to the post it holds),
	# and an awake repost still works.
	var gs_kopost = GameState.new()
	gs_kopost.new_game(13)
	var kopost: Dictionary = Creatures.starter(
		"briar", Vector2i.ZERO, "kopost_hybrid")
	kopost["second"] = "mire"
	kopost["tier"] = 2
	gs_kopost.expedition.roster.append(kopost)
	check("awake hybrid takes its dominant post",
		gs_kopost.assign_to_work("kopost_hybrid", "farm")
		and String(kopost["assigned_job"]) == "farm")
	kopost["ko_days"] = 1
	check("knocked out worker cannot take a fresh post",
		not gs_kopost.assign_to_work("kopost_hybrid", "water_brew")
		and String(kopost["assigned_job"]) == "farm"
		and String(kopost["assignment"]) == "working")
	gs_kopost.homestead.workers = []
	check("knocked out worker rejoins the post it holds",
		gs_kopost.assign_to_work("kopost_hybrid", "farm")
		and gs_kopost.homestead.workers.size() == 1)
	kopost["ko_days"] = 0
	check("awake worker still reposts to its second job",
		gs_kopost.assign_to_work("kopost_hybrid", "water_brew")
		and String(kopost["assigned_job"]) == "water_brew")
	gs_kopost.free()

	# A new empire inherits no session handoff from the old
	# one: claim a node, leave through Settings to Title
	# instead of Return to Map, start New Game, and the map
	# must not seal a takeover the new empire never won,
	# nor carry the old fight as pending.
	var gs_fresh = GameState.new()
	gs_fresh.new_game(17)
	gs_fresh.pending_battle = {"node_id": "farmstead",
		"units": [], "levels": {}}
	gs_fresh.set_meta("takeover_presentation", {
		"node_id": "farmstead",
		"rewards": {"fiber": 2}, "captured": []})
	gs_fresh.new_game(17)
	check("new game clears the old takeover seal",
		not gs_fresh.has_meta("takeover_presentation"))
	check("new game clears the old pending battle",
		gs_fresh.pending_battle.is_empty())
	gs_fresh.free()

	# Fusion locks when you own only two creatures, so the
	# bond-and-fuse objective must not send a two-creature
	# empire to the Lab to be refused: it names the third
	# capture that unlocks fusion and rings a live den.
	# A third creature restores the fuse objective.
	var gs_pair = GameState.new()
	gs_pair.new_game(19)
	gs_pair.expedition.roster.append(Creatures.starter(
		"briar", Vector2i.ZERO, "pair_briar"))
	for node_id in ["farmstead", "sawmill", "mine"]:
		gs_pair.expedition.node_by_id(node_id)["claimed"] = true
	check("two creatures are told to capture a third",
		gs_pair.objective().contains("Capture a third"))
	for creature in gs_pair.roster():
		creature["bond"] = 3
	check("full bond pair still needs the third capture",
		gs_pair.objective().contains("Capture a third")
		and gs_pair.objective_target() == "den_briar")
	gs_pair.expedition.roster.append(Creatures.starter(
		"mire", Vector2i.ZERO, "pair_mire"))
	# Fusion eats a favorite meal, and the pantry holds
	# none: sending the pair to the Lab is a refusal, not
	# a plan. The objective names the meal to cook first;
	# a meal in the pantry restores the fuse objective.
	check("full bond without a meal cooks first",
		gs_pair.objective().contains("Cook")
		and gs_pair.objective().contains("Turnip Stew")
		and not gs_pair.objective().contains("Fuse them")
		and gs_pair.objective_target() == "")
	gs_pair.inventory["turnip_stew"] = 1
	check("third creature restores the fuse objective",
		gs_pair.objective().contains("Fuse them")
		and gs_pair.objective_target() == "")
	# A knocked out full-bond parent is not a bond
	# problem: bond is already full, the Lab refuses
	# the KO parent, and the step that unlocks fusion
	# is waking tomorrow. The objective must say so,
	# not send the player growing bond already grown.
	gs_pair.roster()[1]["ko_days"] = 1
	check("knocked out full-bond parent waits to wake",
		gs_pair.objective().contains("wakes tomorrow")
		and not gs_pair.objective().contains("grow bond")
		and gs_pair.objective_target() == "")
	gs_pair.roster()[1]["ko_days"] = 0
	check("woken full-bond parent restores fuse objective",
		gs_pair.objective().contains("Fuse them"))
	gs_pair.free()

	# A Forbidden pair (kiln+fang) eats a Heirloom Core
	# on top of the meal, and the first Core drops from
	# the first stronghold boss. Telling that pair to
	# fuse before any stronghold is a Lab refusal, and
	# the stage gates the stronghold behind the fuse:
	# a loop with no step named. The objective names
	# the Core and rings a stronghold; a Core in the
	# pantry, or another payable full-bond pair,
	# restores the fuse objective.
	var gs_forbid = GameState.new()
	gs_forbid.new_game(23)
	gs_forbid.expedition.roster.append(Creatures.starter(
		"fang", Vector2i.ZERO, "forbid_fang"))
	gs_forbid.expedition.roster.append(Creatures.starter(
		"mire", Vector2i.ZERO, "forbid_mire"))
	for node_id in ["farmstead", "sawmill", "mine"]:
		gs_forbid.expedition.node_by_id(node_id)["claimed"] = true
	gs_forbid.roster()[0]["bond"] = 3
	gs_forbid.roster()[1]["bond"] = 3
	gs_forbid.inventory["ember_pepper_skewer"] = 1
	gs_forbid.inventory["heirloom_core"] = 0
	check("forbidden pair is told the Core step",
		gs_forbid.objective().contains("Heirloom Core")
		and gs_forbid.objective().contains("stronghold")
		and not gs_forbid.objective().contains("Fuse them"))
	check("forbidden pair rings a stronghold",
		String(gs_forbid.expedition.node_by_id(
			gs_forbid.objective_target()).get("kind", ""))
			== "stronghold")
	gs_forbid.inventory["heirloom_core"] = 1
	check("a Core in the pantry restores fuse objective",
		gs_forbid.objective().contains("Fuse them")
		and gs_forbid.objective_target() == "")
	gs_forbid.inventory["heirloom_core"] = 0
	gs_forbid.roster()[2]["bond"] = 3
	check("a payable pair restores fuse objective",
		gs_forbid.objective().contains("Fuse them")
		and gs_forbid.objective_target() == "")
	gs_forbid.free()

	# A raided node is already owned: the netless route and
	# the empty-den step bypass the reclaim stage, so both
	# must say win back, never claim a node the player owns.
	# Unclaiming it restores the claim words as control.
	var gs_raid = GameState.new()
	gs_raid.new_game(43)
	gs_raid.inventory["net"] = 0
	gs_raid.inventory["fiber"] = 0
	gs_raid.inventory["wood"] = 0
	gs_raid.expedition.node_by_id("farmstead")["claimed"] = true
	gs_raid.expedition.node_by_id("farmstead")["raided"] = true
	check("netless route wins back a raided farmstead",
		gs_raid.objective().contains("Win back the Old Farmstead")
		and not gs_raid.objective().contains("Claim the")
		and gs_raid.objective_target() == "farmstead")
	gs_raid.inventory["net"] = 1
	for den_id in ["den_briar", "den_mire", "den_fang",
			"den_kiln", "den_shell", "den_gale", "den_fang_east"]:
		gs_raid.expedition.node_by_id(den_id)["respawn_days"] = 1
	check("empty dens win back a raided farmstead",
		gs_raid.objective().contains("Win back the Old Farmstead")
		and not gs_raid.objective().contains("Claim the")
		and gs_raid.objective_target() == "farmstead")
	gs_raid.expedition.node_by_id("farmstead")["claimed"] = false
	gs_raid.expedition.node_by_id("farmstead")["raided"] = false
	check("unclaimed farmstead still reads claim",
		gs_raid.objective().contains("Claim the Old Farmstead"))
	gs_raid.free()

	# Pause saves a live empire; the fresh state behind the
	# title screen never invents a save.
	DirAccess.remove_absolute(GameState.SAVE_PATH)
	var idle = GameState.new()
	idle.new_game()
	idle.empire_live = false
	idle._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check("pause at title invents no save",
		not FileAccess.file_exists(GameState.SAVE_PATH))
	idle.empire_live = true
	idle._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check("pause saves a live empire",
		FileAccess.file_exists(GameState.SAVE_PATH))
	var paused = GameState.new()
	check("pause-saved empire loads back live",
		paused.load_game() and paused.empire_live)
	DirAccess.remove_absolute(GameState.SAVE_PATH)
	idle.free()
	paused.free()

	# One day across the empire on load too: a record
	# naming farm day ahead of map day (or the reverse)
	# kept both, so the farm and the map disagreed
	# forever. The later day is the empire's day; an
	# honest record naming one day stands, control.
	var day_file := FileAccess.open(
		"user://test_oneday_save.json", FileAccess.WRITE)
	day_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3},
		"homestead": {"day": 7}}))
	day_file.close()
	var gs_oneday = GameState.new()
	var oneday_ok: bool = gs_oneday.load_game(
		"user://test_oneday_save.json")
	check("load keeps one day across the empire",
		oneday_ok and gs_oneday.expedition.day == 7
		and gs_oneday.homestead.clock.day == 7)
	gs_oneday.free()
	DirAccess.remove_absolute("user://test_oneday_save.json")

	# Battle state does not ride the roster (2026-12-29
	# watchdog): battle shape healed only when hp,
	# captured, statuses, or max_hp named it, so a plain
	# roster record carrying ct, warlord, player_avatar,
	# keep, dead, and shield loaded as named. The next
	# fight read ct raw (a dict crashes float(), a pile
	# starts ready), fielded a roster creature as a
	# warlord wearing your net hand, and team/wild said
	# foe. Battle keys leave every roster record at
	# load; team and wild restate as yours. An honest
	# record stands as control.
	var ride_file := FileAccess.open(
		"user://test_battleride_save.json", FileAccess.WRITE)
	ride_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "rider", "name": "Rider",
				"dominant": "kiln", "team": "wild",
				"wild": true, "ct": {"x": 1},
				"warlord": true, "player_avatar": true,
				"keep": true, "dead": true, "ko": true,
				"shield": 999, "facing": "north",
				"pos": {"__v2i": [20, 10]}},
			{"id": "honest", "name": "Honest",
				"dominant": "briar", "team": "player",
				"wild": false}]},
		"homestead": {}}))
	ride_file.close()
	var gs_ride = GameState.new()
	var ride_ok: bool = gs_ride.load_game(
		"user://test_battleride_save.json")
	var rider: Dictionary = gs_ride.roster()[0] \
		if ride_ok and gs_ride.roster().size() == 2 else {}
	var honest_rider: Dictionary = gs_ride.roster()[1] \
		if ride_ok and gs_ride.roster().size() == 2 else {}
	check("battle state does not ride the roster",
		ride_ok and gs_ride.roster().size() == 2
		and not rider.has("ct")
		and not rider.has("warlord")
		and not rider.has("player_avatar")
		and not rider.has("keep")
		and not rider.has("dead")
		and not rider.has("ko")
		and not rider.has("shield")
		and not rider.has("facing")
		and not rider.has("pos")
		and String(rider.get("team", "")) == "player"
		and rider.get("wild") == false
		and String(honest_rider.get("team", "")) == "player"
		and honest_rider.get("wild") == false)
	gs_ride.free()
	DirAccess.remove_absolute(
		"user://test_battleride_save.json")

	# Every battle-minted key leaves the roster
	# (2026-12-29 watchdog): BATTLE_KEYS named the
	# battle fields a fight mints, but moved_by_hand
	# and walk_steps were missing from the list, so a
	# captured creature that had marched joined the
	# roster carrying its walk count, and a plain
	# roster record naming both loaded as named and
	# saved them back forever. The list is the one
	# seam both heals read; complete it. An honest
	# record stands as control.
	var march_file := FileAccess.open(
		"user://test_marchkeys_save.json", FileAccess.WRITE)
	march_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "marcher", "name": "Marcher",
				"dominant": "kiln",
				"moved_by_hand": true, "walk_steps": 7},
			{"id": "honest", "name": "Honest",
				"dominant": "briar"}]},
		"homestead": {}}))
	march_file.close()
	var gs_march = GameState.new()
	var march_ok: bool = gs_march.load_game(
		"user://test_marchkeys_save.json")
	var marcher: Dictionary = gs_march.roster()[0] \
		if march_ok and gs_march.roster().size() == 2 else {}
	var honest_marcher: Dictionary = gs_march.roster()[1] \
		if march_ok and gs_march.roster().size() == 2 else {}
	check("every battle-minted key leaves the roster",
		march_ok and gs_march.roster().size() == 2
		and not marcher.has("moved_by_hand")
		and not marcher.has("walk_steps")
		and String(honest_marcher.get("id", "")) == "honest"
		and String(honest_marcher.get("team", "")) == "player")
	gs_march.free()
	DirAccess.remove_absolute(
		"user://test_marchkeys_save.json")

	# Workers are earned at load too (2026-12-29
	# watchdog): assign_to_work refuses before first
	# capture (FB-21), but load rejoined posts straight
	# off the record, so a lone starter saved as
	# working (mangled save) posted itself to the
	# kitchen with no capture ever earned and the farm
	# ran itself day one. The rejoin pays the same
	# gate; locked lands in the squad. An earned
	# two-creature roster keeps its worker as control.
	var post_file := FileAccess.open(
		"user://test_earnedpost_save.json", FileAccess.WRITE)
	post_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "p_kiln", "name": "Ember Pup",
				"dominant": "kiln",
				"assignment": "working",
				"assigned_job": "cook"}]},
		"homestead": {}}))
	post_file.close()
	var gs_post = GameState.new()
	var post_ok: bool = gs_post.load_game(
		"user://test_earnedpost_save.json")
	post_file = FileAccess.open(
		"user://test_earnedpost_save.json", FileAccess.WRITE)
	post_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "p_kiln", "name": "Ember Pup",
				"dominant": "kiln",
				"assignment": "working",
				"assigned_job": "cook"},
			{"id": "honest", "name": "Honest",
				"dominant": "briar"}]},
		"homestead": {}}))
	post_file.close()
	var gs_earned_post = GameState.new()
	var earned_post_ok: bool = gs_earned_post.load_game(
		"user://test_earnedpost_save.json")
	check("workers are earned at load too",
		post_ok and not gs_post.workers_unlocked()
		and gs_post.homestead.workers.is_empty()
		and String(gs_post.roster()[0].get(
			"assignment", "")) == "squad"
		and earned_post_ok
		and gs_earned_post.workers_unlocked()
		and gs_earned_post.homestead.workers.size() == 1
		and String(gs_earned_post.roster()[0].get(
			"assignment", "")) == "working")
	gs_post.free()
	gs_earned_post.free()
	DirAccess.remove_absolute(
		"user://test_earnedpost_save.json")

	# Ascension wins are earned at load too
	# (2026-12-29 watchdog): workers rejoined only
	# past their gate, but ascension_wins loaded as
	# named, so a record naming five wins (mangled
	# save) with no stronghold claimed stood past
	# the Spire gate both strongholds pay: the
	# objective skipped the first Spire win and the
	# sealed Spire's squad parity flipped on wins
	# nobody fought. Wins stand only where the
	# Spire stands open; an earned record with both
	# strongholds claimed keeps its wins as control.
	var asc_file := FileAccess.open(
		"user://test_ascension_save.json", FileAccess.WRITE)
	asc_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"ascension_wins": 5},
		"homestead": {}}))
	asc_file.close()
	var gs_asc = GameState.new()
	var asc_ok: bool = gs_asc.load_game(
		"user://test_ascension_save.json")
	asc_file = FileAccess.open(
		"user://test_ascension_save.json", FileAccess.WRITE)
	asc_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 12,
			"ascension_wins": 2, "nodes": [
			{"id": "stronghold_swarm", "claimed": true},
			{"id": "stronghold_wall", "claimed": true}]},
		"homestead": {"day": 12}}))
	asc_file.close()
	var gs_earned_asc = GameState.new()
	var earned_asc_ok: bool = gs_earned_asc.load_game(
		"user://test_ascension_save.json")
	check("ascension wins are earned at load too",
		asc_ok and not gs_asc.expedition.spire_unlocked()
		and gs_asc.expedition.ascension_wins == 0
		and earned_asc_ok
		and gs_earned_asc.expedition.spire_unlocked()
		and gs_earned_asc.expedition.ascension_wins == 2)
	gs_asc.free()
	gs_earned_asc.free()
	DirAccess.remove_absolute(
		"user://test_ascension_save.json")

	# Cores and catalysts are earned at load too
	# (2026-12-29 watchdog): ascension wins stood
	# only past the Spire gate, but the pantry loaded
	# as named, so a record naming five Heirloom
	# Cores and five Pristine Catalysts (mangled
	# save) with no stronghold claimed paid for
	# Forbidden fusions and tier 3 grafts nobody
	# earned. The only sources are the first
	# stronghold (one Core) and each Spire win (one
	# of each), and spending only lowers the count,
	# so the pantry stands at most at what was ever
	# paid. One claimed hold keeps its one Core and
	# no Catalyst; an earned record at the bound
	# stands as control.
	var core_file := FileAccess.open(
		"user://test_corebound_save.json", FileAccess.WRITE)
	core_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"heirloom_core": 5,
			"pristine_catalyst": 5},
		"expedition": {"ascension_wins": 5},
		"homestead": {}}))
	core_file.close()
	var gs_core = GameState.new()
	var core_ok: bool = gs_core.load_game(
		"user://test_corebound_save.json")
	core_file = FileAccess.open(
		"user://test_corebound_save.json", FileAccess.WRITE)
	core_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"heirloom_core": 5,
			"pristine_catalyst": 5},
		"expedition": {"day": 6, "nodes": [
			{"id": "stronghold_swarm", "claimed": true}]},
		"homestead": {"day": 6}}))
	core_file.close()
	var gs_one_core = GameState.new()
	var one_core_ok: bool = gs_one_core.load_game(
		"user://test_corebound_save.json")
	core_file = FileAccess.open(
		"user://test_corebound_save.json", FileAccess.WRITE)
	core_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"heirloom_core": 3,
			"pristine_catalyst": 2},
		"expedition": {"day": 12,
			"ascension_wins": 2, "nodes": [
			{"id": "stronghold_swarm", "claimed": true},
			{"id": "stronghold_wall", "claimed": true}]},
		"homestead": {"day": 12}}))
	core_file.close()
	var gs_earned_core = GameState.new()
	var earned_core_ok: bool = gs_earned_core.load_game(
		"user://test_corebound_save.json")
	check("cores and catalysts are earned at load too",
		core_ok
		and int(gs_core.inventory["heirloom_core"]) == 0
		and int(gs_core.inventory["pristine_catalyst"]) == 0
		and one_core_ok
		and int(gs_one_core.inventory["heirloom_core"]) == 1
		and int(gs_one_core.inventory["pristine_catalyst"]) == 0
		and earned_core_ok
		and int(gs_earned_core.inventory["heirloom_core"]) == 3
		and int(gs_earned_core.inventory["pristine_catalyst"]) == 2)
	gs_core.free()
	gs_one_core.free()
	gs_earned_core.free()
	DirAccess.remove_absolute(
		"user://test_corebound_save.json")

	# Tier 4 is earned at load too (2026-12-29
	# watchdog): cores and catalysts stood at what
	# was ever paid, but a roster record naming
	# tier 4 (mangled save) with no Spire win stood
	# at the cap anyway. Tier 4 only lands from two
	# tier 3s paying a Pristine Catalyst, and a
	# Catalyst only lands from a Spire win, so with
	# no win the record stands at tier 3, the most
	# fusion alone pays. A tier 3 with no win and a
	# tier 4 past a win stand as controls.
	var apex_file := FileAccess.open(
		"user://test_apex_save.json", FileAccess.WRITE)
	apex_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 7, "roster": [
			{"id": "apex", "name": "Apex",
				"dominant": "kiln", "second": "briar",
				"tier": 4},
			{"id": "third", "name": "Third",
				"dominant": "kiln", "second": "briar",
				"tier": 3}]},
		"homestead": {}}))
	apex_file.close()
	var gs_apex = GameState.new()
	var apex_ok: bool = gs_apex.load_game(
		"user://test_apex_save.json")
	apex_file = FileAccess.open(
		"user://test_apex_save.json", FileAccess.WRITE)
	apex_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 10,
			"ascension_wins": 1, "nodes": [
			{"id": "stronghold_swarm", "claimed": true},
			{"id": "stronghold_wall", "claimed": true}],
			"roster": [
			{"id": "apex", "name": "Apex",
				"dominant": "kiln", "second": "briar",
				"tier": 4}]},
		"homestead": {}}))
	apex_file.close()
	var gs_earned_apex = GameState.new()
	var earned_apex_ok: bool = gs_earned_apex.load_game(
		"user://test_apex_save.json")
	check("tier 4 is earned at load too",
		apex_ok
		and int(gs_apex.roster()[0].get("tier", 0)) == 3
		and int(gs_apex.roster()[1].get("tier", 0)) == 3
		and earned_apex_ok
		and int(gs_earned_apex.roster()[0].get(
			"tier", 0)) == 4)
	gs_apex.free()
	gs_earned_apex.free()
	DirAccess.remove_absolute(
		"user://test_apex_save.json")
	# Forbidden is earned at load too (2026-12-29
	# watchdog): tier 4 stood only past a Spire win,
	# but a roster record naming a Forbidden pair
	# (mangled save) with no stronghold claimed wore
	# Blood Furnace anyway. First obtain costs an
	# Heirloom Core, and a Core only lands from the
	# first stronghold or a Spire win, so where no
	# Core was ever paid the forbidden second leaves
	# and the signature restates. A plain pair with
	# nothing claimed and a Forbidden pair past one
	# claimed hold stand as controls.
	var furnace_file := FileAccess.open(
		"user://test_furnace_save.json", FileAccess.WRITE)
	furnace_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "roster": [
			{"id": "furnace", "name": "Furnace",
				"dominant": "kiln", "second": "fang",
				"tier": 2},
			{"id": "plain", "name": "Plain",
				"dominant": "kiln", "second": "briar",
				"tier": 2}]},
		"homestead": {}}))
	furnace_file.close()
	var gs_furnace = GameState.new()
	var furnace_ok: bool = gs_furnace.load_game(
		"user://test_furnace_save.json")
	furnace_file = FileAccess.open(
		"user://test_furnace_save.json", FileAccess.WRITE)
	furnace_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 6, "nodes": [
			{"id": "stronghold_swarm", "claimed": true}],
			"roster": [
			{"id": "furnace", "name": "Furnace",
				"dominant": "kiln", "second": "fang",
				"tier": 2}]},
		"homestead": {}}))
	furnace_file.close()
	var gs_earned_furnace = GameState.new()
	var earned_furnace_ok: bool = gs_earned_furnace.load_game(
		"user://test_furnace_save.json")
	check("forbidden is earned at load too",
		furnace_ok
		and String(gs_furnace.roster()[0].get(
			"second", "?")) == ""
		and String(gs_furnace.roster()[0].get(
			"signature", "?")) == ""
		and String(gs_furnace.roster()[1].get(
			"second", "?")) == "briar"
		and earned_furnace_ok
		and String(gs_earned_furnace.roster()[0].get(
			"second", "?")) == "fang"
		and String(gs_earned_furnace.roster()[0].get(
			"signature", "?")) == "Blood Furnace")
	gs_furnace.free()
	gs_earned_furnace.free()
	DirAccess.remove_absolute(
		"user://test_furnace_save.json")

	# The ground under your feet stands explored
	# (2026-12-29 watchdog): explored loaded as named,
	# so a partial record (mangled save) left the
	# warband standing in fog on Continue, its own
	# hex unseen until the next march. Load reveals
	# around the warband like marching does; far
	# country stays fogged as control.
	var fogsteps_file := FileAccess.open(
		"user://test_fog_save.json", FileAccess.WRITE)
	fogsteps_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2, "warband_pos":
			{"__v2i": [60, 100]}, "explored": {}},
		"homestead": {"day": 2}}))
	fogsteps_file.close()
	var gs_fog = GameState.new()
	var fog_ok: bool = gs_fog.load_game(
		"user://test_fog_save.json")
	check("ground under your feet stands explored",
		fog_ok
		and gs_fog.expedition.is_explored(
			Vector2i(60, 100))
		and gs_fog.expedition.is_explored(
			Vector2i(62, 100))
		and not gs_fog.expedition.is_explored(
			Vector2i(190, 190)))
	gs_fog.free()
	DirAccess.remove_absolute("user://test_fog_save.json")

	# Borrowed identity leaves at load too
	# (2026-12-29 watchdog): the capture gate refuses
	# a foe wearing your id or a warlord's, but load
	# repaired only duplicates inside the roster, so
	# a record naming player_avatar (mangled save)
	# marched beside you under one id and fighter
	# naming reached only the first; a wl_ record
	# did the same at a stronghold. Reserved ids
	# rename at load; an honest id stands as control,
	# and the next battle fields every id once.
	var borrowed_file := FileAccess.open(
		"user://test_borrowed_save.json", FileAccess.WRITE)
	borrowed_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"roster": [
			{"id": "player_avatar", "name": "Ember Fox",
				"dominant": "kiln"},
			{"id": "wl_wall_1", "name": "Stone Turtle",
				"dominant": "shell"},
			{"id": "p_kiln", "name": "Ember Fox",
				"dominant": "kiln"}]},
		"homestead": {}}))
	borrowed_file.close()
	var gs_borrowed = GameState.new()
	var borrowed_ok: bool = gs_borrowed.load_game(
		"user://test_borrowed_save.json")
	var borrowed_ids: Array = []
	for creature in gs_borrowed.roster():
		borrowed_ids.append(String(creature.get("id", "")))
	var fielded_ids: Array = []
	for unit in gs_borrowed.expedition.battle_roster(
			gs_borrowed.expedition.node_by_id("den_briar")):
		fielded_ids.append(String(unit.get("id", "")))
	var fielded_unique := true
	for fielded_id in fielded_ids:
		if fielded_ids.count(fielded_id) != 1:
			fielded_unique = false
	check("borrowed identity leaves at load",
		borrowed_ok
		and borrowed_ids.size() == 3
		and not borrowed_ids.has("player_avatar")
		and not borrowed_ids.has("wl_wall_1")
		and borrowed_ids.has("p_kiln")
		and fielded_ids.count("player_avatar") == 1
		and fielded_unique)
	gs_borrowed.free()
	DirAccess.remove_absolute(
		"user://test_borrowed_save.json")

	# Parents retire in pairs at full bond
	# (2026-12-29 watchdog): codex rows stood as
	# named real creatures, but fusion only retires
	# two parents at full bond, so a lone unbonded
	# row (mangled save) unlocked gambits and
	# workers before any capture. A full-bond pair
	# stands and keeps the earn as control.
	var retired_file := FileAccess.open(
		"user://test_pair_save.json", FileAccess.WRITE)
	retired_file.store_string(JSON.stringify({
		"version": 1,
		"codex": [{"id": "lone", "name": "Ember Pup",
			"dominant": "kiln", "bond": 0}],
		"expedition": {}, "homestead": {}}))
	retired_file.close()
	var gs_lone = GameState.new()
	var lone_ok: bool = gs_lone.load_game(
		"user://test_pair_save.json")
	retired_file = FileAccess.open(
		"user://test_pair_save.json", FileAccess.WRITE)
	retired_file.store_string(JSON.stringify({
		"version": 1,
		"codex": [
			{"id": "parent_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3},
			{"id": "parent_b", "name": "Moss Pup",
				"dominant": "briar", "bond": 3},
			{"id": "third", "name": "Stone Pup",
				"dominant": "shell", "bond": 3}],
		"expedition": {"day": 4},
		"homestead": {"day": 4}}))
	retired_file.close()
	var gs_retired = GameState.new()
	var retired_ok: bool = gs_retired.load_game(
		"user://test_pair_save.json")
	check("parents retire in pairs at full bond",
		lone_ok and gs_lone.codex.is_empty()
		and not gs_lone.gambits_unlocked()
		and not gs_lone.workers_unlocked()
		and retired_ok and gs_retired.codex.size() == 2
		and gs_retired.gambits_unlocked())
	gs_lone.free()
	gs_retired.free()
	DirAccess.remove_absolute("user://test_pair_save.json")

	# Bond stands at nights lived (2026-12-30
	# watchdog): parents retired in pairs at full
	# bond, but roster bond clamped only to the cap,
	# so a day 1 record naming two full-bond
	# creatures (mangled save) stood ready to fuse
	# before a single favorite meal was ever fed.
	# Bond grows one a night, so it stands at most
	# at the nights lived; a day 4 pair honestly at
	# full bond stands as control.
	var bond_file := FileAccess.open(
		"user://test_bond_save.json", FileAccess.WRITE)
	bond_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": [
			{"id": "bond_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3},
			{"id": "bond_b", "name": "Moss Pup",
				"dominant": "briar", "bond": 3}]},
		"homestead": {"day": 1}}))
	bond_file.close()
	var gs_bond = GameState.new()
	var bond_ok: bool = gs_bond.load_game(
		"user://test_bond_save.json")
	bond_file = FileAccess.open(
		"user://test_bond_save.json", FileAccess.WRITE)
	bond_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "roster": [
			{"id": "bond_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3},
			{"id": "bond_b", "name": "Moss Pup",
				"dominant": "briar", "bond": 3}]},
		"homestead": {"day": 4}}))
	bond_file.close()
	var gs_bond_earned = GameState.new()
	var bond_earned_ok: bool = gs_bond_earned.load_game(
		"user://test_bond_save.json")
	check("bond stands at nights lived",
		bond_ok and gs_bond.roster().size() == 2
		and int(gs_bond.roster()[0].get("bond", -1)) == 0
		and int(gs_bond.roster()[1].get("bond", -1)) == 0
		and bond_earned_ok
		and int(gs_bond_earned.roster()[0].get(
			"bond", -1)) == 3
		and int(gs_bond_earned.roster()[1].get(
			"bond", -1)) == 3)
	gs_bond.free()
	gs_bond_earned.free()
	DirAccess.remove_absolute("user://test_bond_save.json")

	# Retired parents stand at nights lived
	# (2026-12-30 watchdog): roster bond stood at
	# nights lived, but a day 1 record naming a
	# full-bond codex pair (mangled save) unlocked
	# gambits and workers before any parent could
	# have bonded, let alone fused. Parents retire
	# only at full bond, three nights in, so before
	# day 4 the codex stands empty; a day 4 pair
	# stands as control.
	var codexnights_file := FileAccess.open(
		"user://test_codexnights_save.json",
		FileAccess.WRITE)
	codexnights_file.store_string(JSON.stringify({
		"version": 1,
		"codex": [
			{"id": "parent_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3},
			{"id": "parent_b", "name": "Moss Pup",
				"dominant": "briar", "bond": 3}],
		"expedition": {"day": 1},
		"homestead": {"day": 1}}))
	codexnights_file.close()
	var gs_codex_early = GameState.new()
	var codex_early_ok: bool = \
		gs_codex_early.load_game(
			"user://test_codexnights_save.json")
	codexnights_file = FileAccess.open(
		"user://test_codexnights_save.json",
		FileAccess.WRITE)
	codexnights_file.store_string(JSON.stringify({
		"version": 1,
		"codex": [
			{"id": "parent_a", "name": "Ember Pup",
				"dominant": "kiln", "bond": 3},
			{"id": "parent_b", "name": "Moss Pup",
				"dominant": "briar", "bond": 3}],
		"expedition": {"day": 4},
		"homestead": {"day": 4}}))
	codexnights_file.close()
	var gs_codex_earned = GameState.new()
	var codex_earned_ok: bool = \
		gs_codex_earned.load_game(
			"user://test_codexnights_save.json")
	check("retired parents stand at nights lived",
		codex_early_ok
		and gs_codex_early.codex.is_empty()
		and not gs_codex_early.gambits_unlocked()
		and not gs_codex_early.workers_unlocked()
		and codex_earned_ok
		and gs_codex_earned.codex.size() == 2
		and gs_codex_earned.gambits_unlocked())
	gs_codex_early.free()
	gs_codex_earned.free()
	DirAccess.remove_absolute(
		"user://test_codexnights_save.json")

	# Tier stands at nights lived (2026-12-30
	# watchdog): retired parents stood at nights
	# lived, but a day 1 record naming a tier 3
	# chimera (mangled save) stood fused twice
	# before any parent could have bonded. A tier
	# up needs two full-bond parents and the child
	# starts bond at zero, so tier 2 lands day 4 at
	# earliest and tier 3 day 7; before that the
	# record stands at the tier nights paid, and a
	# drop to tier 1 sheds the second bloodline,
	# signature, lineage, and look fusion paid.
	# A day 7 tier 3 stands as control.
	var tiernights_file := FileAccess.open(
		"user://test_tiernights_save.json",
		FileAccess.WRITE)
	tiernights_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": [
			{"id": "early", "name": "Early",
				"dominant": "kiln", "second": "briar",
				"tier": 3, "lineage": ["a", "b"]}]},
		"homestead": {"day": 1}}))
	tiernights_file.close()
	var gs_tier_early = GameState.new()
	var tier_early_ok: bool = gs_tier_early.load_game(
		"user://test_tiernights_save.json")
	tiernights_file = FileAccess.open(
		"user://test_tiernights_save.json",
		FileAccess.WRITE)
	tiernights_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 7, "roster": [
			{"id": "early", "name": "Early",
				"dominant": "kiln", "second": "briar",
				"tier": 3, "lineage": ["a", "b"]}]},
		"homestead": {"day": 7}}))
	tiernights_file.close()
	var gs_tier_earned = GameState.new()
	var tier_earned_ok: bool = gs_tier_earned.load_game(
		"user://test_tiernights_save.json")
	check("tier stands at nights lived",
		tier_early_ok
		and int(gs_tier_early.roster()[0].get(
			"tier", 0)) == 1
		and String(gs_tier_early.roster()[0].get(
			"second", "?")) == ""
		and String(gs_tier_early.roster()[0].get(
			"signature", "?")) == ""
		and (gs_tier_early.roster()[0].get(
			"lineage", ["x"]) as Array).is_empty()
		and (gs_tier_early.roster()[0].get(
			"look", {"x": 1}) as Dictionary).is_empty()
		and tier_earned_ok
		and int(gs_tier_earned.roster()[0].get(
			"tier", 0)) == 3
		and String(gs_tier_earned.roster()[0].get(
			"second", "")) == "briar")
	gs_tier_early.free()
	gs_tier_earned.free()
	DirAccess.remove_absolute(
		"user://test_tiernights_save.json")

	# The road stands at days marched (2026-12-30
	# watchdog): tier stood at nights lived, but a
	# day 1 record naming the warband at the Spire
	# with both strongholds claimed (mangled save)
	# stood 180 hexes east before a single march.
	# A day marches 30 move and every hex costs at
	# least one, so ground past 30 a day from home
	# was never reached: the warband heals home and
	# the claim leaves. Day 9 at the same ground
	# stands as control (restated 2026-12-30: the
	# road through both strongholds runs 262 hexes,
	# so day 6 never honestly held both).
	var road_file := FileAccess.open(
		"user://test_roadmarch_save.json",
		FileAccess.WRITE)
	road_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"warband_pos": {"__v2i": [188, 100]},
			"nodes": [
			{"id": "stronghold_swarm",
				"claimed": true},
			{"id": "stronghold_wall",
				"claimed": true}]},
		"homestead": {"day": 1}}))
	road_file.close()
	var gs_road_early = GameState.new()
	var road_early_ok: bool = gs_road_early.load_game(
		"user://test_roadmarch_save.json")
	road_file = FileAccess.open(
		"user://test_roadmarch_save.json",
		FileAccess.WRITE)
	road_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 9,
			"warband_pos": {"__v2i": [188, 100]},
			"nodes": [
			{"id": "stronghold_swarm",
				"claimed": true},
			{"id": "stronghold_wall",
				"claimed": true}]},
		"homestead": {"day": 9}}))
	road_file.close()
	var gs_road_earned = GameState.new()
	var road_earned_ok: bool = \
		gs_road_earned.load_game(
			"user://test_roadmarch_save.json")
	check("the road stands at days marched",
		road_early_ok
		and gs_road_early.expedition.warband_pos \
			== Vector2i(8, 100)
		and not gs_road_early.expedition \
			.spire_unlocked()
		and road_earned_ok
		and gs_road_earned.expedition.warband_pos \
			== Vector2i(188, 100)
		and gs_road_earned.expedition \
			.spire_unlocked())
	gs_road_early.free()
	gs_road_earned.free()
	DirAccess.remove_absolute(
		"user://test_roadmarch_save.json")

	# Fog stands at days marched (2026-12-30
	# watchdog): the road stood at days marched,
	# but a day 1 record naming the Spire explored
	# (mangled save) lifted the fog 180 hexes east
	# before a single march. A day marches 30 move
	# and sight reaches four past the last step, so
	# ground past that a day from home was never
	# seen; near ground stands, and day 6 at the
	# same far ground stands as control.
	var fogroad_file := FileAccess.open(
		"user://test_fogroad_save.json",
		FileAccess.WRITE)
	fogroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"explored": {"188,100": true,
				"20,100": true}},
		"homestead": {"day": 1}}))
	fogroad_file.close()
	var gs_fog_early = GameState.new()
	var fog_early_ok: bool = gs_fog_early.load_game(
		"user://test_fogroad_save.json")
	fogroad_file = FileAccess.open(
		"user://test_fogroad_save.json",
		FileAccess.WRITE)
	fogroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 6,
			"explored": {"188,100": true,
				"20,100": true}},
		"homestead": {"day": 6}}))
	fogroad_file.close()
	var gs_fog_earned = GameState.new()
	var fog_earned_ok: bool = \
		gs_fog_earned.load_game(
			"user://test_fogroad_save.json")
	check("fog stands at days marched",
		fog_early_ok
		and not gs_fog_early.expedition \
			.is_explored(Vector2i(188, 100))
		and gs_fog_early.expedition \
			.is_explored(Vector2i(20, 100))
		and fog_earned_ok
		and gs_fog_earned.expedition \
			.is_explored(Vector2i(188, 100)))
	gs_fog_early.free()
	gs_fog_earned.free()
	DirAccess.remove_absolute(
		"user://test_fogroad_save.json")

	# Taken caches stand at days marched (2026-12-30
	# watchdog): fog stood at days marched, but a day 1
	# record naming a far cache taken (mangled save)
	# emptied ground no march ever stepped on, so the
	# cache never paid when the road finally reached
	# it. A cache pays only stepped on and a day
	# marches 30 move, so taken past that a day from
	# home leaves; near ground stands, and day 6 at
	# the same far cache stands as control.
	var cacheroad_file := FileAccess.open(
		"user://test_cacheroad_save.json",
		FileAccess.WRITE)
	cacheroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"caches_taken": {"184,100": true,
				"18,100": true}},
		"homestead": {"day": 1}}))
	cacheroad_file.close()
	var gs_cache_early = GameState.new()
	var cache_early_ok: bool = gs_cache_early.load_game(
		"user://test_cacheroad_save.json")
	cacheroad_file = FileAccess.open(
		"user://test_cacheroad_save.json",
		FileAccess.WRITE)
	cacheroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 6,
			"caches_taken": {"184,100": true,
				"18,100": true}},
		"homestead": {"day": 6}}))
	cacheroad_file.close()
	var gs_cache_earned = GameState.new()
	var cache_earned_ok: bool = \
		gs_cache_earned.load_game(
			"user://test_cacheroad_save.json")
	check("taken caches stand at days marched",
		cache_early_ok
		and not gs_cache_early.expedition \
			.caches_taken.has("184,100")
		and gs_cache_early.expedition \
			.caches_taken.has("18,100")
		and cache_earned_ok
		and gs_cache_earned.expedition \
			.caches_taken.has("184,100"))
	gs_cache_early.free()
	gs_cache_earned.free()
	DirAccess.remove_absolute(
		"user://test_cacheroad_save.json")

	# Eggs waiting survive Continue at days lived
	# (2026-12-30 watchdog): eggs waiting stood at
	# three a day laid, but load healed the hens
	# before the farm clock read its day, so an
	# honest day 20 hen holding fifty uncollected
	# clamped to the day 1 bound of three on every
	# Continue. The empire day settles early in
	# load; the farm clock pays it before the hens
	# heal. A day 1 record naming a million waiting
	# still stands at three as control.
	var eggload_file := FileAccess.open(
		"user://test_eggload_save.json",
		FileAccess.WRITE)
	eggload_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20, "hens": [
			{"egg_timer": 0.0,
				"eggs_waiting": 50}]}}))
	eggload_file.close()
	var gs_egg_earned = GameState.new()
	var egg_earned_ok: bool = gs_egg_earned.load_game(
		"user://test_eggload_save.json")
	eggload_file = FileAccess.open(
		"user://test_eggload_save.json",
		FileAccess.WRITE)
	eggload_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1, "hens": [
			{"egg_timer": 0.0,
				"eggs_waiting": 9999999}]}}))
	eggload_file.close()
	var gs_egg_early = GameState.new()
	var egg_early_ok: bool = gs_egg_early.load_game(
		"user://test_eggload_save.json")
	check("eggs waiting survive Continue at days lived",
		egg_earned_ok
		and int(gs_egg_earned.homestead.hens[0]
			["eggs_waiting"]) == 50
		and egg_early_ok
		and int(gs_egg_early.homestead.hens[0]
			["eggs_waiting"]) == 3)
	gs_egg_earned.free()
	gs_egg_early.free()
	DirAccess.remove_absolute(
		"user://test_eggload_save.json")

	# Growth stands at seconds lived (2026-12-30
	# watchdog): eggs waiting survived Continue at
	# days lived, but plot growth clamped only to
	# the crop's own time, so a day 1 record naming
	# ready wheat and full-grown ember (mangled
	# save) harvested a field nobody grew. Growth
	# pays at most a second a second from Minute 1,
	# so it stands at most at the seconds lived and
	# a ready crop short of its time stands growing;
	# a day 3 field honestly ready stands as control.
	var growth_file := FileAccess.open(
		"user://test_growthlived_save.json",
		FileAccess.WRITE)
	growth_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"seconds_into_day": 0.0, "plots": [
			{"state": "ready", "crop": "wheat",
				"growth": 720.0, "watered": true,
				"unlocked": true},
			{"state": "growing",
				"crop": "ember_pepper",
				"growth": 1440.0, "watered": true,
				"unlocked": true}]}}))
	growth_file.close()
	var gs_growth_early = GameState.new()
	var growth_early_ok: bool = gs_growth_early.load_game(
		"user://test_growthlived_save.json")
	growth_file = FileAccess.open(
		"user://test_growthlived_save.json",
		FileAccess.WRITE)
	growth_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3},
		"homestead": {"day": 3,
			"seconds_into_day": 0.0, "plots": [
			{"state": "ready", "crop": "wheat",
				"growth": 720.0, "watered": true,
				"unlocked": true},
			{"state": "ready",
				"crop": "ember_pepper",
				"growth": 1440.0, "watered": true,
				"unlocked": true}]}}))
	growth_file.close()
	var gs_growth_earned = GameState.new()
	var growth_earned_ok: bool = gs_growth_earned.load_game(
		"user://test_growthlived_save.json")
	check("growth stands at seconds lived",
		growth_early_ok
		and String(gs_growth_early.homestead.plots[0]
			["state"]) == "growing"
		and float(gs_growth_early.homestead.plots[0]
			["growth"]) == 0.0
		and float(gs_growth_early.homestead.plots[1]
			["growth"]) == 0.0
		and growth_earned_ok
		and String(gs_growth_earned.homestead.plots[0]
			["state"]) == "ready"
		and String(gs_growth_earned.homestead.plots[1]
			["state"]) == "ready")
	gs_growth_early.free()
	gs_growth_earned.free()
	DirAccess.remove_absolute(
		"user://test_growthlived_save.json")

	# Kitchen stands at seconds lived (2026-12-30
	# watchdog): growth stood at seconds lived, but
	# station progress clamped only to the recipe's
	# own time, so a day 1 record at second zero
	# naming the mill and oven a breath from done
	# (mangled save) finished both on the first
	# tick, meals nobody cooked. Progress pays at
	# most a second a second from Minute 1, so it
	# stands at most at the seconds lived; a
	# kitchen honestly two minutes in stands as
	# control.
	var kitchen_file := FileAccess.open(
		"user://test_kitchenlived_save.json",
		FileAccess.WRITE)
	kitchen_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"seconds_into_day": 0.0, "stations": {
				"mill": {"queue": ["flour"],
					"progress": 29.9},
				"oven": {"queue": ["bread"],
					"progress": 59.9}}}}))
	kitchen_file.close()
	var gs_kitchen_early = GameState.new()
	var kitchen_early_ok: bool = \
		gs_kitchen_early.load_game(
			"user://test_kitchenlived_save.json")
	kitchen_file = FileAccess.open(
		"user://test_kitchenlived_save.json",
		FileAccess.WRITE)
	kitchen_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"seconds_into_day": 120.0, "stations": {
				"mill": {"queue": ["flour"],
					"progress": 29.9},
				"oven": {"queue": ["bread"],
					"progress": 59.9}}}}))
	kitchen_file.close()
	var gs_kitchen_earned = GameState.new()
	var kitchen_earned_ok: bool = \
		gs_kitchen_earned.load_game(
			"user://test_kitchenlived_save.json")
	check("kitchen stands at seconds lived",
		kitchen_early_ok
		and float(gs_kitchen_early.homestead
			.stations["mill"]["progress"]) == 0.0
		and float(gs_kitchen_early.homestead
			.stations["oven"]["progress"]) == 0.0
		and kitchen_earned_ok
		and float(gs_kitchen_earned.homestead
			.stations["mill"]["progress"]) == 29.9
		and float(gs_kitchen_earned.homestead
			.stations["oven"]["progress"]) == 59.9)
	gs_kitchen_early.free()
	gs_kitchen_earned.free()
	DirAccess.remove_absolute(
		"user://test_kitchenlived_save.json")

	# Hunt stands at seconds lived (2026-12-30
	# watchdog): kitchen stood at seconds lived,
	# but hunt_timer clamped only inside its day,
	# so a day 1 record at second zero naming a
	# hunter a breath from done (mangled save)
	# paid meat on the first step, a hunt nobody
	# hunted. The timer pays at most a second a
	# second from Minute 1, so it stands at most
	# at the seconds lived; a hunter honestly
	# six minutes in stands as control.
	var hunt_file := FileAccess.open(
		"user://test_huntlived_save.json",
		FileAccess.WRITE)
	hunt_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": [
			{"id": "earlyhunt", "name": "Earlyhunt",
				"dominant": "fang",
				"hunt_timer": 719.9}]},
		"homestead": {"day": 1,
			"seconds_into_day": 0.0}}))
	hunt_file.close()
	var gs_hunt_early = GameState.new()
	var hunt_early_ok: bool = \
		gs_hunt_early.load_game(
			"user://test_huntlived_save.json")
	hunt_file = FileAccess.open(
		"user://test_huntlived_save.json",
		FileAccess.WRITE)
	hunt_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": [
			{"id": "earnedhunt", "name": "Earnedhunt",
				"dominant": "fang",
				"hunt_timer": 359.9}]},
		"homestead": {"day": 1,
			"seconds_into_day": 360.0}}))
	hunt_file.close()
	var gs_hunt_earned = GameState.new()
	var hunt_earned_ok: bool = \
		gs_hunt_earned.load_game(
			"user://test_huntlived_save.json")
	check("hunt stands at seconds lived",
		hunt_early_ok
		and float(gs_hunt_early.roster()[0].get(
			"hunt_timer", -1.0)) == 0.0
		and hunt_earned_ok
		and float(gs_hunt_earned.roster()[0].get(
			"hunt_timer", -1.0)) == 359.9)
	gs_hunt_early.free()
	gs_hunt_earned.free()
	DirAccess.remove_absolute(
		"user://test_huntlived_save.json")

	# Laying stands at seconds lived (2026-12-30
	# watchdog): hunt stood at seconds lived, but
	# egg_timer clamped only inside one laying
	# cycle, so a day 1 record at second zero
	# naming a hen a breath from laying (mangled
	# save) laid on the first step, an egg nobody
	# waited for. The timer pays at most a second
	# a second from Minute 1, so it stands at most
	# at the seconds lived; a hen honestly two
	# minutes in stands as control.
	var egg_file := FileAccess.open(
		"user://test_egglived_save.json",
		FileAccess.WRITE)
	egg_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"seconds_into_day": 0.0, "hens": [
			{"egg_timer": 239.9,
				"eggs_waiting": 0}]}}))
	egg_file.close()
	var gs_egg_timer_early = GameState.new()
	var egg_timer_early_ok: bool = \
		gs_egg_timer_early.load_game(
			"user://test_egglived_save.json")
	egg_file = FileAccess.open(
		"user://test_egglived_save.json",
		FileAccess.WRITE)
	egg_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"seconds_into_day": 120.0, "hens": [
			{"egg_timer": 119.9,
				"eggs_waiting": 0}]}}))
	egg_file.close()
	var gs_egg_timer_earned = GameState.new()
	var egg_timer_earned_ok: bool = \
		gs_egg_timer_earned.load_game(
			"user://test_egglived_save.json")
	check("laying stands at seconds lived",
		egg_timer_early_ok
		and float(gs_egg_timer_early.homestead
			.hens[0]["egg_timer"]) == 0.0
		and egg_timer_earned_ok
		and float(gs_egg_timer_earned.homestead
			.hens[0]["egg_timer"]) == 119.9)
	gs_egg_timer_early.free()
	gs_egg_timer_earned.free()
	DirAccess.remove_absolute(
		"user://test_egglived_save.json")

	# Pantry eggs stand at days laid (2026-12-30
	# watchdog): laying stood at seconds lived and
	# eggs waiting at three a day a hen, but pantry
	# eggs loaded as named, so a day 1 record naming
	# a million eggs (mangled save) cooked omelets
	# nobody laid. Hens are the only egg source and
	# four hens lay twelve a day, so the pantry
	# stands at most at twelve a day lived; a day 20
	# pantry honestly holding fifty stands as control.
	var egg_pantry_file := FileAccess.open(
		"user://test_eggpantry_save.json",
		FileAccess.WRITE)
	egg_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"egg": 999999}}))
	egg_pantry_file.close()
	var gs_egg_pantry_early = GameState.new()
	var egg_pantry_early_ok: bool = \
		gs_egg_pantry_early.load_game(
			"user://test_eggpantry_save.json")
	egg_pantry_file = FileAccess.open(
		"user://test_eggpantry_save.json",
		FileAccess.WRITE)
	egg_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20},
		"inventory": {"egg": 50}}))
	egg_pantry_file.close()
	var gs_egg_pantry_earned = GameState.new()
	var egg_pantry_earned_ok: bool = \
		gs_egg_pantry_earned.load_game(
			"user://test_eggpantry_save.json")
	check("pantry eggs stand at days laid",
		egg_pantry_early_ok
		and int(gs_egg_pantry_early.inventory.get(
			"egg", -1)) == 12
		and egg_pantry_earned_ok
		and int(gs_egg_pantry_earned.inventory.get(
			"egg", -1)) == 50)
	gs_egg_pantry_early.free()
	gs_egg_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_eggpantry_save.json")

	# Pantry meals stand at bakes lived (2026-12-30
	# watchdog): pantry eggs stood at days laid, but
	# cooked meals loaded as named, so a day 1 record
	# naming a million bread and omelets (mangled
	# save) fed favorites nobody baked. One oven
	# bakes a meal a minute and a day holds twelve,
	# so the pantry stands at most at twelve meals a
	# day lived across every meal; a day 20 pantry
	# honestly holding a hundred stands as control.
	var meal_pantry_file := FileAccess.open(
		"user://test_mealpantry_save.json",
		FileAccess.WRITE)
	meal_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"bread": 999999,
			"omelet": 999999}}))
	meal_pantry_file.close()
	var gs_meal_pantry_early = GameState.new()
	var meal_pantry_early_ok: bool = \
		gs_meal_pantry_early.load_game(
			"user://test_mealpantry_save.json")
	meal_pantry_file = FileAccess.open(
		"user://test_mealpantry_save.json",
		FileAccess.WRITE)
	meal_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20},
		"inventory": {"bread": 50, "omelet": 50}}))
	meal_pantry_file.close()
	var gs_meal_pantry_earned = GameState.new()
	var meal_pantry_earned_ok: bool = \
		gs_meal_pantry_earned.load_game(
			"user://test_mealpantry_save.json")
	check("pantry meals stand at bakes lived",
		meal_pantry_early_ok
		and gs_meal_pantry_early.homestead \
			.meals_available() == 12
		and meal_pantry_earned_ok
		and gs_meal_pantry_earned.homestead \
			.meals_available() == 100)
	gs_meal_pantry_early.free()
	gs_meal_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_mealpantry_save.json")

	# Pantry flour stands at grinds lived (2026-12-30
	# watchdog): pantry meals stood at bakes lived, but
	# flour loaded as named, so a day 1 record naming
	# a million flour (mangled save) baked bread
	# nobody ground. The one mill is the only flour
	# source and a grind takes MILL_SECONDS of the
	# 720-second day, so flour stands at most at
	# twenty-four a day lived; a day 20 pantry
	# honestly holding a hundred stands as control.
	var flour_pantry_file := FileAccess.open(
		"user://test_flourpantry_save.json",
		FileAccess.WRITE)
	flour_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"flour": 999999}}))
	flour_pantry_file.close()
	var gs_flour_pantry_early = GameState.new()
	var flour_pantry_early_ok: bool = \
		gs_flour_pantry_early.load_game(
			"user://test_flourpantry_save.json")
	flour_pantry_file = FileAccess.open(
		"user://test_flourpantry_save.json",
		FileAccess.WRITE)
	flour_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20},
		"inventory": {"flour": 100}}))
	flour_pantry_file.close()
	var gs_flour_pantry_earned = GameState.new()
	var flour_pantry_earned_ok: bool = \
		gs_flour_pantry_earned.load_game(
			"user://test_flourpantry_save.json")
	check("pantry flour stands at grinds lived",
		flour_pantry_early_ok
		and int(gs_flour_pantry_early.inventory.get(
			"flour", -1)) == 24
		and flour_pantry_earned_ok
		and int(gs_flour_pantry_earned.inventory.get(
			"flour", -1)) == 100)
	gs_flour_pantry_early.free()
	gs_flour_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_flourpantry_save.json")

	# Pantry crops stand at harvests lived (2026-12-30
	# watchdog): pantry flour stood at grinds lived,
	# but wheat, turnips, and ember peppers loaded as
	# named, so a day 1 record naming a million of
	# each (mangled save) milled and cooked a harvest
	# nobody grew. Harvest is the only crop source:
	# sixteen plots at most, two a harvest, wheat and
	# turnip a day to grow and ember two, so crops
	# stand at most at thirty-two, thirty-two, and
	# sixteen a day lived; a day 20 pantry honestly
	# holding a hundred of each stands as control.
	var crop_pantry_file := FileAccess.open(
		"user://test_croppantry_save.json",
		FileAccess.WRITE)
	crop_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"wheat": 999999, "turnip": 999999,
			"ember_pepper": 999999}}))
	crop_pantry_file.close()
	var gs_crop_pantry_early = GameState.new()
	var crop_pantry_early_ok: bool = \
		gs_crop_pantry_early.load_game(
			"user://test_croppantry_save.json")
	crop_pantry_file = FileAccess.open(
		"user://test_croppantry_save.json",
		FileAccess.WRITE)
	crop_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20},
		"inventory": {"wheat": 100, "turnip": 100,
			"ember_pepper": 100}}))
	crop_pantry_file.close()
	var gs_crop_pantry_earned = GameState.new()
	var crop_pantry_earned_ok: bool = \
		gs_crop_pantry_earned.load_game(
			"user://test_croppantry_save.json")
	check("pantry crops stand at harvests lived",
		crop_pantry_early_ok
		and int(gs_crop_pantry_early.inventory.get(
			"wheat", -1)) == 32
		and int(gs_crop_pantry_early.inventory.get(
			"turnip", -1)) == 32
		and int(gs_crop_pantry_early.inventory.get(
			"ember_pepper", -1)) == 16
		and crop_pantry_earned_ok
		and int(gs_crop_pantry_earned.inventory.get(
			"wheat", -1)) == 100
		and int(gs_crop_pantry_earned.inventory.get(
			"turnip", -1)) == 100
		and int(gs_crop_pantry_earned.inventory.get(
			"ember_pepper", -1)) == 100)
	gs_crop_pantry_early.free()
	gs_crop_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_croppantry_save.json")

	# Pantry seeds stand at harvests lived (2026-12-30
	# watchdog): pantry crops stood at harvests lived,
	# but wheat, turnip, and ember seeds loaded as
	# named, so a day 1 record naming a million of
	# each (mangled save) sowed a field nobody seeded.
	# Seed sources are the starter grant, one seed back
	# a harvest across sixteen plots, and the two
	# farmsteads paying two wheat seed a day, so seeds
	# stand at most at the grant plus twenty, sixteen,
	# and eight a day lived; a day 20 pantry honestly
	# holding a hundred of each stands as control.
	var seed_pantry_file := FileAccess.open(
		"user://test_seedpantry_save.json",
		FileAccess.WRITE)
	seed_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"wheat_seed": 999999,
			"turnip_seed": 999999,
			"ember_pepper_seed": 999999}}))
	seed_pantry_file.close()
	var gs_seed_pantry_early = GameState.new()
	var seed_pantry_early_ok: bool = \
		gs_seed_pantry_early.load_game(
			"user://test_seedpantry_save.json")
	seed_pantry_file = FileAccess.open(
		"user://test_seedpantry_save.json",
		FileAccess.WRITE)
	seed_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20},
		"inventory": {"wheat_seed": 100,
			"turnip_seed": 100,
			"ember_pepper_seed": 100}}))
	seed_pantry_file.close()
	var gs_seed_pantry_earned = GameState.new()
	var seed_pantry_earned_ok: bool = \
		gs_seed_pantry_earned.load_game(
			"user://test_seedpantry_save.json")
	check("pantry seeds stand at harvests lived",
		seed_pantry_early_ok
		and int(gs_seed_pantry_early.inventory.get(
			"wheat_seed", -1)) == 28
		and int(gs_seed_pantry_early.inventory.get(
			"turnip_seed", -1)) == 20
		and int(gs_seed_pantry_early.inventory.get(
			"ember_pepper_seed", -1)) == 10
		and seed_pantry_earned_ok
		and int(gs_seed_pantry_earned.inventory.get(
			"wheat_seed", -1)) == 100
		and int(gs_seed_pantry_earned.inventory.get(
			"turnip_seed", -1)) == 100
		and int(gs_seed_pantry_earned.inventory.get(
			"ember_pepper_seed", -1)) == 100)
	gs_seed_pantry_early.free()
	gs_seed_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_seedpantry_save.json")

	# Pantry timber stands at caches taken (2026-12-30
	# watchdog): pantry seeds stood at harvests lived,
	# but wood, fiber, and stone loaded as named, so a
	# day 1 record naming a million of each (mangled
	# save) crafted nets and cleared plots nobody
	# gathered for. Sources are caches stepped on at
	# two apiece, read off the healed taken record,
	# and node yields off the specs, so each stands at
	# most at what the record and days lived paid; a
	# day 20 pantry honestly holding fifty of each
	# stands as control.
	var timber_pantry_file := FileAccess.open(
		"user://test_timberpantry_save.json",
		FileAccess.WRITE)
	timber_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"wood": 999999,
			"fiber": 999999,
			"stone": 999999}}))
	timber_pantry_file.close()
	var gs_timber_pantry_early = GameState.new()
	var timber_pantry_early_ok: bool = \
		gs_timber_pantry_early.load_game(
			"user://test_timberpantry_save.json")
	timber_pantry_file = FileAccess.open(
		"user://test_timberpantry_save.json",
		FileAccess.WRITE)
	timber_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20},
		"inventory": {"wood": 50,
			"fiber": 50,
			"stone": 50}}))
	timber_pantry_file.close()
	var gs_timber_pantry_earned = GameState.new()
	var timber_pantry_earned_ok: bool = \
		gs_timber_pantry_earned.load_game(
			"user://test_timberpantry_save.json")
	check("pantry timber stands at caches taken",
		timber_pantry_early_ok
		and int(gs_timber_pantry_early.inventory.get(
			"wood", -1)) == 6
		and int(gs_timber_pantry_early.inventory.get(
			"fiber", -1)) == 4
		and int(gs_timber_pantry_early.inventory.get(
			"stone", -1)) == 6
		and timber_pantry_earned_ok
		and int(gs_timber_pantry_earned.inventory.get(
			"wood", -1)) == 50
		and int(gs_timber_pantry_earned.inventory.get(
			"fiber", -1)) == 50
		and int(gs_timber_pantry_earned.inventory.get(
			"stone", -1)) == 50)
	gs_timber_pantry_early.free()
	gs_timber_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_timberpantry_save.json")

	# Pantry nets stand at timber paid (2026-12-30
	# watchdog): pantry timber stood at caches taken,
	# but nets loaded as named, so a day 1 record
	# naming a million nets (mangled save) netted
	# every den nobody crafted for. Nets are the
	# starter three plus one crafted per wood and
	# fiber ever paid, so they stand at most at
	# three plus the lesser timber bound; throwing
	# only lowers it, and a day 20 pantry honestly
	# holding fifty stands as control.
	var net_pantry_file := FileAccess.open(
		"user://test_netpantry_save.json",
		FileAccess.WRITE)
	net_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1},
		"inventory": {"net": 999999}}))
	net_pantry_file.close()
	var gs_net_pantry_early = GameState.new()
	var net_pantry_early_ok: bool = \
		gs_net_pantry_early.load_game(
			"user://test_netpantry_save.json")
	net_pantry_file = FileAccess.open(
		"user://test_netpantry_save.json",
		FileAccess.WRITE)
	net_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20},
		"inventory": {"net": 50}}))
	net_pantry_file.close()
	var gs_net_pantry_earned = GameState.new()
	var net_pantry_earned_ok: bool = \
		gs_net_pantry_earned.load_game(
			"user://test_netpantry_save.json")
	check("pantry nets stand at timber paid",
		net_pantry_early_ok
		and int(gs_net_pantry_early.inventory.get(
			"net", -1)) == 7
		and net_pantry_earned_ok
		and int(gs_net_pantry_earned.inventory.get(
			"net", -1)) == 50)
	gs_net_pantry_early.free()
	gs_net_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_netpantry_save.json")

	# Cleared plots stand at timber paid (2026-12-30
	# watchdog): pantry nets stood at timber paid, but
	# plot unlocks loaded as named, so a day 1 record
	# naming all sixteen plots cleared and ready
	# (mangled save) farmed ground nobody cleared.
	# Clearing past the starter four costs
	# CLEAR_WOOD_COST wood a plot and wood only ever
	# paid what the timber bound paid, so cleared
	# ground stands at most at that bound over the
	# cost; a day 20 field honestly cleared stands
	# as control.
	var cleared_plots: Array = []
	for i in range(16):
		cleared_plots.append({"state": "ready",
			"crop": "wheat", "growth": 720.0,
			"watered": true, "unlocked": true})
	var clear_pantry_file := FileAccess.open(
		"user://test_clearpantry_save.json",
		FileAccess.WRITE)
	clear_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"seconds_into_day": 720.0,
			"plots": cleared_plots}}))
	clear_pantry_file.close()
	var gs_clear_pantry_early = GameState.new()
	var clear_pantry_early_ok: bool = \
		gs_clear_pantry_early.load_game(
			"user://test_clearpantry_save.json")
	clear_pantry_file = FileAccess.open(
		"user://test_clearpantry_save.json",
		FileAccess.WRITE)
	clear_pantry_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"seconds_into_day": 720.0,
			"plots": cleared_plots}}))
	clear_pantry_file.close()
	var gs_clear_pantry_earned = GameState.new()
	var clear_pantry_earned_ok: bool = \
		gs_clear_pantry_earned.load_game(
			"user://test_clearpantry_save.json")
	var clear_early_open := 0
	for plot in gs_clear_pantry_early.homestead.plots:
		if bool(plot.get("unlocked", false)):
			clear_early_open += 1
	var clear_earned_open := 0
	for plot in gs_clear_pantry_earned.homestead.plots:
		if bool(plot.get("unlocked", false)):
			clear_earned_open += 1
	check("cleared plots stand at timber paid",
		clear_pantry_early_ok
		and clear_early_open == 7
		and not bool(gs_clear_pantry_early.homestead
			.plots[15].get("unlocked", true))
		and String(gs_clear_pantry_early.homestead
			.plots[15].get("state", "")) == "bare"
		and clear_pantry_earned_ok
		and clear_earned_open == 16)
	gs_clear_pantry_early.free()
	gs_clear_pantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_clearpantry_save.json")

	# Kitchen queue stands at bakes lived (2026-12-30
	# watchdog): pantry meals stood at bakes lived, but
	# station queues loaded as named, so a day 1 record
	# naming a thousand bread and flour queued (mangled
	# save) baked and milled work nobody paid for,
	# walking straight past the pantry bounds. The one
	# oven bakes twelve a day and the one mill grinds
	# twenty-four, so each queue stands at most at a
	# day's work a day lived; a day 20 queue honestly
	# holding fifty stands as control. Stale pin
	# restated 2026-12-31: the twelve queued bread
	# already claim twelve grinds, so the mill queue
	# stands at twelve, not twenty-four.
	var long_queue: Array = []
	for i in range(1000):
		long_queue.append("bread")
	var long_mill: Array = []
	for i in range(1000):
		long_mill.append("flour")
	var queue_file := FileAccess.open(
		"user://test_queuepantry_save.json",
		FileAccess.WRITE)
	queue_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1},
		"homestead": {"day": 1, "stations": {
			"oven": {"queue": long_queue,
				"progress": 0.0},
			"mill": {"queue": long_mill,
				"progress": 0.0}}}}))
	queue_file.close()
	var gs_queue_early = GameState.new()
	var queue_early_ok: bool = \
		gs_queue_early.load_game(
			"user://test_queuepantry_save.json")
	var honest_queue: Array = []
	for i in range(50):
		honest_queue.append("bread")
	queue_file = FileAccess.open(
		"user://test_queuepantry_save.json",
		FileAccess.WRITE)
	queue_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20},
		"homestead": {"day": 20, "stations": {
			"oven": {"queue": honest_queue,
				"progress": 0.0}}}}))
	queue_file.close()
	var gs_queue_earned = GameState.new()
	var queue_earned_ok: bool = \
		gs_queue_earned.load_game(
			"user://test_queuepantry_save.json")
	check("kitchen queue stands at bakes lived",
		queue_early_ok
		and gs_queue_early.homestead.stations["oven"]["queue"].size() == 12
		and gs_queue_early.homestead.stations["mill"]["queue"].size() == 12
		and queue_earned_ok
		and gs_queue_earned.homestead.stations["oven"]["queue"].size() == 50)
	gs_queue_early.free()
	gs_queue_earned.free()
	DirAccess.remove_absolute(
		"user://test_queuepantry_save.json")

	# Roster stands at nets paid (2026-12-30
	# watchdog): pantry nets stood at timber paid,
	# but the roster loaded as named, so a day 1
	# record naming fifty creatures (mangled save)
	# fielded a workforce nobody netted. Every
	# capture spends a thrown net and fusion only
	# shrinks the roster, so it stands at most at
	# the starter plus the nets ever paid: three
	# starter nets and one crafted per wood and
	# fiber ever paid. A day 20 roster honestly
	# holding fifty stands as control.
	var crowd: Array = []
	for i in range(50):
		crowd.append({"id": "crowd_%d" % i,
			"name": "Crowd %d" % i,
			"dominant": "briar"})
	var crowd_file := FileAccess.open(
		"user://test_crowdpantry_save.json",
		FileAccess.WRITE)
	crowd_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "roster": crowd},
		"homestead": {"day": 1}}))
	crowd_file.close()
	var gs_crowd_early = GameState.new()
	var crowd_early_ok: bool = \
		gs_crowd_early.load_game(
			"user://test_crowdpantry_save.json")
	crowd_file = FileAccess.open(
		"user://test_crowdpantry_save.json",
		FileAccess.WRITE)
	crowd_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20, "roster": crowd},
		"homestead": {"day": 20}}))
	crowd_file.close()
	var gs_crowd_earned = GameState.new()
	var crowd_earned_ok: bool = \
		gs_crowd_earned.load_game(
			"user://test_crowdpantry_save.json")
	check("roster stands at nets paid",
		crowd_early_ok
		and gs_crowd_early.expedition.roster.size() == 8
		and crowd_earned_ok
		and gs_crowd_earned.expedition.roster.size() == 50)
	gs_crowd_early.free()
	gs_crowd_earned.free()
	DirAccess.remove_absolute(
		"user://test_crowdpantry_save.json")

	# Codex stands at captures paid (2026-12-30
	# watchdog): roster stood at nets paid, but the
	# codex loaded as named, so a day 4 record
	# naming fifty retired parents (mangled save)
	# kept a lineage nobody fused. Every fusion
	# retires two parents and shrinks the roster
	# by one, captures are the only roster source
	# past the starter, and captures stand at nets
	# paid, so retired parents stand at most at
	# twice the roster the nets paid for less the
	# roster still standing. A day 20 codex
	# honestly holding fifty stands as control.
	var retired_parents: Array = []
	for i in range(50):
		retired_parents.append({"id": "parent_%d" % i,
			"name": "Parent %d" % i,
			"dominant": "briar", "bond": 3})
	var codexpantry_file := FileAccess.open(
		"user://test_codexpantry_save.json",
		FileAccess.WRITE)
	codexpantry_file.store_string(JSON.stringify({
		"version": 1, "codex": retired_parents,
		"expedition": {"day": 4},
		"homestead": {"day": 4}}))
	codexpantry_file.close()
	var gs_codexpantry_early = GameState.new()
	var codexpantry_early_ok: bool = \
		gs_codexpantry_early.load_game(
			"user://test_codexpantry_save.json")
	codexpantry_file = FileAccess.open(
		"user://test_codexpantry_save.json",
		FileAccess.WRITE)
	codexpantry_file.store_string(JSON.stringify({
		"version": 1, "codex": retired_parents,
		"expedition": {"day": 20},
		"homestead": {"day": 20}}))
	codexpantry_file.close()
	var gs_codexpantry_earned = GameState.new()
	var codexpantry_earned_ok: bool = \
		gs_codexpantry_earned.load_game(
			"user://test_codexpantry_save.json")
	check("codex stands at captures paid",
		codexpantry_early_ok
		and gs_codexpantry_early.codex.size() == 38
		and codexpantry_earned_ok
		and gs_codexpantry_earned.codex.size() == 50)
	gs_codexpantry_early.free()
	gs_codexpantry_earned.free()
	DirAccess.remove_absolute(
		"user://test_codexpantry_save.json")

	# Gambit lines stand at lines earned (2026-12-30
	# watchdog): codex stood at captures paid, but a
	# roster record's program loaded as named up to
	# six lines, so a day 1 creature (mangled save)
	# carried a full program past its two earned
	# lines, locked only until bond and tier grew,
	# then woke as lines nobody wrote. The editor
	# adds no line past the cap and the cap only
	# grows, so lines past it were never written;
	# first lines standing. A day 4 full-bond
	# creature honestly holding three stands as
	# control.
	var long_program: Array = []
	for i in range(6):
		long_program.append({"if": "always_nearest",
			"do": "head"})
	var program_creature := {"id": "program_1",
		"name": "Program", "dominant": "briar",
		"tier": 1, "bond": 3, "gambits": long_program}
	var program_file := FileAccess.open(
		"user://test_program_save.json",
		FileAccess.WRITE)
	program_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"roster": [program_creature]},
		"homestead": {"day": 1}}))
	program_file.close()
	var gs_program_early = GameState.new()
	var program_early_ok: bool = \
		gs_program_early.load_game(
			"user://test_program_save.json")
	program_creature["gambits"] = long_program.slice(0, 3)
	program_file = FileAccess.open(
		"user://test_program_save.json",
		FileAccess.WRITE)
	program_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4,
			"roster": [program_creature]},
		"homestead": {"day": 4}}))
	program_file.close()
	var gs_program_earned = GameState.new()
	var program_earned_ok: bool = \
		gs_program_earned.load_game(
			"user://test_program_save.json")
	check("gambit lines stand at lines earned",
		program_early_ok
		and gs_program_early.expedition.roster[0]["gambits"].size() == 2
		and program_earned_ok
		and gs_program_earned.expedition.roster[0]["gambits"].size() == 3)
	gs_program_early.free()
	gs_program_earned.free()
	DirAccess.remove_absolute(
		"user://test_program_save.json")

	# Tier 1 stats stand at the species roll (2026-12-30
	# watchdog): gambit lines stood at lines earned, but
	# a tier 1 record's stats loaded as named up to four
	# times base, so a day 1 creature (mangled save)
	# fought at a fused elder's strength before a single
	# level. A tier 1 never fused: its stats are its
	# species base rolled at most a tenth over, grown
	# three percent a level past the first, speed never
	# grown. A level 10 Thorn Hare honestly holding the
	# grown roll stands as control.
	var stat_creature := {"id": "stat_1",
		"name": "Thorn Hare", "dominant": "briar",
		"species": "Thorn Hare", "tier": 1, "level": 1,
		"stats": {"hp": 999, "power": 999, "guard": 999,
			"speed": 999, "poise": 999}}
	var stat_file := FileAccess.open(
		"user://test_statroll_save.json", FileAccess.WRITE)
	stat_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"roster": [stat_creature]},
		"homestead": {"day": 1}}))
	stat_file.close()
	var gs_stat_early = GameState.new()
	var stat_early_ok: bool = \
		gs_stat_early.load_game(
			"user://test_statroll_save.json")
	stat_creature["level"] = 10
	stat_creature["stats"] = {"hp": 115, "power": 33,
		"guard": 11, "speed": 12, "poise": 73}
	stat_file = FileAccess.open(
		"user://test_statroll_save.json", FileAccess.WRITE)
	stat_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"roster": [stat_creature]},
		"homestead": {"day": 1}}))
	stat_file.close()
	var gs_stat_earned = GameState.new()
	var stat_earned_ok: bool = \
		gs_stat_earned.load_game(
			"user://test_statroll_save.json")
	var early_stats: Dictionary = \
		gs_stat_early.expedition.roster[0]["stats"]
	var earned_stats: Dictionary = \
		gs_stat_earned.expedition.roster[0]["stats"]
	check("tier 1 stats stand at the species roll",
		stat_early_ok
		and int(early_stats.get("hp", 0)) == 88
		and int(early_stats.get("power", 0)) == 24
		and int(early_stats.get("guard", 0)) == 11
		and int(early_stats.get("speed", 0)) == 12
		and int(early_stats.get("poise", 0)) == 55
		and stat_earned_ok
		and int(earned_stats.get("hp", 0)) == 115
		and int(earned_stats.get("power", 0)) == 33
		and int(earned_stats.get("speed", 0)) == 12
		and int(earned_stats.get("poise", 0)) == 73)
	gs_stat_early.free()
	gs_stat_earned.free()
	DirAccess.remove_absolute(
		"user://test_statroll_save.json")

	# Pantry meat stands at kills and hunts lived
	# (2026-12-30 watchdog): tier 1 stats stood at the
	# species roll, but raw meat loaded as named, so a
	# day 1 record naming a million meat (mangled save)
	# roasted favorites nobody killed or hunted. Meat
	# pays only from foes fielded and a hunter's rank
	# a day, so it stands at most at what the days
	# lived could have paid. A day 20 pantry honestly
	# holding fifty stands as control.
	var meat_file := FileAccess.open(
		"user://test_meatpantry_save.json", FileAccess.WRITE)
	meat_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"raw_meat": 1000000},
		"expedition": {"day": 1},
		"homestead": {"day": 1}}))
	meat_file.close()
	var gs_meat_early = GameState.new()
	var meat_early_ok: bool = \
		gs_meat_early.load_game(
			"user://test_meatpantry_save.json")
	meat_file = FileAccess.open(
		"user://test_meatpantry_save.json", FileAccess.WRITE)
	meat_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"raw_meat": 50},
		"expedition": {"day": 20},
		"homestead": {"day": 20}}))
	meat_file.close()
	var gs_meat_earned = GameState.new()
	var meat_earned_ok: bool = \
		gs_meat_earned.load_game(
			"user://test_meatpantry_save.json")
	check("pantry meat stands at kills and hunts lived",
		meat_early_ok
		and int(gs_meat_early.inventory.get(
			"raw_meat", 0)) == 86
		and meat_earned_ok
		and int(gs_meat_earned.inventory.get(
			"raw_meat", 0)) == 50)
	gs_meat_early.free()
	gs_meat_earned.free()
	DirAccess.remove_absolute(
		"user://test_meatpantry_save.json")

	# Pantry and waiting eggs stand at days laid together
	# (2026-12-30 watchdog): pantry eggs stood at days
	# laid and eggs waiting stood at three a day a hen,
	# but each bound paid the same hens in full, so a
	# day 1 record naming twelve in the pantry and
	# twelve waiting (mangled save) held twenty-four
	# eggs four hens laid at most twelve of. Waiting
	# stands, the pantry stands at what is left of
	# what the hens laid; a day 20 pantry honestly
	# holding fifty beside twelve waiting stands as
	# control.
	var full_hens: Array = []
	for i in range(4):
		full_hens.append({"egg_timer": 0.0,
			"eggs_waiting": 3})
	var eggboth_file := FileAccess.open(
		"user://test_eggboth_save.json", FileAccess.WRITE)
	eggboth_file.store_string(JSON.stringify({
		"version": 1, "inventory": {"egg": 12},
		"expedition": {"day": 1},
		"homestead": {"day": 1, "hens": full_hens}}))
	eggboth_file.close()
	var gs_eggboth_early = GameState.new()
	var eggboth_early_ok: bool = \
		gs_eggboth_early.load_game(
			"user://test_eggboth_save.json")
	eggboth_file = FileAccess.open(
		"user://test_eggboth_save.json", FileAccess.WRITE)
	eggboth_file.store_string(JSON.stringify({
		"version": 1, "inventory": {"egg": 50},
		"expedition": {"day": 20},
		"homestead": {"day": 20, "hens": full_hens}}))
	eggboth_file.close()
	var gs_eggboth_earned = GameState.new()
	var eggboth_earned_ok: bool = \
		gs_eggboth_earned.load_game(
			"user://test_eggboth_save.json")
	check("pantry and waiting eggs stand at days laid together",
		eggboth_early_ok
		and int(gs_eggboth_early.inventory.get(
			"egg", -1)) == 0
		and eggboth_earned_ok
		and int(gs_eggboth_earned.inventory.get(
			"egg", -1)) == 50)
	gs_eggboth_early.free()
	gs_eggboth_earned.free()
	DirAccess.remove_absolute(
		"user://test_eggboth_save.json")

	# Pantry timber stands at timber spent together
	# (2026-12-30 watchdog): pantry timber, nets, and
	# cleared plots each stood at timber paid in full,
	# so a day 1 record naming six wood, four fiber,
	# seven nets, and every plot cleared (mangled
	# save) spent the same timber three times: nets
	# past the starter three were crafted from it and
	# cleared ground past the starter four was paid
	# from it. Nets and cleared ground stand, the
	# pantry stands at what is left of what was paid;
	# a day 20 pantry honestly holding fifty of each
	# beside seven nets and a cleared field stands
	# as control.
	var timberboth_plots: Array = []
	for i in range(16):
		timberboth_plots.append({"state": "bare",
			"crop": "", "growth": 0.0,
			"watered": false, "unlocked": true})
	var timberboth_file := FileAccess.open(
		"user://test_timberboth_save.json",
		FileAccess.WRITE)
	timberboth_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wood": 6, "fiber": 4,
			"net": 7},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"plots": timberboth_plots}}))
	timberboth_file.close()
	var gs_timberboth_early = GameState.new()
	var timberboth_early_ok: bool = \
		gs_timberboth_early.load_game(
			"user://test_timberboth_save.json")
	timberboth_file = FileAccess.open(
		"user://test_timberboth_save.json",
		FileAccess.WRITE)
	timberboth_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wood": 50, "fiber": 50,
			"net": 7},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"plots": timberboth_plots}}))
	timberboth_file.close()
	var gs_timberboth_earned = GameState.new()
	var timberboth_earned_ok: bool = \
		gs_timberboth_earned.load_game(
			"user://test_timberboth_save.json")
	check("pantry timber stands at timber spent together",
		timberboth_early_ok
		and int(gs_timberboth_early.inventory.get(
			"wood", -1)) == 0
		and int(gs_timberboth_early.inventory.get(
			"fiber", -1)) == 0
		and int(gs_timberboth_early.inventory.get(
			"net", -1)) == 7
		and timberboth_earned_ok
		and int(gs_timberboth_earned.inventory.get(
			"wood", -1)) == 50
		and int(gs_timberboth_earned.inventory.get(
			"fiber", -1)) == 50)
	gs_timberboth_early.free()
	gs_timberboth_earned.free()
	DirAccess.remove_absolute(
		"user://test_timberboth_save.json")

	# Pantry eggs stand at eggs cooked together
	# (2026-12-30 watchdog): pantry and waiting eggs
	# stood at days laid together, but eggs already
	# cooked into held meals and spent into the oven
	# queue drew the same hens again, so a day 1
	# record naming twelve pantry eggs beside four
	# omelets, two elixirs, and an omelet queued
	# (mangled save) held twenty-four eggs four hens
	# laid at most twelve of. Cooked and queued stand,
	# the pantry stands at what is left of what the
	# hens laid; a day 20 pantry honestly holding
	# fifty beside the same cooking stands as control.
	var eggcooked_stations := {"oven": {
		"queue": ["omelet"], "progress": 0.0}}
	var eggcooked_file := FileAccess.open(
		"user://test_eggcooked_save.json",
		FileAccess.WRITE)
	eggcooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 12, "omelet": 4,
			"elixir": 2},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"stations": eggcooked_stations}}))
	eggcooked_file.close()
	var gs_eggcooked_early = GameState.new()
	var eggcooked_early_ok: bool = \
		gs_eggcooked_early.load_game(
			"user://test_eggcooked_save.json")
	eggcooked_file = FileAccess.open(
		"user://test_eggcooked_save.json",
		FileAccess.WRITE)
	eggcooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 50, "omelet": 4,
			"elixir": 2},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"stations": eggcooked_stations}}))
	eggcooked_file.close()
	var gs_eggcooked_earned = GameState.new()
	var eggcooked_earned_ok: bool = \
		gs_eggcooked_earned.load_game(
			"user://test_eggcooked_save.json")
	check("pantry eggs stand at eggs cooked together",
		eggcooked_early_ok
		and int(gs_eggcooked_early.inventory.get(
			"egg", -1)) == 0
		and int(gs_eggcooked_early.inventory.get(
			"omelet", -1)) == 4
		and int(gs_eggcooked_early.inventory.get(
			"elixir", -1)) == 2
		and gs_eggcooked_early.homestead
			.stations["oven"]["queue"].size() == 1
		and eggcooked_earned_ok
		and int(gs_eggcooked_earned.inventory.get(
			"egg", -1)) == 50)
	gs_eggcooked_early.free()
	gs_eggcooked_earned.free()
	DirAccess.remove_absolute(
		"user://test_eggcooked_save.json")

	# Pantry flour stands at flour baked together
	# (2026-12-30 watchdog): pantry eggs stood at eggs
	# cooked together, but flour already baked into
	# held bread and spent into the oven queue drew
	# the same mill again, so a day 1 record naming
	# twenty-four flour beside eight bread and four
	# bread queued (mangled save) held thirty-six
	# flour the one mill ground at most twenty-four
	# of. Baked and queued stand, the pantry stands
	# at what is left of what the mill ground; a day
	# 20 pantry honestly holding fifty beside the
	# same baking stands as control.
	var flourbaked_stations := {"oven": {
		"queue": ["bread", "bread", "bread",
			"bread"], "progress": 0.0}}
	var flourbaked_file := FileAccess.open(
		"user://test_flourbaked_save.json",
		FileAccess.WRITE)
	flourbaked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"flour": 24, "bread": 8},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"stations": flourbaked_stations}}))
	flourbaked_file.close()
	var gs_flourbaked_early = GameState.new()
	var flourbaked_early_ok: bool = \
		gs_flourbaked_early.load_game(
			"user://test_flourbaked_save.json")
	flourbaked_file = FileAccess.open(
		"user://test_flourbaked_save.json",
		FileAccess.WRITE)
	flourbaked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"flour": 50, "bread": 8},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"stations": flourbaked_stations}}))
	flourbaked_file.close()
	var gs_flourbaked_earned = GameState.new()
	var flourbaked_earned_ok: bool = \
		gs_flourbaked_earned.load_game(
			"user://test_flourbaked_save.json")
	check("pantry flour stands at flour baked together",
		flourbaked_early_ok
		and int(gs_flourbaked_early.inventory.get(
			"flour", -1)) == 12
		and int(gs_flourbaked_early.inventory.get(
			"bread", -1)) == 8
		and gs_flourbaked_early.homestead
			.stations["oven"]["queue"].size() == 4
		and flourbaked_earned_ok
		and int(gs_flourbaked_earned.inventory.get(
			"flour", -1)) == 50)
	gs_flourbaked_early.free()
	gs_flourbaked_earned.free()
	DirAccess.remove_absolute(
		"user://test_flourbaked_save.json")

	# Pantry wheat stands at wheat milled together
	# (2026-12-30 watchdog): pantry flour stood at
	# flour baked together, but wheat already milled
	# into held flour, baked into held bread, and
	# spent into both queues drew the same harvest
	# again, so a day 1 record naming thirty-two
	# wheat beside twelve flour, eight bread, four
	# bread queued, and four flour queued (mangled
	# save) held sixty wheat sixteen plots harvested
	# at most thirty-two of. Milling and queueing
	# spend wheat at the tap, read off the recipes;
	# the flour and baking stand, and the pantry
	# stands at what is left of the harvest; a day
	# 20 pantry honestly holding fifty beside the
	# same milling stands as control.
	var wheatmilled_stations := {
		"mill": {"queue": ["flour", "flour", "flour",
			"flour"], "progress": 0.0},
		"oven": {"queue": ["bread", "bread", "bread",
			"bread"], "progress": 0.0}}
	var wheatmilled_file := FileAccess.open(
		"user://test_wheatmilled_save.json",
		FileAccess.WRITE)
	wheatmilled_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat": 32, "flour": 12,
			"bread": 8},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"stations": wheatmilled_stations}}))
	wheatmilled_file.close()
	var gs_wheatmilled_early = GameState.new()
	var wheatmilled_early_ok: bool = \
		gs_wheatmilled_early.load_game(
			"user://test_wheatmilled_save.json")
	wheatmilled_file = FileAccess.open(
		"user://test_wheatmilled_save.json",
		FileAccess.WRITE)
	wheatmilled_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat": 50, "flour": 12,
			"bread": 8},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"stations": wheatmilled_stations}}))
	wheatmilled_file.close()
	var gs_wheatmilled_earned = GameState.new()
	var wheatmilled_earned_ok: bool = \
		gs_wheatmilled_earned.load_game(
			"user://test_wheatmilled_save.json")
	check("pantry wheat stands at wheat milled together",
		wheatmilled_early_ok
		and int(gs_wheatmilled_early.inventory.get(
			"wheat", -1)) == 8
		and int(gs_wheatmilled_early.inventory.get(
			"flour", -1)) == 8
		and int(gs_wheatmilled_early.inventory.get(
			"bread", -1)) == 8
		and gs_wheatmilled_early.homestead
			.stations["mill"]["queue"].size() == 4
		and gs_wheatmilled_early.homestead
			.stations["oven"]["queue"].size() == 4
		and wheatmilled_earned_ok
		and int(gs_wheatmilled_earned.inventory.get(
			"wheat", -1)) == 50)
	gs_wheatmilled_early.free()
	gs_wheatmilled_earned.free()
	DirAccess.remove_absolute(
		"user://test_wheatmilled_save.json")

	# Pantry turnips stand at turnips cooked together
	# (2026-12-30 watchdog): pantry wheat stood at
	# wheat milled together, but turnips already
	# cooked into held stew and elixir and spent into
	# the oven queue drew the same harvest again, so
	# a day 1 record naming thirty-two turnips beside
	# eight stew, four elixirs, and two stew queued
	# (mangled save) held fifty-six turnips sixteen
	# plots harvested at most thirty-two of. Queueing
	# spends its inputs at the tap, so cooked and
	# queued turnips are harvested turnips already
	# spent, read off the recipes; they stand, and
	# the pantry stands at what is left of the
	# harvest; a day 20 pantry honestly holding fifty
	# beside the same cooking stands as control.
	var turnipcooked_stations := {"oven": {
		"queue": ["turnip_stew", "turnip_stew"],
		"progress": 0.0}}
	var turnipcooked_file := FileAccess.open(
		"user://test_turnipcooked_save.json",
		FileAccess.WRITE)
	turnipcooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"turnip": 32, "turnip_stew": 8,
			"elixir": 4},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"stations": turnipcooked_stations}}))
	turnipcooked_file.close()
	var gs_turnipcooked_early = GameState.new()
	var turnipcooked_early_ok: bool = \
		gs_turnipcooked_early.load_game(
			"user://test_turnipcooked_save.json")
	turnipcooked_file = FileAccess.open(
		"user://test_turnipcooked_save.json",
		FileAccess.WRITE)
	turnipcooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"turnip": 50, "turnip_stew": 8,
			"elixir": 4},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"stations": turnipcooked_stations}}))
	turnipcooked_file.close()
	var gs_turnipcooked_earned = GameState.new()
	var turnipcooked_earned_ok: bool = \
		gs_turnipcooked_earned.load_game(
			"user://test_turnipcooked_save.json")
	# Stale pin restated 2026-12-31: the day 1 record
	# held twelve meals beside two queued, fourteen
	# bakes of the twelve paid, so held meals now
	# stand at ten (elixir 2) under meals eaten
	# together, and cooked turnips stand off the
	# meals that stand, so its turnips stand at ten
	# of the thirty-two harvested, not eight charged
	# against elixirs the heal removed.
	check("pantry turnips stand at turnips cooked together",
		turnipcooked_early_ok
		and int(gs_turnipcooked_early.inventory.get(
			"turnip", -1)) == 10
		and int(gs_turnipcooked_early.inventory.get(
			"turnip_stew", -1)) == 8
		and int(gs_turnipcooked_early.inventory.get(
			"elixir", -1)) == 2
		and gs_turnipcooked_early.homestead
			.stations["oven"]["queue"].size() == 2
		and turnipcooked_earned_ok
		and int(gs_turnipcooked_earned.inventory.get(
			"turnip", -1)) == 50)
	gs_turnipcooked_early.free()
	gs_turnipcooked_earned.free()
	DirAccess.remove_absolute(
		"user://test_turnipcooked_save.json")

	# Pantry ember peppers stand at peppers cooked
	# together (2026-12-30 watchdog): pantry turnips
	# stood at turnips cooked together, but peppers
	# already cooked into held skewers and spent into
	# the oven queue drew the same harvest again, so
	# a day 1 record naming sixteen peppers beside
	# eight skewers and two skewers queued (mangled
	# save) held twenty-six peppers sixteen plots
	# harvested at most sixteen of. Queueing spends
	# its inputs at the tap, so cooked and queued
	# peppers are harvested peppers already spent,
	# read off the recipes; they stand, and the
	# pantry stands at what is left of the harvest;
	# a day 20 pantry honestly holding fifty beside
	# the same cooking stands as control.
	var peppercooked_stations := {"oven": {
		"queue": ["ember_pepper_skewer",
			"ember_pepper_skewer"], "progress": 0.0}}
	var peppercooked_file := FileAccess.open(
		"user://test_peppercooked_save.json",
		FileAccess.WRITE)
	peppercooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper": 16,
			"ember_pepper_skewer": 8},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"stations": peppercooked_stations}}))
	peppercooked_file.close()
	var gs_peppercooked_early = GameState.new()
	var peppercooked_early_ok: bool = \
		gs_peppercooked_early.load_game(
			"user://test_peppercooked_save.json")
	peppercooked_file = FileAccess.open(
		"user://test_peppercooked_save.json",
		FileAccess.WRITE)
	peppercooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper": 50,
			"ember_pepper_skewer": 8},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"stations": peppercooked_stations}}))
	peppercooked_file.close()
	var gs_peppercooked_earned = GameState.new()
	var peppercooked_earned_ok: bool = \
		gs_peppercooked_earned.load_game(
			"user://test_peppercooked_save.json")
	check("pantry ember peppers stand at peppers cooked together",
		peppercooked_early_ok
		and int(gs_peppercooked_early.inventory.get(
			"ember_pepper", -1)) == 6
		and int(gs_peppercooked_early.inventory.get(
			"ember_pepper_skewer", -1)) == 8
		and gs_peppercooked_early.homestead
			.stations["oven"]["queue"].size() == 2
		and peppercooked_earned_ok
		and int(gs_peppercooked_earned.inventory.get(
			"ember_pepper", -1)) == 50)
	gs_peppercooked_early.free()
	gs_peppercooked_earned.free()
	DirAccess.remove_absolute(
		"user://test_peppercooked_save.json")

	# Pantry meat stands at meat cooked together
	# (2026-12-30 watchdog): pantry ember peppers
	# stood at peppers cooked together, but meat
	# already cooked into held roast and skewers and
	# spent into the oven queue drew the same kills
	# and hunts again, so a day 1 record naming
	# eighty-six raw meat beside six roast, four
	# skewers, and two roast queued (mangled save)
	# held ninety-eight meat kills and hunts paid
	# at most eighty-six of. Queueing spends its
	# inputs at the tap, so cooked and queued meat
	# is killed and hunted meat already spent, read
	# off the recipes; it stands, and the pantry
	# stands at what is left; a day 20 pantry
	# honestly holding fifty beside the same cooking
	# stands as control.
	var meatcooked_stations := {"oven": {
		"queue": ["roast_meat", "roast_meat"],
		"progress": 0.0}}
	var meatcooked_file := FileAccess.open(
		"user://test_meatcooked_save.json",
		FileAccess.WRITE)
	meatcooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"raw_meat": 86,
			"roast_meat": 6,
			"ember_pepper_skewer": 4},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"stations": meatcooked_stations}}))
	meatcooked_file.close()
	var gs_meatcooked_early = GameState.new()
	var meatcooked_early_ok: bool = \
		gs_meatcooked_early.load_game(
			"user://test_meatcooked_save.json")
	meatcooked_file = FileAccess.open(
		"user://test_meatcooked_save.json",
		FileAccess.WRITE)
	meatcooked_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"raw_meat": 50,
			"roast_meat": 6,
			"ember_pepper_skewer": 4},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"stations": meatcooked_stations}}))
	meatcooked_file.close()
	var gs_meatcooked_earned = GameState.new()
	var meatcooked_earned_ok: bool = \
		gs_meatcooked_earned.load_game(
			"user://test_meatcooked_save.json")
	check("pantry meat stands at meat cooked together",
		meatcooked_early_ok
		and int(gs_meatcooked_early.inventory.get(
			"raw_meat", -1)) == 74
		and int(gs_meatcooked_early.inventory.get(
			"roast_meat", -1)) == 6
		and int(gs_meatcooked_early.inventory.get(
			"ember_pepper_skewer", -1)) == 4
		and gs_meatcooked_early.homestead
			.stations["oven"]["queue"].size() == 2
		and meatcooked_earned_ok
		and int(gs_meatcooked_earned.inventory.get(
			"raw_meat", -1)) == 50)
	gs_meatcooked_early.free()
	gs_meatcooked_earned.free()
	DirAccess.remove_absolute(
		"user://test_meatcooked_save.json")

	# Pantry cores and catalysts stand at cores and
	# catalysts spent together (2026-12-30 watchdog):
	# pantry meat stood at meat cooked together, but
	# Heirloom Cores and Pristine Catalysts stood at
	# what was ever paid in full, so a day 12 record
	# naming three Cores and two Catalysts beside
	# three distinct Forbidden signatures and a tier
	# 4 (mangled save) spent the same relics twice.
	# First obtain of each Forbidden signature costs
	# a Core (a carried signature waives the next),
	# and the first tier 4 costs a Catalyst (a tier
	# 4 graft pays none), so the pantry stands at
	# what is left of what was paid; the creatures
	# stand, and a record with wins to spare holding
	# less than what is left stands as control.
	var relicspent_roster := [
		{"id": "furnace4", "name": "Furnace",
			"dominant": "kiln", "second": "fang",
			"tier": 4},
		{"id": "seedstorm", "name": "Seedstorm",
			"dominant": "briar", "second": "gale",
			"tier": 2},
		{"id": "furnace2", "name": "Ember",
			"dominant": "kiln", "second": "fang",
			"tier": 2}]
	var relicspent_codex := [
		{"id": "tarpit", "name": "Tar Pit",
			"dominant": "mire", "second": "shell",
			"tier": 2, "bond": 3},
		{"id": "plainparent", "name": "Plain",
			"dominant": "kiln", "second": "briar",
			"tier": 2, "bond": 3}]
	var relicspent_nodes := [
		{"id": "stronghold_swarm", "claimed": true},
		{"id": "stronghold_wall", "claimed": true}]
	var relicspent_file := FileAccess.open(
		"user://test_relicspent_save.json",
		FileAccess.WRITE)
	relicspent_file.store_string(JSON.stringify({
		"version": 1, "codex": relicspent_codex,
		"inventory": {"heirloom_core": 3,
			"pristine_catalyst": 2},
		"expedition": {"day": 12,
			"ascension_wins": 2,
			"nodes": relicspent_nodes,
			"roster": relicspent_roster},
		"homestead": {"day": 12}}))
	relicspent_file.close()
	var gs_relicspent_early = GameState.new()
	var relicspent_early_ok: bool = \
		gs_relicspent_early.load_game(
			"user://test_relicspent_save.json")
	relicspent_file = FileAccess.open(
		"user://test_relicspent_save.json",
		FileAccess.WRITE)
	relicspent_file.store_string(JSON.stringify({
		"version": 1, "codex": relicspent_codex,
		"inventory": {"heirloom_core": 3,
			"pristine_catalyst": 2},
		"expedition": {"day": 12,
			"ascension_wins": 5,
			"nodes": relicspent_nodes,
			"roster": relicspent_roster},
		"homestead": {"day": 12}}))
	relicspent_file.close()
	var gs_relicspent_earned = GameState.new()
	var relicspent_earned_ok: bool = \
		gs_relicspent_earned.load_game(
			"user://test_relicspent_save.json")
	check("pantry cores and catalysts stand at relics spent together",
		relicspent_early_ok
		and int(gs_relicspent_early.inventory.get(
			"heirloom_core", -1)) == 0
		and int(gs_relicspent_early.inventory.get(
			"pristine_catalyst", -1)) == 1
		and gs_relicspent_early.roster().size() == 3
		and gs_relicspent_early.codex.size() == 2
		and relicspent_earned_ok
		and int(gs_relicspent_earned.inventory.get(
			"heirloom_core", -1)) == 3
		and int(gs_relicspent_earned.inventory.get(
			"pristine_catalyst", -1)) == 2)
	gs_relicspent_early.free()
	gs_relicspent_earned.free()
	DirAccess.remove_absolute(
		"user://test_relicspent_save.json")

	# Pantry seeds stand at seeds sown together
	# (2026-12-30 watchdog): pantry cores and
	# catalysts stood at relics spent together, but
	# pantry seeds stood at harvests lived in full
	# beside the field, so a day 1 record naming
	# twenty-eight wheat seed, twenty turnip seed,
	# and ten ember seed beside two wheat, a turnip,
	# and an ember already growing (mangled save)
	# held the sown seeds twice. Sowing spends the
	# seed at the tap and it stands in the ground
	# until harvest returns it, so the field stands
	# and the pantry stands at what is left of what
	# was paid; a day 20 pantry honestly holding a
	# hundred of each beside the same field stands
	# as control.
	var seedsown_plots := [
		{"state": "growing", "crop": "wheat",
			"growth": 0.0, "watered": true,
			"unlocked": true},
		{"state": "growing", "crop": "wheat",
			"growth": 0.0, "watered": true,
			"unlocked": true},
		{"state": "growing", "crop": "turnip",
			"growth": 0.0, "watered": true,
			"unlocked": true},
		{"state": "growing", "crop": "ember_pepper",
			"growth": 0.0, "watered": true,
			"unlocked": true}]
	var seedsown_file := FileAccess.open(
		"user://test_seedsown_save.json",
		FileAccess.WRITE)
	seedsown_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat_seed": 28,
			"turnip_seed": 20,
			"ember_pepper_seed": 10},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"plots": seedsown_plots}}))
	seedsown_file.close()
	var gs_seedsown_early = GameState.new()
	var seedsown_early_ok: bool = \
		gs_seedsown_early.load_game(
			"user://test_seedsown_save.json")
	seedsown_file = FileAccess.open(
		"user://test_seedsown_save.json",
		FileAccess.WRITE)
	seedsown_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat_seed": 100,
			"turnip_seed": 100,
			"ember_pepper_seed": 100},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"plots": seedsown_plots}}))
	seedsown_file.close()
	var gs_seedsown_earned = GameState.new()
	var seedsown_earned_ok: bool = \
		gs_seedsown_earned.load_game(
			"user://test_seedsown_save.json")
	check("pantry seeds stand at seeds sown together",
		seedsown_early_ok
		and int(gs_seedsown_early.inventory.get(
			"wheat_seed", -1)) == 26
		and int(gs_seedsown_early.inventory.get(
			"turnip_seed", -1)) == 19
		and int(gs_seedsown_early.inventory.get(
			"ember_pepper_seed", -1)) == 9
		and String(gs_seedsown_early.homestead
			.plots[3]["state"]) == "growing"
		and seedsown_earned_ok
		and int(gs_seedsown_earned.inventory.get(
			"wheat_seed", -1)) == 100
		and int(gs_seedsown_earned.inventory.get(
			"turnip_seed", -1)) == 100
		and int(gs_seedsown_earned.inventory.get(
			"ember_pepper_seed", -1)) == 100)
	gs_seedsown_early.free()
	gs_seedsown_earned.free()
	DirAccess.remove_absolute(
		"user://test_seedsown_save.json")

	# Pantry nets stand at nets thrown together
	# (2026-12-30 watchdog): pantry seeds stood at
	# seeds sown together, but pantry nets stood at
	# timber paid in full beside the roster, so a
	# day 1 record naming seven nets beside four
	# creatures (mangled save) held the thrown nets
	# twice. Every capture past the starter spends a
	# thrown net and every fusion shrinks the roster
	# by one, so roster past the starter plus half
	# the codex is nets already thrown (failed throws
	# only raise it); the creatures stand and the
	# pantry stands at what is left of what was
	# paid. A day 20 pantry honestly holding seven
	# beside the same roster stands as control.
	var netthrown_roster := [
		{"id": "starter", "name": "Ember Pup",
			"dominant": "kiln", "tier": 1},
		{"id": "caught1", "name": "Briar Cub",
			"dominant": "briar", "tier": 1},
		{"id": "caught2", "name": "Gale Kit",
			"dominant": "gale", "tier": 1},
		{"id": "caught3", "name": "Mire Pup",
			"dominant": "mire", "tier": 1}]
	var netthrown_file := FileAccess.open(
		"user://test_netthrown_save.json",
		FileAccess.WRITE)
	netthrown_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"net": 7},
		"expedition": {"day": 1,
			"roster": netthrown_roster},
		"homestead": {"day": 1}}))
	netthrown_file.close()
	var gs_netthrown_early = GameState.new()
	var netthrown_early_ok: bool = \
		gs_netthrown_early.load_game(
			"user://test_netthrown_save.json")
	netthrown_file = FileAccess.open(
		"user://test_netthrown_save.json",
		FileAccess.WRITE)
	netthrown_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"net": 7},
		"expedition": {"day": 20,
			"roster": netthrown_roster},
		"homestead": {"day": 20}}))
	netthrown_file.close()
	var gs_netthrown_earned = GameState.new()
	var netthrown_earned_ok: bool = \
		gs_netthrown_earned.load_game(
			"user://test_netthrown_save.json")
	check("pantry nets stand at nets thrown together",
		netthrown_early_ok
		and int(gs_netthrown_early.inventory.get(
			"net", -1)) == 4
		and gs_netthrown_early.roster().size() == 4
		and netthrown_earned_ok
		and int(gs_netthrown_earned.inventory.get(
			"net", -1)) == 7)
	gs_netthrown_early.free()
	gs_netthrown_earned.free()
	DirAccess.remove_absolute(
		"user://test_netthrown_save.json")


	# Pantry timber stands at timber thrown together
	# (2026-12-30 watchdog): pantry nets stood at
	# nets thrown together, but pantry timber stood
	# at held nets only, so a day 1 record naming
	# six wood, four fiber, and four nets beside
	# four creatures (mangled save) held the timber
	# the thrown nets were crafted from twice.
	# Held plus thrown past the starter three is
	# nets crafted, a wood and a fiber apiece; the
	# creatures and nets stand and the pantry
	# stands at what is left of what was paid. A
	# day 20 pantry honestly holding fifty of each
	# beside the same nets and roster stands as
	# control.
	var timberthrown_file := FileAccess.open(
		"user://test_timberthrown_save.json",
		FileAccess.WRITE)
	timberthrown_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wood": 6, "fiber": 4,
			"net": 4},
		"expedition": {"day": 1,
			"roster": netthrown_roster},
		"homestead": {"day": 1}}))
	timberthrown_file.close()
	var gs_timberthrown_early = GameState.new()
	var timberthrown_early_ok: bool = \
		gs_timberthrown_early.load_game(
			"user://test_timberthrown_save.json")
	timberthrown_file = FileAccess.open(
		"user://test_timberthrown_save.json",
		FileAccess.WRITE)
	timberthrown_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wood": 50, "fiber": 50,
			"net": 4},
		"expedition": {"day": 20,
			"roster": netthrown_roster},
		"homestead": {"day": 20}}))
	timberthrown_file.close()
	var gs_timberthrown_earned = GameState.new()
	var timberthrown_earned_ok: bool = \
		gs_timberthrown_earned.load_game(
			"user://test_timberthrown_save.json")
	check("pantry timber stands at timber thrown together",
		timberthrown_early_ok
		and int(gs_timberthrown_early.inventory.get(
			"wood", -1)) == 2
		and int(gs_timberthrown_early.inventory.get(
			"fiber", -1)) == 0
		and int(gs_timberthrown_early.inventory.get(
			"net", -1)) == 4
		and gs_timberthrown_early.roster().size() == 4
		and timberthrown_earned_ok
		and int(gs_timberthrown_earned.inventory.get(
			"wood", -1)) == 50
		and int(gs_timberthrown_earned.inventory.get(
			"fiber", -1)) == 50)
	gs_timberthrown_early.free()
	gs_timberthrown_earned.free()
	DirAccess.remove_absolute(
		"user://test_timberthrown_save.json")

	# Cleared plots stand at timber crafted together
	# (2026-12-30 watchdog): pantry timber stood at
	# timber thrown together, but cleared ground stood
	# at wood paid in full beside the nets, so a day 1
	# record naming seven nets and three plots cleared
	# past the starter (mangled save) spent ten wood
	# of the six ever paid. Nets past the starter were
	# crafted from a wood apiece, thrown included, so
	# cleared ground stands at what wood is left; the
	# nets stand. A day 20 record honestly holding the
	# same nets and ground stands as control.
	var clearedcrafted_plots := []
	for i in range(7):
		clearedcrafted_plots.append(
			{"state": "bare", "crop": "",
				"growth": 0.0, "watered": false,
				"unlocked": true})
	var clearedcrafted_file := FileAccess.open(
		"user://test_clearedcrafted_save.json",
		FileAccess.WRITE)
	clearedcrafted_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"net": 7},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"plots": clearedcrafted_plots}}))
	clearedcrafted_file.close()
	var gs_clearedcrafted_early = GameState.new()
	var clearedcrafted_early_ok: bool = \
		gs_clearedcrafted_early.load_game(
			"user://test_clearedcrafted_save.json")
	clearedcrafted_file = FileAccess.open(
		"user://test_clearedcrafted_save.json",
		FileAccess.WRITE)
	clearedcrafted_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"net": 7},
		"expedition": {"day": 20},
		"homestead": {"day": 20,
			"plots": clearedcrafted_plots}}))
	clearedcrafted_file.close()
	var gs_clearedcrafted_earned = GameState.new()
	var clearedcrafted_earned_ok: bool = \
		gs_clearedcrafted_earned.load_game(
			"user://test_clearedcrafted_save.json")
	check("cleared plots stand at timber crafted together",
		clearedcrafted_early_ok
		and int(gs_clearedcrafted_early.inventory.get(
			"net", -1)) == 7
		and bool(gs_clearedcrafted_early.homestead
			.plots[4].get("unlocked", false))
		and not bool(gs_clearedcrafted_early.homestead
			.plots[5].get("unlocked", false))
		and not bool(gs_clearedcrafted_early.homestead
			.plots[6].get("unlocked", false))
		and clearedcrafted_earned_ok
		and bool(gs_clearedcrafted_earned.homestead
			.plots[6].get("unlocked", false)))
	gs_clearedcrafted_early.free()
	gs_clearedcrafted_earned.free()
	DirAccess.remove_absolute(
		"user://test_clearedcrafted_save.json")

	# Fused stats stand at generations lived
	# (2026-12-30 watchdog): tier 1 stats stood at
	# the species roll, but a fused record's stats
	# loaded as named up to four times base, so a
	# day 4 tier 2 (mangled save) fought at an
	# elder's strength one generation in. A fusion
	# needs two full-bond parents, three nights a
	# generation, so generations lived bound the
	# compounding: species roll, nine levels a
	# parent, a fifth a tier up, speed never. A
	# day 20 tier 2 honestly holding the same
	# numbers stands as control.
	var fused_creature := {"id": "fused_1",
		"name": "Fen Snail", "dominant": "mire",
		"second": "shell", "species": "Fen Snail",
		"tier": 2, "level": 1, "bond": 0,
		"stats": {"hp": 999, "power": 999,
			"guard": 999, "speed": 999,
			"poise": 999}}
	var fused_file := FileAccess.open(
		"user://test_fusedstats_save.json",
		FileAccess.WRITE)
	fused_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4,
			"roster": [fused_creature]},
		"homestead": {"day": 4}}))
	fused_file.close()
	var gs_fused_early = GameState.new()
	var fused_early_ok: bool = \
		gs_fused_early.load_game(
			"user://test_fusedstats_save.json")
	fused_file = FileAccess.open(
		"user://test_fusedstats_save.json",
		FileAccess.WRITE)
	fused_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 20,
			"roster": [fused_creature]},
		"homestead": {"day": 20}}))
	fused_file.close()
	var gs_fused_earned = GameState.new()
	var fused_earned_ok: bool = \
		gs_fused_earned.load_game(
			"user://test_fusedstats_save.json")
	var fused_early_stats: Dictionary = \
		gs_fused_early.expedition.roster[0]["stats"]
	var fused_earned_stats: Dictionary = \
		gs_fused_earned.expedition.roster[0]["stats"]
	check("fused stats stand at generations lived",
		fused_early_ok
		and int(fused_early_stats.get("hp", 0)) == 159
		and int(fused_early_stats.get("power", 0)) == 58
		and int(fused_early_stats.get("guard", 0)) == 28
		and int(fused_early_stats.get("speed", 0)) == 12
		and int(fused_early_stats.get("poise", 0)) == 104
		and fused_earned_ok
		and int(fused_earned_stats.get("hp", 0)) == 268
		and int(fused_earned_stats.get("power", 0)) == 96
		and int(fused_earned_stats.get("speed", 0)) == 12)
	gs_fused_early.free()
	gs_fused_earned.free()
	DirAccess.remove_absolute(
		"user://test_fusedstats_save.json")

	# Move stands at road marched together
	# (2026-12-30 watchdog): the road stood at days
	# marched and move_left at the day's grant, but
	# each paid the same march in full, so a day 1
	# record naming the warband at the farmstead
	# with a full thirty move (mangled save) marched
	# twenty-two hexes and kept the whole purse.
	# Every hex costs at least one and end_day is
	# the only refill, so move left stands at most
	# at the march the days paid less the ground
	# from home; a day 2 warband honestly holding
	# the same ground and purse stands as control.
	var move_file := FileAccess.open(
		"user://test_roadmarched_save.json",
		FileAccess.WRITE)
	move_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"warband_pos": {"__v2i": [30, 100]},
			"move_left": 30},
		"homestead": {"day": 1}}))
	move_file.close()
	var gs_move_early = GameState.new()
	var move_early_ok: bool = \
		gs_move_early.load_game(
			"user://test_roadmarched_save.json")
	move_file = FileAccess.open(
		"user://test_roadmarched_save.json",
		FileAccess.WRITE)
	move_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2,
			"warband_pos": {"__v2i": [30, 100]},
			"move_left": 30},
		"homestead": {"day": 2}}))
	move_file.close()
	var gs_move_earned = GameState.new()
	var move_earned_ok: bool = \
		gs_move_earned.load_game(
			"user://test_roadmarched_save.json")
	check("move stands at road marched together",
		move_early_ok
		and gs_move_early.expedition.warband_pos \
			== Vector2i(30, 100)
		and gs_move_early.expedition.move_left == 8
		and move_earned_ok
		and gs_move_earned.expedition.move_left == 30)
	gs_move_early.free()
	gs_move_earned.free()
	DirAccess.remove_absolute(
		"user://test_roadmarched_save.json")


	# Taken caches stand at steps marched together
	# (2026-12-30 watchdog): taken stood at days
	# marched by distance, but each cache inside
	# that reach stood taken in full, so a day 1
	# record naming forty caches taken (mangled
	# save) emptied forty hexes and paid the timber
	# bound for all of them on thirty move. A cache
	# pays only stepped on and every hex costs at
	# least one, so taken stands at most at the
	# steps the days paid, nearest ground standing;
	# a day 5 record honestly naming the same forty
	# stands as control. Stale pin restated
	# 2026-12-31: the tree bound now holds with no
	# claim too, so day 1 keeps the eleven caches
	# its road reaches, not thirty by count, and
	# the forty stand day 5, not day 2.
	var steps_probe = GameState.new()
	steps_probe.new_game()
	var named_steps := {}
	for cx in range(0, 61):
		for cy in range(60, 141):
			if named_steps.size() >= 40:
				continue
			var cell := Vector2i(cx, cy)
			if steps_probe.expedition.cache_at(cell) != "" \
					and steps_probe.expedition \
						._hex_distance(Vector2i(8, 100),
							cell) <= 30:
				named_steps["%d,%d" % [cx, cy]] = true
	steps_probe.free()
	var steps_file := FileAccess.open(
		"user://test_cachesteps_save.json",
		FileAccess.WRITE)
	steps_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"caches_taken": named_steps},
		"homestead": {"day": 1}}))
	steps_file.close()
	var gs_steps_early = GameState.new()
	var steps_early_ok: bool = \
		gs_steps_early.load_game(
			"user://test_cachesteps_save.json")
	steps_file = FileAccess.open(
		"user://test_cachesteps_save.json",
		FileAccess.WRITE)
	steps_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 5,
			"caches_taken": named_steps},
		"homestead": {"day": 5}}))
	steps_file.close()
	var gs_steps_earned = GameState.new()
	var steps_earned_ok: bool = \
		gs_steps_earned.load_game(
			"user://test_cachesteps_save.json")
	check("taken caches stand at steps marched together",
		named_steps.size() == 40
		and steps_early_ok
		and gs_steps_early.expedition \
			.caches_taken.size() == 11
		and steps_earned_ok
		and gs_steps_earned.expedition \
			.caches_taken.size() == 40)
	gs_steps_early.free()
	gs_steps_earned.free()
	DirAccess.remove_absolute(
		"user://test_cachesteps_save.json")

	# Explored stands at steps marched together
	# (2026-12-30 watchdog): fog stood at days
	# marched by distance, but every hex inside that
	# reach stood explored in full, so a day 1 record
	# naming the whole disc to the fog bound
	# (mangled save) lifted fog over ground no march
	# ever neared. Fog lifts only around hexes
	# stepped on, a day marches MOVE_PER_DAY, and
	# one reveal disc holds at most sixty-one hexes,
	# so explored stands at most at a disc a step
	# plus home, nearest ground and the ground under
	# the warband standing; a day 2 record honestly
	# naming the same disc stands as control.
	var fog_probe_disc = GameState.new()
	fog_probe_disc.new_game()
	var named_fog_disc := {}
	for fx in range(0, 200):
		for fy in range(0, 200):
			if fog_probe_disc.expedition._hex_distance(
					Vector2i(8, 100),
					Vector2i(fx, fy)) <= 34:
				named_fog_disc["%d,%d" % [fx, fy]] = true
	fog_probe_disc.free()
	var fogdisc_file := FileAccess.open(
		"user://test_fogsteps_save.json",
		FileAccess.WRITE)
	fogdisc_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1,
			"explored": named_fog_disc},
		"homestead": {"day": 1}}))
	fogdisc_file.close()
	var gs_fog_early_disc = GameState.new()
	var fog_early_ok_disc: bool = \
		gs_fog_early_disc.load_game(
			"user://test_fogsteps_save.json")
	fogdisc_file = FileAccess.open(
		"user://test_fogsteps_save.json",
		FileAccess.WRITE)
	fogdisc_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2,
			"explored": named_fog_disc},
		"homestead": {"day": 2}}))
	fogdisc_file.close()
	var gs_fog_earned_disc = GameState.new()
	var fog_earned_ok_disc: bool = \
		gs_fog_earned_disc.load_game(
			"user://test_fogsteps_save.json")
	check("explored stands at steps marched together",
		named_fog_disc.size() == 2355
		and fog_early_ok_disc
		and gs_fog_early_disc.expedition.explored.size() \
			== 1891
		and gs_fog_early_disc.expedition.is_explored(
			Vector2i(8, 100))
		and fog_earned_ok_disc
		and gs_fog_earned_disc.expedition.explored.size() \
			== named_fog_disc.size())
	gs_fog_early_disc.free()
	gs_fog_earned_disc.free()
	DirAccess.remove_absolute(
		"user://test_fogsteps_save.json")

	# Claimed ground stands at road marched together
	# (2026-12-30 watchdog): claimed ground stood at
	# days marched by distance, but every claim inside
	# that reach stood in full, so a day 3 record
	# naming the Sawmill and the Crag Mine claimed
	# (mangled save) held both on ninety move when the
	# shortest road home through both runs ninety-
	# eight. A claim lands standing on the place and
	# every hex costs at least one, so claimed ground
	# stands only while the shortest road through it
	# fits the march the days paid, nearest standing;
	# a day 4 record honestly naming both stands as
	# control.
	var claimroad_nodes := [
		{"id": "sawmill", "claimed": true},
		{"id": "mine", "claimed": true}]
	var claimroad_file := FileAccess.open(
		"user://test_claimroad_save.json",
		FileAccess.WRITE)
	claimroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3,
			"nodes": claimroad_nodes},
		"homestead": {"day": 3}}))
	claimroad_file.close()
	var gs_claimroad_early = GameState.new()
	var claimroad_early_ok: bool = \
		gs_claimroad_early.load_game(
			"user://test_claimroad_save.json")
	claimroad_file = FileAccess.open(
		"user://test_claimroad_save.json",
		FileAccess.WRITE)
	claimroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4,
			"nodes": claimroad_nodes},
		"homestead": {"day": 4}}))
	claimroad_file.close()
	var gs_claimroad_earned = GameState.new()
	var claimroad_earned_ok: bool = \
		gs_claimroad_earned.load_game(
			"user://test_claimroad_save.json")
	check("claimed ground stands at road marched together",
		claimroad_early_ok
		and bool(gs_claimroad_early.expedition
			.node_by_id("sawmill")["claimed"])
		and not bool(gs_claimroad_early.expedition
			.node_by_id("mine")["claimed"])
		and claimroad_earned_ok
		and bool(gs_claimroad_earned.expedition
			.node_by_id("sawmill")["claimed"])
		and bool(gs_claimroad_earned.expedition
			.node_by_id("mine")["claimed"]))
	gs_claimroad_early.free()
	gs_claimroad_earned.free()
	DirAccess.remove_absolute(
		"user://test_claimroad_save.json")

	# Move stands at claimed road together
	# (2026-12-30 watchdog): move stood at road
	# marched together and claimed ground at road
	# marched together, but each paid the same march
	# in full, so a day 3 record naming the Sawmill
	# claimed with the warband back at the farmstead
	# and a full thirty move (mangled save) held a
	# purse the road home through the claim never
	# left: home to Sawmill to farmstead runs a
	# hundred hexes on ninety move. The claim and
	# the ground stand, the purse stands at what
	# the march the days paid left; a day 5 record
	# honestly holding the same claim, ground, and
	# purse stands as control.
	var claimmove_file := FileAccess.open(
		"user://test_claimmove_save.json",
		FileAccess.WRITE)
	claimmove_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3, "move_left": 30,
			"warband_pos": {"__v2i": [30, 100]},
			"nodes": [{"id": "sawmill",
				"claimed": true}]},
		"homestead": {"day": 3}}))
	claimmove_file.close()
	var gs_claimmove_early = GameState.new()
	var claimmove_early_ok: bool = \
		gs_claimmove_early.load_game(
			"user://test_claimmove_save.json")
	claimmove_file = FileAccess.open(
		"user://test_claimmove_save.json",
		FileAccess.WRITE)
	claimmove_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 5, "move_left": 30,
			"warband_pos": {"__v2i": [30, 100]},
			"nodes": [{"id": "sawmill",
				"claimed": true}]},
		"homestead": {"day": 5}}))
	claimmove_file.close()
	var gs_claimmove_earned = GameState.new()
	var claimmove_earned_ok: bool = \
		gs_claimmove_earned.load_game(
			"user://test_claimmove_save.json")
	check("move stands at claimed road together",
		claimmove_early_ok
		and bool(gs_claimmove_early.expedition
			.node_by_id("sawmill")["claimed"])
		and gs_claimmove_early.expedition.warband_pos \
			== Vector2i(30, 100)
		and gs_claimmove_early.expedition.move_left == 0
		and claimmove_earned_ok
		and bool(gs_claimmove_earned.expedition
			.node_by_id("sawmill")["claimed"])
		and gs_claimmove_earned.expedition.move_left \
			== 30)
	gs_claimmove_early.free()
	gs_claimmove_earned.free()
	DirAccess.remove_absolute(
		"user://test_claimmove_save.json")

	# Move stands at taken caches together
	# (2026-12-30 watchdog): move stood at claimed
	# road together and taken caches at steps
	# marched together, but each paid the same
	# march in full, so a day 1 record naming
	# thirty caches taken with a full thirty move
	# (mangled save) emptied thirty hexes and kept
	# the whole purse. A cache pays only stepped
	# on and every hex costs at least one, so the
	# purse stands at most at the march the days
	# paid less the caches taken; the caches
	# stand, and a day 5 record honestly holding
	# the same caches and purse stands as control.
	# Stale pin restated 2026-12-31: the tree bound
	# now holds with no claim too, so day 1 keeps
	# the ten caches its road reaches, not thirty
	# by count, and the thirty stand day 5.
	var cachemove_probe = GameState.new()
	cachemove_probe.new_game()
	var named_cachemove := {}
	for cx in range(0, 61):
		for cy in range(60, 141):
			if named_cachemove.size() >= 30:
				continue
			var cell := Vector2i(cx, cy)
			if cachemove_probe.expedition.cache_at(cell) != "" \
					and cachemove_probe.expedition \
						._hex_distance(Vector2i(8, 100),
							cell) <= 30:
				named_cachemove["%d,%d" % [cx, cy]] = true
	cachemove_probe.free()
	var cachemove_file := FileAccess.open(
		"user://test_cachemove_save.json",
		FileAccess.WRITE)
	cachemove_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "move_left": 30,
			"caches_taken": named_cachemove},
		"homestead": {"day": 1}}))
	cachemove_file.close()
	var gs_cachemove_early = GameState.new()
	var cachemove_early_ok: bool = \
		gs_cachemove_early.load_game(
			"user://test_cachemove_save.json")
	cachemove_file = FileAccess.open(
		"user://test_cachemove_save.json",
		FileAccess.WRITE)
	cachemove_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 5, "move_left": 30,
			"caches_taken": named_cachemove},
		"homestead": {"day": 5}}))
	cachemove_file.close()
	var gs_cachemove_earned = GameState.new()
	var cachemove_earned_ok: bool = \
		gs_cachemove_earned.load_game(
			"user://test_cachemove_save.json")
	check("move stands at taken caches together",
		named_cachemove.size() == 30
		and cachemove_early_ok
		and gs_cachemove_early.expedition \
			.caches_taken.size() == 10
		and gs_cachemove_early.expedition.move_left == 0
		and cachemove_earned_ok
		and gs_cachemove_earned.expedition \
			.caches_taken.size() == 30
		and gs_cachemove_earned.expedition.move_left \
			== 30)
	gs_cachemove_early.free()
	gs_cachemove_earned.free()
	DirAccess.remove_absolute(
		"user://test_cachemove_save.json")

	# Move stands at claimed ground and taken
	# caches together (2026-12-30 watchdog): move
	# stood at claimed road together and at taken
	# caches together, but each paid the same
	# march in full, so a day 2 record naming the
	# farmstead claimed and five caches taken far
	# north (mangled save) kept sixteen move: the
	# claim road home runs forty-four and the
	# caches number five, yet no road stood on
	# both for sixty. Every place stood on hangs
	# off the road marched, so the shortest tree
	# through home, claimed ground, taken caches,
	# and the warband (a hundred here) bounds the
	# road from below, and the purse stands at
	# what the march the days paid left past it;
	# the claim and the caches stand, and a day 7
	# record honestly holding the same ground,
	# caches, and purse stands as control.
	var claimcache_caches := {
		"20,40": true, "14,40": true, "10,40": true,
		"6,40": true, "2,40": true}
	var claimcache_file := FileAccess.open(
		"user://test_claimcache_save.json",
		FileAccess.WRITE)
	claimcache_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2, "move_left": 30,
			"nodes": [{"id": "farmstead",
				"claimed": true}],
			"caches_taken": claimcache_caches},
		"homestead": {"day": 2}}))
	claimcache_file.close()
	var gs_claimcache_early = GameState.new()
	var claimcache_early_ok: bool = \
		gs_claimcache_early.load_game(
			"user://test_claimcache_save.json")
	claimcache_file = FileAccess.open(
		"user://test_claimcache_save.json",
		FileAccess.WRITE)
	claimcache_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 7, "move_left": 30,
			"nodes": [{"id": "farmstead",
				"claimed": true}],
			"caches_taken": claimcache_caches},
		"homestead": {"day": 7}}))
	claimcache_file.close()
	var gs_claimcache_earned = GameState.new()
	var claimcache_earned_ok: bool = \
		gs_claimcache_earned.load_game(
			"user://test_claimcache_save.json")
	# Stale pin restated 2026-12-30: caches past
	# the claimed road now leave (next check), so
	# the early purse stands at the claim road
	# home, sixteen, not at the impossible tree.
	check("move stands at claimed ground and taken caches together",
		claimcache_early_ok
		and bool(gs_claimcache_early.expedition
			.node_by_id("farmstead")["claimed"])
		and gs_claimcache_early.expedition
			.caches_taken.size() == 0
		and gs_claimcache_early.expedition.move_left == 16
		and claimcache_earned_ok
		and bool(gs_claimcache_earned.expedition
			.node_by_id("farmstead")["claimed"])
		and gs_claimcache_earned.expedition
			.caches_taken.size() == 5
		and gs_claimcache_earned.expedition.move_left
			== 30)
	gs_claimcache_early.free()
	gs_claimcache_earned.free()
	DirAccess.remove_absolute(
		"user://test_claimcache_save.json")

	# Taken caches stand at claimed ground together
	# (2026-12-30 watchdog): move stood at claimed
	# ground and taken caches together, but the
	# impossible set itself stood, so a day 2 record
	# naming the farmstead claimed and five caches
	# taken far north (mangled save) kept both on
	# sixty move when no road stood on both for a
	# hundred. Every place stood on hangs off the
	# road marched, so taken caches stand only
	# while the shortest tree through home, the
	# warband, claimed ground, and the caches fits
	# the march the days paid, nearest to the road
	# standing; the claim stands, caches past the
	# road refill, and a day 7 record honestly
	# holding the same ground and caches stands as
	# control.
	var cacheclaim_file := FileAccess.open(
		"user://test_cacheclaim_save.json",
		FileAccess.WRITE)
	cacheclaim_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2, "move_left": 30,
			"nodes": [{"id": "farmstead",
				"claimed": true}],
			"caches_taken": claimcache_caches},
		"homestead": {"day": 2}}))
	cacheclaim_file.close()
	var gs_cacheclaim_early = GameState.new()
	var cacheclaim_early_ok: bool = \
		gs_cacheclaim_early.load_game(
			"user://test_cacheclaim_save.json")
	cacheclaim_file = FileAccess.open(
		"user://test_cacheclaim_save.json",
		FileAccess.WRITE)
	cacheclaim_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 7, "move_left": 30,
			"nodes": [{"id": "farmstead",
				"claimed": true}],
			"caches_taken": claimcache_caches},
		"homestead": {"day": 7}}))
	cacheclaim_file.close()
	var gs_cacheclaim_earned = GameState.new()
	var cacheclaim_earned_ok: bool = \
		gs_cacheclaim_earned.load_game(
			"user://test_cacheclaim_save.json")
	check("taken caches stand at claimed ground together",
		cacheclaim_early_ok
		and bool(gs_cacheclaim_early.expedition
			.node_by_id("farmstead")["claimed"])
		and gs_cacheclaim_early.expedition
			.caches_taken.size() == 0
		and gs_cacheclaim_early.expedition.move_left
			== 16
		and cacheclaim_earned_ok
		and bool(gs_cacheclaim_earned.expedition
			.node_by_id("farmstead")["claimed"])
		and gs_cacheclaim_earned.expedition
			.caches_taken.size() == 5
		and gs_cacheclaim_earned.expedition.move_left
			== 30)
	gs_cacheclaim_early.free()
	gs_cacheclaim_earned.free()
	DirAccess.remove_absolute(
		"user://test_cacheclaim_save.json")

	# Taken caches stand at road marched together
	# without claimed ground (2026-12-31 watchdog):
	# taken caches stood at claimed ground together
	# only when a claim stood, so a day 2 record
	# naming five caches taken far north and no
	# claim (mangled save) kept all five and a full
	# purse on sixty move when the shortest tree
	# through home and the caches runs seventy-
	# eight. Every place stood on hangs off the
	# road marched, claim or no claim, so caches
	# stand only while that tree fits the march
	# the days paid, nearest standing, and the
	# purse stands at what the march left; a day 7
	# record honestly holding the same caches
	# stands as control.
	var cachealone_file := FileAccess.open(
		"user://test_cachealone_save.json",
		FileAccess.WRITE)
	cachealone_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2, "move_left": 30,
			"caches_taken": claimcache_caches},
		"homestead": {"day": 2}}))
	cachealone_file.close()
	var gs_cachealone_early = GameState.new()
	var cachealone_early_ok: bool = \
		gs_cachealone_early.load_game(
			"user://test_cachealone_save.json")
	cachealone_file = FileAccess.open(
		"user://test_cachealone_save.json",
		FileAccess.WRITE)
	cachealone_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 7, "move_left": 30,
			"caches_taken": claimcache_caches},
		"homestead": {"day": 7}}))
	cachealone_file.close()
	var gs_cachealone_earned = GameState.new()
	var cachealone_earned_ok: bool = \
		gs_cachealone_earned.load_game(
			"user://test_cachealone_save.json")
	check("taken caches stand at road marched together without claimed ground",
		cachealone_early_ok
		and gs_cachealone_early.expedition
			.caches_taken.size() == 1
		and gs_cachealone_early.expedition.move_left
			== 0
		and cachealone_earned_ok
		and gs_cachealone_earned.expedition
			.caches_taken.size() == 5
		and gs_cachealone_earned.expedition.move_left
			== 30)
	gs_cachealone_early.free()
	gs_cachealone_earned.free()
	DirAccess.remove_absolute(
		"user://test_cachealone_save.json")

	# Move stands at explored ground together
	# (2026-12-31 watchdog): move stood at claimed
	# ground and taken caches together, but explored
	# ground paid nothing, so a day 1 record naming
	# ground thirty-four hexes east explored with a
	# full thirty move (mangled save) saw thirty
	# hexes of road and kept the whole purse. Fog
	# lifts only around hexes stepped on and sight
	# reaches four past the last step, so the purse
	# stands at most at the march the days paid less
	# the farthest explored reach; the explored
	# ground stands, and a day 2 record honestly
	# holding the same ground and purse stands as
	# control.
	var fogmove_file := FileAccess.open(
		"user://test_fogmove_save.json",
		FileAccess.WRITE)
	fogmove_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "move_left": 30,
			"explored": {"42,100": true}},
		"homestead": {"day": 1}}))
	fogmove_file.close()
	var gs_fogmove_early = GameState.new()
	var fogmove_early_ok: bool = \
		gs_fogmove_early.load_game(
			"user://test_fogmove_save.json")
	fogmove_file = FileAccess.open(
		"user://test_fogmove_save.json",
		FileAccess.WRITE)
	fogmove_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2, "move_left": 30,
			"explored": {"42,100": true}},
		"homestead": {"day": 2}}))
	fogmove_file.close()
	var gs_fogmove_earned = GameState.new()
	var fogmove_earned_ok: bool = \
		gs_fogmove_earned.load_game(
			"user://test_fogmove_save.json")
	check("move stands at explored ground together",
		fogmove_early_ok
		and gs_fogmove_early.expedition
			.is_explored(Vector2i(42, 100))
		and gs_fogmove_early.expedition.move_left == 0
		and fogmove_earned_ok
		and gs_fogmove_earned.expedition
			.is_explored(Vector2i(42, 100))
		and gs_fogmove_earned.expedition.move_left
			== 30)
	gs_fogmove_early.free()
	gs_fogmove_earned.free()
	DirAccess.remove_absolute(
		"user://test_fogmove_save.json")

	# Move stands at explored extremes together
	# (2026-12-31 watchdog): move stood at the
	# farthest explored cell, but opposite extremes
	# each paid that reach in full, so a day 2 record
	# naming ground thirty-four hexes north and
	# thirty-four south explored with a full thirty
	# move (mangled save) saw both ends of the
	# country and kept the whole purse. Fog lifts
	# only around hexes stepped on and sight reaches
	# four past a step, so the shortest tree through
	# home and both extremes, less sight at each end,
	# bounds the road from below; the explored
	# ground stands, and a day 4 record honestly
	# holding the same ground and purse stands as
	# control.
	var fogends_file := FileAccess.open(
		"user://test_fogends_save.json",
		FileAccess.WRITE)
	fogends_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2, "move_left": 30,
			"explored": {"8,66": true, "8,134": true}},
		"homestead": {"day": 2}}))
	fogends_file.close()
	var gs_fogends_early = GameState.new()
	var fogends_early_ok: bool = \
		gs_fogends_early.load_game(
			"user://test_fogends_save.json")
	fogends_file = FileAccess.open(
		"user://test_fogends_save.json",
		FileAccess.WRITE)
	fogends_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "move_left": 30,
			"explored": {"8,66": true, "8,134": true}},
		"homestead": {"day": 4}}))
	fogends_file.close()
	var gs_fogends_earned = GameState.new()
	var fogends_earned_ok: bool = \
		gs_fogends_earned.load_game(
			"user://test_fogends_save.json")
	check("move stands at explored extremes together",
		fogends_early_ok
		and gs_fogends_early.expedition
			.is_explored(Vector2i(8, 66))
		and gs_fogends_early.expedition
			.is_explored(Vector2i(8, 134))
		and gs_fogends_early.expedition.move_left == 0
		and fogends_earned_ok
		and gs_fogends_earned.expedition
			.is_explored(Vector2i(8, 66))
		and gs_fogends_earned.expedition
			.is_explored(Vector2i(8, 134))
		and gs_fogends_earned.expedition.move_left
			== 30)
	gs_fogends_early.free()
	gs_fogends_earned.free()
	DirAccess.remove_absolute(
		"user://test_fogends_save.json")

	# Move stands at explored ground and taken
	# caches together (2026-12-31 watchdog): move
	# stood at explored extremes together and at
	# taken caches together, but each paid the same
	# march in full, so a day 2 record naming ground
	# thirty hexes north explored and a cache taken
	# thirty-two hexes south with a full thirty move
	# (mangled save) saw one end of the country,
	# emptied the other, and kept nearly the whole
	# purse on sixty move. Every place stood on and
	# every extreme seen from within sight hangs off
	# the road marched, so the shortest tree through
	# home, the warband, claimed ground, taken
	# caches, and both extremes, less sight at each
	# end, bounds the road from below; the explored
	# ground and the cache stand, and a day 4 record
	# honestly holding the same ground, cache, and
	# purse stands as control.
	var fogcache_file := FileAccess.open(
		"user://test_fogcache_save.json",
		FileAccess.WRITE)
	fogcache_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 2, "move_left": 30,
			"explored": {"8,70": true},
			"caches_taken": {"8,132": true}},
		"homestead": {"day": 2}}))
	fogcache_file.close()
	var gs_fogcache_early = GameState.new()
	var fogcache_early_ok: bool = \
		gs_fogcache_early.load_game(
			"user://test_fogcache_save.json")
	fogcache_file = FileAccess.open(
		"user://test_fogcache_save.json",
		FileAccess.WRITE)
	fogcache_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "move_left": 30,
			"explored": {"8,70": true},
			"caches_taken": {"8,132": true}},
		"homestead": {"day": 4}}))
	fogcache_file.close()
	var gs_fogcache_earned = GameState.new()
	var fogcache_earned_ok: bool = \
		gs_fogcache_earned.load_game(
			"user://test_fogcache_save.json")
	check("move stands at explored and caches together",
		fogcache_early_ok
		and gs_fogcache_early.expedition
			.is_explored(Vector2i(8, 70))
		and gs_fogcache_early.expedition.caches_taken
			.has("8,132")
		and gs_fogcache_early.expedition.move_left == 2
		and fogcache_earned_ok
		and gs_fogcache_earned.expedition
			.is_explored(Vector2i(8, 70))
		and gs_fogcache_earned.expedition.caches_taken
			.has("8,132")
		and gs_fogcache_earned.expedition.move_left
			== 30)
	gs_fogcache_early.free()
	gs_fogcache_earned.free()
	DirAccess.remove_absolute(
		"user://test_fogcache_save.json")

	# Move stands at three explored extremes
	# together (2026-12-31 watchdog): move stood at
	# explored extremes in pairs, but a third extreme
	# paid nothing, so a day 3 record naming ground
	# thirty hexes north, south, and east explored
	# with a full thirty move (mangled save) saw
	# three ends of the country and kept the whole
	# purse on ninety move. Each extreme was seen
	# from a hex stepped on within sight, so the
	# shortest tree through home and all three
	# extremes, less sight at each end, bounds the
	# road marched from below; the explored ground
	# stands, the purse stands at twelve, and a
	# day 4 record honestly holding the same ground
	# and purse stands as control.
	var fogtri_file := FileAccess.open(
		"user://test_fogtri_save.json",
		FileAccess.WRITE)
	fogtri_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3, "move_left": 30,
			"explored": {"8,70": true, "8,130": true,
				"38,100": true}},
		"homestead": {"day": 3}}))
	fogtri_file.close()
	var gs_fogtri_early = GameState.new()
	var fogtri_early_ok: bool = \
		gs_fogtri_early.load_game(
			"user://test_fogtri_save.json")
	fogtri_file = FileAccess.open(
		"user://test_fogtri_save.json",
		FileAccess.WRITE)
	fogtri_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "move_left": 30,
			"explored": {"8,70": true, "8,130": true,
				"38,100": true}},
		"homestead": {"day": 4}}))
	fogtri_file.close()
	var gs_fogtri_earned = GameState.new()
	var fogtri_earned_ok: bool = \
		gs_fogtri_earned.load_game(
			"user://test_fogtri_save.json")
	check("move stands at three explored extremes together",
		fogtri_early_ok
		and gs_fogtri_early.expedition
			.is_explored(Vector2i(8, 70))
		and gs_fogtri_early.expedition
			.is_explored(Vector2i(8, 130))
		and gs_fogtri_early.expedition
			.is_explored(Vector2i(38, 100))
		and gs_fogtri_early.expedition.move_left == 12
		and fogtri_earned_ok
		and gs_fogtri_earned.expedition
			.is_explored(Vector2i(38, 100))
		and gs_fogtri_earned.expedition.move_left
			== 30)
	gs_fogtri_early.free()
	gs_fogtri_earned.free()
	DirAccess.remove_absolute(
		"user://test_fogtri_save.json")

	# Move stands at four explored extremes together
	# (2026-12-31 watchdog): extremes stood in pairs
	# and triples, but a fourth extreme paid only
	# what triples already charged, so a day 3 record
	# naming ground thirty-one hexes north, thirty
	# south, east, and northwest explored with a full thirty
	# move (mangled save) saw four ends of the
	# country and kept twelve on ninety move. Every
	# subset of the six axial extremes now stands in
	# one tree through stood ground, less sight at
	# each end; the explored ground stands, the
	# purse stands at seven, and a day 4 record
	# honestly holding the same ground and purse
	# stands as control.
	var fogquad_file := FileAccess.open(
		"user://test_fogquad_save.json",
		FileAccess.WRITE)
	fogquad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 3, "move_left": 30,
			"explored": {"8,69": true, "8,130": true,
				"38,100": true, "0,70": true}},
		"homestead": {"day": 3}}))
	fogquad_file.close()
	var gs_fogquad_early = GameState.new()
	var fogquad_early_ok: bool = \
		gs_fogquad_early.load_game(
			"user://test_fogquad_save.json")
	fogquad_file = FileAccess.open(
		"user://test_fogquad_save.json",
		FileAccess.WRITE)
	fogquad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 4, "move_left": 30,
			"explored": {"8,69": true, "8,130": true,
				"38,100": true, "0,70": true}},
		"homestead": {"day": 4}}))
	fogquad_file.close()
	var gs_fogquad_earned = GameState.new()
	var fogquad_earned_ok: bool = \
		gs_fogquad_earned.load_game(
			"user://test_fogquad_save.json")
	check("move stands at four explored extremes together",
		fogquad_early_ok
		and gs_fogquad_early.expedition
			.is_explored(Vector2i(8, 69))
		and gs_fogquad_early.expedition
			.is_explored(Vector2i(8, 130))
		and gs_fogquad_early.expedition
			.is_explored(Vector2i(38, 100))
		and gs_fogquad_early.expedition
			.is_explored(Vector2i(0, 70))
		and gs_fogquad_early.expedition.move_left == 7
		and fogquad_earned_ok
		and gs_fogquad_earned.expedition
			.is_explored(Vector2i(0, 70))
		and gs_fogquad_earned.expedition.move_left
			== 30)
	gs_fogquad_early.free()
	gs_fogquad_earned.free()
	DirAccess.remove_absolute(
		"user://test_fogquad_save.json")

	# Cleared dens stand at road marched together
	# (2026-12-31 watchdog): claimed ground, taken
	# caches, and explored ground stood at the road
	# marched, but a won den paid nothing, so a day 1
	# record naming Thorn, Bog, and Night dens won
	# with a full thirty move (mangled save) emptied
	# ground a hundred forty-two hexes east and kept
	# the whole purse. A den is won standing on its
	# hex, so the shortest tree through home, the
	# warband, claimed ground, and won dens bounds
	# the road from below: dens stand nearest first
	# while the tree fits the march the days paid,
	# a den past the road refills, and the purse
	# stands at what the march left past the tree.
	# A day 7 record honestly holding the same dens
	# and purse stands as control.
	var denroad_nodes := [
		{"id": "den_briar", "respawn_days": 2,
			"cleared": true},
		{"id": "den_mire", "respawn_days": 2,
			"cleared": true},
		{"id": "den_fang_east", "respawn_days": 2,
			"cleared": true}]
	var denroad_file := FileAccess.open(
		"user://test_denroad_save.json",
		FileAccess.WRITE)
	denroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 1, "move_left": 30,
			"nodes": denroad_nodes},
		"homestead": {"day": 1}}))
	denroad_file.close()
	var gs_denroad_early = GameState.new()
	var denroad_early_ok: bool = \
		gs_denroad_early.load_game(
			"user://test_denroad_save.json")
	denroad_file = FileAccess.open(
		"user://test_denroad_save.json",
		FileAccess.WRITE)
	denroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 7, "move_left": 30,
			"nodes": denroad_nodes},
		"homestead": {"day": 7}}))
	denroad_file.close()
	var gs_denroad_earned = GameState.new()
	var denroad_earned_ok: bool = \
		gs_denroad_earned.load_game(
			"user://test_denroad_save.json")
	check("cleared dens stand at road marched together",
		denroad_early_ok
		and int(gs_denroad_early.expedition
			.node_by_id("den_briar")
			.get("respawn_days", 0)) == 2
		and int(gs_denroad_early.expedition
			.node_by_id("den_mire")
			.get("respawn_days", 0)) == 2
		and int(gs_denroad_early.expedition
			.node_by_id("den_fang_east")
			.get("respawn_days", 0)) == 0
		and not bool(gs_denroad_early.expedition
			.node_by_id("den_fang_east")
			.get("cleared", false))
		and gs_denroad_early.expedition.move_left == 13
		and denroad_earned_ok
		and int(gs_denroad_earned.expedition
			.node_by_id("den_fang_east")
			.get("respawn_days", 0)) == 2
		and gs_denroad_earned.expedition.move_left
			== 30)
	gs_denroad_early.free()
	gs_denroad_earned.free()
	DirAccess.remove_absolute(
		"user://test_denroad_save.json")

	# Ascension wins stand at road marched together
	# (2026-12-31 watchdog): wins stood past the
	# Spire gate and dens stood at the road marched,
	# but a win paid no road, so a day 9 record
	# naming both strongholds claimed and two wins
	# with a full thirty move (mangled save) held
	# wins from a Spire no march reached: the tree
	# through home and both holds runs 262 of the
	# 270 the days paid, through the Spire 298. A
	# win is won standing on the Spire hex, so the
	# shortest tree through home, the warband,
	# stood ground, and the Spire bounds the road
	# from below; past it the wins leave and the
	# holds stand, inside it the Spire joins stood
	# ground and the purse stands at what the march
	# left past the tree. A day 10 record honestly
	# holding the same wins stands as control.
	var spireroad_nodes := [
		{"id": "stronghold_swarm", "claimed": true},
		{"id": "stronghold_wall", "claimed": true}]
	var spireroad_file := FileAccess.open(
		"user://test_spireroad_save.json",
		FileAccess.WRITE)
	spireroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 9, "move_left": 30,
			"warband_pos": {"__v2i": [145, 50]},
			"ascension_wins": 2,
			"nodes": spireroad_nodes},
		"homestead": {"day": 9}}))
	spireroad_file.close()
	var gs_spireroad_early = GameState.new()
	var spireroad_early_ok: bool = \
		gs_spireroad_early.load_game(
			"user://test_spireroad_save.json")
	spireroad_file = FileAccess.open(
		"user://test_spireroad_save.json",
		FileAccess.WRITE)
	spireroad_file.store_string(JSON.stringify({
		"version": 1,
		"expedition": {"day": 10, "move_left": 30,
			"warband_pos": {"__v2i": [145, 50]},
			"ascension_wins": 2,
			"nodes": spireroad_nodes},
		"homestead": {"day": 10}}))
	spireroad_file.close()
	var gs_spireroad_earned = GameState.new()
	var spireroad_earned_ok: bool = \
		gs_spireroad_earned.load_game(
			"user://test_spireroad_save.json")
	check("ascension wins stand at road marched together",
		spireroad_early_ok
		and gs_spireroad_early.expedition
			.spire_unlocked()
		and gs_spireroad_early.expedition
			.ascension_wins == 0
		and gs_spireroad_early.expedition.move_left == 8
		and spireroad_earned_ok
		and gs_spireroad_earned.expedition
			.ascension_wins == 2
		and gs_spireroad_earned.expedition.move_left
			== 2)
	gs_spireroad_early.free()
	gs_spireroad_earned.free()
	DirAccess.remove_absolute(
		"user://test_spireroad_save.json")

	# Pantry meals stand at meals eaten together
	# (2026-12-31 watchdog): pantry meals stood at
	# bakes lived in full, but a day 4 record naming
	# forty-eight bread beside a full-bond creature,
	# a retired pair, and two bread queued (mangled
	# save) held sixty bakes of the forty-eight the
	# one oven paid: three bond meals on the roster,
	# six on the retired parents, one fusion meal,
	# and two in the queue already spent the same
	# oven. Every bond point ate a favorite meal and
	# every fusion ate its meal, so held meals stand
	# at what is left of the bakes; the creatures
	# and queue stand, and a day 5 record honestly
	# holding the same bread stands as control.
	var mealeaten_roster := [
		{"id": "mealeaten_a", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3}]
	var mealeaten_codex := [
		{"id": "mealeaten_pa", "name": "Moss Pup",
			"dominant": "briar", "bond": 3},
		{"id": "mealeaten_pb", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var mealeaten_file := FileAccess.open(
		"user://test_mealeaten_save.json",
		FileAccess.WRITE)
	mealeaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"bread": 48},
		"codex": mealeaten_codex,
		"expedition": {"day": 4,
			"roster": mealeaten_roster},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": ["bread", "bread"],
				"progress": 0.0}}}}))
	mealeaten_file.close()
	var gs_mealeaten_early = GameState.new()
	var mealeaten_early_ok: bool = \
		gs_mealeaten_early.load_game(
			"user://test_mealeaten_save.json")
	mealeaten_file = FileAccess.open(
		"user://test_mealeaten_save.json",
		FileAccess.WRITE)
	mealeaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"bread": 48},
		"codex": mealeaten_codex,
		"expedition": {"day": 5,
			"roster": mealeaten_roster},
		"homestead": {"day": 5, "stations": {
			"oven": {"queue": ["bread", "bread"],
				"progress": 0.0}}}}))
	mealeaten_file.close()
	var gs_mealeaten_earned = GameState.new()
	var mealeaten_earned_ok: bool = \
		gs_mealeaten_earned.load_game(
			"user://test_mealeaten_save.json")
	check("pantry meals stand at meals eaten together",
		mealeaten_early_ok
		and gs_mealeaten_early.codex.size() == 2
		and int(gs_mealeaten_early.roster()[0]
			.get("bond", -1)) == 3
		and gs_mealeaten_early.homestead
			.stations["oven"]["queue"].size() == 2
		and int(gs_mealeaten_early.inventory
			.get("bread", -1)) == 36
		and mealeaten_earned_ok
		and int(gs_mealeaten_earned.inventory
			.get("bread", -1)) == 48)
	gs_mealeaten_early.free()
	gs_mealeaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_mealeaten_save.json")

	# Pantry eggs stand at eggs eaten together
	# (2026-12-31 watchdog): pantry meals stood at
	# meals eaten together, but pantry eggs stood at
	# eggs cooked into held and queued meals only,
	# so a day 4 record naming forty-eight eggs
	# beside a full-bond Gale, a retired Gale, and
	# a retired Mire (mangled save) held the eggs
	# their bond meals ate twice: six omelets at
	# two eggs and three elixirs at one already
	# spent fifteen of the forty-eight four hens
	# laid. Every bond point ate the bloodline's
	# favorite, read off the recipes, so the pantry
	# stands at what is left of what was laid; the
	# creatures stand, and a day 6 record honestly
	# holding the same eggs stands as control.
	var eggeaten_roster := [
		{"id": "eggeaten_a", "name": "Squall Pup",
			"dominant": "gale", "bond": 3}]
	var eggeaten_codex := [
		{"id": "eggeaten_pa", "name": "Gale Pup",
			"dominant": "gale", "bond": 3},
		{"id": "eggeaten_pb", "name": "Bog Pup",
			"dominant": "mire", "bond": 3}]
	var eggeaten_file := FileAccess.open(
		"user://test_eggeaten_save.json",
		FileAccess.WRITE)
	eggeaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 48},
		"codex": eggeaten_codex,
		"expedition": {"day": 4,
			"roster": eggeaten_roster},
		"homestead": {"day": 4}}))
	eggeaten_file.close()
	var gs_eggeaten_early = GameState.new()
	var eggeaten_early_ok: bool = \
		gs_eggeaten_early.load_game(
			"user://test_eggeaten_save.json")
	eggeaten_file = FileAccess.open(
		"user://test_eggeaten_save.json",
		FileAccess.WRITE)
	eggeaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 48},
		"codex": eggeaten_codex,
		"expedition": {"day": 6,
			"roster": eggeaten_roster},
		"homestead": {"day": 6}}))
	eggeaten_file.close()
	var gs_eggeaten_earned = GameState.new()
	var eggeaten_earned_ok: bool = \
		gs_eggeaten_earned.load_game(
			"user://test_eggeaten_save.json")
	check("pantry eggs stand at eggs eaten together",
		eggeaten_early_ok
		and gs_eggeaten_early.codex.size() == 2
		and int(gs_eggeaten_early.roster()[0]
			.get("bond", -1)) == 3
		and int(gs_eggeaten_early.inventory
			.get("egg", -1)) == 32
		and eggeaten_earned_ok
		and int(gs_eggeaten_earned.inventory
			.get("egg", -1)) == 48)
	gs_eggeaten_early.free()
	gs_eggeaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_eggeaten_save.json")

	# Pantry turnips stand at turnips eaten together
	# (2026-12-31 watchdog): pantry eggs stood at
	# eggs eaten together, but pantry turnips stood
	# at turnips cooked into held and queued meals
	# only, so a day 4 record naming 128 turnips
	# beside a full-bond Briar, a retired Briar, and
	# a retired Mire (mangled save) held the turnips
	# their bond meals ate twice: six stews at two
	# turnips and three elixirs at one already spent
	# fifteen of the 128 sixteen plots harvested.
	# Every bond point ate the bloodline's favorite,
	# read off the recipes, so the pantry stands at
	# what is left of the harvest; the creatures
	# stand, and a day 5 record honestly holding
	# the same turnips stands as control.
	var turnipeaten_roster := [
		{"id": "turnipeaten_a", "name": "Thorn Pup",
			"dominant": "briar", "bond": 3}]
	var turnipeaten_codex := [
		{"id": "turnipeaten_pa", "name": "Briar Pup",
			"dominant": "briar", "bond": 3},
		{"id": "turnipeaten_pb", "name": "Bog Pup",
			"dominant": "mire", "bond": 3}]
	var turnipeaten_file := FileAccess.open(
		"user://test_turnipeaten_save.json",
		FileAccess.WRITE)
	turnipeaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"turnip": 128},
		"codex": turnipeaten_codex,
		"expedition": {"day": 4,
			"roster": turnipeaten_roster},
		"homestead": {"day": 4}}))
	turnipeaten_file.close()
	var gs_turnipeaten_early = GameState.new()
	var turnipeaten_early_ok: bool = \
		gs_turnipeaten_early.load_game(
			"user://test_turnipeaten_save.json")
	turnipeaten_file = FileAccess.open(
		"user://test_turnipeaten_save.json",
		FileAccess.WRITE)
	turnipeaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"turnip": 128},
		"codex": turnipeaten_codex,
		"expedition": {"day": 5,
			"roster": turnipeaten_roster},
		"homestead": {"day": 5}}))
	turnipeaten_file.close()
	var gs_turnipeaten_earned = GameState.new()
	var turnipeaten_earned_ok: bool = \
		gs_turnipeaten_earned.load_game(
			"user://test_turnipeaten_save.json")
	check("pantry turnips stand at turnips eaten together",
		turnipeaten_early_ok
		and gs_turnipeaten_early.codex.size() == 2
		and int(gs_turnipeaten_early.roster()[0]
			.get("bond", -1)) == 3
		and int(gs_turnipeaten_early.inventory
			.get("turnip", -1)) == 112
		and turnipeaten_earned_ok
		and int(gs_turnipeaten_earned.inventory
			.get("turnip", -1)) == 128)
	gs_turnipeaten_early.free()
	gs_turnipeaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_turnipeaten_save.json")

	# Pantry flour stands at flour eaten together
	# (2026-12-31 watchdog): pantry turnips stood at
	# turnips eaten together, but pantry flour stood
	# at flour baked into held and queued bread only,
	# so a day 4 record naming 96 flour beside a
	# full-bond Shell, a retired Shell, and a retired
	# Shell (mangled save) held the flour their bond
	# bread ate twice: nine bread at one flour
	# already spent nine of the 96 the one mill
	# ground. Every bond point ate the bloodline's
	# favorite, read off the recipes, so the pantry
	# stands at what is left of the milling; the
	# creatures stand, and a day 5 record honestly
	# holding the same flour stands as control.
	var floureaten_roster := [
		{"id": "floureaten_a", "name": "Thorn Pup",
			"dominant": "shell", "bond": 3}]
	var floureaten_codex := [
		{"id": "floureaten_pa", "name": "Shell Pup",
			"dominant": "shell", "bond": 3},
		{"id": "floureaten_pb", "name": "Bog Pup",
			"dominant": "shell", "bond": 3}]
	var floureaten_file := FileAccess.open(
		"user://test_floureaten_save.json",
		FileAccess.WRITE)
	floureaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"flour": 96},
		"codex": floureaten_codex,
		"expedition": {"day": 4,
			"roster": floureaten_roster},
		"homestead": {"day": 4}}))
	floureaten_file.close()
	var gs_floureaten_early = GameState.new()
	var floureaten_early_ok: bool = \
		gs_floureaten_early.load_game(
			"user://test_floureaten_save.json")
	floureaten_file = FileAccess.open(
		"user://test_floureaten_save.json",
		FileAccess.WRITE)
	floureaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"flour": 96},
		"codex": floureaten_codex,
		"expedition": {"day": 5,
			"roster": floureaten_roster},
		"homestead": {"day": 5}}))
	floureaten_file.close()
	var gs_floureaten_earned = GameState.new()
	var floureaten_earned_ok: bool = \
		gs_floureaten_earned.load_game(
			"user://test_floureaten_save.json")
	check("pantry flour stands at flour eaten together",
		floureaten_early_ok
		and gs_floureaten_early.codex.size() == 2
		and int(gs_floureaten_early.roster()[0]
			.get("bond", -1)) == 3
		and int(gs_floureaten_early.inventory
			.get("flour", -1)) == 86
		and floureaten_earned_ok
		and int(gs_floureaten_earned.inventory
			.get("flour", -1)) == 96)
	gs_floureaten_early.free()
	gs_floureaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_floureaten_save.json")

	# Pantry ember peppers stand at peppers eaten
	# together (2026-12-31 watchdog): pantry flour
	# stood at flour eaten together, but pantry
	# peppers stood at peppers cooked into held and
	# queued skewers only, so a day 4 record naming
	# 64 peppers beside a full-bond Kiln, a retired
	# Kiln, and a retired Kiln (mangled save) held
	# the peppers their bond skewers ate twice:
	# nine skewers at one pepper already spent nine
	# of the 64 sixteen plots harvested at most.
	# Every bond point ate the bloodline's favorite,
	# read off the recipes, so the pantry stands at
	# what is left of the harvest; the creatures
	# stand, and a day 5 record honestly holding
	# the same peppers stands as control.
	var peppereaten_roster := [
		{"id": "peppereaten_a", "name": "Thorn Pup",
			"dominant": "kiln", "bond": 3}]
	var peppereaten_codex := [
		{"id": "peppereaten_pa", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3},
		{"id": "peppereaten_pb", "name": "Ash Pup",
			"dominant": "kiln", "bond": 3}]
	var peppereaten_file := FileAccess.open(
		"user://test_peppereaten_save.json",
		FileAccess.WRITE)
	peppereaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper": 64},
		"codex": peppereaten_codex,
		"expedition": {"day": 4,
			"roster": peppereaten_roster},
		"homestead": {"day": 4}}))
	peppereaten_file.close()
	var gs_peppereaten_early = GameState.new()
	var peppereaten_early_ok: bool = \
		gs_peppereaten_early.load_game(
			"user://test_peppereaten_save.json")
	peppereaten_file = FileAccess.open(
		"user://test_peppereaten_save.json",
		FileAccess.WRITE)
	peppereaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper": 64},
		"codex": peppereaten_codex,
		"expedition": {"day": 5,
			"roster": peppereaten_roster},
		"homestead": {"day": 5}}))
	peppereaten_file.close()
	var gs_peppereaten_earned = GameState.new()
	var peppereaten_earned_ok: bool = \
		gs_peppereaten_earned.load_game(
			"user://test_peppereaten_save.json")
	check("pantry ember peppers stand at peppers eaten together",
		peppereaten_early_ok
		and gs_peppereaten_early.codex.size() == 2
		and int(gs_peppereaten_early.roster()[0]
			.get("bond", -1)) == 3
		and int(gs_peppereaten_early.inventory
			.get("ember_pepper", -1)) == 54
		and peppereaten_earned_ok
		and int(gs_peppereaten_earned.inventory
			.get("ember_pepper", -1)) == 64)
	gs_peppereaten_early.free()
	gs_peppereaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_peppereaten_save.json")

	# Pantry raw meat stands at meat eaten together
	# (2026-12-31 watchdog): pantry peppers stood at
	# peppers eaten together, but pantry meat stood
	# at meat cooked into held and queued meals only,
	# so a day 4 record naming 584 raw meat beside a
	# full-bond Fang, a retired Fang, and a retired
	# Kiln (mangled save) held the meat their bond
	# meals ate twice: nine favorites at one meat
	# already spent nine of the 584 kills and hunts
	# paid at most. Every bond point ate the
	# bloodline's favorite, read off the recipes, so
	# the pantry stands at what is left; the
	# creatures stand, and a day 5 record honestly
	# holding the same meat stands as control.
	var meateaten_roster := [
		{"id": "meateaten_a", "name": "Thorn Pup",
			"dominant": "fang", "bond": 3}]
	var meateaten_codex := [
		{"id": "meateaten_pa", "name": "Ember Pup",
			"dominant": "fang", "bond": 3},
		{"id": "meateaten_pb", "name": "Ash Pup",
			"dominant": "kiln", "bond": 3}]
	var meateaten_file := FileAccess.open(
		"user://test_meateaten_save.json",
		FileAccess.WRITE)
	meateaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"raw_meat": 584},
		"codex": meateaten_codex,
		"expedition": {"day": 4,
			"roster": meateaten_roster},
		"homestead": {"day": 4}}))
	meateaten_file.close()
	var gs_meateaten_early = GameState.new()
	var meateaten_early_ok: bool = \
		gs_meateaten_early.load_game(
			"user://test_meateaten_save.json")
	meateaten_file = FileAccess.open(
		"user://test_meateaten_save.json",
		FileAccess.WRITE)
	meateaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"raw_meat": 584},
		"codex": meateaten_codex,
		"expedition": {"day": 5,
			"roster": meateaten_roster},
		"homestead": {"day": 5}}))
	meateaten_file.close()
	var gs_meateaten_earned = GameState.new()
	var meateaten_earned_ok: bool = \
		gs_meateaten_earned.load_game(
			"user://test_meateaten_save.json")
	check("pantry raw meat stands at meat eaten together",
		meateaten_early_ok
		and gs_meateaten_early.codex.size() == 2
		and int(gs_meateaten_early.roster()[0]
			.get("bond", -1)) == 3
		and int(gs_meateaten_early.inventory
			.get("raw_meat", -1)) == 574
		and meateaten_earned_ok
		and int(gs_meateaten_earned.inventory
			.get("raw_meat", -1)) == 584)
	gs_meateaten_early.free()
	gs_meateaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_meateaten_save.json")

	# Pantry wheat stands at wheat eaten together
	# (2026-12-31 watchdog): pantry meat stood at
	# meat eaten together, and pantry flour at flour
	# eaten together, but pantry wheat stood at wheat
	# milled into held flour, held and queued bread,
	# and queued milling only, so a day 4 record
	# naming 128 wheat beside a full-bond Shell, a
	# retired Shell, and a retired Shell (mangled
	# save) held the wheat their bond bread ate
	# twice: nine favorites at one flour, one wheat
	# a flour, already spent nine of the 128 harvest
	# paid at most. Every bond point ate the
	# bloodline's favorite, read off the recipes, so
	# the pantry stands at what is left; the
	# creatures stand, and a day 5 record honestly
	# holding the same wheat stands as control.
	var wheateaten_roster := [
		{"id": "wheateaten_a", "name": "Thorn Pup",
			"dominant": "shell", "bond": 3}]
	var wheateaten_codex := [
		{"id": "wheateaten_pa", "name": "Ember Pup",
			"dominant": "shell", "bond": 3},
		{"id": "wheateaten_pb", "name": "Ash Pup",
			"dominant": "shell", "bond": 3}]
	var wheateaten_file := FileAccess.open(
		"user://test_wheateaten_save.json",
		FileAccess.WRITE)
	wheateaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat": 128},
		"codex": wheateaten_codex,
		"expedition": {"day": 4,
			"roster": wheateaten_roster},
		"homestead": {"day": 4}}))
	wheateaten_file.close()
	var gs_wheateaten_early = GameState.new()
	var wheateaten_early_ok: bool = \
		gs_wheateaten_early.load_game(
			"user://test_wheateaten_save.json")
	wheateaten_file = FileAccess.open(
		"user://test_wheateaten_save.json",
		FileAccess.WRITE)
	wheateaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat": 128},
		"codex": wheateaten_codex,
		"expedition": {"day": 5,
			"roster": wheateaten_roster},
		"homestead": {"day": 5}}))
	wheateaten_file.close()
	var gs_wheateaten_earned = GameState.new()
	var wheateaten_earned_ok: bool = \
		gs_wheateaten_earned.load_game(
			"user://test_wheateaten_save.json")
	check("pantry wheat stands at wheat eaten together",
		wheateaten_early_ok
		and gs_wheateaten_early.codex.size() == 2
		and int(gs_wheateaten_early.roster()[0]
			.get("bond", -1)) == 3
		and int(gs_wheateaten_early.inventory
			.get("wheat", -1)) == 118
		and wheateaten_earned_ok
		and int(gs_wheateaten_earned.inventory
			.get("wheat", -1)) == 128)
	gs_wheateaten_early.free()
	gs_wheateaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_wheateaten_save.json")


	# Pantry stands at fusion meal eaten together
	# (2026-12-31 watchdog): pantry ingredients stood
	# at bond meals eaten together, but every fusion
	# also ate a parent's favorite meal, so a day 4
	# record naming forty-eight eggs beside a
	# full-bond Gale and a retired Gale pair (mangled
	# save) held the omelet eggs twice. Both parents
	# Gale means the fusion meal was an omelet for
	# certain; mixed pairs stand at the least either
	# favorite could have eaten, a graft at the higher
	# tier parent's favorite exactly. The creatures
	# stand; a day 6 record honestly holding the same
	# eggs stands as control.
	var fusioneaten_roster := [
		{"id": "fusioneaten_a", "name": "Thorn Pup",
			"dominant": "gale", "bond": 3}]
	var fusioneaten_codex := [
		{"id": "fusioneaten_pa", "name": "Ember Pup",
			"dominant": "gale", "bond": 3},
		{"id": "fusioneaten_pb", "name": "Ash Pup",
			"dominant": "gale", "bond": 3}]
	var fusioneaten_file := FileAccess.open(
		"user://test_fusioneaten_save.json",
		FileAccess.WRITE)
	fusioneaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 48},
		"codex": fusioneaten_codex,
		"expedition": {"day": 4,
			"roster": fusioneaten_roster},
		"homestead": {"day": 4}}))
	fusioneaten_file.close()
	var gs_fusioneaten_early = GameState.new()
	var fusioneaten_early_ok: bool = \
		gs_fusioneaten_early.load_game(
			"user://test_fusioneaten_save.json")
	fusioneaten_file = FileAccess.open(
		"user://test_fusioneaten_save.json",
		FileAccess.WRITE)
	fusioneaten_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 48},
		"codex": fusioneaten_codex,
		"expedition": {"day": 6,
			"roster": fusioneaten_roster},
		"homestead": {"day": 6}}))
	fusioneaten_file.close()
	var gs_fusioneaten_earned = GameState.new()
	var fusioneaten_earned_ok: bool = \
		gs_fusioneaten_earned.load_game(
			"user://test_fusioneaten_save.json")
	check("pantry stands at fusion meal eaten together",
		fusioneaten_early_ok
		and gs_fusioneaten_early.codex.size() == 2
		and int(gs_fusioneaten_early.roster()[0]
			.get("bond", -1)) == 3
		and int(gs_fusioneaten_early.inventory
			.get("egg", -1)) == 28
		and fusioneaten_earned_ok
		and int(gs_fusioneaten_earned.inventory
			.get("egg", -1)) == 48)
	gs_fusioneaten_early.free()
	gs_fusioneaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_fusioneaten_save.json")


	# Pantry flour stands at flour queued together
	# (2026-12-31 watchdog): pantry meals stood at
	# meals eaten together with the oven queue
	# counted, but pantry flour stood at flour baked
	# and eaten only, so a day 2 record naming
	# forty-eight flour beside twenty-four flour
	# queued at the mill (mangled save) held
	# seventy-two flour the one mill ground at most
	# forty-eight of. The queue stands, and the
	# pantry stands at what is left of what the mill
	# ground; a day 3 record honestly holding the
	# same flour and queue stands as control. Stale
	# pin restated: the wheat-milled day 1 record
	# held twelve flour beside four queued and
	# twelve baked, twenty-eight grinds of the
	# twenty-four paid, so its flour now stands at
	# eight, wheat bound unchanged.
	var flourqueued_queue: Array = []
	for i in range(24):
		flourqueued_queue.append("flour")
	var flourqueued_stations := {
		"mill": {"queue": flourqueued_queue,
			"progress": 0.0},
		"oven": {"queue": [], "progress": 0.0}}
	var flourqueued_file := FileAccess.open(
		"user://test_flourqueued_save.json",
		FileAccess.WRITE)
	flourqueued_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"flour": 48},
		"expedition": {"day": 2},
		"homestead": {"day": 2,
			"stations": flourqueued_stations}}))
	flourqueued_file.close()
	var gs_flourqueued_early = GameState.new()
	var flourqueued_early_ok: bool = \
		gs_flourqueued_early.load_game(
			"user://test_flourqueued_save.json")
	flourqueued_file = FileAccess.open(
		"user://test_flourqueued_save.json",
		FileAccess.WRITE)
	flourqueued_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"flour": 48},
		"expedition": {"day": 3},
		"homestead": {"day": 3,
			"stations": flourqueued_stations}}))
	flourqueued_file.close()
	var gs_flourqueued_earned = GameState.new()
	var flourqueued_earned_ok: bool = \
		gs_flourqueued_earned.load_game(
			"user://test_flourqueued_save.json")
	check("pantry flour stands at flour queued together",
		flourqueued_early_ok
		and gs_flourqueued_early.homestead \
			.station_queue("mill") == 24
		and int(gs_flourqueued_early.inventory
			.get("flour", -1)) == 24
		and flourqueued_earned_ok
		and int(gs_flourqueued_earned.inventory
			.get("flour", -1)) == 48)
	gs_flourqueued_early.free()
	gs_flourqueued_earned.free()
	DirAccess.remove_absolute(
		"user://test_flourqueued_save.json")


	# Pantry wheat stands at flour queued together
	# (2026-12-31 watchdog): pantry flour stood at
	# flour queued together, but pantry wheat was
	# cut against the flour named before that heal,
	# so a day 2 record naming sixteen wheat beside
	# forty-eight flour and twenty-four flour queued
	# at the mill (mangled save) lost its wheat to
	# flour the heal itself removed: the mill ground
	# forty-eight at most in two days, twenty-four
	# held and twenty-four queued, and the harvest
	# paid sixty-four, so sixteen wheat honestly
	# stands. A day 3 record holding the same stands
	# as control. Stale pin restated: the wheat-
	# milled day 1 record's flour stands at eight
	# after the queued heal, so its wheat stands
	# at eight, not four charged twice.
	var wheatqueued_queue: Array = []
	for i in range(24):
		wheatqueued_queue.append("flour")
	var wheatqueued_stations := {
		"mill": {"queue": wheatqueued_queue,
			"progress": 0.0},
		"oven": {"queue": [], "progress": 0.0}}
	var wheatqueued_file := FileAccess.open(
		"user://test_wheatqueued_save.json",
		FileAccess.WRITE)
	wheatqueued_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat": 16, "flour": 48},
		"expedition": {"day": 2},
		"homestead": {"day": 2,
			"stations": wheatqueued_stations}}))
	wheatqueued_file.close()
	var gs_wheatqueued_early = GameState.new()
	var wheatqueued_early_ok: bool = \
		gs_wheatqueued_early.load_game(
			"user://test_wheatqueued_save.json")
	wheatqueued_file = FileAccess.open(
		"user://test_wheatqueued_save.json",
		FileAccess.WRITE)
	wheatqueued_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat": 16, "flour": 48},
		"expedition": {"day": 3},
		"homestead": {"day": 3,
			"stations": wheatqueued_stations}}))
	wheatqueued_file.close()
	var gs_wheatqueued_earned = GameState.new()
	var wheatqueued_earned_ok: bool = \
		gs_wheatqueued_earned.load_game(
			"user://test_wheatqueued_save.json")
	check("pantry wheat stands at flour queued together",
		wheatqueued_early_ok
		and gs_wheatqueued_early.homestead \
			.station_queue("mill") == 24
		and int(gs_wheatqueued_early.inventory
			.get("flour", -1)) == 24
		and int(gs_wheatqueued_early.inventory
			.get("wheat", -1)) == 16
		and wheatqueued_earned_ok
		and int(gs_wheatqueued_earned.inventory
			.get("wheat", -1)) == 16)
	gs_wheatqueued_early.free()
	gs_wheatqueued_earned.free()
	DirAccess.remove_absolute(
		"user://test_wheatqueued_save.json")


	# Pantry flour stands at meals eaten together
	# (2026-12-31 watchdog): pantry wheat stood at
	# flour that stands, but pantry flour was cut
	# against bread named before the meals eaten
	# heal, so a day 4 record naming fifty-five
	# flour beside forty-eight bread, a full-bond
	# Kiln, a retired Briar and Shell pair, and two
	# bread queued (mangled save) lost its flour to
	# twelve bread the heal itself removed: the
	# oven paid forty-eight bakes, ten meals eaten
	# and two queued leave thirty-six bread standing,
	# and the mill ground ninety-six, so thirty-six
	# held, two queued, three bond bread eaten, and
	# fifty-five flour honestly stand together. A
	# day 5 record holding the same stands as
	# control.
	var flourmeal_roster := [
		{"id": "flourmeal_a", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3}]
	var flourmeal_codex := [
		{"id": "flourmeal_pa", "name": "Moss Pup",
			"dominant": "briar", "bond": 3},
		{"id": "flourmeal_pb", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var flourmeal_file := FileAccess.open(
		"user://test_flourmeal_save.json",
		FileAccess.WRITE)
	flourmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"bread": 48, "flour": 55},
		"codex": flourmeal_codex,
		"expedition": {"day": 4,
			"roster": flourmeal_roster},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": ["bread", "bread"],
				"progress": 0.0}}}}))
	flourmeal_file.close()
	var gs_flourmeal_early = GameState.new()
	var flourmeal_early_ok: bool = \
		gs_flourmeal_early.load_game(
			"user://test_flourmeal_save.json")
	flourmeal_file = FileAccess.open(
		"user://test_flourmeal_save.json",
		FileAccess.WRITE)
	flourmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"bread": 48, "flour": 55},
		"codex": flourmeal_codex,
		"expedition": {"day": 5,
			"roster": flourmeal_roster},
		"homestead": {"day": 5, "stations": {
			"oven": {"queue": ["bread", "bread"],
				"progress": 0.0}}}}))
	flourmeal_file.close()
	var gs_flourmeal_earned = GameState.new()
	var flourmeal_earned_ok: bool = \
		gs_flourmeal_earned.load_game(
			"user://test_flourmeal_save.json")
	check("pantry flour stands at meals eaten together",
		flourmeal_early_ok
		and int(gs_flourmeal_early.inventory
			.get("bread", -1)) == 36
		and int(gs_flourmeal_early.inventory
			.get("flour", -1)) == 55
		and flourmeal_earned_ok
		and int(gs_flourmeal_earned.inventory
			.get("bread", -1)) == 48
		and int(gs_flourmeal_earned.inventory
			.get("flour", -1)) == 55)
	gs_flourmeal_early.free()
	gs_flourmeal_earned.free()
	DirAccess.remove_absolute(
		"user://test_flourmeal_save.json")


	# Pantry eggs stand at meals eaten together
	# (2026-12-31 watchdog): pantry flour stood at
	# meals eaten together, but pantry eggs were cut
	# against elixirs named before the meals eaten
	# heal, so a day 4 record naming ten eggs beside
	# forty-eight elixirs, a full-bond Kiln, a retired
	# Briar and Shell pair, and two elixirs queued
	# (mangled save) lost its eggs to twelve elixirs
	# the heal itself removed: the oven paid
	# forty-eight bakes, ten meals eaten and two
	# queued leave thirty-six elixirs standing, and
	# the hens laid forty-eight, so thirty-six held,
	# two queued, and ten eggs honestly stand
	# together. A day 5 record holding the same
	# stands as control.
	var eggmeal_roster := [
		{"id": "eggmeal_a", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3}]
	var eggmeal_codex := [
		{"id": "eggmeal_pa", "name": "Moss Pup",
			"dominant": "briar", "bond": 3},
		{"id": "eggmeal_pb", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var eggmeal_file := FileAccess.open(
		"user://test_eggmeal_save.json",
		FileAccess.WRITE)
	eggmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"elixir": 48, "egg": 10},
		"codex": eggmeal_codex,
		"expedition": {"day": 4,
			"roster": eggmeal_roster},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": ["elixir", "elixir"],
				"progress": 0.0}}}}))
	eggmeal_file.close()
	var gs_eggmeal_early = GameState.new()
	var eggmeal_early_ok: bool = \
		gs_eggmeal_early.load_game(
			"user://test_eggmeal_save.json")
	eggmeal_file = FileAccess.open(
		"user://test_eggmeal_save.json",
		FileAccess.WRITE)
	eggmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"elixir": 48, "egg": 10},
		"codex": eggmeal_codex,
		"expedition": {"day": 5,
			"roster": eggmeal_roster},
		"homestead": {"day": 5, "stations": {
			"oven": {"queue": ["elixir", "elixir"],
				"progress": 0.0}}}}))
	eggmeal_file.close()
	var gs_eggmeal_earned = GameState.new()
	var eggmeal_earned_ok: bool = \
		gs_eggmeal_earned.load_game(
			"user://test_eggmeal_save.json")
	check("pantry eggs stand at meals eaten together",
		eggmeal_early_ok
		and int(gs_eggmeal_early.inventory
			.get("elixir", -1)) == 36
		and int(gs_eggmeal_early.inventory
			.get("egg", -1)) == 10
		and eggmeal_earned_ok
		and int(gs_eggmeal_earned.inventory
			.get("elixir", -1)) == 48
		and int(gs_eggmeal_earned.inventory
			.get("egg", -1)) == 10)
	gs_eggmeal_early.free()
	gs_eggmeal_earned.free()
	DirAccess.remove_absolute(
		"user://test_eggmeal_save.json")



	# Pantry turnips stand at meals eaten together
	# (2026-12-31 watchdog): pantry eggs stood at
	# meals eaten together, but pantry turnips were
	# cut against elixirs named before the meals
	# eaten heal, so a day 4 record naming
	# eighty-four turnips beside forty-eight elixirs,
	# a full-bond Kiln, a retired Briar and Shell
	# pair, and two elixirs queued (mangled save)
	# lost its turnips to twelve elixirs the heal
	# itself removed: the oven paid forty-eight
	# bakes, ten meals eaten and two queued leave
	# thirty-six elixirs standing, and sixteen plots
	# harvested 128 turnips, so thirty-six held, two
	# queued, six eaten in Briar bond stews, and
	# eighty-four turnips honestly stand together.
	# A day 5 record holding the same stands as
	# control.
	var turnipmeal_roster := [
		{"id": "turnipmeal_a", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3}]
	var turnipmeal_codex := [
		{"id": "turnipmeal_pa", "name": "Moss Pup",
			"dominant": "briar", "bond": 3},
		{"id": "turnipmeal_pb", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var turnipmeal_file := FileAccess.open(
		"user://test_turnipmeal_save.json",
		FileAccess.WRITE)
	turnipmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"elixir": 48, "turnip": 84},
		"codex": turnipmeal_codex,
		"expedition": {"day": 4,
			"roster": turnipmeal_roster},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": ["elixir", "elixir"],
				"progress": 0.0}}}}))
	turnipmeal_file.close()
	var gs_turnipmeal_early = GameState.new()
	var turnipmeal_early_ok: bool = \
		gs_turnipmeal_early.load_game(
			"user://test_turnipmeal_save.json")
	turnipmeal_file = FileAccess.open(
		"user://test_turnipmeal_save.json",
		FileAccess.WRITE)
	turnipmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"elixir": 48, "turnip": 84},
		"codex": turnipmeal_codex,
		"expedition": {"day": 5,
			"roster": turnipmeal_roster},
		"homestead": {"day": 5, "stations": {
			"oven": {"queue": ["elixir", "elixir"],
				"progress": 0.0}}}}))
	turnipmeal_file.close()
	var gs_turnipmeal_earned = GameState.new()
	var turnipmeal_earned_ok: bool = \
		gs_turnipmeal_earned.load_game(
			"user://test_turnipmeal_save.json")
	check("pantry turnips stand at meals eaten together",
		turnipmeal_early_ok
		and int(gs_turnipmeal_early.inventory
			.get("elixir", -1)) == 36
		and int(gs_turnipmeal_early.inventory
			.get("turnip", -1)) == 84
		and turnipmeal_earned_ok
		and int(gs_turnipmeal_earned.inventory
			.get("elixir", -1)) == 48
		and int(gs_turnipmeal_earned.inventory
			.get("turnip", -1)) == 84)
	gs_turnipmeal_early.free()
	gs_turnipmeal_earned.free()
	DirAccess.remove_absolute(
		"user://test_turnipmeal_save.json")


	# Pantry ember peppers stand at meals eaten
	# together (2026-12-31 watchdog): pantry turnips
	# stood at meals eaten together, but pantry
	# peppers were cut against skewers named before
	# the meals eaten heal, so a day 4 record naming
	# twenty-three peppers beside forty-eight skewers,
	# a full-bond Kiln, a retired Briar and Shell
	# pair, and two skewers queued (mangled save)
	# lost its peppers to twelve skewers the heal
	# itself removed: the oven paid forty-eight
	# bakes, ten meals eaten and two queued leave
	# thirty-six skewers standing, and sixteen plots
	# harvested sixty-four peppers, so thirty-six
	# held, two queued, three eaten in Kiln bond
	# skewers, and twenty-three peppers honestly
	# stand together. A day 5 record holding the
	# same stands as control.
	var peppermeal_roster := [
		{"id": "peppermeal_a", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3}]
	var peppermeal_codex := [
		{"id": "peppermeal_pa", "name": "Moss Pup",
			"dominant": "briar", "bond": 3},
		{"id": "peppermeal_pb", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var peppermeal_file := FileAccess.open(
		"user://test_peppermeal_save.json",
		FileAccess.WRITE)
	peppermeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper_skewer": 48,
			"ember_pepper": 23},
		"codex": peppermeal_codex,
		"expedition": {"day": 4,
			"roster": peppermeal_roster},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": ["ember_pepper_skewer",
				"ember_pepper_skewer"],
				"progress": 0.0}}}}))
	peppermeal_file.close()
	var gs_peppermeal_early = GameState.new()
	var peppermeal_early_ok: bool = \
		gs_peppermeal_early.load_game(
			"user://test_peppermeal_save.json")
	peppermeal_file = FileAccess.open(
		"user://test_peppermeal_save.json",
		FileAccess.WRITE)
	peppermeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper_skewer": 48,
			"ember_pepper": 23},
		"codex": peppermeal_codex,
		"expedition": {"day": 5,
			"roster": peppermeal_roster},
		"homestead": {"day": 5, "stations": {
			"oven": {"queue": ["ember_pepper_skewer",
				"ember_pepper_skewer"],
				"progress": 0.0}}}}))
	peppermeal_file.close()
	var gs_peppermeal_earned = GameState.new()
	var peppermeal_earned_ok: bool = \
		gs_peppermeal_earned.load_game(
			"user://test_peppermeal_save.json")
	check("pantry ember peppers stand at meals eaten together",
		peppermeal_early_ok
		and int(gs_peppermeal_early.inventory
			.get("ember_pepper_skewer", -1)) == 36
		and int(gs_peppermeal_early.inventory
			.get("ember_pepper", -1)) == 23
		and peppermeal_earned_ok
		and int(gs_peppermeal_earned.inventory
			.get("ember_pepper_skewer", -1)) == 48
		and int(gs_peppermeal_earned.inventory
			.get("ember_pepper", -1)) == 23)
	gs_peppermeal_early.free()
	gs_peppermeal_earned.free()
	DirAccess.remove_absolute(
		"user://test_peppermeal_save.json")

	# Pantry raw meat stands at meals eaten together
	# (2026-12-31 watchdog): pantry peppers stood at
	# meals eaten together, but pantry meat was cut
	# against skewers named before the meals eaten
	# heal, so a day 4 record naming 543 raw meat
	# beside forty-eight skewers, a full-bond Kiln, a
	# retired Briar and Shell pair, and two skewers
	# queued (mangled save) lost its meat to twelve
	# skewers the heal itself removed: the oven paid
	# forty-eight bakes, ten meals eaten and two
	# queued leave thirty-six skewers standing, and
	# kills and hunts paid 584 meat, so thirty-six
	# held, two queued, three eaten in Kiln bond
	# skewers, and 543 raw meat honestly stand
	# together. A day 5 record holding the same
	# stands as control.
	var meatmeal_roster := [
		{"id": "meatmeal_a", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3}]
	var meatmeal_codex := [
		{"id": "meatmeal_pa", "name": "Moss Pup",
			"dominant": "briar", "bond": 3},
		{"id": "meatmeal_pb", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var meatmeal_file := FileAccess.open(
		"user://test_meatmeal_save.json",
		FileAccess.WRITE)
	meatmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper_skewer": 48,
			"raw_meat": 543},
		"codex": meatmeal_codex,
		"expedition": {"day": 4,
			"roster": meatmeal_roster},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": ["ember_pepper_skewer",
				"ember_pepper_skewer"],
				"progress": 0.0}}}}))
	meatmeal_file.close()
	var gs_meatmeal_early = GameState.new()
	var meatmeal_early_ok: bool = \
		gs_meatmeal_early.load_game(
			"user://test_meatmeal_save.json")
	meatmeal_file = FileAccess.open(
		"user://test_meatmeal_save.json",
		FileAccess.WRITE)
	meatmeal_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"ember_pepper_skewer": 48,
			"raw_meat": 543},
		"codex": meatmeal_codex,
		"expedition": {"day": 5,
			"roster": meatmeal_roster},
		"homestead": {"day": 5, "stations": {
			"oven": {"queue": ["ember_pepper_skewer",
				"ember_pepper_skewer"],
				"progress": 0.0}}}}))
	meatmeal_file.close()
	var gs_meatmeal_earned = GameState.new()
	var meatmeal_earned_ok: bool = \
		gs_meatmeal_earned.load_game(
			"user://test_meatmeal_save.json")
	check("pantry raw meat stands at meals eaten together",
		meatmeal_early_ok
		and int(gs_meatmeal_early.inventory
			.get("ember_pepper_skewer", -1)) == 36
		and int(gs_meatmeal_early.inventory
			.get("raw_meat", -1)) == 543
		and meatmeal_earned_ok
		and int(gs_meatmeal_earned.inventory
			.get("ember_pepper_skewer", -1)) == 48
		and int(gs_meatmeal_earned.inventory
			.get("raw_meat", -1)) == 543)
	gs_meatmeal_early.free()
	gs_meatmeal_earned.free()
	DirAccess.remove_absolute(
		"user://test_meatmeal_save.json")

	# Oven queue stands at meals eaten together
	# (2026-12-31 watchdog): pantry meals and every
	# ingredient stood at meals eaten together, but
	# the oven queue stood at bakes lived in full, so
	# a day 4 record naming forty-eight skewers
	# queued beside a full-bond Kiln and a retired
	# Briar and Shell pair (mangled save) claimed
	# fifty-eight bakes of the forty-eight the one
	# oven paid. Every bond point ate a favorite
	# meal, retired parents ate theirs, and every
	# fusion ate its meal, ten eaten in all, so the
	# queue stands at what is left of the bakes the
	# days paid, head of the queue standing. A day 5
	# record holding the same queue stands as control.
	var queueeaten_queue: Array = []
	for i in range(48):
		queueeaten_queue.append("ember_pepper_skewer")
	var queueeaten_roster := [
		{"id": "queueeaten_a", "name": "Ember Pup",
			"dominant": "kiln", "bond": 3}]
	var queueeaten_codex := [
		{"id": "queueeaten_pa", "name": "Moss Pup",
			"dominant": "briar", "bond": 3},
		{"id": "queueeaten_pb", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var queueeaten_file := FileAccess.open(
		"user://test_queueeaten_save.json",
		FileAccess.WRITE)
	queueeaten_file.store_string(JSON.stringify({
		"version": 1,
		"codex": queueeaten_codex,
		"expedition": {"day": 4,
			"roster": queueeaten_roster},
		"homestead": {"day": 4, "stations": {
			"oven": {"queue": queueeaten_queue,
				"progress": 0.0}}}}))
	queueeaten_file.close()
	var gs_queueeaten_early = GameState.new()
	var queueeaten_early_ok: bool = \
		gs_queueeaten_early.load_game(
			"user://test_queueeaten_save.json")
	queueeaten_file = FileAccess.open(
		"user://test_queueeaten_save.json",
		FileAccess.WRITE)
	queueeaten_file.store_string(JSON.stringify({
		"version": 1,
		"codex": queueeaten_codex,
		"expedition": {"day": 5,
			"roster": queueeaten_roster},
		"homestead": {"day": 5, "stations": {
			"oven": {"queue": queueeaten_queue,
				"progress": 0.0}}}}))
	queueeaten_file.close()
	var gs_queueeaten_earned = GameState.new()
	var queueeaten_earned_ok: bool = \
		gs_queueeaten_earned.load_game(
			"user://test_queueeaten_save.json")
	check("oven queue stands at meals eaten together",
		queueeaten_early_ok
		and gs_queueeaten_early.homestead \
			.station_queue("oven") == 38
		and queueeaten_earned_ok
		and gs_queueeaten_earned.homestead \
			.station_queue("oven") == 48)
	gs_queueeaten_early.free()
	gs_queueeaten_earned.free()
	DirAccess.remove_absolute(
		"user://test_queueeaten_save.json")

	# Mill queue stands at flour eaten together
	# (2026-12-31 watchdog): the oven queue stood at
	# meals eaten together, but the mill queue stood
	# at grinds lived in full, so a day 4 record
	# naming ninety-six flour queued beside a
	# full-bond Shell and a retired Shell pair
	# (mangled save) claimed a hundred and six
	# grinds of the ninety-six the one mill paid.
	# Every bond point ate Shell bread, retired
	# parents ate theirs, and the fusion ate its
	# bread, ten flour eaten in all, so the queue
	# stands at what is left of the grinds the days
	# paid, head of the queue standing. A day 5
	# record holding the same queue stands as control.
	var millqueue_queue: Array = []
	for i in range(96):
		millqueue_queue.append("flour")
	var millqueue_roster := [
		{"id": "millqueue_a", "name": "Stone Pup",
			"dominant": "shell", "bond": 3}]
	var millqueue_codex := [
		{"id": "millqueue_pa", "name": "Moss Pup",
			"dominant": "shell", "bond": 3},
		{"id": "millqueue_pb", "name": "Reed Pup",
			"dominant": "shell", "bond": 3}]
	var millqueue_file := FileAccess.open(
		"user://test_millqueue_save.json",
		FileAccess.WRITE)
	millqueue_file.store_string(JSON.stringify({
		"version": 1,
		"codex": millqueue_codex,
		"expedition": {"day": 4,
			"roster": millqueue_roster},
		"homestead": {"day": 4, "stations": {
			"mill": {"queue": millqueue_queue,
				"progress": 0.0}}}}))
	millqueue_file.close()
	var gs_millqueue_early = GameState.new()
	var millqueue_early_ok: bool = \
		gs_millqueue_early.load_game(
			"user://test_millqueue_save.json")
	millqueue_file = FileAccess.open(
		"user://test_millqueue_save.json",
		FileAccess.WRITE)
	millqueue_file.store_string(JSON.stringify({
		"version": 1,
		"codex": millqueue_codex,
		"expedition": {"day": 5,
			"roster": millqueue_roster},
		"homestead": {"day": 5, "stations": {
			"mill": {"queue": millqueue_queue,
				"progress": 0.0}}}}))
	millqueue_file.close()
	var gs_millqueue_earned = GameState.new()
	var millqueue_earned_ok: bool = \
		gs_millqueue_earned.load_game(
			"user://test_millqueue_save.json")
	check("mill queue stands at flour eaten together",
		millqueue_early_ok
		and gs_millqueue_early.homestead \
			.station_queue("mill") == 86
		and millqueue_earned_ok
		and gs_millqueue_earned.homestead \
			.station_queue("mill") == 96)
	gs_millqueue_early.free()
	gs_millqueue_earned.free()
	DirAccess.remove_absolute(
		"user://test_millqueue_save.json")

	# Pantry seeds stand at cleared ground together
	# (2026-12-31 watchdog): pantry seeds stood at
	# seeds sown together, but the sown count read
	# the field before the cleared-plot heal, so a
	# day 1 record naming twenty-eight wheat seed
	# beside sixteen wheat growing on sixteen
	# unlocked plots (mangled save) lost its seed
	# to nine crops the heal itself reset bare.
	# Seeds stand last, off the field that stands:
	# the starter four and three cleared plots the
	# wood paid for keep their wheat, seven sown in
	# all, and the pantry stands at twenty-one. A
	# day 4 record naming eighty-eight seed beside
	# the same field, every plot cleared by the
	# wood the days paid, stands at seventy-two as
	# control.
	var seedcleared_plots: Array = []
	for i in range(16):
		seedcleared_plots.append(
			{"state": "growing", "crop": "wheat",
				"growth": 0.0, "watered": true,
				"unlocked": true})
	var seedcleared_file := FileAccess.open(
		"user://test_seedcleared_save.json",
		FileAccess.WRITE)
	seedcleared_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat_seed": 28},
		"expedition": {"day": 1},
		"homestead": {"day": 1,
			"plots": seedcleared_plots}}))
	seedcleared_file.close()
	var gs_seedcleared_early = GameState.new()
	var seedcleared_early_ok: bool = \
		gs_seedcleared_early.load_game(
			"user://test_seedcleared_save.json")
	seedcleared_file = FileAccess.open(
		"user://test_seedcleared_save.json",
		FileAccess.WRITE)
	seedcleared_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"wheat_seed": 88},
		"expedition": {"day": 4},
		"homestead": {"day": 4,
			"plots": seedcleared_plots}}))
	seedcleared_file.close()
	var gs_seedcleared_earned = GameState.new()
	var seedcleared_earned_ok: bool = \
		gs_seedcleared_earned.load_game(
			"user://test_seedcleared_save.json")
	check("pantry seeds stand at cleared ground together",
		seedcleared_early_ok
		and int(gs_seedcleared_early.inventory.get(
			"wheat_seed", -1)) == 21
		and String(gs_seedcleared_early.homestead
			.plots[6]["state"]) == "growing"
		and String(gs_seedcleared_early.homestead
			.plots[7]["state"]) == "bare"
		and seedcleared_earned_ok
		and int(gs_seedcleared_earned.inventory.get(
			"wheat_seed", -1)) == 72)
	gs_seedcleared_early.free()
	gs_seedcleared_earned.free()
	DirAccess.remove_absolute(
		"user://test_seedcleared_save.json")

	# Retired parents stand at tier lived together
	# (2026-12-31 watchdog): roster tier stood at
	# nights lived, but a retired parent's tier loaded
	# as named, so a day 4 record naming a tier 99
	# Gale parent beside a tier 2 Mire parent (mangled
	# save) charged the fusion meal as a graft at the
	# Gale's omelet exactly and kept a second
	# bloodline no tier 1 parent ever wore. A parent
	# bonded full at its tier before retiring, so its
	# tier lands a generation behind the roster's:
	# tier 1 parents retire day 4, tier 2 day 7, tier
	# 4 day 13. Both parents stand tier 1, seconds
	# shed, the fusion meal stands at the least
	# either favorite ate, and the eggs stand at
	# thirty-two. A day 13 record naming the same
	# parents stands at the tier 4 cap, graft meal
	# exact, eggs untouched as control.
	var parenttier_roster := [
		{"id": "parenttier_a", "name": "Thorn Pup",
			"dominant": "gale", "bond": 3}]
	var parenttier_codex := [
		{"id": "parenttier_pa", "name": "Ember Pup",
			"dominant": "gale", "second": "mire",
			"tier": 99, "bond": 3},
		{"id": "parenttier_pb", "name": "Ash Pup",
			"dominant": "mire", "second": "gale",
			"tier": 2, "bond": 3}]
	var parenttier_file := FileAccess.open(
		"user://test_parenttier_save.json",
		FileAccess.WRITE)
	parenttier_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 48},
		"codex": parenttier_codex,
		"expedition": {"day": 4,
			"roster": parenttier_roster},
		"homestead": {"day": 4}}))
	parenttier_file.close()
	var gs_parenttier_early = GameState.new()
	var parenttier_early_ok: bool = \
		gs_parenttier_early.load_game(
			"user://test_parenttier_save.json")
	parenttier_file = FileAccess.open(
		"user://test_parenttier_save.json",
		FileAccess.WRITE)
	parenttier_file.store_string(JSON.stringify({
		"version": 1,
		"inventory": {"egg": 48},
		"codex": parenttier_codex,
		"expedition": {"day": 13,
			"roster": parenttier_roster},
		"homestead": {"day": 13}}))
	parenttier_file.close()
	var gs_parenttier_earned = GameState.new()
	var parenttier_earned_ok: bool = \
		gs_parenttier_earned.load_game(
			"user://test_parenttier_save.json")
	check("retired parents stand at tier lived together",
		parenttier_early_ok
		and int(gs_parenttier_early.codex[0]
			.get("tier", -1)) == 1
		and int(gs_parenttier_early.codex[1]
			.get("tier", -1)) == 1
		and String(gs_parenttier_early.codex[0]
			.get("second", "?")) == ""
		and int(gs_parenttier_early.inventory
			.get("egg", -1)) == 32
		and parenttier_earned_ok
		and int(gs_parenttier_earned.codex[0]
			.get("tier", -1)) == 4
		and int(gs_parenttier_earned.codex[1]
			.get("tier", -1)) == 2
		and int(gs_parenttier_earned.inventory
			.get("egg", -1)) == 48)
	gs_parenttier_early.free()
	gs_parenttier_earned.free()
	DirAccess.remove_absolute(
		"user://test_parenttier_save.json")


	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
