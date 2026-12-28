extends RefCounted
## March destination chip presentation (Micheal,
## 2026-12-25: small box, more transparent, dropped over
## the place being walked to, icons and number, no panel).
## Pure spec and placement over core truth handed in by
## expedition.gd. Core still owns node, cache, terrain,
## cost, objective, and fight state; this module only
## chooses the short read that fits over the destination.
##
## Fog law: an unexplored hex is generic here even when
## the caller knows a node or cache sits there. The chip
## must never become a leak through the mist.
##
## Strip pass (Micheal, 2026-12-26): destination name,
## factual state, cost, check, cross. No objective
## prefix, no fight or march orders in the state line.

const IconSet = preload("res://src/icon_set.gd")
const CacheBeacon = preload("res://src/cache_beacon.gd")
const Bloodlines = preload("res://src/bloodlines.gd")

const SIZE := Vector2(364, 108)
const BUTTON_SIZE := Vector2(56, 56)
const ALPHA := 0.68
const EDGE_MARGIN := 12.0
const ANCHOR_GAP := 16.0
const POINTER_SIZE := 18.0

const TERRAIN_ICONS := {
	"grass": "icon_job_till",
	"forest": "icon_res_wood",
	"hill": "icon_res_stone",
	"bog": "icon_part_ooze",
	"river": "icon_job_water",
	"road": "icon_action_advance",
}

const TERRAIN_NAMES := {
	"grass": "Open grass",
	"forest": "Forest",
	"hill": "Hill",
	"bog": "Bog",
	"river": "River",
	"road": "Road",
}


## Pure destination read. Input keys are core truth:
## node, cache, cache_taken, terrain, explored,
## objective, here, cost, move_left, preview,
## spire_unlocked. Junk degrades to open ground, never
## to a missing icon or an invented place.
static func spec(input: Dictionary) -> Dictionary:
	var cost := int(input.get("cost", 0))
	var move_left := int(input.get("move_left", 0))
	var here := bool(input.get("here", false))
	var can_confirm := not here and cost >= 0 \
		and cost <= move_left
	var cost_text := "0" if here else (
		"%d / %d" % [cost, move_left]
		if cost > move_left else "%d" % cost)
	var out := {
		"title": "Open ground",
		"state": "",
		"icon": "icon_ui_march",
		"state_icon": "icon_ui_march",
		"cost_text": cost_text,
		"can_confirm": can_confirm,
		"objective": false,
		"fight": false,
	}
	if here:
		out["title"] = "Already here"
		out["state"] = ""
		out["state_icon"] = "icon_ui_keep"
		return out
	if not bool(input.get("explored", false)):
		out["title"] = "Unexplored"
		out["state"] = ""
		out["icon"] = "icon_ui_objective"
		out["state_icon"] = "icon_ui_march"
		return out

	var node: Dictionary = input.get("node", {})
	var cache := String(input.get("cache", ""))
	var objective := bool(input.get("objective", false))
	if not node.is_empty():
		var kind := String(node.get("kind", ""))
		out["title"] = String(node.get("name", "Place"))
		out["icon"] = IconSet.node_icon(kind)
		out["objective"] = objective
		var fight := _fight_state(node,
			bool(input.get("spire_unlocked", false)),
			String(input.get("preview", "")))
		out["fight"] = bool(fight["fight"])
		out["state"] = String(fight["state"])
		out["state_icon"] = String(fight["icon"])
		var preview := String(input.get("preview", ""))
		if kind == "den" and out["fight"] \
				and preview.contains("Wild here:"):
			out["state"] = preview.split(".")[0] \
				.replace("Wild here: ", "")
		if objective:
			out["state_icon"] = "icon_ui_objective"
		return out
	if cache != "" and not bool(input.get("cache_taken", false)):
		out["title"] = CacheBeacon.label_for(cache)
		out["state"] = "Collect +2 %s" % cache.capitalize()
		out["icon"] = CacheBeacon.icon_for(cache)
		out["state_icon"] = CacheBeacon.icon_for(cache)
		return out

	var terrain := String(input.get("terrain", "grass"))
	out["title"] = String(TERRAIN_NAMES.get(
		terrain, "Open ground"))
	out["icon"] = String(TERRAIN_ICONS.get(
		terrain, "icon_ui_march"))
	out["state"] = "Rough ground" \
		if terrain in ["forest", "bog", "river"] else ""
	out["state_icon"] = "icon_ui_march"
	return out


