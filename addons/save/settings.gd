extends Resource
const AtomicJson := preload("res://addons/save/atomic_json.gd")
## Player settings, persisted to user://settings.json. A corrupt
## or missing file makes load_settings() return false and leaves
## current values untouched; defaults only hold on a fresh resource
## nobody changed. Every field is validated on load and on save:
## a hand-edited or future settings file with out-of-range or
## wrong-typed values clamps to the slider contract instead of
## spinning the camera or breaking the quality tier. DEFAULTS is
## the single source reset() and validation fall back to.

const PATH := "user://settings.json"
const DEFAULTS := {
	"sfx_volume": 0.8, "music_volume": 0.6, "sensitivity": 1.0,
	"quality": 1, "reduce_motion": false, "camera_distance": 9.0,
	"locale": "en", "difficulty": 1, "lobby_stages": 5,
	"ui_scheme": 0, "frame_cap": 30,
}
const LOCALES := ["en", "es"]

@export var sfx_volume := 0.8
@export var music_volume := 0.6
@export var sensitivity := 1.0
@export var quality := 1  ## 0 best, 1 ultra, 2 maximum (SettingsUI order)
@export var reduce_motion := false
@export var camera_distance := 9.0  ## pinned match zoom default  ## orbit camera distance; 0.3 is first person
@export var locale := "en"
@export var difficulty := 1  ## 0 Easy to 4 Nightmare; see addons/difficulty/difficulty.gd
@export var lobby_stages := 5  ## lobby match length: 5, 10, or 25 stages
@export var ui_scheme := 0  ## 0 default, 1 high contrast, 2 warm, 3 cool
@export var frame_cap := 30  ## 30, 60, or 0 = Max (uncapped); Micheal plays 30
var ui_layout := {}  ## element name -> {x, y, scale} fractions of viewport

var last_error := ""

## Restore every setting to its default, and save it.
func reset() -> void:
	sfx_volume = float(DEFAULTS["sfx_volume"])
	music_volume = float(DEFAULTS["music_volume"])
	sensitivity = float(DEFAULTS["sensitivity"])
	quality = int(DEFAULTS["quality"])
	reduce_motion = bool(DEFAULTS["reduce_motion"])
	camera_distance = float(DEFAULTS["camera_distance"])
	locale = str(DEFAULTS["locale"])
	difficulty = int(DEFAULTS["difficulty"])
	lobby_stages = int(DEFAULTS["lobby_stages"])
	ui_scheme = int(DEFAULTS["ui_scheme"])
	frame_cap = int(DEFAULTS["frame_cap"])
	ui_layout = {}
	save()

## Numeric field or fallback: JSON numbers only. A wrong-typed
## value (dict, array, string) or NaN never reaches float(),
## which would error or poison every consumer downstream.
static func _num(value: Variant, fallback: float) -> float:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] \
			and not is_nan(float(value)):
		return float(value)
	return fallback

## Clamp every field to the contract its consumer assumes
## (SettingsUI slider ranges, quality tiers, offered locales).
func validate() -> void:
	sfx_volume = clampf(_num(sfx_volume,
		float(DEFAULTS["sfx_volume"])), 0.0, 1.0)
	music_volume = clampf(_num(music_volume,
		float(DEFAULTS["music_volume"])), 0.0, 1.0)
	sensitivity = clampf(_num(sensitivity,
		float(DEFAULTS["sensitivity"])), 0.25, 2.0)
	quality = clampi(int(_num(quality,
		float(DEFAULTS["quality"]))), 0, 2)
	camera_distance = clampf(_num(camera_distance,
		float(DEFAULTS["camera_distance"])), 6.0, 30.0)
	if locale not in LOCALES:
		locale = str(DEFAULTS["locale"])
	difficulty = clampi(int(_num(difficulty,
		float(DEFAULTS["difficulty"]))), 0, 4)
	if lobby_stages not in [5, 10, 25]:
		lobby_stages = int(DEFAULTS["lobby_stages"])
	ui_scheme = clampi(int(_num(ui_scheme,
		float(DEFAULTS["ui_scheme"]))), 0, 3)
	if frame_cap not in [30, 60, 0]:
		frame_cap = int(DEFAULTS["frame_cap"])
	if not ui_layout is Dictionary:
		ui_layout = {}

func save(path: String = PATH) -> bool:
	validate()
	var data := {
		"sfx_volume": sfx_volume,
		"music_volume": music_volume,
		"sensitivity": sensitivity,
		"quality": quality,
		"reduce_motion": reduce_motion,
		"camera_distance": camera_distance,
		"locale": locale,
		"difficulty": difficulty,
		"lobby_stages": lobby_stages,
		"ui_scheme": ui_scheme,
		"frame_cap": frame_cap,
		"ui_layout": ui_layout,
	}
	if not AtomicJson.write(path, data):
		last_error = "cannot write " + path
		return false
	return true

func load_settings(path: String = PATH) -> bool:
	if not FileAccess.file_exists(path):
		last_error = "no settings file"
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "cannot read " + path
		return false
	var text := file.get_as_text()
	if not text.strip_edges().begins_with("{"):
		last_error = "not JSON"
		return false
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		last_error = "bad JSON"
		return false
	var data: Dictionary = parsed
	sfx_volume = _num(data.get("sfx_volume", sfx_volume), sfx_volume)
	music_volume = _num(data.get("music_volume", music_volume),
		music_volume)
	sensitivity = _num(data.get("sensitivity", sensitivity),
		sensitivity)
	quality = int(_num(data.get("quality", quality), quality))
	reduce_motion = bool(data.get("reduce_motion", reduce_motion)) \
		if typeof(data.get("reduce_motion", reduce_motion)) \
		== TYPE_BOOL else reduce_motion
	camera_distance = _num(
		data.get("camera_distance", camera_distance),
		camera_distance)
	locale = str(data.get("locale", locale)) \
		if typeof(data.get("locale", locale)) == TYPE_STRING \
		else locale
	difficulty = int(_num(data.get("difficulty", difficulty),
		difficulty))
	lobby_stages = int(_num(data.get("lobby_stages", lobby_stages),
		lobby_stages))
	ui_scheme = int(_num(data.get("ui_scheme", ui_scheme), ui_scheme))
	frame_cap = int(_num(data.get("frame_cap", frame_cap), frame_cap))
	ui_layout = data.get("ui_layout", {}) if data.get("ui_layout", {}) is Dictionary else {}
	validate()
	return true

## Apply live: frame cap to Engine, volumes to the Music/SFX
## buses (created here if absent; players route to them).
## Called at boot (title), on settings save/close, and reset.
static func ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func apply() -> void:
	ensure_buses()
	Engine.max_fps = frame_cap
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"),
		linear_to_db(clampf(music_volume, 0.001, 1.0)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"),
		linear_to_db(clampf(sfx_volume, 0.001, 1.0)))

static func load_and_apply() -> Resource:
	var s = load("res://addons/save/settings.gd").new()
	s.load_settings()
	s.apply()
	return s
