extends RefCounted
## Battle readability spec: one pure table for who acts,
## who is next, whose side is whose, and what each tile
## tell means. Main builds geometry and panels from this;
## nothing here touches the core. Ideas from favorite
## tactics games, not homage: a face queue you can read
## at a glance, a gold actor you cannot miss, shape plus
## color on every tell, and plain button states.
##
## Color law, one job each:
## - Bright gold: the acting unit, NOW, nothing else.
## - Sky blue: your side, and blue move tiles only.
## - Dawn rose red: wild side, attack reach, target.
## - Capture green: net window, the capture moment.
## Shape backs color everywhere, so no tell is color-only:
## actor wears a double ring and a bobbing chevron, the
## target wears four corner brackets, attackable foes
## wear a flat diamond, move tiles are filled hexes.

const ACTOR := Color(1.0, 0.82, 0.25)
const PLAYER := Color(0.42, 0.80, 1.0)
const WILD := Color(1.0, 0.48, 0.42)
const TARGET := Color(1.0, 0.36, 0.52)
const NET_READY := Color(0.38, 0.95, 0.52)
const MOVE_FILL := Color(0.10, 0.42, 0.95, 0.38)
const MOVE_EDGE := Color(0.65, 0.88, 1.0, 0.95)
const PANEL := Color(0.086, 0.086, 0.188, 0.92)
const CREAM := Color(1.0, 0.961, 0.839)
const MUTED := Color(0.847, 0.792, 0.655)
const QUEUE_MAX := 8


static func side_color(team: String) -> Color:
	match team:
		"player":
			return PLAYER
		"wild":
			return WILD
	return MUTED


## Acting order from the core's own clock: CT fills by
## Speed to 100, so time to act is (100 - ct) / speed.
## Junk speed reads as 1, junk CT as 0, ties break by id
## so the queue never flickers between refreshes.
static func queue_order(units: Array,
		actor_id: String = "") -> Array:
	var rows: Array = []
	for u in units:
		if not (u is Dictionary):
			continue
		var ct := float(u.get("ct", 0.0))
		if not is_finite(ct):
			ct = 0.0
		var speed := float(u.get("speed", 1))
		if not is_finite(speed) or speed < 1.0:
			speed = 1.0
		rows.append({
			"id": String(u.get("id", "")),
			"wait": (100.0 - ct) / speed,
		})
	rows.sort_custom(func(a, b):
		if absf(float(a["wait"]) - float(b["wait"])) > 0.0001:
			return float(a["wait"]) < float(b["wait"])
		return String(a["id"]) < String(b["id"]))
	var ids: Array = []
	for row in rows:
		ids.append(row["id"])
	# Actor truth (Micheal screenshot, 2026-12-26): NOW
	# read Ember while the buttons read You. The queue
	# was sorted before the core clock advanced, and
	# wait math alone can crown a different unit than
	# next_actor picks once several counters overshoot.
	# The core actor leads, always; wait math orders
	# only who follows.
	if actor_id != "" and ids.has(actor_id):
		ids.erase(actor_id)
		ids.push_front(actor_id)
	return ids


## CT strip (Micheal, 2026-12-26: CT massive, no
## cards, icons only). One small face per unit in
## acting order, side-color border, gold ring on the
## actor, thin CT fill under the face. No tag, no
## name, no card. Names live on the actor line and
## the plates; the strip answers who is next only.
const STRIP_FACE_PX := 40
const STRIP_H := 56

static func strip_spec(index: int, team: String) -> Dictionary:
	if index <= 0:
		return {"fill": ACTOR, "border": Color(1.0, 0.95, 0.70),
			"ring": true, "face_px": STRIP_FACE_PX}
	return {"fill": PANEL, "border": side_color(team),
		"ring": false, "face_px": STRIP_FACE_PX}


## Names in chips and plates stay one short line.
static func short_name(name: String, max_chars: int = 11) -> String:
	var clean := name.strip_edges()
	if max_chars < 4:
		max_chars = 4
	if clean.length() <= max_chars:
		return clean
	return clean.substr(0, max_chars - 1) + "…"


