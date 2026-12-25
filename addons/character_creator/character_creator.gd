class_name CharacterCreator
extends Node3D
## Custom character creation players can actually use: stylized,
## shaped, smooth-shaded procedural bodies, not blobby boxes.
## Every part is a lathe/profile ArrayMesh with analytic smooth
## normals and elliptical cross-sections, surfaced with PBR
## materials (roughness/metallic/clearcoat/rim/emissive) and
## procedural pattern textures. Data in, character out:
## deterministic from data + seed, shareable as a text code.
##
## Quality tiers low/medium/high/ultra/max scale mesh segments,
## hair cards, shadow size, pattern resolution, material features
## and LOD distance. Max is deliberately GPU-heavy preview candy;
## estimate() reports node/triangle/material counts per tier so a
## game picks its budget with numbers, not vibes.
##
## Feet at y=0, front is -z (same facing law as skins/skin.gd).
## Joints ArmL/ArmR/LegL/LegR/Head under a Rig node carry "rest"
## meta positions, so anim/limb_anim.gd can pose the result.
## One line in: CharacterCreator.install(parent, config).
## Delete the line and the creator is gone; build() alone is the
## library seam for games that only want the character.

signal changed(data: Dictionary)
signal confirmed(data: Dictionary, code: String)

const UiKitScript := preload("res://addons/ui_kit/ui_kit.gd")

const VERSION := 1
const CODE_PREFIX := "CC1."
const QUALITIES := ["low", "medium", "high", "ultra", "max"]
const TIER := {
	"low": {"radial": 10, "rings": 6, "hair_cards": 0,
		"shadow": 512, "texture": 64, "lod": 18.0,
		"clearcoat": false, "rim": false, "detail": 0,
		"pattern": false, "cape_cols": 6, "cape_rows": 5},
	"medium": {"radial": 16, "rings": 10, "hair_cards": 12,
		"shadow": 1024, "texture": 128, "lod": 30.0,
		"clearcoat": false, "rim": true, "detail": 1,
		"pattern": true, "cape_cols": 10, "cape_rows": 8},
	"high": {"radial": 24, "rings": 14, "hair_cards": 32,
		"shadow": 2048, "texture": 256, "lod": 45.0,
		"clearcoat": true, "rim": true, "detail": 2,
		"pattern": true, "cape_cols": 14, "cape_rows": 11},
	"ultra": {"radial": 36, "rings": 20, "hair_cards": 72,
		"shadow": 4096, "texture": 512, "lod": 70.0,
		"clearcoat": true, "rim": true, "detail": 3,
		"pattern": true, "cape_cols": 20, "cape_rows": 15},
	"max": {"radial": 56, "rings": 30, "hair_cards": 160,
		"shadow": 8192, "texture": 1024, "lod": 120.0,
		"clearcoat": true, "rim": true, "detail": 4,
		"pattern": true, "cape_cols": 28, "cape_rows": 20},
}
const HAIR_STYLES := ["bald", "crop", "swept", "mohawk", "spiky",
	"curly", "bob", "long", "bun", "ponytail", "braid", "undercut"]
const FACIAL_STYLES := ["none", "stubble", "mustache", "goatee",
	"beard", "full_beard"]
const TOPS := ["tunic", "armor", "robe", "jacket", "vest", "dress"]
const BOTTOMS := ["pants", "shorts", "skirt", "leggings", "armored"]
const SHOES := ["boots", "shoes", "sandals", "armored_boots", "bare"]
const HATS := ["none", "cap", "hood", "wizard", "circlet", "helm",
	"bandana", "crown"]
const PATTERNS := ["none", "stripes", "dots", "diamonds", "plaid",
	"stars", "scales", "chevrons"]
const POSES := ["idle", "tpose", "wave", "hero", "run"]
## Skin tones, deep to fair plus fantasy. Hex, JSON-safe.
const SKIN_TONES := ["3b2417", "5a3822", "7a4b2a", "9c6642",
	"b9835a", "d19a6b", "e3b184", "f0c8a0", "f7dcc0",
	"8fae7a", "7a9cc6", "b08fd0"]
const HAIR_COLORS := ["17120e", "2e1d12", "4a2c17", "6e4423",
	"96683a", "c49a5c", "e3c98f", "9c3d1e", "b8b8bc",
	"eceae4", "3d5a99", "7a3d99", "2e7a5c", "c94f7c"]
const EYE_COLORS := ["3a2415", "5c3a1e", "2e5c3a", "2e4a7a",
	"5c7a99", "7a7a7a", "8a6d1e", "7a2e5c"]
const PRESETS := ["knight", "mage", "ranger", "rogue", "cleric",
	"barbarian", "noble", "scavenger", "atlas", "artemis",
	"zephyr", "vulcan", "merlin", "vesta", "lilith", "wukong",
	"hyperion"]
## Signature props: one recognizable silhouette piece per preset,
## built from the same lathe/ellipsoid/torus vocabulary.
const SIGNATURES := ["none", "armillary_shield", "bow",
	"wind_ribbons", "goggles_bomb", "crescent_staff", "flame",
	"wings", "monkey", "halo_ring"]
const PROP_RANGES := {
	"height": [0.82, 1.18], "build": [0.7, 1.45],
	"shoulder": [0.75, 1.4], "hip": [0.75, 1.4],
	"limb": [0.8, 1.25], "head": [0.8, 1.3], "jaw": [0.7, 1.35],
}

var data: Dictionary = {}
var quality := "high"
var mode := "player"
var turntable := true
var animate_preview := true
var _preview: Node3D = null
var _studio: Node3D = null
var _panel: Control = null
var _time := 0.0
var _pose := "idle"


static func default_data() -> Dictionary:
	return {
		"version": VERSION, "name": "Hero", "seed": 1,
		"body": {"height": 1.0, "build": 1.0, "shoulder": 1.0,
			"hip": 1.0, "limb": 1.0, "head": 1.0, "jaw": 1.0},
		"skin": {"tone": "d19a6b", "roughness": 0.55},
		"face": {"eye_color": "3a2415", "eye_size": 1.0,
			"brow": 1.0, "nose": 1.0, "mouth": 1.0, "ears": 1.0},
		"hair": {"style": "swept", "color": "4a2c17",
			"facial": "none", "facial_color": "4a2c17"},
		"outfit": {"top": "tunic", "bottom": "pants",
			"shoes": "boots", "gloves": false, "hat": "none",
			"cape": false, "backpack": false, "pattern": "none",
			"primary": "3d5a99", "secondary": "5a4632",
			"trim": "c9a44a", "emissive": "000000"},
		"accessory": {"earrings": false, "necklace": false,
			"glasses": false, "scarf": false,
			"signature": "none"},
	}


static func quality_settings(tier: String) -> Dictionary:
	return (TIER.get(tier, TIER["high"]) as Dictionary).duplicate()


static func _is_hex(v: Variant) -> bool:
	var s := str(v).trim_prefix("#")
	if s.length() != 6:
		return false
	for c in s:
		if c.to_lower() not in "0123456789abcdef":
			return false
	return true


static func _hex(v: Variant, fallback: String) -> String:
	if v is Color:
		return (v as Color).to_html(false)
	var s := str(v).trim_prefix("#").to_lower()
	return s if _is_hex(s) else fallback


static func color_of(v: Variant, fallback := "ffffff") -> Color:
	return Color.html(_hex(v, fallback))


## Strict validation: unknown styles, out-of-range proportions,
## bad colours and wrong types are errors, never silently fixed.
## normalize() is the forgiving path the builder uses.
static func validate(raw: Variant) -> Dictionary:
	var errors: Array = []
	if not (raw is Dictionary):
		return {"ok": false, "errors": ["data is not a Dictionary"]}
	var d: Dictionary = raw
	if int(d.get("version", -1)) != VERSION:
		errors.append("version must be %d" % VERSION)
	var body: Dictionary = d.get("body", {})
	if not (body is Dictionary):
		errors.append("body is not a Dictionary")
		body = {}
	for key in PROP_RANGES:
		if body.has(key):
			var v: Variant = body[key]
			if not (v is float or v is int):
				errors.append("body.%s is not a number" % key)
			elif float(v) < PROP_RANGES[key][0] \
					or float(v) > PROP_RANGES[key][1]:
				errors.append("body.%s out of range" % key)
	var checks := {
		"hair.style": [d.get("hair", {}), "style", HAIR_STYLES],
		"hair.facial": [d.get("hair", {}), "facial", FACIAL_STYLES],
		"outfit.top": [d.get("outfit", {}), "top", TOPS],
		"outfit.bottom": [d.get("outfit", {}), "bottom", BOTTOMS],
		"outfit.shoes": [d.get("outfit", {}), "shoes", SHOES],
		"outfit.hat": [d.get("outfit", {}), "hat", HATS],
		"outfit.pattern": [d.get("outfit", {}), "pattern", PATTERNS],
		"accessory.signature": [d.get("accessory", {}),
			"signature", SIGNATURES],
	}
	for path in checks:
		var sec: Variant = checks[path][0]
		if sec is Dictionary and sec.has(checks[path][1]):
			if str(sec[checks[path][1]]) not in checks[path][2]:
				errors.append("%s unknown: %s" % [path,
					str(sec[checks[path][1]])])
	for path in [["skin", "tone"], ["face", "eye_color"],
			["hair", "color"], ["hair", "facial_color"],
			["outfit", "primary"], ["outfit", "secondary"],
			["outfit", "trim"], ["outfit", "emissive"]]:
		var sec2: Variant = d.get(path[0], {})
		if sec2 is Dictionary and sec2.has(path[1]) \
				and not _is_hex(sec2[path[1]]) \
				and not (sec2[path[1]] is Color):
			errors.append("%s.%s is not a hex colour"
				% [path[0], path[1]])
	return {"ok": errors.is_empty(), "errors": errors}


## Deep-merge over defaults, clamp proportions, coerce colours.
## Always returns a complete, buildable data Dictionary.
static func normalize(raw: Variant) -> Dictionary:
	var out := default_data()
	if not (raw is Dictionary):
		return out
	var d: Dictionary = raw
	out["name"] = str(d.get("name", out["name"])).substr(0, 32)
	out["seed"] = int(d.get("seed", 1))
	for sec in ["body", "skin", "face", "hair", "outfit",
			"accessory"]:
		if d.get(sec) is Dictionary:
			for key in d[sec]:
				if out[sec].has(key):
					out[sec][key] = d[sec][key]
	for key in PROP_RANGES:
		out["body"][key] = clampf(float(out["body"][key]),
			PROP_RANGES[key][0], PROP_RANGES[key][1])
	for key in ["eye_size", "brow", "nose", "mouth", "ears"]:
		out["face"][key] = clampf(float(out["face"][key]), 0.5, 1.8)
	out["skin"]["roughness"] = clampf(
		float(out["skin"]["roughness"]), 0.15, 0.95)
	out["skin"]["tone"] = _hex(out["skin"]["tone"], "d19a6b")
	out["face"]["eye_color"] = _hex(out["face"]["eye_color"],
		"3a2415")
	out["hair"]["color"] = _hex(out["hair"]["color"], "4a2c17")
	out["hair"]["facial_color"] = _hex(
		out["hair"]["facial_color"], out["hair"]["color"])
	for key in ["primary", "secondary", "trim", "emissive"]:
		out["outfit"][key] = _hex(out["outfit"][key], "888888")
	if str(out["hair"]["style"]) not in HAIR_STYLES:
		out["hair"]["style"] = "swept"
	if str(out["hair"]["facial"]) not in FACIAL_STYLES:
		out["hair"]["facial"] = "none"
	if str(out["accessory"]["signature"]) not in SIGNATURES:
		out["accessory"]["signature"] = "none"
	for key in ["top", "bottom", "shoes", "hat", "pattern"]:
		var allowed: Array = {"top": TOPS, "bottom": BOTTOMS,
			"shoes": SHOES, "hat": HATS,
			"pattern": PATTERNS}[key]
		if str(out["outfit"][key]) not in allowed:
			out["outfit"][key] = allowed[0]
	return out


static func encode_code(raw: Dictionary) -> String:
	var json := JSON.stringify(normalize(raw))
	var body := Marshalls.utf8_to_base64(json)
	return CODE_PREFIX + body + "." + str(json.hash() % 100000)


static func decode_code(code: String) -> Dictionary:
	var s := code.strip_edges()
	if not s.begins_with(CODE_PREFIX):
		return {"ok": false, "errors": ["missing %s prefix"
			% CODE_PREFIX]}
	var rest := s.substr(CODE_PREFIX.length())
	var dot := rest.rfind(".")
	if dot < 0:
		return {"ok": false, "errors": ["missing checksum"]}
	var json := Marshalls.base64_to_utf8(rest.substr(0, dot))
	if json == "" or str(json.hash() % 100000) != rest.substr(dot + 1):
		return {"ok": false, "errors": ["checksum mismatch"]}
	var parsed: Variant = JSON.parse_string(json)
	var v := validate(parsed)
	if not v["ok"]:
		return v
	return {"ok": true, "errors": [], "data": normalize(parsed)}


static func save_data(raw: Dictionary, path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(normalize(raw), "\t"))
	return true


static func load_data(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "errors": ["no file: " + path]}
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(path))
	var v := validate(parsed)
	if not v["ok"]:
		return v
	return {"ok": true, "errors": [], "data": normalize(parsed)}


## Colour harmonies in HSV space: primary/secondary/trim/accent.
static func harmony(base_hex: String, scheme: String) -> Dictionary:
	var base := color_of(base_hex, "3d5a99")
	var h := base.h
	var offsets := {"analogous": [0.0, 0.08, -0.08, 0.16],
		"complementary": [0.0, 0.5, 0.08, 0.58],
		"triadic": [0.0, 0.333, 0.666, 0.5],
		"split": [0.0, 0.42, 0.58, 0.08],
		"mono": [0.0, 0.0, 0.0, 0.0]}.get(scheme,
		[0.0, 0.08, -0.08, 0.16])
	var sats := [1.0, 0.75, 0.9, 1.0]
	var vals := [1.0, 0.8, 1.15, 1.3]
	var out := {}
	var names := ["primary", "secondary", "trim", "accent"]
	for i in 4:
		var c := Color.from_hsv(fposmod(h + offsets[i], 1.0),
			clampf(base.s * sats[i], 0.05, 1.0),
			clampf(base.v * vals[i], 0.05, 1.0))
		out[names[i]] = c.to_html(false)
	return out


