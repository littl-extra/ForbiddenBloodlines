extends SceneTree
## Battle readability pins: queue order from the core
## clock, chip tags, side and actor color law, plate
## words that actually print, tile shape law, terrain
## tiers, capture words, and wiring needles in main.gd.
## Positive controls throughout: junk reads calm, real
## state reads loud.

const BattleRead = preload("res://src/battle_read.gd")
const Battle = preload("res://src/battle.gd")
const Creatures = preload("res://src/creatures.gd")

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
	# Actor truth: wait math crowns Ember, the core clock
	# crowns You after overshoot. Core actor leads.
	var overshoot := [
		{"id": "ember", "ct": 99.0, "speed": 10},
		{"id": "you", "ct": 95.0, "speed": 30},
	]
	check("queue wait math alone crowns ember",
		BattleRead.queue_order(overshoot)[0] == "ember")
	check("queue core actor leads over wait math",
		BattleRead.queue_order(overshoot, "you")[0] == "you"
		and BattleRead.queue_order(overshoot, "you")[1] == "ember")
	check("queue junk actor ignored",
		BattleRead.queue_order(overshoot, "ghost")[0] == "ember")

	# CT strip icons only (Micheal ruling 2026-12-26):
	# actor gold ring, sides bordered, no tags or names.
	var now := BattleRead.strip_spec(0, "wild")
	check("strip actor ring", bool(now["ring"]))
	check("strip actor gold whoever acts",
		now["fill"] == BattleRead.ACTOR)
	var next := BattleRead.strip_spec(1, "player")
	check("strip next no ring", not bool(next["ring"]))
	check("strip next border is side blue",
		next["border"] == BattleRead.PLAYER)
	var third := BattleRead.strip_spec(2, "wild")
	check("strip face small", int(third["face_px"]) == 40)
	check("wild border is rose",
		third["border"] == BattleRead.WILD)
	check("junk team border muted, never gold",
		BattleRead.strip_spec(3, "spectator")["border"]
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
	check("status words never name keep", not words.contains("KEEP"))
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

	# Capture words: exact next step on the buttons.
	var cap_ready := BattleRead.capture_state({
		"player_turn": true, "nets": 3,
		"ready_name": "Pebble Goat", "any_wild": true})
	check("capture ready net catches named foe",
		bool(cap_ready["net_enabled"])
		and String(cap_ready["net_state"]).contains("Pebble"))
	var cap_blocked := BattleRead.capture_state({
		"player_turn": true, "nets": 3,
		"ready_name": "Pebble Goat", "ready_blocked": true,
		"any_wild": true})
	check("capture ready but moved far says move closer",
		not bool(cap_blocked["net_enabled"])
		and cap_blocked["net_state"] == "move closer")
	# Keep dead by ruling: one Net verb, stun is the step.
	var cap_stun_first := BattleRead.capture_state({
		"player_turn": true, "nets": 3, "any_wild": true})
	check("capture awake foe says stun first no keep verb",
		cap_stun_first["net_state"] == "stun a foe first"
		and not cap_stun_first.has("keep_state"))
	var cap_stun := BattleRead.capture_state({
		"player_turn": true, "nets": 3,
		"selected_name": "Moss Stag", "selected_wild": true,
		"any_wild": true})
	check("capture selected awake says stun named foe",
		String(cap_stun["net_state"]).contains("stun Moss"))
	var cap_plain := BattleRead.capture_state({
		"player_turn": true, "nets": 3, "any_wild": true})
	check("capture plain path stun a foe first",
		cap_plain["net_state"] == "stun a foe first"
		and not bool(cap_plain["net_enabled"]))
	var cap_selected := BattleRead.capture_state({
		"player_turn": true, "nets": 3,
		"selected_name": "Thorn Hare", "selected_wild": true,
		"any_wild": true})
	check("capture selected foe stun by name",
		String(cap_selected["net_state"]).contains("Thorn"))
	var cap_flagged := BattleRead.capture_state({
		"player_turn": true, "nets": 3,
		"ready_name": "Thorn Hare", "any_wild": true})
	check("capture stunned foe catch offered no flag",
		cap_flagged["net_state"] == "catch Thorn"
		and bool(cap_flagged["net_enabled"]))
	var cap_no_nets := BattleRead.capture_state({
		"player_turn": true, "nets": 0,
		"ready_name": "Pebble Goat", "any_wild": true})
	check("capture no nets plain, net dead",
		cap_no_nets["net_state"] == "no nets"
		and not bool(cap_no_nets["net_enabled"]))
	var cap_wild_turn := BattleRead.capture_state({
		"player_turn": false, "nets": 3,
		"ready_name": "Pebble Goat", "any_wild": true})
	check("capture wild turn net says so",
		cap_wild_turn["net_state"] == "not your turn"
		and not cap_wild_turn.has("keep_state")
		and not bool(cap_wild_turn["net_enabled"]))
	var cap_none := BattleRead.capture_state({
		"player_turn": true, "nets": 3, "any_wild": false})
	check("capture no wild foe plain",
		cap_none["net_state"] == "no wild foe"
		and not bool(cap_none["net_enabled"]))
	# Order titles: Strike/Club only ever mean You.
	var titles_you := BattleRead.order_titles(
		{"player_avatar": true}, "Ember Lob", "Smoke Veil")
	check("avatar titles strike club",
		titles_you["head"] == "Strike"
		and titles_you["tail"] == "Club")
	var titles_creature := BattleRead.order_titles(
		{"player_avatar": false}, "Ember Lob", "Smoke Veil")
	check("creature titles own parts never strike",
		String(titles_creature["head"]).contains("Ember Lob")
		and String(titles_creature["tail"]).contains("Smoke Veil"))
	check("empty actor titles plain head tail",
		BattleRead.order_titles({}, "x", "y")["head"] == "Head")
	check("warlord mini word never net it",
		BattleRead.mini_word({"stun_turns": 1,
			"wild": true, "warlord": true}) == "STUNNED")

	# Preview and chevron.
	check("preview net ready loud",
		BattleRead.preview_text(false, 0, 0, true)
			.contains("NET READY"))
	check("preview numbers", BattleRead.preview_text(
		true, 17, 20.4, false) == "Head hits for 17 · poise +20")
	check("preview avatar says strike not head",
		BattleRead.preview_text(false, 9, 10, false, "Strike")
			== "Strike: out of reach")
	check("preview out of reach",
		BattleRead.preview_text(false, 17, 20, false)
			.contains("out of reach"))
	check("chevron bob bounded",
		BattleRead.chevron_offset(0.3, false) >= 0.0
			and BattleRead.chevron_offset(0.3, false) <= 0.09)
	check("chevron reduce motion parked",
		BattleRead.chevron_offset(0.3, true) == 0.0
			and BattleRead.chevron_offset(NAN, false) == 0.0)

	# Wiring needles: main builds from the spec, no
	# log or hint bar, decor off tiles, camera actor.
	var main_src := FileAccess.get_file_as_string(
		"res://main.gd")
	check("main preloads battle read spec",
		main_src.contains("src/battle_read.gd"))
	check("main queue from spec order",
		main_src.contains("BattleRead.queue_order"))
	check("main strip from spec",
		main_src.contains("BattleRead.strip_spec"))
	check("main capture state from spec",
		main_src.contains("BattleRead.capture_state"))
	check("main order titles from spec",
		main_src.contains("BattleRead.order_titles"))
	check("main queue pins core actor",
		main_src.contains("queue_order(living, actor_id)"))
	check("main plates print status words",
		main_src.contains("BattleRead.status_words"))
	check("main move tiles from spec",
		main_src.contains("BattleRead.tile_spec(\"move\")"))
	check("main attack diamonds from spec",
		main_src.contains("BattleRead.tile_spec(\"attack\")"))
	check("no decor scatter on playable tiles",
		not main_src.contains("Decor scatter"))
	check("no log or hint bar built",
		not main_src.contains("_hint_panel")
		and not main_src.contains("_log_label")
		and not main_src.contains("_think_label")
		and not main_src.contains("hint_text"))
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
	check("mini word net moment any stunned wild",
		BattleRead.mini_word({"stun_turns": 1,
			"wild": true}) == "NET IT")
	check("mini word stunned plain",
		BattleRead.mini_word({"stun_turns": 1}) == "STUNNED")
	check("mini word no keep word",
		BattleRead.mini_word({"keep": true}) == "")
	check("mini word ko",
		BattleRead.mini_word({"ko": true,
			"stun_turns": 1}) == "KO")
	check("mini word quiet when nothing to say",
		BattleRead.mini_word({"statuses": {"poison": {}},
			"trait": "stonebelly"}) == "")
	check("strip faces carry no names",
		not BattleRead.chip_shows_name(0)
			and not BattleRead.chip_shows_name(1)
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
	check("main strip faces from spec",
		main_src.contains("IconSet.unit_icon"))

	# Bottom orders: portrait two readable rows,
	# landscape one compact row, no hint or log row.
	var tall := BattleRead.order_layout(6, false)
	var wide := BattleRead.order_layout(6, true)
	check("skill cards half frame portrait",
		tall["skills"][0][2] - tall["skills"][0][0] >= 330.0
		and tall["skills"][1][2] <= 704.0)
	check("landscape skill cards shrunk beside utility",
		wide["skills"][0][2] - wide["skills"][0][0] >= 260.0
		and wide["skills"][0][2] - wide["skills"][0][0] <= 320.0
		and wide["utility"][5][2] <= 1264.0)
	check("landscape one row skills utility same top",
		wide["skills"][0][1] == wide["utility"][0][1]
		and wide["skills"][0][3] == wide["utility"][0][3])
	check("landscape stack compact field gets frame",
		absf(float(wide["panel_top"])) <= 100.0
		and absf(float(tall["panel_top"])) <= 204.0)
	check("no hint row in layout spec",
		not tall.has("hint_top") and not wide.has("hint_top"))
	check("utility six fit portrait",
		tall["utility"].size() == 6
		and tall["utility"][5][2] <= 704.0
		and tall["utility"][0][2] - tall["utility"][0][0] >= 100.0)
	check("utility four wider than six portrait",
		BattleRead.order_layout(4, false)["utility"][0][2]
		> tall["utility"][0][2])
	check("landscape four utility skill cards roomier",
		BattleRead.order_layout(4, true)["skills"][0][2]
		- BattleRead.order_layout(4, true)["skills"][0][0]
		> wide["skills"][0][2] - wide["skills"][0][0])
	check("order icons clear both orientations",
		tall["skill_icon"] >= 56
		and tall["utility_icon"] >= 36
		and wide["skill_icon"] >= 44
		and wide["utility_icon"] >= 30)
	check("portrait utility row below skills no overlap",
		tall["utility"][0][1] >= tall["skills"][0][3])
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

	# Blue move tiles promise a tap that walks. They show
	# only while that tap can fire: your actor, by hand,
	# not yet moved. Wild turn, Auto, and after the hand
	# move they lied; tap refused all three.
	check("move tiles show on your unmoved actor",
		BattleRead.move_tiles_shown(
			{"team": "player", "moved_by_hand": false},
			false))
	check("move tiles hide on wild turn",
		not BattleRead.move_tiles_shown(
			{"team": "wild", "moved_by_hand": false},
			false))
	check("move tiles hide after hand move",
		not BattleRead.move_tiles_shown(
			{"team": "player", "moved_by_hand": true},
			false))
	check("move tiles hide under auto",
		not BattleRead.move_tiles_shown(
			{"team": "player", "moved_by_hand": false},
			true))
	check("move tiles hide with no actor",
		not BattleRead.move_tiles_shown({}, false))
	check("main move tiles gated by spec",
		main_src.contains("BattleRead.move_tiles_shown"))

	# Skill why wraps to two lines on the longest
	# cards (Ram numbers, Smoke Veil). The why area
	# must hold both lines whole in both orientations:
	# font height runs about 1.45x font size, measured
	# on the render (16 -> 23, 14 -> 20), so two lines
	# plus spacing must fit the card height left over.
	for wide_why in [false, true]:
		var fit: Dictionary = BattleRead.why_fit(wide_why)
		var card_h := 76.0 if wide_why else 92.0
		var why_h := card_h - float(fit["top"]) \
			+ float(fit["bottom"])
		var two_lines := 2.0 * (1.45 * float(fit["font"])
			+ float(fit["line_spacing"]))
		check("why holds two lines %s" % (
				"landscape" if wide_why else "portrait"),
			why_h >= two_lines)
		check("why font readable %s" % (
				"landscape" if wide_why else "portrait"),
			int(fit["font"]) >= 13)
	check("main why fit from spec",
		main_src.contains("BattleRead.why_fit"))

	# Card numbers tell the truth (watchdog audit):
	# matchup word, shield, veil miss, break cap.
	# Preview must equal what head_attack then does.
	for case in ["plain", "shield", "veil", "break",
			"gate", "stunned"]:
		var b = Battle.new()
		b.set_seed(7)
		var atk := Creatures.starter("kiln",
			Vector2i(5, 10), "atk")
		var prey := Creatures.starter("briar",
			Vector2i(6, 10), "prey")
		prey["team"] = "wild"
		prey["wild"] = true
		b.setup([atk, prey], Battle.FIELD_W,
			Battle.FIELD_H)
		var a: Dictionary = b.unit("atk")
		var t: Dictionary = b.unit("prey")
		match case:
			"shield":
				t["shield"] = 5
			"veil":
				t["statuses"]["smoke_veil"] = {}
			"break":
				t["hp"] = 3
				t["poise"] = float(t["poise_max"]) - 1.0
			"gate":
				t["stun_gate"] = true
				t["poise"] = float(t["poise_max"]) - 4.0
			"stunned":
				t["stun_turns"] = 2
		var prev: Dictionary = b.head_preview(a, t)
		var hp0 := int(t["hp"])
		var hit: Dictionary = b.head_attack("atk",
			"prey", {"no_crit": true})
		check("card preview %s matchup strong" % case,
			int(prev["matchup"]) == 1)
		check("card preview %s damage is real" % case,
			int(prev["damage"]) == hp0 - int(t["hp"]))
		if case == "veil":
			check("card preview veil will miss",
				bool(prev["veil_miss"])
				and bool(hit.get("missed", false))
				and float(prev["poise"]) == 0.0)
		elif case == "break":
			check("card preview break capped alive",
				bool(prev["will_break"])
				and int(prev["damage"]) <= 2
				and bool(hit["broke"])
				and int(t["hp"]) > 0)
		elif case == "shield":
			check("card preview shield eats first",
				int(prev["shield_absorbed"]) == 5)
		elif case == "gate":
			check("card preview gate caps poise",
				float(prev["poise"]) == 3.0
				and float(t["poise"])
					== float(t["poise_max"]) - 1.0)
		elif case == "stunned":
			check("card preview stunned no poise",
				float(prev["poise"]) == 0.0)
		else:
			check("card preview plain poise real",
				float(prev["poise"])
					== float(hit["poise"]))
	check("preview matchup strong word",
		BattleRead.preview_text(true, 17, 36, false,
			"Head", 1).contains("strong"))
	check("preview matchup weak word",
		BattleRead.preview_text(true, 9, 17, false,
			"Head", -1).contains("weak"))
	check("preview matchup even word",
		BattleRead.preview_text(true, 12, 24, false,
			"Head", 0).contains("even"))
	check("preview veil says will miss",
		BattleRead.preview_text(true, 0, 0, false,
			"Head", 1, "veil").contains("will miss"))
	check("head why matchup word",
		BattleRead.skill_why("head", "ember_lob",
			"Ember Lob", 4, "foe", "Briar", true, 17,
			36.0, 1).contains("strong"))
	check("head why veil will miss",
		BattleRead.skill_why("head", "ember_lob",
			"Ember Lob", 4, "foe", "Briar", true, 0,
			0.0, 1, "veil").contains("will miss"))
	check("main card numbers from core preview",
		main_src.contains("battle.head_preview"))
	check("main target card wraps preview whole",
		main_src.contains("_target_label.autowrap_mode"))

	# No gambits, no Auto before first capture (TODO 5):
	# the card names the earn source while locked, and
	# the victory that earns them says so once.
	check("card gambits locked names earn source",
		BattleRead.gambit_card_text(false, 0)
		== "Gambits: capture your first creature")
	check("card gambits unlocked counts lines",
		BattleRead.gambit_card_text(true, 3)
		== "Gambits: 3 lines")
	check("card gambits one line singular",
		BattleRead.gambit_card_text(true, 1)
		== "Gambits: 1 line")
	check("first capture victory names unlock",
		BattleRead.victory_text("player", 1, true)
		.contains("Gambits and Auto unlocked"))
	check("later capture victory no unlock word",
		not BattleRead.victory_text("player", 1, false)
		.contains("unlocked"))
	check("first capture flag needs a capture",
		not BattleRead.victory_text("player", 0, true)
		.contains("unlocked"))
	check("defeat victory unchanged",
		BattleRead.victory_text("wild", 0, true)
		.contains("Knocked out, never lost"))
	check("main victory reads pure text",
		main_src.contains("BattleRead.victory_text"))
	check("main remembers locked at start",
		main_src.contains("_gambits_locked_at_start"))
	var roster_src := FileAccess.get_file_as_string(
		"res://roster.gd")
	check("roster card reads pure gambit text",
		roster_src.contains("BattleRead.gambit_card_text"))

	# Bond and XP words (TODO 6): level/XP reach the card
	# and the victory panel, caps read as caps, junk clamps.
	check("growth card names level xp bond",
		BattleRead.growth_card_text(
			{"level": 4, "xp": 30, "bond": 2})
		== "Lv 4 · XP 30/400 · bond 2/3")
	check("growth card caps read max and full",
		BattleRead.growth_card_text(
			{"level": 10, "xp": 999, "bond": 3})
		== "Lv 10 max · bond full")
	check("growth card junk clamps",
		BattleRead.growth_card_text(
			{"level": 99, "xp": -5, "bond": 7})
		== "Lv 10 max · bond full"
		and BattleRead.growth_card_text({})
		== "Lv 1 · XP 0/100 · bond 0/3")
	check("victory names xp and level up",
		BattleRead.victory_text("player", 1, false, 40,
			["Ember Pup"]).contains("Squad earned 40 XP")
		and BattleRead.victory_text("player", 1, false, 40,
			["Ember Pup"]).contains("Level up: Ember Pup"))
	check("defeat still names earned xp",
		BattleRead.victory_text("wild", 0, false, 10, [])
		.contains("Squad earned 10 XP"))
	check("no xp no growth line",
		not BattleRead.victory_text("player", 1, false)
		.contains("XP"))
	check("roster card reads pure growth text",
		roster_src.contains("BattleRead.growth_card_text"))
	check("main victory passes resolved xp",
		main_src.contains("_battle_xp")
		and main_src.contains("_battle_level_ups"))

	# Lineage words (TODO 7): parents lived only as ids
	# and codex rows no surface showed; the card names
	# them, ancestry species cover a missing codex row,
	# and a creature with no parents says so plain.
	check("lineage first of its line",
		BattleRead.lineage_card_text({"lineage": []})
		== "Lineage: first of its line")
	check("lineage names codex parents",
		BattleRead.lineage_card_text(
			{"lineage": ["k1", "s1"]},
			[{"id": "k1", "name": "Ember Pup"},
				{"id": "s1", "name": "Crag Turtle"}])
		== "Parents: Ember Pup + Crag Turtle")
	check("lineage ancestry covers missing codex",
		BattleRead.lineage_card_text(
			{"lineage": ["k1", "gone"],
				"look": {"ancestry": ["Ember Pup",
					"Crag Turtle"]}},
			[{"id": "k1", "name": "Ember Pup"}])
		== "Parents: Ember Pup + Crag Turtle")
	check("lineage unresolved stays honest",
		BattleRead.lineage_card_text(
			{"lineage": ["gone_a", "gone_b"]}, [])
		== "Parents: kept in the lineage codex")
	check("lineage junk clamps",
		BattleRead.lineage_card_text(
			{"lineage": "k1"}, "nope")
		== "Lineage: first of its line"
		and BattleRead.lineage_card_text(
			{"lineage": ["k1", "s1"]},
			["junk", {"id": "k1", "name": ""},
				{"id": "s1", "name": "Crag Turtle"}])
		== "Parents: kept in the lineage codex")
	check("roster card reads pure lineage text",
		roster_src.contains("BattleRead.lineage_card_text"))

	print("BATTLE_READ %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
