extends RefCounted
## Homogenous UI motion, one easing language every scene.
## Pure pose math pinned by the animation suite, plus small
## Control helpers. Nothing here blocks input: buttons stay
## pressable mid settle, cards accept taps mid slide, panels
## stamp without stealing focus. Catalog note: unlock_reveal
## and draft_reveal are as-data pattern donors, no copy.

const PRESS_TIME := 0.22
const STAMP_TIME := 0.42
const CARD_TIME := 0.34
const FEED_TIME := 0.9


## Button press settle: sink and dip, small overshoot, rest.
## t is seconds since release (or press); scale never strays
## past a whisper, the button reads pressed, not bouncing.
static func press_pose(t: float) -> Dictionary:
	if preload("res://src/settings_live.gd").reduce_motion():
		return {"scale": 1.0, "sink": 0.0}
	if t < 0.0 or t >= PRESS_TIME:
		return {"scale": 1.0, "sink": 0.0}
	var k := t / PRESS_TIME
	var dip := sin(k * PI)
	return {"scale": 1.0 - 0.035 * dip + 0.008 * sin(k * TAU),
		"sink": 2.0 * dip}


## Panel stamp: arrives oversized, lands a hair under, rests.
## Alpha only fades in, never out, so words stay readable.
static func stamp_pose(t: float) -> Dictionary:
	if preload("res://src/settings_live.gd").reduce_motion():
		return {"scale": 1.0, "alpha": 1.0, "tilt": 0.0}
	if t < 0.0:
		return {"scale": 1.18, "alpha": 0.0, "tilt": -0.035}
	if t >= STAMP_TIME:
		return {"scale": 1.0, "alpha": 1.0, "tilt": 0.0}
	var k := t / STAMP_TIME
	var ease := 1.0 - pow(1.0 - k, 3.0)
	return {"scale": lerpf(1.18, 1.0, ease)
			- 0.018 * sin(k * PI) * k,
		"alpha": clampf(k * 2.5, 0.0, 1.0),
		"tilt": -0.035 * (1.0 - ease)}


## Card prev/next: slide in from the travel side while the
## face flips open. dir +1 next, -1 prev, 0 is a plain settle.
## scale_x bottoms at 0.72, never edge-on, so the painted
## frame and words never vanish mid gesture.
static func card_pose(t: float, dir: int) -> Dictionary:
	if preload("res://src/settings_live.gd").reduce_motion():
		return {"slide": 0.0, "scale_x": 1.0, "alpha": 1.0}
	if t < 0.0 or t >= CARD_TIME:
		return {"slide": 0.0, "scale_x": 1.0, "alpha": 1.0}
	var k := t / CARD_TIME
	var ease := 1.0 - pow(1.0 - k, 3.0)
	return {"slide": float(dir) * 56.0 * (1.0 - ease),
		"scale_x": 1.0 - 0.28 * sin(k * PI),
		"alpha": 0.35 + 0.65 * ease}


## Bond feed beat: a pleased hop, hearts rise and fade.
## Pure; the lab dresses it with heart shapes over parents.
static func feed_pose(t: float) -> Dictionary:
	if t < 0.0 or t >= FEED_TIME:
		return {"hop": 0.0, "heart_y": 0.0, "heart_alpha": 0.0,
			"heart_scale": 1.0}
	var k := t / FEED_TIME
	# Reduce motion: no hop, no rising hearts. The hearts
	# still fade in place so feeding reads; movement is
	# what the row removes, not the feedback.
	if preload("res://src/settings_live.gd").reduce_motion():
		return {"hop": 0.0, "heart_y": 0.0,
			"heart_alpha": sin(clampf(k, 0.0, 1.0) * PI),
			"heart_scale": 1.0}
	return {"hop": 0.22 * sin(k * PI),
		"heart_y": 0.85 * k,
		"heart_alpha": sin(clampf(k, 0.0, 1.0) * PI),
		"heart_scale": 0.8 + 0.45 * sin(k * PI)}


## Roster portrait idle turntable rate. Reduce motion
## stills the idle turn; a player's own swipe spin is
## theirs and stays.
static func idle_turn_rate() -> float:
	if preload("res://src/settings_live.gd").reduce_motion():
		return 0.0
	return 0.55


## Merge ceremony accent: how hard the ring and crown answer
## at reveal, by what the child is. Forbidden golds hardest,
## apex double flares, plain signature still speaks. Pure.
static func merge_accent(forbidden: bool, apex: bool) -> Dictionary:
	if forbidden:
		return {"flare": 1.0, "gold": 1.0, "rings": 2,
			"motes": 24, "tone": 1318.0}
	if apex:
		return {"flare": 0.8, "gold": 0.55, "rings": 2,
			"motes": 20, "tone": 1174.0}
	return {"flare": 0.6, "gold": 0.25, "rings": 1,
		"motes": 16, "tone": 1046.0}


## Attach the press settle to a button. Pivot centers on the
## live size at press time, so anchored buttons of any size
## settle in place. Idempotent via meta flag. BaseButton, not
## Button: the Settings Quality/Frame cap options and Reduce
## motion check are sibling classes, and they sat still while
## every Button settled.
static func attach_press(button: BaseButton) -> void:
	if button == null or button.has_meta("ui_motion_press"):
		return
	button.set_meta("ui_motion_press", true)
	button.button_down.connect(func() -> void:
		_settle(button, true))
	button.button_up.connect(func() -> void:
		_settle(button, false))


