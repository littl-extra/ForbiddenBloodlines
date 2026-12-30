extends RefCounted
## Expedition map, HoMM style: move a warband, claim nodes, press
## End Day. Fights drop in where you met and take no world time.
## Claimed nodes stay yours and pay out daily; an unguarded node
## can be raided and stops producing until you win it back. Dens
## respawn wild species. Strongholds gate the Astral Spire, and
## Warlords pay the items that break fusion limits.

const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")
const Battle = preload("res://src/battle.gd")
const SaveClean = preload("res://addons/save_clean/save_clean.gd")

# 200x200 filled country, fogged whole (Micheal,
# 2026-12-25: "I want like 200 by 200 or something.
# filled in and then fogged"). Crossing is a journey
# of days; the road east is the spine.
const MAP_W := 200
const MAP_H := 200
const MOVE_PER_DAY := 30
const REVEAL_RADIUS := 3

# Battle-only fields: a fight mints them, the roster
# never carries them. One list, read by heal_record
# and by load, so the two heals cannot drift.
const BATTLE_KEYS := ["hp", "max_hp", "power", "guard",
	"speed", "poise", "poise_max", "ct", "statuses",
	"keep", "warlord", "captured", "ko", "dead",
	"stun_turns", "stun_gate", "shocked_since_turn",
	"tarred_since_turn", "moved_this_turn",
	"moved_by_hand", "walk_steps",
	"slipstream_active", "heat_stacks", "shield",
	"counter_used", "poison_source", "facing",
	"player_avatar", "pos"]

var day := 1
var warband_pos := Vector2i(8, 100)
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
# One creature start (Micheal, 2026-12-25): progression
# earns the squad. First capture unlocks gambits/workers.
	roster = [Creatures.starter("kiln", Vector2i(1, 10), "p_kiln")]
	for creature in roster:
		creature["bond"] = 0
	_build_map()
	reveal(warband_pos, REVEAL_RADIUS)


func _node(id: String, kind: String, pos: Vector2i, bloodlines: Array,
		yield_items: Dictionary = {}, name_text: String = "") -> Dictionary:
	return {
		"id": id, "kind": kind, "pos": pos, "bloodlines": bloodlines,
		"yield": yield_items, "name": name_text if name_text != "" else id,
		"claimed": kind == "homestead", "guarded": false,
		"guard_name": "", "raided": false,
		"respawn_days": 0, "cleared": false,
	}


# Places spread over 200x200 country: home west,
# first dens and farmstead a day out, resources and
# dens through the middle, strongholds east, Spire
# at the far edge of the road. One table, read by
# _build_map and by cache_at: one hex, one landmark,
# so no cache spawns inside a node structure with
# its beacon over the node name (eyes 2026-12-27).
const NODE_SPECS := [
	["homestead", "homestead", Vector2i(8, 100), [], {}, "Homestead"],
	["den_briar", "den", Vector2i(13, 100), ["briar"], {}, "Thorn Den"],
	["den_mire", "den", Vector2i(18, 112), ["mire", "mire", "briar"], {}, "Bog Den"],
	["farmstead", "farmstead", Vector2i(30, 100), ["briar", "shell", "briar"],
		{"fiber": 2, "wheat_seed": 2}, "Old Farmstead"],
	["den_fang", "den", Vector2i(55, 70), ["fang", "gale", "fang"], {}, "Dusk Den"],
	["den_kiln", "den", Vector2i(45, 135), ["kiln", "kiln", "fang"], {}, "Ember Den"],
	["sawmill", "sawmill", Vector2i(60, 118), ["gale", "briar", "gale"],
		{"wood": 3}, "Sawmill"],
	["den_gale", "den", Vector2i(72, 52), ["gale", "gale", "mire"], {}, "Squall Den"],
	["mine", "mine", Vector2i(85, 95), ["shell", "kiln", "shell"],
		{"stone": 3}, "Crag Mine"],
	["farmstead_east", "farmstead", Vector2i(95, 72), ["briar", "gale", "briar"],
		{"fiber": 2, "wheat_seed": 2}, "River Farmstead"],
	["den_shell", "den", Vector2i(98, 132), ["shell", "shell", "mire"], {}, "Crag Den"],
	["sawmill_east", "sawmill", Vector2i(118, 118), ["gale", "kiln", "gale"],
		{"wood": 3}, "Pine Sawmill"],
	["mine_east", "mine", Vector2i(128, 80), ["shell", "fang", "shell"],
		{"stone": 3}, "Deep Mine"],
	["den_fang_east", "den", Vector2i(150, 100), ["fang", "fang", "kiln"], {}, "Night Den"],
	["stronghold_swarm", "stronghold", Vector2i(145, 150), ["gale", "mire"],
		{}, "Swarm Stronghold"],
	["stronghold_wall", "stronghold", Vector2i(145, 50), ["shell", "kiln"],
		{}, "Artillery Stronghold"],
	["spire", "spire", Vector2i(188, 100), [], {}, "Astral Spire"],
]


func _build_map() -> void:
	nodes = []
	for spec in NODE_SPECS:
		nodes.append(_node(String(spec[0]), String(spec[1]),
			spec[2], (spec[3] as Array).duplicate(),
			(spec[4] as Dictionary).duplicate(),
			String(spec[5])))