static func hp_frac(hp: float, max_hp: float) -> float:
	if not is_finite(hp) or not is_finite(max_hp) or max_hp <= 0.0:
		return 0.0
	return clampf(hp / max_hp, 0.0, 1.0)


## HP bar color: side color while healthy, gold under
## half, rose under a quarter. The number stays on the
## plate; the bar is the glance.
static func hp_color(frac: float, team: String) -> Color:
	if not is_finite(frac):
		frac = 0.0
	if frac <= 0.25:
		return TARGET
	if frac <= 0.5:
		return ACTOR
	return side_color(team)


## Nameplate dress: actor gold and larger, target rose,
## sides tinted, flagged state words in gold. Junk team
## reads muted, never gold by accident.
static func plate_spec(team: String, is_actor: bool,
		is_target: bool, has_flags: bool) -> Dictionary:
	if is_actor:
		return {"modulate": ACTOR, "scale": 1.22,
			"outline": Color(0.10, 0.07, 0.0)}
	if is_target:
		return {"modulate": Color(1.0, 0.72, 0.78),
			"scale": 1.10, "outline": Color(0.16, 0.02, 0.06)}
	var base := CREAM if team == "player" else \
		(Color(1.0, 0.82, 0.78) if team == "wild" else MUTED)
	if has_flags:
		base = Color(1.0, 0.88, 0.45)
	return {"modulate": base, "scale": 1.0,
		"outline": Color(0.02, 0.016, 0.063)}


## State words for the plate second line. The old plate
## computed these flags and dropped them; this is the
## one formatter, so words and tint can never split.
static func status_words(u: Dictionary) -> String:
	var words: Array = []
	if int(u.get("stun_turns", 0)) > 0:
		words.append("STUNNED")
	if bool(u.get("ko", false)):
		words.append("KO")
	var statuses: Dictionary = u.get("statuses", {})
	var keys := statuses.keys()
	keys.sort()
	for status in keys:
		var word := String(status).replace("_", " ").to_upper()
		if String(status) == "poison":
			var stacks := int((statuses[status] as Dictionary) \
				.get("stacks", 1)) if statuses[status] is Dictionary else 1
			if stacks > 1:
				word += " x%d" % stacks
		words.append(word)
	if int(u.get("shield", 0)) > 0:
		words.append("SHIELD %d" % int(u["shield"]))
	if int(u.get("heat_stacks", 0)) > 0:
		words.append("HEAT x%d" % int(u["heat_stacks"]))
	return " · ".join(words)


## Tile tell spec by kind. Move is the only blue fill.
## Attack and net read on the foe, not as tile wash:
## a flat diamond for in-reach, a green ring for the
## net window, brackets for the chosen target.
## Blue move tiles promise a tap that walks, so they
## show only while that tap can fire: your actor, by
## hand, not yet moved this turn. Wild turn, Auto, and
## after the hand move, tap refuses; tiles must not
## promise what the hand cannot do. Same gate the tap
## handler pays, one read for paint and press.
static func move_tiles_shown(actor: Dictionary,
		auto_mode: bool) -> bool:
	if actor.is_empty() or auto_mode:
		return false
	return String(actor.get("team", "")) == "player" \
		and not bool(actor.get("moved_by_hand", false))


## No gambits, no Auto before first capture (TODO 5,
## Micheal 2026-12-25: manual first, automation earned).
## While locked the card names the earn source instead
## of a bare zero; the victory that earns them says so
## once, later captures keep the plain words.
static func gambit_card_text(unlocked: bool,
		lines: int) -> String:
	if not unlocked:
		return "Gambits: capture your first creature"
	var n := maxi(lines, 0)
	return "Gambits: %d line%s" % [n, "" if n == 1 else "s"]


