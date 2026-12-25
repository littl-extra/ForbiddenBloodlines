extends RefCounted
## Expedition map, HoMM style: move a warband, claim nodes, press
## End Day. Fights drop in where you met and take no world time.
## Claimed nodes stay yours and pay out daily; an unguarded node
## can be raided and stops producing until you win it back. Dens
## respawn wild species. Strongholds gate the Astral Spire, and
## Warlords pay the items that break fusion limits.

const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")

const MAP_W := 16
const MAP_H := 12
const MOVE_PER_DAY := 6

var day := 1
var warband_pos := Vector2i(1, 4)
var move_left := MOVE_PER_DAY
var roster: Array = []
var inventory: Dictionary = {"net": 3, "wood": 0, "stone": 0, "fiber": 0,
	"heirloom_core": 0, "pristine_catalyst": 0, "raw_meat": 0}
var nodes: Array = []
var log_lines: Array = []
var ascension_wins := 0
var explored: Dictionary = {} # "x,y" -> true, fog of war
var _rng := RandomNumberGenerator.new()
var _capture_serial := 0


func _init(seed_value: int = 20261224) -> void:
	_rng.seed = seed_value
	roster = [
		Creatures.starter("kiln", Vector2i(1, 1), "p_kiln"),
		Creatures.starter("shell", Vector2i(1, 3), "p_shell"),
		Creatures.starter("gale", Vector2i(1, 5), "p_gale"),
	]
	for creature in roster:
		creature["bond"] = 0
	_build_map()
	reveal(warband_pos, 2)


func _node(id: String, kind: String, pos: Vector2i, bloodlines: Array,
		yield_items: Dictionary = {}, name_text: String = "") -> Dictionary:
	return {
		"id": id, "kind": kind, "pos": pos, "bloodlines": bloodlines,
		"yield": yield_items, "name": name_text if name_text != "" else id,
		"claimed": kind == "homestead", "guarded": false,
		"guard_name": "", "raided": false,
		"respawn_days": 0, "cleared": false,
	}


func _build_map() -> void:
	# 16x12 since Micheal's map page (2026-12-25): the
	# old 10x8 read tiny and explored in a day. Start and
	# first dens keep their hexes; the east is real road.
	nodes = [
		_node("homestead", "homestead", Vector2i(1, 4), [], {}, "Homestead"),
		_node("den_briar", "den", Vector2i(3, 2), ["briar", "briar", "gale"], {}, "Thorn Den"),
		_node("den_mire", "den", Vector2i(3, 6), ["mire", "mire", "briar"], {}, "Bog Den"),
		_node("farmstead", "farmstead", Vector2i(5, 4), ["briar", "shell", "briar"],
			{"fiber": 2, "wheat_seed": 2}, "Old Farmstead"),
		_node("den_fang", "den", Vector2i(8, 2), ["fang", "gale", "fang"], {}, "Dusk Den"),
		_node("den_kiln", "den", Vector2i(6, 9), ["kiln", "kiln", "fang"], {}, "Ember Den"),
		_node("sawmill", "sawmill", Vector2i(8, 7), ["gale", "briar", "gale"],
			{"wood": 3}, "Sawmill"),
		_node("mine", "mine", Vector2i(10, 4), ["shell", "kiln", "shell"],
			{"stone": 3}, "Crag Mine"),
		_node("den_shell", "den", Vector2i(11, 8), ["shell", "shell", "mire"], {}, "Crag Den"),
		_node("stronghold_swarm", "stronghold", Vector2i(12, 9), ["gale", "mire"],
			{}, "Swarm Stronghold"),
		_node("stronghold_wall", "stronghold", Vector2i(12, 1), ["shell", "kiln"],
			{}, "Artillery Stronghold"),
		_node("spire", "spire", Vector2i(14, 5), [], {}, "Astral Spire"),
	]


func node_at(pos: Vector2i) -> Dictionary:
	for node in nodes:
		if node["pos"] == pos:
			return node
	return {}


func node_by_id(id: String) -> Dictionary:
	for node in nodes:
		if node["id"] == id:
			return node
	return {}