## A node's identity is its spec, not its record:
# defenders and pay already read spec, but kind,
# place, and name came off the record, so a Thorn
# Den record wearing stronghold kind at the
# homestead hex under the Spire's name (mangled
# save) hid the den from its own hex and fought
# as a stronghold at home. Every core read by id
# restamps identity from the spec table; earned state
# stays the record's own within the bounds play can
# earn it in. Raided is earned only where raids
# land, a claimed farmstead/sawmill/mine: a claimed
# stronghold wearing it reopened in can_fight and
# resolve never cleared it there, paying win XP and
# meat forever, and an unclaimed node wearing it
# previewed as taken back before it was ever yours.
# Pay and defenders in the record heal too: core pay
# and preview read spec, but the march chip and the
# takeover panel read the record's own yield, so a
# farmstead naming 99 fiber promised 99 a day on the
# chip while the day paid 2.
# Respawn heals to its earned bounds too: resolve
# sets a won den to two days, but a record naming 99
# locked the first capture den for a season, and a
# farmstead wearing respawn reported itself
# respawned at dawn. Dens only, two days at most.
# Claimed stands only where claiming lands: resolve
# claims resource nodes and strongholds, home is
# yours from the start, and a den or the Spire is
# never claimed. A den wearing claimed showed its
# structure and name through fog, claimed means
# known, and a homestead without it could hide home
# the same way.
# Earned state is real earned state: claimed stood
# only where claiming lands, but its type loaded as
# named, so a farmstead wearing claimed "yes" crashed
# bool() in this heal and a dict respawn_days crashed
# int() the same way, aborting Continue mid-load.
# Claimed and raided stand only as real bools, junk
# respawn stands at zero, and a junk-typed id is no
# place at all.
# Places are the named
# specs at their spec hexes, so an invented record
# is no place however it arrived. Every named place
# stands: a partial list (mangled save) kept only
# what arrived, so a missing stronghold or Spire was
# gone for good and progression ended at a place
# that no longer existed. Each missing named place
# stands again fresh, home claimed as always; an
# earned claim already in the list is untouched.
# The watch stands only where it stands: claimed and
# raided healed to real bools, but guarded and
# guard_name loaded as named, so a claimed farmstead
# naming guarded "yes" with a dict for a name
# (mangled save) crashed the preview, and an
# unclaimed sawmill, a raided mine, and a den each
# wore a watch no Fang post can stand. Guarded
# stands only as a real bool on a claimed, unraided
# resource node, the name only as text beside it;
# a real post's coverage is exactly that shape and
# stands untouched.
## Heal every named record's identity at once, for
# the readers that walk the raw list (map draw,
# objective words) before any read by id. Load and
# scene rebuild call it; core reads heal their own.
func heal_node_identity() -> void:
	# Drop first, restamp after: raw-list walkers (map
	# paint, objective words) read pos/kind/claimed
	# straight off the record, so an invented place, an
	# id-less record, or a second copy of a real place
	# (mangled save) must leave the list, not just fail
	# to restamp. First copy of each named spec stands.
	var kept: Array = []
	var seen := {}
	for node in nodes:
		if not node is Dictionary:
			continue
		var node_id := String(node.get("id", "")) \
			if node.get("id") is String else ""
		if node_id == "" or seen.has(node_id):
			continue
		var named := false
		for spec in NODE_SPECS:
			if String(spec[0]) == node_id:
				named = true
				break
		if not named:
			continue
		seen[node_id] = true
		kept.append(node)
	for spec in NODE_SPECS:
		if not seen.has(String(spec[0])):
			kept.append(_node(String(spec[0]),
				String(spec[1]), spec[2],
				(spec[3] as Array).duplicate(),
				(spec[4] as Dictionary).duplicate(),
				String(spec[5])))
	nodes = kept
	for spec in NODE_SPECS:
		node_by_id(String(spec[0]))


func node_at(pos: Vector2i) -> Dictionary:
	for spec in NODE_SPECS:
		if spec[2] == pos:
			return node_by_id(String(spec[0]))
	return {}


func node_by_id(id: String) -> Dictionary:
	for node in nodes:
		if node is Dictionary and node.get("id") is String \
				and String(node.get("id", "")) == id:
			for spec in NODE_SPECS:
				if String(spec[0]) == id:
					node["kind"] = String(spec[1])
					node["pos"] = spec[2]
					node["name"] = String(spec[5])
					node["bloodlines"] = (spec[3] as Array) \
						.duplicate()
					node["yield"] = (spec[4] as Dictionary) \
						.duplicate()
					if String(spec[1]) == "homestead":
						node["claimed"] = true
					elif String(spec[1]) in ["den", "spire"]:
						node["claimed"] = false
					elif not node.get("claimed") is bool:
						node["claimed"] = false
					if not String(spec[1]) in ["farmstead",
							"sawmill", "mine"] \
							or not bool(node.get(
								"claimed", false)) \
							or not node.get("raided") is bool:
							node["raided"] = false
					if not String(spec[1]) in ["farmstead",
							"sawmill", "mine"] \
							or not bool(node.get(
								"claimed", false)) \
							or bool(node.get(
								"raided", false)) \
							or not node.get("guarded") is bool:
						node["guarded"] = false
					node["guard_name"] = SaveClean.text(
						node.get("guard_name"), 64) \
						if bool(node["guarded"]) else ""
					var respawn: Variant = node.get(
						"respawn_days", 0)
					node["respawn_days"] = clampi(
						int(respawn), 0, 2) \
						if String(spec[1]) == "den" \
						and (respawn is int \
							or respawn is float) else 0
					break
			return node
	return {}


