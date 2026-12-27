extends SceneTree
## Capture math pins (Micheal, 2026-12-26: zero net
## opportunity, died first, Keep useless, Shove silly,
## CT massive no cards icons only). Sim first, then
## numbers: every starter and You against every wild
## species base, stun hits strictly before kill hits,
## no crit one-shot, window holds real player turns,
## any stunned wild nets, squad never eats the window,
## overkill only by tapped name, Club poise only.

const Battle = preload("res://src/battle.gd")
const BattleRead = preload("res://src/battle_read.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")
const IconSet = preload("res://src/icon_set.gd")

var passes := 0
var fails := 0


func check(label: String, ok: bool) -> void:
	if ok:
		passes += 1
		print("PASS ", label)
	else:
		fails += 1
		print("FAIL ", label)


func _pair(atk_line: String, def_line: String) -> Dictionary:
	var battle = Battle.new()
	battle.set_seed(7)
	var atk: Dictionary
	if atk_line == "you":
		atk = Creatures.starter("kiln", Vector2i(5, 10), "you")
		atk["name"] = "You"
		atk["player_avatar"] = true
		atk["stats"] = {"hp": 80, "power": 18, "guard": 8,
			"speed": 10, "poise": 50}
	else:
		atk = Creatures.starter(atk_line, Vector2i(5, 10), "atk")
	var prey := Creatures.starter(def_line, Vector2i(6, 10), "prey")
	prey["team"] = "wild"
	prey["wild"] = true
	battle.setup([atk, prey], Battle.FIELD_W, Battle.FIELD_H)
	return {"battle": battle, "atk": battle.unit("you" if atk_line == "you" else "atk"),
		"prey": battle.unit("prey")}


