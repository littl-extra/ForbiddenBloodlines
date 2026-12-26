extends Node3D
## Weather is air, not rules. It never changes a number, a
## cost, a spawn, or a save: sim results are identical with
## air full, reduced, or off, and tests/test_weather.gd pins
## that. Presentation only, subtle at phone size, and it
## never hides a hex, a label, a ring, or fog truth.
##
## Catalog first (specs/BACKGROUNDS_WEATHER.md): no clean
## addon drops in whole. The palette table follows the
## procgen/biome_sky shape (phase anchors as data, smoothstep
## blend), the seeded day derivation borrows daynight/
## weather.gd's one good idea without its seasons or sim
## hooks, particle construction follows fx/fx.gd, and the
## soft puff sprite follows edge_smoke. Day clock stays
## src/clock.gd; this module only answers it.

const Palette = preload("res://src/palette.gd")
const Settings = preload("res://src/settings.gd")
const SettingsLive = preload("res://src/settings_live.gd")

# Readability caps are law, not defaults. Alpha peaks and
# sizes pin in the suite; if air is invisible at the caps,
# the answer is color and motion, not more alpha.
const HARD_CEILING := 180
const SCENE_CAPS := {
	"title": 60, "map": 40, "fight": 130,
	"farm": 160, "lab": 50, "roster": 0,
}
const ALPHA_CAPS := {
	"mote": 0.55, "mist": 0.12, "gust": 0.35, "rain": 0.28,
}
const REDUCED_FACTOR := 0.35
const MODES := ["full", "reduced", "off"]
const BLOODLINES := ["kiln", "briar", "shell", "fang",
	"gale", "mire"]

# Phase anchors over the day fraction. Dawn to dusk only:
# no night walking in v1, title and lab hold authored dusk.
const PHASES := [
	{"name": "dawn", "until": 0.15},
	{"name": "morning", "until": 0.45},
	{"name": "afternoon", "until": 0.70},
	{"name": "golden", "until": 0.88},
	{"name": "dusk", "until": 1.01},
]
const PALETTE_ANCHORS := [
	{"at": 0.07, "sun": Color(1.0, 0.72, 0.48),
		"sun_energy": 0.95, "sun_pitch_deg": -28.0,
		"ambient": Color(0.42, 0.40, 0.67),
		"ambient_energy": 0.58,
		"bg": Color(0.20, 0.20, 0.42)},
	{"at": 0.30, "sun": Color(1.0, 0.90, 0.72),
		"sun_energy": 1.15, "sun_pitch_deg": -48.0,
		"ambient": Color(0.55, 0.53, 0.78),
		"ambient_energy": 0.68,
		"bg": Color(0.25, 0.33, 0.55)},
	{"at": 0.57, "sun": Color(1.0, 0.85, 0.63),
		"sun_energy": 1.15, "sun_pitch_deg": -58.0,
		"ambient": Color(0.56, 0.53, 0.76),
		"ambient_energy": 0.68,
		"bg": Color(0.27, 0.35, 0.55)},
	{"at": 0.79, "sun": Color(1.0, 0.76, 0.50),
		"sun_energy": 1.08, "sun_pitch_deg": -36.0,
		"ambient": Color(0.50, 0.44, 0.72),
		"ambient_energy": 0.64,
		"bg": Color(0.24, 0.24, 0.48)},
	{"at": 0.94, "sun": Color(0.92, 0.62, 0.48),
		"sun_energy": 0.82, "sun_pitch_deg": -22.0,
		"ambient": Color(0.38, 0.36, 0.64),
		"ambient_energy": 0.56,
		"bg": Color(0.13, 0.13, 0.32)},
]

