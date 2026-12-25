extends RefCounted
## Farm and lab ambience schedules, pure and deterministic:
## same step, same note, testable headless. The scenes own
## the clocks and the players; this file owns what may sound.
##
## Sound means real work, the same law as farm motion: the
## oven crackles only while something cooks, the mill creaks
## only while grain waits, hens cluck only while hens exist,
## and the lab shimmers only while the preview on stage can
## really fuse. Most steps are silence; ambience sits under
## play, never on top of it.

const FARM_STEP_SEC := 2.6
const LAB_STEP_SEC := 3.1


## One farm step. Kinds: cluck (with a lower answer cluck),
## crackle, creak. Empty dictionary is a silent step.
static func farm_note(step: int, oven_busy: bool,
		mill_busy: bool, hens: int) -> Dictionary:
	if step < 0:
		return {}
	var cycle := step / 8
	match step % 8:
		1, 6:
			# The second cluck slot sounds only on
			# alternate cycles, so silence stays the
			# majority of the schedule.
			if hens <= 0 or (step % 8 == 6 and cycle % 2 == 1):
				return {}
			var ladder := [660.0, 740.0, 620.0, 800.0]
			var base: float = ladder[cycle % ladder.size()]
			if step % 8 == 6:
				base *= 0.92
			return {"kind": "cluck", "freq": base,
				"dur": 0.07, "slide": -280.0,
				"volume_db": -25.0, "answer": base * 0.85,
				"answer_delay": 0.16}
		3:
			if not oven_busy:
				return {}
			var ladder := [2300.0, 2700.0, 2050.0, 2950.0]
			return {"kind": "crackle",
				"freq": ladder[cycle % ladder.size()],
				"dur": 0.03, "slide": -950.0,
				"volume_db": -31.0}
		5:
			if not mill_busy:
				return {}
			var ladder := [172.0, 188.0, 164.0, 196.0]
			return {"kind": "creak",
				"freq": ladder[cycle % ladder.size()],
				"dur": 0.5, "slide": 64.0,
				"volume_db": -27.0}
	return {}


## One lab step. Kinds: bubble (the ring breathing) and
## shimmer (only while the staged preview can really fuse,
## so the ear learns a legal pair before the eye checks).
static func lab_note(step: int, preview_ok: bool) -> Dictionary:
	if step < 0:
		return {}
	var cycle := step / 8
	match step % 8:
		1, 4:
			var ladder := [392.0, 440.0, 349.0, 494.0]
			var base: float = ladder[cycle % ladder.size()]
			if step % 8 == 4:
				base *= 0.8
			return {"kind": "bubble", "freq": base,
				"dur": 0.12, "slide": 540.0,
				"volume_db": -27.0}
		6:
			if not preview_ok:
				return {}
			var ladder := [1568.0, 1760.0, 1319.0, 1976.0]
			var base: float = ladder[cycle % ladder.size()]
			return {"kind": "shimmer", "freq": base,
				"dur": 0.3, "slide": 240.0,
				"volume_db": -29.0, "answer": base * 1.5,
				"answer_delay": 0.18}
	return {}