## Growth words (TODO 6): level and XP lived only in core,
## no surface named them, and bond could read past its cap.
## One pure read for the card; junk clamps to shipped truth
## (levels 1 to 10, threshold 100 x level, bond full at 3).
static func growth_card_text(creature: Dictionary) -> String:
	var level := clampi(int(creature.get("level", 1)), 1, 10)
	var bond := clampi(int(creature.get("bond", 0)), 0, 3)
	var bond_word := "bond full" if bond >= 3 \
		else "bond %d/3" % bond
	if level >= 10:
		return "Lv 10 max · %s" % bond_word
	var xp := clampi(int(creature.get("xp", 0)), 0, 100 * level - 1)
	return "Lv %d · XP %d/%d · %s" % [level, xp, 100 * level,
		bond_word]


## Lineage words (TODO 7): parents lived only as ids
## on the child and rows in the codex no surface
## showed, so a fusion's history vanished at confirm.
## One pure read for the card: codex names first, the
## look genome ancestry species cover a missing row,
## unresolved parents stay honest, no parents reads
## as the start of a line. Junk clamps, never crashes.
static func lineage_card_text(creature: Dictionary,
		codex: Variant = []) -> String:
	var lineage: Variant = creature.get("lineage", [])
	if not lineage is Array or lineage.is_empty():
		return "Lineage: first of its line"
	var names_by_id := {}
	if codex is Array:
		for row in codex:
			if row is Dictionary:
				var row_name := String(
					row.get("name", "")).strip_edges()
				if row_name != "":
					names_by_id[String(row.get("id", ""))] \
						= row_name
	var look: Variant = creature.get("look", {})
	var ancestry: Array = []
	if look is Dictionary and look.get("ancestry") is Array:
		ancestry = look["ancestry"]
	var words: Array = []
	for i in lineage.size():
		var word := String(names_by_id.get(
			String(lineage[i]), ""))
		if word == "" and i < ancestry.size():
			word = String(ancestry[i]).strip_edges()
		if word == "":
			return "Parents: kept in the lineage codex"
		words.append(word)
	return "Parents: " + " + ".join(words)


static func victory_text(winner: String, captured: int,
		first_capture: bool, xp: int = 0,
		level_ups: Array = []) -> String:
	var growth := ""
	if xp > 0:
		growth = "\nSquad earned %d XP." % xp
		if not level_ups.is_empty():
			var names: Array = []
			for entry in level_ups:
				names.append(String(entry))
			growth += " Level up: %s." % ", ".join(names)
	if winner != "player":
		return "Defeat.\nKnocked out, never lost. " \
			+ "Rest and return." + growth
	if first_capture and captured > 0:
		return "Victory!\nCaptured %d. " % captured \
			+ "Gambits and Auto unlocked." + growth
	return "Victory!\nCaptured %d. The empire grows." % captured \
		+ growth


static func tile_spec(kind: String) -> Dictionary:
	match kind:
		"move":
			return {"shape": "hex_fill", "fill": MOVE_FILL,
				"edge": MOVE_EDGE}
		"attack":
			return {"shape": "diamond", "fill": TARGET,
				"edge": Color(1.0, 0.80, 0.82)}
		"net":
			return {"shape": "ring", "fill": NET_READY,
				"edge": Color(0.80, 1.0, 0.86)}
		"target":
			return {"shape": "brackets", "fill": TARGET,
				"edge": Color(1.0, 0.85, 0.88)}
		"actor":
			return {"shape": "double_ring_chevron",
				"fill": ACTOR, "edge": Color(1.0, 0.95, 0.70)}
	return {}


## Terrain tiers stay distinct under the move wash:
## deep meadow low, meadow, dry olive, pale stone high.
## Painted ground kinds override with their own hue.
static func terrain_color(level: int, kind: String = "") -> Color:
	match kind:
		"fire":
			return Color(0.78, 0.34, 0.12)
		"briar":
			return Color(0.14, 0.36, 0.18)
		"bog":
			return Color(0.16, 0.46, 0.44)
	match clampi(level, 0, 3):
		0:
			return Color(0.24, 0.44, 0.24)
		1:
			return Color(0.36, 0.56, 0.28)
		2:
			return Color(0.52, 0.58, 0.30)
		_:
			return Color(0.66, 0.62, 0.52)