# Air kinds. Colors desaturate toward Indigo Dawn so state
# colors stay loudest: no objective gold, no raided red, no
# claimed green. Velocity is world units a second; nothing
# crosses the field faster than a creature walks except
# Gale gusts and rain, and both stay sparse.
const KINDS := {
	"motes": {"family": "mote", "shape": "puff",
		"color": Color(0.95, 0.88, 0.70), "alpha": 0.42,
		"size": 0.11, "velocity": Vector3(0.10, 0.05, 0.02),
		"gravity": 0.0, "lifetime": 7.0, "spread": 35.0},
	"night_motes": {"family": "mote", "shape": "puff",
		"color": Color(0.78, 0.70, 1.0), "alpha": 0.48,
		"size": 0.10, "velocity": Vector3(0.06, 0.03, 0.01),
		"gravity": 0.0, "lifetime": 8.0, "spread": 40.0},
	"ceremony_motes": {"family": "mote", "shape": "puff",
		"color": Color(0.95, 0.80, 0.50), "alpha": 0.50,
		"size": 0.13, "velocity": Vector3(0.03, 0.16, 0.0),
		"gravity": 0.0, "lifetime": 6.0, "spread": 25.0},
	"ember": {"family": "mote", "shape": "puff",
		"color": Color(1.0, 0.52, 0.20), "alpha": 0.52,
		"size": 0.13, "velocity": Vector3(0.08, 0.34, 0.02),
		"gravity": 0.05, "lifetime": 4.5, "spread": 30.0},
	"pollen": {"family": "mote", "shape": "puff",
		"color": Color(0.98, 0.76, 0.58), "alpha": 0.44,
		"size": 0.12, "velocity": Vector3(0.22, 0.04, 0.05),
		"gravity": 0.0, "lifetime": 7.0, "spread": 35.0},
	"spores": {"family": "mote", "shape": "puff",
		"color": Color(0.62, 0.88, 0.58), "alpha": 0.38,
		"size": 0.14, "velocity": Vector3(0.12, 0.10, 0.03),
		"gravity": 0.0, "lifetime": 8.0, "spread": 40.0},
	"dust": {"family": "mote", "shape": "puff",
		"color": Color(0.88, 0.76, 0.56), "alpha": 0.30,
		"size": 0.16, "velocity": Vector3(0.16, 0.02, 0.04),
		"gravity": 0.0, "lifetime": 6.0, "spread": 45.0},
	"fireflies": {"family": "mote", "shape": "puff",
		"color": Color(0.98, 0.84, 0.42), "alpha": 0.55,
		"size": 0.12, "velocity": Vector3(0.14, 0.06, 0.10),
		"gravity": 0.0, "lifetime": 6.0, "spread": 60.0},
	"bubbles": {"family": "mote", "shape": "puff",
		"color": Color(0.70, 0.92, 0.90), "alpha": 0.42,
		"size": 0.12, "velocity": Vector3(0.02, 0.26, 0.0),
		"gravity": 0.02, "lifetime": 4.0, "spread": 20.0},
	"mist": {"family": "mist", "shape": "puff",
		"color": Color(0.72, 0.76, 0.90), "alpha": 0.10,
		"size": 0.85, "velocity": Vector3(0.12, 0.01, 0.02),
		"gravity": 0.0, "lifetime": 9.0, "spread": 30.0},
	"wind": {"family": "gust", "shape": "streak_wide",
		"color": Color(0.85, 0.93, 1.0), "alpha": 0.34,
		"size": 0.45, "velocity": Vector3(2.6, 0.05, 0.35),
		"gravity": 0.0, "lifetime": 2.2, "spread": 8.0},
	"rain": {"family": "rain", "shape": "streak_tall",
		"color": Color(0.72, 0.85, 1.0), "alpha": 0.28,
		"size": 0.38, "velocity": Vector3(0.45, -3.4, 0.10),
		"gravity": -1.2, "lifetime": 1.6, "spread": 4.0},
}
const BLOODLINE_KIND := {
	"kiln": "ember", "briar": "pollen", "shell": "dust",
	"fang": "night_motes", "gale": "wind", "mire": "mist",
}
const BLOODLINE_ACCENT := {
	"kiln": "dust", "briar": "spores", "shell": "motes",
	"fang": "motes", "gale": "motes", "mire": "bubbles",
}
const PHASE_KIND := {
	"dawn": "mist", "morning": "pollen",
	"afternoon": "dust", "golden": "pollen",
	"dusk": "fireflies",
}
const PHASE_ACCENT := {
	"dawn": "pollen", "morning": "dust",
	"afternoon": "pollen", "golden": "fireflies",
	"dusk": "mist",
}
# Base counts at full, inside scene caps with headroom.
const SCENE_COUNTS := {
	"title": [54, 0], "map": [34, 0], "fight": [82, 34],
	"farm": [96, 42], "lab": [36, 12], "roster": [0, 0],
}
const RAIN_CHANCE := 16

static var _puff_texture: Texture2D = null

