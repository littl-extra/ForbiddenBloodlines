extends RefCounted
## Creature factory. A wild creature is tier 1: one bloodline, that
## bloodline's four parts, no second, no signature, one job at
## rank 1. Stats roll ±15% on wild spawns. About 1 in 20 shows a
## rare trait. Speed rolls too, and never scales with tier, so a
## fast wild is worth hunting.

const Bloodlines = preload("res://src/bloodlines.gd")

const WILD_NAMES := {
	"kiln": "Ember Pup", "briar": "Thorn Hare", "shell": "Crag Turtle",
	"fang": "Dusk Cat", "gale": "Squall Jay", "mire": "Bog Toad",
}

## Three species per bloodline: a stat lean and a body plan.
## Hunting a fast Squall Jay species is a real decision because
## Speed never scales with tier.
const SPECIES := {
	"kiln": [
		{"name": "Ember Pup", "lean": "power", "plan": Vector3(1.0, 1.0, 1.0)},
		{"name": "Cinder Boar", "lean": "hp", "plan": Vector3(1.15, 0.9, 1.1)},
		{"name": "Ash Fox", "lean": "speed", "plan": Vector3(1.1, 0.92, 0.8)},
	],
	"briar": [
		{"name": "Thorn Hare", "lean": "speed", "plan": Vector3(0.92, 1.05, 0.85)},
		{"name": "Moss Stag", "lean": "hp", "plan": Vector3(1.05, 1.15, 0.95)},
		{"name": "Bramble Badger", "lean": "guard", "plan": Vector3(1.1, 0.85, 1.05)},
	],
	"shell": [
		{"name": "Crag Turtle", "lean": "guard", "plan": Vector3(1.1, 0.85, 1.15)},
		{"name": "Bastion Crab", "lean": "poise", "plan": Vector3(1.2, 0.8, 1.25)},
		{"name": "Pebble Goat", "lean": "speed", "plan": Vector3(0.95, 1.0, 0.9)},
	],
	"fang": [
		{"name": "Dusk Cat", "lean": "speed", "plan": Vector3(1.1, 0.92, 0.8)},
		{"name": "Grave Wolf", "lean": "power", "plan": Vector3(1.12, 1.0, 0.9)},
		{"name": "Night Ferret", "lean": "poise", "plan": Vector3(1.18, 0.8, 0.75)},
	],
	"gale": [
		{"name": "Squall Jay", "lean": "speed", "plan": Vector3(0.92, 1.0, 0.8)},
		{"name": "Storm Kite", "lean": "power", "plan": Vector3(1.05, 1.05, 0.9)},
		{"name": "Cloud Bat", "lean": "hp", "plan": Vector3(0.95, 0.9, 1.05)},
	],
	"mire": [
		{"name": "Bog Toad", "lean": "hp", "plan": Vector3(1.1, 0.85, 1.1)},
		{"name": "Silt Eel", "lean": "speed", "plan": Vector3(1.25, 0.75, 0.7)},
		{"name": "Fen Snail", "lean": "poise", "plan": Vector3(1.0, 0.95, 1.1)},
	],
}


## Proper stat identity (Micheal, 2026-12-25): every
## bloodline has a base shape, every species leans one
## stat on top of it. Starters sit at their species base.
## Wilds roll +-15% around their own species base, never
## around one flat block. Fusion inherits the dominant
## parent's identity (fusion.gd), so identity compounds.
const BLOODLINE_BASE := {
	"kiln": {"hp": 0.98, "power": 1.04, "guard": 0.97, "speed": 1.0, "poise": 0.98},
	"briar": {"hp": 1.03, "power": 0.98, "guard": 1.0, "speed": 1.0, "poise": 1.02},
	"shell": {"hp": 1.03, "power": 0.97, "guard": 1.08, "speed": 1.0, "poise": 1.02},
	"fang": {"hp": 0.97, "power": 1.04, "guard": 0.96, "speed": 1.0, "poise": 0.97},
	"gale": {"hp": 0.97, "power": 1.0, "guard": 0.96, "speed": 1.0, "poise": 0.98},
	"mire": {"hp": 1.04, "power": 0.98, "guard": 1.02, "speed": 1.0, "poise": 1.03},
}


