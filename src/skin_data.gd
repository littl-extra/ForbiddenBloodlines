extends RefCounted
## Species skin table: coat pattern, coat color shift and the
## signature feature each of the 18 species wears, per
## docs/ART.md. Keyed by species name so creatures.gd (main
## front data) is never edited for art. creature_body.gd owns
## the geometry builders named by "feature" and "ear"; this
## file is data only.
##
## coat: pattern kind worn over the dominant body material
## (freckle, dapple, stripe, gradient, plain).
## coat_color: the coat and feature tint.
## coat_blend: how far the torso tint shifts toward coat_color
## (Ash Fox and Cloud Bat wear their coat as the body color;
## everyone else takes a light shift so bloodline still reads).
## feature: signature feature builder id in creature_body.gd.
## ear: ear shape id, worn where the feature is not the ears.

const SKINS := {
	"Ember Pup": {
		"bloodline": "kiln", "coat": "freckle",
		"coat_color": Color(1.0, 0.62, 0.18), "coat_blend": 0.12,
		"feature": "flame_ears", "ear": "flame",
	},
	"Cinder Boar": {
		"bloodline": "kiln", "coat": "plain",
		"coat_color": Color(0.42, 0.40, 0.42), "coat_blend": 0.18,
		"feature": "ash_bristles_tusks", "ear": "small",
	},
	"Ash Fox": {
		"bloodline": "kiln", "coat": "plain",
		"coat_color": Color(0.88, 0.86, 0.84), "coat_blend": 0.68,
		"feature": "ember_socks", "ear": "tall",
	},
	"Thorn Hare": {
		"bloodline": "briar", "coat": "dapple",
		"coat_color": Color(0.62, 0.88, 0.35), "coat_blend": 0.12,
		"feature": "thorn_ears", "ear": "thorn",
	},
	"Moss Stag": {
		"bloodline": "briar", "coat": "plain",
		"coat_color": Color(0.30, 0.62, 0.28), "coat_blend": 0.15,
		"feature": "moss_blanket_antlers", "ear": "small",
	},
	"Bramble Badger": {
		"bloodline": "briar", "coat": "stripe",
		"coat_color": Color(0.20, 0.34, 0.18), "coat_blend": 0.15,
		"feature": "spine_stripe", "ear": "small",
	},
	"Crag Turtle": {
		"bloodline": "shell", "coat": "plain",
		"coat_color": Color(0.48, 0.44, 0.40), "coat_blend": 0.10,
		"feature": "peak_dome", "ear": "none",
	},
	"Bastion Crab": {
		"bloodline": "shell", "coat": "plain",
		"coat_color": Color(0.62, 0.56, 0.46), "coat_blend": 0.10,
		"feature": "crenellated_wall_claws", "ear": "none",
	},
	"Pebble Goat": {
		"bloodline": "shell", "coat": "plain",
		"coat_color": Color(0.72, 0.68, 0.60), "coat_blend": 0.15,
		"feature": "pebble_cluster", "ear": "small",
	},
	"Dusk Cat": {
		"bloodline": "fang", "coat": "gradient",
		"coat_color": Color(0.78, 0.62, 0.88), "coat_blend": 0.15,
		"feature": "crescent_ears", "ear": "crescent",
	},
	"Grave Wolf": {
		"bloodline": "fang", "coat": "plain",
		"coat_color": Color(0.55, 0.54, 0.58), "coat_blend": 0.20,
		"feature": "grey_mane_scar", "ear": "pointed",
	},
	"Night Ferret": {
		"bloodline": "fang", "coat": "plain",
		"coat_color": Color(0.16, 0.12, 0.22), "coat_blend": 0.18,
		"feature": "mask_band", "ear": "small",
	},
	"Squall Jay": {
		"bloodline": "gale", "coat": "plain",
		"coat_color": Color(0.96, 0.97, 0.98), "coat_blend": 0.12,
		"feature": "white_belly_cheek", "ear": "crest",
	},
	"Storm Kite": {
		"bloodline": "gale", "coat": "stripe",
		"coat_color": Color(1.0, 0.88, 0.25), "coat_blend": 0.08,
		"feature": "lightning_streaks", "ear": "none",
	},
	"Cloud Bat": {
		"bloodline": "gale", "coat": "plain",
		"coat_color": Color(0.80, 0.87, 1.0), "coat_blend": 0.5,
		"feature": "cloud_fluff_big_ears", "ear": "big",
	},
	"Bog Toad": {
		"bloodline": "mire", "coat": "plain",
		"coat_color": Color(0.35, 0.72, 0.38), "coat_blend": 0.12,
		"feature": "lily_pad_warts", "ear": "none",
	},
	"Silt Eel": {
		"bloodline": "mire", "coat": "gradient",
		"coat_color": Color(0.62, 0.85, 0.35), "coat_blend": 0.20,
		"feature": "gradient_fin_frill", "ear": "none",
	},
	"Fen Snail": {
		"bloodline": "mire", "coat": "plain",
		"coat_color": Color(0.55, 0.48, 0.30), "coat_blend": 0.15,
		"feature": "spiral_shell_eyestalks", "ear": "eyestalk",
	},
}


static func skin_for(species_name: String) -> Dictionary:
	return SKINS.get(species_name, {})