var _scene_name := "title"
var _bloodline := ""
var _fraction := 0.78
var _day := 1
var _seed_value := 20261224
var _mode := "full"
var _mode_locked := false
var _force_kind := ""
var _center := Vector3.ZERO
var _extents := Vector3(6.0, 1.6, 6.0)
var _spec: Dictionary = {}
var _emitters: Array = []
var _fade := 1.0


func _init() -> void:
	name = "WeatherAir"


## Pure: junk fraction reads golden, the authored default
## that agrees with the banked horizon plates.
static func clean_fraction(fraction: float) -> float:
	if not is_finite(fraction):
		return 0.78
	return clampf(fraction, 0.0, 1.0)


static func phase_at(fraction: float) -> String:
	var f := clean_fraction(fraction)
	for phase in PHASES:
		if f < float(phase["until"]):
			return String(phase["name"])
	return "dusk"


static func clean_mode(mode: String) -> String:
	var m := mode.strip_edges().to_lower()
	return m if m in MODES else "full"


static func clean_bloodline(bloodline: String) -> String:
	var b := bloodline.strip_edges().to_lower()
	return b if b in BLOODLINES else ""


static func scene_cap(scene_name: String) -> int:
	return int(SCENE_CAPS.get(scene_name, 0))


## Pure: phase palette, smoothstep blended between anchors
## in the biome_sky shape. Endpoints exact, never steps.
static func palette_at(fraction: float) -> Dictionary:
	var f := clean_fraction(fraction)
	var first: Dictionary = PALETTE_ANCHORS[0]
	var last: Dictionary = PALETTE_ANCHORS[-1]
	if f <= float(first["at"]):
		return _palette_row(first, phase_at(f))
	if f >= float(last["at"]):
		return _palette_row(last, phase_at(f))
	for i in range(PALETTE_ANCHORS.size() - 1):
		var a: Dictionary = PALETTE_ANCHORS[i]
		var b: Dictionary = PALETTE_ANCHORS[i + 1]
		if f >= float(a["at"]) and f <= float(b["at"]):
			var t := (f - float(a["at"])) \
				/ (float(b["at"]) - float(a["at"]))
			t = t * t * (3.0 - 2.0 * t)
			return {
				"phase": phase_at(f),
				"sun": (a["sun"] as Color).lerp(b["sun"], t),
				"sun_energy": lerpf(float(a["sun_energy"]),
					float(b["sun_energy"]), t),
				"sun_pitch_deg": lerpf(
					float(a["sun_pitch_deg"]),
					float(b["sun_pitch_deg"]), t),
				"ambient": (a["ambient"] as Color).lerp(
					b["ambient"], t),
				"ambient_energy": lerpf(
					float(a["ambient_energy"]),
					float(b["ambient_energy"]), t),
				"bg": (a["bg"] as Color).lerp(b["bg"], t),
			}
	return _palette_row(last, phase_at(f))


static func _palette_row(anchor: Dictionary,
		phase: String) -> Dictionary:
	return {
		"phase": phase,
		"sun": anchor["sun"],
		"sun_energy": float(anchor["sun_energy"]),
		"sun_pitch_deg": float(anchor["sun_pitch_deg"]),
		"ambient": anchor["ambient"],
		"ambient_energy": float(anchor["ambient_energy"]),
		"bg": anchor["bg"],
	}


## Write the phase palette onto a sun and environment pair.
## Background mode stays the scene's own call: canvas where
## a plate sits behind, color where it does not.
static func apply_light(sun: DirectionalLight3D,
		environment: Environment, fraction: float) -> void:
	if environment == null:
		return
	var row := palette_at(fraction)
	if sun != null:
		sun.light_color = row["sun"]
		sun.light_energy = float(row["sun_energy"])
		sun.rotation_degrees.x = float(row["sun_pitch_deg"])
	environment.background_color = row["bg"]
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = row["ambient"]
	environment.ambient_light_energy = \
		float(row["ambient_energy"])


## Pure: one kind row, alpha already inside its family cap.
static func kind_spec(kind: String) -> Dictionary:
	var row: Dictionary = KINDS.get(kind, KINDS["motes"])
	var out := row.duplicate()
	out["kind"] = kind if KINDS.has(kind) else "motes"
	out["alpha"] = minf(float(out["alpha"]),
		float(ALPHA_CAPS[String(out["family"])]))
	return out


