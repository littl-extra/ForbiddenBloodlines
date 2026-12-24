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


static func wild(bloodline: String, pos: Vector2i, rng: RandomNumberGenerator, id: String = "") -> Dictionary:
	var stats := {}
	for key in Bloodlines.BASE_STATS:
		var base := float(Bloodlines.BASE_STATS[key])
		stats[key] = maxi(1, int(roundf(base * rng.randf_range(0.85, 1.15))))
	var trait_id := ""
	if rng.randf() < 0.05:
		var traits := Bloodlines.TRAITS.keys()
		trait_id = String(traits[rng.randi_range(0, traits.size() - 1)])
	return {
		"id": id if id != "" else "wild_%s" % bloodline,
		"name": WILD_NAMES.get(bloodline, bloodline),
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


static func starter(bloodline: String, pos: Vector2i, id: String = "") -> Dictionary:
	return {
		"id": id if id != "" else "starter_%s" % bloodline,
		"name": "%s starter" % Bloodlines.NAMES.get(bloodline, bloodline),
		"team": "player",
		"wild": false,
		"tier": 1,
		"dominant": bloodline,
		"second": "",
		"parts": Bloodlines.OWN_PARTS[bloodline].duplicate(),
		"pos": pos,
		"stats": Bloodlines.BASE_STATS.duplicate(),
		"lineage": [],
		"assignment": "squad",
	}


## Slice 1 demo: Kiln, Shell and Gale against their own wheel,
## one wild flagged Keep so the Net comes out.
static func demo_squad(seed_value: int = 20261224) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var keep_wild := wild("shell", Vector2i(6, 2), rng, "wild_shell")
	keep_wild["keep"] = true
	# Base stats on the Keep target so the demo capture reads clean.
	keep_wild["stats"] = Bloodlines.BASE_STATS.duplicate()
	keep_wild["trait"] = ""
	return [
		starter("kiln", Vector2i(1, 1), "p_kiln"),
		starter("shell", Vector2i(1, 3), "p_shell"),
		starter("gale", Vector2i(1, 5), "p_gale"),
		keep_wild,
		wild("gale", Vector2i(6, 0), rng, "wild_gale"),
		wild("briar", Vector2i(6, 4), rng, "wild_briar"),
	]
