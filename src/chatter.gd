extends RefCounted
## Who mutters next, and when. Pure scheduling for the
## talk_bubble addon: title arc and farm workers speak one
## at a time, never the same voice twice running when
## another stands nearby, with quiet between lines so the
## bubbles read as life, not spam. Content is the addon's
## runes; nothing here is readable, by design.

const FIRST_SEC := 1.2
const GAP_MIN := 3.5
const GAP_MAX := 7.0


## Seconds of quiet before the next bubble. Always longer
## than a bubble lives (2.2s), so two never overlap.
static func gap(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(GAP_MIN, GAP_MAX)


## Index of the next speaker among count bodies, or -1
## when nobody stands there. Never repeats last when a
## choice exists; a lone worker may mutter to itself.
static func pick(count: int, last: int,
		rng: RandomNumberGenerator) -> int:
	if count <= 0:
		return -1
	if count == 1:
		return 0
	var choice := rng.randi_range(0, count - 2)
	if choice >= last and last >= 0:
		choice += 1
	return choice
