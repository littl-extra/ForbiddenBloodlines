extends SceneTree
## Battle readability pins: queue order from the core
## clock, chip tags, side and actor color law, plate
## words that actually print, tile shape law, terrain
## tiers, hint words, and wiring needles in main.gd.
## Positive controls throughout: junk reads calm, real
## state reads loud.

const BattleRead = preload("res://src/battle_read.gd")
const Battle = preload("res://src/battle.gd")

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
	# Queue order: soonest to act first by CT and speed.
	var units := [
		{"id": "slow_full", "ct": 100.0, "speed": 5},
		{"id": "fast_half", "ct": 50.0, "speed": 20},
		{"id": "mid", "ct": 80.0, "speed": 10},
		{"id": "empty", "ct": 0.0, "speed": 10},
	]
	var order: Array = BattleRead.queue_order(units)
	check("queue actor is full CT unit", order[0] == "slow_full")
	check("queue next is soonest after", order[1] == "mid")
	check("queue last is empty CT", order[3] == "empty")
	check("queue keeps every unit", order.size() == 4)
	var junk: Array = BattleRead.queue_order([
		{"id": "b", "ct": NAN, "speed": 0},
		{"id": "a", "ct": INF, "speed": -3},
		"not a unit",
	])
	check("queue junk never crashes or invents",
		junk.size() == 2)
	var tie: Array = BattleRead.queue_order([
		{"id": "zeta", "ct": 50.0, "speed": 10},
		{"id": "alpha", "ct": 50.0, "speed": 10},
	])
	check("queue ties break stable by id", tie[0] == "alpha")

	# Chips: NOW gold, NEXT named, sides bordered.
	var now := BattleRead.chip_spec(0, "wild")
	check("now chip says NOW", now["tag"] == "NOW")
	check("now chip gold whoever acts",
		now["fill"] == BattleRead.ACTOR)
	var next := BattleRead.chip_spec(1, "player")
	check("next chip says NEXT", next["tag"] == "NEXT")
	check("next chip border is side blue",
		next["border"] == BattleRead.PLAYER)
	var third := BattleRead.chip_spec(2, "wild")
	check("third chip numbered", third["tag"] == "3")
	check("wild border is rose",
		third["border"] == BattleRead.WILD)
	check("junk team border muted, never gold",
		BattleRead.chip_spec(3, "spectator")["border"]
			!= BattleRead.ACTOR)
	check("chip width shares panel",
		absf(BattleRead.chip_width(480.0, 6) - 80.0) < 0.01)
	check("chip width caps at queue max",
		absf(BattleRead.chip_width(800.0, 20) - 100.0) < 0.01)
	check("chip width junk reads zero",
		BattleRead.chip_width(NAN, 6) == 0.0
			and BattleRead.chip_width(480.0, 0) == 0.0)

	# Names, HP.
	check("short name keeps short", BattleRead.short_name(
		"Ember Pup") == "Ember Pup")
	check("short name trims long",
		BattleRead.short_name("Forbidden Chimera Rex", 11)
			.length() == 11)
	check("hp frac exact", absf(BattleRead.hp_frac(30, 60)
		- 0.5) < 0.001)
	check("hp frac junk zero",
		BattleRead.hp_frac(NAN, 60) == 0.0
			and BattleRead.hp_frac(10, 0) == 0.0)
	check("hp healthy side color",
		BattleRead.hp_color(0.9, "player") == BattleRead.PLAYER)
	check("hp half gold",
		BattleRead.hp_color(0.5, "player") == BattleRead.ACTOR)
	check("hp quarter rose",
		BattleRead.hp_color(0.2, "wild") == BattleRead.TARGET)

	# Plates: actor biggest gold, target rose, flags gold.
	var actor_plate := BattleRead.plate_spec("wild", true,
		false, false)
	check("actor plate gold even wild",
		actor_plate["modulate"] == BattleRead.ACTOR)
	check("actor plate largest",
		float(actor_plate["scale"]) > 1.15)
	var target_plate := BattleRead.plate_spec("wild", false,
		true, false)
	check("target plate rose tint",
		target_plate["modulate"].r > target_plate["modulate"].g)
	check("plain player plate cream",
		BattleRead.plate_spec("player", false, false, false)[
			"modulate"] == BattleRead.CREAM)

	# Status words print, all of them, sorted.
	var words := BattleRead.status_words({
		"stun_turns": 2, "ko": false, "keep": true,
		"shield": 7, "heat_stacks": 2,
		"statuses": {"poison": {"stacks": 3},
			"burn": {"stacks": 1}},
	})
	check("status words name stun", words.contains("STUNNED"))
	check("status words name poison stacks",
		words.contains("POISON x3"))
	check("status words name keep", words.contains("KEEP"))
	check("status words name shield and heat",
		words.contains("SHIELD 7") and words.contains("HEAT x2"))
	check("clean unit status words empty",
		BattleRead.status_words({"statuses": {}}) == "")

	# Tile law: blue move only, shapes distinct.
	check("move tile blue hex",
		BattleRead.tile_spec("move")["shape"] == "hex_fill"
			and BattleRead.tile_spec("move")["fill"].b
				> BattleRead.tile_spec("move")["fill"].r)
	check("attack diamond rose",
		BattleRead.tile_spec("attack")["shape"] == "diamond"
			and BattleRead.tile_spec("attack")["fill"].r
				> BattleRead.tile_spec("attack")["fill"].b)
	check("net ring green",
		BattleRead.tile_spec("net")["fill"].g
			> BattleRead.tile_spec("net")["fill"].r)
	check("target brackets not ring",
		BattleRead.tile_spec("target")["shape"] == "brackets")
	check("actor double ring chevron",
		BattleRead.tile_spec("actor")["shape"]
			== "double_ring_chevron")
	check("junk tile kind empty",
		BattleRead.tile_spec("sparkles").is_empty())

	# Terrain tiers distinct, kinds override.
	var tiers := [BattleRead.terrain_color(0),
		BattleRead.terrain_color(1), BattleRead.terrain_color(2),
		BattleRead.terrain_color(3)]
	check("terrain tiers all distinct",
		tiers[0] != tiers[1] and tiers[1] != tiers[2]
			and tiers[2] != tiers[3])
	check("terrain high paler than low",
		tiers[3].r > tiers[0].r)
	check("fire tile warm", BattleRead.terrain_color(0,
		"fire").r > BattleRead.terrain_color(0, "fire").g)
	check("bog tile teal led", BattleRead.terrain_color(0,
		"bog").g > BattleRead.terrain_color(0, "bog").r)
	check("terrain level clamps",
		BattleRead.terrain_color(99) == tiers[3]
			and BattleRead.terrain_color(-4) == tiers[0])

	# Hint words name actor and next tap.
	check("hint net window first", BattleRead.hint_text({
		"actor_name": "Ember Pup", "actor_team": "player",
		"ready_foe": "Pebble Goat", "nets": 3,
	}).contains("Tap Net now"))
	check("hint stunned keep path", BattleRead.hint_text({
		"actor_name": "Ember Pup", "actor_team": "player",
		"selected_name": "Pebble Goat",
		"selected_stunned": true, "selected_wild": true,
		"nets": 3,
	}).contains("Tap Keep"))
	check("hint move first plain", BattleRead.hint_text({
		"actor_name": "Ember Pup", "actor_team": "player",
		"nets": 3,
	}).contains("blue tile"))
	check("hint out of reach says move", BattleRead.hint_text({
		"actor_name": "Ember Pup", "actor_team": "player",
		"selected_name": "Squall Jay", "nets": 3,
	}).contains("out of Head reach"))
	check("hint wild turn named", BattleRead.hint_text({
		"actor_name": "Squall Jay", "actor_team": "wild",
	}).contains("Squall Jay acts"))
	check("hint junk calm", BattleRead.hint_text({}).contains(
		"gold acts now"))
	check("hint winner plain", BattleRead.hint_text({
		"winner": "player"}).contains("Squad wins"))

	# Preview and chevron.
	check("preview net ready loud",
		BattleRead.preview_text(false, 0, 0, true)
			.contains("NET READY"))
	check("preview numbers", BattleRead.preview_text(
		true, 17, 20.4, false) == "Head hits for 17 · poise +20")
	check("preview out of reach",
		BattleRead.preview_text(false, 17, 20, false)
			.contains("out of reach"))
	check("chevron bob bounded",
		BattleRead.chevron_offset(0.3, false) >= 0.0
			and BattleRead.chevron_offset(0.3, false) <= 0.09)
	check("chevron reduce motion parked",
		BattleRead.chevron_offset(0.3, true) == 0.0
			and BattleRead.chevron_offset(NAN, false) == 0.0)

	# Wiring needles: main builds from the spec, hint
	# panel visible, decor off tiles, camera finds actor.
	var main_src := FileAccess.get_file_as_string(
		"res://main.gd")
	check("main preloads battle read spec",
		main_src.contains("src/battle_read.gd"))
	check("main queue from spec order",
		main_src.contains("BattleRead.queue_order"))
	check("main chips from spec",
		main_src.contains("BattleRead.chip_spec"))
	check("main hint from spec",
		main_src.contains("BattleRead.hint_text"))
	check("main plates print status words",
		main_src.contains("BattleRead.status_words"))
	check("main move tiles from spec",
		main_src.contains("BattleRead.tile_spec(\"move\")"))
	check("main attack diamonds from spec",
		main_src.contains("BattleRead.tile_spec(\"attack\")"))
	check("no decor scatter on playable tiles",
		not main_src.contains("Decor scatter"))
	check("hint label not hidden",
		not main_src.contains("_think_label.visible = false"))
	check("actor chevron built",
		main_src.contains("_actor_chevron"))
	check("target brackets built",
		main_src.contains("_target_brackets"))
	check("hp bar built on bodies",
		main_src.contains("\"HpBar\""))
	check("fight start frames actor",
		main_src.contains("Fight start frames the actor"))

	# Declutter law: full plate actor, target, net-ready
	# only. Positive control each, mini for the rest.
	check("actor plate full",
		BattleRead.plate_mode(true, false, false) == "full")
	check("target plate full",
		BattleRead.plate_mode(false, true, false) == "full")
	check("net ready plate full",
		BattleRead.plate_mode(false, false, true) == "full")
	check("bystander plate mini",
		BattleRead.plate_mode(false, false, false) == "mini")
	check("mini word net moment",
		BattleRead.mini_word({"stun_turns": 1, "keep": true,
			"wild": true}) == "NET IT")
	check("mini word stunned plain",
		BattleRead.mini_word({"stun_turns": 1}) == "STUNNED")
	check("mini word keep plain",
		BattleRead.mini_word({"keep": true}) == "KEEP")
	check("mini word ko",
		BattleRead.mini_word({"ko": true,
			"stun_turns": 1}) == "KO")
	check("mini word quiet when nothing to say",
		BattleRead.mini_word({"statuses": {"poison": {}},
			"trait": "stonebelly"}) == "")
	check("chip names now next only",
		BattleRead.chip_shows_name(0)
			and BattleRead.chip_shows_name(1)
			and not BattleRead.chip_shows_name(2)
			and not BattleRead.chip_shows_name(7))

	# Skill why: plain effect, reach, side, real numbers.
	var head_why := BattleRead.skill_why("head", "ember_lob",
		"Ember Lob", 4, "foe", "", false, 0, 0.0)
	check("head why names effect and reach",
		head_why.contains("burn")
			and head_why.contains("reach 4"))
	var head_hit := BattleRead.skill_why("head", "ram",
		"Ram", 1, "foe", "Pebble Goat", true, 18, 30.0)
	check("head why target numbers",
		head_hit.contains("touch")
			and head_hit.contains("18 dmg")
			and head_hit.contains("+30 poise"))
	var head_far := BattleRead.skill_why("head", "rend",
		"Rend", 1, "foe", "Moss Stag", false, 0, 0.0)
	check("head why out of reach plain",
		head_far.contains("out of reach")
			and head_far.contains("bleed"))
	var tail_why := BattleRead.skill_why("tail",
		"pollen_puff", "Pollen Puff", 3, "ally", "", false,
		0, 0.0)
	check("tail why ally heal cleanse",
		tail_why.contains("heal and cleanse")
			and tail_why.contains("ally"))
	var tail_foe := BattleRead.skill_why("tail", "mark",
		"Mark", 5, "foe", "Moss Stag", true, 0, 0.0)
	check("tail why foe mark target",
		tail_foe.contains("squad hits harder")
			and tail_foe.contains("reach 5"))
	check("every head and tail part has a why",
		BattleRead.HEAD_WHY.size() == 6
			and BattleRead.TAIL_WHY.size() == 6)
	check("skill why junk slot calm",
		BattleRead.skill_why("hide", "ooze", "Ooze", 0,
			"foe", "", false, 0, 0.0) == "")
	check("main plates declutter from spec",
		main_src.contains("BattleRead.plate_mode"))
	check("main mini word from spec",
		main_src.contains("BattleRead.mini_word"))
	check("main skill why from spec",
		main_src.contains("BattleRead.skill_why"))
	check("main chip names from spec",
		main_src.contains("BattleRead.chip_shows_name"))

	# Bottom orders: skill cards wide, utility slots
	# fit six, icons large, stack inside the frame.
	var tall := BattleRead.order_layout(6, false)
	var wide := BattleRead.order_layout(6, true)
	check("skill cards half frame portrait",
		tall["skills"][0][2] - tall["skills"][0][0] >= 330.0
		and tall["skills"][1][2] <= 704.0)
	check("skill cards half frame landscape",
		wide["skills"][0][2] - wide["skills"][0][0] >= 600.0
		and wide["skills"][1][2] <= 1264.0)
	check("utility six fit portrait",
		tall["utility"].size() == 6
		and tall["utility"][5][2] <= 704.0
		and tall["utility"][0][2] - tall["utility"][0][0] >= 100.0)
	check("utility four wider than six",
		BattleRead.order_layout(4, false)["utility"][0][2]
		> tall["utility"][0][2])
	check("order icons large clear",
		tall["skill_icon"] >= 56
		and tall["utility_icon"] >= 36)
	check("hint above skill cards no overlap",
		tall["hint_bottom"] <= tall["skills"][0][1]
		and wide["hint_bottom"] <= wide["skills"][0][1])
	check("utility row below skills no overlap",
		tall["utility"][0][1] >= tall["skills"][0][3]
		and wide["utility"][0][1] >= wide["skills"][0][3])
	check("order layout junk utility clamps",
		BattleRead.order_layout(99, false)["utility"].size() == 6
		and BattleRead.order_layout(0, false)["utility"].size() == 1)
	# Stable bars: no shared plane, no shared priority,
	# opaque track, plate on top.
	var bars := BattleRead.bar_spec()
	check("bar priorities strictly layered",
		bars["track_priority"] < bars["poise_priority"]
		and bars["poise_priority"] < bars["fill_priority"]
		and bars["fill_priority"] < bars["plate_priority"])
	check("bar fill stepped toward camera",
		float(bars["fill_z"]) > 0.01)
	check("bar track opaque indigo not black",
		bars["track"].a == 1.0 and bars["track"].b > 0.15
		and bool(bars["opaque"]))
	check("main order layout from spec",
		main_src.contains("BattleRead.order_layout"))
	check("main bar stack from spec",
		main_src.contains("BattleRead.bar_spec"))
	check("main skill why inside button",
		main_src.contains("OrderWhy")
		and main_src.contains("_dress_skill_button"))
	check("main utility icons dressed",
		main_src.contains("_dress_utility_button")
		and main_src.contains("UTILITY_ICON_PX"))
	check("no coplanar hp priority fight",
		not main_src.contains("qmat.render_priority = 9"))

	print("BATTLE_READ %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
