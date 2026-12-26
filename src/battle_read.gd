extends RefCounted
## Battle readability spec: one pure table for who acts,
## who is next, whose side is whose, and what each tile
## tell means. Main builds geometry and panels from this;
## nothing here touches the core. Ideas from favorite
## tactics games, not homage: a face queue you can read
## at a glance, a gold actor you cannot miss, shape plus
## color on every tell, and one plain next-action line.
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
static func queue_order(units: Array) -> Array:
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
	return ids


## One queue chip: NOW for the actor, NEXT for the unit
## after, then plain order numbers. The actor chip is
## gold filled with dark words; every other chip is
## indigo with a side-color border, so side reads even
## when two creatures share a species name.
static func chip_spec(index: int, team: String) -> Dictionary:
	if index <= 0:
		return {"tag": "NOW", "fill": ACTOR,
			"border": Color(1.0, 0.95, 0.70), "word": PANEL,
			"scale": 1.12}
	return {
		"tag": "NEXT" if index == 1 else str(index + 1),
		"fill": PANEL, "border": side_color(team),
		"word": CREAM, "scale": 1.0,
	}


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
	if bool(u.get("keep", false)):
		words.append("KEEP")
	return " · ".join(words)


## Tile tell spec by kind. Move is the only blue fill.
## Attack and net read on the foe, not as tile wash:
## a flat diamond for in-reach, a green ring for the
## net window, brackets for the chosen target.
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


## The one next-action line. Plain words, actor named,
## the useful tap named. State comes from the core via
## main; junk state still reads as a calm instruction.
static func hint_text(state: Dictionary) -> String:
	var winner := String(state.get("winner", ""))
	if winner == "player":
		return "Squad wins. Netted creatures are yours."
	if winner != "":
		return "Wild wins. Knocked out, never lost."
	var actor := short_name(String(state.get("actor_name", "")), 18)
	if actor == "":
		return "Watch the queue: gold acts now."
	if String(state.get("actor_team", "")) != "player":
		return "%s acts. Next in queue follows." % actor
	var ready := short_name(String(state.get("ready_foe", "")), 18)
	var nets := int(state.get("nets", 0))
	if ready != "" and nets > 0:
		return "%s is stunned and flagged. Tap Net now, %s." \
			% [ready, actor]
	var selected := short_name(
		String(state.get("selected_name", "")), 18)
	if selected != "" and bool(state.get("selected_stunned", false)) \
			and not bool(state.get("selected_keep", false)):
		return "%s is stunned. Tap Keep, then Net captures it." \
			% selected
	if nets <= 0 and bool(state.get("selected_wild", false)):
		return "%s: no nets left. Craft more on the map." % actor
	if selected != "":
		if bool(state.get("selected_in_reach", false)):
			return "%s: Head hits %s. Fill poise to stun." \
				% [actor, selected]
		return "%s: %s is out of Head reach. Move closer." \
			% [actor, selected]
	if bool(state.get("moved", false)):
		return "%s: tap a foe, then Head. Or Wait." % actor
	return "%s: tap a blue tile to move, or tap a foe." % actor


## Target card preview line, formatted from core numbers.
static func preview_text(in_reach: bool, damage: int,
		poise: float, net_ready: bool) -> String:
	if net_ready:
		return "NET READY: sure capture"
	if not in_reach:
		return "Head: out of reach"
	var poise_word := "0"
	if is_finite(poise) and poise > 0.0:
		poise_word = str(int(roundf(poise)))
	return "Head hits for %d · poise +%s" % [maxi(damage, 0),
		poise_word]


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
## outranks everything: stunned plus Keep is the net
## moment and says so. Trait and long status lists
## never print here; the target card owns those.
static func mini_word(u: Dictionary) -> String:
	if bool(u.get("ko", false)) or bool(u.get("dead", false)):
		return "KO"
	var stunned := int(u.get("stun_turns", 0)) > 0
	if stunned and bool(u.get("keep", false)) \
			and bool(u.get("wild", false)):
		return "NET IT"
	if stunned:
		return "STUNNED"
	if bool(u.get("keep", false)):
		return "KEEP"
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
	"smoke_veil": "veil ally",
	"pollen_puff": "heal and cleanse ally",
	"upheave": "raise foe ground",
	"mark": "mark foe, squad hits harder",
	"tailwind": "hurry ally turn",
	"siphon": "drain poisoned foe",
}


static func skill_why(slot: String, part_id: String,
		part_name: String, reach: int, side: String,
		target_name: String, in_reach: bool,
		damage: int, poise: float) -> String:
	var why := ""
	if slot == "head":
		why = String(HEAD_WHY.get(part_id, "strike a foe"))
	elif slot == "tail":
		why = String(TAIL_WHY.get(part_id, "tail skill"))
	else:
		return ""
	var reach_word := "touch" if reach <= 1 \
		else "reach %d" % reach
	var line := "%s: %s, %s" % [slot.capitalize(), why, reach_word]
	if side == "ally":
		pass # side word rides the why phrase
	var target := short_name(target_name, 16)
	if target != "":
		if not in_reach:
			line += ", out of reach"
		elif slot == "head":
			var poise_word := "0"
			if is_finite(poise) and poise > 0.0:
				poise_word = str(int(roundf(poise)))
			line += ", %d dmg +%s poise" \
				% [maxi(damage, 0), poise_word]
		else:
			pass # target named on card
	return line


## Queue chips carry face, tag, and CT only. Names in
## every chip repeated the plates and truncated to
## noise; NOW and NEXT names live on the actor card
## and the hint line instead.
static func chip_shows_name(index: int) -> bool:
	return index <= 1


## Actor chevron bob: fast, small, bounded. Reduce
## motion parks it at rest through the same call.
static func chevron_offset(t: float, reduce_motion: bool) -> float:
	if reduce_motion or not is_finite(t):
		return 0.0
	return 0.09 * (0.5 + 0.5 * sin(t * 6.0))


## Queue chip width inside the panel: every living unit
## up to the cap shares the row, never overflow.
static func chip_width(panel_w: float, count: int) -> float:
	if not is_finite(panel_w) or panel_w <= 0.0 or count <= 0:
		return 0.0
	return panel_w / float(mini(count, QUEUE_MAX))