static func preset_data(name: String) -> Dictionary:
	var d := default_data()
	match name:
		"knight":
			d["body"].merge({"build": 1.12, "shoulder": 1.16}, true)
			d["skin"]["tone"] = "b9835a"
			d["hair"].merge({"style": "crop", "facial": "beard"}, true)
			d["outfit"].merge({"top": "armor", "bottom": "armored",
				"shoes": "armored_boots", "gloves": true,
				"hat": "helm", "cape": true, "pattern": "chevrons",
				"primary": "5d6d82", "secondary": "2f3d5c",
				"trim": "c9a44a"}, true)
		"mage":
			d["body"].merge({"build": 0.88, "height": 1.05}, true)
			d["skin"]["tone"] = "e3b184"
			d["hair"].merge({"style": "long", "color": "b8b8bc",
				"facial": "full_beard",
				"facial_color": "b8b8bc"}, true)
			d["outfit"].merge({"top": "robe", "bottom": "pants",
				"shoes": "shoes", "hat": "wizard", "cape": true,
				"pattern": "stars", "primary": "4a2e7a",
				"secondary": "2e1e4a", "trim": "e3c98f",
				"emissive": "6a3df0"}, true)
			d["accessory"]["necklace"] = true
		"ranger":
			d["body"].merge({"build": 0.95, "limb": 1.08}, true)
			d["hair"].merge({"style": "ponytail",
				"color": "6e4423"}, true)
			d["outfit"].merge({"top": "jacket", "bottom": "pants",
				"shoes": "boots", "hat": "hood", "backpack": true,
				"pattern": "none", "primary": "3d5c3a",
				"secondary": "5a4632", "trim": "96683a"}, true)
		"rogue":
			d["body"].merge({"build": 0.85, "height": 0.96}, true)
			d["hair"].merge({"style": "undercut",
				"color": "17120e"}, true)
			d["outfit"].merge({"top": "vest", "bottom": "leggings",
				"shoes": "shoes", "gloves": true, "hat": "bandana",
				"primary": "2e2e36", "secondary": "4a2e3a",
				"trim": "8a2e3a"}, true)
			d["accessory"]["earrings"] = true
		"cleric":
			d["skin"]["tone"] = "e8b98f"
			d["hair"].merge({"style": "bob", "color": "c49a5c"}, true)
			d["outfit"].merge({"top": "dress", "bottom": "skirt",
				"shoes": "sandals", "hat": "circlet",
				"pattern": "diamonds", "primary": "b39b6b",
				"secondary": "8a6d2e", "trim": "e3c98f",
				"emissive": "f0d98a"}, true)
			d["accessory"]["necklace"] = true
		"barbarian":
			d["skin"]["tone"] = "9c6642"
			d["body"].merge({"build": 1.3, "shoulder": 1.24,
				"height": 1.1, "jaw": 1.25}, true)
			d["hair"].merge({"style": "mohawk", "color": "9c3d1e",
				"facial": "full_beard",
				"facial_color": "9c3d1e"}, true)
			d["outfit"].merge({"top": "vest", "bottom": "shorts",
				"shoes": "boots", "gloves": true,
				"primary": "8a5a33", "secondary": "5a4632",
				"trim": "8a919c"}, true)
		"noble":
			d["body"].merge({"build": 0.92, "height": 1.04}, true)
			d["hair"].merge({"style": "swept", "color": "17120e",
				"facial": "goatee"}, true)
			d["outfit"].merge({"top": "jacket", "bottom": "pants",
				"shoes": "shoes", "hat": "crown", "cape": true,
				"pattern": "plaid", "primary": "6b1e2e",
				"secondary": "2e2e4a", "trim": "e3c98f"}, true)
			d["accessory"].merge({"earrings": true,
				"necklace": true}, true)
		"scavenger":
			d["body"].merge({"build": 0.98, "limb": 1.05}, true)
			d["hair"].merge({"style": "curly",
				"color": "2e1d12"}, true)
			d["outfit"].merge({"top": "tunic", "bottom": "pants",
				"shoes": "boots", "gloves": true, "hat": "cap",
				"backpack": true, "pattern": "stripes",
				"primary": "6e5636", "secondary": "46543a",
				"trim": "c94f2e"}, true)
			d["accessory"]["scarf"] = true

		"atlas":
			# Bronze titan, navy cloak, armillary crown, great shield.
			d["body"].merge({"build": 1.32, "shoulder": 1.3,
				"height": 1.12, "jaw": 1.2}, true)
			d["skin"]["tone"] = "b9835a"
			d["face"]["brow"] = 1.35
			d["hair"].merge({"style": "long", "color": "3a332c",
				"facial": "full_beard",
				"facial_color": "3a332c"}, true)
			d["outfit"].merge({"top": "armor",
				"bottom": "armored", "shoes": "armored_boots",
				"gloves": true, "cape": true,
				"primary": "8a6a34",
				"secondary": "1c2a4a", "trim": "d8b25c"}, true)
			d["accessory"]["signature"] = "armillary_shield"
		"artemis":
			# Auburn huntress, green-silver armor, moon circlet, bow.
			d["body"].merge({"build": 0.9, "hip": 1.05,
				"limb": 1.1, "jaw": 0.85}, true)
			d["skin"]["tone"] = "f0c8a0"
			d["face"]["eye_color"] = "2e5c3a"
			d["hair"].merge({"style": "long",
				"color": "8a4a26"}, true)
			d["outfit"].merge({"top": "armor",
				"bottom": "leggings", "shoes": "boots",
				"gloves": true, "hat": "circlet", "cape": true,
				"primary": "4a6a52", "secondary": "2e4a34",
				"trim": "c0c8c0"}, true)
			d["accessory"].merge({"earrings": true,
				"necklace": true, "signature": "bow"}, true)
		"zephyr":
			# White spiky hair, cyan wind ribbons, twin daggers.
			d["body"].merge({"build": 0.82, "limb": 1.12,
				"jaw": 0.85}, true)
			d["skin"]["tone"] = "f0c8a0"
			d["face"]["eye_color"] = "2e7a99"
			d["hair"].merge({"style": "spiky",
				"color": "eceae4"}, true)
			d["outfit"].merge({"top": "vest",
				"bottom": "pants", "shoes": "shoes",
				"gloves": true, "primary": "e8e4da",
				"secondary": "24304a", "trim": "22b8d8",
				"emissive": "1899bb"}, true)
			d["accessory"].merge({"scarf": true,
				"signature": "wind_ribbons"}, true)
		"vulcan":
			# Forge smith: wild red beard, goggles, straps, bomb.
			d["body"].merge({"build": 1.38, "shoulder": 1.32,
				"height": 1.02, "jaw": 1.3}, true)
			d["skin"]["tone"] = "9c6642"
			d["face"]["brow"] = 1.4
			d["hair"].merge({"style": "curly",
				"color": "6e3a1e", "facial": "full_beard",
				"facial_color": "8a4a22"}, true)
			d["outfit"].merge({"top": "vest",
				"bottom": "pants", "shoes": "boots",
				"gloves": true, "primary": "5a3a26",
				"secondary": "3a2a1e", "trim": "e07830",
				"emissive": "cc5518"}, true)
			d["accessory"].merge({"necklace": true,
				"signature": "goggles_bomb"}, true)
		"merlin":
			# Star robe, tall wizard hat, white beard, crescent staff.
			d["body"].merge({"build": 0.88, "height": 1.06,
				"jaw": 0.9}, true)
			d["skin"]["tone"] = "e3b184"
			d["face"]["eye_color"] = "2e4a7a"
			d["face"]["brow"] = 1.3
			d["hair"].merge({"style": "long", "color": "eceae4",
				"facial": "full_beard",
				"facial_color": "eceae4"}, true)
			d["outfit"].merge({"top": "robe", "bottom": "pants",
				"shoes": "shoes", "hat": "wizard", "cape": true,
				"pattern": "stars", "primary": "3a2566",
				"secondary": "241840", "trim": "e3c98f",
				"emissive": "7a4df0"}, true)
			d["accessory"].merge({"necklace": true,
				"signature": "crescent_staff"}, true)
		"vesta":
			# Hearth keeper: cream-gold dress, leaf crown, flame.
			d["body"].merge({"build": 0.9, "hip": 1.08,
				"jaw": 0.82}, true)
			d["skin"]["tone"] = "f7dcc0"
			d["face"]["eye_color"] = "5c3a1e"
			d["hair"].merge({"style": "long",
				"color": "5a3420"}, true)
			d["outfit"].merge({"top": "dress", "bottom": "skirt",
				"shoes": "sandals", "hat": "circlet",
				"primary": "f0e2c8", "secondary": "c87838",
				"trim": "e8b85c", "emissive": "f08a28"}, true)
			d["accessory"].merge({"earrings": true,
				"necklace": true, "signature": "flame"}, true)
		"lilith":
			# Pale, black hair, red-black corset dress, bat wings.
			d["body"].merge({"build": 0.88, "hip": 1.12,
				"jaw": 0.8}, true)
			d["skin"]["tone"] = "f7dcc0"
			d["face"]["eye_color"] = "8a1e2e"
			d["face"]["mouth"] = 1.15
			d["hair"].merge({"style": "long",
				"color": "17120e"}, true)
			d["outfit"].merge({"top": "dress", "bottom": "skirt",
				"shoes": "shoes", "pattern": "diamonds",
				"primary": "6b1220", "secondary": "1a0e14",
				"trim": "c03048", "emissive": "a01830"}, true)
			d["accessory"].merge({"earrings": true,
				"necklace": true, "signature": "wings"}, true)
		"wukong":
			# Monkey king: golden fur, circlet, tiger vest, tail, staff.
			d["body"].merge({"build": 1.05, "limb": 1.1,
				"height": 0.96, "jaw": 1.15}, true)
			d["skin"]["tone"] = "c98a4a"
			d["face"]["eye_color"] = "8a6d1e"
			d["face"]["ears"] = 1.5
			d["face"]["brow"] = 1.3
			d["hair"].merge({"style": "spiky",
				"color": "b87a34", "facial": "beard",
				"facial_color": "a86a2e"}, true)
			d["outfit"].merge({"top": "vest",
				"bottom": "pants", "shoes": "boots",
				"gloves": true, "hat": "circlet",
				"pattern": "stripes", "primary": "c87828",
				"secondary": "3a2e28", "trim": "e8b85c",
				"emissive": "a01818"}, true)
			d["accessory"]["signature"] = "monkey"
		"hyperion":
			# Sun titan: long blond hair, gold armor, halo, ring.
			d["body"].merge({"build": 1.18, "shoulder": 1.22,
				"height": 1.1, "jaw": 1.1}, true)
			d["skin"]["tone"] = "e3b184"
			d["face"]["eye_color"] = "2e4a7a"
			d["hair"].merge({"style": "long", "color": "e3c98f",
				"facial": "stubble",
				"facial_color": "c49a5c"}, true)
			d["outfit"].merge({"top": "armor",
				"bottom": "armored", "shoes": "armored_boots",
				"gloves": true, "hat": "circlet", "cape": true,
				"pattern": "chevrons", "primary": "c9a44a",
				"secondary": "24304a", "trim": "f0d98a",
				"emissive": "f0b830"}, true)
			d["accessory"].merge({"necklace": true,
				"signature": "halo_ring"}, true)
	d["name"] = name.capitalize()
	return normalize(d)


