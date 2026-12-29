extends RefCounted
## Battle slice core: grid, charge-time turns, poise, Net capture,
## gambits. Pure data, no nodes; the main scene only draws this.
## Rules from docs/DESIGN.md, calls from docs/DECISIONS.md:
## gambits drive, knockout for a day is the sting, no permadeath.
##
## CT notes the design doc asked to check: shift_ct() moves the
## counter directly and it may go negative (floored at -50), so a
## Shock or Tar Pit penalty right after a full turn still lands in
## full instead of vanishing into a zero floor. No action gives any
## one creature as much CT as the action cost (Tailwind +25 on a
## 50-cost tail is the shape of it).

const Bloodlines = preload("res://src/bloodlines.gd")

## The fight field (Micheal, 2026-12-25): 22x20, squads
## start 13 hexes apart with real ground behind both
## lines. One move must not group everyone into a brawl;
## closing takes turns, flanking has room, and the
## terrain between the lines is the fight before the
## fight. Hexes exist only where creatures can walk;
## past the field is cliff.
const FIELD_W := 22
const FIELD_H := 20

const CT_READY := 100.0
const CT_FLOOR := -50.0
const COST_HEAD := 100.0
const COST_QUICK := 50.0
const NET_REACH := 3
const CLUB_REACH := 2
const CLUB_POISE := 20.0
const SIPHON_POISE := 10.0
## The harmful statuses, one list: the ally_statused gambit
## condition counts these and Pollen Puff cleanses these, so
## the condition and the cleanse can never disagree. Smoke
## Veil is a gift, never on this list.
const HARMFUL_STATUSES := ["burn", "poison", "bleed", "root", "mark"]

var grid_w := 9
var grid_h := 12
var levels: Dictionary = {} # Vector2i -> int 0..3
var units: Array = [] # creature dictionaries, insertion order
var log_lines: Array = []
var nets := 3
var turn_count := 0

var _rng := RandomNumberGenerator.new()
var _fire: Dictionary = {} # Vector2i -> {turns, maker}
var _briar: Dictionary = {} # Vector2i -> {turns, maker, team}
var _bog: Dictionary = {} # Vector2i -> {turns, maker}
var _signature_events: Array = [] # {unit, name} since last drain


func _init() -> void:
	_rng.seed = 1


func set_seed(s: int) -> void:
	_rng.seed = s


func setup(p_units: Array, w: int = 9, h: int = 12, p_levels: Dictionary = {}) -> void:
	grid_w = maxi(w, 1)
	grid_h = maxi(h, 1)
	levels = p_levels.duplicate()
	units.clear()
	log_lines.clear()
	_fire.clear()
	_briar.clear()
	_bog.clear()
	_signature_events.clear()
	turn_count = 0
	for u in p_units:
		add_unit(u)
	_apply_opening_synergies()


## Fill defaults from the design doc's data shape. Wild creatures
## have second = "" and empty lineage.
func add_unit(u: Dictionary) -> Dictionary:
	var dominant := String(u.get("dominant", "kiln"))
	var parts: Dictionary = u.get("parts", Bloodlines.OWN_PARTS.get(dominant, {}))
	var stats: Dictionary = Bloodlines.BASE_STATS.duplicate()
	stats.merge(u.get("stats", {}), true)
	var unit := {
		"id": String(u.get("id", "unit_%d" % units.size())),
		"name": String(u.get("name", Bloodlines.NAMES.get(dominant, dominant))),
		"team": String(u.get("team", "player")),
		"wild": bool(u.get("wild", false)),
		"player_avatar": bool(u.get("player_avatar", false)),
		"tier": int(u.get("tier", 1)),
		"dominant": dominant,
		"second": String(u.get("second", "")),
		"parts": parts.duplicate(),
		"trait": String(u.get("trait", "")),
		"pos": u.get("pos", Vector2i.ZERO),
		"facing": u.get("facing", Vector2i(1, 0) if String(u.get("team", "player")) == "player" else Vector2i(-1, 0)),
		"max_hp": int(stats["hp"]),
		"hp": int(u.get("hp", stats["hp"])),
		"power": int(stats["power"]),
		"guard": int(stats["guard"]),
		"speed": maxi(1, int(stats["speed"]) + (1 if String(u.get("trait", "")) == "quickblood" else 0)
			- (2 if bool(u.get("hungry", false)) else 0)),
		"poise_max": float(stats["poise"]) * (1.25 if String(u.get("trait", "")) == "stonebelly" else 1.0),
		"poise": 0.0,
		"ct": float(u.get("ct", 0.0)),
		"statuses": {},
		"keep": bool(u.get("keep", false)),
		"warlord": bool(u.get("warlord", false)),
		"captured": false,
		"ko": false,
		"ko_days": 0,
		"dead": false,
		"stun_turns": 0,
		"stun_gate": false,
		"shocked_since_turn": false,
		"tarred_since_turn": false,
		"moved_this_turn": false,
		"slipstream_active": false,
		"bond": int(u.get("bond", 0)),
		"heat_stacks": 0,
		"shield": 0,
		"counter_used": false,
		"poison_source": "",
		"assignment": String(u.get("assignment", "squad")),
		"lineage": u.get("lineage", []),
		# Identity rides through the fight: a netted unit
		# joins the roster as itself, so species, rolled
		# stats, level, and look genome must survive the
		# unit shape instead of being rebuilt flat after.
		"species": String(u.get("species", "")),
		"stats": stats.duplicate(),
		"level": int(u.get("level", 1)),
		"xp": int(u.get("xp", 0)),
		"look": (u.get("look", {}) as Dictionary).duplicate(true),
		"signature": String(u.get("signature", "")),
		"immunity": String(u.get("immunity", "")),
		"gambits": (u.get("gambits", []) as Array).duplicate(true),
	}
	if unit["gambits"].is_empty():
		unit["gambits"] = default_gambits(unit)
	units.append(unit)
	return unit



## The gambit catalog, endgame first. Every condition and action
## exists now; progression rations them later. Tier is the draft
## unlock rung, not yet enforced.
const GAMBIT_CONDITIONS := [
	{"id": "always_nearest", "label": "Foe: nearest", "tier": 0},
	{"id": "foe_weakest", "label": "Foe: weakest", "tier": 1},
	{"id": "stunned_keep_foe", "label": "Foe: stunned, net it", "tier": 1},
	{"id": "foe_stunned", "label": "Foe: stunned", "tier": 1},
	{"id": "foe_weak_to_head", "label": "Foe: weak to my head", "tier": 2},
	{"id": "ally_under_half", "label": "Ally: HP under half", "tier": 2},
	{"id": "foe_poisoned", "label": "Foe: poisoned", "tier": 2},
	{"id": "foe_burning", "label": "Foe: burning", "tier": 2},
	{"id": "foe_rooted", "label": "Foe: rooted", "tier": 3},
	{"id": "foe_poised", "label": "Foe: poise over 70%", "tier": 3},
	{"id": "ally_under_quarter", "label": "Ally: HP under quarter", "tier": 3},
	{"id": "self_under_half", "label": "Self: HP under half", "tier": 3},
	{"id": "foe_adjacent", "label": "Foe: adjacent", "tier": 3},
	{"id": "high_ground_in_reach", "label": "High ground in reach", "tier": 4},
	{"id": "foe_marked", "label": "Foe: marked", "tier": 2},
	{"id": "foe_bleeding", "label": "Foe: bleeding", "tier": 2},
	{"id": "foe_strong_vs_me", "label": "Foe: strong vs me", "tier": 3},
	{"id": "self_poised", "label": "Self: poise over 70%", "tier": 3},
	{"id": "ally_stunned", "label": "Ally: stunned", "tier": 3},
	{"id": "foe_on_high_ground", "label": "Foe: on high ground", "tier": 4},
	{"id": "ally_ko_risk", "label": "Ally: poise over 70%", "tier": 3},
	{"id": "foe_unmarked", "label": "Foe: unmarked", "tier": 2},
	{"id": "foe_unpoisoned", "label": "Foe: unpoisoned", "tier": 2},
	{"id": "ally_statused", "label": "Ally: harmful status", "tier": 3},
	{"id": "keep_foe_poised", "label": "Foe: poise over 70%", "tier": 3},
	{"id": "keep_foe_healthy", "label": "Foe: HP over half", "tier": 3},
	{"id": "no_nets_left", "label": "No nets left", "tier": 3},
	{"id": "rare_trait_foe", "label": "Foe: rare trait", "tier": 3},
	{"id": "foe_on_fire_tile", "label": "Foe: standing in fire", "tier": 4},
	{"id": "foe_in_briar", "label": "Foe: standing in briar", "tier": 4},
	{"id": "ally_next_turn_soon", "label": "Ally: acts soon", "tier": 4},
	{"id": "foe_next_turn_soon", "label": "Foe: acts soon", "tier": 4},
	{"id": "self_on_fire_tile", "label": "Self: standing in fire", "tier": 4},
	{"id": "foe_is_warlord", "label": "Foe: warlord creature", "tier": 4},
	{"id": "only_keep_left", "label": "Only one foe left", "tier": 4},
	{"id": "foes_outnumber_us", "label": "Foes outnumber us", "tier": 4},
	{"id": "ally_count_down", "label": "An ally is down", "tier": 4},
]
const GAMBIT_ACTIONS := [
	{"id": "head", "label": "Head attack", "tier": 0},
	{"id": "tail", "label": "Tail skill", "tier": 1},
	{"id": "net", "label": "Throw Net", "tier": 1},
	{"id": "take_ground", "label": "Take high ground, then Head", "tier": 4},
	{"id": "wait", "label": "Wait", "tier": 0},
	{"id": "retreat", "label": "Retreat from target", "tier": 2},
	{"id": "advance", "label": "Advance on target", "tier": 1},
	{"id": "hold", "label": "Hold ground", "tier": 1},
]

## Lines a creature can actually read: tier + 1, plus one at
## full bond (3, the fusion threshold). Written lines past the
## cap are kept, never deleted; they grey out in the editor and
## do not fire until tier or bond earns them back.
const FULL_BOND := 3
const MAX_GAMBIT_LINES := 6


static func gambit_line_cap(unit: Dictionary) -> int:
	var cap := int(unit.get("tier", 1)) + 1
	if int(unit.get("bond", 0)) >= FULL_BOND:
		cap += 1
	return mini(cap, MAX_GAMBIT_LINES)