## The filled country: deterministic geography every
## visit. A river winds north-south through the middle,
## the road runs east from home to the Spire with
## branches to the sawmill and strongholds, forest and
## bog and hill country fill everything between.
static func _noise(pos: Vector2i, cell: int) -> float:
	var gx := pos.x / cell
	var gy := pos.y / cell
	var fx := float(pos.x % cell) / float(cell)
	var fy := float(pos.y % cell) / float(cell)
	var corners: Array = []
	for dy in range(2):
		for dx in range(2):
			var h := absi((gx + dx) * 73856093 ^ (gy + dy) * 19349663) % 1000
			corners.append(float(h) / 1000.0)
	var top: float = lerpf(corners[0], corners[1], fx)
	var bottom: float = lerpf(corners[2], corners[3], fx)
	return lerpf(top, bottom, fy)


static func terrain_kind(pos: Vector2i) -> String:
	var river_x := 105 + int(16.0 * sin(float(pos.y) * 0.045))
	if absi(pos.x - river_x) <= 1 and pos.y != 100:
		return "river"
	if (pos.y == 100 and pos.x >= 8 and pos.x <= 188) \
			or (pos.x == 60 and pos.y >= 100 and pos.y <= 118) \
			or (pos.x == 145 and pos.y >= 50 and pos.y <= 150):
		return "road"
	var wet := _noise(pos, 14)
	if wet > 0.74:
		return "bog"
	var woods := _noise(pos + Vector2i(500, 0), 11)
	if woods > 0.58:
		return "forest"
	if _noise(pos + Vector2i(0, 500), 9) > 0.72:
		return "hill"
	return "grass"


func terrain_cost(pos: Vector2i) -> int:
# Bog, thicket, and river crossings cost double;
# road and open grass are cheap. The map reads
# at a glance and the road is worth finding.
	match terrain_kind(pos):
		"bog", "forest", "river":
			return 2
		_:
			return 1

func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < MAP_W and pos.y >= 0 and pos.y < MAP_H


## Cheapest path, start tile first, target last. One search
## owns both the price and the road the warband walks, so the
## march the player watches is the march they paid for.
func path_to(target: Vector2i) -> Array:
	if not in_bounds(target):
		return []
	if target == warband_pos:
		return [warband_pos]
	var dist := {warband_pos: 0}
	var parent := {}
	var open: Array = [warband_pos]
	var f_score := {warband_pos: _hex_distance(warband_pos, target)}
	var closed := {}
	while not open.is_empty():
		var best := 0
		for i in range(1, open.size()):
			if int(f_score[open[i]]) < int(f_score[open[best]]):
				best = i
		var current: Vector2i = open[best]
		open.remove_at(best)
		if current == target:
			break
		if closed.has(current):
			continue
		closed[current] = true
		var dirs: Array = [Vector2i(1, 0), Vector2i(1, -1),
			Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1),
			Vector2i(1, 1)] if (current.y & 1) == 1 else \
			[Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1),
			Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
		for step in dirs:
			var next: Vector2i = current + step
			if not in_bounds(next) or closed.has(next):
				continue
			var cost := int(dist[current]) + terrain_cost(next)
			if not dist.has(next) or cost < int(dist[next]):
				dist[next] = cost
				parent[next] = current
				f_score[next] = cost + _hex_distance(next, target)
				open.append(next)
	if not dist.has(target):
		return []
	var path: Array = [target]
	var cursor := target
	while cursor != warband_pos:
		cursor = parent[cursor]
		path.push_front(cursor)
	return path


static func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	var aq := a.x - (a.y - (a.y & 1)) / 2
	var bq := b.x - (b.y - (b.y & 1)) / 2
	var ar := a.y
	var br := b.y
	return (absi(aq - bq) + absi(ar - br)
		+ absi((aq + ar) - (bq + br))) / 2

## Cheapest path cost over terrain costs.
func path_cost(target: Vector2i) -> int:
	var path := path_to(target)
	if path.is_empty():
		return -1
	var cost := 0
	for i in range(1, path.size()):
		cost += terrain_cost(path[i])
	return cost


## Finds in the country: deterministic caches, roughly
## one per 30 hexes, collected by marching onto them.
## Reason to explore beyond the road.
static func cache_at(pos: Vector2i) -> String:
	if absi(pos.x - 8) + absi(pos.y - 100) <= 6:
		return ""
	for spec in NODE_SPECS:
		if spec[2] == pos:
			return ""
	var h := absi(pos.x * 73856093 ^ pos.y * 19349663) % 30
	if h == 0:
		return "wood"
	if h == 10:
		return "fiber"
	if h == 20:
		return "stone"
	return ""


var caches_taken: Dictionary = {}


func move_to(target: Vector2i) -> Dictionary:
	# A day's march is earned, not named: end_day grants
	# MOVE_PER_DAY and nothing else refills it, but a
	# record naming 99 move_left (mangled save) marched
	# three days of road in one. The named purse clamps
	# to the day's grant before any spending.
	move_left = clampi(move_left, 0, MOVE_PER_DAY)
	# The warband stands on the map, not where a record
	# names it: a position off the 200x200 country
	# (mangled save) refused every march forever. Heal
	# home, the one ground always known, before pathing.
	if not in_bounds(warband_pos):
		warband_pos = Vector2i(8, 100)
		reveal(warband_pos, REVEAL_RADIUS)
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
# The road walked is the road seen: reveal along
# every hex stepped on, not just the destination,
# or a long march leaves its own road in fog.
	for step in path:
		reveal(step, REVEAL_RADIUS)
