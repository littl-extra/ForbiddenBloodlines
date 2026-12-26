extends RefCounted
## Bloodline tables from docs/DESIGN.md. One set of tables drives
## the farm, the fights and the fusion lab. Signature, immunity,
## jobs and tags are looked up from a creature's fields, never
## stored on it, so a balance change updates every creature.

# Wheel order. Each beats the next two, loses to the previous two,
# even with its opposite.
const WHEEL: Array = ["kiln", "briar", "shell", "fang", "gale", "mire"]

const NAMES := {
	"kiln": "Kiln", "briar": "Briar", "shell": "Shell",
	"fang": "Fang", "gale": "Gale", "mire": "Mire",
}

# Part id -> slot, bloodline, reach. A part keeps its own bloodline
# and attacks with that type; weakness comes only from the
# creature's dominant bloodline.
const PARTS := {
	"ember_lob": {"slot": "head", "bloodline": "kiln", "reach": 4, "name": "Ember Lob"},
	"blast_hop": {"slot": "limbs", "bloodline": "kiln", "name": "Blast Hop"},
	"char_skin": {"slot": "hide", "bloodline": "kiln", "name": "Char Skin"},
	"smoke_veil": {"slot": "tail", "bloodline": "kiln", "reach": 3, "name": "Smoke Veil"},
	"vine_lash": {"slot": "head", "bloodline": "briar", "reach": 2, "name": "Vine Lash"},
	"rootstride": {"slot": "limbs", "bloodline": "briar", "name": "Rootstride"},
	"sap_skin": {"slot": "hide", "bloodline": "briar", "name": "Sap Skin"},
	"pollen_puff": {"slot": "tail", "bloodline": "briar", "reach": 3, "name": "Pollen Puff"},
	"ram": {"slot": "head", "bloodline": "shell", "reach": 1, "name": "Ram"},
	"burrow": {"slot": "limbs", "bloodline": "shell", "name": "Burrow"},
	"plating": {"slot": "hide", "bloodline": "shell", "name": "Plating"},
	"upheave": {"slot": "tail", "bloodline": "shell", "reach": 3, "name": "Upheave"},
	"rend": {"slot": "head", "bloodline": "fang", "reach": 1, "name": "Rend"},
	"pounce": {"slot": "limbs", "bloodline": "fang", "name": "Pounce"},
	"blood_scent": {"slot": "hide", "bloodline": "fang", "name": "Blood Scent"},
	"mark": {"slot": "tail", "bloodline": "fang", "reach": 5, "name": "Mark"},
	"arc_beak": {"slot": "head", "bloodline": "gale", "reach": 1, "name": "Arc Beak"},
	"wings": {"slot": "limbs", "bloodline": "gale", "name": "Wings"},
	"slipstream": {"slot": "hide", "bloodline": "gale", "name": "Slipstream"},
	"tailwind": {"slot": "tail", "bloodline": "gale", "reach": 3, "name": "Tailwind"},
	"bile_spit": {"slot": "head", "bloodline": "mire", "reach": 3, "name": "Bile Spit"},
	"slither": {"slot": "limbs", "bloodline": "mire", "name": "Slither"},
	"ooze": {"slot": "hide", "bloodline": "mire", "name": "Ooze"},
	"siphon": {"slot": "tail", "bloodline": "mire", "reach": 3, "name": "Siphon"},
}

const OWN_PARTS := {
	"kiln": {"head": "ember_lob", "limbs": "blast_hop", "hide": "char_skin", "tail": "smoke_veil"},
	"briar": {"head": "vine_lash", "limbs": "rootstride", "hide": "sap_skin", "tail": "pollen_puff"},
	"shell": {"head": "ram", "limbs": "burrow", "hide": "plating", "tail": "upheave"},
	"fang": {"head": "rend", "limbs": "pounce", "hide": "blood_scent", "tail": "mark"},
	"gale": {"head": "arc_beak", "limbs": "wings", "hide": "slipstream", "tail": "tailwind"},
	"mire": {"head": "bile_spit", "limbs": "slither", "hide": "ooze", "tail": "siphon"},
}

