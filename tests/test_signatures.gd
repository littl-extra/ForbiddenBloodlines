extends SceneTree
## Signature gates: the 21 fusion signatures do what the design
## doc says. Each supplies its own effect, no part required.
## Run: godot --headless --fixed-fps 60 -s tests/test_signatures.gd

const Battle = preload("res://src/battle.gd")
const Bloodlines = preload("res://src/bloodlines.gd")

var fails := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if ok:
		passes += 1
	else:
		fails += 1


func hybrid(id: String, dominant: String, second: String, team: String, pos: Vector2i) -> Dictionary:
	return {
		"id": id, "name": id, "team": team, "wild": team == "wild",
		"tier": 2, "dominant": dominant, "second": second,
		"parts": Bloodlines.OWN_PARTS[dominant].duplicate(),
		"trait": "", "pos": pos, "stats": Bloodlines.BASE_STATS.duplicate(),
		"lineage": [], "assignment": "squad",
	}


func plain(id: String, dominant: String, team: String, pos: Vector2i) -> Dictionary:
	return hybrid(id, dominant, "", team, pos)


func _init() -> void:
	# Heat Sink stacks on hits taken, spends on attack.
	var b = Battle.new()
	b.setup([hybrid("hs", "kiln", "shell", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(3, 2))])
	check("signature looked up", b.signature_name(b.unit("hs")) == "Heat Sink")
	b.head_attack("foe", "hs", {"no_crit": true})
	check("heat sink stacks when hit", int(b.unit("hs")["heat_stacks"]) == 1)
	var boosted: int = b.damage_preview(b.unit("hs"), b.unit("foe"))
	b.unit("hs")["heat_stacks"] = 0
	var plain_dmg: int = b.damage_preview(b.unit("hs"), b.unit("foe"))
	check("heat sink boosts next attack", boosted > plain_dmg)

	# Everburn fire never burns out, capped at four.
	b = Battle.new()
	b.setup([hybrid("eb", "kiln", "kiln", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(4, 2))])
	b.unit("eb")["parts"]["head"] = "ember_lob"
	b.head_attack("eb", "foe", {"no_crit": true})
	check("everburn leaves permanent fire",
		b.fire_tiles().has(Vector2i(4, 2)) and bool(b.fire_tiles()[Vector2i(4, 2)].get("permanent", false)))

	# Firestorm burns and shoves.
	b = Battle.new()
	b.setup([hybrid("fs", "kiln", "gale", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(3, 2))])
	b.head_attack("fs", "foe", {"no_crit": true})
	check("firestorm burns", b.unit("foe")["statuses"].has("burn"))
	check("firestorm shoves", b.unit("foe")["pos"] == Vector2i(4, 2))

	# Thunderhead shocks target and neighbors.
	b = Battle.new()
	b.setup([hybrid("th", "gale", "gale", "player", Vector2i(2, 2)),
		plain("foe", "kiln", "wild", Vector2i(3, 2)),
		plain("foe2", "kiln", "wild", Vector2i(3, 3))])
	b.unit("foe")["ct"] = 50.0
	b.unit("foe2")["ct"] = 50.0
	b.head_attack("th", "foe", {"no_crit": true})
	check("thunderhead shocks target", float(b.unit("foe")["ct"]) == 30.0)
	check("thunderhead shocks neighbor", float(b.unit("foe2")["ct"]) == 30.0)

	# Septic Bite crit pops poison.
	b = Battle.new()
	b.setup([hybrid("sb", "fang", "mire", "player", Vector2i(2, 2)),
		plain("foe", "gale", "wild", Vector2i(3, 2))])
	b.apply_status(b.unit("foe"), "poison", 3, "sb")
	b.apply_status(b.unit("foe"), "poison", 3, "sb")
	var hp_before: int = b.unit("foe")["hp"]
	b.head_attack("sb", "foe", {"force_crit": true})
	check("septic bite pops poison", not b.unit("foe")["statuses"].has("poison"))
	check("septic pop deals damage", int(b.unit("foe")["hp"]) < hp_before)

	# Marsh Gas detonates poison in a blast.
	b = Battle.new()
	b.setup([hybrid("mg", "kiln", "mire", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(3, 2)),
		plain("foe2", "briar", "wild", Vector2i(3, 3))])
	b.apply_status(b.unit("foe"), "poison", 3, "mg")
	var neighbor_hp: int = b.unit("foe2")["hp"]
	b.head_attack("mg", "foe", {"no_crit": true})
	check("marsh gas clears poison", not b.unit("foe")["statuses"].has("poison"))
	check("marsh gas blasts neighbor", int(b.unit("foe2")["hp"]) < neighbor_hp)

	# The filling hit cannot kill, riders included: a Septic
	# pop or Marsh blast on the breaking hit leaves the prey
	# at 1 HP, stunned, nettable. Neighbors still take theirs.
	b = Battle.new()
	b.setup([hybrid("sb", "fang", "mire", "player", Vector2i(2, 2)),
		plain("foe", "gale", "wild", Vector2i(3, 2))])
	b.apply_status(b.unit("foe"), "poison", 3, "sb")
	b.apply_status(b.unit("foe"), "poison", 3, "sb")
	b.apply_status(b.unit("foe"), "poison", 3, "sb")
	b.unit("foe")["hp"] = 3
	b.unit("foe")["poise"] = float(b.unit("foe")["poise_max"]) - 1.0
	b.head_attack("sb", "foe", {"force_crit": true})
	check("septic pop cannot kill on the breaking hit",
		int(b.unit("foe")["hp"]) == 1
		and int(b.unit("foe")["stun_turns"]) > 0
		and not bool(b.unit("foe")["dead"]))
	b = Battle.new()
	b.setup([hybrid("mg", "kiln", "mire", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(3, 2)),
		plain("foe2", "briar", "wild", Vector2i(3, 3))])
	b.apply_status(b.unit("foe"), "poison", 3, "mg")
	b.apply_status(b.unit("foe"), "poison", 3, "mg")
	b.apply_status(b.unit("foe"), "poison", 3, "mg")
	b.unit("foe")["hp"] = 3
	b.unit("foe")["poise"] = float(b.unit("foe")["poise_max"]) - 1.0
	b.unit("foe2")["hp"] = 3
	b.head_attack("mg", "foe", {"no_crit": true})
	check("marsh blast spares the breaking prey, not neighbors",
		int(b.unit("foe")["hp"]) == 1
		and int(b.unit("foe")["stun_turns"]) > 0
		and bool(b.unit("foe2")["dead"]))

	# Blood Furnace: bleeding foes burn, kill refunds CT.
	b = Battle.new()
	b.setup([hybrid("bf", "kiln", "fang", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(3, 2))])
	b.apply_status(b.unit("foe"), "bleed", 2)
	b.head_attack("bf", "foe", {"no_crit": true})
	check("blood furnace burns bleeding foe", b.unit("foe")["statuses"].has("burn"))
	b.unit("foe")["hp"] = 1
	b.unit("foe")["stun_gate"] = true
	b.unit("bf")["ct"] = 0.0
	b.head_attack("bf", "foe", {"no_crit": true})
	check("blood furnace kill refunds 40 CT", float(b.unit("bf")["ct"]) == 40.0)

	# Alpha kill gives adjacent allies CT.
	b = Battle.new()
	b.setup([hybrid("al", "fang", "fang", "player", Vector2i(2, 2)),
		plain("ally", "shell", "player", Vector2i(2, 3)),
		plain("foe", "gale", "wild", Vector2i(3, 2))])
	b.unit("foe")["hp"] = 1
	b.unit("foe")["stun_gate"] = true
	b.head_attack("al", "foe", {"no_crit": true})
	check("alpha kill feeds ally CT", float(b.unit("ally")["ct"]) == 20.0)

	# Immovable: no knockback, no frontal poise.
	b = Battle.new()
	b.setup([plain("rammer", "shell", "player", Vector2i(2, 2)),
		hybrid("im", "shell", "shell", "wild", Vector2i(3, 2))])
	b.unit("im")["facing"] = Vector2i(-1, 0)
	check("immovable frontal poise zero",
		b.poise_preview(b.unit("rammer"), b.unit("im")) == 0.0)
	b.head_attack("rammer", "im", {"no_crit": true})
	check("immovable not pushed", b.unit("im")["pos"] == Vector2i(3, 2))

	# Snare Hunter poise on rooted foes.
	b = Battle.new()
	b.setup([hybrid("sh", "briar", "fang", "player", Vector2i(2, 2)),
		plain("foe", "shell", "wild", Vector2i(3, 2))])
	var base_poise: float = b.poise_preview(b.unit("sh"), b.unit("foe"))
	b.apply_status(b.unit("foe"), "root", 1)
	check("snare hunter poise up on rooted",
		b.poise_preview(b.unit("sh"), b.unit("foe")) > base_poise * 1.4)

	# Counterbite strikes back once.
	b = Battle.new()
	b.setup([plain("atk", "kiln", "player", Vector2i(2, 2)),
		plain("victim", "gale", "wild", Vector2i(3, 2)),
		hybrid("cb", "shell", "fang", "wild", Vector2i(2, 3))])
	var atk_hp: int = b.unit("atk")["hp"]
	b.head_attack("atk", "victim", {"no_crit": true})
	check("counterbite strikes back", int(b.unit("atk")["hp"]) < atk_hp)
	var atk_hp2: int = b.unit("atk")["hp"]
	b.head_attack("atk", "victim", {"no_crit": true})
	check("counterbite once between turns", int(b.unit("atk")["hp"]) == atk_hp2)

	# Tar Pit drags CT at end of turn beside it.
	b = Battle.new()
	b.setup([plain("walker", "gale", "player", Vector2i(2, 2)),
		hybrid("tp", "shell", "mire", "wild", Vector2i(3, 2))])
	b.unit("walker")["ct"] = 100.0
	b.act("walker")
	check("tar pit drags 25 CT", float(b.unit("walker")["ct"]) <= 50.0)

	# Seedstorm sprouts briar where it crosses.
	b = Battle.new()
	b.setup([hybrid("ss", "briar", "gale", "player", Vector2i(1, 2)),
		plain("foe", "shell", "wild", Vector2i(6, 2))])
	b.move_unit("ss", Vector2i(4, 2))
	check("seedstorm leaves briar", b._briar.size() >= 3)

	# World-Root ring heals allies; Ironroot shields neighbors.
	b = Battle.new()
	b.setup([hybrid("wr", "briar", "briar", "player", Vector2i(2, 2)),
		plain("ally", "shell", "player", Vector2i(2, 3)),
		plain("foe", "kiln", "wild", Vector2i(6, 2))])
	b.unit("ally")["hp"] = 30
	b._end_turn_tiles(b.unit("wr"))
	check("world-root heals adjacent ally", int(b.unit("ally")["hp"]) > 30)
	b = Battle.new()
	b.setup([hybrid("ir", "briar", "shell", "player", Vector2i(2, 2)),
		plain("ally", "gale", "player", Vector2i(2, 3)),
		plain("foe", "kiln", "wild", Vector2i(6, 2))])
	b.unit("ir")["moved_this_turn"] = false
	b._end_turn_tiles(b.unit("ir"))
	check("ironroot shields neighbor", int(b.unit("ally")["shield"]) == 10)

	# Ironroot stillness through real turns: a moving turn earns
	# no regen or shield, and holding still the next turn earns
	# both again. Sap skin ticks 5 at each turn start, so the
	# stillness heal is the second 5. Driving act(), not the
	# flag by hand, is the point: the flag once stuck true for
	# the whole fight after the first move.
	b = Battle.new()
	b.setup([hybrid("ir", "briar", "shell", "player", Vector2i(2, 2)),
		plain("ally", "gale", "player", Vector2i(2, 6)),
		plain("foe", "shell", "wild", Vector2i(5, 2))])
	b.unit("ir")["max_hp"] = 100
	b.unit("ir")["hp"] = 50
	b.act("ir", "head")
	check("ironroot moving turn earns no stillness",
		int(b.unit("ir")["hp"]) == 55
		and int(b.unit("ally")["shield"]) == 0)
	b.unit("ally")["pos"] = b.neighbors(b.unit("ir")["pos"])[0]
	b.act("ir", "wait")
	check("ironroot holding still heals again",
		int(b.unit("ir")["hp"]) == 65)
	check("ironroot holding still shields again",
		int(b.unit("ally")["shield"]) == 10)

	# Plaguebearer poison spreads on death.
	b = Battle.new()
	b.setup([hybrid("pb", "mire", "mire", "player", Vector2i(2, 2)),
		plain("foe", "kiln", "wild", Vector2i(3, 2)),
		plain("foe2", "kiln", "wild", Vector2i(3, 3))])
	b.apply_status(b.unit("foe"), "poison", 3, "pb")
	b.unit("foe")["hp"] = 1
	b.unit("foe")["stun_gate"] = true
	b.head_attack("pb", "foe", {"no_crit": true})
	check("plague spreads on death", b.unit("foe2")["statuses"].has("poison"))

	# Miasma: Shock spreads the target's poison, a plain hit
	# does not, and a blocked shock spreads nothing.
	b = Battle.new()
	b.setup([hybrid("mi", "gale", "mire", "player", Vector2i(2, 2)),
		plain("foe", "kiln", "wild", Vector2i(3, 2)),
		plain("foe2", "kiln", "wild", Vector2i(3, 3))])
	b.apply_status(b.unit("foe"), "poison", 3, "mi")
	b.unit("mi")["parts"]["head"] = "rend"
	b.head_attack("mi", "foe", {"no_crit": true})
	check("miasma plain hit does not spread",
		not b.unit("foe2")["statuses"].has("poison"))
	b.unit("mi")["parts"]["head"] = "arc_beak"
	b.head_attack("mi", "foe", {"no_crit": true})
	check("miasma shock spreads poison",
		b.unit("foe2")["statuses"].has("poison"))
	b = Battle.new()
	b.setup([hybrid("mi", "gale", "mire", "player", Vector2i(2, 2)),
		plain("foe", "kiln", "wild", Vector2i(3, 2)),
		plain("foe2", "kiln", "wild", Vector2i(3, 3))])
	b.apply_status(b.unit("foe"), "poison", 3, "mi")
	b.unit("foe")["shocked_since_turn"] = true
	b.head_attack("mi", "foe", {"no_crit": true})
	check("miasma locked shock does not spread",
		not b.unit("foe2")["statuses"].has("poison"))
	b = Battle.new()
	b.setup([hybrid("mi", "gale", "mire", "player", Vector2i(2, 2)),
		hybrid("foe", "kiln", "gale", "wild", Vector2i(3, 2)),
		plain("foe2", "kiln", "wild", Vector2i(3, 3))])
	b.apply_status(b.unit("foe"), "poison", 3, "mi")
	b.head_attack("mi", "foe", {"no_crit": true})
	check("miasma immune shock does not spread",
		not b.unit("foe2")["statuses"].has("poison"))

	# Raptor moves again after a poise break: a real second
	# move to high ground, no CT refund.
	b = Battle.new()
	b.setup([hybrid("rp", "fang", "gale", "player", Vector2i(2, 2)),
		plain("foe", "gale", "wild", Vector2i(3, 2))],
		9, 12, {Vector2i(2, 4): 2})
	b.unit("foe")["poise"] = float(b.unit("foe")["poise_max"]) - 1.0
	b.unit("rp")["ct"] = 100.0
	var raptor_result: Dictionary = b.act("rp", "head")
	check("raptor break moves again to high ground",
		bool(raptor_result["broke"])
		and b.unit("rp")["pos"] == Vector2i(2, 4)
		and b.level_at(b.unit("rp")["pos"]) == 2)
	check("raptor second move is not a CT refund",
		float(b.unit("rp")["ct"]) == 0.0)
	b = Battle.new()
	b.setup([hybrid("rp", "fang", "gale", "player", Vector2i(2, 2)),
		plain("foe", "gale", "wild", Vector2i(3, 2))],
		9, 12, {Vector2i(2, 4): 2})
	b.unit("rp")["ct"] = 100.0
	b.act("rp", "head")
	check("raptor without a break does not move again",
		b.unit("rp")["pos"] == Vector2i(2, 2))

	# Signature tells: a signature that did something reports
	# itself for the burst and name floater; a conditional one
	# that never fired stays silent. Drain clears the slate.
	b = Battle.new()
	b.setup([hybrid("eb", "kiln", "kiln", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(4, 2))])
	b.unit("eb")["parts"]["head"] = "ember_lob"
	b.head_attack("eb", "foe", {"no_crit": true})
	var events: Array = b.drain_signature_events()
	check("fired signature reports itself",
		events.size() == 1 and String(events[0]["name"]) == "Everburn"
		and String(events[0]["unit"]) == "eb")
	check("drain clears signature events",
		b.drain_signature_events().is_empty())
	b = Battle.new()
	b.setup([hybrid("mg", "kiln", "mire", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(3, 2))])
	b.head_attack("mg", "foe", {"no_crit": true})
	check("unfired conditional signature stays silent",
		b.drain_signature_events().is_empty())
	b.apply_status(b.unit("foe"), "poison", 3, "mg")
	b.head_attack("mg", "foe", {"no_crit": true})
	events = b.drain_signature_events()
	check("marsh gas reports when it detonates",
		events.size() == 1 and String(events[0]["name"]) == "Marsh Gas")
	# act() carries the events to the scene, end-of-turn
	# signatures included, one per creature.
	b = Battle.new()
	b.setup([hybrid("wr", "briar", "briar", "player", Vector2i(2, 2)),
		plain("foe", "kiln", "wild", Vector2i(6, 6))])
	b.unit("wr")["ct"] = 100.0
	var wr_result: Dictionary = b.act("wr", "wait")
	var wr_events: Array = wr_result.get("signature_events", [])
	check("act carries end-of-turn signature events",
		wr_events.size() == 1
		and String(wr_events[0]["name"]) == "World-Root")
	# A plain creature never reports a signature.
	b = Battle.new()
	b.setup([plain("p1", "kiln", "player", Vector2i(2, 2)),
		plain("foe", "briar", "wild", Vector2i(3, 2))])
	b.head_attack("p1", "foe", {"no_crit": true})
	check("plain creature reports no signature",
		b.drain_signature_events().is_empty())

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