# The road walked is the road gathered: a cache
# stepped on mid-march pays like the destination,
# or the beacons on the walked road stand uncollected
# behind the warband. Each pays once, ever.
	var found_all: Array = []
	for i in range(1, path.size()):
		var step: Vector2i = path[i]
		var cache := cache_at(step)
		var cache_key := "%d,%d" % [step.x, step.y]
		if cache != "" and not caches_taken.has(cache_key):
			caches_taken[cache_key] = true
			inventory[cache] = int(inventory.get(cache, 0)) + 2
			found_all.append({"cache": cache, "at": step})
			_log("Found a cache: +2 %s." % cache)
	var found := String(found_all[0]["cache"]) \
		if not found_all.is_empty() else ""
	return {"ok": true, "cost": cost, "move_left": move_left,
		"path": path, "found": found, "found_all": found_all}


## Fog of war: marching reveals the land around the warband.
## Claimed nodes and the objective always show through, so the
## player is never lost, only curious.
func reveal(center: Vector2i, radius: int) -> void:
# Tight fog (Micheal, 2026-12-25): radius 3, ragged
# edge by hash so reveal reads as mist thinning,
# not a clean circle stamped on the country.
	for y in range(center.y - radius - 1, center.y + radius + 2):
		for x in range(center.x - radius - 1, center.x + radius + 2):
			var pos := Vector2i(x, y)
			if not in_bounds(pos):
				continue
			var dist := _hex_distance(center, pos)
			var ragged := float(absi(x * 31 + y * 17) % 5) / 5.0
			if dist <= radius or (dist == radius + 1 and ragged < 0.45):
				explored["%d,%d" % [x, y]] = true


func is_explored(pos: Vector2i) -> bool:
	return bool(explored.get("%d,%d" % [pos.x, pos.y], false))


func spire_unlocked() -> bool:
# Both means both named strongholds claimed. A map
# missing one seals the Spire; absence is not a win,
# and a duplicate of one hold is not the other.
	for hold_id in ["stronghold_swarm", "stronghold_wall"]:
		var hold := node_by_id(hold_id)
		if hold.is_empty() or not bool(hold.get("claimed", false)):
			return false
	return true


## What a place holds, in words, before the player pays move
## to learn it the hard way (new player audit 14). One read
## owns the march popup: defenders and capture, daily yield,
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
			return "Wild here: %s. Stun one, net it, " \
				% _defenders_line(node) \
				+ "it joins you."
		"stronghold":
			if bool(node["claimed"]):
				return "Claimed. It widened your marching squad."
			var prize := "Win and your marching squad grows by one"
			if not _any_stronghold_claimed():
				prize += ", and the first Heirloom Core is yours"
			# Each squad is a distinct synergy; name it in
			# plain words so the counter is a plan, not a
			# surprise after the march is paid.
			var squad := "A winged venom swarm holds it: " \
				+ "they strike early and poison ticks twice." \
				if String(node["id"]) == "stronghold_swarm" \
				else "A plated artillery wall holds it: " \
				+ "rams and ember fire, hard to shake loose."
			return squad + " Warlords cannot be netted. " \
				+ prize + "."
		"spire":
			if not spire_unlocked():
				return "Sealed. Claim both strongholds to " \
					+ "open the Spire."
			var spire_squad := "the winged venom swarm" \
				if ascension_wins % 2 == 0 \
				else "the plated artillery wall"
			return "Open. %s holds it, and warlords cannot " \
				% spire_squad \
				+ "be netted. Win pays a Pristine Catalyst " \
				+ "and an Heirloom Core."
		_:
			if bool(node["raided"]):
				return "Raided. Pays nothing until you win it " \
					+ "back, then %s every day. Guard it with a " \
					% _yield_line(node) \
					+ "Fang on Guard and Hunt work, or a raid " \
					+ "can stop it again."
			if bool(node["claimed"]):
				var guard_name := String(node.get("guard_name", ""))
				var guard := ("Guarded by %s: safe from raids."
					% guard_name) if bool(node["guarded"]) \
					and guard_name != "" else \
					("Guarded: safe from raids."
					if bool(node["guarded"]) else
					"Unguarded: each night, a raid can stop "
					+ "it paying. Put a Fang on Guard and Hunt "
					+ "work at the Farm to guard it; one guard "
					+ "rank covers one claimed node.")
				return "Yours. Pays %s every day. %s" \
					% [_yield_line(node), guard]
			return "Guarded by %s. Win to claim it: pays %s " \
				% [_defenders_line(node), _yield_line(node)] \
				+ "every day."


## "2 Briar, 1 Gale", in the order the fight fields them, so
## the order the fight fields them.
func _defenders_line(node: Dictionary) -> String:
	var order: Array = []
	var counts := {}
	for bloodline in spec_bloodlines(
			String(node.get("id", ""))):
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
## Spec yield, same read end_day pays, so the words never
## promise what the day does not pay.
func _yield_line(node: Dictionary) -> String:
	var pay := _spec_yield(String(node.get("id", "")))
	var parts: Array = []
	for item in pay:
		parts.append("%d %s" % [int(pay[item]),
			Bloodlines.display_name(String(item))])
	if parts.size() <= 1:
		return parts[0] if parts.size() == 1 else "nothing"
	return ", ".join(parts.slice(0, parts.size() - 1)) \
		+ " and " + String(parts[parts.size() - 1])


## Claimed strongholds are the two named holds, read by
## id like the Spire gate: a duplicate of one hold or an
## invented claimed stronghold in the node list is not a
## conquest, however the list arrived.
func _claimed_stronghold_count() -> int:
	var claimed := 0
	for hold_id in ["stronghold_swarm", "stronghold_wall"]:
		var hold := node_by_id(hold_id)
		if not hold.is_empty() \
				and bool(hold.get("claimed", false)):
			claimed += 1
	return claimed


func _any_stronghold_claimed() -> bool:
	return _claimed_stronghold_count() > 0