## Capture path in plain button words (Micheal,
## 2026-12-26: Keep useless, go). One verb: Net.
## Any stunned wild foe is the moment; before that
## the button says the plain next step, fill poise.
## Ready means the core would capture on tap.
static func capture_state(state: Dictionary) -> Dictionary:
	var player_turn := bool(state.get("player_turn", false))
	var nets := int(state.get("nets", 0))
	# First word only: button state slots are narrow and
	# "catch Pebble" reads whole where the full species
	# name clips. Target card carries the full name.
	var ready := String(state.get("ready_name", "")).split(" ")[0]
	var selected := String(
		state.get("selected_name", "")).split(" ")[0]
	var selected_wild := bool(state.get("selected_wild", false))
	var any_wild := bool(state.get("any_wild", false))
	var net_state := "stun a foe first"
	var net_enabled := false
	if nets <= 0:
		net_state = "no nets"
	elif not player_turn:
		net_state = "not your turn"
	elif ready != "":
		if bool(state.get("ready_blocked", false)):
			net_state = "move closer"
		else:
			net_state = "catch " + ready
			net_enabled = true
	elif selected_wild and selected != "":
		net_state = "stun " + selected
	elif not any_wild:
		net_state = "no wild foe"
	return {
		"net_enabled": net_enabled,
		"net_state": net_state,
	}


## Skill button titles from the acting unit only.
## Strike and Club belong to You, never to a creature
## whose turn it is; a creature wears its own Head
## and Tail part names, wild or yours. Shove is dead:
## it veiled an ally and pushed nothing.
static func order_titles(actor: Dictionary,
		head_name: String, tail_name: String) -> Dictionary:
	if actor.is_empty():
		return {"head": "Head", "tail": "Tail"}
	if bool(actor.get("player_avatar", false)):
		return {"head": "Strike", "tail": "Club"}
	return {
		"head": "Head · " + head_name,
		"tail": "Tail · " + tail_name,
	}


## Matchup in one plain word. 99 means no matchup
## was read, so no word prints.
static func matchup_word(matchup: int) -> String:
	match matchup:
		1:
			return "strong"
		-1:
			return "weak"
		0:
			return "even"
	return ""


## Target card preview line, formatted from core
## numbers: effective damage and poise from
## head_preview, the matchup word, and the veil
## miss the raw numbers hid.
static func preview_text(in_reach: bool, damage: int,
		poise: float, net_ready: bool,
		slot_word: String = "Head", matchup: int = 99,
		note: String = "") -> String:
	if net_ready:
		return "NET READY: sure capture"
	if not in_reach:
		return slot_word + ": out of reach"
	if note == "veil":
		return slot_word + ": veil, will miss"
	var poise_word := "0"
	if is_finite(poise) and poise > 0.0:
		poise_word = str(int(roundf(poise)))
	var line := slot_word + " hits for %d · poise +%s" \
		% [maxi(damage, 0), poise_word]
	var word := matchup_word(matchup)
	if word != "":
		line += " · " + word
	if note != "":
		line += " · " + note
	return line


## Plate declutter law (Micheal screenshot, cluster
## unreadable): only the actor, the tapped target, and
## the net-ready foe wear a full name plate. Everyone
## else is minimal: side HP bar, poise pips, and at
## most one short state word. Names for the rest live
## in the queue chips and the cards, one tap away.
static func plate_mode(is_actor: bool, is_target: bool,
		net_ready: bool) -> String:
	if is_actor or is_target or net_ready:
		return "full"
	return "mini"


## The one word a mini plate may carry. Capture state
## outranks everything: a stunned wild foe is the net
## moment and says so. Trait and long status lists
## never print here; the target card owns those.
static func mini_word(u: Dictionary) -> String:
	if bool(u.get("ko", false)) or bool(u.get("dead", false)):
		return "KO"
	if int(u.get("stun_turns", 0)) > 0:
		if bool(u.get("wild", false)) \
				and not bool(u.get("warlord", false)):
			return "NET IT"
		return "STUNNED"
	return ""