func terrain_cost(pos: Vector2i) -> int:
	# Bog and thicket cost double; the map reads at a glance.
	if pos in [Vector2i(2, 6), Vector2i(3, 6), Vector2i(4, 6),
			Vector2i(5, 2), Vector2i(5, 3), Vector2i(7, 8),
			Vector2i(7, 9), Vector2i(9, 3), Vector2i(10, 8),
			Vector2i(11, 8), Vector2i(13, 6), Vector2i(6, 10)]:
		return 2
	return 1


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < MAP_W and pos.y >= 0 and pos.y < MAP_H


## Cheapest path, start tile first, target last. One search
## owns both the price and the road the warband walks, so the
## march the player watches is the march they paid for.
func path_to(target: Vector2i) -> Array:
	if not in_bounds(target):
		return []
	var dist := {warband_pos: 0}
	var parent := {}
	var frontier: Array = [warband_pos]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		# Hex adjacency, same odd-r table as battle:
		# marching walks the hexes it stands on.
		var dirs: Array = [Vector2i(1, 0), Vector2i(1, -1),
			Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1),
			Vector2i(1, 1)] if (current.y & 1) == 1 else \
			[Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1),
			Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
		for step in dirs:
			var next: Vector2i = current + step
			if not in_bounds(next):
				continue
			var cost := int(dist[current]) + terrain_cost(next)
			if not dist.has(next) or cost < int(dist[next]):
				dist[next] = cost
				parent[next] = current
				frontier.append(next)
	if not dist.has(target):
		return []
	var path: Array = [target]
	var cursor := target
	while cursor != warband_pos:
		cursor = parent[cursor]
		path.push_front(cursor)
	return path


## Cheapest path cost over terrain costs.
func path_cost(target: Vector2i) -> int:
	var path := path_to(target)
	if path.is_empty():
		return -1
	var cost := 0
	for i in range(1, path.size()):
		cost += terrain_cost(path[i])
	return cost


func move_to(target: Vector2i) -> Dictionary:
	var path := path_to(target)
	if path.is_empty():
		return {"ok": false, "reason": "off the map"}
	var cost := 0
	for i in range(1, path.size()):
		cost += terrain_cost(path[i])
	if cost > move_left:
		return {"ok": false, "reason": "not enough movement today", "cost": cost}
	move_left -= cost
	warband_pos = target
	reveal(target, 2)
	return {"ok": true, "cost": cost, "move_left": move_left, "path": path}


## Fog of war: marching reveals the land around the warband.
## Claimed nodes and the objective always show through, so the
## player is never lost, only curious.
func reveal(center: Vector2i, radius: int) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var pos := Vector2i(x, y)
			if in_bounds(pos) and absi(x - center.x) + absi(y - center.y) <= radius + 1:
				explored["%d,%d" % [x, y]] = true


func is_explored(pos: Vector2i) -> bool:
	return bool(explored.get("%d,%d" % [pos.x, pos.y], false))


func spire_unlocked() -> bool:
	for node in nodes:
		if node["kind"] == "stronghold" and not bool(node["claimed"]):
			return false
	return true


