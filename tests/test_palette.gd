extends SceneTree
## Indigo Dawn palette pins (docs/PALETTE.md): one sun,
## indigo ambient, text contrast floors, teal retired
## from chrome, bloodline identity untouched by table.

const Palette = preload("res://src/palette.gd")
const ButtonStyle = preload("res://src/button_style.gd")

var passes := 0
var fails := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
		print("PASS ", label)
	else:
		fails += 1
		print("FAIL ", label)


func _init() -> void:
	# Every scene row exists and speaks the language.
	for scene_name in ["title", "map", "fight", "farm",
			"lab", "roster"]:
		var row: Dictionary = Palette.scene_light(scene_name)
		check("%s light row exists" % scene_name,
			not row.is_empty())
		check("%s sun is Sun Gold" % scene_name,
			row["sun"] == Palette.SUN_GOLD)
		var ambient: Color = row["ambient"]
		check("%s ambient is indigo family" % scene_name,
			ambient.b > ambient.r and ambient.b > ambient.g)
		check("%s sun energy sane" % scene_name,
			float(row["sun_energy"]) >= 1.0
			and float(row["sun_energy"]) <= 1.3)
	# Unknown scene falls back, never crashes.
	check("bogus scene falls back to title row",
		Palette.scene_light("bogus")
		== Palette.scene_light("title"))
	# Fight ambient brightest so both squads read.
	check("fight ambient energy highest",
		float(Palette.scene_light("fight")["ambient_energy"])
		>= float(Palette.scene_light("map")["ambient_energy"]))

	# Text contrast floors from docs/PALETTE.md.
	check("cream on deep indigo above 12",
		Palette.contrast_ratio(Palette.CREAM,
			Palette.DEEP_INDIGO) > 12.0)
	check("cream on indigo stone above 10",
		Palette.contrast_ratio(Palette.CREAM,
			Palette.INDIGO_STONE) > 10.0)
	check("muted cream on deep indigo above 7",
		Palette.contrast_ratio(Palette.MUTED_CREAM,
			Palette.DEEP_INDIGO) > 7.0)
	check("bright gold on deep indigo above 7",
		Palette.contrast_ratio(Palette.BRIGHT_GOLD,
			Palette.DEEP_INDIGO) > 7.0)
	check("deep indigo on bright gold above 7",
		Palette.contrast_ratio(Palette.DEEP_INDIGO,
			Palette.BRIGHT_GOLD) > 7.0)
	check("contrast ratio is symmetric",
		absf(Palette.contrast_ratio(Palette.CREAM,
			Palette.DEEP_INDIGO)
			- Palette.contrast_ratio(Palette.DEEP_INDIGO,
				Palette.CREAM)) < 0.001)
	check("same color contrast is one",
		absf(Palette.contrast_ratio(Palette.CREAM,
			Palette.CREAM) - 1.0) < 0.001)

	# Kit config retires teal chrome.
	var config: Dictionary = Palette.kit_config()
	check("kit accent is bright gold",
		config["accent"] == Palette.BRIGHT_GOLD)
	check("kit accent is not teal",
		(config["accent"] as Color).g < 0.9)
	check("kit text is cream", config["text"] == Palette.CREAM)
	check("kit surface is indigo stone family",
		(config["surface"] as Color).b
		> (config["surface"] as Color).r)
	check("kit border is gold", config["border"] == Palette.GOLD)

	# Panel builder carries the language at any alpha.
	var panel := Palette.panel_style(0.9)
	check("panel ground is deep indigo",
		Color(panel.bg_color, 1.0) == Palette.DEEP_INDIGO)
	check("panel alpha honored",
		absf(panel.bg_color.a - 0.9) < 0.001)
	check("panel border is gold",
		panel.border_color == Palette.GOLD)

	# Buttons read the same table.
	var button := Button.new()
	ButtonStyle.apply(button)
	var normal := button.get_theme_stylebox("normal") \
		as StyleBoxFlat
	check("button ground is indigo stone",
		Color(normal.bg_color, 1.0) == Palette.INDIGO_STONE)
	check("button border is gold",
		normal.border_color == Palette.GOLD)
	check("button text is cream",
		button.get_theme_color("font_color") == Palette.CREAM)
	button.free()

	# Fog stays indigo and translucent.
	check("fog indigo is blue led",
		Palette.FOG_INDIGO.b > Palette.FOG_INDIGO.r)
	check("fog carries alpha", Palette.FOG_INDIGO.a < 0.6)

	# Farm ground family: locked palest, wet darkest,
	# pond clear blue (Micheal: water is not blue),
	# yard meadow kin, no neon left.
	check("locked grass palest in field",
		Palette.LOCKED_GRASS.get_luminance()
		> Palette.YARD_GRASS.get_luminance() + 0.05
		and Palette.LOCKED_GRASS.g < 0.65)
	check("wet soil darkest plot read",
		Palette.PLOT_WET.get_luminance()
		< Palette.PLOT_TILLED.get_luminance()
		and Palette.PLOT_TILLED.get_luminance()
		< Palette.PLOT_DRY.get_luminance())
	check("pond water reads blue",
		Palette.POND_WATER.b > 0.65
		and Palette.POND_WATER.b
		> Palette.POND_WATER.g + 0.25
		and Palette.POND_WATER.g > Palette.POND_WATER.r)
	check("yard grass meadow kin not neon",
		Palette.YARD_GRASS.g > Palette.YARD_GRASS.r
		and Palette.YARD_GRASS.g < 0.50
		and Palette.CANOPY.g < 0.50)
	var homestead_source := FileAccess.get_file_as_string("res://homestead.gd") + FileAccess.get_file_as_string("src/farm_yard.gd")
	check("homestead wears farm swatches",
		homestead_source.contains("Palette.YARD_GRASS")
		and homestead_source.contains("Palette.LOCKED_GRASS"))
	print("RESULT palette passes=", passes, " fails=", fails)
	quit(1 if fails > 0 else 0)
