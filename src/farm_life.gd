extends RefCounted
## Farm life presentation math, pure and pinned: crop
## growth stages, pond ripples, oven smoke and ember,
## mill wheel speed, worker spots and honest effective
## job, and day-phase light warmth. The core owns every
## fact here (queues, growth, clock); this file only
## decides how a true fact moves. Motion means work is
## really queued, stillness means it is not, the same
## law the ambience schedule already keeps.
##
## Catalog note: hoe_tend_anim and watering_pose are
## biped avatar pattern donors (phased cycles with
## anticipation and bite, pure pose math); creature
## chores follow that shape in creature_rig.chore_pose.
## daynight is a pattern donor for phase light; the
## farm clock fraction drives it, no second clock.

const Palette = preload("res://src/palette.gd")

## Station and chore spots, matched to the zone layout
## in homestead.gd and farm_dressing.gd: fields west,
## path center, mill (5.8,-3.2), oven (5.8,-0.6),
## coop (6.2,4.6), pond (8.2,7.4), gate south.
## Workers stand west of their station facing it, on
## the path edge by the fields, never on a plot.
const WORKER_SPOTS := {
	"farm": Vector3(-0.9, 0, 2.2),
	"water_brew": Vector3(-0.9, 0, 4.7),
	"mill": Vector3(4.15, 0, -3.2),
	"cook": Vector3(4.15, 0, -0.6),
	"haul_mine": Vector3(2.7, 0, -1.9),
	"guard_hunt": Vector3(0.0, 0, 7.6),
	"coop": Vector3(4.55, 0, 5.9),
	"idle": Vector3(1.6, 0, 3.4),
	"rest": Vector3(7.0, 0, -5.6),
}

## Oven chimney top: smoke is born here, not wherever
## a stale constant says. Chimney box sits at
## (5.8, 1.6, -0.6) with height 0.7.
const SMOKE_ORIGIN := Vector3(5.8, 2.0, -0.6)
const POND_CENTER := Vector3(8.2, 0.0, 7.4)


static func worker_spot(job: String) -> Vector3:
	return WORKER_SPOTS.get(job, Vector3(1.6, 0, 4.6))


## Where a squad creature waits on the farm: beside you
## on the path's east edge, first creature nearest your
## start, the rest stepping north and south so nobody
## stacks. Workers keep their chore spots; this row is
## home, not a job.
static func squad_spot(index: int) -> Vector3:
	var steps := [0.0, -1.4, 1.4, -2.8, 2.8]
	var column := index / steps.size()
	return WORKER_SPOTS["idle"] + Vector3(
		1.2 * float(column), 0,
		float(steps[index % steps.size()]))


## The job a worker body should show. Mill and cook
## only work while their queue holds something; with
## an empty queue the miller rests and the cook idles
## near the oven, exactly as the wheel, smoke, and
## ambience already tell the truth. Field, water,
## haul, and guard always have their ground to keep.
static func effective_job(job: String, mill_queue: int,
		oven_queue: int) -> String:
	match job:
		"mill":
			return "mill" if mill_queue > 0 else "rest"
		"cook":
			return "cook" if oven_queue > 0 else "idle"
		_:
			return job


## Crop stage from core truth. frac is growth over the
## crop's grow_seconds. Sprout, growing, tall, ready:
## four silhouettes a phone can tell apart, so a field
## reads its own progress without a label.
static func crop_stage(state: String, frac: float) -> String:
	if state == "ready":
		return "ready"
	if state != "growing":
		return "none"
	if frac < 0.30:
		return "sprout"
	if frac < 0.68:
		return "growing"
	return "tall"


## Stalk height per stage, world units. Ready stands
## tallest; a sprout barely clears the soil.
static func crop_height(stage: String, frac: float) -> float:
	match stage:
		"sprout":
			return 0.22 + 0.25 * clampf(frac / 0.30, 0.0, 1.0)
		"growing":
			return 0.50 + 0.35 * clampf(
				(frac - 0.30) / 0.38, 0.0, 1.0)
		"tall":
			return 0.88 + 0.17 * clampf(
				(frac - 0.68) / 0.32, 0.0, 1.0)
		"ready":
			return 1.08
		_:
			return 0.0


## Crop colors by kind and stage. Wheat golds as it
## ripens, turnip shows its purple shoulder, ember
## pepper carries red fruit. Green first for all:
## young growth is young growth.
static func crop_color(crop: String, stage: String) -> Color:
	if stage == "sprout":
		return Color(0.42, 0.72, 0.32)
	if stage == "growing":
		return Color(0.32, 0.62, 0.27)
	match crop:
		"turnip":
			# Stalk stays green; the purple shoulder
			# head names it. A purple stalk reads as
			# a different plant entirely.
			return Color(0.45, 0.60, 0.30)
		"ember_pepper":
			return Color(0.30, 0.55, 0.26)
		_:
			return Color(0.62, 0.66, 0.30) \
				if stage == "tall" else Color(0.88, 0.70, 0.24)