## Plain why for a skill, from core truth only: what it
## does, its reach, who it serves, and against the
## tapped target the real damage and poise numbers.
## No target tapped still reads complete, so the skill
## explains itself before the player commits a tap.
const HEAD_WHY := {
	"ember_lob": "burn",
	"vine_lash": "pull and root",
	"ram": "shove, heavy poise",
	"rend": "bleed",
	"arc_beak": "shock arcs",
	"bile_spit": "poison stacks",
}
const TAIL_WHY := {
	"smoke_veil": "hide ally from ranged hits",
	"pollen_puff": "heal and cleanse ally",
	"upheave": "raise foe ground",
	"mark": "mark foe, squad hits harder",
	"tailwind": "hurry ally turn",
	"siphon": "drain poisoned, +poise",
}


static func skill_why(slot: String, part_id: String,
		part_name: String, reach: int, side: String,
		target_name: String, in_reach: bool,
		damage: int, poise: float, matchup: int = 99,
		note: String = "") -> String:
	var why := ""
	if slot == "head":
		why = String(HEAD_WHY.get(part_id, "strike a foe"))
	elif slot == "tail":
		why = String(TAIL_WHY.get(part_id, "tail skill"))
	else:
		return ""
	var reach_word := "touch" if reach <= 1 \
		else "reach %d" % reach
	var line := "%s, %s" % [why, reach_word]
	if side == "ally":
		pass # side word rides the why phrase
	var target := short_name(target_name, 16)
	if target != "":
		if not in_reach:
			line += ", out of reach"
		elif slot == "head" and note == "veil":
			line += ", veil, will miss"
		elif slot == "head":
			var poise_word := "0"
			if is_finite(poise) and poise > 0.0:
				poise_word = str(int(roundf(poise)))
			line += ", %d dmg +%s poise" \
				% [maxi(damage, 0), poise_word]
			var word := matchup_word(matchup)
			if word != "":
				line += ", " + word
			if note != "":
				line += ", " + note
		else:
			pass # target named on card
	return line


## Strip faces carry no names at all. Six truncated
## names repeated the plates as noise.
static func chip_shows_name(index: int) -> bool:
	return false


## Actor chevron bob: fast, small, bounded. Reduce
## motion parks it at rest through the same call.
static func chevron_offset(t: float, reduce_motion: bool) -> float:
	if reduce_motion or not is_finite(t):
		return 0.0
	return 0.09 * (0.5 + 0.5 * sin(t * 6.0))


## Strip face width inside the panel: every living unit
## up to the cap shares the row, never overflow.
static func chip_width(panel_w: float, count: int) -> float:
	if not is_finite(panel_w) or panel_w <= 0.0 or count <= 0:
		return 0.0
	return panel_w / float(mini(count, QUEUE_MAX))


## Bottom order bar, rethought (Micheal, 2026-12-25):
## six equal slots made 20px icons and wrapped part
## names. Head and Tail are wide skill cards with a
## 64px painted face, one-line title, and the why
## inside the button. Net, Keep, Wait, Retreat, and
## earned Gambits/Auto are icon-top utility buttons.
## Rects are [left, top, right, bottom] offsets from
## the bottom-left, so portrait and landscape share
## one table and safe-area shift rides the buttons.
const SKILL_ICON_PX := 64
const UTILITY_ICON_PX := 40
const SKILL_ICON_WIDE_PX := 44
const UTILITY_ICON_WIDE_PX := 30
const ORDER_MARGIN := 16.0