## The map's places are the named specs, read by id in
## spec order: a duplicate or invented record in the
## node list (mangled save) is not a place, however the
## list arrived. Daily pay, the raid roll, respawn, and
## the guard watch all read this list, never the raw
## one, so no place pays or eats a watch slot twice.
func _named_nodes() -> Array:
	var out: Array = []
	for spec in NODE_SPECS:
		var node := node_by_id(String(spec[0]))
		if not node.is_empty():
			out.append(node)
	return out


## A node's daily pay is its spec yield, not the yield
## named in its record: a record naming 99 fiber paid
## 99 a day. One source, the spec table.
func _spec_yield(id: String) -> Dictionary:
	for spec in NODE_SPECS:
		if String(spec[0]) == id:
			return spec[4]
	return {}


## A node's defenders are its spec bloodlines, not the
## list named in its record: a Thorn Den record naming
## nine Kiln fielded nine Kiln on day one, previewed
## them, and paid nine kills, and an emptied record
## fielded nobody. Preview, battle, and resolve all
## read this list, one source, the spec table.
static func spec_bloodlines(id: String) -> Array:
	for spec in NODE_SPECS:
		if String(spec[0]) == id:
			return (spec[3] as Array).duplicate()
	return []


## The node a caller names is read against the map,
## never taken on faith: an invented stronghold dict
## at the warband's feet paid its Core at home, and a
## copy of a den paid again because the real den
## never emptied. One truth: the canonical node by
## id, its place, kind, and claimed state core's own.
func _canonical_node(node: Dictionary) -> Dictionary:
	if node.is_empty():
		return {}
	return node_by_id(String(node.get("id", "")))


func can_fight(node: Dictionary) -> Dictionary:
	node = _canonical_node(node)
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
# Nobody marching cannot start a fight: workers and
# the knocked out are not a warband, however the call
# arrives. The Fight button dims off this same read.
	if marching_squad().is_empty():
		return {"ok": false, "reason": "nobody is marching"}
	return {"ok": true}


## Hybrid for Warlord squads: dominant plus second, mixed parts,
## tier stats. Rigged synergies, not just big HP.
func _hybrid(dominant: String, second: String, pos: Vector2i, id: String,
		parts: Dictionary, tier: int = 2) -> Dictionary:
# Identity like every creature: dominant bloodline
# shape and species lean first, tier scale on top.
# A Shell warlord guards, a Gale one does not, and
# Speed never scales with tier.
	var stats: Dictionary = Creatures.species_base(dominant, 0)
	for key in ["hp", "power", "guard", "poise"]:
		stats[key] = int(floorf(float(stats[key]) * pow(1.2, tier - 1)))
	var species_list: Array = Creatures.SPECIES.get(dominant, [])
	return {
		"id": id, "name": "%s-%s warlord beast" % [
			Bloodlines.NAMES[dominant], Bloodlines.NAMES[second]],
		"species": String(species_list[0]["name"])
			if not species_list.is_empty() else "",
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
			_hybrid("gale", "mire", Vector2i(20, 7), "wl_swarm_1",
				{"head": "bile_spit", "limbs": "wings", "hide": "slipstream", "tail": "siphon"}),
			_hybrid("mire", "gale", Vector2i(20, 10), "wl_swarm_2",
				{"head": "bile_spit", "limbs": "wings", "hide": "ooze", "tail": "tailwind"}),
			_hybrid("gale", "mire", Vector2i(20, 13), "wl_swarm_3",
				{"head": "arc_beak", "limbs": "wings", "hide": "slipstream", "tail": "siphon"}),
		]
# High-ground artillery wall: plating, rams, ember fire. Kiln
# cracks it; get behind the Plating.
	return [
		_hybrid("shell", "kiln", Vector2i(20, 7), "wl_wall_1",
			{"head": "ram", "limbs": "burrow", "hide": "plating", "tail": "upheave"}),
		_hybrid("kiln", "shell", Vector2i(21, 10), "wl_wall_2",
			{"head": "ember_lob", "limbs": "blast_hop", "hide": "plating", "tail": "smoke_veil"}),
		_hybrid("shell", "kiln", Vector2i(20, 13), "wl_wall_3",
			{"head": "ram", "limbs": "burrow", "hide": "char_skin", "tail": "upheave"}),
	]


## Squad cap: 4 marching, +1 per stronghold claimed, 6 max.
## Conquest literally widens the squad.
func squad_cap() -> int:
	return mini(4 + _claimed_stronghold_count(), 6)


## Who actually marches: squad assignment, awake, capped.
## One truth for battle, fight XP and the map warband file;
## creatures past the cap are benched, not silently shown
## marching on the map and dropped in battle.
func marching_squad() -> Array:
	var out: Array = []
	for creature in roster:
		if (String(creature.get("assignment", "squad")) == "squad"
				and int(creature.get("ko_days", 0)) <= 0):
			out.append(creature)
	return out.slice(0, squad_cap())


## Battle roster for a node: your marching squad against its
## defenders. Any stunned wild foe can be netted; no flag.
## The defenders are the node on the map, never the dict
## named: a den dict wearing stronghold kind fielded
## warlords below the scene, and an invented den fielded
## foes that exist nowhere. Canonical by id, same read as
## can_fight and resolve; an unknown node fields nobody.
func battle_roster(node: Dictionary) -> Array:
	node = _canonical_node(node)
	var units: Array = []
	var spots := [Vector2i(1, 7), Vector2i(1, 10), Vector2i(1, 13),
		Vector2i(0, 8), Vector2i(0, 12), Vector2i(2, 10)]