# The second bloodline grants one immunity.
const IMMUNITY := {
	"kiln": "burn", "briar": "root", "shell": "push_pull",
	"fang": "bleed", "gale": "shock", "mire": "poison",
}

# Jobs by bloodline (farm chores). Rank covers 4 plots or 2 stations.
const JOBS := {
	"kiln": "cook", "briar": "farm", "shell": "haul_mine",
	"fang": "guard_hunt", "gale": "mill", "mire": "water_brew",
}

const FAVORITE_MEAL := {
	"kiln": "ember_pepper_skewer", "briar": "turnip_stew",
	"shell": "bread", "fang": "roast_meat",
	"gale": "omelet", "mire": "elixir",
}

# All 21 signatures. Key is the sorted pair; same twice is an Apex.
# Forbidden pairs are opposites on the wheel and need an Heirloom Core.
const SIGNATURES := {
	"kiln+kiln": {"name": "Everburn", "forbidden": false},
	"briar+briar": {"name": "World-Root", "forbidden": false},
	"shell+shell": {"name": "Immovable", "forbidden": false},
	"fang+fang": {"name": "Alpha", "forbidden": false},
	"gale+gale": {"name": "Thunderhead", "forbidden": false},
	"mire+mire": {"name": "Plaguebearer", "forbidden": false},
	"briar+kiln": {"name": "Wildfire", "forbidden": false},
	"kiln+shell": {"name": "Heat Sink", "forbidden": false},
	"gale+kiln": {"name": "Firestorm", "forbidden": false},
	"kiln+mire": {"name": "Marsh Gas", "forbidden": false},
	"briar+shell": {"name": "Ironroot", "forbidden": false},
	"briar+fang": {"name": "Snare Hunter", "forbidden": false},
	"briar+mire": {"name": "Overgrowth", "forbidden": false},
	"fang+shell": {"name": "Counterbite", "forbidden": false},
	"gale+shell": {"name": "Meteor", "forbidden": false},
	"fang+gale": {"name": "Raptor", "forbidden": false},
	"fang+mire": {"name": "Septic Bite", "forbidden": false},
	"gale+mire": {"name": "Miasma", "forbidden": false},
	"fang+kiln": {"name": "Blood Furnace", "forbidden": true},
	"briar+gale": {"name": "Seedstorm", "forbidden": true},
	"mire+shell": {"name": "Tar Pit", "forbidden": true},
}

# Squad synergy tags count creatures, not parts. Part -> tag.
const PART_TAGS := {
	"ram": "heavy", "plating": "heavy",
	"wings": "aerial",
	"bile_spit": "venom", "siphon": "venom",
	"rend": "hunter", "pounce": "hunter", "mark": "hunter",
	"ember_lob": "blaze", "blast_hop": "blaze",
	"rootstride": "grove", "pollen_puff": "grove",
}

const SYNERGIES := {
	"heavy": {"need": 2, "effect": "25% less poise damage taken"},
	"aerial": {"need": 3, "effect": "open battle closer to the first turn"},
	"venom": {"need": 3, "effect": "poison ticks twice"},
	"hunter": {"need": 2, "effect": "capture window lasts 1 turn longer"},
	"blaze": {"need": 2, "effect": "burn lasts 1 turn longer"},
	"grove": {"need": 2, "effect": "healing +25%"},
}

const TRAITS := {
	"quickblood": "+1 Speed",
	"stonebelly": "+25% poise",
	"longstride": "+1 move",
	"far_voice": "tail skills reach 2 farther",
	"green_thumb": "works 2 extra plots",
	"tireless": "eats every other day",
}

# Player-facing names. Ids stay in saves and rules; nothing the
# player reads should carry an underscore (audit 21).
const MEAL_NAMES := {
	"ember_pepper_skewer": "Ember Pepper Skewer",
	"turnip_stew": "Turnip Stew",
	"bread": "Bread",
	"roast_meat": "Roast Meat",
	"omelet": "Omelet",
	"elixir": "Elixir",
}

const TRAIT_NAMES := {
	"quickblood": "Quickblood",
	"stonebelly": "Stonebelly",
	"longstride": "Longstride",
	"far_voice": "Far Voice",
	"green_thumb": "Green Thumb",
	"tireless": "Tireless",
}