static func species_base(bloodline: String, species_index: int = 0) -> Dictionary:
	var stats := {}
	var mods: Dictionary = BLOODLINE_BASE.get(bloodline, {})
	for key in Bloodlines.BASE_STATS:
		stats[key] = maxi(1, int(roundf(float(Bloodlines.BASE_STATS[key])
			* float(mods.get(key, 1.0)))))
	var species_list: Array = SPECIES.get(bloodline, [])
	if species_index >= 0 and species_index < species_list.size():
		var lean := String(species_list[species_index]["lean"])
		stats[lean] = maxi(1, int(roundf(float(stats[lean]) * 1.08)))
	return stats


static func wild(bloodline: String, pos: Vector2i, rng: RandomNumberGenerator, id: String = "") -> Dictionary:
	# Roll order pinned: stat rolls first, species second,
	# trait third, so seeded dens stay the dens they were.
	var rolls := {}
	for key in Bloodlines.BASE_STATS:
		rolls[key] = rng.randf_range(0.85, 1.15)
	var species_list: Array = SPECIES.get(bloodline, [])
	var species_index := rng.randi_range(0, species_list.size() - 1) if not species_list.is_empty() else -1
	var species: Dictionary = species_list[species_index] if species_index >= 0 else {}
	var base_stats := species_base(bloodline, species_index)
	var stats := {}
	for key in base_stats:
		stats[key] = maxi(1, int(roundf(float(base_stats[key]) * float(rolls[key]))))
	var trait_id := ""
	if rng.randf() < 0.05:
		var traits := Bloodlines.TRAITS.keys()
		trait_id = String(traits[rng.randi_range(0, traits.size() - 1)])
	return {
		"id": id if id != "" else "wild_%s" % bloodline,
		"name": String(species.get("name", WILD_NAMES.get(bloodline, bloodline))),
		"species": String(species.get("name", "")),
		"team": "wild",
		"wild": true,
		"tier": 1,
		"dominant": bloodline,
		"second": "",
		"parts": Bloodlines.OWN_PARTS[bloodline].duplicate(),
		"trait": trait_id,
		"pos": pos,
		"stats": stats,
		"lineage": [],
		"assignment": "wild",
	}


## A starter is a real creature of its bloodline's first
## species, named like a wild one, body plan included. Stats
## stay at the even base: the species lean is a wild-spawn
## roll, and the opening squad is the fair baseline.
static func starter(bloodline: String, pos: Vector2i, id: String = "") -> Dictionary:
	var species_list: Array = SPECIES.get(bloodline, [])
	var species_name := String(species_list[0]["name"]) if not species_list.is_empty() else String(WILD_NAMES.get(bloodline, bloodline))
	var stats := species_base(bloodline, 0)
	return {
		"id": id if id != "" else "starter_%s" % bloodline,
		"name": species_name,
		"species": species_name,
		"team": "player",
		"wild": false,
		"tier": 1,
		"dominant": bloodline,
		"second": "",
		"parts": Bloodlines.OWN_PARTS[bloodline].duplicate(),
		"pos": pos,
		"stats": stats,
		"lineage": [],
		"assignment": "squad",
	}


## Slice 1 demo: Kiln, Shell and Gale against their own wheel,
## one wild flagged Keep so the Net comes out.
static func demo_squad(seed_value: int = 20261224) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var keep_wild := wild("shell", Vector2i(20, 10), rng, "wild_shell")
	keep_wild["keep"] = true
	# Base stats on the Keep target so the demo capture reads clean.
	keep_wild["stats"] = Bloodlines.BASE_STATS.duplicate()
	keep_wild["trait"] = ""
	return [
		starter("kiln", Vector2i(1, 7), "p_kiln"),
		starter("shell", Vector2i(1, 10), "p_shell"),
		starter("gale", Vector2i(1, 13), "p_gale"),
		keep_wild,
		wild("gale", Vector2i(20, 7), rng, "wild_gale"),
		wild("briar", Vector2i(20, 13), rng, "wild_briar"),
	]
