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
## UiSound, and UiSound asks gain() here. One gate, so
## mute means every scene, not the scene you muted in.

const AtomicJson = preload("res://addons/atomic_json/atomic_json.gd")
const SaveClean = preload("res://addons/save_clean/save_clean.gd")

const PATH := "user://forbidden_bloodlines_settings.json"
const DEFAULT_VOLUME := 1.0

var volume := DEFAULT_VOLUME
var muted := false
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
	}


## Pure: the one multiplier every tone pays. Muted and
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


func to_dict() -> Dictionary:
	return {"volume": volume, "muted": muted}


## PauseToolkit calls this before every open, so the
## panel shows saved values, never stale defaults.
func load_settings() -> void:
	var values := clean(AtomicJson.read(path))
	volume = float(values["volume"])
	muted = bool(values["muted"])


func save_settings() -> bool:
	return AtomicJson.write(path, to_dict())


## Setters clamp, persist, and report whether the write
## landed. The panel previews only on a landed change.
func set_volume(value: float) -> bool:
	volume = clampf(value, 0.0, 1.0) if is_finite(value) \
		else DEFAULT_VOLUME
	return save_settings()


func set_muted(value: bool) -> bool:
	muted = value
	return save_settings()