## Pure: deterministic day roll, seed plus day plus scene.
## Forecastable, save-free, identical on every phone. It
## chooses air only; nothing downstream reads it as rules.
static func day_roll(scene_name: String, day: int,
		seed_value: int) -> int:
	var key := "%d|%d|%s" % [seed_value, maxi(day, 1),
		scene_name]
	return absi(hash(key)) % 100


static func rains(scene_name: String, fraction: float,
		day: int, seed_value: int) -> bool:
	if scene_name not in ["map", "fight", "farm"]:
		return false
	if phase_at(fraction) == "dusk":
		return false
	return day_roll(scene_name, day, seed_value) < RAIN_CHANCE


## Pure: the whole air spec for a scene moment. One primary
## emitter plus at most one accent, counts inside caps at
## every mode. Reduced multiplies by 0.35 and drops mist
## entirely; off is zero emitters. Inputs are never mutated.
static func air_for(scene_name: String, bloodline: String,
		fraction: float, day: int, seed_value: int,
		mode: String = "full",
		force_kind: String = "") -> Dictionary:
	var scene := scene_name if SCENE_CAPS.has(scene_name) \
		else "roster"
	var clean_mode_value := clean_mode(mode)
	var line := clean_bloodline(bloodline)
	var phase := phase_at(fraction)
	var counts: Array = SCENE_COUNTS[scene]
	var primary_kind := _primary_kind(scene, line, phase)
	var accent_kind := _accent_kind(scene, line, phase)
	if rains(scene, fraction, day, seed_value):
		primary_kind = "rain"
		accent_kind = "mist" if scene != "map" else ""
	if KINDS.has(force_kind):
		primary_kind = force_kind
	var primary := _emitter_spec(primary_kind,
		int(counts[0]), clean_mode_value)
	var accent := _emitter_spec(accent_kind,
		int(counts[1]), clean_mode_value)
	return {
		"scene": scene,
		"bloodline": line,
		"phase": phase,
		"mode": clean_mode_value,
		"raining": primary_kind == "rain",
		"primary": primary,
		"accent": accent,
		"total": int(primary["count"]) + int(accent["count"]),
		"cap": scene_cap(scene),
	}


static func _primary_kind(scene: String, line: String,
		phase: String) -> String:
	match scene:
		"title":
			return "night_motes"
		"lab":
			return "ceremony_motes"
		"fight":
			return String(BLOODLINE_KIND.get(line, "pollen"))
		"map", "farm":
			return String(PHASE_KIND[phase])
	return "motes"


static func _accent_kind(scene: String, line: String,
		phase: String) -> String:
	match scene:
		"lab":
			return String(BLOODLINE_KIND.get(line, "motes"))
		"fight":
			var accent := String(PHASE_ACCENT[phase])
			if accent == _primary_kind(scene, line, phase):
				accent = "dust"
			return accent
		"farm":
			return String(PHASE_ACCENT[phase])
	return ""


static func _emitter_spec(kind: String, base_count: int,
		mode: String) -> Dictionary:
	if kind == "" or base_count <= 0 or mode == "off":
		return {"kind": kind, "count": 0}
	var spec := kind_spec(kind)
	var count := base_count
	if mode == "reduced":
		if String(spec["family"]) == "mist":
			return {"kind": kind, "count": 0}
		count = int(floor(float(base_count) * REDUCED_FACTOR))
	spec["count"] = count
	return spec


## The player's air setting, read once per configure. Junk
## reads full through Settings.clean, never a crash.
## Reduce motion caps full air at reduced: the setting
## means less motion everywhere, air included.
static func saved_mode(path: String = "") -> String:
	var settings = Settings.new()
	if path != "":
		settings.path = path
	settings.load_settings()
	return SettingsLive.air_mode_for(
		clean_mode(String(settings.weather_air)),
		SettingsLive.reduce_motion())


## Scene half: configure and build. Center and extents hug
## the visible field the scene names; map air stays inside
## the explored reveal around the warband, never over fog.
func configure(scene_name: String, bloodline: String,
		fraction: float, day: int, seed_value: int,
		center: Vector3, extents: Vector3,
		mode: String = "", force_kind: String = "") -> void:
	_scene_name = scene_name
	_bloodline = bloodline
	_fraction = clean_fraction(fraction)
	_day = maxi(day, 1)
	_seed_value = seed_value
	_mode_locked = mode != ""
	_mode = clean_mode(mode) if _mode_locked else saved_mode()
	_force_kind = force_kind
	_center = center
	_extents = Vector3(maxf(extents.x, 0.1),
		maxf(extents.y, 0.1), maxf(extents.z, 0.1))
	_rebuild()


