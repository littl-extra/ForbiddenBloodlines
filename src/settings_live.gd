extends RefCounted
## Live consumers for Settings rows. Every row drives
## something real: sensitivity pans cameras, camera
## distance offsets default zoom, quality pins texture
## tier, reduce motion flattens UI motion.

const SettingsRes = preload("res://addons/save/settings.gd")

static var _cached: Resource


static func res() -> Resource:
	if _cached == null:
		_cached = SettingsRes.new()
		_cached.load_settings()
	return _cached


static func refresh() -> void:
	_cached = null


static func sensitivity() -> float:
	return clampf(float(res().sensitivity), 0.2, 3.0)


static func camera_factor() -> float:
	return clampf(float(res().camera_distance) / 9.0, 0.5, 2.0)


static func reduce_motion() -> bool:
	return bool(res().reduce_motion)


static func quality_name() -> String:
	return ["best", "ultra", "maximum"][clampi(int(res().quality), 0, 2)]