# You fight too (Micheal, 2026-12-25): avatar unit,
# net in hand, capture is your job.
	var you := Creatures.starter("kiln", Vector2i(1, 10), "player_avatar")
	you["name"] = "You"
	you["team"] = "player"
	you["wild"] = false
	you["player_avatar"] = true
	you["stats"] = {"hp": 80, "power": 18, "guard": 8, "speed": 10, "poise": 50}
	units.append(you)
	var marching: Array = marching_squad()
	for i in range(marching.size()):
		var unit: Dictionary = marching[i].duplicate(true)
		unit["team"] = "player"
		unit["wild"] = false
		unit["pos"] = [Vector2i(1,7),Vector2i(1,13),Vector2i(0,8),Vector2i(0,12),Vector2i(2,10),Vector2i(2,7)][i % 6]
		units.append(unit)
	if node.is_empty():
		return units
	if node["kind"] == "stronghold" or node["kind"] == "spire":
		var kind := "swarm" if node["id"] == "stronghold_swarm" else "wall"
		if node["kind"] == "spire":
			kind = "swarm" if ascension_wins % 2 == 0 else "wall"
		units.append_array(warlord_squad(kind))
		return units
	var wild_spots := [Vector2i(20, 10), Vector2i(20, 7), Vector2i(20, 13)]
	var bloodlines: Array = spec_bloodlines(
		String(node["id"]))
	for i in range(bloodlines.size()):
		_capture_serial += 1
		var wild = Creatures.wild(String(bloodlines[i]), wild_spots[i % wild_spots.size()],
			_rng, "wild_%s_%d" % [node["id"], _capture_serial])
		units.append(wild)
	return units


## Identity crosses the net, battle state does not. The
## real capture flow hands over a battle unit: keeping its
## shape left the capture on flat base stats with no
## species, marching every later fight at the HP it was
## netted at. A battle-shaped record with no stats block
## rebuilds one from its flat fields, trait bonuses taken
## back out so the next fight pays them once, not twice.
## Bond and assignment are the caller's: resolve sets them
## for a fresh capture, load keeps what the save earned.
## Battle shape cannot unheal: load heals every field
## first, then this rebuild read the flat battle fields
## raw, so a dict max_hp crashed Continue and a named
## power of 99999 stood past every cap just paid. The
## rebuild pays the same bounds the field heal pays:
## junk types stand at base, real numbers clamp to four
## times base, speed near base because speed never
## scales.
static func heal_record(creature: Dictionary) -> Dictionary:
	var joined: Dictionary = creature.duplicate(true)
	if not joined.get("stats", {}) is Dictionary \
			or (joined.get("stats", {}) as Dictionary).is_empty():
		var trait_id := SaveClean.text(joined.get("trait"), 32)
		var speed := SaveClean.clamped_int(
			joined.get("speed"), 1, 20, 10) \
			- (1 if trait_id == "quickblood" else 0)
		var poise := SaveClean.number(
			joined.get("poise_max"), 42.0) \
			/ (1.25 if trait_id == "stonebelly" else 1.0)
		joined["stats"] = {
			"hp": SaveClean.clamped_int(
				joined.get("max_hp"), 1,
				4 * int(Bloodlines.BASE_STATS["hp"]), 67),
			"power": SaveClean.clamped_int(
				joined.get("power"), 1,
				4 * int(Bloodlines.BASE_STATS["power"]), 24),
			"guard": SaveClean.clamped_int(
				joined.get("guard"), 1,
				4 * int(Bloodlines.BASE_STATS["guard"]), 10),
			"speed": clampi(speed, 1, 20),
			"poise": clampi(int(roundf(poise)), 1,
				4 * int(Bloodlines.BASE_STATS["poise"])),
		}
	for battle_key in BATTLE_KEYS:
		joined.erase(battle_key)
	if SaveClean.text(joined.get("species"), 64) == "":
		# A wild creature is named for its species, so an
		# old battle-shaped save still knows what it is.
		joined["species"] = SaveClean.text(
			joined.get("name"), 64)
	joined["level"] = SaveClean.clamped_int(
		joined.get("level"), 1, 10, 1)
	# XP inside its threshold, none banked at the cap:
	# the rebuild must not hand back the pile the field
	# heal just cleared.
	joined["xp"] = 0 if int(joined["level"]) >= 10 \
		else SaveClean.clamped_int(joined.get("xp"), 0,
			100 * int(joined["level"]) - 1, 0)
	return joined


## Resolve a finished battle against a node. Captures join the
## roster, dead wild pay meat, a win claims the node and pays
## stronghold and Spire rewards. Fights take no world time.
## Creature progression (Micheal, 2026-12-25): XP and
## levels beside bond and tier. Squad earns XP every
## fight, win pays most, captures and kills add, even
## a loss teaches. Level cap 10, threshold 100 x level,
## each level +3% HP/Power/Guard/Poise. Speed never
## scales, same law as tier.
static func award_xp(creature: Dictionary, amount: int) -> int:
	var level := clampi(int(creature.get("level", 1)), 1, 10)
	var xp := maxi(int(creature.get("xp", 0)), 0) + maxi(amount, 0)
	var gained := 0
	while level < 10 and xp >= 100 * level:
		xp -= 100 * level
		level += 1
		gained += 1
		var stats: Dictionary = creature.get("stats", {})
		for key in ["hp", "power", "guard", "poise"]:
			if stats.has(key):
				stats[key] = maxi(1, int(roundf(
					float(stats[key]) * 1.03)))
		creature["stats"] = stats
	creature["level"] = level