static func _settle(button: BaseButton, down: bool) -> void:
	if not is_instance_valid(button):
		return
	button.pivot_offset = button.size * 0.5
	var pose := press_pose(PRESS_TIME * 0.5)
	var target := float(pose["scale"]) if down else 1.0
	var tween := button.create_tween()
	tween.tween_property(button, "scale",
		Vector2.ONE * target, 0.09 if down else PRESS_TIME) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)


## Stamp a control in: oversized to rest, alpha in, tiny tilt
## straightens. Non-blocking, mouse filter untouched.
static func stamp(control: Control) -> void:
	if control == null or not is_instance_valid(control):
		return
	control.pivot_offset = control.size * 0.5
	var start := stamp_pose(0.0)
	control.scale = Vector2.ONE * float(start["scale"])
	control.rotation = float(start["tilt"])
	control.modulate.a = float(start["alpha"])
	var tween := control.create_tween()
	tween.set_parallel(true)
	tween.tween_property(control, "scale", Vector2.ONE,
		STAMP_TIME).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "rotation", 0.0, STAMP_TIME)
	tween.tween_property(control, "modulate:a", 1.0,
		STAMP_TIME * 0.4)


const GREET_TIME := 0.9
const BANNER_TIME := 0.55


## Title starter greet: each medallion rises and fades in on
## its own stagger, then rests exact. Subtle by law: the
## plate is the title screen, the starters just say hello.
## Parked 2026-12-25 (watchdog, STANDARDS wiring truth):
## the medallions it was built for left the title when the
## painted plate became the screen, so greet has no caller
## and the pinned title does not gain motion to feed it.
## Kept with its pin as the stagger donor; revive only
## when a real medallion row ships, never as decoration
## sprayed over a screen Micheal already called right.
static func greet_pose(t: float, index: int) -> Dictionary:
	if preload("res://src/settings_live.gd").reduce_motion():
		return {"alpha": 1.0, "rise": 0.0, "scale": 1.0}
	var local := t - 0.14 * float(maxi(index, 0))
	if local < 0.0:
		return {"alpha": 0.0, "rise": 18.0, "scale": 0.92}
	if local >= GREET_TIME:
		return {"alpha": 1.0, "rise": 0.0, "scale": 1.0}
	var k := local / GREET_TIME
	var ease := 1.0 - pow(1.0 - k, 3.0)
	return {"alpha": ease, "rise": 18.0 * (1.0 - ease),
		"scale": lerpf(0.92, 1.0, ease)}


## Expedition banner arrival: slides down a breath and
## settles, alpha in only, never blocks a march tap.
static func banner_pose(t: float) -> Dictionary:
	if preload("res://src/settings_live.gd").reduce_motion():
		return {"alpha": 1.0, "drop": 0.0, "scale": 1.0}
	if t < 0.0:
		return {"alpha": 0.0, "drop": -22.0, "scale": 0.97}
	if t >= BANNER_TIME:
		return {"alpha": 1.0, "drop": 0.0, "scale": 1.0}
	var k := t / BANNER_TIME
	var ease := 1.0 - pow(1.0 - k, 3.0)
	return {"alpha": clampf(k * 2.2, 0.0, 1.0),
		"drop": -22.0 * (1.0 - ease),
		"scale": lerpf(0.97, 1.0, ease)}


## Run the greet on one medallion. Rest state is exact:
## alpha 1, no offset left behind.
static func greet(control: Control, index: int) -> void:
	if control == null or not is_instance_valid(control):
		return
	control.pivot_offset = control.size * 0.5
	var base_top := control.offset_top
	var base_bottom := control.offset_bottom
	var tween := control.create_tween()
	tween.tween_method(func(elapsed: float) -> void:
		if not is_instance_valid(control):
			return
		var pose := greet_pose(elapsed, index)
		control.modulate.a = float(pose["alpha"])
		control.offset_top = base_top + float(pose["rise"])
		control.offset_bottom = base_bottom \
			+ float(pose["rise"])
		control.scale = Vector2.ONE * float(pose["scale"]),
		0.0, GREET_TIME + 0.14 * float(maxi(index, 0)),
		GREET_TIME + 0.14 * float(maxi(index, 0)))


## Run the banner arrival on the hud banner panel.
static func banner_in(control: Control) -> void:
	if control == null or not is_instance_valid(control):
		return
	control.pivot_offset = control.size * 0.5
	# Base offsets are captured once: a banner dismissed
	# mid-arrival and shown again must rest at the authored
	# place, not at wherever the drop had carried it.
	if not control.has_meta("banner_base_top"):
		control.set_meta("banner_base_top",
			control.offset_top)
		control.set_meta("banner_base_bottom",
			control.offset_bottom)
	var base_top := float(control.get_meta("banner_base_top"))
	var base_bottom := float(
		control.get_meta("banner_base_bottom"))
	# First pose now, not next frame: no full-size flash
	# before the tween's first step (reduce rests exact).
	var first := banner_pose(0.0)
	control.modulate.a = float(first["alpha"])
	control.offset_top = base_top + float(first["drop"])
	control.offset_bottom = base_bottom \
		+ float(first["drop"])
	control.scale = Vector2.ONE * float(first["scale"])
	var tween := control.create_tween()
	tween.tween_method(func(elapsed: float) -> void:
		if not is_instance_valid(control):
			return
		var pose := banner_pose(elapsed)
		control.modulate.a = float(pose["alpha"])
		control.offset_top = base_top + float(pose["drop"])
		control.offset_bottom = base_bottom \
			+ float(pose["drop"])
		control.scale = Vector2.ONE * float(pose["scale"]),
		0.0, BANNER_TIME, BANNER_TIME)