## Skill why fit: the longest whys wrap to two lines
## (Ram numbers, Smoke Veil reach). Font height runs
## about 1.45x font size, so the old area (46px
## portrait, 40px landscape, spacing 3) held one line
## and clipped the poise number and the reach word.
## Offsets and spacing here hold both lines whole
## inside the pinned card heights, fonts unchanged.
static func why_fit(wide: bool) -> Dictionary:
	if wide:
		return {"left": 60.0, "top": 31.0, "right": -8.0,
			"bottom": -2.0, "font": 14, "line_spacing": -2}
	return {"left": 84.0, "top": 39.0, "right": -10.0,
		"bottom": -3.0, "font": 16, "line_spacing": -2}


## Portrait keeps two readable rows. Landscape is one
## compact row (Micheal, 2026-12-26: buttons massive,
## log bar useless space): skill cards shrink to fit
## beside the utility row, icons and words stay clear,
## and the landscape stack is 100px tall so the
## field gets the frame back. No hint or log row
## in either orientation; button states carry it.
static func order_layout(utility_count: int,
		wide: bool) -> Dictionary:
	var canvas_w := 1280.0 if wide else 720.0
	var gap := 8.0
	var count := clampi(utility_count, 1, 6)
	var skills: Array = []
	var utility: Array = []
	if wide:
		var row_h := 76.0
		var row_top := -16.0 - row_h
		var utility_w := 104.0
		var skill_w := minf(320.0, (canvas_w
			- ORDER_MARGIN * 2.0 - gap * float(count + 1)
			- utility_w * float(count)) / 2.0)
		var total := skill_w * 2.0 + utility_w * float(count) \
			+ gap * float(count + 1)
		var x := (canvas_w - total) / 2.0
		for i in range(2):
			skills.append([x, row_top, x + skill_w,
				row_top + row_h])
			x += skill_w + gap
		for i in range(count):
			utility.append([x, row_top, x + utility_w,
				row_top + row_h])
			x += utility_w + gap
		return {
			"skills": skills,
			"utility": utility,
			"panel_top": row_top - 8.0,
			"skill_icon": SKILL_ICON_WIDE_PX,
			"utility_icon": UTILITY_ICON_WIDE_PX,
			"wide": true,
		}
	var skill_h := 92.0
	var utility_h := 80.0
	var utility_top := -16.0 - utility_h
	var skill_top := utility_top - gap - skill_h
	var skill_w := (canvas_w - ORDER_MARGIN * 2.0 - gap) / 2.0
	for i in range(2):
		var left := ORDER_MARGIN + float(i) * (skill_w + gap)
		skills.append([left, skill_top, left + skill_w,
			skill_top + skill_h])
	var utility_w := (canvas_w - ORDER_MARGIN * 2.0
		- gap * float(count - 1)) / float(count)
	for i in range(count):
		var left := ORDER_MARGIN + float(i) * (utility_w + gap)
		utility.append([left, utility_top, left + utility_w,
			utility_top + utility_h])
	return {
		"skills": skills,
		"utility": utility,
		"panel_top": skill_top - 8.0,
		"skill_icon": SKILL_ICON_PX,
		"utility_icon": UTILITY_ICON_PX,
		"wide": false,
	}


## Stable field bars (Micheal: HP bars flashing and
## going black). Track and fill used to be coplanar
## quads at one render priority with depth test off,
## so the dark track and the fill fought for the same
## pixels as bodies moved. One spec now: opaque
## indigo track behind, fill stepped toward camera
## and one priority above, poise pips below both,
## plate above all. No alpha, no shared plane, no
## shared priority, hit flash stays on the body shell.
const HP_TRACK := Color(0.10, 0.10, 0.22, 1.0)
const HP_TRACK_PRIORITY := 7
const POISE_PRIORITY := 8
const HP_FILL_PRIORITY := 9
const PLATE_PRIORITY := 10
const HP_FILL_Z := 0.018


static func bar_spec() -> Dictionary:
	return {
		"track": HP_TRACK,
		"track_priority": HP_TRACK_PRIORITY,
		"poise_priority": POISE_PRIORITY,
		"fill_priority": HP_FILL_PRIORITY,
		"plate_priority": PLATE_PRIORITY,
		"fill_z": HP_FILL_Z,
		"opaque": true,
	}