# At the cap XP has nowhere to go; it does not pile up
# in the save behind a max level word.
	creature["xp"] = 0 if level >= 10 else xp
	return gained


func resolve_battle(node: Dictionary, won: bool, captured: Array,
		dead_wild: int, fighter_ids: Array = []) -> Dictionary:
# Resolve against the real node, so the claim,
# respawn, and rewards land on the map once,
# however the call arrives (see _canonical_node).
	node = _canonical_node(node)
# The gate lives in core, not the Fight button: a
# resolve below can_fight (sealed Spire, home ground,
# claimed node, empty den, warband elsewhere) pays
# nothing at all, however the call arrives. A real
# fight starts through can_fight and neither the
# warband nor the node moves while it runs, so the
# same gate still passes at resolve. One exception:
# a real fight can finish with every fighter knocked
# out, so nobody marching at resolve refuses only
# when no squad fighter is named. The named
# fighters are the ones who started it, and a
# worker at its post never marched: naming one
# opens no gate and earns it no fight XP. The
# bench past the squad cap never entered the
# battle roster either, so an awake named fighter
# must be marching now, and knocked out named
# fighters fill only the cap the marchers leave:
# one fight fields squad_cap creatures, never
# the whole roster named at resolve.
	var marching_ids: Array = []
	for creature in marching_squad():
		marching_ids.append(String(creature.get("id", "")))
	var named_fighters: Array = []
	var named_ko: Array = []
	for creature in roster:
		if not fighter_ids.has(String(
				creature.get("id", ""))) \
				or String(creature.get("assignment",
					"squad")) != "squad":
			continue
		if marching_ids.has(String(creature.get("id", ""))):
			named_fighters.append(creature)
		elif int(creature.get("ko_days", 0)) > 0:
			named_ko.append(creature)
	for creature in named_ko:
		if named_fighters.size() >= squad_cap():
			break
		named_fighters.append(creature)
	var gate := can_fight(node)
	if not bool(gate["ok"]) \
			and String(gate.get("reason", "")) \
				== "nobody is marching" \
			and not named_fighters.is_empty():
		gate = {"ok": true}
	if not bool(gate["ok"]):
		return {"claimed": false, "rewards": {}, "xp": 0,
			"level_ups": [], "refused": true,
			"reason": String(gate.get("reason", ""))}
	var result := {"claimed": false, "rewards": {}}
# Warlord creatures cannot be netted: the battle
# refuses the net, and core refuses the capture a
# resolve names anyway, so no call below the scene
# rosters a warlord beast or pays capture XP for it.
# A creature joins once, same gate: only a wild foe
# nets, so naming your own roster (or you) rosters
# no twin, and naming one wild twice joins it and
# pays its capture XP once.
	var roster_ids: Array = []
	for creature in roster:
		roster_ids.append(String(creature.get("id", "")))
# Captures join only foes fielded, same gate:
# naming nine distinct wilds at the one-foe
# Thorn Den rostered nine and paid nine captures
# of XP. One foe has one fate, so accepted
# captures cap at the field the node fields.
	var foes_fielded: int = warlord_squad("swarm").size() \
		if String(node["kind"]) in ["stronghold", "spire"] \
		else spec_bloodlines(String(node["id"])).size()
# And captures are the foes fielded, not just as
# many: a Kiln wild named at the one-Briar Thorn
# Den joined, handing any bloodline to day one.
# Each accepted capture spends one fielded slot
# of its bloodline. Strongholds and the Spire
# field warlords only, so no plain wild nets
# there however it is named.
	var fielded_left: Array = [] \
		if String(node["kind"]) in ["stronghold", "spire"] \
		else spec_bloodlines(String(node["id"]))
	var accepted: Array = []
	var accepted_ids: Array = []
	for creature in captured:
		if accepted.size() >= foes_fielded:
			break
		if not creature is Dictionary \
				or bool(creature.get("warlord", false)) \
				or not bool(creature.get("wild", false)):
			continue
		var capture_kind := String(
			creature.get("dominant", ""))
		if not fielded_left.has(capture_kind):
			continue
		var capture_id := String(creature.get("id", ""))
		# Identity included: an empty id skipped the
		# join-once read, so the same nameless record
		# named twice at a two-of-a-kind den joined
		# twice, rostered with nothing for save, editor,
		# or fighter naming to tell apart. Every foe
		# fielded carries an id; none means never fielded.
		# Borrowed identity too: You and the warlords
		# are fielded fresh every fight and never sit
		# in the roster, so a capture wearing your id
		# (or a warlord's) joined past the roster read
		# and the next battle fielded two units under
		# one id. Those ids are never a wild foe's own.
		# Future identity too: wild ids carry the serial
		# battle_roster minted them with, so a capture
		# wearing the next serial a den will field joined
		# today and a later battle fielded two units under
		# one id, the capture marching beside its namesake
		# foe. A serial past the counter was never fielded.
		var future_id := false
		if capture_id.begins_with("wild_"):
			var serial_text := capture_id.get_slice("_",
				capture_id.get_slice_count("_") - 1)
			future_id = serial_text.is_valid_int() \
				and int(serial_text) > _capture_serial
		if capture_id == "" or capture_id == "player_avatar" \
				or capture_id.begins_with("wl_") \
				or future_id \
				or roster_ids.has(capture_id) \
				or accepted_ids.has(capture_id):
			continue
		fielded_left.erase(capture_kind)
		accepted.append(creature)
		accepted_ids.append(capture_id)
