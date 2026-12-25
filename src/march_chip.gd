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

const IconSet = preload("res://src/icon_set.gd")
const CacheBeacon = preload("res://src/cache_beacon.gd")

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
		"state": "March here",
		"icon": "icon_ui_march",
		"state_icon": "icon_ui_march",
		"cost_text": cost_text,
		"can_confirm": can_confirm,
		"objective": false,
		"fight": false,
	}
	if here:
		out["title"] = "Already here"
		out["state"] = "No march needed"
		out["state_icon"] = "icon_ui_keep"
		return out
	if not bool(input.get("explored", false)):
		out["title"] = "Unexplored"
		out["state"] = "Into the fog"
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
			bool(input.get("spire_unlocked", false)))
		out["fight"] = bool(fight["fight"])
		out["state"] = String(fight["state"])
		out["state_icon"] = String(fight["icon"])
		var preview := String(input.get("preview", ""))
		if kind == "den" and out["fight"] \
				and preview.contains("Wild here:"):
			var wild := preview.split(".")[0] \
				.replace("Wild here: ", "")
			out["state"] = "Fight waits\n" + wild
		if objective:
			out["state"] = "Objective · " \
				+ String(out["state"]).replace(
					"Fight waits", "Fight")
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
	out["state"] = "Rough ground · costs 2" \
		if terrain in ["forest", "bog", "river"] \
		else "March here"
	out["state_icon"] = "icon_ui_march"
	return out


static func _fight_state(node: Dictionary,
		spire_unlocked: bool) -> Dictionary:
	var kind := String(node.get("kind", ""))
	var claimed := bool(node.get("claimed", false))
	var raided := bool(node.get("raided", false))
	match kind:
		"homestead":
			return {"fight": false,
				"state": "Home · no fight",
				"icon": "icon_node_homestead"}
		"den":
			if int(node.get("respawn_days", 0)) > 0:
				return {"fight": false,
					"state": "Empty den · wild return",
					"icon": "icon_ui_wait"}
			return {"fight": true,
				"state": "Fight waits",
				"icon": "icon_ui_fight"}
		"stronghold":
			if claimed:
				return {"fight": false,
					"state": "Claimed stronghold",
					"icon": "icon_ui_keep"}
			return {"fight": true,
				"state": "Fight waits · Warlords",
				"icon": "icon_ui_fight"}
		"spire":
			if not spire_unlocked:
				return {"fight": false,
					"state": "Sealed · claim both holds",
					"icon": "icon_node_spire"}
			return {"fight": true,
				"state": "Fight waits · Warlords",
				"icon": "icon_ui_fight"}
		_:
			if raided:
				return {"fight": true,
					"state": "Raided · fight to reclaim",
					"icon": "icon_ui_fight"}
			if claimed:
				return {"fight": false,
					"state": "Yours · pays daily",
					"icon": "icon_ui_keep"}
			return {"fight": true,
				"state": "Fight waits · win to claim",
				"icon": "icon_ui_fight"}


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
