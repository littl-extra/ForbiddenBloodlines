extends RefCounted
## Indigo Dawn: the one palette direction (docs/PALETTE.md).
## Painted plates, logo, and card frame already speak this
## language; scene light, ground, and UI now answer in it.
## Pure table plus small builders. Bloodline identity colors
## live in creature_body.gd and are never restated here.

# Core swatches. Ratios and contrast rules in docs/PALETTE.md.
const DEEP_INDIGO := Color(0.086, 0.086, 0.188)
const INDIGO_STONE := Color(0.137, 0.137, 0.302)
const INDIGO_RAISED := Color(0.192, 0.192, 0.412)
const DAWN_VIOLET := Color(0.420, 0.396, 0.671)
const SUN_GOLD := Color(1.0, 0.851, 0.627)
const GOLD := Color(0.780, 0.620, 0.302)
const BRIGHT_GOLD := Color(0.949, 0.780, 0.361)
const CREAM := Color(1.0, 0.961, 0.839)
const MUTED_CREAM := Color(0.847, 0.792, 0.655)
const DAWN_ROSE := Color(0.910, 0.545, 0.471)
const MEADOW := Color(0.216, 0.373, 0.200)
const MEADOW_DEEP := Color(0.165, 0.310, 0.180)
const CLIFF_EARTH := Color(0.420, 0.329, 0.227)
const FOG_INDIGO := Color(0.302, 0.337, 0.549, 0.44)
const DISABLED_STONE := Color(0.161, 0.161, 0.220, 0.85)
const TEXT_SHADOW := Color(0.020, 0.016, 0.063, 0.85)
# Farm ground family: meadow and cliff earth pulled toward
# dawn so plots, locked land, and pond sit in the plate
# instead of neon green and pool blue. Locked grass stays
# the palest read in the field (room to grow), wet soil the
# darkest (watered truth), pond indigo-teal (dawn water).
const YARD_GRASS := Color(0.320, 0.480, 0.270)
const LOCKED_GRASS := Color(0.470, 0.560, 0.290)
const PATH_EARTH := Color(0.520, 0.443, 0.341)
const PLOT_SOIL := Color(0.388, 0.294, 0.188)
const PLOT_TILLED := Color(0.322, 0.227, 0.141)
const PLOT_WET := Color(0.251, 0.196, 0.145)
const PLOT_DRY := Color(0.439, 0.337, 0.220)
const PLOT_READY := Color(0.361, 0.271, 0.157)
const POND_WATER := Color(0.110, 0.400, 0.820)
const POND_RIPPLE := Color(0.780, 0.847, 0.910, 0.4)
const CANOPY := Color(0.216, 0.427, 0.259)
const DRY_GRASS := Color(0.541, 0.561, 0.310)
const REED := Color(0.278, 0.510, 0.290)
# Wild country family (Micheal, 2026-12-25: outside
# the fence should look outside the fence, not part
# of the fields). Forest floor, brush, rock, and
# road earth sit darker, cooler, and rougher than
# every cultivated swatch above, so the fence line
# reads at a glance from any camera.
const WILD_GROUND := Color(0.130, 0.240, 0.200)
const WILD_MOSS := Color(0.205, 0.320, 0.205)
const WILD_BRUSH := Color(0.185, 0.315, 0.195)
const WILD_FOREST := Color(0.135, 0.270, 0.190)
const WILD_ROCK := Color(0.430, 0.430, 0.460)
const ROAD_EARTH := Color(0.460, 0.370, 0.270)
const ROAD_RUT := Color(0.330, 0.255, 0.185)

# Per-scene light. One warm sun, indigo ambient everywhere;
# day scenes lift ambient, night and lab deepen it. Battle
# keeps the brightest ambient so both squads read.
const SCENE_LIGHT := {
	"title": {
		"bg": DEEP_INDIGO,
		"sun": SUN_GOLD, "sun_energy": 1.10,
		"ambient": DAWN_VIOLET, "ambient_energy": 0.62,
	},
	"map": {
		"bg": Color(0.188, 0.204, 0.392),
		"sun": SUN_GOLD, "sun_energy": 1.15,
		"ambient": Color(0.545, 0.525, 0.780),
		"ambient_energy": 0.68,
	},
	"fight": {
		"bg": Color(0.271, 0.345, 0.549),
		"sun": SUN_GOLD, "sun_energy": 1.15,
		"ambient": Color(0.561, 0.525, 0.800),
		"ambient_energy": 0.72,
	},
	"farm": {
		"bg": Color(0.251, 0.329, 0.510),
		"sun": SUN_GOLD, "sun_energy": 1.15,
		"ambient": Color(0.565, 0.533, 0.761),
		"ambient_energy": 0.68,
	},
	"lab": {
		"bg": Color(0.118, 0.110, 0.282),
		"sun": SUN_GOLD, "sun_energy": 1.10,
		"ambient": Color(0.478, 0.443, 0.780),
		"ambient_energy": 0.66,
	},
	"roster": {
		"bg": DEEP_INDIGO,
		"sun": SUN_GOLD, "sun_energy": 1.20,
		"ambient": Color(0.561, 0.537, 0.800),
		"ambient_energy": 0.70,
	},
}


static func scene_light(scene_name: String) -> Dictionary:
	return SCENE_LIGHT.get(scene_name, SCENE_LIGHT["title"])


## Apply the scene light row to a sun and environment pair.
## Background mode stays the scene's own call (canvas where
## a plate sits behind, color on roster).
static func apply_light(scene_name: String,
		sun: DirectionalLight3D,
		environment: Environment) -> void:
	var row := scene_light(scene_name)
	if sun:
		sun.light_color = row["sun"]
		sun.light_energy = float(row["sun_energy"])
	environment.background_color = row["bg"]
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = row["ambient"]
	environment.ambient_light_energy = \
		float(row["ambient_energy"])


## One panel language: deep indigo stone, gold border.
## Alpha is the only per-panel choice left.
static func panel_style(alpha: float = 0.94,
		border: Color = GOLD) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(DEEP_INDIGO, alpha)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(14)
	style.shadow_color = Color(0, 0, 0, 0.40)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)
	return style


## UiKit tokens in palette language. The kit dark preset
## accent is teal, which fights the plates; token overrides
## land after the preset, so this is the safe global tint.
## Buttons still get ButtonStyle on top, same swatches.
static func kit_config() -> Dictionary:
	return {
		"preset": "dark",
		"bg": Color(DEEP_INDIGO, 0.96),
		"surface": Color(INDIGO_STONE, 0.98),
		"surface_raised": INDIGO_RAISED,
		"text": CREAM,
		"text_muted": MUTED_CREAM,
		"accent": BRIGHT_GOLD,
		"accent_text": DEEP_INDIGO,
		"border": GOLD,
		"disabled": DISABLED_STONE,
		"warning": SUN_GOLD,
	}


## WCAG contrast ratio, pure. Text rules pin against this.
static func contrast_ratio(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	var hi := maxf(la, lb)
	var lo := minf(la, lb)
	return (hi + 0.05) / (lo + 0.05)


static func _luminance(c: Color) -> float:
	return 0.2126 * _linear(c.r) + 0.7152 * _linear(c.g) \
		+ 0.0722 * _linear(c.b)


static func _linear(v: float) -> float:
	if v <= 0.04045:
		return v / 12.92
	return pow((v + 0.055) / 1.055, 2.4)