static func random_data(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var d := default_data()
	d["seed"] = seed_value
	for key in PROP_RANGES:
		var r: Array = PROP_RANGES[key]
		d["body"][key] = rng.randf_range(
			lerpf(r[0], 1.0, 0.45), lerpf(r[1], 1.0, 0.45))
	# Fantasy skin is a treat, not a quarter of the population.
	d["skin"]["tone"] = SKIN_TONES[rng.randi() % 9] \
		if rng.randf() < 0.82 else \
		SKIN_TONES[9 + rng.randi() % 3]
	d["face"]["eye_color"] = EYE_COLORS[rng.randi() % EYE_COLORS.size()]
	for key in ["eye_size", "brow", "nose", "mouth", "ears"]:
		d["face"][key] = rng.randf_range(0.8, 1.25)
	d["hair"]["style"] = HAIR_STYLES[rng.randi() % HAIR_STYLES.size()]
	# Natural hair usually; fantasy hair is the accent, chosen
	# after the outfit palette below when it happens.
	d["hair"]["color"] = HAIR_COLORS[rng.randi() % 10]
	d["hair"]["facial"] = FACIAL_STYLES[rng.randi()
		% FACIAL_STYLES.size()]
	d["hair"]["facial_color"] = d["hair"]["color"]
	d["outfit"]["top"] = TOPS[rng.randi() % TOPS.size()]
	d["outfit"]["bottom"] = BOTTOMS[rng.randi() % BOTTOMS.size()]
	d["outfit"]["shoes"] = SHOES[rng.randi() % SHOES.size()]
	d["outfit"]["hat"] = "none" if rng.randf() < 0.4 else \
		HATS[1 + rng.randi() % (HATS.size() - 1)]
	d["outfit"]["pattern"] = "none" if rng.randf() < 0.62 else \
		PATTERNS[1 + rng.randi() % (PATTERNS.size() - 1)]
	d["outfit"]["gloves"] = rng.randf() < 0.4
	d["outfit"]["cape"] = rng.randf() < 0.3
	d["outfit"]["backpack"] = rng.randf() < 0.3
	var schemes := ["analogous", "complementary", "triadic",
		"split", "mono"]
	# Saturation capped so random reads dressed, not dipped:
	# round 2 grid was saturated onesies with clashing skin/hair.
	var base := Color.from_hsv(rng.randf(), rng.randf_range(0.28, 0.58),
		rng.randf_range(0.32, 0.72))
	var pal := harmony(base.to_html(false),
		schemes[rng.randi() % schemes.size()])
	d["outfit"]["primary"] = pal["primary"]
	# Secondary grounds toward leather/charcoal neutral so top
	# and bottom separate instead of one hue head to toe.
	var sec := color_of(pal["secondary"]).lerp(
		Color(0.32, 0.26, 0.2), 0.55)
	d["outfit"]["secondary"] = sec.to_html(false)
	# Trim is metal more often than a third saturated hue.
	d["outfit"]["trim"] = ["c9a44a", "b8bcc4", "8a6d3b"][rng.randi() % 3] \
		if rng.randf() < 0.6 else pal["trim"]
	d["outfit"]["emissive"] = pal["accent"] if rng.randf() < 0.1 \
		else "000000"
	if rng.randf() < 0.14:
		# Fantasy hair harmonized to the outfit hue family.
		var fh := Color.from_hsv(fposmod(base.h
			+ [0.0, 0.5][rng.randi() % 2], 1.0), 0.45, 0.62)
		d["hair"]["color"] = fh.to_html(false)
		d["hair"]["facial_color"] = d["hair"]["color"]
	for key in ["earrings", "necklace", "glasses", "scarf"]:
		d["accessory"][key] = rng.randf() < 0.25
	return normalize(d)


# ---- Geometry: lathe profiles, smooth analytic normals ----

## Revolve a profile of Vector3(rx, y, rz) rings around Y.
## Elliptical sections, smooth normals from the profile tangent,
## optional arc (hair caps, beards) and end caps.
static func lathe_mesh(profile: Array, radial: int,
		arc_start := 0.0, arc_end := TAU) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var full := absf(arc_end - arc_start) >= TAU - 0.001
	var cols := radial if full else radial + 1
	var n := profile.size()
	for i in n:
		var p: Vector3 = profile[i]
		var prev: Vector3 = profile[maxi(i - 1, 0)]
		var next: Vector3 = profile[mini(i + 1, n - 1)]
		var dr := (next.x + next.z) * 0.5 \
			- (prev.x + prev.z) * 0.5
		var dy := next.y - prev.y
		var nl := sqrt(dr * dr + dy * dy)
		if nl < 0.0001:
			dr = 0.0
			dy = 1.0
			nl = 1.0
		var dir_sign := 1.0 if profile[n - 1].y >= profile[0].y else -1.0
		var nr := dir_sign * dy / nl
		var ny := -dir_sign * dr / nl
		for j in cols:
			var a := arc_start + (arc_end - arc_start) \
				* float(j) / float(radial)
			var ca := cos(a)
			var sa := sin(a)
			verts.append(Vector3(ca * p.x, p.y, sa * p.z))
			var nrm := Vector3(ca * nr / maxf(p.x, 0.01), ny,
				sa * nr / maxf(p.z, 0.01))
			normals.append(nrm.normalized()
				if nrm.length() > 0.001 else Vector3.UP)
			uvs.append(Vector2(float(j) / float(radial),
				float(i) / float(maxi(n - 1, 1))))
	# Front faces wind clockwise in Godot. Bottom-to-top
	# profiles need reverse order vs top-to-bottom limbs.
	var flip: bool = profile[n - 1].y < profile[0].y
	for i in n - 1:
		for j in radial:
			var j2 := (j + 1) % cols if full else j + 1
			var a0 := i * cols + j
			var b0 := i * cols + j2
			var a1 := (i + 1) * cols + j
			var b1 := (i + 1) * cols + j2
			if flip:
				idx.append_array([a0, a1, b0, b0, a1, b1])
			else:
				idx.append_array([a0, b0, a1, b0, b1, a1])
	if full:
		_cap(verts, normals, uvs, idx, profile[0], cols, not flip)
		_cap(verts, normals, uvs, idx, profile[n - 1], cols,
			flip, (n - 1) * cols)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _cap(verts: PackedVector3Array,
		normals: PackedVector3Array, uvs: PackedVector2Array,
		idx: PackedInt32Array, p: Vector3, cols: int,
		bottom: bool, ring_start := 0) -> void:
	if p.x < 0.004 and p.z < 0.004:
		return
	var center := verts.size()
	verts.append(Vector3(0, p.y, 0))
	normals.append(Vector3.DOWN if bottom else Vector3.UP)
	uvs.append(Vector2(0.5, 0.5))
	for j in cols:
		var j2 := (j + 1) % cols
		if bottom:
			idx.append_array([center, ring_start + j,
				ring_start + j2])
		else:
			idx.append_array([center, ring_start + j2,
				ring_start + j])


## Smooth ellipsoid from a sphere profile, scaled per axis.
static func ellipsoid_mesh(radii: Vector3, radial: int,
		rings: int) -> ArrayMesh:
	var profile: Array = []
	for i in rings + 1:
		var t := float(i) / float(rings)
		var phi := PI * t
		var s := sin(phi)
		profile.append(Vector3(maxf(s * radii.x, 0.001),
			-cos(phi) * radii.y, maxf(s * radii.z, 0.001)))
	return lathe_mesh(profile, radial)


## Tapered limb segment hanging down -y from its joint, with a
## rounded joint ball at top and a soft end. r_top -> r_bottom.
static func limb_mesh(r_top: float, r_mid: float, r_bottom: float,
		length: float, radial: int, squash := 0.92) -> ArrayMesh:
	var profile := [
		Vector3(0.001, 0.02, 0.001),
		Vector3(r_top * 0.72, 0.0, r_top * 0.72 * squash),
		Vector3(r_top, -length * 0.12, r_top * squash),
		Vector3(r_mid, -length * 0.5, r_mid * squash),
		Vector3(r_bottom, -length * 0.88, r_bottom * squash),
		Vector3(r_bottom * 0.78, -length * 0.98,
			r_bottom * 0.78 * squash),
		Vector3(0.001, -length, 0.001),
	]
	return lathe_mesh(profile, radial)


static func torus_mesh(radius: float, tube: float, radial: int,
		tube_segs: int, arc := TAU) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var full := arc >= TAU - 0.001
	var cols := radial if full else radial + 1
	for i in cols:
		var a := arc * float(i) / float(radial)
		var center := Vector3(cos(a) * radius, 0, sin(a) * radius)
		for j in tube_segs:
			var b := TAU * float(j) / float(tube_segs)
			var dir := Vector3(cos(a) * cos(b), sin(b),
				sin(a) * cos(b))
			verts.append(center + dir * tube)
			normals.append(dir)
			uvs.append(Vector2(float(i) / float(radial),
				float(j) / float(tube_segs)))
	for i in radial:
		var i2 := (i + 1) % cols if full else i + 1
		for j in tube_segs:
			var j2 := (j + 1) % tube_segs
			var a0 := i * tube_segs + j
			var b0 := i2 * tube_segs + j
			var a1 := i * tube_segs + j2
			var b1 := i2 * tube_segs + j2
			idx.append_array([a0, a1, b0, b0, a1, b1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Curved cape sheet: grid hanging from shoulders, flaring and
## waving deterministically from the character seed.
static func cape_mesh(width: float, length: float, cols: int,
		rows: int, seed_value: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var phase := rng.randf() * TAU
	for r in rows + 1:
		var v := float(r) / float(rows)
		for c in cols + 1:
			var u := float(c) / float(cols)
			var x := (u - 0.5) * width * (0.62 + 0.55 * v)
			var y := -v * length
			var z := 0.02 + v * v * 0.16 \
				+ sin(u * PI * 4.0 + phase) * 0.055 * v \
				+ pow(absf(u - 0.5) * 2.0, 2.0) * -0.045
			verts.append(Vector3(x, y, z))
			normals.append(Vector3(
				-cos(u * PI * 3.0 + phase) * 0.35 * v,
				0.18, 1).normalized())
			uvs.append(Vector2(u, v))
	for r in rows:
		for c in cols:
			var a0 := r * (cols + 1) + c
			var b0 := a0 + 1
			var a1 := a0 + cols + 1
			var b1 := a1 + 1
			idx.append_array([a0, a1, b0, b0, a1, b1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Thin hair card quad, double-sided material does the rest.
static func card_mesh(w: float, h: float) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-w, 0, 0), Vector3(w, 0, 0),
		Vector3(-w * 0.55, -h, 0.02), Vector3(w * 0.55, -h, 0.02)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([
		Vector3(0, 0, -1), Vector3(0, 0, -1),
		Vector3(0, 0, -1), Vector3(0, 0, -1)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 1, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# ---- Materials and procedural patterns ----

static var _pattern_cache: Dictionary = {}


static func pattern_texture(pattern: String, base: Color,
		accent: Color, size: int) -> ImageTexture:
	var key := "%s|%s|%s|%d" % [pattern, base.to_html(false),
		accent.to_html(false), size]
	if _pattern_cache.has(key):
		return _pattern_cache[key]
	var img := Image.create(size, size, true, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var u := float(x) / float(size)
			var v := float(y) / float(size)
			var on := false
			match pattern:
				"stripes":
					on = fposmod(u * 6.0, 1.0) < 0.32
				"dots":
					var gx := fposmod(u * 5.0, 1.0) - 0.5
					var gy := fposmod(v * 5.0, 1.0) - 0.5
					on = gx * gx + gy * gy < 0.07
				"diamonds":
					on = absf(fposmod(u * 4.0 + v * 4.0, 1.0) - 0.5) < 0.07 \
						or absf(fposmod(u * 4.0 - v * 4.0, 1.0) - 0.5) < 0.07
				"plaid":
					on = fposmod(u * 4.0, 1.0) < 0.2 \
						or fposmod(v * 4.0, 1.0) < 0.2
				"stars":
					var sx := fposmod(u * 4.0, 1.0) - 0.5
					var sy := fposmod(v * 4.0, 1.0) - 0.5
					on = absf(sx) + absf(sy) < 0.16
				"scales":
					var row := floor(v * 8.0)
					var off := 0.5 if int(row) % 2 == 0 else 0.0
					var cx := fposmod(u * 6.0 + off, 1.0) - 0.5
					var cy := fposmod(v * 8.0, 1.0)
					on = cx * cx + cy * cy * 0.6 > 0.16
				"chevrons":
					on = absf(fposmod(v * 5.0
						+ absf(u - 0.5) * 1.6, 1.0) - 0.5) < 0.16
			img.set_pixel(x, y, base.lerp(accent, 0.22) if on else base)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_pattern_cache[key] = tex
	return tex


static func make_material(color: Color, opts: Dictionary,
		tier: Dictionary) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = float(opts.get("roughness", 0.6))
	mat.metallic = float(opts.get("metallic", 0.0))
	mat.metallic_specular = float(opts.get("specular", 0.5))
	if opts.has("pattern") and str(opts["pattern"]) != "none" \
			and bool(tier.get("pattern", false)):
		mat.albedo_texture = pattern_texture(str(opts["pattern"]),
			color, opts.get("accent", Color.WHITE),
			int(tier.get("texture", 128)))
		mat.albedo_color = Color.WHITE
		mat.uv1_scale = Vector3(2.0, 1.4, 1.0)
	if bool(tier.get("clearcoat", false)) \
			and float(opts.get("clearcoat", 0.0)) > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = float(opts["clearcoat"])
		mat.clearcoat_roughness = 0.35
	if bool(tier.get("rim", false)) \
			and float(opts.get("rim", 0.0)) > 0.0:
		mat.rim_enabled = true
		# Rim payoff scales with tier detail: low is honestly
		# good geometry, max must read richer in a still.
		mat.rim = float(opts["rim"]) \
			* (0.65 + 0.28 * float(tier.get("detail", 2)))
		mat.rim_tint = 0.6
	var glow: Color = opts.get("emissive", Color.BLACK)
	if glow != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = float(
			opts.get("emissive_energy", 1.4))
	if float(opts.get("alpha", 1.0)) < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = float(opts["alpha"])
	if bool(opts.get("double_sided", false)):
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


# ---- Builder ----

static func _part(parent: Node3D, part_name: String, mesh: Mesh,
		mat: Material, pos := Vector3.ZERO,
		rot := Vector3.ZERO, detail := 0,
		lod := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if detail > 0 and lod > 0.0:
		mi.visibility_range_end = lod * (1.0 - 0.18 * detail)
		mi.visibility_range_end_margin = 2.0
	parent.add_child(mi)
	return mi


static func _joint(parent: Node3D, joint_name: String,
		pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.name = joint_name
	j.position = pos
	j.set_meta("rest", pos)
	parent.add_child(j)
	return j


## Build a character Node3D from data at a quality tier.
## Deterministic: same data + tier, same node tree and geometry.
static func build(raw: Dictionary, tier_name := "high") -> Node3D:
	var d := normalize(raw)
	var tier := quality_settings(tier_name)
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var detail := int(tier["detail"])
	var lod := float(tier["lod"])
	var body: Dictionary = d["body"]
	var outfit: Dictionary = d["outfit"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d["seed"]) * 2654435761 % 2147483647

	var skin_c := color_of(d["skin"]["tone"])
	var hair_c := color_of(d["hair"]["color"])
	var facial_c := color_of(d["hair"]["facial_color"])
	var primary := color_of(outfit["primary"])
	var secondary := color_of(outfit["secondary"])
	var trim := color_of(outfit["trim"])
	var glow := color_of(outfit["emissive"], "000000")
	var mats := {
		"skin": make_material(skin_c, {"roughness":
			float(d["skin"]["roughness"]), "clearcoat": 0.12,
			"rim": 0.12, "specular": 0.4}, tier),
		"hair": make_material(hair_c, {"roughness": 0.58,
			"clearcoat": 0.25, "rim": 0.22,
			"double_sided": true}, tier),
		"facial": make_material(facial_c, {"roughness": 0.55,
			"rim": 0.25, "double_sided": true}, tier),
		"primary": make_material(primary, {"roughness": 0.72,
			"pattern": outfit["pattern"], "accent": trim,
			"rim": 0.18, "double_sided": true}, tier),
		"secondary": make_material(secondary,
			{"roughness": 0.8, "rim": 0.12,
			"double_sided": true}, tier),
		"trim": make_material(trim, {"roughness": 0.38,
			"metallic": 0.45, "clearcoat": 0.35}, tier),
		"plate": make_material(primary.lightened(0.22),
			{"roughness": 0.32, "metallic": 0.5,
			"clearcoat": 0.4}, tier),
		"deep": make_material(primary.darkened(0.45),
			{"roughness": 0.7, "rim": 0.25,
			"double_sided": true}, tier),
		"accent": make_material(
			glow if glow != Color.BLACK else trim,
			{"roughness": 0.4, "emissive":
				glow if glow != Color.BLACK else trim,
			"emissive_energy": 0.9, "double_sided": true}, tier),
		"metal": make_material(Color(0.52, 0.58, 0.66), {"roughness": 0.34, "metallic": 0.28,
			"clearcoat": 0.35}, tier),
		"leather": make_material(Color(0.36, 0.24, 0.15),
			{"roughness": 0.68, "clearcoat": 0.25,
			"double_sided": true}, tier),
		"dark": make_material(Color(0.1, 0.09, 0.11),
			{"roughness": 0.4}, tier),
		"white": make_material(Color(0.97, 0.97, 0.95),
			{"roughness": 0.22, "clearcoat": 0.8}, tier),
		"eye": make_material(color_of(d["face"]["eye_color"]),
			{"roughness": 0.15, "clearcoat": 0.9,
			"emissive": color_of(d["face"]["eye_color"])
				* 0.25}, tier),
		"lip": make_material(skin_c.lerp(Color(0.72, 0.32, 0.34),
			0.45), {"roughness": 0.45, "clearcoat": 0.5}, tier),
		# Eye socket AO: warm shadowed skin, never a black hole.
		"socket": make_material(skin_c.darkened(0.12).lerp(
			Color(0.42, 0.26, 0.2), 0.35),
			{"roughness": 0.68, "specular": 0.25}, tier),
		"lid": make_material(skin_c.darkened(0.04).lerp(
			Color(0.78, 0.48, 0.42), 0.12),
			{"roughness": 0.5, "clearcoat": 0.2,
			"specular": 0.35}, tier),
		"glow": make_material(trim, {"roughness": 0.3,
			"emissive": glow if glow != Color.BLACK else trim,
			"emissive_energy": 1.6}, tier),
		"cape": make_material(secondary, {"roughness": 0.85,
			"rim": 0.2, "double_sided": true}, tier),
		"card": make_material(hair_c, {"roughness": 0.5,
			"rim": 0.35, "double_sided": true}, tier),
	}

	var build_f := float(body["build"])
	var shoulder_f := float(body["shoulder"])
	var hip_f := float(body["hip"])
	var limb_f := float(body["limb"])
	var head_f := float(body["head"])
	var jaw_f := float(body["jaw"])
	var leg_upper := 0.48 * limb_f
	var leg_lower := 0.46 * limb_f
	var hip_y := leg_upper + leg_lower + 0.07
	var shoulder_y := hip_y + 0.54
	var chest_rx := 0.185 * build_f * shoulder_f
	var waist_rx := 0.122 * build_f
	var hip_rx := 0.152 * build_f * hip_f
	var head_r := 0.148 * head_f

	var root := Node3D.new()
	root.name = "Character"
	root.scale = Vector3.ONE * float(body["height"])
	root.set_meta("character_data", d)
	root.set_meta("quality", tier_name)
	var rig := Node3D.new()
	rig.name = "Rig"
	root.add_child(rig)

	# Torso: lathe profile hips -> waist -> chest -> shoulders.
	var torso_profile := [
		Vector3(hip_rx * 0.78, hip_y - 0.12, hip_rx * 0.62),
		Vector3(hip_rx, hip_y - 0.03, hip_rx * 0.72),
		Vector3(waist_rx * 1.02, hip_y + 0.1, waist_rx * 0.76),
		Vector3(waist_rx, hip_y + 0.2, waist_rx * 0.74),
		Vector3(chest_rx * 0.92, hip_y + 0.34, chest_rx * 0.7),
		Vector3(chest_rx, shoulder_y - 0.07, chest_rx * 0.76),
		Vector3(chest_rx * 0.86, shoulder_y + 0.01,
			chest_rx * 0.6),
		Vector3(chest_rx * 0.55, shoulder_y + 0.055,
			chest_rx * 0.45),
		Vector3(0.068, shoulder_y + 0.075, 0.064),
	]
	_part(root, "Torso", lathe_mesh(torso_profile, radial),
		mats["skin"])
	# Neck + trapezius blend.
	_part(root, "Neck", lathe_mesh([
		Vector3(0.095, shoulder_y - 0.04, 0.088),
		Vector3(0.066, shoulder_y + 0.05, 0.062),
		Vector3(0.06, shoulder_y + 0.13, 0.057)], radial),
		mats["skin"])
	_build_outfit_top(root, d, mats, tier, hip_y, shoulder_y,
		chest_rx, waist_rx, hip_rx)
	_build_belt(root, mats, tier, hip_y, hip_rx)

	# Legs.
	for side in [-1.0, 1.0]:
		var sname := "LegL" if side < 0 else "LegR"
		var leg := _joint(rig, sname,
			Vector3(side * hip_rx * 0.58, hip_y, 0))
		_build_leg(leg, d, mats, tier, side, leg_upper, leg_lower,
			build_f)
	# Arms, slight A-pose rest.
	for side in [-1.0, 1.0]:
		var sname := "ArmL" if side < 0 else "ArmR"
		var arm := _joint(rig, sname, Vector3(
			side * (chest_rx + 0.018), shoulder_y - 0.02, 0))
		arm.rotation.z = side * 0.19
		arm.set_meta("rest_rot_z", side * 0.19)
		_build_arm(arm, d, mats, tier, side, limb_f, build_f)
	# Head.
	var head_joint := _joint(rig, "Head",
		Vector3(0, shoulder_y + 0.1, 0))
	_build_head(head_joint, d, mats, tier, head_r, jaw_f, rng)

	if bool(outfit["cape"]):
		var cape := _part(root, "Cape", cape_mesh(
			chest_rx * 2.5, 0.95, int(tier["cape_cols"]),
			int(tier["cape_rows"]), int(d["seed"])),
			mats["cape"], Vector3(0, shoulder_y + 0.04, 0.1))
		cape.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		for side in [-1.0, 1.0]:
			_part(root, "CapeClasp", ellipsoid_mesh(
				Vector3(0.02, 0.02, 0.013), radial, rings),
				mats["trim"], Vector3(side * chest_rx * 0.52,
					shoulder_y + 0.015, -chest_rx * 0.72),
				Vector3.ZERO, 1, lod)
		_band(root, "CapeYoke", shoulder_y + 0.045,
			chest_rx * 0.78, chest_rx * 0.62, 0.055,
			mats["cape"], radial, 1, lod)
	if bool(outfit["backpack"]):
		var pack := Node3D.new()
		pack.name = "Backpack"
		pack.position = Vector3(0, hip_y + 0.3, chest_rx * 0.78)
		root.add_child(pack)
		_part(pack, "PackBody", ellipsoid_mesh(
			Vector3(0.155, 0.225, 0.095) * build_f, radial, rings),
			mats["secondary"])
		_part(pack, "PackFlap", ellipsoid_mesh(
			Vector3(0.14, 0.085, 0.085) * build_f, radial, rings),
			mats["primary"], Vector3(0, 0.145, 0.035))
		_part(pack, "PackPocket", ellipsoid_mesh(
			Vector3(0.09, 0.08, 0.028), radial, rings),
			mats["leather"], Vector3(0, -0.085, 0.08),
			Vector3.ZERO, 1, lod)
		_part(pack, "PackRoll", ellipsoid_mesh(
			Vector3(0.14, 0.045, 0.055), radial, rings),
			mats["primary"], Vector3(0, 0.25, 0.01),
			Vector3.ZERO, 1, lod)
		for side in [-1.0, 1.0]:
			# Shoulder straps: front chest run + over-shoulder
			# bridge into the pack, never torus horns.
			_part(root, "PackStrapFront", ellipsoid_mesh(
				Vector3(0.026, 0.14, 0.014), radial, rings),
				mats["leather"], Vector3(side * chest_rx * 0.66,
					hip_y + 0.38, -chest_rx * 0.74),
				Vector3(0.08, 0, side * 0.06), 1, lod)
			_part(root, "PackStrapTop", ellipsoid_mesh(
				Vector3(0.028, 0.02, chest_rx * 0.85), radial, rings),
				mats["leather"], Vector3(side * chest_rx * 0.58,
					shoulder_y + 0.035, 0), Vector3.ZERO, 1, lod)
			_part(pack, "PackBuckle", ellipsoid_mesh(
				Vector3(0.024, 0.018, 0.01), radial, rings),
				mats["trim"], Vector3(side * 0.07, 0.02, 0.1),
				Vector3.ZERO, 1, lod)
	if bool(d["accessory"]["scarf"]):
		_band(root, "Scarf", shoulder_y + 0.055, 0.098, 0.09, 0.07,
			mats["primary"], radial, 0, lod)
		_part(root, "ScarfTail", cape_mesh(0.11, 0.3, 4, 5,
			int(d["seed"]) + 5), mats["primary"],
			Vector3(0.11, shoulder_y + 0.0, -0.09),
			Vector3(0.15, 0, 0.1), 1, lod)
	if bool(d["accessory"]["necklace"]):
		# Chain links following a catenary-ish front arc, seated
		# on the chest; pendant hangs from the lowest link.
		var links := 13
		for i in links:
			var t := float(i) / float(links - 1)
			var a := lerpf(-1.15, 1.15, t)
			var sag := 1.0 - pow(absf(t - 0.5) * 2.0, 2.0)
			_part(root, "ChainLink", ellipsoid_mesh(
				Vector3(0.009, 0.006, 0.004), radial, rings),
				mats["metal"], Vector3(sin(a) * 0.088,
					shoulder_y + 0.035 - sag * 0.1,
					-cos(a) * chest_rx * 0.84 - 0.01),
				Vector3(0, a, (t - 0.5) * 1.2), 1, lod)
		_part(root, "Pendant", ellipsoid_mesh(
			Vector3(0.012, 0.018, 0.008), radial, rings),
			mats["metal"], Vector3(0, shoulder_y - 0.08,
				-chest_rx * 0.88), Vector3.ZERO, 1, lod)
	_build_signature(root, d, mats, tier, hip_y, shoulder_y,
		chest_rx, head_r)
	return root


## Signature prop per pantheon preset. Same vocabulary as the
## body (lathe/ellipsoid/torus/cape sheet), seated on the rig
## dimensions so proportions carry the prop with them.
static func _build_signature(root: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, hip_y: float,
		shoulder_y: float, chest_rx: float,
		head_r: float) -> void:
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var lod := float(tier["lod"])
	var head_y := shoulder_y + 0.1 + head_r * 0.95
	var hand_x := chest_rx + 0.17
	var hand_y := shoulder_y - 0.62
	match str(d["accessory"]["signature"]):
		"armillary_shield":
			for i in 3:
				_part(root, "ArmillaryRing", torus_mesh(
					head_r * 1.55, 0.012, radial, 6),
					mats["trim"], Vector3(0, head_y + 0.06, 0),
					Vector3(0.5 + i * 0.9, i * 1.05, 0.3), 1, lod)
			_part(root, "ArmillaryGlobe", ellipsoid_mesh(
				Vector3.ONE * head_r * 0.62, radial, rings),
				mats["secondary"], Vector3(0, head_y + 0.06, 0),
				Vector3.ZERO, 1, lod)
			_part(root, "GreatShield", ellipsoid_mesh(
				Vector3(0.34, 0.42, 0.07), radial, rings),
				mats["primary"], Vector3(-hand_x - 0.04,
					hip_y + 0.28, -0.16), Vector3(0, 0.25, 0))
			_part(root, "ShieldBoss", ellipsoid_mesh(
				Vector3(0.13, 0.13, 0.05), radial, rings),
				mats["secondary"], Vector3(-hand_x - 0.08,
					hip_y + 0.28, -0.22), Vector3.ZERO, 1, lod)
			_part(root, "ShieldRim", torus_mesh(0.36, 0.025,
				radial, 6), mats["trim"],
				Vector3(-hand_x - 0.04, hip_y + 0.28, -0.2),
				Vector3(PI / 2, 0.25, 0), 1, lod)
		"bow":
			for i in 13:
				var t := float(i) / 12.0
				var bulge := 1.0 - pow(2.0 * t - 1.0, 2.0)
				_part(root, "BowLimb", ellipsoid_mesh(
					Vector3(0.021, 0.06, 0.021), radial, rings),
					mats["leather"], Vector3(hand_x + bulge * 0.16,
						hand_y + lerpf(-0.58, 0.58, t), -0.14),
					Vector3(0, 0, lerpf(-0.55, 0.55, t)), 1, lod)
			_part(root, "BowString", ellipsoid_mesh(
				Vector3(0.006, 0.58, 0.006), radial, rings),
				mats["white"], Vector3(hand_x, hand_y, -0.14),
				Vector3.ZERO, 1, lod)
			_part(root, "Arrow", ellipsoid_mesh(
				Vector3(0.009, 0.009, 0.3), radial, rings),
				mats["leather"], Vector3(hand_x + 0.05,
					hand_y, -0.22), Vector3.ZERO, 1, lod)
			_part(root, "Quiver", ellipsoid_mesh(
				Vector3(0.055, 0.2, 0.055), radial, rings),
				mats["leather"], Vector3(-chest_rx * 0.7,
					shoulder_y - 0.05, chest_rx * 0.95),
				Vector3(0.2, 0, 0.35), 1, lod)
		"wind_ribbons":
			for i in 5:
				var t := float(i) / 4.0
				_part(root, "WindRibbon", cape_mesh(0.07, 0.62,
					4, 6, 40 + i), mats["glow"],
					Vector3(lerpf(-0.16, 0.16, t),
						shoulder_y + 0.06, 0.1),
					Vector3(-1.15, 0, lerpf(-0.35, 0.35, t)),
					1, lod)
			for side in [-1.0, 1.0]:
				_part(root, "Dagger", lathe_mesh([
					Vector3(0.02, 0, 0.008),
					Vector3(0.016, 0.16, 0.006),
					Vector3(0.002, 0.26, 0.002)], radial),
					mats["metal"], Vector3(side * hand_x,
						hand_y - 0.02, -0.08),
					Vector3(2.6, 0, side * 0.4), 1, lod)
		"goggles_bomb":
			for side in [-1.0, 1.0]:
				_part(root, "Goggle", torus_mesh(0.045, 0.016,
					radial, 6), mats["trim"],
					Vector3(side * 0.062, head_y + head_r * 0.62,
						-head_r * 1.0), Vector3(PI / 2 - 0.3, 0, 0),
					1, lod)
				_part(root, "GoggleLens", ellipsoid_mesh(
					Vector3(0.04, 0.04, 0.012), radial, rings),
					mats["dark"], Vector3(side * 0.062,
						head_y + head_r * 0.62, -head_r * 1.02),
					Vector3.ZERO, 1, lod)
			_part(root, "GoggleStrap", torus_mesh(head_r * 1.02,
				0.018, radial, 6), mats["leather"],
				Vector3(0, head_y + head_r * 0.6, 0),
				Vector3(0.35, 0, 0), 1, lod)
			_part(root, "ChestStrap", ellipsoid_mesh(
				Vector3(0.04, 0.25, 0.015), radial, rings),
				mats["leather"], Vector3(0, hip_y + 0.36,
					-chest_rx * 0.8), Vector3(0, 0, 0.55), 1, lod)
			_part(root, "Bomb", ellipsoid_mesh(
				Vector3.ONE * 0.13, radial, rings), mats["dark"],
				Vector3(hand_x, hand_y + 0.05, -0.12))
			_part(root, "BombCap", ellipsoid_mesh(
				Vector3(0.05, 0.04, 0.05), radial, rings),
				mats["metal"], Vector3(hand_x, hand_y + 0.19,
					-0.12), Vector3.ZERO, 1, lod)
			_part(root, "BombGlow", ellipsoid_mesh(
				Vector3.ONE * 0.035, radial, rings),
				mats["glow"], Vector3(hand_x - 0.06,
					hand_y + 0.1, -0.22), Vector3.ZERO, 1, lod)
		"crescent_staff":
			_part(root, "Staff", ellipsoid_mesh(
				Vector3(0.022, 0.85, 0.022), radial, rings),
				mats["leather"], Vector3(hand_x, hip_y + 0.55,
					-0.1))
			_part(root, "StaffOrb", ellipsoid_mesh(
				Vector3.ONE * 0.085, radial, rings),
				mats["glow"], Vector3(hand_x, shoulder_y + 0.42,
					-0.1))
			_part(root, "StaffCrescent", torus_mesh(0.13, 0.02,
				radial, 6, TAU - 0.7), mats["trim"],
				Vector3(hand_x, shoulder_y + 0.42, -0.1),
				Vector3(PI / 2, 0, 2.2), 1, lod)
		"flame":
			for i in 9:
				var a := TAU * float(i) / 9.0
				_part(root, "LeafCrown", ellipsoid_mesh(
					Vector3(0.03, 0.016, 0.045), radial, rings),
					mats["secondary"], Vector3(cos(a) * head_r,
						head_y + head_r * 0.72, sin(a) * head_r),
					Vector3(0, -a, 0.5), 1, lod)
			for i in 5:
				var t := float(i) / 4.0
				_part(root, "HearthFlame", lathe_mesh([
					Vector3(0.045 - t * 0.024, 0,
						0.045 - t * 0.024),
					Vector3(0.028 - t * 0.014, 0.16,
						0.028 - t * 0.014),
					Vector3(0.003, 0.34 - t * 0.07, 0.003)],
					radial), mats["accent"],
					Vector3(lerpf(-0.05, 0.05, t),
						hip_y + 0.3, -chest_rx - 0.22),
					Vector3(0.1, 0, lerpf(-0.28, 0.28, t)),
					1, lod)
			_part(root, "HearthEmber", ellipsoid_mesh(
				Vector3(0.075, 0.045, 0.075), radial, rings),
				mats["glow"], Vector3(0, hip_y + 0.29,
					-chest_rx - 0.22), Vector3.ZERO, 1, lod)
			for side in [-1.0, 1.0]:
				_part(root, "HearthLog", ellipsoid_mesh(
					Vector3(0.11, 0.028, 0.028), radial, rings),
					mats["leather"], Vector3(0, hip_y + 0.25,
						-chest_rx - 0.22),
					Vector3(0, side * 0.7, 0), 1, lod)
		"wings":
			for side in [-1.0, 1.0]:
				var wing := _part(root, "BatWing", cape_mesh(
					0.36, 1.0, 8, 8, 90 + int(side)),
					mats["deep"], Vector3(side * 0.3,
						shoulder_y + 0.24, 0.2),
					Vector3(-0.3, side * 0.4, side * 0.85))
				for f in 3:
					var ft := float(f) / 2.0
					_part(root, "WingStrut", ellipsoid_mesh(
						Vector3(0.016, 0.42, 0.016), radial, rings),
						mats["dark"], Vector3(
							side * (0.34 + ft * 0.3),
							shoulder_y + 0.42 - ft * 0.12, 0.16),
						Vector3(0.2, 0, side * lerpf(0.5, 1.15, ft)),
						1, lod)
				wing.cast_shadow = GeometryInstance3D\
					.SHADOW_CASTING_SETTING_DOUBLE_SIDED
				_part(root, "WingClaw", lathe_mesh([
					Vector3(0.02, 0, 0.02),
					Vector3(0.002, 0.12, 0.002)], radial),
					mats["dark"], Vector3(side * 0.58,
						shoulder_y + 0.42, 0.12),
					Vector3(0, 0, side * -0.6), 1, lod)
				_part(root, "Fang", lathe_mesh([
					Vector3(0.008, 0, 0.008),
					Vector3(0.001, -0.035, 0.001)], radial),
					mats["white"], Vector3(side * 0.032,
						head_y - head_r * 0.52, -head_r * 0.92),
					Vector3.ZERO, 1, lod)
		"monkey":
			for i in 20:
				var t := float(i) / 19.0
				var a := lerpf(-0.4, 2.4, t)
				_part(root, "Tail", ellipsoid_mesh(
					Vector3.ONE * lerpf(0.05, 0.024, t),
					radial, rings), mats["hair"],
					Vector3(-0.3 - sin(t * PI) * 0.28,
						hip_y + 0.02 + t * 0.82,
						0.16),
					Vector3.ZERO, 1, lod)
			_part(root, "RedSash", torus_mesh(chest_rx * 0.95,
				0.035, radial, 6), mats["accent"],
				Vector3(0, hip_y + 0.16, 0),
				Vector3(0.15, 0, 0.1), 1, lod)
			_part(root, "GoldStaff", ellipsoid_mesh(
				Vector3(0.034, 0.58, 0.034), radial, rings),
				mats["trim"], Vector3(hand_x,
					hip_y + 0.55, -0.08), Vector3(0, 0, 0.07))
			for band_y in [hip_y + 0.08, hip_y + 1.02]:
				_part(root, "StaffBand", torus_mesh(0.04, 0.014,
					radial, 6), mats["accent"],
					Vector3(hand_x - (band_y - hip_y - 0.55) * 0.07,
						band_y, -0.08), Vector3.ZERO, 1, lod)
			_part(root, "TailTuft", ellipsoid_mesh(
				Vector3.ONE * 0.07, radial, rings), mats["accent"],
				Vector3(-0.58, hip_y + 0.88, 0.1), Vector3.ZERO, 1, lod)
		"halo_ring":
			_part(root, "Halo", torus_mesh(head_r * 1.9, 0.022,
				radial, 6), mats["glow"],
				Vector3(0, head_y + 0.05, head_r * 0.55),
				Vector3(PI / 2, 0, 0), 1, lod)
			for i in 12:
				var a := TAU * float(i) / 12.0
				_part(root, "HaloRay", lathe_mesh([
					Vector3(0.014, 0, 0.014),
					Vector3(0.002, 0.09, 0.002)], radial),
					mats["glow"], Vector3(cos(a) * head_r * 1.95,
						head_y + 0.05 + sin(a) * head_r * 1.95,
						head_r * 0.55),
					Vector3(0, 0, a - PI / 2), 1, lod)
			_part(root, "SunRing", torus_mesh(0.17, 0.028,
				radial, 6), mats["glow"],
				Vector3(hand_x - 0.04, hand_y + 0.1, -0.14),
				Vector3(PI / 2, 0.2, 0), 1, lod)
			_part(root, "SunDisc", ellipsoid_mesh(
				Vector3(0.09, 0.09, 0.025), radial, rings),
				mats["trim"], Vector3(0, shoulder_y - 0.12,
					-chest_rx * 0.85), Vector3.ZERO, 1, lod)

static func _band(parent: Node3D, part_name: String, y: float,
		rx: float, rz: float, height: float, mat: Material,
		radial: int, detail := 0, lod := 0.0) -> MeshInstance3D:
	# Flush clothing band following the body ellipse, never a
	# floating torus. Slightly crowned profile reads as fabric/metal.
	return _part(parent, part_name, lathe_mesh([
		Vector3(rx * 0.985, y - height * 0.5, rz * 0.985),
		Vector3(rx, y, rz),
		Vector3(rx * 0.985, y + height * 0.5, rz * 0.985)], radial),
		mat, Vector3.ZERO, Vector3.ZERO, detail, lod)


static func _build_belt(root: Node3D, mats: Dictionary,
		tier: Dictionary, hip_y: float, hip_rx: float) -> void:
	var radial := int(tier["radial"])
	_band(root, "Belt", hip_y + 0.045, hip_rx * 1.1,
		hip_rx * 0.84, 0.075, mats["leather"], radial)
	_part(root, "Buckle", ellipsoid_mesh(Vector3(0.032, 0.022, 0.011),
		radial, int(tier["rings"])), mats["metal"],
		Vector3(0, hip_y + 0.045, -hip_rx * 0.85), Vector3.ZERO, 1,
		float(tier["lod"]))
	_part(root, "BuckleInner", ellipsoid_mesh(
		Vector3(0.026, 0.016, 0.008), radial, int(tier["rings"])),
		mats["leather"], Vector3(0, hip_y + 0.045,
			-hip_rx * 0.87), Vector3.ZERO, 1, float(tier["lod"]))


static func _build_outfit_top(root: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, hip_y: float,
		shoulder_y: float, chest_rx: float, waist_rx: float,
		hip_rx: float) -> void:
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var detail := int(tier["detail"])
	var lod := float(tier["lod"])
	var top := str(d["outfit"]["top"])
	# Full under-shell first: clothing/armor always covers torso.
	# Vest/jacket/armor details layer over it, so no skin bands.
	var hem_y := hip_y - 0.1
	if top in ["robe", "dress"]:
		hem_y = hip_y - 0.36
	elif top == "tunic":
		hem_y = hip_y - 0.18
	var flare := 1.28 if top in ["robe", "dress"] else 1.12 if top == "tunic" else 1.03
	var shell_mat: Material = mats["secondary"] if top == "vest" else mats["secondary"] if top == "jacket" else mats["primary"]
	if top == "armor":
		shell_mat = mats["secondary"] # padded gambeson under plate
	var profile := [
		Vector3(hip_rx * flare * 1.1, hem_y, hip_rx * flare * 0.9),
		Vector3(hip_rx * 1.14, hip_y + 0.01, hip_rx * 0.9),
		Vector3(waist_rx * 1.22, hip_y + 0.14, waist_rx * 0.96),
		Vector3(waist_rx * 1.2, hip_y + 0.24, waist_rx * 0.94),
		Vector3(chest_rx * 1.08, hip_y + 0.36, chest_rx * 0.86),
		Vector3(chest_rx * 1.1, shoulder_y - 0.06, chest_rx * 0.84),
		Vector3(chest_rx * 0.96, shoulder_y + 0.015, chest_rx * 0.74),
		Vector3(chest_rx * 0.62, shoulder_y + 0.06, chest_rx * 0.54),
		Vector3(0.082, shoulder_y + 0.085, 0.078),
	]
	_part(root, "Top", lathe_mesh(profile, radial), shell_mat)
	_band(root, "Collar", shoulder_y + 0.04, 0.086, 0.08, 0.045,
		mats["trim"] if top != "armor" else mats["metal"], radial, 1, lod)
	if top != "armor":
		_band(root, "HemTrim", hem_y + 0.025, hip_rx * flare * 1.07,
			hip_rx * flare * 0.91, 0.04, mats["trim"], radial, 1, lod)
	if top == "armor":
		# Curved plate shells following torso, front and back.
		var plate := [
			Vector3(waist_rx * 1.22, hip_y + 0.1, waist_rx * 1.0),
			Vector3(chest_rx * 1.13, hip_y + 0.28, chest_rx * 0.92),
			Vector3(chest_rx * 1.16, shoulder_y - 0.08, chest_rx * 0.9),
			Vector3(chest_rx * 1.0, shoulder_y + 0.01, chest_rx * 0.79),
			Vector3(chest_rx * 0.66, shoulder_y + 0.055, chest_rx * 0.58)]
		_part(root, "Breastplate", lathe_mesh(plate, radial,
			-PI * 0.5 - 1.18, -PI * 0.5 + 1.18), mats["plate"])
		_part(root, "Backplate", lathe_mesh(plate, radial,
			PI * 0.5 - 1.18, PI * 0.5 + 1.18), mats["plate"])
		for i in 3:
			_band(root, "Fauld", hip_y - 0.015 - i * 0.052,
				hip_rx * (1.13 + i * 0.035), hip_rx * (0.87 + i * 0.03),
				0.058, mats["plate"], radial, 1, lod)
	if top == "jacket":
		# Open jacket shell over shirt under-shell; lapels are
		# flush tapered strips along the opening, no chest patch.
		_part(root, "JacketShell", lathe_mesh([
			Vector3(hip_rx * 1.18, hem_y + 0.01, hip_rx * 0.96),
			Vector3(waist_rx * 1.2, hip_y + 0.2, waist_rx * 0.96),
			Vector3(chest_rx * 1.14, hip_y + 0.38, chest_rx * 0.9),
			Vector3(chest_rx * 0.98, shoulder_y + 0.01, chest_rx * 0.76)],
			radial, -PI * 0.5 + 0.27, PI * 1.5 - 0.27), mats["primary"])
		for side in [-1.0, 1.0]:
			_part(root, "Lapel", ellipsoid_mesh(
				Vector3(0.024, 0.1, 0.012), radial, rings),
				mats["primary"], Vector3(side * chest_rx * 0.42,
					hip_y + 0.42, -chest_rx * 0.76),
				Vector3(0.1, side * 0.25, side * 0.28), 1, lod)
	if top == "vest":
		# Leather vest shell over a shirt; open front is cloth,
		# never two discs and never bare chest discs.
		_part(root, "VestShell", lathe_mesh([
			Vector3(hip_rx * 1.18, hip_y - 0.02, hip_rx * 0.96),
			Vector3(waist_rx * 1.22, hip_y + 0.18, waist_rx * 0.98),
			Vector3(chest_rx * 1.14, hip_y + 0.38, chest_rx * 0.92),
			Vector3(chest_rx * 0.94, shoulder_y + 0.01, chest_rx * 0.7)],
			radial, -PI * 0.5 + 0.3, PI * 1.5 - 0.3), mats["primary"])
	if detail >= 2 and top in ["jacket", "robe", "dress"]:
		for i in 4:
			var y := hip_y + 0.16 + i * 0.09
			var rz := lerpf(waist_rx * 0.86, chest_rx * 0.8, float(i) / 3.0)
			_part(root, "Button", ellipsoid_mesh(
				Vector3(0.013, 0.013, 0.008), radial, rings),
				mats["trim"], Vector3(0, y, -rz),
				Vector3.ZERO, 2, lod)


static func _build_leg(leg: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, side: float,
		upper: float, lower: float, build_f: float) -> void:
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var detail := int(tier["detail"])
	var lod := float(tier["lod"])
	var bottom := str(d["outfit"]["bottom"])
	var thigh_r := 0.096 * build_f
	var shin_r := 0.066 * build_f
	_part(leg, "Thigh", limb_mesh(thigh_r, thigh_r * 0.92,
		thigh_r * 0.68, upper, radial), mats["skin"])
	var knee := Node3D.new()
	knee.name = "Knee"
	knee.position = Vector3(0, -upper, 0)
	leg.add_child(knee)
	var knee_mat: Material = mats["skin"]
	if bottom in ["pants", "armored"]:
		knee_mat = mats["plate"] if bottom == "armored" else mats["secondary"]
	elif bottom == "leggings":
		knee_mat = mats["primary"]
	_part(knee, "KneeJoint", ellipsoid_mesh(
		Vector3(thigh_r * 0.58, thigh_r * 0.5, thigh_r * 0.55),
		radial, rings), knee_mat, Vector3(0, -0.01, -0.004))
	_part(knee, "Shin", limb_mesh(shin_r * 1.12, shin_r * 1.05,
		shin_r * 0.58, lower, radial), mats["skin"])
	_part(knee, "Calf", ellipsoid_mesh(
		Vector3(shin_r * 0.78, lower * 0.19, shin_r * 0.72),
		radial, rings), knee_mat,
		Vector3(0, -lower * 0.24, shin_r * 0.42))
	if bottom in ["pants", "leggings", "armored", "shorts"] and side < 0:
		var pelvis_mat: Material = mats["plate"] if bottom == "armored" else mats["primary"] if bottom == "leggings" else mats["secondary"]
		_part(leg.get_parent(), "Pelvis", lathe_mesh([
			Vector3(0.128 * build_f, -0.19, 0.1 * build_f),
			Vector3(0.152 * build_f, -0.08, 0.118 * build_f),
			Vector3(0.156 * build_f, 0.03, 0.12 * build_f),
			Vector3(0.146 * build_f, 0.1, 0.112 * build_f)], radial),
			pelvis_mat, Vector3(0, leg.position.y, 0))
	match bottom:
		"pants", "leggings", "armored":
			var mat: Material = mats["secondary"]
			if bottom == "leggings":
				mat = mats["primary"]
			elif bottom == "armored":
				mat = mats["plate"]
			var grow := 1.1 if bottom != "leggings" else 1.04
			_part(leg, "PantThigh", limb_mesh(thigh_r * grow,
				thigh_r * grow * 0.94, thigh_r * 0.74, upper,
				radial), mat)
			_part(knee, "PantShin", limb_mesh(shin_r * 1.2,
				shin_r * grow, shin_r * 0.72, lower * 0.96,
				radial), mat)
			if bottom == "armored":
				_part(knee, "KneePlate", ellipsoid_mesh(
					Vector3(0.055, 0.065, 0.035), radial, rings),
					mats["plate"], Vector3(0, -0.02, -0.055),
					Vector3.ZERO, 1, lod)
		"shorts":
			_part(leg, "ShortLeg", limb_mesh(thigh_r * 1.14,
				thigh_r * 1.1, thigh_r * 0.95, upper * 0.62,
				radial), mats["secondary"])
			_band(leg, "ShortCuff", -upper * 0.6, thigh_r * 0.99,
				thigh_r * 0.92, 0.045, mats["trim"], radial, 1, lod)
		"skirt":
			pass # skirt shell is built once on the root below
	# Foot + shoe at ankle.
	var foot := Node3D.new()
	foot.name = "Foot"
	foot.position = Vector3(0, -lower - 0.045, 0)
	knee.add_child(foot)
	var shoes := str(d["outfit"]["shoes"])
	var foot_mat: Material = mats["skin"] if shoes == "bare" \
		else mats["leather"]
	if shoes == "armored_boots":
		foot_mat = mats["plate"]
	_part(foot, "Ankle", ellipsoid_mesh(
		Vector3(0.045, 0.055, 0.048), radial, rings),
		mats["skin"] if shoes in ["bare", "sandals"] else foot_mat,
		Vector3(0, 0.045, 0.01))
	_part(foot, "FootMesh", ellipsoid_mesh(
		Vector3(0.054, 0.042, 0.112), radial, rings), foot_mat,
		Vector3(0, -0.008, -0.042))
	_part(foot, "ToeBox", ellipsoid_mesh(
		Vector3(0.05, 0.034, 0.055), radial, rings), foot_mat,
		Vector3(0, -0.018, -0.125))
	if shoes != "bare":
		_part(foot, "Sole", ellipsoid_mesh(
			Vector3(0.058, 0.014, 0.128), radial, rings),
			mats["dark"], Vector3(0, -0.045, -0.052))
		_part(foot, "Heel", ellipsoid_mesh(
			Vector3(0.05, 0.026, 0.04), radial, rings),
			mats["dark"], Vector3(0, -0.038, 0.045))
	if shoes in ["boots", "armored_boots"]:
		_part(knee, "BootShaft", limb_mesh(shin_r * 1.22,
			shin_r * 1.16, shin_r * 1.02, lower * 0.6, radial),
			foot_mat, Vector3(0, -lower * 0.34, 0))
		_band(knee, "BootCuff", -lower * 0.4, shin_r * 1.1,
			shin_r * 1.02, 0.05,
			mats["plate"] if shoes == "armored_boots" else mats["secondary"],
			radial, 1, lod)
	elif shoes == "sandals":
		for i in 2:
			_part(foot, "Strap", torus_mesh(0.052, 0.011,
				radial, maxi(rings / 2, 4), PI), mats["trim"],
				Vector3(0, 0.01, -0.02 - i * 0.07),
				Vector3(0, PI / 2, 0), 1, lod)
	elif shoes == "shoes":
		_band(foot, "ShoeCollar", 0.04, 0.058, 0.052, 0.04,
			mats["leather"], radial, 1, lod)
	if shoes == "bare" and detail >= 2:
		for i in 5:
			var toe_s := 1.15 - absf(i - 1.0) * 0.16
			_part(foot, "Toe", ellipsoid_mesh(
				Vector3(0.013, 0.012, 0.022) * toe_s, radial, rings),
				mats["skin"], Vector3((i - 2) * 0.024 - side * 0.004,
					-0.03, -0.165 + absf(i - 1.0) * 0.006),
				Vector3.ZERO, 2, lod)
	# Skirt shell once, on the left leg joint's parent rig level:
	# handled by caller through meta-free duplicate guard.
	if bottom == "skirt" and side < 0:
		var skirt := _part(leg.get_parent(), "Skirt", lathe_mesh([
			Vector3(0.19 * build_f, 0.06, 0.15 * build_f),
			Vector3(0.24 * build_f, -0.12, 0.19 * build_f),
			Vector3(0.31 * build_f, -0.34, 0.25 * build_f),
			Vector3(0.35 * build_f, -0.44, 0.28 * build_f)],
			radial), mats["primary"],
			Vector3(0, leg.position.y, 0))
		skirt.material_override = mats["primary"]


static func _build_arm(arm: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, side: float,
		limb_f: float, build_f: float) -> void:
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var detail := int(tier["detail"])
	var lod := float(tier["lod"])
	var upper := 0.32 * limb_f
	var fore := 0.29 * limb_f
	var upper_r := 0.07 * build_f
	var fore_r := 0.056 * build_f
	# Deltoid cap so shoulders read shaped, not stick-jointed.
	var top := str(d["outfit"]["top"])
	var deltoid_mat: Material = mats["skin"] if top == "vest" else mats["secondary"] if top == "armor" else mats["primary"]
	_part(arm, "Deltoid", ellipsoid_mesh(
		Vector3(upper_r * 1.18, upper_r * 1.45, upper_r * 1.1),
		radial, rings), deltoid_mat,
		Vector3(side * 0.012, -0.065, 0), Vector3(0, 0, side * 0.12))
	_part(arm, "UpperArm", limb_mesh(upper_r, upper_r * 0.9,
		upper_r * 0.72, upper, radial), mats["skin"])
	if top in ["tunic", "robe", "jacket", "dress"]:
		_part(arm, "Sleeve", limb_mesh(upper_r * 1.14,
			upper_r * 1.06, upper_r * 0.92,
			upper * (0.95 if top == "robe" else 0.7), radial),
			mats["primary"])
	elif top == "armor":
		_part(arm, "MailSleeve", limb_mesh(upper_r * 1.14,
			upper_r * 1.04, upper_r * 0.88, upper * 0.96, radial),
			mats["secondary"])
		_part(arm, "Pauldron", ellipsoid_mesh(
			Vector3(upper_r * 1.28, upper_r * 0.82, upper_r * 1.24),
			radial, rings), mats["metal"],
			Vector3(side * 0.018, 0.018, 0))
		_band(arm, "PauldronTrim", -0.075, upper_r * 1.04,
			upper_r * 0.98, 0.032, mats["trim"], radial, 1, lod)
	var elbow := Node3D.new()
	elbow.name = "Elbow"
	elbow.position = Vector3(0, -upper, 0)
	elbow.rotation.x = -0.12
	arm.add_child(elbow)
	var gloves := bool(d["outfit"]["gloves"])
	_part(elbow, "Forearm", limb_mesh(fore_r * 1.08, fore_r * 0.96,
		fore_r * 0.58, fore, radial),
		mats["secondary"] if gloves or top == "armor" else mats["skin"])
	if top == "robe":
		_part(elbow, "RobeCuff", limb_mesh(fore_r * 1.35,
			fore_r * 1.45, fore_r * 1.55, fore * 0.5, radial),
			mats["primary"], Vector3(0, -fore * 0.4, 0))
	if gloves:
		_band(elbow, "GloveCuff", -fore * 0.8, fore_r * 0.74,
			fore_r * 0.7, 0.05, mats["trim"], radial, 1, lod)
	# Hand: flattened rounded palm + thumb; fingers at detail 3+.
	var hand := Node3D.new()
	hand.name = "Hand"
	hand.position = Vector3(0, -fore - 0.035, 0)
	elbow.add_child(hand)
	var hand_mat: Material = mats["secondary"] if gloves \
		else mats["skin"]
	_part(hand, "Palm", ellipsoid_mesh(Vector3(0.042, 0.072, 0.024),
		radial, rings), hand_mat, Vector3(0, -0.038, 0))
	_part(hand, "Knuckles", ellipsoid_mesh(
		Vector3(0.04, 0.02, 0.023), radial, rings), hand_mat,
		Vector3(0, -0.098, -0.002), Vector3.ZERO, 1, lod)
	_part(hand, "Thumb", limb_mesh(0.014, 0.012, 0.009, 0.048,
		maxi(radial / 2, 8)), hand_mat,
		Vector3(-side * 0.038, -0.04, -0.01),
		Vector3(0.25, 0, side * 0.62), 1, lod)
	if detail >= 2:
		var finger_len := [0.062, 0.075, 0.07, 0.052]
		for i in 4:
			_part(hand, "Finger", limb_mesh(0.0105, 0.0095, 0.007,
				finger_len[i], maxi(radial / 2, 8)), hand_mat,
				Vector3((i - 1.5) * 0.019, -0.1, -0.002),
				Vector3(-0.12, 0, (i - 1.5) * 0.045), 3, lod)


static func _build_head(head: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, r: float,
		jaw_f: float, rng: RandomNumberGenerator) -> void:
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var detail := int(tier["detail"])
	var lod := float(tier["lod"])
	var face: Dictionary = d["face"]
	var cy := r * 0.92 # head centre above neck joint
	# Skull/face lathe: chin, jaw, cheek, brow, crown.
	var profile := [
		Vector3(0.02, cy - r * 1.02, 0.02),
		Vector3(r * 0.52 * jaw_f, cy - r * 0.88, r * 0.5),
		Vector3(r * 0.78 * jaw_f, cy - r * 0.62, r * 0.74),
		Vector3(r * 0.92, cy - r * 0.3, r * 0.88),
		Vector3(r * 0.97, cy + r * 0.05, r * 0.94),
		Vector3(r * 0.95, cy + r * 0.42, r * 0.92),
		Vector3(r * 0.82, cy + r * 0.75, r * 0.8),
		Vector3(r * 0.52, cy + r * 0.98, r * 0.5),
		Vector3(0.02, cy + r * 1.08, 0.02),
	]
	_part(head, "HeadMesh", lathe_mesh(profile, radial),
		mats["skin"])
	var eye_s := float(face["eye_size"])
	for side in [-1.0, 1.0]:
		var ex: float = side * r * 0.37
		var ey: float = cy + r * 0.08
		var ez: float = -r * 0.88
		# Eye socket: shadowed almond backing recessed into the
		# face, eyeball seated in it, lids overlapping top and
		# bottom so the visible eye is an almond, not a stuck-on
		# white oval. Brow ridge above casts the socket shadow
		# at detail tiers; eyeball parts never cast (that was
		# the hard shadow blob on the cheek).
		var es := eye_s * (r / 0.152)
		var socket := _part(head, "EyeSocket", ellipsoid_mesh(
			Vector3(0.026, 0.022, 0.011) * es,
			radial, rings), mats["socket"],
			Vector3(ex, ey + 0.002, ez + 0.012),
			Vector3(0, side * 0.18, side * -0.06))
		socket.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ridge := _part(head, "BrowRidge", ellipsoid_mesh(
			Vector3(0.036, 0.011, 0.012) * es,
			radial, rings), mats["skin"],
			Vector3(ex, ey + r * 0.2, ez + 0.012),
			Vector3(-0.25, side * 0.18, side * -0.07))
		if detail < 1:
			ridge.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var white := _part(head, "EyeWhite", ellipsoid_mesh(
			Vector3(0.022, 0.018, 0.016) * es,
			radial, rings), mats["white"],
			Vector3(ex, ey, ez + 0.007))
		white.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var iris := _part(head, "Iris", ellipsoid_mesh(
			Vector3(0.0105, 0.0115, 0.006) * es,
			radial, rings), mats["eye"],
			Vector3(ex, ey, ez - 0.01 * eye_s))
		iris.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pupil := _part(head, "Pupil", ellipsoid_mesh(
			Vector3(0.0048, 0.006, 0.003) * es, radial, rings),
			mats["dark"], Vector3(ex, ey, ez - 0.015 * eye_s),
			Vector3.ZERO, 1, lod)
		pupil.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if detail >= 1:
			var glint := _part(head, "EyeGlint", ellipsoid_mesh(
				Vector3(0.0035, 0.0035, 0.0025), radial, rings),
				mats["white"], Vector3(ex - 0.005, ey + 0.007,
					ez - 0.018 * eye_s), Vector3.ZERO, 1, lod)
			glint.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Upper lid: mostly embedded, crescent overlaps the top
		# of the eyeball. Lower lid: thinner, sits under it.
		var upper := _part(head, "UpperLid", ellipsoid_mesh(
			Vector3(0.03, 0.012, 0.012) * es,
			radial, rings), mats["lid"],
			Vector3(ex, ey + 0.014 * es, ez + 0.009),
			Vector3(-0.3, side * 0.15, side * -0.05))
		var lower := _part(head, "LowerLid", ellipsoid_mesh(
			Vector3(0.028, 0.008, 0.01) * es,
			radial, rings), mats["lid"],
			Vector3(ex, ey - 0.016 * es, ez + 0.01),
			Vector3(0.25, side * 0.15, side * -0.04))
		if detail < 1:
			upper.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lower.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if detail >= 2:
			# Eyelid crease: thin shadow line above the lid.
			var crease := _part(head, "LidCrease",
				ellipsoid_mesh(Vector3(0.028, 0.0035, 0.008) * es,
					radial, rings), mats["socket"],
				Vector3(ex, ey + 0.027 * es, ez + 0.011),
				Vector3(-0.2, side * 0.15, side * -0.05),
				2, lod)
			crease.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Brow: tapered ellipsoid arc, angled by brow param,
		# seated on the ridge instead of floating above it.
		var brow := _part(head, "Brow", ellipsoid_mesh(
			Vector3(0.034, 0.007 * float(face["brow"]), 0.011),
			radial, rings), mats["facial"],
			Vector3(ex, ey + r * 0.235, ez - 0.006),
			Vector3(0, side * 0.25,
				side * (0.12 - 0.1 * float(face["brow"]))))
		brow.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Ear.
		_part(head, "Ear", ellipsoid_mesh(
			Vector3(0.017, 0.04, 0.028) * float(face["ears"]),
			radial, rings), mats["skin"],
			Vector3(side * r * 0.95, cy - r * 0.04, r * 0.02),
			Vector3(0, side * 0.18, side * -0.1))
		if detail >= 2:
			_part(head, "InnerEar", ellipsoid_mesh(
				Vector3(0.007, 0.024, 0.016), radial, rings),
				mats["socket"], Vector3(side * r * 1.0,
					cy - r * 0.04, r * 0.02),
				Vector3(0, side * 0.3, side * -0.1), 2, lod)
		if bool(d["accessory"]["earrings"]):
			_part(head, "EarringStud", ellipsoid_mesh(
				Vector3.ONE * 0.009, radial, rings), mats["trim"],
				Vector3(side * r * 0.99, cy - r * 0.3, r * 0.02),
				Vector3.ZERO, 1, lod)
		if detail >= 2:
			var blush_mat := make_material(
				Color(0.9, 0.45, 0.42), {"roughness": 0.7,
					"alpha": 0.1}, tier)
			_part(head, "Cheek", ellipsoid_mesh(
				Vector3(0.03, 0.018, 0.006), radial, rings),
				blush_mat, Vector3(side * r * 0.58,
					cy - r * 0.28, -r * 0.78),
				Vector3(0, side * 0.5, 0), 2, lod)
	# Nose: subtle shaped bridge/tip in skin, never a black oval.
	var nose_s := float(face["nose"])
	_part(head, "NoseBridge", ellipsoid_mesh(
		Vector3(0.009 * nose_s, 0.026 * nose_s, 0.012 * nose_s),
		radial, rings), mats["skin"],
		Vector3(0, cy - r * 0.1, -r * 0.9), Vector3(0.32, 0, 0))
	_part(head, "Nose", ellipsoid_mesh(
		Vector3(0.014 * nose_s, 0.015 * nose_s, 0.016 * nose_s),
		radial, rings), mats["skin"],
		Vector3(0, cy - r * 0.26, -r * 0.9), Vector3(0.18, 0, 0))
	_part(head, "NoseBase", ellipsoid_mesh(
		Vector3(0.02 * nose_s, 0.009 * nose_s, 0.012 * nose_s),
		radial, rings), mats["skin"],
		Vector3(0, cy - r * 0.36, -r * 0.87), Vector3.ZERO, 1, lod)
	# Mouth: upper/lower lip with a shadow seam between.
	_part(head, "UpperLip", ellipsoid_mesh(
		Vector3(0.026 * float(face["mouth"]), 0.006, 0.01),
		radial, rings), mats["lip"],
		Vector3(0, cy - r * 0.5, -r * 0.83), Vector3(0.15, 0, 0))
	_part(head, "LowerLip", ellipsoid_mesh(
		Vector3(0.022 * float(face["mouth"]), 0.008, 0.011),
		radial, rings), mats["lip"],
		Vector3(0, cy - r * 0.55, -r * 0.8), Vector3(0.15, 0, 0))
	if bool(d["accessory"]["glasses"]):
		# Rectangular rimless frames: thin top/bottom bars,
		# outer posts, bridge, nose pads, temples to the ears.
		for side in [-1.0, 1.0]:
			var gx: float = side * r * 0.38
			var gy: float = cy + r * 0.1
			var gz: float = -r * 0.99
			for dy in [-0.026, 0.028]:
				_part(head, "LensBar", ellipsoid_mesh(
					Vector3(0.04, 0.003, 0.0035), radial, rings),
					mats["dark"], Vector3(gx, gy + dy, gz),
					Vector3(0, side * 0.12, 0), 1, lod)
			_part(head, "LensPost", ellipsoid_mesh(
				Vector3(0.003, 0.028, 0.0035), radial, rings),
				mats["dark"], Vector3(gx + side * 0.04, gy, gz),
				Vector3.ZERO, 1, lod)
			_part(head, "TempleArm", ellipsoid_mesh(
				Vector3(0.004, 0.004, r * 0.68), radial, rings),
				mats["dark"], Vector3(side * r * 0.78,
					gy + 0.03, -r * 0.42), Vector3.ZERO, 1, lod)
			_part(head, "NosePad", ellipsoid_mesh(
				Vector3(0.008, 0.012, 0.005), radial, rings),
				mats["white"], Vector3(side * r * 0.13,
					gy - 0.012, gz + 0.012), Vector3.ZERO, 2, lod)
		_part(head, "Bridge", ellipsoid_mesh(
			Vector3(r * 0.24, 0.004, 0.004), radial, rings),
			mats["dark"], Vector3(0, cy + r * 0.17, -r * 0.99),
			Vector3.ZERO, 1, lod)
	_build_hair(head, d, mats, tier, r, cy, rng)
	_build_facial_hair(head, d, mats, tier, r, cy, jaw_f)
	_build_hat(head, d, mats, tier, r, cy)


static func _hair_cap(head: Node3D, mats: Dictionary,
		tier: Dictionary, r: float, cy: float,
		lift: float, back_only := false) -> void:
	var radial := int(tier["radial"])
	var profile := [
		Vector3(r * 1.04, cy + r * 0.27, r * 1.02),
		Vector3(r * 1.06, cy + r * 0.48, r * 1.03),
		Vector3(r * 0.9, cy + r * 0.78, r * 0.88),
		Vector3(r * 0.58, cy + r * 1.02, r * 0.56),
		Vector3(0.02, cy + r * (1.1 + lift), 0.02),
	]
	var arc0 := -PI * 0.5 + 0.55 if back_only else 0.0
	var arc1 := PI * 1.5 - 0.55 if back_only else TAU
	# Front is -z (angle -PI/2); a full cap sits high enough to
	# clear the brow, back_only leaves the face open entirely.
	var mesh := lathe_mesh(profile, radial, arc0, arc1) \
		if back_only else lathe_mesh(profile, radial)
	_part(head, "HairCap", mesh, mats["hair"],
		Vector3(0, lift * r, r * 0.06))


static func _hair_cards(head: Node3D, mats: Dictionary,
		tier: Dictionary, r: float, cy: float,
		length: float, rng: RandomNumberGenerator) -> void:
	var count := int(tier["hair_cards"])
	if count <= 0:
		return
	var card := card_mesh(0.032, length)
	for i in count:
		var a := rng.randf_range(-PI * 0.5 + 1.25, PI * 1.5 - 1.25)
		var pos := Vector3(cos(a) * r * 0.98,
			cy + r * rng.randf_range(0.35, 0.8),
			sin(a) * r * 0.96 + r * 0.05)
		_part(head, "HairCard", card, mats["card"], pos,
			Vector3(rng.randf_range(-0.15, 0.3), -a - PI / 2,
				rng.randf_range(-0.12, 0.12)), 2,
			float(tier["lod"]))


static func _build_hair(head: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, r: float,
		cy: float, rng: RandomNumberGenerator) -> void:
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var lod := float(tier["lod"])
	match str(d["hair"]["style"]):
		"bald":
			pass
		"crop":
			# Tight cap, no sweep mass: shortest silhouette.
			_hair_cap(head, mats, tier, r * 0.97, cy, -0.04)
		"undercut":
			# Shaved sides read by absence: top mass only,
			# swept back, skin showing at the sides.
			_part(head, "UndercutTop", ellipsoid_mesh(
				Vector3(r * 0.68, r * 0.5, r * 1.0),
				radial, rings), mats["hair"],
				Vector3(0, cy + r * 0.95, r * 0.1),
				Vector3(-0.28, 0, 0))
			_part(head, "UndercutFade", ellipsoid_mesh(
				Vector3(r * 0.9, r * 0.3, r * 0.92),
				radial, rings), mats["hair"],
				Vector3(0, cy + r * 0.62, r * 0.08),
				Vector3.ZERO, 1, lod)
		"swept":
			_hair_cap(head, mats, tier, r, cy, 0.06)
			_part(head, "Sweep", ellipsoid_mesh(
				Vector3(r * 0.95, r * 0.4, r * 0.72),
				radial, rings), mats["hair"],
				Vector3(r * 0.3, cy + r * 0.82, -r * 0.5),
				Vector3(-0.4, 0.35, 0.32))
			_hair_cards(head, mats, tier, r, cy, 0.16, rng)
		"mohawk":
			for i in 11:
				var t := float(i) / 10.0
				_part(head, "MohawkFin", ellipsoid_mesh(
					Vector3(0.022, r * (0.55 + 0.35
						* sin(t * PI)), r * 0.3), radial, rings),
					mats["hair"], Vector3(0,
						cy + r * (0.95 + 0.2 * sin(t * PI)),
						lerpf(-r * 0.75, r * 0.8, t)),
					Vector3(lerpf(-0.35, 0.45, t), 0, 0))
		"spiky":
			_hair_cap(head, mats, tier, r, cy, 0.0)
			var spikes := 8 + int(tier["detail"]) * 5
			for i in spikes:
				var a := rng.randf() * TAU
				var tilt := rng.randf_range(0.15, 0.65)
				_part(head, "Spike", lathe_mesh([
					Vector3(r * 0.2, 0, r * 0.2),
					Vector3(r * 0.13, r * 0.4, r * 0.13),
					Vector3(0.01, r * rng.randf_range(0.7, 1.0),
						0.01)], maxi(radial / 2, 8)),
					mats["hair"], Vector3(cos(a) * r * 0.55,
						cy + r * 0.85, sin(a) * r * 0.55),
					Vector3(sin(a) * tilt, 0, -cos(a) * tilt),
					1, lod)
		"curly":
			var clumps := 14 + int(tier["detail"]) * 16
			for i in clumps:
				var a := rng.randf_range(-PI * 0.5 + 0.45,
					PI * 1.5 - 0.45)
				var up := rng.randf_range(0.25, 1.0)
				var rad := r * sqrt(maxf(1.0 - up * up * 0.55,
					0.1))
				_part(head, "Curl", ellipsoid_mesh(
					Vector3.ONE * r * rng.randf_range(0.2, 0.34),
					maxi(radial / 2, 8), maxi(rings / 2, 5)),
					mats["hair"], Vector3(cos(a) * rad,
						cy + r * up, sin(a) * rad + r * 0.05),
					Vector3.ZERO, 1, lod)
		"bob", "long":
			var long_hair := str(d["hair"]["style"]) == "long"
			_hair_cap(head, mats, tier, r, cy, 0.05, true)
			var drop := 0.62 if long_hair else 0.3
			_part(head, "HairBack", lathe_mesh([
				Vector3(r * 1.02, cy + r * 0.5, r * 1.0),
				Vector3(r * 1.06, cy - drop * 0.45,
					r * 1.02),
				Vector3(r * 0.94, cy - drop, r * 0.92),
				Vector3(r * 0.62, cy - drop - 0.08, r * 0.62)],
				radial, -PI * 0.5 + 0.98, PI * 1.5 - 0.98),
				mats["hair"], Vector3(0, 0, r * 0.1))
			for side in [-1.0, 1.0]:
				_part(head, "SideLock", ellipsoid_mesh(
					Vector3(r * 0.2, drop * 0.58, r * 0.3), radial, rings),
					mats["hair"], Vector3(side * r * 0.97,
						cy - drop * 0.45, r * 0.18),
					Vector3(0.06, 0, side * 0.06), 1, lod)
			_hair_cards(head, mats, tier, r, cy,
				drop * 0.62, rng)
		"bun":
			_hair_cap(head, mats, tier, r, cy, 0.04)
			_part(head, "Bun", ellipsoid_mesh(
				Vector3.ONE * r * 0.6, radial, rings),
				mats["hair"], Vector3(0, cy + r * 1.2, r * 0.4))
			_part(head, "BunBand", torus_mesh(r * 0.4, 0.018,
				radial, maxi(rings / 2, 4)), mats["trim"],
				Vector3(0, cy + r * 1.02, r * 0.38),
				Vector3(0.7, 0, 0), 1, lod)
		"ponytail":
			_hair_cap(head, mats, tier, r, cy, 0.04)
			var segs := 5 + int(tier["detail"]) * 2
			for i in segs:
				var t := float(i) / float(segs - 1)
				_part(head, "Ponytail", ellipsoid_mesh(
					Vector3.ONE * r * lerpf(0.42, 0.16, t),
					radial, rings), mats["hair"],
					Vector3(sin(t * 2.2) * 0.03,
						cy + r * (0.95 - t * 2.6),
						r * (0.72 + t * 0.55)),
					Vector3.ZERO, 1, lod)
			_part(head, "HairTie", torus_mesh(r * 0.34, 0.02,
				radial, maxi(rings / 2, 4)), mats["trim"],
				Vector3(0, cy + r * 0.98, r * 0.7),
				Vector3(0.9, 0, 0), 1, lod)
		"braid":
			_hair_cap(head, mats, tier, r, cy, 0.04)
			var links := 6 + int(tier["detail"]) * 2
			for i in links:
				var t := float(i) / float(links - 1)
				_part(head, "BraidLink", ellipsoid_mesh(
					Vector3(r * 0.3, r * 0.24, r * 0.3)
						* lerpf(1.0, 0.55, t), radial, rings),
					mats["hair"], Vector3(
						r * 0.72 + (0.035 if i % 2 == 0 else -0.035),
						cy + r * (0.75 - t * 2.9),
						lerpf(r * 0.7, -r * 0.55, t)),
					Vector3(0, 0, 0.5 if i % 2 == 0 else -0.5),
					1, lod)


static func _build_facial_hair(head: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, r: float,
		cy: float, jaw_f: float) -> void:
	var style := str(d["hair"]["facial"])
	if style == "none":
		return
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var lod := float(tier["lod"])
	if style in ["mustache", "goatee", "beard", "full_beard"]:
		for side in [-1.0, 1.0]:
			_part(head, "Mustache", ellipsoid_mesh(
				Vector3(0.028, 0.008, 0.013), radial, rings),
				mats["facial"], Vector3(side * 0.034,
					cy - r * 0.44, -r * 0.86),
				Vector3(0, side * 0.35, side * -0.18))
	if style == "goatee":
		_part(head, "Goatee", lathe_mesh([
			Vector3(r * 0.3, cy - r * 0.62, r * 0.28),
			Vector3(r * 0.26, cy - r * 0.95, r * 0.24),
			Vector3(0.02, cy - r * 1.3, 0.02)], radial,
			-PI * 0.5 - 0.75, -PI * 0.5 + 0.75), mats["facial"])
	if style in ["stubble", "beard", "full_beard"]:
		var drop := 0.3 if style == "full_beard" else 0.12
		var mat: Material = mats["facial"]
		if style == "stubble":
			mat = make_material(color_of(d["hair"]["facial_color"]),
				{"roughness": 0.8, "alpha": 0.45}, tier)
		# Jaw clumps follow the face curve; no flat mask shell.
		# Under-shell first so clumps read as texture over a
		# continuous beard mass, never separate sausages.
		_part(head, "BeardChin", ellipsoid_mesh(
			Vector3(r * 0.52 * jaw_f, r * (0.3 + drop * 0.5),
			r * 0.24), radial, rings), mat,
			Vector3(0, cy - r * (0.82 + drop * 0.4), -r * 0.52))
		for side in [-1.0, 1.0]:
			_part(head, "BeardJaw", ellipsoid_mesh(
				Vector3(r * 0.27, r * 0.42, r * 0.4),
				radial, rings), mat,
				Vector3(side * r * 0.47 * jaw_f, cy - r * 0.62,
				-r * 0.24), Vector3(0, side * 0.35, -side * 0.25))
			_part(head, "Sideburn", ellipsoid_mesh(
				Vector3(r * 0.15, r * 0.4, r * 0.3),
				radial, rings), mat,
				Vector3(side * r * 0.74, cy - r * 0.28, -r * 0.08))

static func _build_hat(head: Node3D, d: Dictionary,
		mats: Dictionary, tier: Dictionary, r: float,
		cy: float) -> void:
	var radial := int(tier["radial"])
	var rings := int(tier["rings"])
	var lod := float(tier["lod"])
	match str(d["outfit"]["hat"]):
		"cap":
			_part(head, "Cap", lathe_mesh([
				Vector3(r * 1.04, cy + r * 0.42, r * 1.02),
				Vector3(r * 1.0, cy + r * 0.78, r * 0.98),
				Vector3(r * 0.6, cy + r * 1.06, r * 0.58),
				Vector3(0.02, cy + r * 1.14, 0.02)], radial),
				mats["primary"], Vector3(0, 0, r * 0.04))
			_part(head, "CapBrim", ellipsoid_mesh(
				Vector3(r * 0.72, 0.018, r * 0.62), radial, rings),
				mats["secondary"],
				Vector3(0, cy + r * 0.44, -r * 1.15),
				Vector3(-0.12, 0, 0))
		"hood":
			_part(head, "Hood", lathe_mesh([
				Vector3(r * 1.3, cy - r * 0.95, r * 1.24),
				Vector3(r * 1.24, cy - r * 0.25, r * 1.18),
				Vector3(r * 1.16, cy + r * 0.45, r * 1.1),
				Vector3(r * 0.86, cy + r * 1.02, r * 0.84),
				Vector3(r * 0.34, cy + r * 1.34, r * 0.4),
				Vector3(0.02, cy + r * 1.42, r * 0.3)], radial,
				-PI * 0.5 + 0.58, PI * 1.5 - 0.58),
				mats["primary"], Vector3(0, 0, r * 0.14))
			for side in [-1.0, 1.0]:
				_part(head, "HoodEdge", ellipsoid_mesh(
					Vector3(r * 0.09, r * 0.72, r * 0.12), radial, rings),
					mats["secondary"], Vector3(side * r * 0.98,
						cy + r * 0.05, -r * 0.52),
					Vector3(0.08, side * 0.35, side * 0.08), 1, lod)
		"wizard":
			_part(head, "WizardBrim", lathe_mesh([
				Vector3(r * 0.95, cy + r * 0.52, r * 0.93),
				Vector3(r * 1.42, cy + r * 0.48, r * 1.4),
				Vector3(r * 1.48, cy + r * 0.56, r * 1.46)], radial),
				mats["primary"])
			_part(head, "WizardCone", lathe_mesh([
				Vector3(r * 1.02, cy + r * 0.5, r * 1.0),
				Vector3(r * 0.82, cy + r * 1.3, r * 0.8),
				Vector3(r * 0.5, cy + r * 2.1, r * 0.48),
				Vector3(r * 0.22, cy + r * 2.75, r * 0.2),
				Vector3(0.015, cy + r * 3.15, 0.015)], radial),
				mats["primary"], Vector3(0, 0, r * 0.08),
				Vector3(0.14, 0, 0.1))
			_part(head, "WizardBand", torus_mesh(r * 1.0, 0.03,
				radial, maxi(rings / 2, 4)), mats["trim"],
				Vector3(0, cy + r * 0.68, r * 0.05),
				Vector3.ZERO, 1, lod)
		"circlet":
			_part(head, "Circlet", torus_mesh(r * 0.99, 0.02,
				radial, maxi(rings / 2, 4)), mats["trim"],
				Vector3(0, cy + r * 0.52, 0),
				Vector3(0.1, 0, 0), 0, lod)
			_part(head, "CircletGem", ellipsoid_mesh(
				Vector3(0.018, 0.028, 0.014), radial, rings),
				mats["glow"], Vector3(0, cy + r * 0.46, -r * 0.97),
				Vector3.ZERO, 1, lod)
		"helm":
			_part(head, "Helm", lathe_mesh([
				Vector3(r * 1.06, cy + r * 0.05, r * 1.04),
				Vector3(r * 1.08, cy + r * 0.5, r * 1.06),
				Vector3(r * 0.88, cy + r * 0.92, r * 0.86),
				Vector3(r * 0.45, cy + r * 1.14, r * 0.43),
				Vector3(0.02, cy + r * 1.2, 0.02)], radial,
				-PI * 0.5 + 0.85, PI * 1.5 - 0.85),
				mats["metal"], Vector3(0, 0, r * 0.05))
			_part(head, "HelmCrest", ellipsoid_mesh(
				Vector3(0.016, r * 0.3, r * 0.88), radial, rings),
				mats["secondary"], Vector3(0, cy + r * 1.18, 0),
				Vector3.ZERO, 1, lod)
			_part(head, "NoseGuard", ellipsoid_mesh(
				Vector3(0.011, r * 0.24, 0.01), radial, rings),
				mats["metal"], Vector3(0, cy - r * 0.05, -r * 0.99),
				Vector3.ZERO, 1, lod)
			_part(head, "HelmBrow", lathe_mesh([
				Vector3(r * 1.05, cy + r * 0.34, r * 1.03),
				Vector3(r * 1.08, cy + r * 0.58, r * 1.06)], radial,
				-PI * 0.5 - 1.05, -PI * 0.5 + 1.05), mats["metal"])
			for side in [-1.0, 1.0]:
				_part(head, "CheekGuard", ellipsoid_mesh(
					Vector3(r * 0.14, r * 0.36, r * 0.28), radial, rings),
					mats["metal"], Vector3(side * r * 0.92,
						cy - r * 0.18, -r * 0.28),
					Vector3(0, side * 0.35, 0), 1, lod)
		"bandana":
			_part(head, "Bandana", lathe_mesh([
				Vector3(r * 1.03, cy + r * 0.38, r * 1.01),
				Vector3(r * 1.0, cy + r * 0.72, r * 0.98),
				Vector3(r * 0.62, cy + r * 1.02, r * 0.6),
				Vector3(0.02, cy + r * 1.1, 0.02)], radial),
				mats["primary"], Vector3(0, 0, r * 0.05))
			_part(head, "BandanaKnot", ellipsoid_mesh(
				Vector3.ONE * 0.04, radial, rings), mats["trim"],
				Vector3(r * 0.85, cy + r * 0.5, r * 0.55),
				Vector3.ZERO, 1, lod)
		"crown":
			_part(head, "CrownBand", lathe_mesh([
				Vector3(r * 0.98, cy + r * 0.62, r * 0.96),
				Vector3(r * 1.0, cy + r * 0.95, r * 0.98)],
				radial), mats["trim"])
			var points := 6 + int(tier["detail"])
			for i in points:
				var a := TAU * float(i) / float(points)
				_part(head, "CrownPoint", lathe_mesh([
					Vector3(0.026, 0, 0.026),
					Vector3(0.009, 0.075, 0.009),
					Vector3(0.003, 0.105, 0.003)],
					maxi(radial / 3, 6)), mats["trim"],
					Vector3(cos(a) * r * 0.97, cy + r * 0.92,
						sin(a) * r * 0.95), Vector3.ZERO, 1, lod)
				_part(head, "CrownJewel", ellipsoid_mesh(
					Vector3.ONE * 0.02, radial, rings),
					mats["glow"], Vector3(cos(a) * r * 1.0,
						cy + r * 0.78, sin(a) * r * 0.98),
					Vector3.ZERO, 2, lod)


# ---- Pose, bounds, budget ----

static func apply_pose(character: Node3D, pose: String) -> void:
	var rig := character.get_node_or_null("Rig")
	if rig == null:
		return
	var angles := {"ArmL": Vector3(0, 0, -0.19),
		"ArmR": Vector3(0, 0, 0.19), "LegL": Vector3.ZERO,
		"LegR": Vector3.ZERO, "Head": Vector3.ZERO}
	match pose:
		"tpose":
			angles["ArmL"] = Vector3(0, 0, -PI / 2)
			angles["ArmR"] = Vector3(0, 0, PI / 2)
		"wave":
			angles["ArmR"] = Vector3(0, 0, 2.7)
			angles["Head"] = Vector3(0, 0.25, 0.08)
		"hero":
			angles["ArmL"] = Vector3(-0.5, 0, -0.55)
			angles["ArmR"] = Vector3(0.35, 0, 0.4)
			angles["LegL"] = Vector3(-0.28, 0, 0.05)
			angles["LegR"] = Vector3(0.22, 0, -0.05)
			angles["Head"] = Vector3(-0.08, 0.3, 0)
		"run":
			angles["ArmL"] = Vector3(-0.9, 0, -0.2)
			angles["ArmR"] = Vector3(0.9, 0, 0.2)
			angles["LegL"] = Vector3(0.85, 0, 0)
			angles["LegR"] = Vector3(-0.7, 0, 0)
			angles["Head"] = Vector3(0.14, 0, 0)
	for joint_name in angles:
		var joint := rig.get_node_or_null(joint_name)
		if joint:
			joint.rotation = angles[joint_name]


static func bounds(character: Node3D) -> AABB:
	var result := AABB()
	var first := true
	var stack: Array = [[character, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var node: Node = entry[0]
		var xf: Transform3D = entry[1]
		if node is Node3D and node != character:
			xf = xf * (node as Node3D).transform
		elif node == character:
			xf = (node as Node3D).transform
		if node is MeshInstance3D:
			var aabb: AABB = xf * (node as MeshInstance3D).get_aabb()
			result = aabb if first else result.merge(aabb)
			first = false
		for child in node.get_children():
			stack.append([child, xf])
	return result


## Honest budget: builds off-tree and counts what is really there.
static func estimate(raw: Dictionary,
		tier_name := "high") -> Dictionary:
	var character := build(raw, tier_name)
	var nodes := 0
	var meshes := 0
	var triangles := 0
	var materials := {}
	var stack: Array = [character]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		nodes += 1
		if node is MeshInstance3D:
			meshes += 1
			var mi := node as MeshInstance3D
			if mi.material_override:
				materials[mi.material_override.get_instance_id()] \
					= true
			if mi.mesh:
				for s in mi.mesh.get_surface_count():
					var arrays := mi.mesh.surface_get_arrays(s)
					var idx: PackedInt32Array = \
						arrays[Mesh.ARRAY_INDEX]
					triangles += idx.size() / 3
		for child in node.get_children():
			stack.append(child)
	var tier := quality_settings(tier_name)
	var out := {"quality": tier_name, "nodes": nodes,
		"mesh_instances": meshes, "triangles": triangles,
		"materials": materials.size(),
		"shadow_size": int(tier["shadow"]),
		"texture_size": int(tier["texture"]),
		"hair_cards": int(tier["hair_cards"]),
		"lod_distance": float(tier["lod"]),
		"bounds": bounds(character)}
	character.free()
	return out


static func estimate_all(raw: Dictionary) -> Dictionary:
	var out := {}
	for q in QUALITIES:
		out[q] = estimate(raw, q)
	return out


# ---- Studio preview ----

## Turntable studio: key/fill/rim lights, backdrop disc, camera.
## Shadow size follows the quality tier (max really is 8192).
static func build_studio(tier_name := "high") -> Node3D:
	var tier := quality_settings(tier_name)
	var studio := Node3D.new()
	studio.name = "Studio"
	var radial := int(tier["radial"])
	var floor_mat := make_material(Color(0.16, 0.17, 0.2),
		{"roughness": 0.35, "clearcoat": 0.6, "metallic": 0.2},
		tier)
	_part(studio, "Stage", lathe_mesh([
		Vector3(0.02, -0.06, 0.02), Vector3(1.15, -0.06, 1.15),
		Vector3(1.25, 0.0, 1.25), Vector3(1.18, 0.02, 1.18)],
		radial), floor_mat)
	var ring := _part(studio, "StageRing", torus_mesh(1.18, 0.018,
		radial, 8), make_material(Color(0.3, 0.8, 0.95),
			{"emissive": Color(0.3, 0.8, 0.95),
				"emissive_energy": 1.8}, tier),
		Vector3(0, 0.02, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.035, 0.045, 0.07)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.52, 0.6, 0.74)
	environment.ambient_light_energy = 0.38
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	studio.add_child(env)
	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.rotation_degrees = Vector3(-48, -150, 0)
	key.light_energy = 0.9
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	studio.add_child(key)
	var fill := OmniLight3D.new()
	fill.name = "FillLight"
	fill.position = Vector3(-2.4, 1.8, -2.2)
	fill.light_color = Color(0.75, 0.85, 1.0)
	fill.light_energy = 0.3
	fill.omni_range = 8.0
	studio.add_child(fill)
	var rim := SpotLight3D.new()
	rim.name = "RimLight"
	rim.position = Vector3(1.8, 2.6, 2.6)
	rim.rotation_degrees = Vector3(-35, 145, 0)
	rim.light_color = Color(1.0, 0.85, 0.65)
	rim.light_energy = 0.8
	rim.spot_range = 9.0
	rim.shadow_enabled = int(tier["detail"]) >= 3
	studio.add_child(rim)
	studio.set_meta("shadow_size", int(tier["shadow"]))
	var cam := Camera3D.new()
	cam.name = "StudioCamera"
	cam.position = Vector3(0.55, 1.45, -3.4)
	cam.look_at_from_position(cam.position, Vector3(0, 0.95, 0))
	cam.fov = 42.0
	studio.add_child(cam)
	return studio


# ---- Instance: preview + panel, player or dev mode ----

static func install(parent: Node,
		config: Dictionary = {}) -> CharacterCreator:
	var creator := CharacterCreator.new()
	creator.name = "CharacterCreator"
	creator.mode = str(config.get("mode", "player"))
	creator.quality = str(config.get("quality", "high"))
	creator.turntable = bool(config.get("turntable", true))
	creator.data = normalize(config.get("data", default_data()))
	parent.add_child(creator)
	creator._rebuild()
	if bool(config.get("panel", true)):
		creator._build_panel()
	return creator


func _rebuild() -> void:
	if _studio:
		_studio.queue_free()
	_studio = build_studio(quality)
	add_child(_studio)
	_preview = build(data, quality)
	_preview.position.y = 0.02
	add_child(_preview)
	apply_pose(_preview, _pose)


## One outfit colour everywhere: primary, secondary
## and trim take the same hex (a uniform, a team
## colour, a dye). Hex is normalized (leading # and
## case folded); junk hex is refused and changes
## nothing. A missing/junk outfit section is rebuilt
## instead of crashing. True when applied.
static func apply_outfit_color(d: Dictionary, hex: String) -> bool:
	if not _is_hex(hex):
		return false
	if not (d.get("outfit") is Dictionary):
		d["outfit"] = {}
	var clean := _hex(hex, "888888")
	d["outfit"]["primary"] = clean
	d["outfit"]["secondary"] = clean
	d["outfit"]["trim"] = clean
	return true


## Accessory colour: trims and capes, separate from
## the outfit colour. Rides outfit.trim in the data,
## so it persists with the person. Same hex rules
## as apply_outfit_color.
static func apply_accessory_color(d: Dictionary, hex: String) -> bool:
	if not _is_hex(hex):
		return false
	if not (d.get("outfit") is Dictionary):
		d["outfit"] = {}
	d["outfit"]["trim"] = _hex(hex, "888888")
	return true
func set_data(raw: Dictionary) -> void:
	data = normalize(raw)
	_rebuild()
	changed.emit(data.duplicate(true))


func set_quality(tier_name: String) -> void:
	if tier_name in QUALITIES:
		quality = tier_name
		_rebuild()


func set_pose(pose: String) -> void:
	if pose in POSES:
		_pose = pose
		if _preview:
			apply_pose(_preview, pose)


func randomize_character(seed_value: int) -> void:
	set_data(random_data(seed_value))


func apply_preset(preset: String) -> void:
	set_data(preset_data(preset))


func confirm() -> String:
	var code := encode_code(data)
	confirmed.emit(data.duplicate(true), code)
	return code


func _process(delta: float) -> void:
	_time += delta
	if turntable and _preview:
		_preview.rotation.y += delta * 0.55
	if animate_preview and _preview and _pose == "idle":
		var rig := _preview.get_node_or_null("Rig")
		if rig:
			var breathe := sin(_time * 1.7) * 0.03
			for joint_name in ["ArmL", "ArmR"]:
				var joint := rig.get_node_or_null(joint_name)
				if joint:
					joint.rotation.x = breathe \
						* (1.0 if joint_name == "ArmL" else -1.0)
			var head := rig.get_node_or_null("Head")
			if head:
				head.rotation.y = sin(_time * 0.45) * 0.16


## GameConfig knobs, duck-typed like the other QoL addons.
func attach_to_game_config(cfg: Variant) -> bool:
	if cfg == null or not cfg.has_method("define"):
		return false
	var ok := true
	ok = bool(cfg.define({"id": "character_creator.quality",
		"type": "enum", "options": QUALITIES, "default": quality,
		"label": "Character quality", "section": "Graphics",
		"on_apply": func(v: Variant) -> void:
			set_quality(str(v))})) and ok
	ok = bool(cfg.define({"id": "character_creator.turntable",
		"type": "bool", "default": turntable,
		"label": "Creator turntable", "section": "Graphics",
		"on_apply": func(v: Variant) -> void:
			turntable = bool(v)})) and ok
	return ok


func _build_panel() -> void:
	var kit = UiKitScript.new({"preset": "dark"})
	var layer := CanvasLayer.new()
	layer.name = "CreatorUI"
	add_child(layer)
	var panel: PanelContainer = kit.panel()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	# Anchor right means offsets run negative into the screen;
	# zero offsets parked the whole panel offscreen (round 2
	# phone renders: studio only, no panel, both orientations).
	panel.offset_left = -396.0
	panel.offset_right = -16.0
	panel.offset_top = -300.0
	panel.offset_bottom = 300.0
	panel.custom_minimum_size = Vector2(340, 0)
	# Portrait phones get a bottom sheet so the character
	# stays visible above the panel instead of behind it.
	var view := get_viewport().get_visible_rect().size \
		if is_inside_tree() else Vector2(1280, 720)
	if view.y > view.x:
		panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		panel.offset_left = 16.0
		panel.offset_right = -16.0
		panel.offset_top = -560.0
		panel.offset_bottom = -16.0
	layer.add_child(panel)
	var col: VBoxContainer = kit.column()
	panel.add_child(col)
	col.add_child(kit.label("Create your character",
		{"kind": "title"}))
	var scroll_content: VBoxContainer = kit.column()
	var scroll: Control = kit.scroll_area(scroll_content)
	scroll.custom_minimum_size = Vector2(320, 420)
	col.add_child(scroll)
	# Proportion sliders.
	for key in ["height", "build", "shoulder", "hip", "limb",
			"head", "jaw"]:
		var r: Array = PROP_RANGES[key]
		var slider_row: HBoxContainer = kit.slider({
			"label": key.capitalize(), "min": r[0], "max": r[1],
			"step": 0.01, "value": float(data["body"][key]),
			"id": "prop_" + key,
			"on_changed": func(v: float) -> void:
				data["body"][key] = v
				_rebuild()
				changed.emit(data.duplicate(true))})
		# Slider labels keep their width; autowrap stacked
		# them one letter per line at panel width.
		var slider_label := slider_row.get_child(0) as Label
		if slider_label:
			slider_label.custom_minimum_size.x = 96.0
			slider_label.autowrap_mode = \
				TextServer.AUTOWRAP_OFF
			slider_label.size_flags_vertical = \
				Control.SIZE_SHRINK_CENTER
		var slider_ctl := slider_row.get_meta("slider") as Control
		if slider_ctl:
			slider_ctl.custom_minimum_size.x = 120.0
			slider_ctl.size_flags_vertical = \
				Control.SIZE_SHRINK_CENTER
		var value_ctl := slider_row.get_meta("value_label") as Control
		if value_ctl:
			value_ctl.custom_minimum_size.x = 46.0
			value_ctl.size_flags_vertical = \
				Control.SIZE_SHRINK_CENTER
		scroll_content.add_child(slider_row)
	# Style dropdowns.
	var dropdowns := [
		["Hair", "hair", "style", HAIR_STYLES],
		["Facial hair", "hair", "facial", FACIAL_STYLES],
		["Top", "outfit", "top", TOPS],
		["Bottom", "outfit", "bottom", BOTTOMS],
		["Shoes", "outfit", "shoes", SHOES],
		["Hat", "outfit", "hat", HATS],
		["Pattern", "outfit", "pattern", PATTERNS],
		["Quality", "", "quality", QUALITIES],
		["Pose", "", "pose", POSES],
	]
	for spec in dropdowns:
		var row: HBoxContainer = kit.row()
		row.add_child(kit.label(spec[0]))
		var options: Array = spec[3]
		var current := quality if spec[2] == "quality" else \
			_pose if spec[2] == "pose" else \
			str(data[spec[1]][spec[2]])
		var dd: OptionButton = kit.dropdown(options,
			{"value": options.find(current)})
		dd.item_selected.connect(
			func(index: int) -> void:
				var value := str(options[index])
				if spec[2] == "quality":
					set_quality(value)
				elif spec[2] == "pose":
					set_pose(value)
				else:
					data[spec[1]][spec[2]] = value
					_rebuild()
					changed.emit(data.duplicate(true)))
		row.add_child(dd)
		scroll_content.add_child(row)
	# Colour swatches: skin, hair, outfit primary.
	for spec in [["Skin", "skin", "tone", SKIN_TONES],
			["Hair colour", "hair", "color", HAIR_COLORS],
			["Outfit", "outfit", "primary",
				["3d5a99", "6b1e2e", "3d5c3a", "4a2e7a",
					"7a5c2e", "2e2e36", "ece5d4", "c94f2e"]]]:
		scroll_content.add_child(kit.label(spec[0],
			{"muted": true}))
		# Swatches wrap: one row of 14 hair colours forced the
		# scroll content wider than the panel and clipped sliders.
		var swatches := GridContainer.new()
		swatches.columns = 7
		swatches.add_theme_constant_override("h_separation", 6)
		swatches.add_theme_constant_override("v_separation", 6)
		for hex in spec[3]:
			var swatch: Button = kit.button("",
				{"id": "sw_" + hex})
			swatch.custom_minimum_size = Vector2(30, 30)
			var style := StyleBoxFlat.new()
			style.bg_color = color_of(hex)
			style.corner_radius_top_left = 8
			style.corner_radius_top_right = 8
			style.corner_radius_bottom_left = 8
			style.corner_radius_bottom_right = 8
			swatch.add_theme_stylebox_override("normal", style)
			swatch.pressed.connect(func() -> void:
				data[spec[1]][spec[2]] = hex
				if spec[2] == "color":
					data["hair"]["facial_color"] = hex
				_rebuild()
				changed.emit(data.duplicate(true)))
			swatches.add_child(swatch)
		scroll_content.add_child(swatches)
	# Toggles.
	for spec in [["Cape", "outfit", "cape"],
			["Backpack", "outfit", "backpack"],
			["Gloves", "outfit", "gloves"],
			["Scarf", "accessory", "scarf"],
			["Necklace", "accessory", "necklace"],
			["Glasses", "accessory", "glasses"]]:
		var tog: CheckBox = kit.toggle(spec[0],
			{"value": bool(data[spec[1]][spec[2]])})
		tog.toggled.connect(func(on: bool) -> void:
			data[spec[1]][spec[2]] = on
			_rebuild()
			changed.emit(data.duplicate(true)))
		scroll_content.add_child(tog)
	# Actions.
	var actions: HBoxContainer = kit.row()
	actions.add_child(kit.button("Randomize", {
		"on_pressed": func() -> void:
			randomize_character(randi())}))
	actions.add_child(kit.button("Copy code", {
		"on_pressed": func() -> void:
			DisplayServer.clipboard_set(encode_code(data))}))
	actions.add_child(kit.button("Confirm",
		{"variant": "primary",
			"on_pressed": func() -> void: confirm()}))
	col.add_child(actions)
	if mode == "dev":
		var est := estimate(data, quality)
		col.add_child(kit.label(
			"dev: %s tris, %d nodes, %d mats, shadow %d" % [
				est["triangles"], est["nodes"],
				est["materials"], est["shadow_size"]],
			{"muted": true}))
	_panel = panel