## What a place holds, in words, before the player pays move
## to learn it the hard way (new player audit 14). One read
## owns the march popup: defenders and the Keep, daily yield,
## claimed/raided/empty state, warlord and Spire terms. The
## scene adds only the name and the march cost.
func node_preview(pos: Vector2i) -> String:
	var node := node_at(pos)
	if node.is_empty():
		return "Rough ground: entering costs 2 move." \
			if terrain_cost(pos) > 1 else ""
	match String(node["kind"]):
		"homestead":
			return "Home ground. No fighting here; the Farm " \
				+ "and Lab doors are below."
		"den":
			if int(node["respawn_days"]) > 0:
				var days := int(node["respawn_days"])
				return "Empty den. Wild return %s." % (
					"tomorrow" if days == 1 else "in %d days" % days)
			return "Wild here: %s. The %s is the Keep: break " \
				% [_defenders_line(node),
				Bloodlines.display_name(String(node["bloodlines"][0]))] \
				+ "its poise, stun it, net it to capture."
		"stronghold":
			if bool(node["claimed"]):
				return "Claimed. It widened your marching squad."
			var prize := "Win and your marching squad grows by one"
			if not _any_stronghold_claimed():
				prize += ", and the first Heirloom Core is yours"
			return "Three warlord beasts hold it. Warlords " \
				+ "cannot be netted. " + prize + "."
		"spire":
			if not spire_unlocked():
				return "Sealed. Claim both strongholds to " \
					+ "open the Spire."
			return "Open. Warlord beasts, and warlords cannot " \
				+ "be netted. Win pays a Pristine Catalyst " \
				+ "and an Heirloom Core."
		_:
			if bool(node["raided"]):
				return "Raided. Pays nothing until you win it " \
					+ "back, then %s every day." % _yield_line(node)
			if bool(node["claimed"]):
				var guard_name := String(node.get("guard_name", ""))
				var guard := ("Guarded by %s: safe from raids."
					% guard_name) if bool(node["guarded"]) \
					and guard_name != "" else \
					("Guarded: safe from raids."
					if bool(node["guarded"]) else
					"Unguarded: a raid can stop it paying. "
					+ "Put a Fang on Guard and Hunt work "
					+ "at the Farm to guard it.")
				return "Yours. Pays %s every day. %s" \
					% [_yield_line(node), guard]
			return "Guarded by %s. Win to claim it: pays %s " \
				% [_defenders_line(node), _yield_line(node)] \
				+ "every day."


## "2 Briar, 1 Gale", in the order the fight fields them, so
## the first name is the Keep the battle flags.
func _defenders_line(node: Dictionary) -> String:
	var order: Array = []
	var counts := {}
	for bloodline in node["bloodlines"]:
		var id := String(bloodline)
		if not counts.has(id):
			order.append(id)
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: Array = []
	for id in order:
		parts.append("%d %s" % [int(counts[id]),
			Bloodlines.display_name(id)])
	return ", ".join(parts)


## "2 Fiber and 2 Wheat Seed", the node's daily pay in words.
func _yield_line(node: Dictionary) -> String:
	var parts: Array = []
	for item in node["yield"]:
		parts.append("%d %s" % [int(node["yield"][item]),
			Bloodlines.display_name(String(item))])
	if parts.size() <= 1:
		return parts[0] if parts.size() == 1 else "nothing"
	return ", ".join(parts.slice(0, parts.size() - 1)) \
		+ " and " + String(parts[parts.size() - 1])


func _any_stronghold_claimed() -> bool:
	for node in nodes:
		if node["kind"] == "stronghold" and bool(node["claimed"]):
			return true
	return false


func can_fight(node: Dictionary) -> Dictionary:
	if node.is_empty():
		return {"ok": false, "reason": "no node here"}
	if warband_pos != node["pos"]:
		return {"ok": false, "reason": "march onto the node first"}
	match String(node["kind"]):
		"homestead":
			return {"ok": false, "reason": "home ground"}
		"den":
			if int(node["respawn_days"]) > 0:
				return {"ok": false, "reason": "den empty, species respawning"}
		"spire":
			if not spire_unlocked():
				return {"ok": false, "reason": "strongholds gate the Spire"}
		_:
			if bool(node["claimed"]) and not bool(node["raided"]):
				return {"ok": false, "reason": "already claimed"}
	return {"ok": true}


## Hybrid for Warlord squads: dominant plus second, mixed parts,
## tier stats. Rigged synergies, not just big HP.
func _hybrid(dominant: String, second: String, pos: Vector2i, id: String,
		parts: Dictionary, tier: int = 2) -> Dictionary:
	var stats: Dictionary = Bloodlines.BASE_STATS.duplicate()
	for key in ["hp", "power", "guard", "poise"]:
		stats[key] = int(floorf(float(stats[key]) * pow(1.2, tier - 1)))
	return {
		"id": id, "name": "%s-%s warlord beast" % [
			Bloodlines.NAMES[dominant], Bloodlines.NAMES[second]],
		"team": "wild", "wild": true, "warlord": true, "tier": tier,
		"dominant": dominant, "second": second, "parts": parts,
		"trait": "", "pos": pos, "stats": stats, "lineage": [],
		"assignment": "wild",
	}


