extends RefCounted
## Art quality audit as data + pure helpers: tier costs measured
## 2026-12-15 (tests/art_audit.gd contact sheets + detail metric,
## tests/art_shot.gd in-game screenshot under xvfb), and the
## highest-feasible-phone recommendation for schema to wire.
##
## Measured on VM, all 17 kinds synchronous warm, stone detail =
## mean neighbour difference:
##   normal 128px 335ms detail 0.0283
##   best   256px 1176ms detail 0.0524
##   ultra  512px 15183ms detail 0.0530
##   maximum 1024px hot-loads behind ultra stand-in, never blocks
## Detail saturates at best; ultra/maximum buy resolution at
## grazing angles and close-ups, not new pattern. Memory all
## kinds + normals + mipmaps: 1.7 / 6.8 / 27 / 108 MB.
##
## Screenshot verify (ultra, act 1): brick/stone structures,
## grass ground with paths, trees, shrine read clean; ground
## texture is subtle at distance by design. Contact sheets:
## every kind tiles, patterns distinct, no flat/blank kind.
##
## GAP: shipped default is best textures + best platform +
## best weapons (main.gd pins). Ultra dressing (scatter 150 vs
## 90ish, extra structure detail) and ultra textures never show
## without --texture-quality, and that arg only flips textures,
## not platform/weapon tiers. Sexy-by-default needs all three.
## FARM TOO: farm.gd, farm_visuals.gd, farm_season_decor.gd,
## farm_upgrade_visuals.gd, farm_markers.gd each pin
## set_quality("best") on entry (16 pins across game/), so the
## farm overrides even an ultra arg back to best. Farm screenshot
## verify (night storm): pond, fenced plots, trees read; ground
## is flat dark grass at night, texture invisible. Matches and
## farm share one fix: one quality setting read everywhere,
## no per-file pins.

const Textures := preload("res://addons/skins/textures.gd")

const TIERS := {
	"normal": {"size": 128, "memory_mb": 1.7, "warm_ms_vm": 335,
		"detail": 0.0283},
	"best": {"size": 256, "memory_mb": 6.8, "warm_ms_vm": 1176,
		"detail": 0.0524},
	"ultra": {"size": 512, "memory_mb": 27.0, "warm_ms_vm": 15183,
		"detail": 0.0530},
	"maximum": {"size": 1024, "memory_mb": 108.0, "warm_ms_vm": -1,
		"detail": 0.0530},
}
const TIER_ORDER := ["normal", "best", "ultra", "maximum"]
## Phone budget: texture memory ceiling for default tier.
## 27 MB ultra is fine on S21+ class; 108 MB maximum plus scene
## is opt-in territory, and its cold generation is minutes-class
## single-threaded, which is why it hot-loads behind ultra.
const PHONE_DEFAULT_BUDGET_MB := 40.0
const RECOMMENDED := {"textures": "ultra", "platform": "ultra",
	"weapons": "ultra", "opt_in": "maximum"}

static func tier_size(tier: String) -> int:
	match tier:
		"best":
			return Textures.SIZE_BEST
		"ultra":
			return Textures.SIZE_ULTRA
		"maximum":
			return Textures.SIZE_MAXIMUM
	return Textures.SIZE

## Highest tier whose memory fits a budget.
static func highest_feasible(budget_mb: float) -> String:
	var best := "normal"
	for tier in TIER_ORDER:
		if float(TIERS[tier]["memory_mb"]) <= budget_mb:
			best = tier
	return best

static func phone_default() -> String:
	return highest_feasible(PHONE_DEFAULT_BUDGET_MB)

## Memory if every tier up to `tier` is held (cache keyed by
## quality; release_stale keeps current + ultra only).
static func held_memory_mb(tier: String) -> float:
	if tier == "maximum":
		return float(TIERS["maximum"]["memory_mb"]) \
			+ float(TIERS["ultra"]["memory_mb"])
	return float(TIERS.get(tier, TIERS["normal"])["memory_mb"])