## Crop sway: a slow lean that travels across the
## field by plot phase, heavier heads sway wider.
## Amplitude stays under a stalk width so rows read
## as wind, not falling over.
static func crop_sway(time: float, phase: float,
		stage: String, reduce_motion := false) -> float:
	if reduce_motion:
		return 0.0
	var amp := 0.05
	if stage == "tall":
		amp = 0.085
	elif stage == "ready":
		amp = 0.11
	elif stage == "sprout":
		amp = 0.03
	return amp * sin(time * 1.35 + phase) \
		+ amp * 0.45 * sin(time * 2.3 + phase * 1.7)


## One pond ripple ring at a moment: radius grows,
## alpha fades, rings stagger so the pond always has
## one young ring and one dying. Pure; the scene
## wears it on three torus rings at the pond center.
static func ripple_pose(time: float, index: int,
		reduce_motion := false) -> Dictionary:
	# Settled: the ring holds its staggered place, so
	# the pond still reads water without growing.
	var t := 0.0 if reduce_motion else time
	var k := fposmod(t * 0.22 + float(index) / 3.0, 1.0)
	return {
		"radius": 0.25 + 1.05 * k,
		"alpha": 0.50 * (1.0 - k) * sin(minf(k * 3.0, 1.0) * PI * 0.5),
	}


## Oven smoke puff at a moment: born at the chimney,
## rises, drifts with the dawn air, grows, fades.
## Only built while the oven queue holds food.
static func smoke_pose(time: float, index: int,
		count: int, reduce_motion := false) -> Dictionary:
	# Settled: puffs hold their staggered heights, so
	# smoke still says cooking without rising.
	var t := 0.0 if reduce_motion else time
	var k := fposmod(t * 0.30
		+ float(index) / float(maxi(count, 1)), 1.0)
	return {
		"pos": SMOKE_ORIGIN + Vector3(0.35 * k * k,
			1.15 * k, -0.12 * k),
		"scale": 0.55 + 1.25 * k,
		"alpha": 0.68 * (1.0 - k) * sin(minf(k * 4.0, 1.0) * PI * 0.5),
	}


## Ember breath: the oven mouth glows in a slow pulse
## while cooking, and is dark when the queue is empty.
## Returns emission energy multiplier.
static func ember_energy(time: float, cooking: bool,
		reduce_motion := false) -> float:
	if not cooking:
		return 0.0
	if reduce_motion:
		return 1.7
	return 1.7 + 0.7 * sin(time * 2.6) \
		+ 0.3 * sin(time * 6.1)


## Mill wheel angular speed eases toward its truth:
## turning while grain waits, settling to still when
## the queue empties. Never snaps, never lies.
static func wheel_speed(current: float, milling: bool,
		delta: float) -> float:
	var target := 1.5 if milling else 0.0
	return lerpf(current, target, clampf(delta * 1.8, 0.0, 1.0))


## Day-phase light warmth from the farm clock fraction
## (0 dawn, 1 day end). Dawn and dusk run warm and low,
## midday is the palette farm row untouched, late day
## deepens toward indigo so End Day feels like evening.
## Presentation only: the clock is core truth, light
## never feeds back into it. Sun elevation in degrees
## rides the same curve.
static func day_light(fraction: float) -> Dictionary:
	var f := clampf(fraction, 0.0, 1.0)
	var row := Palette.scene_light("farm")
	var noon_sun: Color = row["sun"]
	var noon_ambient: Color = row["ambient"]
	# Warmth peaks at both ends, zero at midday.
	var warm := pow(absf(f - 0.5) * 2.0, 1.6)
	var dusk := smoothstep(0.72, 1.0, f)
	var sun := noon_sun.lerp(Palette.DAWN_ROSE, warm * 0.45)
	var ambient := noon_ambient.lerp(
		Palette.DAWN_VIOLET, warm * 0.35 + dusk * 0.30)
	return {
		"sun": sun,
		"sun_energy": lerpf(float(row["sun_energy"]),
			0.70, warm * 0.7 + dusk * 0.3),
		"ambient": ambient,
		"ambient_energy": lerpf(
			float(row["ambient_energy"]), 0.42,
			warm * 0.5 + dusk * 0.5),
		"sun_pitch_deg": -18.0 - 40.0 * sin(f * PI),
		"warmth": warm,
	}