func _init() -> void:
	# Sim table: stun before death, every pair, You too.
	var worst_stun := 0
	var pairs := 0
	for atk_line in Bloodlines.WHEEL + ["you"]:
		for def_line in Bloodlines.WHEEL:
			var row := _pair(String(atk_line), String(def_line))
			var battle = row["battle"]
			var atk: Dictionary = row["atk"]
			var prey: Dictionary = row["prey"]
			var dmg: int = battle.damage_preview(atk, prey)
			var crit_dmg: int = battle.damage_preview(atk, prey, true)
			var poi: float = battle.poise_preview(atk, prey)
			var stun_hits := int(ceil(float(prey["poise_max"]) / poi))
			var kill_hits := int(ceil(float(prey["hp"]) / float(dmg)))
			worst_stun = maxi(worst_stun, stun_hits)
			pairs += 1
			check("sim %s into %s stuns %d before kill %d" % [
				atk_line, def_line, stun_hits, kill_hits],
				stun_hits < kill_hits)
			check("sim %s into %s crit %d never one-shots %d" % [
				atk_line, def_line, crit_dmg, int(prey["hp"])],
				crit_dmg < int(prey["hp"]))
	check("sim covered every pair", pairs == 42)
	check("sim slowest stun is four hits", worst_stun == 4)
	# Positive control: old weak poise really was slow.
	check("poise weak mult lifted", Bloodlines.poise_mult("kiln", "mire") == 0.7)
	check("poise strong mult plain", Bloodlines.poise_mult("kiln", "briar") == 1.5)

	# Any stunned wild nets, no flag anywhere.
	var row := _pair("kiln", "shell")
	var battle = row["battle"]
	var prey: Dictionary = row["prey"]
	check("net not ready awake", battle.net_ready_foe().is_empty())
	prey["stun_turns"] = 2
	check("net ready any stunned wild no flag",
		String(battle.net_ready_foe().get("id", "")) == "prey")
	prey["warlord"] = true
	check("net never warlord", battle.net_ready_foe().is_empty())
	prey["warlord"] = false
	var net_result: Dictionary = battle.throw_net("atk", "prey")
	check("net captures unflagged stunned wild",
		bool(net_result["ok"]) and bool(prey["captured"]))

	# Break window: CT reset, two lost turns, real turns.
	var row2 := _pair("shell", "fang")
	var b2 = row2["battle"]
	var prey2: Dictionary = row2["prey"]
	prey2["ct"] = 99.0
	prey2["poise"] = float(prey2["poise_max"]) - 1.0
	var hit: Dictionary = b2.head_attack("atk", "prey")
	check("break lands", bool(hit["broke"]))
	check("break stuns two turns", int(prey2["stun_turns"]) == 2)
	check("break resets ct phase", float(prey2["ct"]) <= 0.0)
	check("break hit cannot kill", int(prey2["hp"]) > 0)

	# Squad protection: auto head never eats the window,
	# tapped name is deliberate overkill.
	var row3 := _pair("kiln", "gale")
	var b3 = row3["battle"]
	var prey3: Dictionary = row3["prey"]
	prey3["stun_turns"] = 2
	prey3["hp"] = 5
	var auto: Dictionary = b3.act("atk", "head")
	check("squad head spares stunned wild",
		int(prey3["hp"]) == 5 and String(auto.get("kind", "")) == "wait")
	var deliberate: Dictionary = b3.act("atk", "head", "prey")
	check("tapped stunned foe may be hit deliberate",
		String(deliberate.get("kind", "")) == "head"
		and int(prey3["hp"]) < 5)

	# Club: poise only, no damage, can break.
	var row4 := _pair("you", "mire")
	var b4 = row4["battle"]
	var prey4: Dictionary = row4["prey"]
	b4.unit("you")["pos"] = Vector2i(5, 10)
	prey4["pos"] = Vector2i(6, 10)
	var hp_before := int(prey4["hp"])
	var club: Dictionary = b4.tail_skill("you", "prey")
	check("club lands poise only",
		bool(club["ok"]) and int(prey4["hp"]) == hp_before
		and float(prey4["poise"]) == Battle.CLUB_POISE)
	prey4["poise"] = float(prey4["poise_max"]) - 1.0
	var club2: Dictionary = b4.tail_skill("you", "prey")
	check("club breaks into net window",
		bool(club2.get("broke", false))
		and String(b4.net_ready_foe().get("id", "")) == "prey"
		and int(prey4["hp"]) == hp_before)
	var titles := BattleRead.order_titles(
		{"player_avatar": true}, "Ember Lob", "Smoke Veil")
	check("avatar verbs Strike and Club",
		titles["head"] == "Strike" and titles["tail"] == "Club")
	check("veil words plain",
		BattleRead.skill_why("tail", "smoke_veil", "Smoke Veil",
			3, "ally", "", false, 0, 0.0).contains("hide ally from ranged hits"))

	# Siphon: the other poise-filling hit. Its drain
	# cannot kill on the filling hit either, the break
	# reaches act() so the beat can fire, and the squad
	# never drains a stunned wild on its own.
	var row5 := _pair("mire", "shell")
	var b5 = row5["battle"]
	var prey5: Dictionary = row5["prey"]
	b5.apply_status(prey5, "poison", 3, "atk")
	prey5["hp"] = 3
	prey5["poise"] = float(prey5["poise_max"]) - 1.0
	var siphon: Dictionary = b5.tail_skill("atk", "prey")
	check("siphon filling hit cannot kill",
		bool(siphon["ok"]) and int(prey5["hp"]) > 0
		and bool(siphon.get("broke", false))
		and String(b5.net_ready_foe().get("id", "")) == "prey")
	check("siphon words name poise",
		BattleRead.skill_why("tail", "siphon", "Siphon",
			3, "foe", "", false, 0, 0.0).contains("poise"))
	var row6 := _pair("mire", "shell")
	var b6 = row6["battle"]
	var prey6: Dictionary = row6["prey"]
	b6.apply_status(prey6, "poison", 3, "atk")
	prey6["stun_turns"] = 2
	prey6["hp"] = 5
	var auto_tail: Dictionary = b6.act("atk", "tail")
	check("squad siphon spares stunned wild",
		int(prey6["hp"]) == 5
		and String(auto_tail.get("kind", "")) == "wait")
	var tapped_tail: Dictionary = b6.act("atk", "tail", "prey")
	check("tapped stunned foe may be drained deliberate",
		String(tapped_tail.get("kind", "")) == "tail"
		and int(prey6["hp"]) < 5)
	# Positive control: a tail break through act()
	# carries broke, like a head break already did.
	var row7 := _pair("you", "mire")
	var b7 = row7["battle"]
	var prey7: Dictionary = row7["prey"]
	prey7["poise"] = float(prey7["poise_max"]) - 1.0
	var club_act: Dictionary = b7.act("you", "tail", "prey")
	check("tail break reaches act result",
		String(club_act.get("kind", "")) == "tail"
		and bool(club_act.get("broke", false)))

	# Capture words: one verb, plain next step.
	var ready := BattleRead.capture_state({"player_turn": true,
		"nets": 3, "ready_name": "Pebble Goat", "any_wild": true})
	check("net word catch name",
		bool(ready["net_enabled"]) and ready["net_state"] == "catch Pebble")
	var staged := BattleRead.capture_state({"player_turn": true,
		"nets": 3, "selected_name": "Thorn Hare",
		"selected_wild": true, "any_wild": true})
	check("net word stun selected",
		not bool(staged["net_enabled"])
		and staged["net_state"] == "stun Thorn")
	check("capture state has no keep verb",
		not ready.has("keep_state") and not ready.has("keep_title"))

	# CT strip: icons only spec, player real face.
	var strip_now := BattleRead.strip_spec(0, "player")
	var strip_next := BattleRead.strip_spec(1, "wild")
	check("strip actor gold ring", bool(strip_now["ring"])
		and strip_now["fill"] == BattleRead.ACTOR)
	check("strip wild side border", not bool(strip_next["ring"])
		and strip_next["border"] == BattleRead.WILD)
	check("strip faces carry no names",
		not BattleRead.chip_shows_name(0)
		and not BattleRead.chip_shows_name(1))
	check("player face is cloak not creature head",
		IconSet.unit_icon({"player_avatar": true,
			"parts": {"head": "ember_lob"}}) == "icon_gear_cloak")
	check("creature face is own head",
		IconSet.unit_icon({"parts": {"head": "ram"}}) == "icon_part_ram")
	check("mini word net it any stunned wild",
		BattleRead.mini_word({"wild": true, "stun_turns": 2}) == "NET IT")
	check("status words carry no keep",
		not BattleRead.status_words({"stun_turns": 2}).contains("KEEP"))

	# Wiring needles: no Keep button, no Shove verb in main.
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	check("main has no keep button",
		not main_src.contains("_keep_button")
		and not main_src.contains("_toggle_keep"))
	check("main strip icons only",
		main_src.contains("BattleRead.strip_spec")
		and main_src.contains("IconSet.unit_icon"))
	check("main avatar why truth",
		main_src.contains("poise only, no damage, reach 2")
		and not main_src.contains("push a foe back"))
	print("CAPTUREMATH %d PASS %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
