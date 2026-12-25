extends SceneTree
## Weather air pins: air is presentation, never rules.
## Caps, alpha law, reduced and off honesty, deterministic
## day roll, fog-safe map counts, settings toggle, and the
## sim-identical pin across every mode.

const WeatherAir = preload("res://src/weather_air.gd")
const Settings = preload("res://src/settings.gd")
const Expedition = preload("res://src/expedition.gd")
const Homestead = preload("res://src/homestead.gd")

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
	# Phases over the day fraction, boundaries exact.
	check("dawn at day start",
		WeatherAir.phase_at(0.0) == "dawn")
	check("morning after dawn",
		WeatherAir.phase_at(0.15) == "morning")
	check("afternoon midday",
		WeatherAir.phase_at(0.45) == "afternoon")
	check("golden evening",
		WeatherAir.phase_at(0.70) == "golden")
	check("dusk late",
		WeatherAir.phase_at(0.88) == "dusk")
	check("junk fraction reads golden",
		WeatherAir.phase_at(NAN) == "golden")
	check("fraction clamps high",
		WeatherAir.phase_at(9.0) == "dusk")

	# Palette anchors exact at ends, blended between.
	var dawn: Dictionary = WeatherAir.palette_at(0.07)
	var dusk: Dictionary = WeatherAir.palette_at(0.94)
	check("dawn anchor sun warm",
		(dawn["sun"] as Color).r > (dawn["sun"] as Color).b)
	check("dusk ambient indigo led",
		(dusk["ambient"] as Color).b
			> (dusk["ambient"] as Color).r)
	check("dusk sun lower than morning",
		float(dusk["sun_pitch_deg"])
			> float(WeatherAir.palette_at(0.30)[
				"sun_pitch_deg"]))
	var mid: Dictionary = WeatherAir.palette_at(0.185)
	check("blend sits between anchors",
		float(mid["sun_energy"]) > 0.95
			and float(mid["sun_energy"]) < 1.15)
	check("palette names its phase",
		String(mid["phase"]) == "morning")

	# Every kind the brief names exists inside alpha law.
	for kind in ["motes", "rain", "ember", "pollen",
			"spores", "wind", "mist", "fireflies",
			"night_motes", "ceremony_motes", "dust",
			"bubbles"]:
		var spec: Dictionary = WeatherAir.kind_spec(kind)
		check("%s kind exists" % kind,
			String(spec["kind"]) == kind)
		check("%s alpha inside cap" % kind,
			float(spec["alpha"]) <= float(
				WeatherAir.ALPHA_CAPS[
					String(spec["family"])]))
	check("mist alpha at most 0.12",
		float(WeatherAir.kind_spec("mist")["alpha"]) <= 0.12)
	check("gust alpha at most 0.35",
		float(WeatherAir.kind_spec("wind")["alpha"]) <= 0.35)
	check("junk kind reads motes",
		String(WeatherAir.kind_spec("junk")["kind"])
			== "motes")

	# Caps hold for every scene, phase, bloodline, mode.
	var caps_ok := true
	var reduced_ok := true
	var off_ok := true
	for scene_name in ["title", "map", "fight", "farm",
			"lab", "roster"]:
		for fraction in [0.05, 0.3, 0.57, 0.79, 0.94]:
			for line in ["kiln", "briar", "shell", "fang",
					"gale", "mire", ""]:
				for day in [1, 2, 3, 4, 5, 6, 7]:
					var full: Dictionary = \
						WeatherAir.air_for(scene_name,
							line, fraction, day,
							20261224, "full")
					if int(full["total"]) > int(full["cap"]) \
							or int(full["total"]) \
								> WeatherAir.HARD_CEILING:
						caps_ok = false
					var reduced: Dictionary = \
						WeatherAir.air_for(scene_name,
							line, fraction, day,
							20261224, "reduced")
					if int(reduced["total"]) \
							> int(ceil(float(full["total"])
								* 0.35)) + 1:
						reduced_ok = false
					for key in ["primary", "accent"]:
						var row: Dictionary = reduced[key]
						if String(row.get("family", "")) \
								== "mist" \
								and int(row["count"]) > 0:
							reduced_ok = false
					var off: Dictionary = \
						WeatherAir.air_for(scene_name,
							line, fraction, day,
							20261224, "off")
					if int(off["total"]) != 0:
						off_ok = false
	check("scene caps and hard ceiling hold", caps_ok)
	check("reduced at most 35 percent, mist dropped",
		reduced_ok)
	check("off means zero air", off_ok)
	check("roster air is none",
		int(WeatherAir.air_for("roster", "kiln", 0.79, 1,
			20261224)["total"]) == 0)
	check("map air at most 40",
		int(WeatherAir.air_for("map", "", 0.3, 1,
			20261224)["total"]) <= 40)

	# Bloodline air names the country in a fight.
	check("kiln fight ember",
		String(WeatherAir.air_for("fight", "kiln", 0.79, 3,
			20261224, "full", "ember")["primary"]["kind"])
			== "ember")
	var gale: Dictionary = WeatherAir.air_for("fight",
		"gale", 0.3, 3, 20261224)
	check("gale fight wind or rain",
		String(gale["primary"]["kind"]) in ["wind", "rain"])
	var mire: Dictionary = WeatherAir.air_for("fight",
		"mire", 0.3, 3, 20261224)
	check("mire accent bubbles or mist accent",
		String(mire["accent"].get("kind", ""))
			in ["bubbles", "mist", "dust", "pollen"])
	check("title night motes",
		String(WeatherAir.air_for("title", "", 0.97, 1,
			20261224)["primary"]["kind"]) == "night_motes")
	check("lab ceremony motes",
		String(WeatherAir.air_for("lab", "kiln", 0.92, 1,
			20261224)["primary"]["kind"])
			== "ceremony_motes")
	check("farm dusk fireflies or rain-free dusk",
		String(WeatherAir.air_for("farm", "", 0.94, 1,
			20261224)["primary"]["kind"]) == "fireflies")

	# Deterministic day roll: same inputs, same air, and
	# rain exists on some days but never title, lab, dusk.
	var a: Dictionary = WeatherAir.air_for("farm", "",
		0.3, 4, 20261224)
	var b: Dictionary = WeatherAir.air_for("farm", "",
		0.3, 4, 20261224)
	check("same day same air", a == b)
	var rain_days := 0
	for day in range(1, 61):
		if WeatherAir.rains("farm", 0.3, day, 20261224):
			rain_days += 1
	check("rain falls some days", rain_days > 0)
	check("rain not every day", rain_days < 60)
	check("no rain on title",
		not WeatherAir.rains("title", 0.3, 1, 20261224))
	check("no rain at dusk",
		not WeatherAir.rains("farm", 0.94, 1, 20261224))
	check("forced rain spec rains",
		bool(WeatherAir.air_for("farm", "", 0.3, 1,
			20261224, "full", "rain")["raining"]))

	# Settings toggle: junk full, cycle order, persistence.
	check("junk air setting reads full",
		String(Settings.clean({"weather_air": "storm"})[
			"weather_air"]) == "full")
	check("missing air setting reads full",
		String(Settings.clean({})["weather_air"]) == "full")
	var settings = Settings.new()
	settings.path = "user://weather_test_settings.json"
	settings.weather_air = "full"
	settings.cycle_weather_air()
	check("cycle full to reduced",
		settings.weather_air == "reduced")
	settings.cycle_weather_air()
	check("cycle reduced to off",
		settings.weather_air == "off")
	settings.cycle_weather_air()
	check("cycle off back to full",
		settings.weather_air == "full")
	check("air word names state",
		settings.weather_word() == "Air: Full")
	var reread = Settings.new()
	reread.path = settings.path
	reread.load_settings()
	check("air setting persists apart from save",
		reread.weather_air == "full"
			and reread.volume == settings.volume)

	# Emitter build: at most two, depth-tested, priority 0,
	# no shadows, counts match spec. Off builds none.
	var weather = WeatherAir.new()
	weather.configure("fight", "kiln", 0.79, 3, 20261224,
		Vector3.ZERO, Vector3(6, 1.5, 5), "full", "ember")
	check("fight builds two emitters",
		weather.emitter_count() == 2)
	var built := 0
	var flags_ok := true
	for child in weather.get_children():
		var emitter := child as GPUParticles3D
		built += emitter.amount
		if emitter.cast_shadow != GeometryInstance3D\
				.SHADOW_CASTING_SETTING_OFF:
			flags_ok = false
		if emitter.local_coords:
			flags_ok = false
		var mesh := emitter.draw_pass_1 as QuadMesh
		var material := mesh.material as StandardMaterial3D
		if material.no_depth_test \
				or material.render_priority > 0:
			flags_ok = false
	check("built counts match spec",
		built == int(weather.spec()["total"]))
	check("readability material flags pinned", flags_ok)
	weather.configure("fight", "kiln", 0.79, 3, 20261224,
		Vector3.ZERO, Vector3(6, 1.5, 5), "off")
	check("off builds zero emitters",
		weather.emitter_count() == 0)
	weather.free()

	# Live air: Settings edits rebuild saved-mode air now,
	# not next scene entry. Explicit modes stay locked.
	var live = WeatherAir.new()
	live.configure("fight", "kiln", 0.79, 3, 20261224,
		Vector3.ZERO, Vector3(6, 1.5, 5), "", "ember")
	settings.weather_air = "off"
	settings.save_settings()
	check("air off refresh rebuilds live",
		live.refresh_saved_mode(settings.path)
			and live.emitter_count() == 0)
	check("air refresh no change refuses",
		not live.refresh_saved_mode(settings.path))
	settings.weather_air = "full"
	settings.save_settings()
	check("air full refresh rebuilds live",
		live.refresh_saved_mode(settings.path)
			and live.emitter_count() > 0)
	live.free()
	var locked = WeatherAir.new()
	locked.configure("fight", "kiln", 0.79, 3, 20261224,
		Vector3.ZERO, Vector3(6, 1.5, 5), "full", "ember")
	settings.weather_air = "off"
	settings.save_settings()
	check("explicit air mode stays locked",
		not locked.refresh_saved_mode(settings.path)
			and locked.emitter_count() == 2)
	locked.free()

	# Sim identical: air in every mode touches no core state.
	var world = Expedition.new(20261224)
	var farm = Homestead.new(20261224)
	var before := [world.day, world.warband_pos,
		world.nodes.size(), farm.clock.day,
		farm.clock.fraction(), farm.plots.size()]
	for mode in ["full", "reduced", "off"]:
		for scene_name in ["title", "map", "fight",
				"farm", "lab"]:
			WeatherAir.air_for(scene_name, "mire", 0.3,
				world.day, 20261224, mode)
			WeatherAir.palette_at(0.3)
	var after := [world.day, world.warband_pos,
		world.nodes.size(), farm.clock.day,
		farm.clock.fraction(), farm.plots.size()]
	check("sim identical full reduced off", before == after)

	print("RESULT weather passes=", passes, " fails=", fails)
	quit(1 if fails > 0 else 0)
