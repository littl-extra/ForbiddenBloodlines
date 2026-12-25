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


static func wild(bloodline: String, pos: Vector2i, rng: RandomNumberGenerator, id: String = "") -> Dictionary:
	var stats := {}
	for key in Bloodlines.BASE_STATS:
		var base := float(Bloodlines.BASE_STATS[key])
		stats[key] = maxi(1, int(roundf(base * rng.randf_range(0.85, 1.15))))
	var species_list: Array = SPECIES.get(bloodline, [])
	var species: Dictionary = species_list[rng.randi_range(0, species_list.size() - 1)] if not species_list.is_empty() else {}
	if not species.is_empty():
		var lean := String(species["lean"])
		stats[lean] = maxi(1, int(roundf(float(stats[lean]) * 1.12)))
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
	# Species identity from minute one: Ember hits, Crag
	# guards, Squall runs. Same lean wilds carry.
	var stats: Dictionary = Bloodlines.BASE_STATS.duplicate()
	if not species_list.is_empty():
		var lean := String(species_list[0]["lean"])
		stats[lean] = maxi(1, int(roundf(float(stats[lean]) * 1.12)))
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