func warlord_squad(kind: String) -> Array:
	if kind == "swarm":
		# Aerial poison swarm: wings, venom tags, tempo. Fang hits
		# it hard; a Mire second shrugs off the poison.
		return [
			_hybrid("gale", "mire", Vector2i(7, 3), "wl_swarm_1",
				{"head": "bile_spit", "limbs": "wings", "hide": "slipstream", "tail": "siphon"}),
			_hybrid("mire", "gale", Vector2i(7, 5), "wl_swarm_2",
				{"head": "bile_spit", "limbs": "wings", "hide": "ooze", "tail": "tailwind"}),
			_hybrid("gale", "mire", Vector2i(7, 7), "wl_swarm_3",
				{"head": "arc_beak", "limbs": "wings", "hide": "slipstream", "tail": "siphon"}),
		]
	# High-ground artillery wall: plating, rams, ember fire. Kiln
	# cracks it; get behind the Plating.
	return [
		_hybrid("shell", "kiln", Vector2i(7, 3), "wl_wall_1",
			{"head": "ram", "limbs": "burrow", "hide": "plating", "tail": "upheave"}),
		_hybrid("kiln", "shell", Vector2i(8, 5), "wl_wall_2",
			{"head": "ember_lob", "limbs": "blast_hop", "hide": "plating", "tail": "smoke_veil"}),
		_hybrid("shell", "kiln", Vector2i(7, 7), "wl_wall_3",
			{"head": "ram", "limbs": "burrow", "hide": "char_skin", "tail": "upheave"}),
	]


## Squad cap: 4 marching, +1 per stronghold claimed, 6 max.
## Conquest literally widens the squad.
func squad_cap() -> int:
	var cap := 4
	for node in nodes:
		if node["kind"] == "stronghold" and bool(node["claimed"]):
			cap += 1
	return mini(cap, 6)


## Battle roster for a node: your marching squad against its
## defenders, first defender flagged Keep where capture is legal.
func battle_roster(node: Dictionary) -> Array:
	var units: Array = []
	var spots := [Vector2i(1, 3), Vector2i(1, 5), Vector2i(1, 7),
		Vector2i(0, 4), Vector2i(0, 6), Vector2i(2, 5)]
	var marching: Array = []
	for creature in roster:
		if String(creature.get("assignment", "squad")) == "squad" and int(creature.get("ko_days", 0)) <= 0:
			marching.append(creature)
	for i in range(mini(marching.size(), squad_cap())):
		var unit: Dictionary = marching[i].duplicate(true)
		unit["team"] = "player"
		unit["wild"] = false
		unit["pos"] = spots[i]
		units.append(unit)
	if node["kind"] == "stronghold" or node["kind"] == "spire":
		var kind := "swarm" if node["id"] == "stronghold_swarm" else "wall"
		if node["kind"] == "spire":
			kind = "swarm" if ascension_wins % 2 == 0 else "wall"
		units.append_array(warlord_squad(kind))
		return units
	var wild_spots := [Vector2i(7, 5), Vector2i(7, 3), Vector2i(7, 7)]
	var bloodlines: Array = node["bloodlines"]
	for i in range(bloodlines.size()):
		_capture_serial += 1
		var wild = Creatures.wild(String(bloodlines[i]), wild_spots[i % wild_spots.size()],
			_rng, "wild_%s_%d" % [node["id"], _capture_serial])
		if i == 0:
			wild["keep"] = true
		units.append(wild)
	return units


