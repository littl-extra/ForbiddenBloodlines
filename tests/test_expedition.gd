extends SceneTree
## Expedition gates: marching, claiming, yields, raids, respawn,
## stronghold rewards, Spire gate, Warlord squads that cannot be
## netted. Rules from docs/DESIGN.md.
## Run: godot --headless --fixed-fps 60 -s tests/test_expedition.gd

const Expedition = preload("res://src/expedition.gd")
const Battle = preload("res://src/battle.gd")
const DawnBanner = preload("res://src/dawn_banner.gd")
const SettingsLive = preload("res://src/settings_live.gd")
const MarchChip = preload("res://src/march_chip.gd")
const MapStructures = preload("res://src/map_structures.gd")

var fails := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if ok:
		passes += 1
	else:
		fails += 1


func _init() -> void:
	var world = Expedition.new(42)
	check("starts at homestead", world.warband_pos == Vector2i(8, 100))
	check("roster of one starter", world.roster.size() == 1)
	check("spire locked at start", not world.spire_unlocked())

	# Marching spends movement, bog costs double.
	var march := world.move_to(Vector2i(10, 100))
	check("march two tiles costs two", bool(march["ok"]) and world.move_left == 28)
	var bog_cost := world.path_cost(Vector2i(18, 112))
	check("bog route costs extra", bog_cost > 12)
	var too_far := world.move_to(Vector2i(188, 100))
	check("march beyond movement refused", not bool(too_far["ok"]))

	# The road walked is the road paid for: one search owns
	# both the price and the path the warband animates along.
	var road: Array = world.path_to(Vector2i(18, 112))
	var road_cost := 0
	var road_adjacent := road.size() >= 2
	for i in range(1, road.size()):
		road_cost += world.terrain_cost(road[i])
		var step: Vector2i = road[i] - road[i - 1]
		var dirs: Array = [Vector2i(1, 0), Vector2i(1, -1),
			Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1),
			Vector2i(1, 1)] if (road[i - 1].y & 1) == 1 else \
			[Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1),
			Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
		if not dirs.has(step):
			road_adjacent = false
	check("path starts here and ends there",
		road[0] == world.warband_pos and road[road.size() - 1] == Vector2i(18, 112))
	check("path steps are adjacent", road_adjacent)
	check("path terrain sum is the quoted cost", road_cost == bog_cost)
	check("move returns the walked path",
		march.get("path", []).size() == 3
		and march["path"][0] == Vector2i(8, 100)
		and march["path"][2] == Vector2i(10, 100))
	check("off-map path is empty", world.path_to(Vector2i(999, 999)).is_empty())

	# Fog honesty on the march: the road walked is the
	# road seen. A long march reveals every hex stepped
	# on, not just where it stops; country off the road
	# stays fogged, and a refused march reveals nothing.
	var fog_world = Expedition.new(42)
	var named_march := fog_world.move_to(Vector2i(28, 100))
	var road_seen := bool(named_march["ok"])
	for step in named_march.get("path", []):
		if not fog_world.is_explored(step):
			road_seen = false
	check("march reveals the road it walked", road_seen)
	check("country off the road stays fogged",
		not fog_world.is_explored(Vector2i(18, 80)))
	var refused_world = Expedition.new(42)
	refused_world.move_to(Vector2i(188, 100))
	check("refused march reveals nothing",
		not refused_world.is_explored(Vector2i(28, 100)))

	# Caches stepped on mid-march pay like the destination:
	# the wood cache at (18, 100) sits on the road east,
	# so marching past it to (28, 100) gathers it, walking
	# the road again pays nothing twice, and a refused
	# march gathers nothing.
	var cache_world = Expedition.new(42)
	check("road cache stands mid-march, control",
		Expedition.cache_at(Vector2i(18, 100)) == "wood"
		and Expedition.cache_at(Vector2i(28, 100)) == "")
	var cache_march := cache_world.move_to(Vector2i(28, 100))
	var found_all: Array = cache_march.get("found_all", [])
	check("march gathers cache stepped on mid-road",
		bool(cache_march["ok"]) and found_all.size() == 1
		and String(found_all[0].get("cache", "")) == "wood"
		and found_all[0].get("at", Vector2i.ZERO) == Vector2i(18, 100)
		and int(cache_world.inventory["wood"]) == 2
		and cache_world.caches_taken.has("18,100"))
	cache_world.move_left = 30
	var rewalk := cache_world.move_to(Vector2i(8, 100))
	check("re-walking a taken cache pays nothing twice",
		bool(rewalk["ok"])
		and rewalk.get("found_all", [1]).is_empty()
		and int(cache_world.inventory["wood"]) == 2)
	var refused_cache = Expedition.new(42)
	refused_cache.move_to(Vector2i(188, 100))
	check("refused march gathers no cache",
		int(refused_cache.inventory["wood"]) == 0
		and refused_cache.caches_taken.is_empty())
	check("arrival words name every find, grouped",
		MarchChip.arrival_message("Open ground.", [
			{"cache": "wood", "at": Vector2i(18, 100)},
			{"cache": "fiber", "at": Vector2i(20, 96)},
			{"cache": "wood", "at": Vector2i(28, 96)}])
			== "Marched. Open ground. Found +4 Wood, +2 Fiber."
		and MarchChip.arrival_message("Thorn Den", [])
			== "Marched. Thorn Den")

	# Den battle roster: any wild nets, no flag.
	world.move_left = 30
	world.move_to(Vector2i(13, 100))
	var den := world.node_by_id("den_briar")
	check("can fight standing on den", bool(world.can_fight(den)["ok"]))
	var units: Array = world.battle_roster(den)
	# Single creature plus player start (Micheal
	# 2026-12-25): first den fields one wild, so the
	# roster is you, your starter, and that wild.
	check("den roster you plus squad plus one wild",
		units.size() == 3)
	var keep_count := 0
	var keep_unit: Dictionary = {}
	for unit in units:
		if bool(unit.get("keep", false)):
			keep_count += 1
		if bool(unit.get("wild", false)):
			keep_unit = unit
	check("no wild flagged, capture needs no flag", keep_count == 0)

	# Capture joins roster, den respawns in two days.
	var captured := [keep_unit]
	var before: int = world.roster.size()
	world.resolve_battle(den, true, captured, 1)
	check("capture joins roster", world.roster.size() == before + 1)
	# Restated 2026-12-28: this pin named the den's
	# only foe netted and dead at once and expected
	# meat for both. One foe, one fate: netted pays
	# no meat. Real kills still pay, pinned below.
	check("netted only foe pays no meat",
		int(world.inventory["raw_meat"]) == 0)
	check("den empty while respawning", not bool(world.can_fight(den)["ok"]))
	world.end_day()
	world.end_day()
	check("den respawned after two days", bool(world.can_fight(den)["ok"]))

	# Claiming a node pays daily yields. Guarded never raids.
	var farmstead := world.node_by_id("farmstead")
	world.warband_pos = farmstead["pos"]
	var claim := world.resolve_battle(farmstead, true, [], 0)
	check("win claims farmstead", bool(claim["claimed"]) and bool(farmstead["claimed"]))
	world.apply_guard_coverage(
		[{"name": "Watch Fang", "rank": 1}])
	var fiber_before: int = int(world.inventory.get("fiber", 0))
	for i in range(5):
		world.end_day()
	check("guarded farmstead pays fiber daily",
		int(world.inventory["fiber"]) == fiber_before + 10)
	check("guarded node never raided", not bool(farmstead["raided"]))

	# Nets craft from node produce.
	world.inventory["wood"] = 1
	var nets_before: int = int(world.inventory["net"])
	check("craft net from wood and fiber", world.craft_net() and int(world.inventory["net"]) == nets_before + 1)

	# Unguarded node can be raided and stops producing.
	var sawmill := world.node_by_id("sawmill")
	world.warband_pos = sawmill["pos"]
	world.resolve_battle(sawmill, true, [], 0)
	var raided_seen := false
	for i in range(40):
		var result := world.end_day()
		if result["raided"].has("sawmill"):
			raided_seen = true
			break
	check("unguarded sawmill eventually raided", raided_seen)
	var wood_before: int = int(world.inventory["wood"])
	world.end_day()
	check("raided node stops producing", int(world.inventory["wood"]) == wood_before)
	world.warband_pos = sawmill["pos"]
	check("raided node can be fought again", bool(world.can_fight(sawmill)["ok"]))
	world.resolve_battle(sawmill, true, [], 0)
	check("winning back clears raid", not bool(sawmill["raided"]))

	# Warlord squads: hybrids, rigged tags, cannot be netted.
	var swarm: Array = world.warlord_squad("swarm")
	check("swarm is three hybrids", swarm.size() == 3 and swarm[0]["second"] == "mire")
	check("swarm all warlord flagged", swarm.all(func(u): return bool(u["warlord"])))
	var battle = Battle.new()
	battle.nets = 3
	var roster_units: Array = []
	for creature in world.roster.slice(0, 3):
		var unit: Dictionary = creature.duplicate(true)
		unit["team"] = "player"
		unit["wild"] = false
		unit["pos"] = Vector2i(5, 3)
		roster_units.append(unit)
	swarm[0]["pos"] = Vector2i(6, 3)
	roster_units.append_array(swarm)
	battle.setup(roster_units, 8, 6)
	var target = battle.unit(swarm[0]["id"])
	target["stun_turns"] = 1
	var net_result := battle.throw_net(world.roster[0]["id"], swarm[0]["id"])
	check("warlord beast cannot be netted",
		not bool(net_result["ok"]) and String(net_result.get("reason", "")).contains("warlord"))

	# Item 8: each Warlord squad is a distinct synergy the
	# player can read before marching, and its bodies pay
	# bloodline identity like every other creature.
	check("swarm synergy is aerial venom in battle",
		battle.synergy_active("wild", "aerial")
		and battle.synergy_active("wild", "venom")
		and not battle.synergy_active("wild", "heavy"))
	var wall: Array = world.warlord_squad("wall")
	var wall_battle = Battle.new()
	wall_battle.setup(wall.duplicate(true), 8, 6)
	check("wall synergy is heavy in battle",
		wall_battle.synergy_active("wild", "heavy")
		and not wall_battle.synergy_active("wild", "aerial"))
	check("warlord stats pay bloodline identity",
		int(wall[0]["stats"]["guard"])
			> int(swarm[0]["stats"]["guard"])
		and int(swarm[1]["stats"]["hp"])
			> int(swarm[0]["stats"]["hp"])
		and int(wall[1]["stats"]["power"])
			> int(wall[0]["stats"]["power"]))
	check("warlord bodies carry species identity",
		String(swarm[0].get("species", "")) != ""
		and String(wall[0].get("species", "")) != "")
	var swarm_words: String = world.node_preview(
		world.node_by_id("stronghold_swarm")["pos"])
	var wall_words: String = world.node_preview(
		world.node_by_id("stronghold_wall")["pos"])
	check("stronghold previews name distinct squads",
		swarm_words.contains("winged venom")
		and wall_words.contains("plated artillery")
		and swarm_words != wall_words)
	# Preview words alone are a dead surface: the march
	# chip is what the player reads, so its state line
	# carries the squad name for both strongholds.
	var swarm_chip := MarchChip.spec({
		"node": world.node_by_id("stronghold_swarm"),
		"explored": true, "cost": 5, "move_left": 30,
		"preview": swarm_words})
	var wall_chip := MarchChip.spec({
		"node": world.node_by_id("stronghold_wall"),
		"explored": true, "cost": 5, "move_left": 30,
		"preview": wall_words})
	check("march chip names distinct warlord squads",
		String(swarm_chip["state"]) == "Winged venom"
		and String(wall_chip["state"]) == "Plated artillery")

	# Strongholds pay first core, gate the Spire.
	var swarm_hold := world.node_by_id("stronghold_swarm")
	var wall_hold := world.node_by_id("stronghold_wall")
	var cores_before: int = int(world.inventory["heirloom_core"])
	world.warband_pos = swarm_hold["pos"]
	world.resolve_battle(swarm_hold, true, [], 0)
	check("first stronghold pays heirloom core",
		int(world.inventory["heirloom_core"]) == cores_before + 1)
	check("spire still locked with one stronghold", not world.spire_unlocked())
	world.warband_pos = wall_hold["pos"]
	world.resolve_battle(wall_hold, true, [], 0)
	check("spire unlocks after both strongholds", world.spire_unlocked())
	check("second stronghold pays no second core",
		int(world.inventory["heirloom_core"]) == cores_before + 1)

	# Spire win pays catalyst and core, ascension counts.
	var spire := world.node_by_id("spire")
	world.warband_pos = spire["pos"]
	check("can fight spire when unlocked", bool(world.can_fight(spire)["ok"]))
	var catalysts_before: int = int(world.inventory["pristine_catalyst"])
	world.resolve_battle(spire, true, [], 0)
	check("spire pays catalyst and core",
		int(world.inventory["pristine_catalyst"]) == catalysts_before + 1
		and int(world.inventory["heirloom_core"]) == cores_before + 2)
	check("ascension win counted", world.ascension_wins == 1)

	# Item 8: the gate lives in core, not the Fight
	# button. Resolving below can_fight pays nothing:
	# a sealed Spire grants no catalyst, core, ascension,
	# capture, meat or XP, however the call arrives.
	var sealed = Expedition.new(42)
	var sealed_spire: Dictionary = sealed.node_by_id("spire")
	sealed.warband_pos = sealed_spire["pos"]
	var sealed_xp := int(sealed.roster[0].get("xp", 0))
	var sealed_result: Dictionary = sealed.resolve_battle(
		sealed_spire, true, [sealed.roster[0].duplicate(true)], 1)
	check("sealed spire resolve refused in core",
		bool(sealed_result.get("refused", false))
		and String(sealed_result.get("reason", ""))
			.contains("strongholds")
		and sealed.ascension_wins == 0
		and int(sealed.inventory["pristine_catalyst"]) == 0
		and int(sealed.inventory["heirloom_core"]) == 0
		and int(sealed.inventory["raw_meat"]) == 0
		and sealed.roster.size() == 1
		and int(sealed.roster[0].get("xp", 0)) == sealed_xp)
	# One stronghold is not both: still sealed below.
	var one_hold: Dictionary = sealed.node_by_id(
		"stronghold_swarm")
	sealed.warband_pos = one_hold["pos"]
	sealed.resolve_battle(one_hold, true, [], 0)
	sealed.warband_pos = sealed_spire["pos"]
	var one_result: Dictionary = sealed.resolve_battle(
		sealed_spire, true, [], 0)
	check("one stronghold still seals spire resolve",
		bool(one_result.get("refused", false))
		and sealed.ascension_wins == 0
		and int(sealed.inventory["pristine_catalyst"]) == 0)
	# Positive control: both strongholds, standing on
	# the Spire, the same call pays.
	var two_hold: Dictionary = sealed.node_by_id(
		"stronghold_wall")
	sealed.warband_pos = two_hold["pos"]
	sealed.resolve_battle(two_hold, true, [], 0)
	sealed.warband_pos = sealed_spire["pos"]
	var open_result: Dictionary = sealed.resolve_battle(
		sealed_spire, true, [], 0)
	check("open spire resolve still pays",
		not bool(open_result.get("refused", false))
		and sealed.ascension_wins == 1
		and int(sealed.inventory["pristine_catalyst"]) == 1)
	# Both means both named strongholds: a map missing
	# one (mangled save) seals the Spire, it does not
	# open it by absence. Both claimed is the control
	# above ("open spire resolve still pays").
	var missing = Expedition.new(42)
	missing.node_by_id("stronghold_swarm")["claimed"] = true
	missing.nodes = missing.nodes.filter(
		func(n): return String(n["id"]) != "stronghold_wall")
	check("missing stronghold seals spire, not opens it",
		not missing.spire_unlocked())
	# Squad cap counts the named holds too: a duplicate
	# of the claimed swarm hold and an invented claimed
	# stronghold in the node list (mangled save) widened
	# the squad to six with one conquest. One named hold
	# claimed is cap five; the second named hold is the
	# control that still widens to six.
	var dup_hold = Expedition.new(42)
	dup_hold.node_by_id("stronghold_swarm")["claimed"] = true
	dup_hold.nodes.append(dup_hold.node_by_id(
		"stronghold_swarm").duplicate(true))
	var invented_hold: Dictionary = dup_hold.node_by_id(
		"stronghold_wall").duplicate(true)
	invented_hold["id"] = "stronghold_invented"
	invented_hold["claimed"] = true
	dup_hold.nodes.append(invented_hold)
	var cap_one: int = dup_hold.squad_cap()
	dup_hold.node_by_id("stronghold_wall")["claimed"] = true
	check("squad cap counts named strongholds only",
		cap_one == 5 and dup_hold.squad_cap() == 6)
	# Daily pay reads named nodes once, at spec yield:
	# end_day scanned the node list as listed, so a
	# duplicate claimed farmstead and an invented
	# claimed node (mangled save) each paid every day,
	# and a yield named 99 in the record paid 99. The
	# same list ate guard slots. A second named node
	# paying and covered is the control.
	var dup_pay = Expedition.new(42)
	for nid in ["farmstead", "sawmill"]:
		dup_pay.node_by_id(nid)["claimed"] = true
		dup_pay.node_by_id(nid)["guarded"] = true
	dup_pay.node_by_id("farmstead")["yield"] = {"fiber": 99}
	dup_pay.nodes.append(dup_pay.node_by_id(
		"farmstead").duplicate(true))
	var invented_node: Dictionary = dup_pay.node_by_id(
		"farmstead").duplicate(true)
	invented_node["id"] = "farmstead_invented"
	dup_pay.nodes.append(invented_node)
	var covered_dup: Array = dup_pay.apply_guard_coverage(
		[{"name": "Watch Fang", "rank": 2}])
	dup_pay.end_day()
	check("daily pay and watch read named nodes once",
		covered_dup == ["farmstead", "sawmill"]
		and int(dup_pay.inventory.get("fiber", 0)) == 2
		and int(dup_pay.inventory.get("wheat_seed", 0)) == 2
		and int(dup_pay.inventory.get("wood", 0)) == 3)
	# Defenders are the spec, not the record: daily pay
	# read spec yield, but the fight, the preview words,
	# and the capture/kill cap still read the bloodlines
	# named in the node record, so a Thorn Den record
	# naming nine Kiln (mangled save) fielded nine Kiln
	# on day one and paid nine kills, and an emptied
	# record fielded nobody. Spec fields one Briar
	# either way; the emptied record is the control.
	var named_foes = Expedition.new(42)
	var thorn: Dictionary = named_foes.node_by_id("den_briar")
	thorn["bloodlines"] = ["kiln", "kiln", "kiln", "kiln",
		"kiln", "kiln", "kiln", "kiln", "kiln"]
	var fielded: Array = named_foes.battle_roster(thorn).filter(
		func(u): return u.get("wild", false))
	var preview_words: String = named_foes.node_preview(
		thorn["pos"])
	named_foes.warband_pos = thorn["pos"]
	named_foes.resolve_battle(thorn, true, [], 9)
	var emptied = Expedition.new(42)
	var empty_thorn: Dictionary = emptied.node_by_id("den_briar")
	empty_thorn["bloodlines"] = []
	var empty_fielded: Array = emptied.battle_roster(
		empty_thorn).filter(
		func(u): return u.get("wild", false))
	check("defenders read spec, not the record",
		fielded.size() == 1
		and String(fielded[0].get("dominant", "")) == "briar"
		and preview_words.contains("1 Briar")
		and not preview_words.contains("Kiln")
		and int(named_foes.inventory["raw_meat"]) == 1
		and empty_fielded.size() == 1
		and String(empty_fielded[0].get(
			"dominant", "")) == "briar")
	# Node identity is the spec, not the record:
	# defenders and pay read spec, but kind, place, and
	# name still came off the record, so a Thorn Den
	# record wearing stronghold kind at the homestead
	# hex under the Spire's name (mangled save) hid the
	# den from its own hex and fought as a stronghold
	# at home. Spec identity either way; the homestead
	# at its own hex is the control.
	var named_place = Expedition.new(42)
	var place_thorn: Dictionary = named_place.node_by_id(
		"den_briar")
	place_thorn["kind"] = "stronghold"
	place_thorn["pos"] = Vector2i(8, 100)
	place_thorn["name"] = "Astral Spire"
	var at_den: Dictionary = named_place.node_at(
		Vector2i(13, 100))
	var at_home: Dictionary = named_place.node_at(
		Vector2i(8, 100))
	var place_preview: String = named_place.node_preview(
		Vector2i(13, 100))
	named_place.warband_pos = Vector2i(13, 100)
	var place_gate: Dictionary = named_place.can_fight(
		at_den)
	named_place.resolve_battle(at_den, true, [], 0)
	check("node identity reads spec, not the record",
		String(at_den.get("id", "")) == "den_briar"
		and String(at_home.get("id", "")) == "homestead"
		and place_preview.contains("1 Briar")
		and bool(place_gate.get("ok", false))
		and int(named_place.inventory["heirloom_core"]) == 0
		and int(place_thorn["respawn_days"]) == 2
		and named_place.log_lines.has("Won at Thorn Den."))
	# Raided is earned only where raids land: the night
	# roll hits claimed farmstead/sawmill/mine nodes, but
	# a claimed stronghold record wearing raided
	# (mangled save) reopened in can_fight, and resolve
	# never cleared the flag there, so the hold paid
	# win XP and meat forever. An unclaimed node wearing
	# it previewed as taken back before it was ever
	# yours. The claimed, raided farmstead beside them
	# still wins back: that is the control.
	var raid_world = Expedition.new(42)
	var raid_hold: Dictionary = raid_world.node_by_id(
		"stronghold_swarm")
	raid_hold["claimed"] = true
	raid_hold["raided"] = true
	raid_world.warband_pos = raid_hold["pos"]
	var raid_gate: Dictionary = raid_world.can_fight(raid_hold)
	var raid_resolve: Dictionary = raid_world.resolve_battle(
		raid_hold, true, [], 3)
	var raid_saw: Dictionary = raid_world.node_by_id("sawmill")
	raid_saw["raided"] = true
	var raid_preview: String = raid_world.node_preview(
		raid_saw["pos"])
	var raid_farm: Dictionary = raid_world.node_by_id(
		"farmstead")
	raid_farm["claimed"] = true
	raid_farm["raided"] = true
	raid_world.warband_pos = raid_farm["pos"]
	var raid_farm_gate: Dictionary = raid_world.can_fight(
		raid_farm)
	raid_world.resolve_battle(raid_farm, true, [], 0)
	check("raided stands only on a claimed resource node",
		not bool(raid_gate.get("ok", true))
		and bool(raid_resolve.get("refused", false))
		and int(raid_world.inventory["raw_meat"]) == 0
		and raid_preview.contains("Win to claim it")
		and bool(raid_farm_gate.get("ok", false))
		and bool(raid_farm["claimed"])
		and not bool(raid_farm["raided"]))
	# Pay and defenders in the record heal with identity:
	# core pay and preview read spec, but the march chip
	# and takeover panel read the record's own yield, so
	# a farmstead record naming 99 fiber (mangled save)
	# promised 99 a day on the chip while the day paid
	# 2, and its bloodlines still named nine Kiln to
	# any raw-list reader. The heal restamps both from
	# spec; the sawmill chip naming its real 3 Wood is
	# the control.
	var chip_world = Expedition.new(42)
	var chip_farm: Dictionary = chip_world.node_by_id(
		"farmstead")
	chip_farm["yield"] = {"fiber": 99}
	chip_farm["bloodlines"] = ["kiln", "kiln", "kiln"]
	chip_world.heal_node_identity()
	var chip_farm_spec := MarchChip.spec({
		"node": chip_farm, "explored": true,
		"cost": 5, "move_left": 30, "preview": ""})
	var chip_saw_spec := MarchChip.spec({
		"node": chip_world.node_by_id("sawmill"),
		"explored": true, "cost": 5, "move_left": 30,
		"preview": ""})
	check("chip pay and record defenders read spec",
		String(chip_farm_spec["state"]).contains(
			"2 Fiber + 2 Wheat Seed/day")
		and not String(chip_farm_spec["state"]).contains(
			"99")
		and chip_farm["bloodlines"] == ["briar", "shell",
			"briar"]
		and String(chip_saw_spec["state"]).contains(
			"3 Wood/day"))
	# Respawn stands only on dens, two days at most:
	# identity, pay, and raided heal from spec, but a
	# Thorn Den record naming 99 respawn days (mangled
	# save) locked the first capture den for a season,
	# and a farmstead wearing respawn reported itself
	# respawned at dawn. Resolve sets two days; the
	# heal clamps to that and clears it off dens. A
	# den at one day still reads tomorrow: control.
	var respawn_world = Expedition.new(42)
	var respawn_den: Dictionary = respawn_world.node_by_id(
		"den_briar")
	respawn_den["respawn_days"] = 99
	var respawn_farm: Dictionary = respawn_world.node_by_id(
		"farmstead")
	respawn_farm["respawn_days"] = 99
	var respawn_mire: Dictionary = respawn_world.node_by_id(
		"den_mire")
	respawn_mire["respawn_days"] = 1
	respawn_world.heal_node_identity()
	var respawn_preview: String = respawn_world.node_preview(
		respawn_den["pos"])
	var respawn_mire_preview: String = \
		respawn_world.node_preview(respawn_mire["pos"])
	var respawn_night: Dictionary = respawn_world.end_day()
	check("respawn stands only on dens, two days at most",
		int(respawn_den["respawn_days"]) == 1
		and int(respawn_farm["respawn_days"]) == 0
		and respawn_preview.contains("in 2 days")
		and respawn_mire_preview.contains("tomorrow")
		and not respawn_night["respawned"].has("farmstead"))
	# Claimed stands only where claiming lands: resolve
	# claims resource nodes and strongholds, home is
	# yours from the start, and a den or the Spire is
	# never claimed. A den record wearing claimed
	# (mangled save) showed its structure and name
	# through fog, claimed means known, and a homestead
	# record without it could hide home the same way.
	# An earned farmstead claim still stands: control.
	var claim_world = Expedition.new(42)
	var claim_den: Dictionary = claim_world.node_by_id(
		"den_briar")
	claim_den["claimed"] = true
	var claim_spire: Dictionary = claim_world.node_by_id(
		"spire")
	claim_spire["claimed"] = true
	var claim_home: Dictionary = claim_world.node_by_id(
		"homestead")
	claim_home["claimed"] = false
	var claim_farm: Dictionary = claim_world.node_by_id(
		"farmstead")
	claim_farm["claimed"] = true
	claim_world.heal_node_identity()
	check("claimed stands only where claiming lands",
		not bool(claim_den["claimed"])
		and not bool(claim_spire["claimed"])
		and bool(claim_home["claimed"])
		and bool(claim_farm["claimed"])
		and not MapStructures.structure_shown(claim_den, false)
		and MapStructures.structure_shown(claim_home, false))
	# Earned state is real earned state: claimed stood
	# only where claiming lands, but its type loaded as
	# named, so a farmstead wearing claimed "yes"
	# (mangled save) read as yours and paid daily, a
	# junk raided read as taken back, and a dict
	# respawn_days crashed int() in the heal itself.
	# Claimed and raided stand only as real bools,
	# respawn junk stands at zero. An honest claimed
	# and raided mine still stands: control.
	var earned_world = Expedition.new(42)
	var earned_farm: Dictionary = earned_world.node_by_id(
		"farmstead")
	earned_farm["claimed"] = "yes"
	var earned_saw: Dictionary = earned_world.node_by_id(
		"sawmill")
	earned_saw["claimed"] = true
	earned_saw["raided"] = "yes"
	var earned_den: Dictionary = earned_world.node_by_id(
		"den_briar")
	earned_den["respawn_days"] = {"x": 1}
	var earned_mine: Dictionary = earned_world.node_by_id(
		"mine")
	earned_mine["claimed"] = true
	earned_mine["raided"] = true
	earned_world.heal_node_identity()
	check("earned state is real earned state",
		earned_farm["claimed"] is bool
		and not earned_farm["claimed"]
		and earned_saw["claimed"] is bool
		and earned_saw["claimed"]
		and earned_saw["raided"] is bool
		and not earned_saw["raided"]
		and earned_den["respawn_days"] is int
		and earned_den["respawn_days"] == 0
		and earned_mine["claimed"] is bool
		and earned_mine["claimed"]
		and earned_mine["raided"] is bool
		and earned_mine["raided"])
	# A day's march is earned, not named: end_day grants
	# MOVE_PER_DAY and nothing else refills it, but a
	# record naming 99 move_left (mangled save) marched
	# three days of road in one. Core clamps the named
	# purse to the day's grant before spending; a full
	# honest day still marches its whole road.
	var march_world = Expedition.new(42)
	march_world.move_left = 99
	var purse_march: Dictionary = march_world.move_to(
		Vector2i(48, 100))
	check("named march past a day refused in core",
		not bool(purse_march.get("ok", true))
		and march_world.warband_pos == Vector2i(8, 100)
		and march_world.move_left == 30)
	var road_march: Dictionary = march_world.move_to(
		Vector2i(38, 100))
	check("full honest day still marches whole road",
		bool(road_march.get("ok", false))
		and march_world.move_left == 0)
	# The warband stands on the map, not where a record
	# names it: a save naming a position off the 200x200
	# country (mangled save) left every march refused
	# "off the map" forever, camera over void. Core
	# heals home before pathing; an honest position
	# marches from where it stands as control.
	var lost_world = Expedition.new(42)
	lost_world.warband_pos = Vector2i(9999, -50)
	var home_march: Dictionary = lost_world.move_to(
		Vector2i(13, 100))
	check("off-map warband heals home and marches",
		bool(home_march.get("ok", false))
		and lost_world.warband_pos == Vector2i(13, 100)
		and lost_world.move_left == 25)
	var placed_world = Expedition.new(42)
	placed_world.warband_pos = Vector2i(30, 100)
	var placed_march: Dictionary = placed_world.move_to(
		Vector2i(38, 100))
	check("honest position marches from where it stands",
		bool(placed_march.get("ok", false))
		and placed_world.warband_pos == Vector2i(38, 100)
		and placed_world.move_left == 22)
	# The same refusal covers every can_fight no: home
	# ground, an already claimed node, an empty den, and
	# a fight resolved from somewhere else entirely.
	var gate_world = Expedition.new(42)
	var home: Dictionary = gate_world.node_by_id("homestead")
	gate_world.warband_pos = home["pos"]
	check("home ground resolve refused in core",
		bool(gate_world.resolve_battle(
			home, true, [], 1).get("refused", false))
		and int(gate_world.inventory["raw_meat"]) == 0)
	var gate_farm: Dictionary = gate_world.node_by_id(
		"farmstead")
	gate_world.warband_pos = gate_farm["pos"]
	gate_world.resolve_battle(gate_farm, true, [], 0)
	var gate_xp := int(gate_world.roster[0].get("xp", 0))
	check("claimed node resolve pays nothing twice",
		bool(gate_world.resolve_battle(
			gate_farm, true, [], 1).get("refused", false))
		and int(gate_world.inventory["raw_meat"]) == 0
		and int(gate_world.roster[0].get("xp", 0)) == gate_xp)
	var gate_den: Dictionary = gate_world.node_by_id(
		"den_briar")
	gate_world.warband_pos = gate_den["pos"]
	gate_world.resolve_battle(gate_den, true, [], 0)
	check("empty den resolve refused in core",
		bool(gate_world.resolve_battle(
			gate_den, true, [], 1).get("refused", false))
		and int(gate_world.inventory["raw_meat"]) == 0)
	var far_mine: Dictionary = gate_world.node_by_id("mine")
	check("resolve from afar refused in core",
		bool(gate_world.resolve_battle(
			far_mine, true, [], 0).get("refused", false))
		and not bool(far_mine["claimed"]))
	# Nobody marching is a core gate too, not only the
	# Fight button's dim: a worker-only roster standing
	# on a live den cannot start, and a resolve arriving
	# with no fighters named pays nothing. A fight that
	# really started names its fighters, so an all-KO
	# finish still pays: the gate is at the start, not
	# retroactively at the finish.
	var idle_world = Expedition.new(42)
	var idle_den: Dictionary = idle_world.node_by_id("den_briar")
	idle_world.warband_pos = idle_den["pos"]
	idle_world.roster[0]["assignment"] = "working"
	var idle_xp := int(idle_world.roster[0].get("xp", 0))
	check("nobody marching refused in core",
		not bool(idle_world.can_fight(idle_den)["ok"])
		and String(idle_world.can_fight(idle_den)["reason"])
			.contains("marching")
		and bool(idle_world.resolve_battle(
			idle_den, true, [], 1).get("refused", false))
		and int(idle_world.inventory["raw_meat"]) == 0
		and int(idle_world.roster[0].get("xp", 0)) == idle_xp
		and int(idle_den["respawn_days"]) == 0)
	# Naming a worker as a fighter does not march it:
	# the named-fighter exception is for squad creatures
	# knocked out in a fight that really started, never
	# a post at home. A named worker earns no fight XP
	# beside a real marcher either.
	check("named worker cannot bypass nobody marching",
		bool(idle_world.resolve_battle(
			idle_den, true, [], 1,
			[String(idle_world.roster[0]["id"])]).get(
				"refused", false))
		and int(idle_world.inventory["raw_meat"]) == 0
		and int(idle_world.roster[0].get("xp", 0)) == idle_xp
		and int(idle_den["respawn_days"]) == 0)
	idle_world.roster[0]["assignment"] = "squad"
	check("one marching creature can fight again",
		bool(idle_world.can_fight(idle_den)["ok"]))
	idle_world.roster[0]["ko_days"] = 1
	var ko_finish: Dictionary = idle_world.resolve_battle(
		idle_den, true, [], 0,
		[String(idle_world.roster[0]["id"])])
	check("all-KO finish with named fighters still pays",
		not bool(ko_finish.get("refused", false))
		and int(idle_den["respawn_days"]) == 2
		and int(idle_world.roster[0].get("xp", 0)) > idle_xp)
	var post_world = Expedition.new(43)
	var post_den: Dictionary = post_world.node_by_id("den_briar")
	post_world.warband_pos = post_den["pos"]
	var post_worker: Dictionary = post_world.roster[0].duplicate(true)
	post_worker["id"] = "post_worker"
	post_worker["assignment"] = "working"
	post_worker["xp"] = 0
	post_world.roster.append(post_worker)
	post_world.resolve_battle(post_den, true, [], 0,
		[String(post_world.roster[0]["id"]), "post_worker"])
	check("named worker beside a marcher earns no fight XP",
		int(post_worker.get("xp", 0)) == 0
		and int(post_world.roster[0].get("xp", 0)) > 0)
	# Naming the bench does not field it either: past
	# the squad cap a squad creature never entered the
	# battle roster, so a resolve naming every roster
	# id pays the capped marchers only. A knocked out
	# bench creature beside four awake marchers is
	# still bench, not a fifth fighter.
	var bench_world = Expedition.new(44)
	var bench_den: Dictionary = bench_world.node_by_id(
		"den_briar")
	bench_world.warband_pos = bench_den["pos"]
	bench_world.roster[0]["xp"] = 0
	var bench_ids: Array = [String(
		bench_world.roster[0]["id"])]
	for i in range(5):
		var bench_extra: Dictionary = \
			bench_world.roster[0].duplicate(true)
		bench_extra["id"] = "bench_%d" % i
		bench_extra["assignment"] = "squad"
		bench_extra["xp"] = 0
		bench_extra["ko_days"] = 0
		bench_world.roster.append(bench_extra)
		bench_ids.append("bench_%d" % i)
	bench_world.roster[5]["ko_days"] = 1
	bench_world.resolve_battle(bench_den, true, [], 0,
		bench_ids)
	check("named bench past cap earns no fight XP",
		int(bench_world.roster[0].get("xp", 0)) > 0
		and int(bench_world.roster[3].get("xp", 0)) > 0
		and int(bench_world.roster[4].get("xp", 0)) == 0
		and int(bench_world.roster[5].get("xp", 0)) == 0)
	# Warlord creatures cannot be netted, and that gate
	# lives in core too: a resolve naming a warlord
	# capture at its stronghold rosters nothing and pays
	# no capture XP, however the call arrives. A plain
	# wild capture at a den still joins (control above).
	var war_world = Expedition.new(45)
	var war_hold: Dictionary = war_world.node_by_id(
		"stronghold_swarm")
	war_world.warband_pos = war_hold["pos"]
	war_world.roster[0]["xp"] = 0
	var war_before: int = war_world.roster.size()
	var war_result: Dictionary = war_world.resolve_battle(
		war_hold, true, [war_world.warlord_squad("swarm")[0]], 0)
	check("warlord capture refused in core",
		bool(war_result.get("claimed", false))
		and war_world.roster.size() == war_before
		and int(war_result.get("xp", 0)) == 30)
	# A creature joins once, in core too: naming the
	# same wild twice, or naming a creature already on
	# the roster, rosters no twin and pays capture XP
	# once. The one real wild still joins (control).
	var dup_world = Expedition.new(46)
	var dup_den: Dictionary = dup_world.node_by_id(
		"den_briar")
	dup_world.warband_pos = dup_den["pos"]
	var dup_wild: Dictionary = dup_world.battle_roster(
		dup_den).filter(
		func(u): return u.get("wild", false))[0]
	var dup_before: int = dup_world.roster.size()
	var dup_result: Dictionary = dup_world.resolve_battle(
		dup_den, true,
		[dup_wild, dup_wild.duplicate(true),
			dup_world.roster[0]], 0)
	check("capture joins once, no roster twin",
		dup_world.roster.size() == dup_before + 1
		and int(dup_result.get("xp", 0)) == 40)
	# Kills pay only foes fielded, in core too: the
	# Thorn Den fields one foe, so naming nine dead
	# pays one meat and one kill of XP, however the
	# call arrives. A netted foe is not also dead:
	# at the three-foe Bog Den one capture leaves
	# two kills to pay, and the capture still joins
	# (control). Junk negative kills pay nothing and
	# dock no XP.
	var kill_world = Expedition.new(47)
	var kill_den: Dictionary = kill_world.node_by_id(
		"den_briar")
	kill_world.warband_pos = kill_den["pos"]
	var kill_result: Dictionary = kill_world.resolve_battle(
		kill_den, true, [], 9)
	check("kills pay only foes fielded",
		int(kill_world.inventory["raw_meat"]) == 1
		and int(kill_result.get("xp", 0)) == 35)
	var bog_world = Expedition.new(48)
	var bog_den: Dictionary = bog_world.node_by_id(
		"den_mire")
	bog_world.warband_pos = bog_den["pos"]
	var bog_wild: Dictionary = bog_world.battle_roster(
		bog_den).filter(
		func(u): return u.get("wild", false))[0]
	var bog_before: int = bog_world.roster.size()
	var bog_result: Dictionary = bog_world.resolve_battle(
		bog_den, true, [bog_wild], 9)
	check("netted foe is not also dead meat",
		bog_world.roster.size() == bog_before + 1
		and int(bog_world.inventory["raw_meat"]) == 2
		and int(bog_result.get("xp", 0)) == 50)
	var junk_world = Expedition.new(49)
	var junk_den: Dictionary = junk_world.node_by_id(
		"den_briar")
	junk_world.warband_pos = junk_den["pos"]
	var junk_result: Dictionary = junk_world.resolve_battle(
		junk_den, true, [], -5)
	check("junk negative kills dock no XP",
		int(junk_world.inventory["raw_meat"]) == 0
		and int(junk_result.get("xp", 0)) == 30)
	# Captures join only foes fielded, in core too:
	# kills clamped to the field, but naming nine
	# distinct wilds at the one-foe Thorn Den still
	# rostered nine and paid nine captures of XP.
	# One foe, one fate: the first real wild joins
	# (control), the rest were never there.
	var field_world = Expedition.new(50)
	var field_den: Dictionary = field_world.node_by_id(
		"den_briar")
	field_world.warband_pos = field_den["pos"]
	var field_wild: Dictionary = field_world.battle_roster(
		field_den).filter(
		func(u): return u.get("wild", false))[0]
	var field_named: Array = [field_wild]
	for i in range(8):
		var extra: Dictionary = field_wild.duplicate(true)
		extra["id"] = "wild_never_fielded_%d" % i
		field_named.append(extra)
	var field_before: int = field_world.roster.size()
	var field_result: Dictionary = field_world.resolve_battle(
		field_den, true, field_named, 0)
	check("captures join only foes fielded",
		field_world.roster.size() == field_before + 1
		and int(field_result.get("xp", 0)) == 40)
	# Captures are the foes fielded, in core too:
	# count capped, but a Kiln wild named at the
	# one-Briar Thorn Den still joined, handing any
	# bloodline to day one. The fielded Briar still
	# joins (control); a bloodline the node never
	# fielded, or a second of a bloodline it fielded
	# once, was never there.
	var kind_world = Expedition.new(51)
	var kind_den: Dictionary = kind_world.node_by_id(
		"den_briar")
	kind_world.warband_pos = kind_den["pos"]
	var kind_wild: Dictionary = kind_world.battle_roster(
		kind_den).filter(
		func(u): return u.get("wild", false))[0]
	var stranger: Dictionary = kind_wild.duplicate(true)
	stranger["id"] = "wild_kiln_never_here"
	stranger["dominant"] = "kiln"
	var kind_before: int = kind_world.roster.size()
	var kind_result: Dictionary = kind_world.resolve_battle(
		kind_den, true, [stranger], 0)
	check("capture of unfielded bloodline refused",
		kind_world.roster.size() == kind_before
		and int(kind_result.get("xp", 0)) == 30)
	var kind2_world = Expedition.new(52)
	var kind2_den: Dictionary = kind2_world.node_by_id(
		"den_briar")
	kind2_world.warband_pos = kind2_den["pos"]
	var kind2_wild: Dictionary = kind2_world.battle_roster(
		kind2_den).filter(
		func(u): return u.get("wild", false))[0]
	var kind2_before: int = kind2_world.roster.size()
	var kind2_result: Dictionary = kind2_world.resolve_battle(
		kind2_den, true, [kind2_wild], 0)
	check("fielded bloodline capture still joins",
		kind2_world.roster.size() == kind2_before + 1
		and int(kind2_result.get("xp", 0)) == 40)
	# Captures join wild-shaped, in core too: bloodline
	# matched the field, but the record named at resolve
	# could arrive tier 4 with a second bloodline, foreign
	# parts, level 10, and 999 stats, handing fusion's
	# whole ladder to day one. A wild foe is tier 1, one
	# bloodline, its own parts, level 1, species stats in
	# the roll band; the joined record is that creature.
	# The fielded wild above joins as itself (control).
	var shape_world = Expedition.new(53)
	var shape_den: Dictionary = shape_world.node_by_id(
		"den_briar")
	shape_world.warband_pos = shape_den["pos"]
	var inflated: Dictionary = shape_world.battle_roster(
		shape_den).filter(
		func(u): return u.get("wild", false))[0].duplicate(true)
	inflated["tier"] = 4
	inflated["second"] = "kiln"
	inflated["parts"] = {"head": "ember_lob",
		"limbs": "blast_hop", "hide": "char_skin",
		"tail": "smoke_veil"}
	inflated["level"] = 10
	inflated["xp"] = 900
	inflated["species"] = "Ember Pup"
	inflated["trait"] = "not_a_trait"
	inflated["lineage"] = [{"id": "fake_parent"}]
	inflated["stats"] = {"hp": 999, "power": 999,
		"guard": 999, "speed": 999, "poise": 999}
	inflated["signature"] = "Ember Crown"
	inflated["immunity"] = "kiln"
	inflated["look"] = {"posture_species": "Ember Pup",
		"skin_species": "Ember Pup",
		"ear_source": "Ember Pup", "pattern": "kiln",
		"pattern_ratio": 0.34, "iris": "kiln",
		"tail_tip": "smoke_veil", "forbidden_vein": true,
		"ancestry": ["Ember Pup", "Thorn Hare"]}
	inflated["ko_days"] = 99
	inflated["hungry"] = true
	var shape_before: int = shape_world.roster.size()
	shape_world.resolve_battle(shape_den, true, [inflated], 0)
	var joined_shape: Dictionary = shape_world.roster.back() \
		if shape_world.roster.size() == shape_before + 1 else {}
	var joined_stats: Dictionary = joined_shape.get("stats", {})
	check("capture joins wild-shaped, not inflated",
		shape_world.roster.size() == shape_before + 1
		and int(joined_shape.get("tier", 0)) == 1
		and String(joined_shape.get("second", "x")) == ""
		and String((joined_shape.get("parts", {}) as Dictionary)
			.get("head", "")) == "vine_lash"
		and int(joined_shape.get("level", 0)) == 1
		and int(joined_shape.get("xp", -1)) == 0
		and String(joined_shape.get("species", "")) \
			in ["Thorn Hare", "Moss Stag", "Bramble Badger"]
		and String(joined_shape.get("trait", "x")) == ""
		and (joined_shape.get("lineage", [1]) as Array).is_empty()
		and int(joined_stats.get("hp", 999)) <= 100
		and int(joined_stats.get("power", 999)) <= 40
		and int(joined_stats.get("speed", 999)) <= 20)
	# And unmarked and awake: signature and immunity are
	# fusion's earned marks, and a netted foe is neither
	# knocked out for a season nor hungry on arrival.
	check("capture joins unmarked and awake",
		String(joined_shape.get("signature", "x")) == ""
		and String(joined_shape.get("immunity", "x")) == ""
		and int(joined_shape.get("ko_days", -1)) == 0
		and not bool(joined_shape.get("hungry", true)))
	# And own-faced: the look genome is fusion's face
	# (posture, skin, and ears grafted from the other
	# parent, pattern and iris in the second bloodline),
	# read by the body builder whether or not a second
	# bloodline stands beside it. A wild foe carries no
	# genome; the netted Briar joins wearing its own
	# species throughout, not an Ember Pup's face.
	check("capture joins own-faced, no fusion look",
		not joined_shape.has("look"))
	# And own-named: species was read against the
	# bloodline, but the name beside it was taken on
	# faith, so a Briar of a real species could join
	# wearing a warlord's name (or "You") on its card,
	# in reports, and in the save. A wild foe is named
	# for its species; the joined record is too. The
	# fielded wild joining as itself above is control.
	var named_world = Expedition.new(56)
	var named_den: Dictionary = named_world.node_by_id(
		"den_briar")
	named_world.warband_pos = named_den["pos"]
	var misnamed: Dictionary = named_world.battle_roster(
		named_den).filter(
		func(u): return u.get("wild", false))[0].duplicate(true)
	misnamed["name"] = "Kiln-Shell warlord beast"
	var named_before: int = named_world.roster.size()
	named_world.resolve_battle(named_den, true, [misnamed], 0)
	check("capture joins own-named, species name",
		named_world.roster.size() == named_before + 1
		and String(named_world.roster.back().get(
			"name", "")) == String(misnamed["species"]))
	# And no meal credit: meal_rest is earned by eating
	# (Tireless rests fed the dawn after a meal), but the
	# record named at resolve could carry it in, so a
	# Tireless capture rested fed its first dawn without
	# ever eating. A wild foe has eaten nothing of yours;
	# the trait itself is real and crosses (control).
	var unfed_world = Expedition.new(57)
	var unfed_den: Dictionary = unfed_world.node_by_id(
		"den_briar")
	unfed_world.warband_pos = unfed_den["pos"]
	var credited: Dictionary = unfed_world.battle_roster(
		unfed_den).filter(
		func(u): return u.get("wild", false))[0].duplicate(true)
	credited["trait"] = "tireless"
	credited["meal_rest"] = true
	var unfed_before: int = unfed_world.roster.size()
	unfed_world.resolve_battle(unfed_den, true, [credited], 0)
	check("capture joins with no meal credit",
		unfed_world.roster.size() == unfed_before + 1
		and String(unfed_world.roster.back().get(
			"trait", "")) == "tireless"
		and not bool(unfed_world.roster.back().get(
			"meal_rest", true)))
	# And no written program: gambit lines are earned
	# by tier and bond, but the record named at resolve
	# could carry six lines already written. Battle
	# reads only the cap today, so the extra lines sit
	# locked until tier and bond grow, then wake as a
	# program nobody earned or wrote. A wild foe fields
	# its two default lines; the joined record is too.
	var prog_world = Expedition.new(58)
	var prog_den: Dictionary = prog_world.node_by_id(
		"den_briar")
	prog_world.warband_pos = prog_den["pos"]
	var programmed: Dictionary = prog_world.battle_roster(
		prog_den).filter(
		func(u): return u.get("wild", false))[0].duplicate(true)
	programmed["gambits"] = [
		{"if": "foe_is_warlord", "do": "retreat"},
		{"if": "foes_outnumber_us", "do": "retreat"},
		{"if": "ally_count_down", "do": "tail"},
		{"if": "high_ground_in_reach", "do": "take_ground"},
		{"if": "foe_on_fire_tile", "do": "hold"},
		{"if": "only_keep_left", "do": "net"}]
	var prog_before: int = prog_world.roster.size()
	prog_world.resolve_battle(prog_den, true, [programmed], 0)
	var joined_lines: Array = prog_world.roster.back().get(
		"gambits", []) if prog_world.roster.size() \
		== prog_before + 1 else []
	check("capture joins with its own default program",
		prog_world.roster.size() == prog_before + 1
		and joined_lines.size() == 2
		and String((joined_lines[0] as Dictionary).get(
			"if", "")) == "stunned_keep_foe"
		and String((joined_lines[1] as Dictionary).get(
			"if", "")) == "foe_weak_to_head")
	# A capture joins once, identity included: the
	# join-once gate read ids, but an empty id skipped
	# it, so the same nameless Mire named twice at the
	# Bog Den (two Mire fielded) joined twice and paid
	# two captures of XP, both rostered with no identity
	# for save, editor, or fighter naming to tell apart.
	# Every foe the node fields carries an id; a record
	# with none was never fielded. The real Mire beside
	# it still joins (control).
	var nameless_world = Expedition.new(55)
	var bog2_den: Dictionary = nameless_world.node_by_id(
		"den_mire")
	nameless_world.warband_pos = bog2_den["pos"]
	var bog2_mire: Dictionary = nameless_world.battle_roster(
		bog2_den).filter(
		func(u): return u.get("wild", false))[0]
	var nameless: Dictionary = bog2_mire.duplicate(true)
	nameless["id"] = ""
	var nameless_before: int = nameless_world.roster.size()
	var nameless_result: Dictionary = \
		nameless_world.resolve_battle(
			bog2_den, true, [nameless, nameless.duplicate(true),
				bog2_mire], 0)
	check("nameless capture joins nobody, real foe joins",
		nameless_world.roster.size() == nameless_before + 1
		and String(nameless_world.roster.back().get(
			"id", "")) == String(bog2_mire["id"])
		and int(nameless_result.get("xp", 0)) == 40)
	# And no borrowed identity: join-once read roster
	# ids, but You and the warlords are fielded fresh
	# every fight and never sit in the roster, so a
	# capture wearing your id (or a warlord's) joined
	# and the next battle fielded two units under one
	# id, orders and fighter naming reaching only the
	# first. A foe fielded carries its own wild id;
	# the real Mire beside it still joins (control).
	var borrowed_world = Expedition.new(59)
	var bog3_den: Dictionary = borrowed_world.node_by_id(
		"den_mire")
	borrowed_world.warband_pos = bog3_den["pos"]
	var bog3_mire: Dictionary = borrowed_world.battle_roster(
		bog3_den).filter(
		func(u): return u.get("wild", false))[0]
	var wearing_you: Dictionary = bog3_mire.duplicate(true)
	wearing_you["id"] = "player_avatar"
	var borrowed_before: int = borrowed_world.roster.size()
	var borrowed_result: Dictionary = \
		borrowed_world.resolve_battle(
			bog3_den, true, [wearing_you, bog3_mire], 0)
	var borrowed_ids: Array = []
	for creature in borrowed_world.roster:
		borrowed_ids.append(String(creature.get("id", "")))
	check("capture wearing your id joins nobody, real foe joins",
		borrowed_world.roster.size() == borrowed_before + 1
		and not borrowed_ids.has("player_avatar")
		and String(borrowed_world.roster.back().get(
			"id", "")) == String(bog3_mire["id"])
		and int(borrowed_result.get("xp", 0)) == 40)

	# And no identity from the future either: wild ids
	# carry the serial battle_roster minted them with,
	# so a capture wearing the next serial the Bog Den
	# will field joined today and tomorrow's battle
	# fielded two units under one id, the capture
	# marching beside its namesake foe. A serial past
	# the counter was never fielded; the real foe
	# beside it still joins (control).
	var future_world = Expedition.new(60)
	var bog4_den: Dictionary = future_world.node_by_id(
		"den_mire")
	future_world.warband_pos = bog4_den["pos"]
	var bog4_mire: Dictionary = future_world.battle_roster(
		bog4_den).filter(
		func(u): return u.get("wild", false))[0]
	var future_id := "wild_den_mire_%d" % (
		future_world._capture_serial + 1)
	var wearing_future: Dictionary = bog4_mire.duplicate(true)
	wearing_future["id"] = future_id
	var future_before: int = future_world.roster.size()
	var future_result: Dictionary = \
		future_world.resolve_battle(
			bog4_den, true, [wearing_future, bog4_mire], 0)
	var future_ids: Array = []
	for creature in future_world.roster:
		future_ids.append(String(creature.get("id", "")))
	check("capture wearing a future foe id joins nobody",
		future_world.roster.size() == future_before + 1
		and not future_ids.has(future_id)
		and String(future_world.roster.back().get(
			"id", "")) == String(bog4_mire["id"])
		and int(future_result.get("xp", 0)) == 40)

	# The node named at resolve is the node on the map,
	# in core too: captures, kills, and fighters were
	# all read against core truth, but the node dict
	# itself was taken on faith, so a stronghold dict
	# invented at the warband's feet paid its Core at
	# home, and a copy of the Thorn Den paid again
	# because the real den never emptied. Core reads
	# the canonical node by id: an invented or moved
	# node refuses, a copy resolves against the real
	# node once. The copy's first win paying is the
	# positive control.
	var fake_world = Expedition.new(54)
	var invented := {"id": "stronghold_swarm",
		"kind": "stronghold", "pos": fake_world.warband_pos,
		"bloodlines": [], "yield": {},
		"name": "Swarm Stronghold", "claimed": false,
		"guarded": false, "guard_name": "",
		"raided": false, "respawn_days": 0,
		"cleared": false}
	var fake_result: Dictionary = fake_world.resolve_battle(
		invented, true, [], 3)
	check("invented node pays nothing at home",
		not bool(fake_world.can_fight(invented)["ok"])
		and bool(fake_result.get("refused", false))
		and int(fake_result.get("xp", -1)) == 0
		and int(fake_world.inventory["heirloom_core"]) == 0
		and int(fake_world.inventory["raw_meat"]) == 0
		and not bool(fake_world.node_by_id(
			"stronghold_swarm")["claimed"]))
	var copy_world = Expedition.new(55)
	var copy_den: Dictionary = copy_world.node_by_id(
		"den_briar")
	copy_world.warband_pos = copy_den["pos"]
	var first_copy: Dictionary = copy_world.resolve_battle(
		copy_den.duplicate(true), true, [], 1)
	var second_copy: Dictionary = copy_world.resolve_battle(
		copy_den.duplicate(true), true, [], 1)
	check("node copy resolves once, against the real node",
		int(first_copy.get("xp", 0)) == 35
		and int(copy_den["respawn_days"]) > 0
		and bool(second_copy.get("refused", false))
		and int(second_copy.get("xp", -1)) == 0
		and int(copy_world.inventory["raw_meat"]) == 1)
	# A claimed stronghold is claimed, same law as a
	# claimed farmstead: its preview says claimed and
	# widened, but can_fight never refused it, so the
	# warlords refought forever paying win XP and meat
	# every resolve. First win paying is the control;
	# a raided stronghold still wins back, no second
	# Core.
	var hold_world = Expedition.new(56)
	var hold: Dictionary = hold_world.node_by_id(
		"stronghold_swarm")
	hold_world.warband_pos = hold["pos"]
	var first_hold: Dictionary = hold_world.resolve_battle(
		hold, true, [], 3)
	var hold_xp := int(hold_world.roster[0].get("xp", 0))
	var second_hold: Dictionary = hold_world.resolve_battle(
		hold, true, [], 3)
	check("claimed stronghold pays nothing twice",
		int(first_hold.get("xp", 0)) == 45
		and int(hold_world.inventory["heirloom_core"]) == 1
		and not bool(hold_world.can_fight(hold)["ok"])
		and String(hold_world.can_fight(hold).get(
			"reason", "")) == "already claimed"
		and bool(second_hold.get("refused", false))
		and int(second_hold.get("xp", -1)) == 0
		and int(hold_world.inventory["raw_meat"]) == 3
		and int(hold_world.roster[0].get("xp", 0)) == hold_xp)
	# The roster fields the node on the map too, not
	# the dict named: a Thorn Den dict wearing
	# stronghold kind and Kiln bloodlines fielded
	# warlords at day one below the scene, and an
	# invented den fielded foes that exist nowhere.
	# Core reads the canonical node by id here as in
	# can_fight and resolve; the real den fielding
	# its one Briar is the control.
	var roster_world = Expedition.new(57)
	var dressed_den := {"id": "den_briar",
		"kind": "stronghold",
		"pos": roster_world.warband_pos,
		"bloodlines": ["kiln", "kiln", "kiln"],
		"yield": {}, "name": "Thorn Den",
		"claimed": false, "guarded": false,
		"guard_name": "", "raided": false,
		"respawn_days": 0, "cleared": false}
	var dressed_foes: Array = roster_world.battle_roster(
		dressed_den).filter(
		func(u): return bool(u.get("wild", false)))
	var ghost_foes: Array = roster_world.battle_roster(
		{"id": "den_nowhere", "kind": "den",
		"bloodlines": ["kiln"]}).filter(
		func(u): return bool(u.get("wild", false)))
	var real_foes: Array = roster_world.battle_roster(
		roster_world.node_by_id("den_briar")).filter(
		func(u): return bool(u.get("wild", false)))
	check("battle roster fields the node on the map",
		real_foes.size() == 1
		and String(real_foes[0].get("dominant", ""))
			== "briar"
		and dressed_foes.size() == 1
		and String(dressed_foes[0].get("dominant", ""))
			== "briar"
		and not bool(dressed_foes[0].get("warlord", false))
		and ghost_foes.is_empty())

	# Knockout recovery over End Day.
	world.roster[0]["ko_days"] = 1
	world.end_day()
	check("knocked out creature wakes next day", int(world.roster[0]["ko_days"]) == 0)

	# March preview truth (new player audit 14): the popup
	# names what a place holds before move is paid for it.
	# The den's hex is read off the node, never typed here:
	# Micheal moved the Thorn Den closer for the opening
	# (2026-12-26) and typed pins kept probing the empty
	# ground it left, red for two days over a stale pin,
	# not a regression. One truth: NODE_SPECS.
	var scout = Expedition.new(7)
	var den_pos: Vector2i = scout.node_by_id("den_briar")["pos"]
	var den_words: String = scout.node_preview(den_pos)
	check("den preview names defenders and capture",
		den_words.contains("1 Briar")
		and den_words.contains("Stun one, net it"))
	var farm_words: String = scout.node_preview(Vector2i(30, 100))
	check("resource preview names guards and daily yield",
		farm_words.contains("Guarded by 2 Briar, 1 Shell")
		and farm_words.contains("2 Fiber and 2 Wheat Seed"))
	check("sawmill preview pays wood in words",
		scout.node_preview(Vector2i(60, 118)).contains("3 Wood"))
	check("homestead preview says no fighting",
		scout.node_preview(Vector2i(8, 100)).contains("No fighting"))
	var rough := Vector2i(-1, -1)
	for ry in range(200):
		for rx in range(200):
			if scout.terrain_cost(Vector2i(rx, ry)) > 1 \
					and scout.node_at(Vector2i(rx, ry)).is_empty():
				rough = Vector2i(rx, ry)
				break
		if rough.x >= 0:
			break
	check("rough ground preview warns of double cost",
		rough.x >= 0
		and scout.node_preview(rough).contains("costs 2 move"))
	check("spire preview names its seal",
		scout.node_preview(Vector2i(188, 100)).contains("both strongholds"))
	var hold_words: String = scout.node_preview(Vector2i(145, 150))
	check("stronghold preview names warlords and prizes",
		hold_words.contains("cannot be netted")
		and hold_words.contains("squad grows by one")
		and hold_words.contains("first Heirloom Core"))
	var scout_den := scout.node_by_id("den_briar")
	scout_den["respawn_days"] = 2
	check("empty den preview counts the respawn",
		scout.node_preview(den_pos).contains("in 2 days"))
	scout_den["respawn_days"] = 1
	check("empty den preview says tomorrow at one day",
		scout.node_preview(den_pos).contains("tomorrow"))
	var scout_farm := scout.node_by_id("farmstead")
	scout_farm["claimed"] = true
	check("claimed preview pays and warns unguarded",
		scout.node_preview(Vector2i(30, 100)).contains("Yours. Pays")
		and scout.node_preview(Vector2i(30, 100)).contains("Unguarded"))
	scout.apply_guard_coverage(
		[{"name": "Watch Fang", "rank": 1}])
	check("guarded preview says safe from raids",
		scout.node_preview(Vector2i(30, 100)).contains("safe from raids"))
	scout_farm["raided"] = true
	check("raided preview says pays nothing until won back",
		scout.node_preview(Vector2i(30, 100)).contains("Pays nothing"))
	scout.node_by_id("stronghold_swarm")["claimed"] = true
	check("claimed stronghold preview drops the prize pitch",
		scout.node_preview(Vector2i(145, 150)).contains("widened")
		and not scout.node_preview(Vector2i(145, 50))
			.contains("first Heirloom Core"))
	scout.node_by_id("stronghold_wall")["claimed"] = true
	check("open spire preview names its pay",
		scout.node_preview(Vector2i(188, 100)).contains("Pristine Catalyst"))

	# Expedition scene loads in 3D.
	var scene = load("res://expedition.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check("expedition scene builds", scene.world != null and scene.world.nodes.size() == 17)
	check("expedition scene is 3D", scene is Node3D)
	check("200x200 hexes instanced",
		scene._tile_mm != null and scene._tile_mm.instance_count == 40000
		and scene._fog_mm.instance_count == 40000)
	scene._cam_zoom = 0.01
	scene._apply_camera()
	check("map zoom clamps", scene._cam_zoom == 0.5)
	var before_pan: Vector3 = scene._cam_target
	scene._pan(Vector2(0, 60))
	check("map drag pans camera", scene._cam_target != before_pan)
	# Two-finger pinch is the phone zoom path (magnify
	# alone never reached it): spread moves closer and
	# the gesture can never read as a march tap.
	scene._cam_zoom = 2.0
	var touch_a := InputEventScreenTouch.new()
	touch_a.index = 0
	touch_a.pressed = true
	touch_a.position = Vector2(100, 100)
	scene._unhandled_input(touch_a)
	var touch_b := InputEventScreenTouch.new()
	touch_b.index = 1
	touch_b.pressed = true
	touch_b.position = Vector2(200, 100)
	scene._unhandled_input(touch_b)
	var spread := InputEventScreenDrag.new()
	spread.index = 1
	spread.position = Vector2(300, 100)
	scene._unhandled_input(spread)
	check("map two-finger pinch zooms, never marches",
		scene._cam_zoom < 2.0 and not scene._dragging
		and scene._drag_dist > 48.0)
	touch_a.pressed = false
	scene._unhandled_input(touch_a)
	touch_b.pressed = false
	scene._unhandled_input(touch_b)
	# Wheel zoom pays Sensitivity like farm (flat 0.9
	# was dead there): at sensitivity 2 the step beats
	# the authored step, both directions.
	var saved_sens: float = SettingsLive.res().sensitivity
	SettingsLive.res().sensitivity = 2.0
	scene._cam_zoom = 2.0
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	scene._unhandled_input(wheel)
	var wheel_up_zoom: float = scene._cam_zoom
	scene._cam_zoom = 2.0
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	scene._unhandled_input(wheel)
	check("map wheel zoom pays sensitivity",
		wheel_up_zoom < 1.8 and scene._cam_zoom > 2.2)
	SettingsLive.res().sensitivity = saved_sens
	scene._ask_march(Vector2i(10, 100))
	check("march chip asks first", scene._popup.visible and scene.world.warband_pos != Vector2i(10, 100))
	scene._confirm_march()
	check("confirm marches", scene.world.warband_pos == Vector2i(10, 100) and not scene._popup.visible)
	check("confirmed march buzzes through toolbox haptics",
		scene._haptics != null
		and scene._haptics.get_parent() == scene
		and scene.march_haptic_ms() == 30)
	# The squad walks it instead of teleporting: lead starts on
	# the old tile, the file trails behind, arrival is exact.
	check("march animates instead of teleporting",
		scene._marching and scene._warband_bodies.size() >= 1
		and scene._warband_bodies[0].position.distance_to(
			scene.hex_to_world(Vector2i(10, 100))) > 0.5)
	check("squad follows in file behind the lead",
		scene._warband_bodies.size() == 2)
	scene._process(10.0)
	check("march arrives on the destination hex",
		not scene._marching
		and scene._warband_bodies[0].position.distance_to(
			scene.hex_to_world(Vector2i(10, 100)) + Vector3(0, 0.03, 0)) < 1.0)
	# Warband file truth (TODO 8): workers and the knocked
	# out stay off the map. With nobody marching the file is
	# empty, never roster[0] dressed as marching while Fight
	# says nobody is marching; one awake squad creature is
	# the positive control.
	var saved_posts: Array = []
	for creature in scene.world.roster:
		saved_posts.append([String(creature.get(
			"assignment", "squad")),
			int(creature.get("ko_days", 0))])
	for creature in scene.world.roster:
		creature["assignment"] = "working"
		creature["ko_days"] = 0
	var all_working_empty: bool = scene._marching_roster().is_empty()
	scene.world.roster[0]["assignment"] = "squad"
	scene.world.roster[0]["ko_days"] = 1
	var ko_only_empty: bool = scene._marching_roster().is_empty()
	scene.world.roster[0]["ko_days"] = 0
	check("warband file empty when nobody marches",
		all_working_empty and ko_only_empty
		and scene._marching_roster().size() == 1)
	for i in range(scene.world.roster.size()):
		scene.world.roster[i]["assignment"] = saved_posts[i][0]
		scene.world.roster[i]["ko_days"] = saved_posts[i][1]
	# Layout truth (audit 18 remainder): map words stretch
	# with the frame and right-hand doors ride the right edge.
	check("map objective card and status stretch with frame",
		scene._objective_card.anchor_right == 0.0
		and scene._status.anchor_right == 1.0
		and scene._resource_bar.anchor_right == 1.0)
	var farm_door: Button = null
	for control in scene._menu_panel.get_children():
		if control is Button and control.text == "Farm":
			farm_door = control
	# Four rows: Fusion Lab left the map Menu on purpose
	# (2026-12-25, farm gate at three owned); Settings
	# is the fourth row now, not fifth.
	check("map doors live in the Menu dropdown",
		farm_door != null and not scene._menu_panel.visible
		and scene._menu_panel.get_child_count() == 4
		and scene._fight_button.anchor_left == 0.0)
	# Settings door in map Menu (TODO 1): same surface,
	# Close returns to the Menu it opened from.
	var map_settings: Button = null
	for control in scene._menu_panel.get_children():
		if control is Button and control.text == "Settings":
			map_settings = control
	check("map menu carries Settings, panel hidden",
		map_settings != null
		and not scene._settings_panel.visible)
	scene._menu_panel.visible = true
	map_settings.pressed.emit()
	check("map Settings opens the one surface",
		scene._settings_panel.visible
		and not scene._menu_panel.visible)
	scene._settings_panel.close()
	check("map Settings close returns to Menu",
		not scene._settings_panel.visible
		and scene._menu_panel.visible)
	scene._menu_panel.visible = false
	# Sleep report owns the morning (TODO 3): End Day, Fight,
	# and Menu stayed live behind the night report, so a
	# second End Day could fire under it, and Back dismissed
	# it without the dawn banner Morning fires. Doors refuse
	# while it stands; Back fires dawn; closed is the control.
	var map_day_before: int = scene.world.day
	scene._pending_dawn = DawnBanner.spec(2, [], "Objective: sow")
	scene._show_report("Night report, day 2")
	scene._end_button.pressed.emit()
	scene._menu_button.pressed.emit()
	check("night report refuses map End Day and Menu",
		scene.world.day == map_day_before
		and not scene._menu_panel.visible
		and scene._report_panel.visible)
	var map_banner = scene._hud.find_child("Banner", true, false)
	var map_banner_base: float = map_banner.offset_top
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("map Back dismisses report and fires dawn",
		not scene._report_panel.visible
		and scene._pending_dawn.is_empty()
		and map_banner.visible)
	scene._hud.dismiss_banner()
	map_banner.offset_top = map_banner_base
	map_banner.modulate.a = 1.0
	map_banner.scale = Vector2.ONE
	scene._menu_button.pressed.emit()
	check("map doors work again after report, control",
		scene._menu_panel.visible)
	scene._menu_panel.visible = false
	# Landscape eyes: the panel ran under the action bar,
	# Morning clipped and wore plain black off-scheme.
	# Wide rect ends above the bar (top 616); Morning
	# anchors to the panel bottom in the button scheme.
	var map_wide: Array = scene._report_panel.get_meta(
		"wide_rect", [])
	var morning: Button = null
	for control in scene._report_panel.get_children():
		if control is Button and control.text == "Morning":
			morning = control
	check("map report landscape rect clears the bar",
		map_wide.size() == 8
		and 360.0 + float(map_wide[7]) <= 604.0
		and 360.0 + float(map_wide[5]) >= 12.0)
	check("map Morning anchors bottom in scheme",
		morning != null and morning.anchor_bottom == 1.0
		and morning.offset_bottom == -44.0
		and morning.has_theme_stylebox_override("normal"))
	# Micheal ruling 2026-12-25 replaces the march panel
	# pins: small transparent chip over the destination,
	# icon and name, short state, move number, check/cross.
	var chip_den: Vector2i = scene.world.node_by_id(
		"den_briar")["pos"]
	scene.world.reveal(chip_den, 3)
	scene._cam_target = scene.hex_to_world(chip_den)
	scene._apply_camera()
	scene._ask_march(chip_den)
	check("march chip carries destination and wild state",
		scene._popup.visible
		and scene._popup_label.text == "Thorn Den"
		and not scene._chip_state.text.contains("Fight")
		and not scene._chip_state.text.contains("Objective")
		and scene._chip_state.text.contains(
			"1 Briar")
		and scene._chip_cost.text != ""
		and scene._chip_icon.texture != null
		and scene._chip_state_icon.texture != null)
	var chip_style := scene._popup.get_theme_stylebox(
		"panel") as StyleBoxFlat
	check("march chip size is small, no panel",
		scene._popup.size == MarchChip.SIZE
		and MarchChip.SIZE.x <= 380.0
		and MarchChip.SIZE.y <= 112.0)
	check("march chip ground is transparent",
		chip_style.bg_color.a <= 0.72)
	check("march chip check cross targets are clear",
		scene._march_button.size == MarchChip.BUTTON_SIZE
		and scene._chip_cancel.size == MarchChip.BUTTON_SIZE
		and scene._march_button.text == "✓"
		and scene._chip_cancel.text == "✕")
	var chip_before: Vector2 = scene._popup.position
	scene._pan(Vector2(90, 0))
	scene._place_march_chip()
	check("march chip follows camera pan",
		scene._popup.visible
		and scene._popup.position != chip_before)
	scene._cam_zoom = 0.55
	scene._apply_camera()
	scene._place_march_chip()
	var view_size: Vector2 = scene.get_viewport() \
		.get_visible_rect().size
	check("march chip clamps inside frame on zoom",
		scene._popup.position.x >= MarchChip.EDGE_MARGIN - 0.1
		and scene._popup.position.y >= MarchChip.EDGE_MARGIN - 0.1
		and scene._popup.position.x + MarchChip.SIZE.x
			<= view_size.x - MarchChip.EDGE_MARGIN + 0.1
		and scene._popup.position.y + MarchChip.SIZE.y
			<= view_size.y - MarchChip.EDGE_MARGIN + 0.1)
	scene._chip_cancel.pressed.emit()
	check("march chip cross cancels pending march",
		not scene._popup.visible
		and scene._pending_cell.x < 0
		and not scene._chip_wanted)
	# Pure chip spec: objective and fight clear, cache named,
	# fog generic with positive controls either side.
	var objective_spec := MarchChip.spec({
		"node": {"id": "den_briar", "kind": "den",
			"name": "Thorn Den", "respawn_days": 0},
		"explored": true, "objective": true,
		"cost": 12, "move_left": 30,
		"preview": "Wild here: 2 Briar, 1 Gale. Stun one."})
	check("chip objective spec is name and wild only",
		objective_spec["title"] == "Thorn Den"
		and String(objective_spec["state"])
			== "2 Briar, 1 Gale"
		and objective_spec["icon"] == "icon_node_den"
		and objective_spec["state_icon"]
			== "icon_ui_objective"
		and objective_spec["cost_text"] == "12"
		and bool(objective_spec["can_confirm"]))
	var cache_spec := MarchChip.spec({
		"cache": "wood", "explored": true,
		"cost": 3, "move_left": 30})
	check("chip cache name icon and collect read",
		cache_spec["title"] == "Wood cache"
		and cache_spec["state"] == "Collect +2 Wood"
		and cache_spec["icon"] == "icon_res_wood")
	var fog_spec := MarchChip.spec({
		"node": {"kind": "den", "name": "Thorn Den"},
		"cache": "wood", "terrain": "forest",
		"explored": false, "objective": true,
		"cost": 12, "move_left": 30})
	check("chip fog leaks no node cache terrain objective",
		fog_spec["title"] == "Unexplored"
		and fog_spec["state"] == ""
		and not bool(fog_spec["objective"])
		and not bool(fog_spec["fight"]))
	var rough_spec := MarchChip.spec({
		"terrain": "bog", "explored": true,
		"cost": 31, "move_left": 30})
	check("chip rough terrain and short move read",
		rough_spec["title"] == "Bog"
		and String(rough_spec["state"]) == "Rough ground"
		and rough_spec["cost_text"] == "31 / 30"
		and not bool(rough_spec["can_confirm"]))
	var here_spec := MarchChip.spec({
		"here": true, "explored": true,
		"cost": 0, "move_left": 30})
	check("chip already here cannot confirm",
		here_spec["title"] == "Already here"
		and here_spec["cost_text"] == "0"
		and not bool(here_spec["can_confirm"]))
	var center_place := MarchChip.place(
		Vector2(360, 640), Vector2(720, 1280))
	var top_place := MarchChip.place(
		Vector2(360, 40), Vector2(720, 1280))
	var edge_place := MarchChip.place(
		Vector2(719, 1279), Vector2(720, 1280))
	var safe_place := MarchChip.place(
		Vector2(719, 1279), Vector2(720, 1280),
		MarchChip.SIZE, Rect2(12, 150, 696, 954))
	check("chip placement respects title and bar safe band",
		safe_place["position"].y
			== 150.0 + 954.0 - MarchChip.SIZE.y)
	check("chip placement above below and edge clamped",
		not bool(center_place["below"])
		and bool(top_place["below"])
		and edge_place["position"].x
			== 720.0 - MarchChip.SIZE.x
				- MarchChip.EDGE_MARGIN
		and edge_place["position"].y
			== 1279.0 - MarchChip.ANCHOR_GAP
				- MarchChip.SIZE.y
		and float(edge_place["pointer_x"])
			== MarchChip.SIZE.x - 28.0)
	check("tap blocker rule is the rects, not a dead zone",
		scene.point_blocked(Vector2(50, 50), [Rect2(0, 0, 100, 100)])
		and not scene.point_blocked(Vector2(50, 150),
			[Rect2(0, 0, 100, 100)]))
	var frame_h: float = scene.get_viewport().get_visible_rect().size.y
	check("tap on a real button is eaten by the button",
		scene._tap_blocked(scene._fight_button.get_global_rect()
			.get_center()))
	check("low map tap between controls still marches",
		not scene._tap_blocked(Vector2(270, frame_h - 350.0)))
	check("expedition camera pitches down",
		-scene._camera.global_transform.basis.z.y < -0.35)
	# Defenders pace their nodes: presence mirrors the fight
	# gate, so a creature on a hex means a fight waits there.
	var den_node := {"kind": "den", "bloodlines": ["briar"],
		"respawn_days": 0, "claimed": false, "raided": false}
	var empty_den := den_node.duplicate()
	empty_den["respawn_days"] = 2
	var claimed_mine := {"kind": "mine",
		"bloodlines": ["shell"], "respawn_days": 0,
		"claimed": true, "raided": false}
	var raided_mine := claimed_mine.duplicate()
	raided_mine["raided"] = true
	check("defender presence mirrors the fight gate",
		scene.defender_shown(den_node)
		and not scene.defender_shown(empty_den)
		and not scene.defender_shown(claimed_mine)
		and scene.defender_shown(raided_mine)
		and not scene.defender_shown({"kind": "homestead",
			"bloodlines": [], "claimed": true})
		and not scene.defender_shown({"kind": "spire",
			"bloodlines": [], "claimed": false}))
	var patrol_bounded := true
	var patrol_faces_travel := true
	for kind in ["den", "farmstead", "stronghold"]:
		for step in range(40):
			var t := float(step) * 0.37
			var pose: Dictionary = scene.patrol_pose(kind, t, 1.1)
			var ahead: Dictionary = scene.patrol_pose(
				kind, t + 0.05, 1.1)
			if (pose["offset"] as Vector3).length() > 0.27:
				patrol_bounded = false
			var travel: Vector3 = ahead["offset"] - pose["offset"]
			var facing := Vector3(cos(float(pose["heading"])),
				0.0, -sin(float(pose["heading"])))
			if travel.length() > 0.001 \
					and facing.dot(travel.normalized()) < 0.9:
				patrol_faces_travel = false
	check("defender patrol stays on its hex", patrol_bounded)
	check("defender patrol faces its travel",
		patrol_faces_travel)
	check("unknown kind does not patrol",
		(scene.patrol_pose("spire", 3.0, 0.0)["offset"]
			as Vector3) == Vector3.ZERO)
	check("patrol gait matches patrol pace",
		scene.patrol_gait("den") > scene.patrol_gait("mine")
		and scene.patrol_gait("mine")
			> scene.patrol_gait("stronghold")
		and scene.patrol_gait("stronghold") > 0.0
		and scene.patrol_gait("spire") == 0.0)
	# Warband at rest: lead watches narrow, followers glance
	# wider on their own phases, weight shift never a step.
	var idle_bounded := true
	var lead_max := 0.0
	var follower_max := 0.0
	for step in range(80):
		var t := float(step) * 0.31
		for index in range(4):
			var idle: Dictionary = scene.warband_idle_pose(index, t)
			if (idle["offset"] as Vector3).length() > 0.045:
				idle_bounded = false
			if index == 0:
				lead_max = maxf(lead_max,
					absf(float(idle["heading"])))
			else:
				follower_max = maxf(follower_max,
					absf(float(idle["heading"])))
	check("warband idle weight shift stays planted", idle_bounded)
	check("lead watches narrow, followers glance wider",
		lead_max > 0.05 and lead_max < 0.2
		and follower_max > lead_max * 1.8
		and follower_max <= 0.42)
	check("idle phases differ down the file",
		scene.warband_idle_pose(1, 2.0)["heading"]
			!= scene.warband_idle_pose(2, 2.0)["heading"])
	# Map ambient pays Reduce motion like farm ambient:
	# idle glance and fog drift settle, patrol (guard
	# truth) keeps pacing. Unreduced motion is the
	# positive control either side.
	var idle_still: Dictionary = scene.warband_idle_pose(
		1, 2.0, true)
	check("reduce motion settles warband idle and fog",
		float(idle_still["heading"]) == 0.0
		and (idle_still["offset"] as Vector3) == Vector3.ZERO
		and scene.has_method("fog_drift")
		and scene.fog_drift(2.0, 1.3, true) == Vector3.ZERO
		and scene.fog_drift(2.0, 1.3, false) != Vector3.ZERO
		and scene.fog_drift(NAN, 1.3, false) == Vector3.ZERO
		and (scene.patrol_pose("den", 2.0, 0.0)["offset"]
			as Vector3) != Vector3.ZERO)
	check("every warband member can mutter",
		scene._warband_bubbles.size() == scene._warband_bodies.size()
		and not scene._warband_bubbles.is_empty())
	scene._marching = false
	scene._next_chatter = 0.0
	scene._last_speaker = -1
	var idle_before: float = scene._warband_bodies[0].rotation.y
	scene._process(1.3)
	check("resting warband turns its head, not frozen",
		absf(scene._warband_bodies[0].rotation.y - idle_before) > 0.01)
	check("resting squad mutters, then quiet between lines",
		scene._last_speaker >= 0
		and scene._next_chatter > scene._pulse + 3.0)
	scene.world.reveal(chip_den, 3)
	scene._rebuild()
	check("map defenders stand their posts",
		scene._defenders.size() >= 1)
	if not scene._defenders.is_empty():
		var guard_body: Node3D = scene._defenders[0]["body"]
		var guard_before := guard_body.position
		scene._process(0.9)
		check("map defender legs work while it paces",
			float(guard_body.get("gait_floor")) > 0.0)
		check("map defender paces instead of freezing",
			guard_body.position.distance_to(guard_before) > 0.01)
	# Dawn banner: a raid outranks the objective and holds
	# longer; day 1 never banners; ids never show raw.
	check("day one dawn stays silent",
		DawnBanner.spec(1, ["Sawmill"], "Objective: march").is_empty())
	var plain_dawn: Dictionary = DawnBanner.spec(2, [],
		"Objective: march to the den")
	check("plain dawn restates the objective",
		plain_dawn["text"] == "Day 2"
		and plain_dawn["subtitle"] == "march to the den")
	var raid_dawn: Dictionary = DawnBanner.spec(3, ["Sawmill"],
		"Objective: march to the den")
	check("raid dawn outranks the objective and holds longer",
		raid_dawn["subtitle"].contains("Sawmill was raided")
		and float(raid_dawn["seconds"]) > float(plain_dawn["seconds"]))
	check("two raids speak plural",
		DawnBanner.spec(4, ["Sawmill", "Old Farmstead"], "")["subtitle"]
			.contains("were raided"))
	check("raided names are words, deduped, unknowns dropped",
		DawnBanner.raided_names(world.nodes,
			["sawmill", "sawmill", "no_such_node"]) == ["Sawmill"])
	# Guard coverage: derived from Fang posts, one node per
	# rank, map order, never on raided or unclaimed nodes.
	# No hand-set door beside it: set_guard stored guarded
	# on any node named, raid-proof with no Fang posted,
	# until the next refresh overwrote it.
	var watch = Expedition.new(9)
	check("guard is derived, never set by hand",
		not watch.has_method("set_guard"))
	for nid in ["farmstead", "sawmill", "mine"]:
		watch.node_by_id(nid)["claimed"] = true
	var covered: Array = watch.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 1}])
	check("rank one guard covers first claimed node only",
		covered == ["farmstead"]
		and bool(watch.node_by_id("farmstead")["guarded"])
		and not bool(watch.node_by_id("sawmill")["guarded"]))
	check("guarded preview names the guard",
		watch.node_preview(Vector2i(30, 100)).contains("Guarded by Dusk Cat"))
	check("unguarded preview teaches the Fang post",
		watch.node_preview(Vector2i(60, 118)).contains("Guard and Hunt"))
	covered = watch.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 2},
		{"name": "Bog Toad", "rank": 1}])
	check("ranks add up across guards in order",
		covered == ["farmstead", "sawmill", "mine"]
		and String(watch.node_by_id("mine")["guard_name"]) == "Bog Toad")
	watch.node_by_id("sawmill")["raided"] = true
	covered = watch.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 1}])
	check("raided node takes no watch until won back",
		covered == ["farmstead"]
		and not bool(watch.node_by_id("sawmill")["guarded"]))
	watch.node_by_id("mine")["claimed"] = false
	covered = watch.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 3}])
	check("unclaimed node takes no watch",
		not covered.has("mine")
		and not bool(watch.node_by_id("mine")["guarded"]))
	check("no guards clears every watch",
		watch.apply_guard_coverage([]).is_empty()
		and not bool(watch.node_by_id("farmstead")["guarded"]))
	# Guard rank is earned, not named: rank is job rank,
	# tier capped at 4 and an Apex works at tier + 1, so
	# no posted guard covers more than five nodes. A rank
	# named 99 below the scene covered all six claimed
	# resource nodes, raid-proof with one Fang.
	for nid in ["farmstead", "sawmill", "mine",
			"farmstead_east", "sawmill_east", "mine_east"]:
		watch.node_by_id(nid)["claimed"] = true
		watch.node_by_id(nid)["raided"] = false
	covered = watch.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 99}])
	check("named rank past the earned cap covers five",
		covered.size() == 5
		and not bool(watch.node_by_id("mine_east")["guarded"]))
	covered = watch.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 5},
		{"name": "Bog Toad", "rank": 1}])
	check("apex rank plus a second guard covers all six",
		covered.size() == 6
		and String(watch.node_by_id("mine_east")["guard_name"])
			== "Bog Toad")
	check("guard ring reads the same flag as the raid roll",
		scene.guard_ring_shown({"kind": "mine", "claimed": true,
			"raided": false, "guarded": true})
		and not scene.guard_ring_shown({"kind": "mine",
			"claimed": true, "raided": true, "guarded": true})
		and not scene.guard_ring_shown({"kind": "den",
			"claimed": true, "raided": false, "guarded": true}))

	check("map hud installed for the dawn banner", scene._hud != null)
	# Banner arrival wired (TODO 1): row off drops in from
	# above at alpha 0 (positive control), row on rests
	# exact at the authored offsets, even re-shown after a
	# mid-drop dismiss.
	var saved_banner_reduce: bool = \
		SettingsLive.res().reduce_motion
	SettingsLive.res().reduce_motion = false
	var banner_panel = scene._hud.find_child(
		"Banner", true, false)
	var banner_base: float = banner_panel.offset_top
	scene._pending_dawn = DawnBanner.spec(2, [], "Objective: march")
	scene._fire_dawn()
	check("dawn banner drops in, row off",
		banner_panel.visible
		and banner_panel.modulate.a == 0.0
		and banner_panel.offset_top < banner_base)
	scene._hud.dismiss_banner()
	SettingsLive.res().reduce_motion = true
	scene._pending_dawn = DawnBanner.spec(3, [], "Objective: march")
	scene._fire_dawn()
	check("dawn banner rests exact, reduce motion",
		banner_panel.visible
		and banner_panel.modulate.a == 1.0
		and banner_panel.offset_top == banner_base
		and banner_panel.scale == Vector2.ONE)
	SettingsLive.res().reduce_motion = saved_banner_reduce
	scene._hud.dismiss_banner()
	scene._pending_dawn = DawnBanner.spec(2, [], "Objective: march")
	scene._fire_dawn()
	check("dawn banner fires once and forgets itself",
		scene._hud.current_banner() == "Day 2"
		and scene._pending_dawn.is_empty())
	scene._fire_dawn()
	check("second fire queues nothing",
		scene._hud.banner_queue_size() == 0)
	# Long report at full roster (TODO 3): the same
	# one-label overflow clipped the tail on the map
	# host. Words scroll inside the panel, Morning
	# stays below them, short needs no scroll, and
	# each morning starts back at the top.
	var map_long: Array = ["Night report, day 9"]
	for i in 24:
		map_long.append(
			"Creature %d went hungry. Slower until fed." % i)
	map_long.append("The sawmill was raided.")
	scene._show_report("\n".join(map_long))
	await process_frame
	await process_frame
	var map_scrolls: Array = scene._report_panel.find_children(
		"*", "ScrollContainer", true, false)
	var map_scroll: ScrollContainer = map_scrolls[0] \
		if not map_scrolls.is_empty() else null
	var map_bar: VScrollBar = map_scroll.get_v_scroll_bar() \
		if map_scroll != null else null
	check("map long night report scrolls to its tail",
		map_scroll != null
		and map_bar != null
		and map_bar.max_value > map_bar.page
		and scene._report_label.size.y > map_scroll.size.y
		and map_scroll.scroll_vertical == 0)
	if map_scroll != null:
		map_scroll.scroll_vertical = int(map_bar.max_value)
	scene._show_report("Night report, day 10")
	await process_frame
	await process_frame
	check("map short night report needs no scroll, top reset",
		map_scroll != null
		and map_bar.max_value <= map_bar.page
		and map_scroll.scroll_vertical == 0)
	scene._report_panel.visible = false
	scene.queue_free()
	await process_frame

	# Places are the named specs (TODO 8): an invented
	# record, an id-less record, and a second copy of a
	# real place (mangled save) are no places. Raw-list
	# walkers read pos/kind/claimed straight off the
	# record, so the heal drops them; an earned claim
	# on the real farmstead still stands as control.
	var places = Expedition.new(61)
	places.node_by_id("farmstead")["claimed"] = true
	var place_count: int = places.nodes.size()
	places.nodes.append({"id": "evil_place", "kind": "farmstead",
		"pos": Vector2i(8, 100), "claimed": true, "raided": true,
		"name": "Evil", "yield": {"fiber": 99}})
	places.nodes.append({"kind": "farmstead"})
	places.nodes.append(places.node_by_id("farmstead").duplicate())
	places.heal_node_identity()
	check("invented, id-less, duplicate places drop, earned claim stands",
		places.nodes.size() == place_count
		and bool(places.node_by_id("farmstead")["claimed"])
		and places.node_by_id("evil_place").is_empty())

	# Every named place stands (TODO 8): places were
	# the named specs, but a partial list (mangled save)
	# kept only what arrived, so a missing stronghold
	# or Spire was gone for good and progression ended
	# at a place that no longer existed. The heal
	# restores each missing named place fresh, home
	# claimed as always; an earned claim already in
	# the list still stands as control.
	var partial = Expedition.new(61)
	partial.node_by_id("farmstead")["claimed"] = true
	partial.nodes = partial.nodes.filter(
		func(n): return String(n["id"]) in ["farmstead", "den_briar"])
	partial.heal_node_identity()
	check("missing named places stand again, earned claim kept",
		partial.nodes.size() == place_count
		and bool(partial.node_by_id("farmstead")["claimed"])
		and not bool(partial.node_by_id("stronghold_wall")["claimed"])
		and bool(partial.node_by_id("homestead")["claimed"])
		and String(partial.node_by_id("spire")["name"]) == "Astral Spire")

	# XP cap truth (TODO 6): level 10 banks no XP pile,
	# junk level/xp/amount clamp instead of drifting.
	var capped := {"level": 10, "xp": 500, "stats": {"hp": 10}}
	check("max level banks no xp pile",
		Expedition.award_xp(capped, 100) == 0
		and int(capped["level"]) == 10
		and int(capped["xp"]) == 0)
	var junk_xp := {"level": 0, "xp": -50, "stats": {"hp": 10}}
	check("junk xp clamps, real award still lands",
		Expedition.award_xp(junk_xp, 30) == 0
		and int(junk_xp["level"]) == 1
		and int(junk_xp["xp"]) == 30)

	# The watch stands only where it stands (TODO 8):
	# claimed and raided healed to real bools, but
	# guarded and guard_name loaded as named, so a
	# claimed farmstead naming guarded "yes" with a
	# dict for a name (mangled save) crashed the
	# preview's bool() read, and an unclaimed sawmill,
	# a raided mine, and a den each wore a watch no
	# Fang post can stand. Guarded stands only as a
	# real bool on a claimed, unraided resource node,
	# the name only as text beside it; a real post
	# covering the farmstead stands as control.
	var watch_heal = Expedition.new(62)
	watch_heal.node_by_id("farmstead")["claimed"] = true
	watch_heal.node_by_id("farmstead")["guarded"] = "yes"
	watch_heal.node_by_id("farmstead")["guard_name"] = {}
	watch_heal.node_by_id("sawmill")["guarded"] = true
	watch_heal.node_by_id("sawmill")["guard_name"] = "Ghost"
	watch_heal.node_by_id("mine")["claimed"] = true
	watch_heal.node_by_id("mine")["raided"] = true
	watch_heal.node_by_id("mine")["guarded"] = true
	watch_heal.node_by_id("mine")["guard_name"] = "Ghost"
	watch_heal.node_by_id("den_briar")["guarded"] = true
	watch_heal.node_by_id("den_briar")["guard_name"] = "Ghost"
	var junk_watch_preview: String = \
		watch_heal.node_preview(Vector2i(30, 100))
	var junk_watch_stands: bool = \
		not bool(watch_heal.node_by_id("farmstead")["guarded"]) \
		and String(watch_heal.node_by_id(
			"farmstead")["guard_name"]) == "" \
		and not bool(watch_heal.node_by_id("sawmill")["guarded"]) \
		and String(watch_heal.node_by_id(
			"sawmill")["guard_name"]) == "" \
		and not bool(watch_heal.node_by_id("mine")["guarded"]) \
		and not bool(watch_heal.node_by_id("den_briar")["guarded"]) \
		and junk_watch_preview.contains("Unguarded")
	watch_heal.node_by_id("mine")["raided"] = false
	var real_watch: Array = watch_heal.apply_guard_coverage(
		[{"name": "Dusk Cat", "rank": 1}])
	check("the watch stands only where it stands",
		junk_watch_stands
		and real_watch == ["farmstead"]
		and bool(watch_heal.node_by_id("farmstead")["guarded"])
		and String(watch_heal.node_by_id(
			"farmstead")["guard_name"]) == "Dusk Cat"
		and watch_heal.node_preview(Vector2i(30, 100))
			.contains("Guarded by Dusk Cat"))

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
