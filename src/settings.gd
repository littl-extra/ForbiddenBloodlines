extends Resource
## Player settings, kept apart from the empire save on
## purpose: starting a new empire must never unmute the
## phone. One small file, written through atomic_json and
## read through save_clean like every other save seam, so
## a torn or hand-edited file reads as defaults, never as
## a crash or a stuck silence nobody chose.
##
## Sound is the first setting because the game found its
## voice before it found a volume knob: clicks, part
## tones, battle pulse, farm and lab ambience all ask
## UiSound. Volume here is the SFX slider's cache;
## music pays its own slider in UiSound, and mute here
## still means every scene, not the scene you muted in.

const AtomicJson = preload("res://addons/atomic_json/atomic_json.gd")
const SaveClean = preload("res://addons/save_clean/save_clean.gd")

const PATH := "user://forbidden_bloodlines_settings.json"
const DEFAULT_VOLUME := 1.0

var volume := DEFAULT_VOLUME
var muted := false
## Weather air presentation: full, reduced, or off. Air is
## never rules, so this lives with preferences, not the save.
var weather_air := "full"
## Battle big beats and confirmed marches buzz the phone.
## Sound Off never silenced that; vibration is its own
## door, default on like the shipped buzz.
var vibration := true
## Where this instance persists. Tests point it at a
## scratch file; the game never moves it.
var path := PATH


## Pure: junk in, honest settings out. Volume clamps to
## 0..1, a non-number reads as full, muted is a real bool
## or false (1 and "true" are junk, not truth).
static func clean(raw: Dictionary) -> Dictionary:
	return {
		"volume": clampf(SaveClean.number(
			raw.get("volume"), DEFAULT_VOLUME), 0.0, 1.0),
		"muted": SaveClean.bool_field(raw, "muted", false),
		"weather_air": clean_weather_air(
			raw.get("weather_air")),
		"vibration": SaveClean.bool_field(
			raw, "vibration", true),
	}


## Pure: air mode junk reads full, the authored default.
static func clean_weather_air(raw) -> String:
	var mode := String(raw).strip_edges().to_lower() \
		if raw is String else ""
	return mode if mode in ["full", "reduced", "off"] \
		else "full"


## Pure: the multiplier an effects tone pays. Muted and
## zero volume are the same silence.
static func gain_for(vol: float, is_muted: bool) -> float:
	if is_muted or not is_finite(vol):
		return 0.0
	return clampf(vol, 0.0, 1.0)


func gain() -> float:
	return gain_for(volume, muted)


## Words for the panel, so the button never lies about
## the state it is showing.
func sound_word() -> String:
	if muted:
		return "Sound: off"
	return "Sound: %d%%" % int(round(volume * 100.0))


func weather_word() -> String:
	return "Air: " + weather_air.capitalize()


func to_dict() -> Dictionary:
	return {"volume": volume, "muted": muted,
		"weather_air": weather_air,
		"vibration": vibration}


## PauseToolkit calls this before every open, so the
## panel shows saved values, never stale defaults.
func load_settings() -> void:
	var values := clean(AtomicJson.read(path))
	volume = float(values["volume"])
	muted = bool(values["muted"])
	weather_air = String(values["weather_air"])
	vibration = bool(values["vibration"])


func save_settings() -> bool:
	return AtomicJson.write(path, to_dict())


## Live cache only, no write: the panel preview moves
## gain while the player chooses, and Save/Close own
## persistence through save_settings like every row.
## Persisting here wrote the file on every drag tick
## and let SFX alone survive an app kill mid-preview
## while every other row reverted.
func set_volume_live(value: float) -> void:
	volume = clampf(value, 0.0, 1.0) if is_finite(value) \
		else DEFAULT_VOLUME


## Setters clamp, persist, and report whether the write
## landed. The panel previews only on a landed change.
func set_volume(value: float) -> bool:
	set_volume_live(value)
	return save_settings()


func set_muted(value: bool) -> bool:
	muted = value
	return save_settings()


func set_vibration(value: bool) -> bool:
	vibration = value
	return save_settings()


## Reset to Defaults covers the extra rows too: air back
## to full, mute lifted, vibration back on, persisted
## at once. Volume is not
## touched here; the SFX row owns it and the panel's
## applied callback syncs it from the reset resource.
func reset_extras() -> bool:
	weather_air = "full"
	muted = false
	vibration = true
	return save_settings()


## Cycle full to reduced to off and back, persist at once.
## The panel refreshes live air on the press; scenes that
## read the saved mode rebuild under the new word.
func cycle_weather_air() -> bool:
	var order := ["full", "reduced", "off"]
	var next := (order.find(weather_air) + 1) % order.size()
	weather_air = order[next]
	return save_settings()