## Resolve a finished battle against a node. Captures join the
## roster, dead wild pay meat, a win claims the node and pays
## stronghold and Spire rewards. Fights take no world time.
func resolve_battle(node: Dictionary, won: bool, captured: Array, dead_wild: int) -> Dictionary:
	var result := {"claimed": false, "rewards": {}}
	if dead_wild > 0:
		inventory["raw_meat"] = int(inventory["raw_meat"]) + dead_wild
		result["rewards"]["raw_meat"] = dead_wild
	for creature in captured:
		var joined: Dictionary = creature.duplicate(true)
		joined["team"] = "player"
		joined["wild"] = false
		joined["assignment"] = "squad"
		joined["bond"] = 0
		roster.append(joined)
	if not won:
		_log("Driven off %s." % node["name"])
		return result
	match String(node["kind"]):
		"den":
			node["respawn_days"] = 2
			node["cleared"] = true
		"stronghold":
			if not bool(node["claimed"]):
				node["claimed"] = true
				result["claimed"] = true
				# First stronghold boss pays the first Heirloom Core.
				var cores := 0
				for other in nodes:
					if other["kind"] == "stronghold" and bool(other["claimed"]):
						cores += 1
				if cores == 1:
					inventory["heirloom_core"] = int(inventory["heirloom_core"]) + 1
					result["rewards"]["heirloom_core"] = 1
		"spire":
			ascension_wins += 1
			inventory["pristine_catalyst"] = int(inventory["pristine_catalyst"]) + 1
			inventory["heirloom_core"] = int(inventory["heirloom_core"]) + 1
			result["rewards"]["pristine_catalyst"] = 1
			result["rewards"]["heirloom_core"] = 1
		_:
			node["claimed"] = true
			node["raided"] = false
			result["claimed"] = true
	_log("Won at %s." % node["name"])
	return result


func craft_net() -> bool:
	# Nets are crafted from what your nodes produce.
	if int(inventory.get("wood", 0)) >= 1 and int(inventory.get("fiber", 0)) >= 1:
		inventory["wood"] = int(inventory["wood"]) - 1
		inventory["fiber"] = int(inventory["fiber"]) - 1
		inventory["net"] = int(inventory["net"]) + 1
		return true
	return false


func set_guard(node: Dictionary, guarded: bool) -> void:
	node["guarded"] = guarded
	if not guarded:
		node["guard_name"] = ""


## Guard coverage, derived never stored by hand: awake Fang
## workers on Guard and Hunt work each cover one claimed,
## unraided resource node per job rank, in map order, so a
## tier 1 Fang holds the first node and fusion widens the
## watch. Guards arrive as {name, rank} in assignment order.
## Returns the covered node ids. Raided and unclaimed nodes
## are never covered: win them first, then the watch stands.
func apply_guard_coverage(guards: Array) -> Array:
	var covered: Array = []
	var slots: Array = []
	for guard in guards:
		for i in range(maxi(int(guard.get("rank", 0)), 0)):
			slots.append(String(guard.get("name", "")))
	for node in nodes:
		node["guarded"] = false
		node["guard_name"] = ""
		if not String(node["kind"]) in ["farmstead", "sawmill", "mine"]:
			continue
		if not bool(node["claimed"]) or bool(node["raided"]):
			continue
		if covered.size() >= slots.size():
			continue
		node["guarded"] = true
		node["guard_name"] = slots[covered.size()]
		covered.append(String(node["id"]))
	return covered


## End Day: movement refreshes, claimed nodes pay out, dens
## respawn, knocked-out creatures wake, unguarded nodes risk a
## raid that stops production until won back.
func end_day() -> Dictionary:
	day += 1
	move_left = MOVE_PER_DAY
	var yields: Dictionary = {}
	var raided: Array = []
	var respawned: Array = []
	for node in nodes:
		if int(node["respawn_days"]) > 0:
			node["respawn_days"] = int(node["respawn_days"]) - 1
			if int(node["respawn_days"]) == 0:
				respawned.append(node["id"])
		if not bool(node["claimed"]) or bool(node["raided"]):
			continue
		if node["kind"] in ["farmstead", "sawmill", "mine"] and not bool(node["guarded"]):
			if _rng.randf() < 0.20:
				node["raided"] = true
				raided.append(node["id"])
				_log("%s was raided. Win it back." % node["name"])
				continue
		for item in node["yield"]:
			var amount := int(node["yield"][item])
			inventory[item] = int(inventory.get(item, 0)) + amount
			yields[item] = int(yields.get(item, 0)) + amount
	var woke: Array = []
	for creature in roster:
		if int(creature.get("ko_days", 0)) > 0:
			creature["ko_days"] = int(creature["ko_days"]) - 1
			if int(creature["ko_days"]) == 0:
				woke.append(creature["id"])
	return {"day": day, "yields": yields, "raided": raided,
		"respawned": respawned, "woke": woke}


func _log(line: String) -> void:
	log_lines.append(line)