## Pure arrival read: where the march landed, plus every
## cache gathered on the road, grouped by resource in
## the order first found. No finds, no extra words.
static func arrival_message(place: String,
		found_all: Array) -> String:
	var totals: Dictionary = {}
	var order: Array = []
	for entry in found_all:
		if not (entry is Dictionary):
			continue
		var cache := String(entry.get("cache", ""))
		if cache == "":
			continue
		if not totals.has(cache):
			order.append(cache)
		totals[cache] = int(totals.get(cache, 0)) + 2
	var words := "Marched. %s" % place
	if order.is_empty():
		return words
	var parts: Array = []
	for cache in order:
		parts.append("+%d %s" % [int(totals[cache]),
			String(cache).capitalize()])
	return words + " Found " + ", ".join(parts) + "."


static func _fight_state(node: Dictionary,
		spire_unlocked: bool, preview: String = "") -> Dictionary:
	var kind := String(node.get("kind", ""))
	var claimed := bool(node.get("claimed", false))
	var raided := bool(node.get("raided", false))
	match kind:
		"homestead":
			return {"fight": false,
				"state": "Home",
				"icon": "icon_node_homestead"}
		"den":
			if int(node.get("respawn_days", 0)) > 0:
				return {"fight": false,
					"state": "Empty",
					"icon": "icon_ui_wait"}
			return {"fight": true,
				"state": "Wild held",
				"icon": "icon_ui_fight"}
		"stronghold":
			if claimed:
				return {"fight": false,
					"state": "Yours",
					"icon": "icon_ui_keep"}
			# Distinct squads, distinct read: the chip
			# names the synergy the march is buying.
			return {"fight": true,
				"state": "Winged venom"
					if String(node.get("id", ""))
						== "stronghold_swarm"
					else "Plated artillery",
				"icon": "icon_ui_fight"}
		"spire":
			if not spire_unlocked:
				return {"fight": false,
					"state": "Sealed",
					"icon": "icon_node_spire"}
			return {"fight": true,
				"state": "Plated artillery"
					if preview.contains("plated artillery")
					else "Winged venom",
				"icon": "icon_ui_fight"}
		_:
			# Resource nodes: the state line carries the
			# daily pay and the watch, the two facts the
			# march decision turns on (TODO 6 audit: both
			# lived only in core preview words no surface
			# showed). Short enough for the pinned strip.
			var pay := _pay_line(node)
			if raided:
				return {"fight": true,
					"state": "Raided · pays nothing",
					"icon": "icon_ui_fight"}
			if claimed:
				var watch := "Guarded" \
					if bool(node.get("guarded", false)) \
					else "Unguarded"
				return {"fight": false,
					"state": watch + (" · " + pay
						if pay != "" else ""),
					"icon": "icon_ui_keep"}
			return {"fight": true,
				"state": "Wild held" + (" · " + pay
					if pay != "" else ""),
				"icon": "icon_ui_fight"}


## "2 Fiber + 2 Wheat Seed/day", the node's daily pay in
## display names, or "" when the node pays nothing.
static func _pay_line(node: Dictionary) -> String:
	var yields: Dictionary = node.get("yield", {})
	if yields.is_empty():
		return ""
	var parts: Array = []
	for item in yields:
		parts.append("%d %s" % [int(yields[item]),
			Bloodlines.display_name(String(item))])
	return " + ".join(parts) + "/day"


## Pure placement over the destination anchor. The chip
## prefers to sit above the place, pointer down at it.
## Near the top it drops below instead. Every edge
## clamps inside the viewport with one margin, and the
## pointer slides along the chip toward the anchor so
## an edge-clamped chip still points at its hex.
static func place(anchor: Vector2, viewport: Vector2,
		size: Vector2 = SIZE,
		safe: Rect2 = Rect2()) -> Dictionary:
	var view := Vector2(maxf(viewport.x, size.x),
		maxf(viewport.y, size.y))
	var bounds := safe if safe.size.x >= size.x \
		and safe.size.y >= size.y else Rect2(
			Vector2(EDGE_MARGIN, EDGE_MARGIN),
			view - Vector2.ONE * EDGE_MARGIN * 2.0)
	var below := anchor.y - ANCHOR_GAP - size.y \
		< bounds.position.y
	var pos := Vector2(anchor.x - size.x * 0.5,
		anchor.y + ANCHOR_GAP if below
		else anchor.y - ANCHOR_GAP - size.y)
	pos.x = clampf(pos.x, bounds.position.x,
		maxf(bounds.position.x,
			bounds.end.x - size.x))
	pos.y = clampf(pos.y, bounds.position.y,
		maxf(bounds.position.y,
			bounds.end.y - size.y))
	return {
		"position": pos,
		"below": below,
		"pointer_x": clampf(anchor.x - pos.x,
			28.0, size.x - 28.0),
	}
