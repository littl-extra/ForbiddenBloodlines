extends Node
## UI sound for the whole game, in one place.
##
## Every button anywhere gets a soft click the moment it
## enters the tree, so no scene wires its own and no new
## button can ship silent. Disabled buttons never emit
## pressed, so a greyed order stays quiet on its own.
## Backing-out words (Cancel, Back, Close, Retreat) click
## lower than moving-forward words: the ear learns the
## direction before the eye reads the result.
##
## The expedition map also breathes: sparse bird chirps on
## a deterministic schedule, quiet enough to sit under
## play. Battle, lab, and farm keep their own voices and
## get no ambience from here.
##
## This autoload also owns the game's one sound bank and
## player pool (toolbox audio addon, copied verbatim).
## Every scene used to hand-roll its own tone cache and
## pool, three envelope shapes and a slide that meant
## double what the tables said. Now a scene asks for a
## tone in table words (start Hz, seconds, Hz-per-second
## slide, wave, volume) and synth_params translates once:
## the addon synth wants an end Hz and a baked volume.
## The pool outlives scene changes, so a capture verdict
## is never cut off by walking to the map.

const SoundBank := preload("res://addons/audio/sound_bank.gd")
const AudioManager := preload("res://addons/audio/audio_manager.gd")
const Synth := preload("res://addons/audio/synth.gd")
const Settings := preload("res://src/settings.gd")
const SettingsLive := preload("res://src/settings_live.gd")
const ToolboxSettings := preload("res://addons/save/settings.gd")
const Haptics := preload("res://addons/haptics/haptics.gd")

## Player sound settings, loaded once here and read on
## every tone. The settings panel edits this same
## resource, so a change lands in the scene the player
## is standing in. Separate file from the empire save:
## a new empire never unmutes the phone.
var settings: Resource
var _bank: Resource
var _audio: Node
var _clicks := 0
## Tones that actually sounded (gain above zero), like
## Haptics pulse_count: pins verify an answer was heard
## without hardware, and a muted press counts nothing.
var _tones := 0
var _ambience_clock := 0.0
var _ambience_step := 0


## Pure: which click a button label earns.
static func click_kind(text: String) -> String:
	var words := text.to_lower()
	for back_word in ["cancel", "back", "close", "retreat"]:
		if words.contains(back_word):
			return "back"
	return "tap"


## Pure: one tone table owns both clicks.
static func click_tone(kind: String) -> Dictionary:
	if kind == "back":
		return {"freq": 340.0, "dur": 0.07, "slide": -90.0}
	return {"freq": 620.0, "dur": 0.06, "slide": 140.0}


## Pure: the map's chirp schedule. Most steps are silence;
## a chirp is two short notes a third apart, pitch walking
## a pentatonic ladder so repeats never sound stamped.
## Deterministic: same step, same note, testable headless.
static func ambience_note(step: int) -> Dictionary:
	if step < 0 or step % 3 != 2:
		return {}
	var ladder := [1568.0, 1760.0, 2093.0, 2349.0, 2637.0]
	var base: float = ladder[(step / 3) % ladder.size()]
	return {"freq": base, "dur": 0.09, "slide": 320.0,
		"answer": base * 1.26}


## Pure seam, one SFX truth: the panel row (toolbox
## file) owns the value, this resource is its consumer
## cache. Sync only on a real difference, persist, and
## never touch mute or air. Junk reads the row default.
static func sync_sfx_volume(own: Resource, sfx: float) -> bool:
	var target := clampf(sfx, 0.0, 1.0) if is_finite(sfx) \
		else float(ToolboxSettings.DEFAULTS["sfx_volume"])
	if absf(float(own.volume) - target) < 0.0001:
		return false
	own.set_volume(target)
	return true


func _ready() -> void:
	if settings == null:
		settings = Settings.new()
		settings.load_settings()
		# Boot sync: fresh install showed SFX 80% on the
		# row while gain paid the own file's 100% until
		# the first Save. The row is the truth from boot.
		var toolbox = ToolboxSettings.new()
		toolbox.load_settings()
		sync_sfx_volume(settings, toolbox.sfx_volume)
	# The buzz gate reads the same own file from boot, so
	# Vibration Off survives a relaunch like mute does.
	Haptics.enabled = bool(settings.vibration)
	_ensure_audio()
	get_tree().node_added.connect(_hook)
	_hook_tree(get_tree().root)


func _hook_tree(node: Node) -> void:
	_hook(node)
	for child in node.get_children():
		_hook_tree(child)


func _hook(node: Node) -> void:
	# BaseButton, not Button: Settings Quality, Frame cap,
	# and Reduce motion are option/check siblings, and they
	# pressed silent while every Button clicked.
	if node is BaseButton and int(node.get_meta(
			"ui_sound_hooked", 0)) != get_instance_id():
		node.set_meta("ui_sound_hooked", get_instance_id())
		(node as BaseButton).pressed.connect(
			_on_button_pressed.bind(node))


