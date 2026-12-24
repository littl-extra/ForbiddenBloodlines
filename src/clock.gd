extends RefCounted
## World clock. One day is 720 game seconds, so wheat takes a day
## and a grown hen lays three eggs. Fights take no world time.
## Seasons are OFF for v1 (docs/DECISIONS.md): the day clock runs,
## no season layer touches crops or spawns yet.
##
## Skipped days run in 30-second steps. One big jump yields a single
## batch, because nobody replants or empties the stations.

const DAY_SECONDS := 720.0
const STEP_SECONDS := 30.0

var seasons_enabled := false
var day := 1
var seconds_into_day := 0.0


func season() -> String:
	return "off" if not seasons_enabled else "spring"


## Advance world time. Returns whole days crossed.
func advance(seconds: float) -> int:
	if not is_finite(seconds) or seconds <= 0.0:
		return 0
	var crossed := 0
	var left := seconds
	while left > 0.0:
		var step: float = minf(left, STEP_SECONDS)
		seconds_into_day += step
		left -= step
		while seconds_into_day >= DAY_SECONDS:
			seconds_into_day -= DAY_SECONDS
			day += 1
			crossed += 1
	return crossed


func end_day() -> void:
	day += 1
	seconds_into_day = 0.0


func fraction() -> float:
	return clampf(seconds_into_day / DAY_SECONDS, 0.0, 1.0)