## Tier + 1 gambit lines, read top down. Fusion makes smarter
## fighters because higher tiers read more lines. The plain
## head-nearest fallback always sits under the lines.
static func default_gambits(unit: Dictionary) -> Array:
	var lines: Array = [
		{"if": "stunned_keep_foe", "do": "net"},
		{"if": "foe_weak_to_head", "do": "head"},
		{"if": "ally_under_half", "do": "tail"},
		{"if": "foe_poisoned", "do": "head"},
		{"if": "high_ground_in_reach", "do": "take_ground"},
	]
	return lines.slice(0, int(unit["tier"]) + 1)


func unit(id: String) -> Dictionary:
	for u in units:
		if u["id"] == id:
			return u
	return {}


func alive(u: Dictionary) -> bool:
	return not u.is_empty() and not u["captured"] and not u["ko"] and not u["dead"] and int(u["hp"]) > 0


## Whether the hide passive is live right now, by the same
## rules that apply it: Slipstream only inside its evasion
## window, Blood Scent only while a living foe is under half
## (the damage_preview threshold), the always-on hides only
## while standing. The scene shows the tell from this, so a
## lit hide never claims a passive that is not working.
func hide_passive_active(u: Dictionary) -> bool:
	if not alive(u):
		return false
	match String(u["parts"].get("hide", "")):
		"slipstream":
			return bool(u.get("slipstream_active", false))
		"blood_scent":
			for foe in foes_of(u):
				if alive(foe) and int(foe["hp"]) * 2 < int(foe["max_hp"]):
					return true
			return false
		"char_skin", "sap_skin", "plating", "ooze":
			return true
	return false


func foes_of(u: Dictionary) -> Array:
	var out: Array = []
	for other in units:
		if other["team"] != u["team"] and alive(other):
			out.append(other)
	return out


func allies_of(u: Dictionary) -> Array:
	var out: Array = []
	for other in units:
		if other["team"] == u["team"] and alive(other):
			out.append(other)
	return out


## Procedural terrain: seeded value noise smoothed into broad
## plateau tiers 0-3. Spawn columns stay low so nobody starts
## on a cliff; the middle rises. Same seed, same field, always.
static func generate_levels(seed_value: int, w: int = FIELD_W, h: int = FIELD_H) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var coarse: Dictionary = {}
	for cy in range(0, h, 3):
		for cx in range(0, w, 3):
			coarse[Vector2i(cx, cy)] = rng.randf()
	var levels: Dictionary = {}
	for y in range(h):
		for x in range(w):
			var gx := float(x) / 3.0
			var gy := float(y) / 3.0
			var x0 := int(gx) * 3
			var y0 := int(gy) * 3
			var fx := gx - float(int(gx))
			var fy := gy - float(int(gy))
			var v00: float = coarse.get(Vector2i(x0, y0), 0.5)
			var v10: float = coarse.get(Vector2i(mini(x0 + 3, w - 1), y0), 0.5)
			var v01: float = coarse.get(Vector2i(x0, mini(y0 + 3, h - 1)), 0.5)
			var v11: float = coarse.get(Vector2i(mini(x0 + 3, w - 1), mini(y0 + 3, h - 1)), 0.5)
			var value := lerpf(lerpf(v00, v10, fx), lerpf(v01, v11, fx), fy)
			# Center bias: the fight climbs toward the middle.
			var center := 1.0 - absf(float(x) - float(w - 1) / 2.0) / (float(w) / 2.0)
			value = value * 0.65 + center * 0.45
			var level := clampi(int(value * 3.4), 0, 3)
			if x <= 1 or x >= w - 2:
				level = mini(level, 1)
			if level > 0:
				levels[Vector2i(x, y)] = level
	return levels


func level_at(pos: Vector2i) -> int:
	return clampi(int(levels.get(pos, 0)), 0, 3)


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < grid_w and pos.y < grid_h


func occupant(pos: Vector2i) -> Dictionary:
	for u in units:
		if alive(u) and u["pos"] == pos:
			return u
	return {}


## Hex grid, odd-r offset coordinates: x is column, y is row,
## odd rows shift half a hex east. Distance converts to axial.
static func _axial(pos: Vector2i) -> Vector2i:
	return Vector2i(pos.x - (pos.y - (pos.y & 1)) / 2, pos.y)


static func dist(a: Vector2i, b: Vector2i) -> int:
	var aq := _axial(a)
	var bq := _axial(b)
	var dq := aq.x - bq.x
	var dr := aq.y - bq.y
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


