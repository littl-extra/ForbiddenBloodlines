extends RefCounted
## Live consumers for Settings rows. Every row drives
## something real: sensitivity pans and pinches cameras,
## camera distance offsets default zoom, quality pins
## texture tier, reduce motion flattens UI motion and
## caps weather air, music volume gains the pulse and
## ambience tones (the Music bus has no players; tones
## render through UiSound, so gain is the consumer).

const SettingsRes = preload("res://addons/save/settings.gd")

static var _cached: Resource


static func res() -> Resource:
	if _cached == null:
		_cached = SettingsRes.new()
		_cached.load_settings()
	return _cached


static func refresh() -> void:
	_cached = null


## Adopt the panel's own resource as the live truth, so a
## row previewed mid-drag is what every consumer reads
## before Save/Close writes it. One resource, no drift
## between the panel and the cache.
static func adopt(resource: Resource) -> void:
	if resource != null:
		_cached = resource


static func sensitivity() -> float:
	return clampf(float(res().sensitivity), 0.2, 3.0)


static func camera_factor_for(distance: float) -> float:
	if not is_finite(distance):
		return 1.0
	# Clamp to the slider's own endpoints (6..30, default
	# 9 identity): the old 2.0 ceiling saturated at 18, so
	# the top half of the Camera distance row was dead
	# travel that moved nothing on any camera.
	return clampf(distance / 9.0, 6.0 / 9.0, 30.0 / 9.0)


static func camera_factor() -> float:
	return camera_factor_for(float(res().camera_distance))


## Pure: a scene's own zoom under the Camera distance
## row. Applied in _apply_camera, never baked into the
## scene zoom, so editing the row in battle pause moves
## the fight camera on close (farm already read it live;
## map and fight only read it at scene entry).
static func zoom_for(base_zoom: float,
		distance: float) -> float:
	return base_zoom * camera_factor_for(distance)


static func effective_zoom(base_zoom: float) -> float:
	return zoom_for(base_zoom, float(res().camera_distance))


static func reduce_motion() -> bool:
	return bool(res().reduce_motion)


## Pure: music slider to tone gain. The authored tables
## were tuned at the default slider, so default reads
## exactly 1, zero is silence, full is louder, never a
## surprise quieting for players who never touched it.
static func music_gain_for(volume: float) -> float:
	if not is_finite(volume):
		return 1.0
	var authored := float(SettingsRes.DEFAULTS["music_volume"])
	return clampf(volume, 0.0, 1.0) / authored


static func music_gain() -> float:
	return music_gain_for(float(res().music_volume))


## Pure: pinch factor scaled by sensitivity. Sensitivity
## 1 is the raw gesture; the exponent keeps zoom-in and
## zoom-out symmetric, so no drift accumulates.
static func pinch_factor_for(factor: float,
		sens: float) -> float:
	if not is_finite(factor) or factor <= 0.0:
		return 1.0
	return pow(factor, clampf(sens, 0.2, 3.0))


static func pinch_factor(factor: float) -> float:
	return pinch_factor_for(factor, sensitivity())


## Pure: mouse wheel zoom step under sensitivity. Farm
## wheel already paid the row; map and fight wheel paid
## a flat 0.9/1.1, so the row was dead there. Authored
## step is exact at sensitivity 1, symmetric both ways:
## zoom divides by this, like pinch.
static func wheel_factor_for(up: bool, sens: float) -> float:
	return pinch_factor_for(1.0 / 0.9 if up else 1.0 / 1.1,
		sens)


static func wheel_factor(up: bool) -> float:
	return wheel_factor_for(up, sensitivity())


## Pure: card swipe turn under sensitivity. Farm, map,
## and fight drags all paid the row; the roster card
## swipe paid a flat 0.012, so the row was dead there.
## Authored rate exact at sensitivity 1, junk is still.
static func drag_turn_for(relative_x: float,
		sens: float) -> float:
	if not is_finite(relative_x) or not is_finite(sens):
		return 0.0
	return relative_x * 0.012 * clampf(sens, 0.2, 3.0)


static func drag_turn(relative_x: float) -> float:
	return drag_turn_for(relative_x, sensitivity())


## Pure: reduce motion caps air at reduced. Air off and
## reduced stay as chosen; only full motion is capped.
static func air_mode_for(mode: String,
		reduce: bool) -> String:
	if reduce and mode == "full":
		return "reduced"
	return mode


## Pure: the Air row's plain word. Reduce motion caps
## Full at Reduced, so a label reading only the saved
## mode lied: Air: Full while the air ran reduced, and
## the first press (Full to Reduced) changed nothing
## the player could see. Capped Full names its cap;
## every other state reads its effective mode.
static func air_word_for(mode: String, reduce: bool) -> String:
	if reduce and mode == "full":
		return "Air: Reduced (Reduce motion)"
	return "Air: " + air_mode_for(mode, reduce).capitalize()


static func quality_name() -> String:
	return ["best", "ultra", "maximum"][clampi(int(res().quality), 0, 2)]


## Pure: Quality row to character_creator tier for the
## player body. The avatar built at a hardcoded medium,
## so the row moved every creature's skin and never
## touched you. Default row (ultra) keeps medium exact,
## the body already shipped; one step down and one up.
## Creator ultra/max stay preview candy, never shipped.
static func creator_tier_for(quality: int) -> String:
	return ["low", "medium", "high"][clampi(quality, 0, 2)]


static func creator_tier() -> String:
	return creator_tier_for(int(res().quality))
