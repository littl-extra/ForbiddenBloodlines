extends RefCounted
## Permanent fusion, exact preview, no dice. Rules from
## docs/DESIGN.md: both parents full bond, the fusion meal picks
## who leads at same tier, the higher tier always leads a graft,
## parts and trait are chosen, stats are shown before confirming.
## Forbidden pairs cost an Heirloom Core, two tier 3s cost a
## Pristine Catalyst, tier 4 is the cap. Parents stay in the
## lineage codex. Fusion locks when you own only two creatures.

const Bloodlines = preload("res://src/bloodlines.gd")

const FULL_BOND := 3 # about 3 days of favorite meals
const TIER_CAP := 4
const SLOTS: Array = ["head", "limbs", "hide", "tail"]


static func _stats_of(creature: Dictionary) -> Dictionary:
	var stats: Dictionary = Bloodlines.BASE_STATS.duplicate()
	stats.merge(creature.get("stats", {}), true)
	# Battle-shaped creatures carry stats flat; accept both.
	for key in ["hp", "power", "guard", "speed", "poise"]:
		if creature.has(key) and key != "hp":
			stats[key] = creature[key]
	if creature.has("max_hp"):
		stats["hp"] = creature["max_hp"]
	if creature.has("poise_max"):
		stats["poise"] = int(creature["poise_max"])
	return stats


static func signature_of(creature: Dictionary) -> Dictionary:
	return Bloodlines.signature_for(
		String(creature.get("dominant", "")),
		String(creature.get("second", "")))


## Cost truth, recipe-panel shape: every cost as have against
## need, missing named, in the order preview built them (meal,
## catalyst, core). The same inventory preview and confirm
## spend through, so the words can never promise a fuse the
## ring would refuse. Junk counts clamp at zero.
static func cost_rows(costs: Dictionary,
		inventory: Dictionary) -> Array:
	var rows: Array = []
	for item in costs:
		var need := maxi(int(costs[item]), 0)
		var have := maxi(int(inventory.get(item, 0)), 0)
		rows.append({
			"item": String(item),
			"label": Bloodlines.display_name(item),
			"have": have,
			"need": need,
			"missing": have < need,
		})
	return rows


## One line for the lab status, short enough for its box:
## "Fuse costs, have/need: Bread 1/1; Pristine Catalyst 0/1
## missing." Empty costs read as no line, never a bare header.
static func cost_line(costs: Dictionary,
		inventory: Dictionary) -> String:
	var words: Array = []
	for row in cost_rows(costs, inventory):
		var word := "%s %d/%d" % [
			row["label"], int(row["have"]), int(row["need"])]
		if bool(row["missing"]):
			word += " missing"
		words.append(word)
	if words.is_empty():
		return ""
	return "Fuse costs, have/need: " + "; ".join(words) + "."