# Kills pay only foes fielded, same gate: the
# battle counts its dead off the units it fielded,
# and core pays no more than that count, however
# the call arrives. A netted foe is not also dead,
# so accepted captures come off the same count,
# and junk negative kills dock no XP.
	dead_wild = clampi(dead_wild, 0,
		maxi(foes_fielded - accepted.size(), 0))
	var xp_gain := (30 if won else 10) + accepted.size() * 10 \
		+ dead_wild * 5
	result["xp"] = xp_gain
	result["level_ups"] = []
# XP pays the creatures who fought, named by the
# caller: the battle marks its knocked out before
# resolve, so marching_squad read here drops the
# KO'd fighter and pulls a benched creature into
# the cap slice, paying the bench for a fight it
# missed. No names (headless callers) keeps the
# marching truth.
	var earners: Array = marching_squad()
	if not fighter_ids.is_empty():
		earners = named_fighters
	for creature in earners:
		if award_xp(creature, xp_gain) > 0:
			result["level_ups"].append(String(creature["name"]))
	if dead_wild > 0:
		inventory["raw_meat"] = int(inventory["raw_meat"]) + dead_wild
		result["rewards"]["raw_meat"] = dead_wild
	for creature in accepted:
		var joined := heal_record(creature)
		# And captures join wild-shaped, not just
		# wild-named: the record a resolve hands over
		# could arrive tier 4 with a second bloodline,
		# foreign parts, level 10, and 999 stats,
		# handing fusion's whole ladder to day one.
		# The foe the node fielded was tier 1, one
		# bloodline, its own parts, level 1, a species
		# of its bloodline, stats in the roll band
		# around that species; the joined record is
		# that creature. Identity inside the band
		# (species, rolled stats, a real trait) crosses
		# the net untouched.
		var joined_kind := String(joined.get("dominant", ""))
		joined["tier"] = 1
		joined["second"] = ""
		joined["parts"] = (Bloodlines.OWN_PARTS.get(
			joined_kind, {}) as Dictionary).duplicate()
		joined["lineage"] = []
		joined["level"] = 1
		joined["xp"] = 0
		if not Bloodlines.TRAITS.has(
				String(joined.get("trait", ""))):
			joined["trait"] = ""
		var species_list: Array = Creatures.SPECIES.get(
			joined_kind, [])
		var species_index := -1
		for i in range(species_list.size()):
			if String(species_list[i]["name"]) \
					== String(joined.get("species", "")):
				species_index = i
				break
		if species_index < 0 and not species_list.is_empty():
			species_index = 0
			joined["species"] = String(
				species_list[0]["name"])
		# Own-named too: species was read against the
		# bloodline, but the name beside it was taken
		# on faith, so a Briar of a real species joined
		# wearing a warlord's name on card, report, and
		# save. A wild foe is named for its species.
		if String(joined.get("species", "")) != "":
			joined["name"] = String(joined["species"])
		var species_stats := Creatures.species_base(
			joined_kind, species_index)
		var joined_stats: Dictionary = joined.get("stats", {})
		var banded_stats := {}
		for key in Bloodlines.BASE_STATS:
			var base_value := int(species_stats.get(key, 1))
			banded_stats[key] = clampi(
				int(joined_stats.get(key, base_value)),
				maxi(1, int(roundf(base_value * 0.90))),
				maxi(1, int(roundf(base_value * 1.10))))
		joined["stats"] = banded_stats
		joined["team"] = "player"
		joined["wild"] = false
		joined["assignment"] = "squad"
		joined["bond"] = 0
		# Unmarked and awake, same shape: signature and
		# immunity are fusion's earned marks, and the
		# netted foe arrives neither knocked out for a
		# season nor hungry, however the record named it.
		joined["signature"] = ""
		joined["immunity"] = ""
		# Own-faced too: the look genome is fusion's
		# face, and the body builder reads its posture,
		# skin, and ear grafts whether or not a second
		# bloodline stands beside it, so a capture
		# wearing one joined in another species' face.
		# A wild foe carries no genome; erasing it
		# reads as its own species throughout.
		joined.erase("look")
		joined["ko_days"] = 0
		joined["hungry"] = false
		# No meal credit either: meal_rest is earned by
		# eating (Tireless rests fed the dawn after a
		# meal), so a record carrying it in rested fed
		# its first dawn without ever eating. The trait
		# is the foe's own and crosses; the credit is not.
		joined["meal_rest"] = false
		# No written program either: gambit lines are
		# earned by tier and bond, so six lines named
		# at resolve sat locked only until both grew,
		# then woke as a program nobody earned or
		# wrote. The foe fielded its tier 1 defaults;
		# the joined record carries those, one source.
		joined["gambits"] = Battle.default_gambits(joined)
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
				var cores := _claimed_stronghold_count()
				if cores == 1:
					inventory["heirloom_core"] = int(inventory["heirloom_core"]) + 1
					result["rewards"]["heirloom_core"] = 1
				# Conquest widens the squad; the takeover
				# panel names the new cap in plain words.
				result["rewards"]["squad_cap"] = squad_cap()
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
		# Rank is earned, not named: job rank is tier,
		# tier caps at 4, and an Apex works at tier + 1,
		# so five is the widest watch one guard stands.
		# A rank named past that below the scene covered
		# every claimed node, raid-proof with one Fang.
		for i in range(clampi(int(guard.get("rank", 0)), 0, 5)):
			slots.append(String(guard.get("name", "")))
	for node in nodes:
		node["guarded"] = false
		node["guard_name"] = ""
	for node in _named_nodes():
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
	for node in _named_nodes():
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
		var pay := _spec_yield(String(node["id"]))
		for item in pay:
			var amount := int(pay[item])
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