const IMMUNITY_NAMES := {
	"burn": "Burn", "root": "Root", "push_pull": "Push and Pull",
	"bleed": "Bleed", "shock": "Shock", "poison": "Poison",
}

const JOB_NAMES := {
	"cook": "Cook", "farm": "Farm", "haul_mine": "Haul and Mine",
	"guard_hunt": "Guard and Hunt", "mill": "Mill",
	"water_brew": "Water and Brew",
}

const ITEM_NAMES := {
	"heirloom_core": "Heirloom Core",
	"pristine_catalyst": "Pristine Catalyst",
	"wheat": "Wheat", "wheat_seed": "Wheat Seed",
	"turnip": "Turnip", "turnip_seed": "Turnip Seed",
	"ember_pepper": "Ember Pepper",
	"ember_pepper_seed": "Ember Pepper Seed",
	"flour": "Flour", "egg": "Egg", "raw_meat": "Raw Meat",
	"stone": "Stone", "net": "Net",
}

# Tier-1 base stats. Speed never scales with tier.
const BASE_STATS := {
	"hp": 67, "power": 24, "guard": 10, "speed": 10, "poise": 42,
}


static func is_bloodline(id: String) -> bool:
	return WHEEL.has(id)


## 1 strong, -1 weak, 0 even. Attacker part type vs defender dominant.
static func matchup(attack_type: String, defender_dominant: String) -> int:
	var a := WHEEL.find(attack_type)
	var d := WHEEL.find(defender_dominant)
	if a < 0 or d < 0:
		return 0
	var diff := (d - a + 6) % 6
	if diff == 1 or diff == 2:
		return 1
	if diff == 4 or diff == 5:
		return -1
	return 0


static func damage_mult(attack_type: String, defender_dominant: String) -> float:
	match matchup(attack_type, defender_dominant):
		1:
			return 1.25
		-1:
			return 0.75
		_:
			return 1.0


## Capture math (Micheal, 2026-12-26: zero net
## opportunity, died first). Sim over every starter
## and You against every wild species base: strong
## 1.5, weak 0.7 with base poise 24 lands the stun
## in 1 to 4 hits, always before the kill hits.
## The old 1.75/0.5 spread needed 6 weak hits and
## tied the kill at kiln into gale.
static func poise_mult(attack_type: String, defender_dominant: String) -> float:
	match matchup(attack_type, defender_dominant):
		1:
			return 1.5
		-1:
			return 0.7
		_:
			return 1.0


static func signature_for(dominant: String, second: String) -> Dictionary:
	if dominant == "" or second == "":
		return {}
	var pair := [dominant, second]
	pair.sort()
	return SIGNATURES.get(pair[0] + "+" + pair[1], {})


static func immunity_for(second: String) -> String:
	return String(IMMUNITY.get(second, ""))


static func part(id: String) -> Dictionary:
	return PARTS.get(id, {})


static func head_reach(part_id: String) -> int:
	return int(PARTS.get(part_id, {}).get("reach", 1))


static func tail_reach(part_id: String, trait_id: String = "") -> int:
	var reach := int(PARTS.get(part_id, {}).get("reach", 3))
	if trait_id == "far_voice":
		reach += 2
	return reach


## The words for an id, wherever the player reads it. Known ids
## come from the tables; anything else is title-cased so a new
## id degrades to plain words, never raw snake_case.
static func display_name(id: String) -> String:
	if id == "":
		return ""
	for table in [NAMES, MEAL_NAMES, TRAIT_NAMES, IMMUNITY_NAMES,
			JOB_NAMES, ITEM_NAMES]:
		if table.has(id):
			return String(table[id])
	if PARTS.has(id):
		return String(PARTS[id].get("name", id))
	var words: Array = []
	for word in id.split("_"):
		words.append(word.capitalize())
	return " ".join(words)


## "Quickblood (+1 Speed)", or "no trait" when there is none.
static func trait_line(trait_id: String) -> String:
	if trait_id == "" or not TRAITS.has(trait_id):
		return "no trait"
	return "%s (%s)" % [display_name(trait_id), TRAITS[trait_id]]