## Preview a fusion. opts: meal, dominant_id, second, parts,
## trait, stat_take, roster_size, inventory, staffed_jobs, child_id.
## Returns {ok, errors, warnings, child, costs, dominant_id}.
static func preview(a: Dictionary, b: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var errors: Array = []
	var warnings: Array = []
	var roster_size := int(opts.get("roster_size", 3))
	if roster_size <= 2:
		errors.append("fusion locks when you own only two creatures")
	if String(a.get("id", "")) == String(b.get("id", "")):
		errors.append("a creature cannot fuse with itself")
	for parent in [a, b]:
		if int(parent.get("ko_days", 0)) > 0:
			errors.append("%s is knocked out and wakes tomorrow" % parent.get("name", parent.get("id", "?")))
		if int(parent.get("bond", 0)) < FULL_BOND:
			errors.append("%s needs full bond (%d)" % [parent.get("name", parent.get("id", "?")), FULL_BOND])
	var tier_a := int(a.get("tier", 1))
	var tier_b := int(b.get("tier", 1))
	if tier_a >= TIER_CAP and tier_b >= TIER_CAP:
		errors.append("tier 4 is the cap: two tier 4s cannot fuse")

	# Who leads: same tier, the meal decides; graft, higher tier.
	var meal := String(opts.get("meal", ""))
	var dominant_parent: Dictionary = {}
	var other_parent: Dictionary = {}
	if tier_a != tier_b:
		dominant_parent = a if tier_a > tier_b else b
		other_parent = b if tier_a > tier_b else a
	else:
		var favorite_a := String(Bloodlines.FAVORITE_MEAL.get(a.get("dominant", ""), ""))
		var favorite_b := String(Bloodlines.FAVORITE_MEAL.get(b.get("dominant", ""), ""))
		if meal == favorite_a and meal == favorite_b:
			var chosen := String(opts.get("dominant_id", ""))
			if chosen == String(a["id"]):
				dominant_parent = a
				other_parent = b
			elif chosen == String(b["id"]):
				dominant_parent = b
				other_parent = a
			else:
				errors.append("both parents share the meal: choose who leads")
		elif meal == favorite_a:
			dominant_parent = a
			other_parent = b
		elif meal == favorite_b:
			dominant_parent = b
			other_parent = a
		else:
			errors.append("the fusion meal must be a parent's favorite")
	if dominant_parent.is_empty():
		return {"ok": false, "errors": errors, "warnings": warnings, "child": {}, "costs": {}}
	if tier_a != tier_b:
		var favorite := String(Bloodlines.FAVORITE_MEAL.get(dominant_parent.get("dominant", ""), ""))
		if meal != favorite:
			errors.append("a graft meal must be the higher tier parent's favorite")

	var tier_up := tier_a == tier_b
	var child_tier := int(dominant_parent["tier"]) + (1 if tier_up else 0)
	if child_tier > TIER_CAP:
		errors.append("child would pass the tier cap")

	# Second bloodline: either of the other parent's.
	var second_options: Array = [String(other_parent.get("dominant", ""))]
	if String(other_parent.get("second", "")) != "":
		second_options.append(String(other_parent["second"]))
	var second := String(opts.get("second", second_options[0]))
	if not second_options.has(second):
		errors.append("second bloodline must come from the other parent")

	# Parts: four, at least two from the dominant parent, and a
	# tier-up child takes at least one from the other. Each part
	# must be a parent's part in that slot.
	var parts: Dictionary = opts.get("parts", {})
	if parts.is_empty():
		parts = {
			"head": dominant_parent["parts"]["head"],
			"limbs": other_parent["parts"]["limbs"],
			"hide": dominant_parent["parts"]["hide"],
			"tail": other_parent["parts"]["tail"],
		}
	var from_dominant := 0
	var from_other := 0
	for slot in SLOTS:
		var part_id := String(parts.get(slot, ""))
		var part_data: Dictionary = Bloodlines.part(part_id)
		if part_data.is_empty() or String(part_data.get("slot", "")) != slot:
			errors.append("invalid %s part" % slot)
			continue
		var is_dominant_part := part_id == String(dominant_parent["parts"].get(slot, ""))
		var is_other_part := part_id == String(other_parent["parts"].get(slot, ""))
		if not is_dominant_part and not is_other_part:
			errors.append("%s part must come from a parent" % slot)
		if is_dominant_part:
			from_dominant += 1
		elif is_other_part:
			from_other += 1
	if from_dominant < 2:
		errors.append("at least two parts from the dominant parent")
	if tier_up and from_other < 1:
		errors.append("a tier-up child takes at least one part from the other parent")

	# Trait: keep at most one, from either parent.
	var trait_id := String(opts.get("trait", ""))
	if trait_id != "" and trait_id != String(a.get("trait", "")) and trait_id != String(b.get("trait", "")):
		errors.append("trait must come from a parent")

	# Stats: dominant parent's, tier-up adds 20% to all but Speed
	# rounded down, then one stat from the other parent if higher.
	var stats := _stats_of(dominant_parent)
	if tier_up:
		for key in ["hp", "power", "guard", "poise"]:
			stats[key] = int(floorf(float(stats[key]) * 1.2))
	var other_stats := _stats_of(other_parent)
	var stat_take := String(opts.get("stat_take", ""))
	if stat_take == "":
		var best_gain := 0
		for key in ["hp", "power", "guard", "speed", "poise"]:
			var gain := int(other_stats[key]) - int(stats[key])
			if gain > best_gain:
				best_gain = gain
				stat_take = key
	if stat_take != "" and int(other_stats.get(stat_take, 0)) > int(stats.get(stat_take, 0)):
		stats[stat_take] = other_stats[stat_take]
	else:
		stat_take = ""

	# Costs: meal, Catalyst for two tier 3s, Core for a Forbidden
	# pair neither parent already carries. First obtain only:
	# a parent wearing the signature has paid it, whichever
	# side leads, so the same child never prices by meal.
	var costs := {meal: 1}
	if tier_a == 3 and tier_b == 3:
		costs["pristine_catalyst"] = 1
	var child_signature := Bloodlines.signature_for(String(dominant_parent["dominant"]), second)
	if bool(child_signature.get("forbidden", false)):
		var carried := String(signature_of(dominant_parent).get("name", "")) \
			== String(child_signature.get("name", "")) \
			or String(signature_of(other_parent).get("name", "")) \
			== String(child_signature.get("name", ""))
		if not carried:
			costs["heirloom_core"] = 1
	var inventory: Dictionary = opts.get("inventory", {})
	if not inventory.is_empty():
		for item in costs:
			if int(inventory.get(item, 0)) < int(costs[item]):
				errors.append("missing %s" % Bloodlines.display_name(item))

	# Station warning: a working parent leaves a chore unstaffed
	# unless someone else on the roster covers that job.
	var staffed_jobs: Array = opts.get("staffed_jobs", [])
	for parent in [a, b]:
		if String(parent.get("assignment", "")) == "working":
			var job := String(parent.get("assigned_job", Bloodlines.JOBS.get(parent.get("dominant", ""), "")))
			if job != "" and not staffed_jobs.has(job):
				warnings.append("%s would leave %s unstaffed" % [parent.get("name", parent["id"]), Bloodlines.display_name(job)])

	var child := {
		"id": String(opts.get("child_id", "chimera_%s_%s" % [a["id"], b["id"]])),
		"name": "%s-%s chimera" % [
			Bloodlines.NAMES.get(dominant_parent["dominant"], dominant_parent["dominant"]),
			Bloodlines.NAMES.get(second, second)],
		"team": "player",
		"wild": false,
		"tier": child_tier,
		"dominant": String(dominant_parent["dominant"]),
		"second": second,
		"parts": parts.duplicate(),
		"trait": trait_id,
		"stats": stats,
		# No flat hp on a roster record: stats carries the
		# max, and a stale birth hp would start every
		# later fight below the level-grown max.
		"bond": 0,
		"assignment": "squad",
		"lineage": [String(a["id"]), String(b["id"])],
		"signature": String(child_signature.get("name", "")),
		"immunity": Bloodlines.immunity_for(second),
		"species": String(dominant_parent.get("species", "")),
		# Look genome, Jade Cocoon pattern: posture from the
		# dominant parent, skin from the other, pattern
		# bleed in the chosen second bloodline the body
		# wears (the other parent's second when picked,
		# not its dominant), tint by bloodline ratio.
		# Deterministic, so the lab preview is exactly
		# the child you get.
		"look": {
			"posture_species": String(dominant_parent.get("species", "")),
			"skin_species": String(other_parent.get("species", "")),
			"pattern": second,
			"pattern_ratio": 0.34,
			"iris": second,
			"ear_source": String(other_parent.get("species", "")),
			"tail_tip": String(parts.get("tail", "")),
			"forbidden_vein": bool(child_signature.get("forbidden", false)),
			"ancestry": [String(a.get("species", "")), String(b.get("species", ""))],
		},
	}
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"warnings": warnings,
		"child": child if errors.is_empty() else {},
		"costs": costs,
		"dominant_id": String(dominant_parent["id"]),
		"stat_take": stat_take,
		"meal": meal,
	}


## Confirm a previewed fusion against a roster and inventory.
## Parents leave the roster and stay in the returned codex.
static func confirm(roster: Array, inventory: Dictionary, result: Dictionary) -> Dictionary:
	if not bool(result.get("ok", false)):
		return {"ok": false, "errors": result.get("errors", ["preview not ok"])}
	var child: Dictionary = result["child"]
	var parent_ids: Array = child["lineage"]
	var codex: Array = []
	var remaining: Array = []
	for creature in roster:
		if parent_ids.has(String(creature["id"])):
			codex.append(creature.duplicate(true))
		else:
			remaining.append(creature)
	if codex.size() != 2:
		return {"ok": false, "errors": ["both parents must be on the roster"]}
	for item in result["costs"]:
		if int(inventory.get(item, 0)) < int(result["costs"][item]):
			return {"ok": false, "errors": ["missing %s" % Bloodlines.display_name(item)]}
	for item in result["costs"]:
		inventory[item] = int(inventory.get(item, 0)) - int(result["costs"][item])
	remaining.append(child)
	return {"ok": true, "roster": remaining, "codex": codex, "child": child}