static func neighbors(pos: Vector2i) -> Array:
	var even := [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1),
		Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
	var odd := [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
		Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	var dirs: Array = odd if (pos.y & 1) == 1 else even
	var out: Array = []
	for dir in dirs:
		out.append(pos + dir)
	return out


## One hex step from `from` that gets closest to `to`.
static func step_toward(from: Vector2i, to: Vector2i) -> Vector2i:
	var best := from
	var best_dist := dist(from, to)
	for next in neighbors(from):
		var d := dist(next, to)
		if d < best_dist:
			best_dist = d
			best = next
	return best


## Facing is one of the six axial hex directions, never a
## cardinal: on a hex field a diagonal neighbor is front or
## behind the same way on every row. Stored as an axial delta
## (east is (1, 0), west is (-1, 0)); the scene turns it into
## a body rotation through facing_cartesian, one truth.
const HEX_DIRS := [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


## Axial delta to pointy-top cartesian (x east, y south in
## rows). Every hex direction has the same length here, so
## plain dot products compare directions honestly.
static func facing_cartesian(axial: Vector2i) -> Vector2:
	return Vector2(1.7320508 * (float(axial.x) + 0.5 * float(axial.y)),
		1.5 * float(axial.y))


## The hex direction from one hex toward another, snapped to
## the nearest of the six. ZERO when from == to.
static func hex_direction(from: Vector2i, to: Vector2i) -> Vector2i:
	var rel := _axial(to) - _axial(from)
	if rel == Vector2i.ZERO:
		return Vector2i.ZERO
	var cart := facing_cartesian(rel)
	var best: Vector2i = HEX_DIRS[0]
	var best_dot := -INF
	for dir in HEX_DIRS:
		var dot := cart.dot(facing_cartesian(dir))
		if dot > best_dot:
			best_dot = dot
			best = dir
	return best


func _log(text: String) -> void:
	log_lines.append(text)


# --- synergies -----------------------------------------------------

func synergy_count(team: String, tag: String) -> int:
	var count := 0
	for u in units:
		if u["team"] != team or not alive(u):
			continue
		for slot in u["parts"]:
			if Bloodlines.PART_TAGS.get(u["parts"][slot], "") == tag:
				count += 1
				break
	return count


func synergy_active(team: String, tag: String) -> bool:
	var need := int(Bloodlines.SYNERGIES.get(tag, {}).get("need", 999))
	return synergy_count(team, tag) >= need


## Every heal in battle goes through here, so Grove's
## "healing +25%" means all of it: Pollen Puff, Sap Skin,
## Siphon drain, World-Root ring, Ironroot regen. The source
## team is whose synergy counts. Returns the amount healed
## before the max-HP cap, for logs.
func _heal(target: Dictionary, amount: int, source_team: String) -> int:
	if synergy_active(source_team, "grove"):
		amount = int(roundf(float(amount) * 1.25))
	target["hp"] = mini(int(target["max_hp"]), int(target["hp"]) + amount)
	return amount


## Every burn in battle goes through here, so Blaze's
## "burn lasts 1 turn longer" means all of it: Ember Lob,
## Char Skin, Firestorm, Blood Furnace, and standing in a
## fire tile a Blaze squad laid. Returns whether it stuck.
func _apply_burn(target: Dictionary, source_team: String) -> bool:
	var turns := 3 if synergy_active(source_team, "blaze") else 2
	return apply_status(target, "burn", turns)


## The pair of bloodlines sets the signature. Looked up, never
## stored, so a balance change updates every creature.
func signature_name(u: Dictionary) -> String:
	if String(u.get("second", "")) == "":
		return ""
	return String(Bloodlines.signature_for(String(u["dominant"]), String(u["second"])).get("name", ""))


## A signature that actually did something announces itself.
## The scene keys its burst, name floater, and tone off this
## stream, so a conditional signature that never fired (Marsh
## Gas on a clean foe) stays silent instead of celebrating a
## plain hit. One event per creature per drain: a signature
## with two halves is still one moment.
func _note_signature(u: Dictionary) -> void:
	var sig := signature_name(u)
	if sig == "":
		return
	for event in _signature_events:
		if String(event["unit"]) == String(u["id"]):
			return
	_signature_events.append({"unit": String(u["id"]), "name": sig})


## Hand the scene every signature that fired since the last
## drain, and clear the slate.
func drain_signature_events() -> Array:
	var events := _signature_events.duplicate()
	_signature_events.clear()
	return events


func _adjacent(a: Vector2i, b: Vector2i) -> bool:
	return dist(a, b) == 1


func _neighbor(a: Vector2i, b: Vector2i) -> bool:
	return dist(a, b) == 1


func _apply_opening_synergies() -> void:
	for team in ["player", "wild"]:
		if synergy_active(team, "aerial"):
			for u in units:
				if u["team"] == team and alive(u):
					shift_ct(u["id"], 25.0)


# --- charge time ---------------------------------------------------

func shift_ct(id: String, amount: float) -> float:
	var u := unit(id)
	if u.is_empty() or not is_finite(amount):
		return 0.0
	u["ct"] = maxf(float(u["ct"]) + amount, CT_FLOOR)
	return float(u["ct"])


func _ready_unit() -> Dictionary:
	var best: Dictionary = {}
	for u in units:
		if alive(u) and float(u["ct"]) >= CT_READY:
			if best.is_empty() or float(u["ct"]) > float(best["ct"]):
				best = u
	return best


## Advance counters to the next actor. A stunned creature loses
## that turn here, which is the capture window closing; after the
## stun it gets one normal turn before its poise can fill again.
func next_actor() -> String:
	if winner() != "":
		return ""
	for guard in range(10000):
		var ready := _ready_unit()
		if ready.is_empty():
			var ticks := INF
			for u in units:
				if alive(u) and int(u["speed"]) > 0:
					ticks = minf(ticks, ceilf((CT_READY - float(u["ct"])) / float(u["speed"])))
			if ticks == INF:
				return ""
			for u in units:
				if alive(u) and int(u["speed"]) > 0:
					var cap := CT_READY + float(u["speed"])
					u["ct"] = minf(float(u["ct"]) + float(u["speed"]) * ticks, cap)
			continue
		if int(ready["stun_turns"]) > 0:
			ready["ct"] = float(ready["ct"]) - COST_HEAD
			ready["stun_turns"] = int(ready["stun_turns"]) - 1
			ready["shocked_since_turn"] = false
			ready["tarred_since_turn"] = false
			if int(ready["stun_turns"]) == 0:
				ready["stun_gate"] = true
			_log("%s loses a turn, stunned." % ready["name"])
			if winner() != "":
				return ""
			continue
		return String(ready["id"])
	return ""


func winner() -> String:
	var teams := {}
	for u in units:
		if alive(u):
			teams[u["team"]] = true
	if teams.size() == 1:
		return String(teams.keys()[0])
	if teams.is_empty() and not units.is_empty():
		return "none"
	return ""


# --- movement ------------------------------------------------------

func move_points(u: Dictionary) -> int:
	var points := 4 if u["parts"].get("limbs", "") == "wings" else 3
	if u["trait"] == "longstride":
		points += 1
	return points


## Limbs that leave the ground mid-move: Wings fly, Pounce
## leaps. Both cross bodies and enemy briar, neither lands
## on a body or in enemy thorns. Burrow passes under bodies
## but briar roots still stop it.
func _airborne(u: Dictionary) -> bool:
	return u["parts"].get("limbs", "") in ["wings", "pounce"]


## Bog entry cost: doubled on the ground, normal for limbs
## that fly, leap, or burrow past it.
func _step_cost(u: Dictionary, next: Vector2i) -> int:
	if _bog.has(next) and not _airborne(u) \
			and u["parts"].get("limbs", "") != "burrow":
		return 2
	return 1


func _passable(u: Dictionary, pos: Vector2i, landing: bool) -> bool:
	if not in_bounds(pos):
		return false
	if _briar.has(pos) and String(_briar[pos]["team"]) != String(u["team"]):
		# Briar stops enemies on the ground. Wings fly and
		# Pounce leaps over it, but both land to end a turn,
		# and nobody lands in enemy thorns.
		if not (_airborne(u) and not landing):
			return false
	var occ := occupant(pos)
	if not occ.is_empty() and occ["id"] != u["id"]:
		if landing:
			return false
		# Wings fly over, Pounce leaps over, Burrow passes
		# under. Others are blocked.
		return _airborne(u) or u["parts"].get("limbs", "") == "burrow"
	return true


## Dijkstra over the grid. Bog doubles entry cost, except
## Wings fly over it and Burrow passes under it. This raw
## map includes pass-through tiles; reachable() below keeps
## only tiles a creature may end its move on, and move_unit
## walks the raw map to paint the trail it actually crossed.
func _reachable_all(u: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if u["statuses"].has("root"):
		out[u["pos"]] = 0
		return out
	var budget := move_points(u)
	var frontier: Array = [[u["pos"], 0]]
	out[u["pos"]] = 0
	while not frontier.is_empty():
		var cell: Array = frontier.pop_front()
		var pos: Vector2i = cell[0]
		var cost: int = cell[1]
		for next in neighbors(pos):
			var step := _step_cost(u, next)
			var total := cost + step
			if total > budget:
				continue
			if out.has(next) and int(out[next]) <= total:
				continue
			if not _passable(u, next, false):
				continue
			out[next] = total
			frontier.append([next, total])
	return out


## Tiles a creature may end its move on. Passing through a
## body is fine for Wings/Burrow; landing on one is not, and
## nobody lands in enemy thorns.
func reachable(u: Dictionary) -> Dictionary:
	var all := _reachable_all(u)
	var landable: Dictionary = {}
	for pos in all:
		if _passable(u, pos, true):
			landable[pos] = all[pos]
	return landable


## The hexes a move crosses, start to landing, rebuilt from
## the Dijkstra costs: each step back goes to a neighbor
## whose cost plus the entry step equals this tile's cost.
func _path(u: Dictionary, to: Vector2i) -> Array:
	var costs := _reachable_all(u)
	if not costs.has(to):
		return []
	var path: Array = [to]
	var here: Vector2i = to
	while here != u["pos"]:
		var stepped := false
		for next in neighbors(here):
			if not costs.has(next):
				continue
			var step := _step_cost(u, here)
			if int(costs[next]) + step == int(costs[here]):
				path.push_front(next)
				here = next
				stepped = true
				break
		if not stepped:
			return []
	return path


## Manual move (Micheal, 2026-12-25): FFT Move then Act.
## The player picks the blue tile; the creature walks
## there and still acts this turn from that tile. The
## hand move suppresses auto-close in act().
func manual_move(id: String, to: Vector2i) -> bool:
	var u := unit(id)
	if u.is_empty() or not alive(u):
		return false
	if bool(u.get("moved_by_hand", false)):
		return false
	if not move_unit(id, to):
		return false
	u["moved_by_hand"] = true
	return true


func move_unit(id: String, to: Vector2i) -> bool:
	var u := unit(id)
	if u.is_empty() or not alive(u):
		return false
	if not reachable(u).has(to):
		return false
	var from: Vector2i = u["pos"]
	var walked := _path(u, to) if to != from else []
	if to != from:
		# Face the way the last step walked, in hex directions.
		var prev: Vector2i = walked[walked.size() - 2] if walked.size() > 1 else from
		u["facing"] = hex_direction(prev, to)
		# Trail limbs paint every hex crossed, not just the
		# one left behind. The landing hex stays clean: the
		# creature is standing there, not trailing through it.
		var trail := walked.duplicate()
		trail.pop_back()
		match String(u["parts"].get("limbs", "")):
			"blast_hop":
				for pos in trail:
					paint_tile("fire", pos, id)
			"rootstride":
				for pos in trail:
					paint_tile("briar", pos, id, String(u["team"]))
			"slither":
				for pos in trail:
					paint_tile("bog", pos, id)
	u["pos"] = to
	# Real hexes walked this act, detours included: the scene
	# sounds one step per hex, so the count must be the road,
	# not the crow-flies distance. Shoves set pos directly and
	# never count as steps.
	if to != from:
		u["walk_steps"] = int(u.get("walk_steps", 0)) \
			+ maxi(walked.size() - 1, 0)
	if to != from:
		u["moved_this_turn"] = true
	if to != from:
		u["slipstream_active"] = true
		if u["statuses"].has("bleed"):
			_status_damage(u, 0.10 * float(u["max_hp"]), "bleeds moving")
	if signature_name(u) == "Seedstorm" and to != from:
		# Every hex it crosses sprouts briar, landing
		# included, along the path actually walked.
		for pos in walked:
			paint_tile("briar", pos, String(u["id"]), String(u["team"]))
		_note_signature(u)
	return true


static func signi(v: int) -> int:
	return 1 if v > 0 else (-1 if v < 0 else 0)


# --- statuses ------------------------------------------------------

func apply_status(target: Dictionary, status: String, turns: int, source_id: String = "") -> bool:
	if Bloodlines.immunity_for(String(target["second"])) == status:
		return false
	if target["parts"].get("hide", "") == "ooze":
		turns = int(ceilf(float(turns) / 2.0))
	var statuses: Dictionary = target["statuses"]
	if status == "poison":
		var current: Dictionary = statuses.get("poison", {"stacks": 0, "turns": 0})
		current["stacks"] = mini(int(current["stacks"]) + 1, 3)
		current["turns"] = maxi(int(current["turns"]), turns)
		statuses["poison"] = current
		if source_id != "":
			target["poison_source"] = source_id
	else:
		statuses[status] = maxi(int(statuses.get(status, 0)), turns)
	return true


## Pollen Puff's cleanse: strip every harmful status, keep
## gifts like Smoke Veil. Returns what came off, in
## HARMFUL_STATUSES order, so the log and tests read plain.
func cleanse_statuses(target: Dictionary) -> Array:
	var removed: Array = []
	for status in HARMFUL_STATUSES:
		if target["statuses"].has(status):
			target["statuses"].erase(status)
			removed.append(status)
	if removed.has("poison"):
		target["poison_source"] = ""
	return removed


func _tick_statuses(u: Dictionary) -> void:
	var statuses: Dictionary = u["statuses"]
	if u["parts"].get("hide", "") == "sap_skin" and alive(u):
		_heal(u, int(roundf(0.05 * float(u["max_hp"]))), String(u["team"]))
	if statuses.has("burn"):
		_status_damage(u, 0.08 * float(u["max_hp"]), "burns")
	if statuses.has("poison"):
		var poison: Dictionary = statuses["poison"]
		var ticks := 1
		var source := unit(String(u.get("poison_source", "")))
		if not source.is_empty() and synergy_active(String(source["team"]), "venom"):
			ticks = 2
		for i in range(ticks):
			_status_damage(u, 0.03 * float(poison["stacks"]) * float(u["max_hp"]), "suffers poison")
	for status in statuses.keys():
		if status == "root":
			continue # root blocks this turn's move; act() expires it after
		if status == "poison":
			var poison: Dictionary = statuses["poison"]
			poison["turns"] = int(poison["turns"]) - 1
			if int(poison["turns"]) <= 0:
				statuses.erase(status)
		else:
			statuses[status] = int(statuses[status]) - 1
			if int(statuses[status]) <= 0:
				statuses.erase(status)


func _status_damage(u: Dictionary, amount: float, verb: String) -> void:
	var dmg := maxi(1, int(roundf(amount)))
	if bool(u["wild"]):
		dmg = mini(dmg, maxi(0, int(u["hp"]) - 1)) # status stops at 1 HP on wild
	if dmg > 0:
		u["hp"] = int(u["hp"]) - dmg
		_log("%s %s for %d." % [u["name"], verb, dmg])
		_check_down(u)


func _check_down(u: Dictionary) -> void:
	if int(u["hp"]) > 0 or u["ko"] or u["dead"] or u["captured"]:
		return
	u["hp"] = 0
	if u["statuses"].has("poison") and String(u.get("poison_source", "")) != "":
		var source := unit(String(u["poison_source"]))
		if not source.is_empty() and signature_name(source) == "Plaguebearer":
			for foe in foes_of(source):
				if _adjacent(u["pos"], foe["pos"]) and alive(foe):
					if apply_status(foe, "poison", 3, String(source["id"])):
						_note_signature(source)
					_log("Plague spreads to %s." % foe["name"])
	if bool(u["wild"]):
		u["dead"] = true
		_log("%s is down. Meat and loot." % u["name"])
	else:
		# Knockout is the sting. Never lost.
		u["ko"] = true
		u["ko_days"] = 1
		_log("%s is knocked out for a day." % u["name"])


## Next day: knocked-out creatures wake at half HP.
func recover_next_day() -> void:
	for u in units:
		if u["ko"]:
			u["ko_days"] = maxi(0, int(u["ko_days"]) - 1)
			if int(u["ko_days"]) == 0:
				u["ko"] = false
				u["hp"] = maxi(1, int(u["max_hp"]) / 2)
				u["poise"] = 0.0
				u["ct"] = 0.0


# --- attacks -------------------------------------------------------

func _facing_bonus(attacker: Dictionary, target: Dictionary) -> Dictionary:
	# True hex geometry: the attacker's axial offset against
	# the target's hex facing. Front is the facing hemisphere
	# (the facing hex and its two neighbors), behind is the
	# opposite three; a perfectly side-on shot is neither.
	var rel := _axial(attacker["pos"]) - _axial(target["pos"])
	var dot := facing_cartesian(rel).dot(facing_cartesian(target["facing"]))
	return {"behind": dot < -0.01, "front": dot > 0.01}


func damage_preview(attacker: Dictionary, target: Dictionary, crit: bool = false) -> int:
	var head := String(attacker["parts"].get("head", ""))
	var attack_type := String(Bloodlines.part(head).get("bloodline", attacker["dominant"]))
	var mult := Bloodlines.damage_mult(attack_type, String(target["dominant"]))
	var height := clampi(level_at(attacker["pos"]) - level_at(target["pos"]), 0, 2)
	var height_rate := 0.20 if signature_name(attacker) == "Meteor" else 0.10
	mult *= 1.0 + height_rate * float(height)
	if signature_name(attacker) == "Heat Sink":
		mult *= 1.0 + 0.20 * float(int(attacker.get("heat_stacks", 0)))
	if String(attacker["parts"].get("hide", "")) == "blood_scent" and int(target["hp"]) * 2 < int(target["max_hp"]):
		mult *= 1.25
	if target["statuses"].has("mark") and attacker["team"] != target["team"]:
		mult *= 1.15
	var facing := _facing_bonus(attacker, target)
	if facing["behind"]:
		mult *= 1.25
	if facing["front"] and target["parts"].get("hide", "") == "plating":
		mult *= 0.75
	if target["parts"].get("hide", "") == "slipstream" and bool(target.get("slipstream_active", false)):
		mult *= 0.75
	var raw := float(attacker["power"]) * mult
	if crit:
		# Crit is 1.5x, never 2x: sim showed fang crit
		# one-shot a full HP Squall Jay (64 into 57),
		# zero net opportunity by dice. Crit also
		# fills poise half again in head_attack.
		raw *= 1.5
	return maxi(1, int(roundf(raw)) - int(target["guard"]))


func poise_preview(attacker: Dictionary, target: Dictionary) -> float:
	var head := String(attacker["parts"].get("head", ""))
	var attack_type := String(Bloodlines.part(head).get("bloodline", attacker["dominant"]))
	var base := 34.0 if head == "ram" else 24.0
	var height := clampi(level_at(attacker["pos"]) - level_at(target["pos"]), 0, 2)
	var amount := base * Bloodlines.poise_mult(attack_type, String(target["dominant"]))
	amount *= 1.0 + 0.10 * float(height)
	if signature_name(attacker) == "Snare Hunter" and target["statuses"].has("root"):
		amount *= 1.5
	if signature_name(target) == "Immovable" and bool(_facing_bonus(attacker, target)["front"]):
		amount = 0.0
	if synergy_active(String(target["team"]), "heavy"):
		amount *= 0.75
	return amount


## What a Head hit will really do, for the card and
## the why line: matchup, veil miss, the filling-hit
## cap, shield eating first, gated or stunned poise.
## damage_preview alone promised raw numbers the hit
## never paid. Non-crit base, same as head_attack
## before its crit roll.
func head_preview(attacker: Dictionary,
		target: Dictionary) -> Dictionary:
	var head := String(attacker["parts"].get("head", ""))
	var attack_type := String(Bloodlines.part(head) \
		.get("bloodline", attacker["dominant"]))
	var out := {
		"matchup": Bloodlines.matchup(attack_type,
			String(target["dominant"])),
		"attack_type": attack_type,
		"damage": 0, "poise": 0.0,
		"veil_miss": false, "will_break": false,
		"shield_absorbed": 0,
	}
	if Bloodlines.head_reach(head) > 1 \
			and target["statuses"].has("smoke_veil"):
		out["veil_miss"] = true
		return out
	var poise_hit := poise_preview(attacker, target)
	var will_break := not bool(target["stun_gate"]) \
		and int(target["stun_turns"]) == 0 \
		and float(target["poise"]) + poise_hit \
			>= float(target["poise_max"])
	var dmg := damage_preview(attacker, target)
	if will_break:
		dmg = mini(dmg, maxi(0, int(target["hp"]) - 1))
	var absorbed := mini(maxi(int(target.get(
		"shield", 0)), 0), maxi(dmg, 0))
	out["damage"] = maxi(dmg - absorbed, 0)
	out["shield_absorbed"] = absorbed
	out["will_break"] = will_break
	if int(target["stun_turns"]) > 0:
		out["poise"] = 0.0
	elif bool(target["stun_gate"]):
		out["poise"] = clampf(float(target["poise_max"]) \
			- 1.0 - float(target["poise"]), 0.0, poise_hit)
	else:
		out["poise"] = poise_hit
	return out


## Head attack. Does not spend CT; act() owns turn costs so tests
## and direct orders can call this plainly.
func head_attack(attacker_id: String, target_id: String, opts: Dictionary = {}) -> Dictionary:
	var attacker := unit(attacker_id)
	var target := unit(target_id)
	var result := {"ok": false, "damage": 0, "poise": 0.0, "broke": false, "crit": false}
	if attacker.is_empty() or target.is_empty() or not alive(attacker) or not alive(target):
		return result
	var head := String(attacker["parts"].get("head", ""))
	var reach := Bloodlines.head_reach(head)
	if dist(attacker["pos"], target["pos"]) > reach:
		result["reason"] = "out of reach"
		return result
	_face_toward(attacker, target["pos"])
	if reach > 1 and target["statuses"].has("smoke_veil"):
		_log("%s shoots into %s's smoke veil and misses." % [attacker["name"], target["name"]])
		result["ok"] = true
		result["missed"] = true
		return result
	var crit_chance := 0.25 if head == "rend" else 0.10
	var crit := bool(opts.get("force_crit", false)) or (not bool(opts.get("no_crit", false)) and _rng.randf() < crit_chance)
	var dmg := damage_preview(attacker, target, crit)
	var poise_hit := poise_preview(attacker, target)
	if crit:
		poise_hit *= 1.5
	var will_break := not bool(target["stun_gate"]) and int(target["stun_turns"]) == 0 \
		and float(target["poise"]) + poise_hit >= float(target["poise_max"])
	if will_break:
		# The hit that fills the bar cannot kill.
		dmg = mini(dmg, maxi(0, int(target["hp"]) - 1))
	var was_alive := alive(target)
	if int(target.get("shield", 0)) > 0 and dmg > 0:
		var absorbed := mini(int(target["shield"]), dmg)
		target["shield"] = int(target["shield"]) - absorbed
		dmg -= absorbed
		_log("%s's shield absorbs %d." % [target["name"], absorbed])
	target["hp"] = int(target["hp"]) - dmg
	if signature_name(attacker) == "Meteor" and level_at(attacker["pos"]) > level_at(target["pos"]):
		_note_signature(attacker)
	if signature_name(attacker) == "Snare Hunter" and target["statuses"].has("root"):
		_note_signature(attacker)
	if signature_name(target) == "Immovable" and bool(_facing_bonus(attacker, target)["front"]):
		_note_signature(target)
	if signature_name(target) == "Heat Sink" and dmg > 0:
		target["heat_stacks"] = mini(3, int(target.get("heat_stacks", 0)) + 1)
		_note_signature(target)
	if signature_name(attacker) == "Heat Sink":
		if int(attacker.get("heat_stacks", 0)) > 0:
			_note_signature(attacker)
		attacker["heat_stacks"] = 0
	result["ok"] = true
	result["damage"] = dmg
	result["crit"] = crit
	_log("%s hits %s with %s for %d%s." % [
		attacker["name"], target["name"],
		Bloodlines.part(head).get("name", head), dmg,
		" (crit)" if crit else ""])
	# Part riders.
	var shocked := false
	match head:
		"ember_lob":
			_apply_burn(target, String(attacker["team"]))
			paint_tile("fire", target["pos"], attacker_id)
		"vine_lash":
			apply_status(target, "root", 1)
			_pull(attacker, target)
		"ram":
			_push(attacker, target)
		"rend":
			apply_status(target, "bleed", 2)
		"arc_beak":
			shocked = _shock(attacker, target)
		"bile_spit":
			apply_status(target, "poison", 3, attacker_id)
	_signature_riders(attacker, target, crit, shocked, will_break)
	var raptor_above := signature_name(attacker) == "Raptor" and level_at(attacker["pos"]) > level_at(target["pos"])
	if reach == 1 and target["parts"].get("hide", "") == "char_skin" and alive(attacker) and not raptor_above:
		if _apply_burn(attacker, String(target["team"])):
			_log("%s's char skin burns %s." % [target["name"], attacker["name"]])
	# Poise.
	if int(target["stun_turns"]) == 0 and alive(target):
		var new_poise := float(target["poise"]) + poise_hit
		if bool(target["stun_gate"]):
			new_poise = minf(new_poise, float(target["poise_max"]) - 1.0)
		target["poise"] = new_poise
		result["poise"] = poise_hit
		if new_poise >= float(target["poise_max"]):
			target["poise"] = 0.0
			# Real window (sim, 2026-12-26): stun 1 with
			# random CT phase gave zero player actions
			# in a third of breaks, the foe was about to
			# act and ate the stun before anyone could
			# net. Break resets CT to 0 and stuns 2
			# lost turns: the window always holds real
			# player turns. Hunter synergy adds one.
			var window := 2
			if bool(target["wild"]) and synergy_active(String(attacker["team"]), "hunter"):
				window = 3
			target["stun_turns"] = window
			target["ct"] = minf(float(target["ct"]), 0.0)
			result["broke"] = true
			_log("%s's poise breaks. Capture window open." % target["name"] if bool(target["wild"]) else "%s's poise breaks." % target["name"])
			if signature_name(attacker) == "Raptor":
				_note_signature(attacker)
				# Moves again means a second move, not a CT
				# refund wearing the words. act() spends it
				# right after the hit; a direct head_attack
				# only raises the flag.
				result["raptor_move"] = true
	_check_down(target)
	if was_alive and not alive(target):
		if signature_name(attacker) == "Blood Furnace":
			shift_ct(attacker_id, 40.0)
			_note_signature(attacker)
			_log("Blood Furnace hurries its next turn.")
		if signature_name(attacker) == "Alpha":
			for ally in allies_of(attacker):
				if _adjacent(attacker["pos"], ally["pos"]) and alive(ally):
					shift_ct(String(ally["id"]), 20.0)
					_note_signature(attacker)
	# Counterbite: a neighbor strikes back, once between its turns.
	if alive(attacker) and not raptor_above:
		for ally in allies_of(target):
			if ally["id"] != target["id"] and alive(ally) and _neighbor(target["pos"], ally["pos"]) \
					and signature_name(ally) == "Counterbite" and not bool(ally.get("counter_used", false)) \
					and _neighbor(ally["pos"], attacker["pos"]):
				ally["counter_used"] = true
				_note_signature(ally)
				var counter_dmg := maxi(1, int(roundf(float(ally["power"]) * 0.5)) - int(attacker["guard"]))
				attacker["hp"] = int(attacker["hp"]) - counter_dmg
				_log("%s counterbites %s for %d." % [ally["name"], attacker["name"], counter_dmg])
				_check_down(attacker)
				break
	return result


## Signature riders on a head hit. Each signature supplies its
## own effect; none needs a specific part to work.
## nonlethal: this hit fills the poise bar, so no rider damage
## may finish the target either. The filling hit cannot kill,
## riders included; the capture window is the promise.
func _signature_riders(attacker: Dictionary, target: Dictionary, crit: bool, shocked: bool = false, nonlethal: bool = false) -> void:
	match signature_name(attacker):
		"Everburn":
			var permanent := 0
			for pos in _fire:
				if bool(_fire[pos].get("permanent", false)) and String(_fire[pos]["maker"]) == String(attacker["id"]):
					permanent += 1
			if permanent < 4 and paint_tile("fire", target["pos"],
					String(attacker["id"]), "", true):
				_note_signature(attacker)
		"Wildfire":
			paint_tile("briar", target["pos"], String(attacker["id"]),
				String(attacker["team"]))
			paint_tile("fire", target["pos"], String(attacker["id"]))
			_note_signature(attacker)
		"Firestorm":
			_apply_burn(target, String(attacker["team"]))
			_push(attacker, target)
			_note_signature(attacker)
		"Marsh Gas":
			if target["statuses"].has("poison"):
				_note_signature(attacker)
				var stacks := int(target["statuses"]["poison"]["stacks"])
				target["statuses"].erase("poison")
				var blast := int(roundf(0.10 * float(stacks) * float(target["max_hp"])))
				for victim in [target] + foes_of(attacker):
					if victim["id"] == target["id"] or _adjacent(target["pos"], victim["pos"]):
						if alive(victim):
							var dealt := blast
							if nonlethal and victim["id"] == target["id"]:
								dealt = mini(dealt,
									maxi(0, int(victim["hp"]) - 1))
							victim["hp"] = int(victim["hp"]) - dealt
							_log("Marsh gas detonates on %s for %d." % [victim["name"], blast])
							_check_down(victim)
		"Overgrowth":
			paint_tile("briar", target["pos"], String(attacker["id"]),
				String(attacker["team"]))
			apply_status(target, "poison", 3, String(attacker["id"]))
			_note_signature(attacker)
		"Thunderhead":
			var shocked_any := _shock(attacker, target)
			for foe in foes_of(attacker):
				if foe["id"] != target["id"] and _adjacent(target["pos"], foe["pos"]):
					shocked_any = _shock(attacker, foe) or shocked_any
			if shocked_any:
				_note_signature(attacker)
		"Septic Bite":
			if crit and target["statuses"].has("poison"):
				_note_signature(attacker)
				var stacks := int(target["statuses"]["poison"]["stacks"])
				target["statuses"].erase("poison")
				var pop := int(roundf(0.08 * float(stacks) * float(target["max_hp"])))
				if nonlethal:
					pop = mini(pop, maxi(0, int(target["hp"]) - 1))
				target["hp"] = int(target["hp"]) - pop
				_log("Septic bite pops poison on %s for %d." % [target["name"], pop])
		"Miasma":
			# Design: Shock spreads the target's Poison. A plain
			# head hit does not; the shock must actually land
			# (immunity and the lock limit both stop the spread).
			if shocked and target["statuses"].has("poison"):
				for foe in foes_of(attacker):
					if foe["id"] != target["id"] and _adjacent(target["pos"], foe["pos"]) and alive(foe):
						if apply_status(foe, "poison", 3, String(attacker["id"])):
							_note_signature(attacker)
							_log("Miasma spreads %s's poison to %s." % [target["name"], foe["name"]])
		"Blood Furnace":
			if target["statuses"].has("bleed"):
				if _apply_burn(target, String(attacker["team"])):
					_note_signature(attacker)


## Returns true only when the shock lands, so riders that key
## off Shock (Miasma) do not fire through immunity or the lock.
func _shock(attacker: Dictionary, target: Dictionary) -> bool:
	if Bloodlines.immunity_for(String(target["second"])) == "shock":
		return false
	if bool(target["shocked_since_turn"]):
		return false # lock limit: once between the victim's turns
	target["shocked_since_turn"] = true
	shift_ct(String(target["id"]), -20.0)
	_log("Shock delays %s's next turn." % target["name"])
	return true


func _push(attacker: Dictionary, target: Dictionary) -> void:
	if Bloodlines.immunity_for(String(target["second"])) == "push_pull":
		return
	if signature_name(target) == "Immovable":
		_note_signature(target)
		return
	var away: Vector2i = target["pos"] + (target["pos"] - attacker["pos"])
	var to: Vector2i = step_toward(target["pos"], away)
	if in_bounds(to) and occupant(to).is_empty():
		target["pos"] = to


func _pull(attacker: Dictionary, target: Dictionary) -> void:
	if Bloodlines.immunity_for(String(target["second"])) == "push_pull":
		return
	if signature_name(target) == "Immovable":
		_note_signature(target)
		return
	var to: Vector2i = step_toward(target["pos"], attacker["pos"])
	if in_bounds(to) and occupant(to).is_empty():
		target["pos"] = to


func _face_toward(u: Dictionary, pos: Vector2i) -> void:
	var dir := hex_direction(u["pos"], pos)
	if dir != Vector2i.ZERO:
		u["facing"] = dir


## Tail skill, quick action. Target may be ally, foe, or self
## depending on the part. Does not spend CT; act() does.
func tail_skill(actor_id: String, target_id: String) -> Dictionary:
	var actor := unit(actor_id)
	var target := unit(target_id)
	var result := {"ok": false}
	if actor.is_empty() or target.is_empty() or not alive(actor) or not alive(target):
		return result
	var tail := String(actor["parts"].get("tail", ""))
	# Your second verb is the Club (Micheal, 2026-12-26:
	# Shove did nothing, silly). Poise only, no damage,
	# reach 2: you fill the bar without killing the
	# creature you came to catch. Capture is your job.
	if bool(actor.get("player_avatar", false)):
		if dist(actor["pos"], target["pos"]) > CLUB_REACH:
			result["reason"] = "out of reach"
			return result
		_face_toward(actor, target["pos"])
		if int(target["stun_turns"]) == 0 and alive(target):
			var new_poise := float(target["poise"]) + CLUB_POISE
			if bool(target["stun_gate"]):
				new_poise = minf(new_poise, float(target["poise_max"]) - 1.0)
			target["poise"] = new_poise
			result["poise"] = CLUB_POISE
			if new_poise >= float(target["poise_max"]):
				target["poise"] = 0.0
				target["stun_turns"] = 2
				target["ct"] = minf(float(target["ct"]), 0.0)
				result["broke"] = true
				_log("%s clubs %s dizzy. Capture window open." % [actor["name"], target["name"]])
			else:
				_log("%s clubs %s. Poise +%d, no damage." % [actor["name"], target["name"], int(CLUB_POISE)])
		result["ok"] = true
		return result
	if dist(actor["pos"], target["pos"]) > Bloodlines.tail_reach(tail, String(actor["trait"])):
		result["reason"] = "out of reach"
		return result
	_face_toward(actor, target["pos"])
	match tail:
		"smoke_veil":
			target["statuses"]["smoke_veil"] = 2
			_log("%s veils %s in smoke." % [actor["name"], target["name"]])
		"pollen_puff":
			var heal := _heal(target,
				int(roundf(0.20 * float(target["max_hp"]))),
				String(actor["team"]))
			_log("%s heals %s for %d." % [actor["name"], target["name"], heal])
			result["healed"] = heal
			var cleansed := cleanse_statuses(target)
			if not cleansed.is_empty():
				_log("Pollen washes %s clean of %s." % [
					target["name"], ", ".join(cleansed)])
			result["cleansed"] = cleansed
		"upheave":
			var pos: Vector2i = target["pos"]
			levels[pos] = mini(3, level_at(pos) + 1)
			_log("%s upheaves the ground under %s to level %d." % [actor["name"], target["name"], level_at(pos)])
		"mark":
			apply_status(target, "mark", 2)
			_log("%s marks %s. Squad, focus." % [actor["name"], target["name"]])
		"tailwind":
			shift_ct(target_id, 25.0)
			_log("%s hurries %s's next turn." % [actor["name"], target["name"]])
		"siphon":
			if not target["statuses"].has("poison"):
				result["reason"] = "target not poisoned"
				return result
			var dmg := maxi(1, int(roundf(float(actor["power"]) * 0.75)) - int(target["guard"]))
			# Siphon fills poise too, so the filling-hit
			# law pays here like Head: this drain cannot
			# kill, and the heal only takes what landed.
			var will_break := not bool(target["stun_gate"]) \
				and int(target["stun_turns"]) == 0 \
				and float(target["poise"]) + SIPHON_POISE \
					>= float(target["poise_max"])
			if will_break:
				dmg = mini(dmg, maxi(0, int(target["hp"]) - 1))
			target["hp"] = int(target["hp"]) - dmg
			_heal(actor, dmg, String(actor["team"]))
			_log("%s siphons %d from %s." % [actor["name"], dmg, target["name"]])
			result["damage"] = dmg
			if int(target["stun_turns"]) == 0 and alive(target):
				var new_poise := float(target["poise"]) + SIPHON_POISE
				if bool(target["stun_gate"]):
					new_poise = minf(new_poise,
						float(target["poise_max"]) - 1.0)
				target["poise"] = new_poise
				result["poise"] = SIPHON_POISE
				if new_poise >= float(target["poise_max"]):
					target["stun_turns"] = 2
					target["ct"] = minf(float(target["ct"]), 0.0)
					target["poise"] = 0.0
					result["broke"] = true
					_log("%s is poise-broken. Stunned." % target["name"])
			_check_down(target)
		_:
			result["reason"] = "unknown tail"
			return result
	result["ok"] = true
	return result


## The foe a Net order would capture right now: any stunned
## wild foe. Keep is dead (Micheal, 2026-12-26: useless, go):
## the flag gate meant only the first defender could ever be
## netted and every other stunned foe was a zero window.
## The battle UI reads this same rule to enable its Net
## button, so the button and the core can never disagree.
func net_ready_foe() -> Dictionary:
	for u in units:
		if bool(u["wild"]) and not bool(u.get("warlord", false)) \
				and int(u["stun_turns"]) > 0 and alive(u):
			return u
	return {}


## Net: quick turn, range 3, sure capture on a stunned wild foe.
## Warlords' creatures cannot be netted; that flag arrives with
## the Spire slice.
func throw_net(actor_id: String, target_id: String) -> Dictionary:
	var actor := unit(actor_id)
	var target := unit(target_id)
	var result := {"ok": false}
	if actor.is_empty() or target.is_empty() or not alive(actor) or not alive(target):
		return result
	if nets <= 0:
		result["reason"] = "no nets"
		return result
	if bool(target.get("warlord", false)):
		result["reason"] = "warlord creatures cannot be netted"
		return result
	if not bool(target["wild"]) or int(target["stun_turns"]) <= 0:
		result["reason"] = "not a stunned wild foe"
		return result
	if dist(actor["pos"], target["pos"]) > NET_REACH:
		result["reason"] = "out of reach"
		return result
	_face_toward(actor, target["pos"])
	nets -= 1
	target["captured"] = true
	target["assignment"] = "squad"
	_log("%s nets %s. Captured." % [actor["name"], target["name"]])
	result["ok"] = true
	return result


# --- gambits -------------------------------------------------------

func _preferred_foe(u: Dictionary, candidates: Array) -> Dictionary:
	if candidates.is_empty():
		return {}
	# Marked first, then focus fire on the weakest, then
	# nearest. A squad that spreads damage across three
	# healthy foes loses to one that finishes a target.
	var pool := candidates.duplicate()
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_mark := 1 if a["statuses"].has("mark") else 0
		var b_mark := 1 if b["statuses"].has("mark") else 0
		if a_mark != b_mark:
			return a_mark > b_mark
		var a_frac := float(a["hp"]) / float(a["max_hp"])
		var b_frac := float(b["hp"]) / float(b["max_hp"])
		if absf(a_frac - b_frac) > 0.01:
			return a_frac < b_frac
		return dist(u["pos"], a["pos"]) < dist(u["pos"], b["pos"]))
	return pool[0]


func _move_toward(u: Dictionary, target_pos: Vector2i, want_reach: int, prefer_high: bool = false) -> void:
	var reach_map := reachable(u)
	var best: Vector2i = u["pos"]
	var best_score := INF
	for pos in reach_map:
		var d := dist(pos, target_pos)
		var score := float(maxi(0, d - want_reach)) * 10.0 + float(d)
		if prefer_high:
			# Taking ground means the highest tile that still
			# reaches, not a nudge toward any slope, and never
			# a cliff so far off the head cannot land.
			score = float(maxi(0, d - want_reach)) * 100.0 \
				- float(level_at(pos)) * 10.0 + float(d)
		if score < best_score:
			best_score = score
			best = pos
	if best != u["pos"]:
		move_unit(String(u["id"]), best)


## Raptor's second move after a poise break: reposition to
## the highest reachable tile, closest to the nearest living
## foe among equals, because its other half strikes from
## above. Stays put when no tile is higher or closer; Root
## and bleed apply as on any move. Returns the landing tile.
func _raptor_move(u: Dictionary) -> Vector2i:
	var here: Vector2i = u["pos"]
	var foes := foes_of(u)
	var best := here
	var best_level := level_at(here)
	var best_dist := 999
	for foe in foes:
		best_dist = mini(best_dist, dist(here, foe["pos"]))
	for pos in reachable(u):
		var d := 999
		for foe in foes:
			d = mini(d, dist(pos, foe["pos"]))
		if level_at(pos) > best_level or (level_at(pos) == best_level and d < best_dist):
			best = pos
			best_level = level_at(pos)
			best_dist = d
	if best != here and move_unit(String(u["id"]), best):
		_log("%s moves again after the break." % u["name"])
		return best
	return here


## One full gambit turn: read lines top down, move, act, spend CT.
## Direct orders bypass this and call the pieces plainly.

## Which side a tail skill serves. Ally tails heal, hurry, or
## veil their target; foe tails mark, drain, or raise ground
## under theirs. One table, read by manual orders, gambit
## validation, and the editor warning, so they cannot drift.
static func tail_side(tail: String) -> String:
	if tail in ["pollen_puff", "tailwind", "smoke_veil"]:
		return "ally"
	if tail in ["mark", "siphon", "upheave"]:
		return "foe"
	return ""


## Which side a gambit condition hands its action. Self and
## ally conditions name a friend; everything else names a foe,
## including squad conditions, whose target is the preferred
## foe to answer with.
static func gambit_condition_side(cond: String) -> String:
	if cond in ["self_under_half", "self_poised", "self_on_fire_tile"]:
		return "self"
	if cond in ["ally_under_half", "ally_under_quarter",
			"ally_stunned", "ally_ko_risk", "ally_statused",
			"ally_next_turn_soon"]:
		return "ally"
	return "foe"


## Squad conditions read the whole field, not one creature, so
## as an AND/NOT clause they gate on the field as written.
static func gambit_is_squad(cond: String) -> bool:
	return cond in ["only_keep_left", "foes_outnumber_us",
		"ally_count_down", "no_nets_left"]


static func gambit_condition_label(cond: String) -> String:
	for entry in GAMBIT_CONDITIONS:
		if String(entry["id"]) == cond:
			return String(entry["label"])
	return cond


## A line in words, compound clause included, so the editor,
## the think label, and the docs all read the same sentence.
static func gambit_line_text(line: Dictionary) -> String:
	var text := gambit_condition_label(String(line.get("if", "")))
	if String(line.get("and", "")) != "":
		text += " and " + gambit_condition_label(String(line["and"]))
	if String(line.get("not", "")) != "":
		text += " and not " + gambit_condition_label(String(line["not"]))
	return text


## One compound clause, judged honestly: a foe clause must
## hold for the very foe the line names (poisoned AND poised
## means one foe both, never two foes each half), while ally,
## self, and squad clauses read the field as a gate. A foe
## clause on a line that names a friend also reads the field.
func gambit_clause_holds(u: Dictionary, foes: Array,
		target: Dictionary, cond: String, head_type: String) -> bool:
	if gambit_condition_side(cond) == "foe" \
			and not gambit_is_squad(cond) \
			and String(target.get("team", "")) != String(u["team"]):
		return not _gambit_target(u, [target], cond, head_type).is_empty()
	return not _gambit_target(u, foes, cond, head_type).is_empty()


## The whole line: primary already named a target; the AND
## clause must also hold and the NOT clause must not.
func gambit_line_fires(u: Dictionary, foes: Array,
		target: Dictionary, line: Dictionary, head_type: String) -> bool:
	var and_cond := String(line.get("and", ""))
	if and_cond != "" and not gambit_clause_holds(u, foes, target, and_cond, head_type):
		return false
	var not_cond := String(line.get("not", ""))
	if not_cond != "" and gambit_clause_holds(u, foes, target, not_cond, head_type):
		return false
	return true


## Why a gambit line will not fire as written, in words the
## editor can show. Empty means the line is sound. The editor
## warns and keeps the line; act() skips it and reads on, so a
## mismatched tail never heals a foe or marks an ally.
func gambit_line_warning(u: Dictionary, line: Dictionary) -> String:
	var cond := String(line.get("if", ""))
	var action := String(line.get("do", ""))
	var known_cond := false
	for entry in GAMBIT_CONDITIONS:
		if String(entry["id"]) == cond:
			known_cond = true
	var known_action := false
	for entry in GAMBIT_ACTIONS:
		if String(entry["id"]) == action:
			known_action = true
	if not known_cond:
		return "Unknown condition: this line never fires."
	for clause_key in ["and", "not"]:
		var clause := String(line.get(clause_key, ""))
		if clause == "":
			continue
		var known_clause := false
		for entry in GAMBIT_CONDITIONS:
			if String(entry["id"]) == clause:
				known_clause = true
		if not known_clause:
			return "Unknown %s clause: this line never fires." % clause_key.to_upper()
		if clause in ["always_nearest", "foe_weakest"] \
				and gambit_condition_side(cond) == "foe":
			if clause_key == "not":
				return "That NOT clause always holds for the named foe; this line never fires."
			return "That AND clause always holds for the named foe; it changes nothing."
	if not known_action:
		return "Unknown action: this line never fires."
	if action == "net" and cond != "stunned_keep_foe":
		return "Nets only fire on a stunned foe."
	if action == "tail":
		var tail := String(u["parts"].get("tail", ""))
		var side := tail_side(tail)
		var want := gambit_condition_side(cond)
		if side == "ally" and want == "foe":
			return "Your tail helps allies, but this line names a foe."
		if side == "foe" and want != "foe":
			return "Your tail strikes foes, but this line names a friend."
		if tail == "siphon" and cond != "foe_poisoned" \
				and String(line.get("and", "")) != "foe_poisoned":
			return "Siphon only drains a poisoned foe."
		if tail == "mark" and (cond == "foe_marked" \
				or String(line.get("and", "")) == "foe_marked"):
			return "That foe is already marked."
	return ""


func _gambit_target(u: Dictionary, foes: Array, cond: String, head_type: String) -> Dictionary:
	match cond:
		"always_nearest":
			var best: Dictionary = {}
			var best_d := 999
			for foe in foes:
				var d := dist(u["pos"], foe["pos"])
				if d < best_d:
					best_d = d
					best = foe
			return best
		"foe_weakest":
			return _preferred_foe(u, foes)
		"stunned_keep_foe":
			# Id kept for saved lines; Keep gate is dead,
			# any stunned wild foe is the net moment.
			for foe in foes:
				if bool(foe["wild"]) and int(foe["stun_turns"]) > 0:
					return foe
		"foe_stunned":
			var stunned: Array = []
			for foe in foes:
				if int(foe["stun_turns"]) > 0:
					stunned.append(foe)
			return _preferred_foe(u, stunned)
		"foe_weak_to_head":
			var weak: Array = []
			for foe in foes:
				if Bloodlines.matchup(head_type, String(foe["dominant"])) == 1:
					weak.append(foe)
			if not weak.is_empty():
				return _preferred_foe(u, weak)
		"ally_under_half", "ally_under_quarter":
			var denom := 2 if cond == "ally_under_half" else 4
			var worst: Dictionary = {}
			var worst_frac := 2.0
			for ally in allies_of(u):
				if int(ally["hp"]) * denom < int(ally["max_hp"]):
					var frac := float(ally["hp"]) / float(ally["max_hp"])
					if frac < worst_frac:
						worst_frac = frac
						worst = ally
			return worst
		"self_under_half":
			if int(u["hp"]) * 2 < int(u["max_hp"]):
				return u
		"foe_poisoned":
			var hits: Array = []
			for foe in foes:
				if foe["statuses"].has("poison"):
					hits.append(foe)
			return _preferred_foe(u, hits)
		"foe_burning":
			var hits: Array = []
			for foe in foes:
				if foe["statuses"].has("burn"):
					hits.append(foe)
			return _preferred_foe(u, hits)
		"foe_rooted":
			var hits: Array = []
			for foe in foes:
				if foe["statuses"].has("root"):
					hits.append(foe)
			return _preferred_foe(u, hits)
		"foe_poised":
			var poised: Array = []
			for foe in foes:
				if float(foe["poise"]) > 0.7 * float(foe["poise_max"]):
					poised.append(foe)
			return _preferred_foe(u, poised)
		"foe_adjacent":
			for foe in foes:
				if dist(u["pos"], foe["pos"]) <= 1:
					return foe
		"high_ground_in_reach":
			# The name is the rule: a reachable tile higher
			# than this one, close enough to hit a foe from.
			# Flat fields and far cliffs do not fire it.
			var reach := Bloodlines.head_reach(
				String(u["parts"].get("head", "")))
			var here := level_at(u["pos"])
			for foe in foes:
				for pos in reachable(u):
					if level_at(pos) > here and dist(pos, foe["pos"]) <= reach:
						return foe
			return {}
		"foe_marked":
			var hits: Array = []
			for foe in foes:
				if foe["statuses"].has("mark"):
					hits.append(foe)
			return _preferred_foe(u, hits)
		"foe_bleeding":
			var hits: Array = []
			for foe in foes:
				if foe["statuses"].has("bleed"):
					hits.append(foe)
			return _preferred_foe(u, hits)
		"foe_strong_vs_me":
			for foe in foes:
				if Bloodlines.matchup(String(foe["dominant"]), String(u["dominant"])) == 1:
					return foe
		"self_poised":
			if float(u["poise"]) > 0.7 * float(u["poise_max"]):
				return u
		"ally_stunned":
			for ally in allies_of(u):
				if int(ally["stun_turns"]) > 0:
					return ally
		"foe_on_high_ground":
			for foe in foes:
				if level_at(foe["pos"]) > level_at(u["pos"]):
					return foe
		"ally_ko_risk":
			var risk: Dictionary = {}
			var risk_frac := 0.7
			for ally in allies_of(u):
				var frac := float(ally["poise"]) / float(ally["poise_max"])
				if frac > risk_frac:
					risk_frac = frac
					risk = ally
			return risk
		"foe_unmarked":
			var unmarked: Array = []
			for foe in foes:
				if not foe["statuses"].has("mark"):
					unmarked.append(foe)
			return _preferred_foe(u, unmarked)
		"foe_unpoisoned":
			var clean: Array = []
			for foe in foes:
				if not foe["statuses"].has("poison"):
					clean.append(foe)
			return _preferred_foe(u, clean)
		"ally_statused":
			var hurt: Dictionary = {}
			var hurt_count := 0
			for ally in allies_of(u):
				var count := 0
				for status in HARMFUL_STATUSES:
					if ally["statuses"].has(status):
						count += 1
				if count > hurt_count:
					hurt_count = count
					hurt = ally
			return hurt
		"keep_foe_poised":
			for foe in foes:
				if float(foe["poise"]) > 0.7 * float(foe["poise_max"]):
					return foe
		"keep_foe_healthy":
			for foe in foes:
				if int(foe["hp"]) * 2 > int(foe["max_hp"]):
					return foe
		"no_nets_left":
			if nets <= 0:
				return _preferred_foe(u, foes)
		"rare_trait_foe":
			var rare: Array = []
			for foe in foes:
				if String(foe.get("trait", "")) != "":
					rare.append(foe)
			return _preferred_foe(u, rare)
		"foe_on_fire_tile":
			var burning: Array = []
			for foe in foes:
				if _fire.has(foe["pos"]):
					burning.append(foe)
			return _preferred_foe(u, burning)
		"foe_in_briar":
			var tangled: Array = []
			for foe in foes:
				if _briar.has(foe["pos"]):
					tangled.append(foe)
			return _preferred_foe(u, tangled)
		"ally_next_turn_soon":
			var soon_ally: Dictionary = {}
			var soon_ct := CT_READY - 25.0
			for ally in allies_of(u):
				if String(ally["id"]) != String(u["id"]) and float(ally["ct"]) >= soon_ct:
					soon_ct = float(ally["ct"]) + 0.001
					soon_ally = ally
			return soon_ally
		"foe_next_turn_soon":
			var soon_foe: Dictionary = {}
			var foe_ct := CT_READY - 25.0
			for foe in foes:
				if float(foe["ct"]) >= foe_ct:
					foe_ct = float(foe["ct"]) + 0.001
					soon_foe = foe
			return soon_foe
		"self_on_fire_tile":
			if _fire.has(u["pos"]):
				return u
		"foe_is_warlord":
			var warlords: Array = []
			for foe in foes:
				if bool(foe.get("warlord", false)):
					warlords.append(foe)
			return _preferred_foe(u, warlords)
		"only_keep_left":
			if foes.size() == 1:
				return foes[0]
		"foes_outnumber_us":
			if foes.size() > allies_of(u).size():
				return _preferred_foe(u, foes)
		"ally_count_down":
			for other in units:
				if String(other["team"]) == String(u["team"]) and not alive(other) and not bool(other["captured"]):
					return _preferred_foe(u, foes)
	return {}


func act(actor_id: String, order: String = "", order_target: String = "") -> Dictionary:
	var u := unit(actor_id)
	var result := {"ok": false, "kind": "wait", "moved_hexes": 0}
	if u.is_empty() or not alive(u):
		return result
	u["walk_steps"] = 0
	turn_count += 1
	u["slipstream_active"] = false # protection ends at its next turn
	u["shocked_since_turn"] = false
	u["tarred_since_turn"] = false
	u["counter_used"] = false
	# Stillness is per turn: last turn's march must not deny
	# this turn's hold. move_unit sets it again only on a
	# real move, so wait/hold/head-in-place all count still.
	u["moved_this_turn"] = bool(u.get("moved_by_hand", false))
	_tick_statuses(u)
	if not alive(u):
		u["ct"] = float(u["ct"]) - COST_HEAD
		result["signature_events"] = drain_signature_events()
		return result
	var foes := foes_of(u)
	if foes.is_empty():
		u["ct"] = float(u["ct"]) - COST_QUICK
		result["signature_events"] = drain_signature_events()
		return result
	var head := String(u["parts"].get("head", ""))
	var head_type := String(Bloodlines.part(head).get("bloodline", u["dominant"]))
	var action := ""
	var target: Dictionary = {}
	if order != "":
		# Manual order from the player. Automation is earned;
		# hands come first.
		match order:
			"head":
				action = "head"
				target = _preferred_foe(u, foes)
			"tail":
				action = "tail"
				# Your Club names a foe, never an ally.
				if not bool(u.get("player_avatar", false)) and tail_side(String(u["parts"].get("tail", ""))) == "ally":
					target = u
					for ally in allies_of(u):
						if float(ally["hp"]) / float(ally["max_hp"]) < float(target["hp"]) / float(target["max_hp"]):
							target = ally
				else:
					target = _preferred_foe(u, foes)
			"net":
				var ready := net_ready_foe()
				if not ready.is_empty():
					action = "net"
					target = ready
				else:
					action = "wait"
			_:
				action = "wait"
	var fired_line := -1
	var fired_cond := ""
	var fired_text := ""
	# Only earned lines read. Lines past the tier/bond cap stay
	# written but locked; the editor greys them the same way.
	for line_idx in range(mini(u["gambits"].size(),
			gambit_line_cap(u))):
		var line: Dictionary = u["gambits"][line_idx]
		if action != "":
			break
		# FFXII rule: a line switched off is skipped whole,
		# priority passes to the next line down.
		if not bool(line.get("on", true)):
			continue
		var cond := String(line.get("if", ""))
		var found := _gambit_target(u, foes, cond, head_type)
		if found.is_empty():
			continue
		# A line that cannot fire as written (mismatched tail,
		# net without a stunned Keep) is skipped, never half
		# fired: the think label must name the line that acted.
		if gambit_line_warning(u, line) != "":
			continue
		if not gambit_line_fires(u, foes, found, line, head_type):
			continue
		var line_action := String(line.get("do", "head"))
		if line_action == "net" and not (int(found.get("stun_turns", 0)) > 0 and nets > 0 and u["team"] == "player" and bool(found.get("wild", false)) and not bool(found.get("warlord", false))):
			continue
		action = line_action
		target = found
		fired_line = line_idx
		fired_cond = cond
		fired_text = gambit_line_text(line)
		if action == "take_ground":
			if not (order != "" and bool(u.get("moved_by_hand", false))):
				_move_toward(u, target["pos"], Bloodlines.head_reach(head), true)
			action = "head"
	if order != "" and order_target != "":
		var chosen := unit(order_target)
		if not chosen.is_empty() and alive(chosen):
			target = chosen
	if action == "":
		action = "head"
		target = _preferred_foe(u, foes)
	# Capture promise: once a wild foe is stunned, the squad
	# stops hurting it on its own. Net it or hit something
	# else. Overkill is deliberate only: a foe the player
	# tapped by name (order_target) may still be hit.
	# Siphon is the hurting tail; it waits rather than
	# retarget, since the next foe may carry no poison
	# and a half-fired drain is worse than a held turn.
	if u["team"] == "player" \
			and bool(target.get("wild", false)) \
			and int(target.get("stun_turns", 0)) > 0 \
			and order_target != String(target.get("id", "")):
		if action == "tail" \
				and String(u["parts"].get("tail", "")) == "siphon":
			action = "wait"
		elif action == "head":
			var others: Array = []
			for foe in foes:
				if foe["id"] != target["id"]:
					others.append(foe)
			if others.is_empty():
				action = "wait"
			else:
				target = _preferred_foe(u, others)
	var cost := COST_HEAD
	match action:
		"net":
			if not (order != "" and bool(u.get("moved_by_hand", false))):
				_move_toward(u, target["pos"], NET_REACH)
			var net_result := throw_net(actor_id, String(target["id"]))
			cost = COST_QUICK
			result = {"ok": bool(net_result["ok"]), "kind": "net", "target": target["id"],
				"captured": bool(target["captured"])}
		"tail":
			if not (order != "" and bool(u.get("moved_by_hand", false))):
				_move_toward(u, target["pos"], CLUB_REACH if bool(u.get("player_avatar", false)) else Bloodlines.tail_reach(String(u["parts"].get("tail", "")), String(u["trait"])))
			var tail_result := tail_skill(actor_id, String(target["id"]))
			cost = COST_QUICK
			result = {"ok": bool(tail_result["ok"]), "kind": "tail", "target": target["id"],
				"damage": int(tail_result.get("damage", 0)),
				"broke": bool(tail_result.get("broke", false)),
				"target_down": bool(target["ko"]) or bool(target["dead"]),
				"healed": int(tail_result.get("healed", 0)),
				"cleansed": (tail_result.get("cleansed", []) as Array).size()}
		"head":
			if not (order != "" and bool(u.get("moved_by_hand", false))):
				_move_toward(u, target["pos"], Bloodlines.head_reach(head))
			if dist(u["pos"], target["pos"]) <= Bloodlines.head_reach(head):
				var hit := head_attack(actor_id, String(target["id"]))
				result = {"ok": bool(hit["ok"]), "kind": "head", "target": target["id"],
					"damage": hit["damage"], "crit": bool(hit["crit"]),
					"broke": bool(hit["broke"]),
					"target_down": bool(target["ko"]) or bool(target["dead"])}
				if bool(hit.get("raptor_move", false)) and alive(u):
					result["raptor_moved"] = _raptor_move(u)
			else:
				_log("%s advances on %s." % [u["name"], target["name"]])
				result = {"ok": true, "kind": "advance", "target": target["id"]}
				cost = COST_QUICK
		"retreat":
			# Away from every foe, not just the named target,
			# and never trading one danger for a fire tile.
			var reach_map := reachable(u)
			var best: Vector2i = u["pos"]
			var best_score := -999.0
			for pos in reach_map:
				var nearest := 999
				for foe in foes:
					nearest = mini(nearest, dist(pos, foe["pos"]))
				var score := float(nearest) * 10.0
				if _fire.has(pos):
					score -= 25.0
				if _briar.has(pos) and String(_briar[pos].get("team", "")) != String(u["team"]):
					score -= 5.0
				score += float(level_at(pos))
				if score > best_score:
					best_score = score
					best = pos
			if best != u["pos"]:
				move_unit(actor_id, best)
			_log("%s retreats." % u["name"])
			cost = COST_QUICK
			result = {"ok": true, "kind": "retreat", "target": target["id"]}
		"advance":
			if not (order != "" and bool(u.get("moved_by_hand", false))):
				_move_toward(u, target["pos"], 1)
			_log("%s advances." % u["name"])
			cost = COST_QUICK
			result = {"ok": true, "kind": "advance", "target": target["id"]}
		"hold":
			_log("%s holds ground." % u["name"])
			cost = COST_QUICK
			result = {"ok": true, "kind": "hold"}
		_:
			_log("%s waits." % u["name"])
			cost = COST_QUICK
			result = {"ok": true, "kind": "wait"}
	if u["statuses"].has("root"):
		u["statuses"]["root"] = int(u["statuses"]["root"]) - 1
		if int(u["statuses"]["root"]) <= 0:
			u["statuses"].erase("root")
	result["moved_hexes"] = int(u.get("walk_steps", 0))
	result["gambit_line"] = fired_line
	result["gambit_if"] = fired_cond
	result["gambit_text"] = fired_text
	u["ct"] = float(u["ct"]) - cost
	u["stun_gate"] = false # one normal turn served
	u["moved_by_hand"] = false # next turn may move again
	_end_turn_tiles(u)
	result["signature_events"] = drain_signature_events()
	return result


func _end_turn_tiles(u: Dictionary) -> void:
	# Fire burns whoever ends a turn on it. Blaze counts
	# from the squad that laid the tile, not the victim's.
	if _fire.has(u["pos"]) and alive(u):
		var maker := unit(String(_fire[u["pos"]].get("maker", "")))
		_apply_burn(u, String(maker.get("team", "")))
	# World-Root ends its turn ringed in briar; allies on it heal.
	if signature_name(u) == "World-Root" and alive(u):
		_note_signature(u)
		for pos in neighbors(u["pos"]):
			if in_bounds(pos):
				paint_tile("briar", pos, String(u["id"]), String(u["team"]))
		for ally in allies_of(u):
			if _adjacent(u["pos"], ally["pos"]) and alive(ally):
				_heal(ally, int(roundf(0.05 * float(ally["max_hp"]))), String(u["team"]))
	# Ironroot holding still: regen and shield neighbors.
	if signature_name(u) == "Ironroot" and alive(u) and not bool(u["moved_this_turn"]):
		_note_signature(u)
		_heal(u, int(roundf(0.05 * float(u["max_hp"]))), String(u["team"]))
		for ally in allies_of(u):
			if _adjacent(u["pos"], ally["pos"]) and alive(ally):
				ally["shield"] = maxi(int(ally.get("shield", 0)), 10)
	# Tar Pit: foes ending a turn beside it lose 25 CT, once
	# between their turns.
	if alive(u) and not bool(u.get("tarred_since_turn", false)):
		for foe in foes_of(u):
			if signature_name(foe) == "Tar Pit" and _adjacent(u["pos"], foe["pos"]):
				u["tarred_since_turn"] = true
				shift_ct(String(u["id"]), -25.0)
				_note_signature(foe)
				_log("Tar Pit delays %s's next turn." % u["name"])
				break
	# Tiles last two of their maker's turns.
	for tiles in [_fire, _briar, _bog]:
		for pos in tiles.keys():
			if String(tiles[pos]["maker"]) == String(u["id"]) and not bool(tiles[pos].get("permanent", false)):
				tiles[pos]["turns"] = int(tiles[pos]["turns"]) - 1
				if int(tiles[pos]["turns"]) <= 0:
					tiles.erase(pos)


## One gate owns every painted tile and how paints interact,
## per DESIGN: fire spreads into briar, bog puts out fire.
## Exact rules: bog erases fire on its hex (Everburn included,
## that is the counterplay) and fire will not take on bogged
## ground. Fire ignites the connected briar patch it touches,
## hex to hex, except briar standing in bog, which is wet and
## breaks the chain; ignited fire is ordinary two-turn fire
## owned by the fire's maker, never permanent, so the Everburn
## cap still holds. Briar planted on or beside fire catches
## the same way, owned by that fire's maker. Returns whether
## the paint took.
func paint_tile(kind: String, pos: Vector2i, maker: String,
		team: String = "", permanent: bool = false) -> bool:
	if not in_bounds(pos):
		return false
	match kind:
		"bog":
			_fire.erase(pos)
			_bog[pos] = {"turns": 2, "maker": maker}
			return true
		"fire":
			if _bog.has(pos):
				return false
			_fire[pos] = {"turns": 999 if permanent else 2,
				"maker": maker, "permanent": permanent}
			_ignite_briar(pos, maker)
			return true
		"briar":
			_briar[pos] = {"turns": 2, "maker": maker, "team": team}
			if _fire.has(pos):
				_ignite_briar(pos, String(_fire[pos]["maker"]))
			else:
				for next in neighbors(pos):
					if _fire.has(next):
						_ignite_briar(pos,
							String(_fire[next]["maker"]))
						break
			return true
	return false


## Fire walks a connected briar patch. Wet briar (bog on the
## hex) never catches and stops the walk through it.
func _ignite_briar(start: Vector2i, maker: String) -> void:
	var queue: Array = [start]
	var seen := {start: true}
	while not queue.is_empty():
		var pos: Vector2i = queue.pop_front()
		for next in neighbors(pos):
			if seen.has(next) or not _briar.has(next) \
					or _bog.has(next):
				continue
			seen[next] = true
			if not _fire.has(next):
				_fire[next] = {"turns": 2, "maker": maker}
			queue.append(next)
	# The start hex itself: briar planted into flame burns too.
	if _briar.has(start) and not _bog.has(start) \
			and not _fire.has(start):
		_fire[start] = {"turns": 2, "maker": maker}


func fire_tiles() -> Dictionary:
	return _fire


func briar_tiles() -> Dictionary:
	return _briar


func bog_tiles() -> Dictionary:
	return _bog


## Every painted state on one hex, in paint order. A hex can
## carry fire, briar, and bog at once; the scene must show all
## of them, not whichever recolor wins. Owner team resolves
## through the maker when the record carries no team (fire and
## bog store maker only), so whose briar blocks you and whose
## fire burns you is never a guess.
func tile_tells(pos: Vector2i) -> Array:
	var tells: Array = []
	for pair in [["fire", _fire], ["briar", _briar], ["bog", _bog]]:
		var tiles: Dictionary = pair[1]
		if not tiles.has(pos):
			continue
		var rec: Dictionary = tiles[pos]
		var team := String(rec.get("team", ""))
		if team == "":
			team = String(unit(String(rec.get("maker", ""))).get("team", ""))
		tells.append({
			"kind": String(pair[0]),
			"team": team,
			"turns": int(rec.get("turns", 0)),
			"permanent": bool(rec.get("permanent", false)),
		})
	return tells


## How one painted hex reads, pure so the scene cannot drift
## from the rules: owner ring color (gold yours, red theirs,
## grey unknown), one pip per maker-turn left (clamped to the
## two a tile can hold), a crown instead of pips when the tile
## never fades (Everburn), and a glyph shape per kind so color
## is never the only signal.
static func tile_tell_spec(tell: Dictionary) -> Dictionary:
	var ring := Color(0.55, 0.55, 0.55)
	if String(tell.get("team", "")) == "player":
		ring = Color(1.0, 0.84, 0.25)
	elif String(tell.get("team", "")) == "wild":
		ring = Color(0.95, 0.25, 0.30)
	var permanent := bool(tell.get("permanent", false))
	return {
		"ring": ring,
		"pips": 0 if permanent else clampi(int(tell.get("turns", 0)), 0, 2),
		"crown": permanent,
		"glyph": String(tell.get("kind", "")),
	}