## Settings edited the Air row or Reduce motion: rebuild
## under the new mode now, not next scene entry. The
## panel passes its live mode: Sound and Vibration pay
## the own resource in memory even when their write
## fails, and air reading the file kept the old mode
## running under a flipped label until a retry landed.
## An explicit configure mode (render tools, tests) is
## locked and never second-guessed. True when rebuilt.
func refresh_mode(mode: String) -> bool:
	if _mode_locked:
		return false
	var next := clean_mode(mode)
	if next == _mode:
		return false
	_mode = next
	_rebuild()
	return true


func refresh_saved_mode(path: String = "") -> bool:
	return refresh_mode(saved_mode(path))


## Live clock answer: phase changes rebuild the spec and
## fade in, so air never pops on a phase boundary.
func set_fraction(fraction: float, day: int = -1) -> void:
	var next := clean_fraction(fraction)
	var next_day := _day if day < 0 else maxi(day, 1)
	if phase_at(next) == phase_at(_fraction) \
			and next_day == _day:
		_fraction = next
		return
	_fraction = next
	_day = next_day
	_rebuild()
	_fade = 0.0


func set_center(center: Vector3) -> void:
	_center = center
	position = center


func spec() -> Dictionary:
	return _spec.duplicate(true)


func emitter_count() -> int:
	return _emitters.size()


func _process(delta: float) -> void:
	if _fade < 1.0:
		_fade = minf(1.0, _fade + delta * 0.5)
		for emitter in _emitters:
			(emitter as GPUParticles3D).amount_ratio = _fade


func _rebuild() -> void:
	for emitter in _emitters:
		(emitter as Node).queue_free()
	_emitters.clear()
	_spec = air_for(_scene_name, _bloodline, _fraction,
		_day, _seed_value, _mode, _force_kind)
	position = _center
	_fade = 1.0
	for key in ["primary", "accent"]:
		var row: Dictionary = _spec[key]
		if int(row.get("count", 0)) <= 0:
			continue
		var emitter := _build_emitter(row)
		add_child(emitter)
		_emitters.append(emitter)


func _build_emitter(row: Dictionary) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "Air_" + String(row["kind"])
	particles.amount = int(row["count"])
	particles.lifetime = float(row["lifetime"])
	particles.preprocess = float(row["lifetime"])
	particles.local_coords = false
	particles.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(
		-_extents * 2.0 - Vector3(4, 4, 4),
		_extents * 4.0 + Vector3(8, 8, 8))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = \
		ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = _extents
	var velocity: Vector3 = row["velocity"]
	var speed := velocity.length()
	process.direction = velocity.normalized() \
		if speed > 0.001 else Vector3.UP
	process.spread = float(row["spread"])
	process.initial_velocity_min = speed * 0.55
	process.initial_velocity_max = speed * 1.25
	process.gravity = Vector3(0, float(row["gravity"]), 0)
	process.damping_min = 0.02
	process.damping_max = 0.08
	process.scale_min = 0.65
	process.scale_max = 1.25
	var color: Color = row["color"]
	color.a = float(row["alpha"])
	process.color = color
	particles.process_material = process
	particles.draw_pass_1 = _draw_mesh(row)
	return particles


func _draw_mesh(row: Dictionary) -> Mesh:
	var size := float(row["size"])
	var quad := QuadMesh.new()
	match String(row["shape"]):
		"streak_wide":
			quad.size = Vector2(size * 2.6, size * 0.16)
		"streak_tall":
			quad.size = Vector2(size * 0.16, size)
		_:
			quad.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.shading_mode = \
		BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = \
		BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _soft_puff()
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	# Readability law: depth-tested, priority 0, so labels
	# and rings always draw over air.
	material.no_depth_test = false
	material.render_priority = 0
	quad.material = material
	return quad


## Soft radial puff generated in code, edge_smoke recipe:
## no texture ships, falloff does the softness.
static func _soft_puff() -> Texture2D:
	if _puff_texture != null:
		return _puff_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.add_point(0.55, Color(1, 1, 1, 0.55))
	gradient.set_color(2, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_puff_texture = texture
	return _puff_texture
