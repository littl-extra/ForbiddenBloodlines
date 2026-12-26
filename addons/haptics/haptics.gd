extends Node
## One call for a buzz. Input.vibrate_handheld is a no-op where the
## device has no vibrator. Junk durations cannot buzz forever:
## ms clamps to 0..1000 and a zero or negative pulse is inert.
## Headless and desktop behaviour is assumed, not verified here.
## The enabled gate below owns every buzz: pulse() used to
## bypass it, so the game's big-beat buzz could not be
## turned off anywhere. Returns whether the buzz fired.

static var enabled := true

## Recording always works, like play() below, so pins
## verify the buzz fired without hardware in hand.
static var _pulse_count := 0
static var _last_pulse_ms := 0


static func pulse_count() -> int:
	return _pulse_count


static func last_pulse_ms() -> int:
	return _last_pulse_ms


func pulse(ms := 50) -> bool:
	var clean := clampi(ms, 0, 1000)
	if not enabled or clean <= 0:
		return false
	_pulse_count += 1
	_last_pulse_ms = clean
	Input.vibrate_handheld(clean)
	return true

## Haptic vocabulary ported from Scavenger's Gambit: named
## patterns, one trigger call, throttled, recording always works
## so pins verify patterns without hardware. pulse() above stays
## the raw one-call buzz.
## name -> [duration_ms, amplitude 0..1]
const PATTERNS := {
	"damaged": [25, 0.6],
	"crit_dealt": [15, 0.5],
	"kill": [35, 0.8],
	"slam": [55, 1.0],
	"rocket": [45, 0.9],
	"monk_contact": [40, 0.85],
	"dash": [8, 0.3],
	"blink": [12, 0.4],
	"fan": [10, 0.35],
	"landing": [30, 0.7],
	"level_up": [60, 0.8],
}

static var _last_ms := -1000
static var _last_pattern := ""
static var _play_count := 0
const THROTTLE_MS := 70

## Pattern names are a vocabulary, not a password: case and
## stray whitespace normalize instead of silently missing.
static func _key(name: String) -> String:
	return name.strip_edges().to_lower()

static func pattern(name: String) -> Array:
	return PATTERNS.get(_key(name), [])

static func last_pattern() -> String:
	return _last_pattern

static func play_count() -> int:
	return _play_count

static func reset() -> void:
	_last_ms = -1000
	_last_pattern = ""
	_play_count = 0
	_pulse_count = 0
	_last_pulse_ms = 0

## Play a named pattern. Throttled globally so chain procs and
## auto-farm cannot buzz constantly; "damaged" always gets through.
## Returns true when the pattern fired (or would fire on mobile).
## Junk strength (NAN, INF, zero, negative) is inert: it neither
## fires nor burns the throttle window or the play count.
static func play(name: String, strength: float = 1.0) -> bool:
	if not enabled:
		return false
	if not is_finite(strength) or strength <= 0.0:
		return false
	var key := _key(name)
	var entry: Array = PATTERNS.get(key, [])
	if entry.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if key != "damaged" and now - _last_ms < THROTTLE_MS:
		return false
	_last_ms = now
	_last_pattern = key
	_play_count += 1
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		var duration := int(round(float(entry[0]) * clampf(strength, 0.2, 1.5)))
		var amplitude := clampf(float(entry[1]) * strength, 0.05, 1.0)
		Input.vibrate_handheld(duration, amplitude)
	return true

## Monk whiff rule in one place: contact buzzes, whiff never does.
static func monk_feedback(hit_any: bool) -> bool:
	if not hit_any:
		return false
	return play("monk_contact")