func _on_button_pressed(button: BaseButton) -> void:
	_clicks += 1
	var tone := click_tone(click_kind(
		String(button.get("text"))))
	play_tone(float(tone["freq"]), float(tone["dur"]),
		float(tone["slide"]), "sine", -16.0, 0.214)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != "res://expedition.tscn":
		_ambience_clock = 0.0
		return
	_ambience_clock += delta
	if _ambience_clock < 4.5:
		return
	_ambience_clock = 0.0
	_ambience_step += 1
	var note := ambience_note(_ambience_step)
	if note.is_empty():
		return
	play_tone(float(note["freq"]), float(note["dur"]),
		float(note["slide"]), "sine", -24.0, 0.214, true)
	var answer := create_tween()
	answer.tween_interval(0.14)
	answer.tween_callback(play_tone.bind(
		float(note["answer"]), 0.08, -200.0, "sine",
		-26.0, 0.214, true))


## Pure: table words in, addon synth params out. Slide is
## Hz per second in every tone table in this game; the
## synth wants the end frequency, floored so a hard dive
## lands low instead of wrapping. Volume folds the old
## per-player dB into the baked sample at the caller's
## amplitude. Square sat at 0.55 in the old renderer, so
## it is scaled to match; triangle has no synth wave and
## reads as sine, its near harmonic cousin. Unknown waves
## are sine, never silence.
static func synth_params(freq: float, dur: float,
		slide: float, wave: String, volume_db: float,
		amp: float) -> Dictionary:
	var length := clampf(dur, 0.01, 2.0)
	var end := 0.0
	if slide != 0.0:
		end = maxf(freq + slide * length, 20.0)
	var shape := wave
	var scale := 1.0
	if shape == "square":
		scale = 0.55
	elif shape != "noise" and shape != "saw":
		shape = "sine"
	return {"wave": shape, "freq": maxf(freq, 20.0),
		"slide": end, "duration": length,
		"volume": clampf(amp * db_to_linear(volume_db)
			* scale, 0.0, 0.9),
		"attack": 0.008, "decay": length}


## Pure: one bank id per distinct sound. Same pitch and
## length with a different slide, wave, or volume is a
## different sound, not a replay of the first cached.
static func tone_id(params: Dictionary) -> String:
	return "%s_%d_%d_%d_%d" % [params["wave"],
		int(float(params["freq"])),
		int(float(params["duration"]) * 100.0),
		int(float(params["slide"])),
		int(float(params["volume"]) * 1000.0)]


func _ensure_audio() -> void:
	if _audio != null:
		return
	_bank = SoundBank.new()
	_audio = AudioManager.new()
	_audio.bank = _bank
	_audio.sfx_count = 16
	_audio.spatial_count = 0
	add_child(_audio)


## How many distinct tones the bank holds. The suite pins
## cache truth on this, not on a scene's private cache.
func cached_tones() -> int:
	return _bank.sounds.size() if _bank else 0


func tones_played() -> int:
	return _tones


## Pure: one tone's gain. Sound Off mutes everything.
## Effects pay the SFX slider; music pays only the Music
## slider, scaled by the authored SFX default the music
## tables were tuned under, so defaults sound exact and
## SFX at zero no longer silences music the player left
## up. Junk music gain is silence, never a blast.
static func tone_gain_for(sfx_volume: float,
		is_muted: bool, music: bool,
		music_gain: float) -> float:
	if is_muted:
		return 0.0
	if music:
		if not is_finite(music_gain):
			return 0.0
		return maxf(music_gain, 0.0) \
			* float(ToolboxSettings.DEFAULTS["sfx_volume"])
	return Settings.gain_for(sfx_volume, false)


## Play one tone in table words. First ask renders it into
## the bank; after that it is a pooled one-shot, and an
## unknown or unrenderable ask is silence, not a crash.
## Music tones (battle pulse, ambience, ceremonies) pay
## the Music slider; clicks and part tones pay SFX.
func play_tone(freq: float, dur: float, slide: float,
		wave: String = "sine", volume_db: float = 0.0,
		amp: float = 0.244, music: bool = false) -> void:
	if not is_inside_tree():
		return
	var gain := tone_gain_for(
		float(settings.volume) if settings != null else 1.0,
		bool(settings.muted) if settings != null else false,
		music, SettingsLive.music_gain())
	if gain <= 0.0:
		return # muted or zero: silence, nothing rendered
	_tones += 1
	_ensure_audio()
	var params := synth_params(freq, dur, slide, wave,
		volume_db, amp * gain)
	var id := tone_id(params)
	if not _bank.sounds.has(id):
		_bank.sounds[id] = Synth.make(params)
	_audio.play(id)
