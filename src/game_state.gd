extends Node
## The empire in one place: one roster, one inventory, one day.
## Expedition, homestead and fusion lab all read and write this
## state, so a capture on the map can work the farm that evening
## and fuse when its bond is full. Saved as JSON; Vector2i values
## travel as [x, y] pairs.

const Expedition = preload("res://src/expedition.gd")
const Homestead = preload("res://src/homestead.gd")
const Fusion = preload("res://src/fusion.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")
const Battle = preload("res://src/battle.gd")
const AtomicJson = preload("res://addons/atomic_json/atomic_json.gd")
const SaveClean = preload("res://addons/save_clean/save_clean.gd")

const SAVE_PATH := "user://forbidden_bloodlines_save.json"

var expedition = null
var homestead = null
var codex: Array = []
var pending_battle: Dictionary = {} # node_id, units, levels
var inventory: Dictionary = {}
## True once an empire is really being played: loaded, or
## started from the title. The fresh state behind the title
## screen is not live, so pausing there never invents a save.
var empire_live := false


func _ready() -> void:
	if load_game():
		empire_live = true
	else:
		new_game()
		empire_live = false


## Closing or backgrounding the app keeps the day: march,
## farm work, and the dice sequence all save as they stand.
## The dice rule holds because state saves, never replays.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,
			NOTIFICATION_WM_CLOSE_REQUEST]:
		if empire_live and expedition != null:
			save_game()


func new_game(seed_value: int = 20261224) -> void:
	empire_live = true
	# Session handoffs belong to the empire that made
	# them: a takeover seal or pending fight left behind
	# at the title must not greet the next empire's map
	# as a win it never won. Load rides through here too.
	pending_battle = {}
	if has_meta("takeover_presentation"):
		remove_meta("takeover_presentation")
	expedition = Expedition.new(seed_value)
	homestead = Homestead.new(seed_value)
	codex = []
	# One shared inventory object: farm meals, node yields, nets,
	# cores and catalysts all live in the same pantry.
	inventory = {}
	for source in [homestead.inventory, expedition.inventory]:
		for item in source:
			inventory[item] = int(inventory.get(item, 0)) + int(source[item])
	homestead.inventory = inventory
	expedition.inventory = inventory


## The guided path for a new player: one objective at a time,
## read off real state, never a script that can desync.
## One stage read for both the objective words and the map
## marker, so the gold ring can never point somewhere the
## text does not mean.
func _node_claimed(node_id: String) -> bool:
	var node: Dictionary = expedition.node_by_id(node_id)
	return not node.is_empty() and bool(node.get("claimed", false)) \
		and not bool(node.get("raided", false))


func _raided_node() -> Dictionary:
	for node in expedition.nodes:
		if String(node["kind"]) in ["farmstead", "sawmill", "mine"] \
				and bool(node["claimed"]) and bool(node["raided"]):
			return node
	return {}


## Gambits are earned, not given (Micheal, 2026-12-25):
## the beginning is manual orders and smart play. The
## first capture earns the first gambit and Auto with it.
func gambits_unlocked() -> bool:
	return expedition.roster.size() > 1 or not codex.is_empty()


## Workers are earned at the same first capture (FB-21):
## hands first, then chores leave your hands. One earn
## read for gambits, Auto, and work, so no door drifts.
func workers_unlocked() -> bool:
	return gambits_unlocked()


## The roster work toggle in plain words: it names the
## tap it makes, locked names its earn source, never a
## dead button; a worker already posted can always be
## recalled, and the button says so.
static func work_toggle_text(unlocked: bool,
		assignment: String, knocked_out: bool) -> String:
	if knocked_out:
		return "Knocked out"
	if assignment != "squad":
		return "Recall to squad"
	if unlocked:
		return "Send to work"
	return "Capture to work"


## The card toggle cycle (TODO 8): squad to dominant job,
## dominant job to second bloodline job when that job has
## rank, then recall. Empty means recall. The second job
## rank lived in core with no door, so a hybrid could
## never fill the missing chore; one job at a time stays
## the rule, the player just picks which.
static func next_work_job(creature: Dictionary) -> String:
	var dominant_job := String(Bloodlines.JOBS.get(
		String(creature.get("dominant", "")), ""))
	if String(creature.get("assignment", "squad")) == "squad":
		return dominant_job
	if String(creature.get("assigned_job", "")) != dominant_job:
		return ""
	var second := String(creature.get("second", ""))
	if second == "" or second == String(creature.get("dominant", "")):
		return ""
	if int(creature.get("tier", 1)) - 1 <= 0:
		return ""
	return String(Bloodlines.JOBS.get(second, ""))


## Toggle words for one creature: the plain two-state
## words, except a hybrid on its dominant job is offered
## its second job by name before recall.
static func work_toggle_text_for(unlocked: bool,
		creature: Dictionary, knocked_out: bool) -> String:
	if not knocked_out \
			and String(creature.get("assignment", "squad")) != "squad":
		var next := next_work_job(creature)
		if next != "":
			return "Work: " + Bloodlines.display_name(next)
	return work_toggle_text(unlocked,
		String(creature.get("assignment", "squad")), knocked_out)


func _capture_pending() -> bool:
	return expedition.roster.size() <= 1 and codex.is_empty()


func _can_craft_net() -> bool:
	return int(inventory.get("wood", 0)) >= 1 \
		and int(inventory.get("fiber", 0)) >= 1


func _live_den() -> bool:
	for node in expedition.nodes:
		if String(node["kind"]) == "den" \
				and int(node["respawn_days"]) <= 0:
			return true
	return false


func _has_fused() -> bool:
	if not codex.is_empty():
		return true
	for creature in expedition.roster:
		if int(creature.get("tier", 1)) > 1:
			return true
	return false


func _full_bond_pair() -> bool:
	var ready := 0
	for creature in expedition.roster:
		if int(creature.get("bond", 0)) >= Fusion.FULL_BOND \
				and int(creature.get("ko_days", 0)) <= 0:
			ready += 1
	return ready >= 2


## Full bond counting the knocked out: a pair exists on
## paper but the Lab refuses a KO parent, so the unlock
## step is waking, not growing bond already grown.
func _full_bond_pair_sleeping() -> bool:
	var bonded := 0
	for creature in expedition.roster:
		if int(creature.get("bond", 0)) >= Fusion.FULL_BOND:
			bonded += 1
	return bonded >= 2 and not _full_bond_pair()


## Whether one awake full-bond pair can fuse without an
## Heirloom Core the pantry does not hold, read off the
## Lab's own cost rule: a Forbidden signature costs a
## Core on first obtain, unless a parent already wears
## it. Same tier, either parent can lead; a graft, only
## the higher tier leads. The second bloodline comes
## from the other parent, dominant or its second.
func _pair_fuse_payable(a: Dictionary, b: Dictionary) -> bool:
	if int(inventory.get("heirloom_core", 0)) > 0:
		return true
	var leads: Array = [a, b]
	if int(a.get("tier", 1)) != int(b.get("tier", 1)):
		leads = [a] if int(a.get("tier", 1)) \
			> int(b.get("tier", 1)) else [b]
	for lead in leads:
		var other: Dictionary = b if lead == a else a
		var seconds: Array = [String(other.get("dominant", ""))]
		if String(other.get("second", "")) != "":
			seconds.append(String(other["second"]))
		for second in seconds:
			var signature := Bloodlines.signature_for(
				String(lead.get("dominant", "")), second)
			if not bool(signature.get("forbidden", false)):
				return true
			var worn := String(signature.get("name", ""))
			if worn != "" and (worn == String(Fusion
					.signature_of(a).get("name", ""))
					or worn == String(Fusion
					.signature_of(b).get("name", ""))):
				return true
	return false


## A full-bond pair exists but every one of them is
## Forbidden with no Core to pay: the unlock step is
## the first stronghold boss, who pays the first Core,
## not a Lab trip that ends in refusal.
func _fuse_pair_needs_core() -> bool:
	if not _full_bond_pair() \
			or int(inventory.get("heirloom_core", 0)) > 0:
		return false
	var roster_list: Array = expedition.roster
	for i in range(roster_list.size()):
		for j in range(i + 1, roster_list.size()):
			var a: Dictionary = roster_list[i]
			var b: Dictionary = roster_list[j]
			if int(a.get("bond", 0)) < Fusion.FULL_BOND \
					or int(b.get("bond", 0)) < Fusion.FULL_BOND \
					or int(a.get("ko_days", 0)) > 0 \
					or int(b.get("ko_days", 0)) > 0:
				continue
			if _pair_fuse_payable(a, b):
				return false
	return true


## Favorite meals that would let an awake full-bond pair
## fuse, read off the same meal rule the Lab pays: same
## tier, either parent's favorite leads; a graft eats the
## higher tier parent's favorite only. Fusion eats one,
## so a full-bond pair with an empty pantry is a cooking
## step, not a Lab trip that ends in refusal. Only pairs
## the pantry can actually pay for count: a Forbidden
## pair's meal in the pantry does not pay another pair.
func _fuse_meal_options() -> Array:
	var options: Array = []
	var roster_list: Array = expedition.roster
	for i in range(roster_list.size()):
		for j in range(i + 1, roster_list.size()):
			var a: Dictionary = roster_list[i]
			var b: Dictionary = roster_list[j]
			if int(a.get("bond", 0)) < Fusion.FULL_BOND \
					or int(b.get("bond", 0)) < Fusion.FULL_BOND \
					or int(a.get("ko_days", 0)) > 0 \
					or int(b.get("ko_days", 0)) > 0 \
					or not _pair_fuse_payable(a, b):
				continue
			var parents: Array = [a, b]
			if int(a.get("tier", 1)) != int(b.get("tier", 1)):
				parents = [a] if int(a.get("tier", 1)) \
					> int(b.get("tier", 1)) else [b]
			for parent in parents:
				var meal := String(Bloodlines.FAVORITE_MEAL.get(
					parent.get("dominant", ""), ""))
				if meal != "" and not options.has(meal):
					options.append(meal)
	return options


func _objective_stage() -> String:
	if expedition == null:
		return ""
	var strongholds := 0
	for node in expedition.nodes:
		if node["kind"] == "stronghold" and bool(node["claimed"]):
			strongholds += 1
	var marching := 0
	var awake_workers := 0
	for creature in expedition.roster:
		if int(creature.get("ko_days", 0)) > 0:
			continue
		if String(creature.get("assignment", "squad")) == "squad":
			marching += 1
		else:
			awake_workers += 1
	if marching == 0:
		return "recall" if awake_workers > 0 else "recover"
	# Crafting a net costs no march, so it outranks End Day:
	# the player can do it right now, wherever they stand.
	if _capture_pending() and int(inventory.get("net", 0)) <= 0 \
			and _can_craft_net():
		return "craft_net"
	if expedition.move_left <= 0:
		return "end_day"
	if _capture_pending() and int(inventory.get("net", 0)) <= 0:
		return "craft_net"
	if _capture_pending():
		return "capture"
	# A raid is a regression: production stopped. Winning the
	# node back outranks claiming the next one or fusing.
	if not _raided_node().is_empty():
		return "reclaim"
	if not _node_claimed("farmstead"):
		return "claim_farmstead"
	if not _node_claimed("sawmill") or not _node_claimed("mine"):
		return "claim_production"
	if strongholds == 0:
		return "bond_fuse"
	if strongholds == 1:
		return "stronghold_last"
	if expedition.ascension_wins == 0:
		return "spire"
	return "ascension"


## The netless route in words and a ring target, read off the
## pantry and the map: craft now if the pantry pays, claim the
## node that pays the missing half, or End Day and collect.
## A netless player told only to craft, with no wood or fiber
## in the game yet, is at a dead end the words must not hide.
func _net_route() -> Array:
	if _can_craft_net():
		return ["Objective: craft a Net (1 wood, 1 fiber), " \
			+ "then capture a wild creature.", ""]
	var missing: Array = []
	if int(inventory.get("fiber", 0)) < 1:
		missing.append(["fiber", "farmstead", "Old Farmstead"])
	if int(inventory.get("wood", 0)) < 1:
		missing.append(["wood", "sawmill", "Sawmill"])
	for need in missing:
		if not _node_claimed(String(need[1])):
			# Claimed and raided is owned, not unclaimed:
			# the step is winning it back, and claim words
			# over your own node read as a broken game.
			var need_node: Dictionary = expedition.node_by_id(String(need[1]))
			var verb := "Win back" if bool(need_node.get("claimed", false)) \
					and bool(need_node.get("raided", false)) else "Claim"
			return ["Objective: no nets left. %s the %s " \
				% [verb, String(need[2])] \
				+ "for %s, then craft a Net (1 wood, 1 fiber)." \
				% String(need[0]), String(need[1])]
	var pays: Array = []
	for need in missing:
		pays.append(String(need[2]))
	return ["Objective: no nets left. End Day: the %s pays " \
		% " and ".join(pays) \
		+ "what a Net costs (1 wood, 1 fiber).", ""]


func objective() -> String:
	match _objective_stage():
		"recall":
			return "Objective: nobody can march. Recall workers on the Farm, or End Day to recover."
		"recover":
			return "Objective: everyone is knocked out. End Day: they wake tomorrow."
		"end_day":
			return "Objective: out of march today. End Day: everyone eats, tomorrow you march."
		"craft_net":
			return String(_net_route()[0])
		"capture":
			if not _live_den():
				if not _node_claimed("farmstead"):
					var farm_node: Dictionary = expedition.node_by_id("farmstead")
					var verb := "Win back" if bool(farm_node.get("claimed", false)) \
							and bool(farm_node.get("raided", false)) else "Claim"
					return "Objective: the dens are empty until tomorrow. %s the Old Farmstead meanwhile." % verb
				return "Objective: the dens are empty until tomorrow. End Day and hunt again."
			# Day one names the Thorn Den only while it
			# stands live: won without a capture, it is
			# empty and Fight refuses there, while the
			# ring already stands on a live den. Words
			# and ring name the same hunt.
			if expedition.day == 1 and int(expedition \
					.node_by_id("den_briar") \
					.get("respawn_days", 1)) <= 0:
				return "Objective: march to the Thorn Den and Fight. Stun a wild creature and Net it."
			return "Objective: capture a wild creature. Poise bar full means stunned; then Net."
		"reclaim":
			return "Objective: win back the %s. It pays nothing while raided." \
				% String(_raided_node()["name"])
		"claim_farmstead":
			return "Objective: claim the Old Farmstead. It pays fiber and seed every day."
		"claim_production":
			var missing: Array = []
			if not _node_claimed("sawmill"):
				missing.append("Sawmill")
			if not _node_claimed("mine"):
				missing.append("Crag Mine")
			return "Objective: claim the %s. Production feeds fusion." \
				% " and ".join(missing)
		"bond_fuse":
			if _has_fused():
				return "Objective: take a stronghold. Your chimera is ready; the first Heirloom Core waits."
			# Fusion locks at two creatures: sending the
			# pair to the Lab is a refusal, not a plan.
			# The third capture is the step that unlocks
			# it, bond or no bond yet.
			if expedition.roster.size() <= 2:
				if not _live_den():
					return "Objective: fusion locks with only two, dens empty. End Day, then Capture a third."
				return "Objective: fusion locks with only two. Capture a third, then fuse a chimera."
			if _full_bond_pair():
				# A Forbidden pair needs an Heirloom Core
				# the first stronghold boss pays. Sending
				# it to the Lab is a refusal, and this
				# stage gates that stronghold behind the
				# fuse, so the words name the Core step.
				if _fuse_pair_needs_core():
					return "Objective: Forbidden pair needs " \
						+ "a Heirloom Core. Take a stronghold; " \
						+ "its boss pays one."
				var meals := _fuse_meal_options()
				var pantry_pays := false
				for meal in meals:
					if int(inventory.get(meal, 0)) > 0:
						pantry_pays = true
				if not pantry_pays and not meals.is_empty():
					var names: Array = []
					for meal in meals:
						names.append(Bloodlines.display_name(
							String(meal)))
					var cook := "a favorite meal" \
						if names.size() > 2 \
						else " or ".join(names)
					# Two wrapped lines is the farm
					# panel's reserve: keep the words
					# inside it, meal names included.
					return "Objective: full bond, fusion " \
						+ "eats a meal. Cook %s, then fuse." \
						% cook
				return "Objective: two creatures hold full bond. Fuse them in the Lab, then take a stronghold."
			if _full_bond_pair_sleeping():
				return "Objective: a full-bond parent is knocked out and wakes tomorrow. End Day, then fuse in the Lab."
			return "Objective: grow bond with favorite meals, fuse a chimera, then take a stronghold."
		"stronghold_last":
			for node in expedition.nodes:
				if String(node["kind"]) == "stronghold" \
						and not bool(node["claimed"]):
					return "Objective: one stronghold left, the %s. Take it and the Spire opens." \
						% String(node["name"])
			return "Objective: one stronghold left. Take it and the Spire opens."
		"spire":
			return "Objective: the Astral Spire. Overthrow the Warlord."
		"ascension":
			return "Objective: Ascension %d. The Spire adapts. Fuse stranger." % (expedition.ascension_wins + 1)
	return ""


## The node the objective points at, or "" when the next step
## is not a place (End Day, recall, bond and fuse). Capture
## points at the nearest live den; day one names the Thorn
## Den in words, so the ring stands there too.
func objective_target() -> String:
	match _objective_stage():
		"craft_net":
			return String(_net_route()[1])
		"capture":
			if not _live_den():
				return "farmstead" if not _node_claimed("farmstead") else ""
			var best := ""
			var best_cost := 1 << 30
			for node in expedition.nodes:
				if String(node["kind"]) != "den" or int(node["respawn_days"]) > 0:
					continue
				if expedition.day == 1 and String(node["id"]) == "den_briar":
					return "den_briar"
				var cost: int = expedition.path_cost(node["pos"])
				if cost < best_cost:
					best_cost = cost
					best = String(node["id"])
			return best
		"reclaim":
			return String(_raided_node()["id"])
		"claim_farmstead":
			return "farmstead"
		"claim_production":
			for node_id in ["sawmill", "mine"]:
				if not _node_claimed(node_id):
					return node_id
			return ""
		"bond_fuse":
			if not _has_fused():
				# Two creatures ring the nearest live den,
				# same truth as the capture objective: the
				# words say capture a third, so the ring
				# stands where that capture lives.
				if expedition.roster.size() > 2:
					# Forbidden pair, no Core: the words
					# say take a stronghold, so the ring
					# stands on the nearest one below.
					if not _fuse_pair_needs_core():
						return ""
				else:
					var den_best := ""
					var den_cost := 1 << 30
					for node in expedition.nodes:
						if String(node["kind"]) != "den" \
								or int(node["respawn_days"]) > 0:
							continue
						var den_path: int = expedition.path_cost(
							node["pos"])
						if den_path < den_cost:
							den_cost = den_path
							den_best = String(node["id"])
					return den_best
			var best := ""
			var best_cost := 1 << 30
			for node in expedition.nodes:
				if String(node["kind"]) != "stronghold" \
						or bool(node["claimed"]):
					continue
				var cost: int = expedition.path_cost(node["pos"])
				if cost < best_cost:
					best_cost = cost
					best = String(node["id"])
			return best
		"stronghold_last":
			for node in expedition.nodes:
				if String(node["kind"]) == "stronghold" and not bool(node["claimed"]):
					return String(node["id"])
			return ""
		"spire", "ascension":
			return "spire"
	return ""


func roster() -> Array:
	return expedition.roster


## One creature's honest state, in words a new player reads at
## a glance. Knocked out outranks assignment: a KO creature is
## not marching or working, whatever its assignment says.
## Benched outranks the squad assignment too: past the cap a
## creature neither marches, fights, nor earns fight XP, so
## its card must not say marching.
static func state_word(creature: Dictionary,
		benched: bool = false) -> String:
	if int(creature.get("ko_days", 0)) > 0:
		return "knocked out, wakes tomorrow"
	var word := "marching"
	var working := String(creature.get("assignment", "squad")) \
		== "working"
	if working:
		var job := String(creature.get("assigned_job", ""))
		word = Bloodlines.display_name(job) \
			if job != "" else "working"
	elif benched:
		word = "benched, squad full"
	if bool(creature.get("hungry", false)):
		# Hungry truth by post: half work on the farm,
		# slower in a fight, plain hungry on the bench
		# where no fight is missed slower. Never death.
		if working:
			word += ", hungry, half work"
		elif benched:
			word += ", hungry"
		else:
			word += ", hungry, slower"
	return word


## The card word for a roster creature, benched read off
## the same marching_squad truth battle, fight XP and
## the warband file pay: awake, on the squad, past cap.
func state_word_for(creature: Dictionary) -> String:
	var benched := false
	if expedition != null \
			and String(creature.get("assignment", "squad")) \
				== "squad" \
			and int(creature.get("ko_days", 0)) <= 0:
		benched = true
		for marching in expedition.marching_squad():
			if String(marching.get("id", "")) \
					== String(creature.get("id", "")):
				benched = false
				break
	return state_word(creature, benched)


## The map status line: real counts, only the states that
## exist right now. Never "marching and working" over a roster
## that is knocked out or idle.
func roster_summary() -> String:
	# Marching is marching_squad's count, not every awake
	# squad assignment: past the cap the rest are benched,
	# and the summary must not march them on paper.
	var marching: int = expedition.marching_squad().size() \
		if expedition != null else 0
	var benched := 0
	var working := 0
	var knocked_out := 0
	var hungry := 0
	for creature in roster():
		if int(creature.get("ko_days", 0)) > 0:
			knocked_out += 1
		elif String(creature.get("assignment", "squad")) == "working":
			working += 1
		else:
			benched += 1
		if bool(creature.get("hungry", false)):
			hungry += 1
	benched = maxi(0, benched - marching)
	var parts: Array = []
	if marching > 0:
		parts.append("%d marching" % marching)
	if benched > 0:
		parts.append("%d benched" % benched)
	if working > 0:
		parts.append("%d working" % working)
	if knocked_out > 0:
		parts.append("%d knocked out" % knocked_out)
	if hungry > 0:
		parts.append("%d hungry" % hungry)
	if parts.is_empty():
		return "No creatures yet. Capture one."
	return "Roster: " + ", ".join(parts) + "."


## Assign a roster creature to work. A creature is either
## marching or working. The earn gate lives here in core,
## not in a button: every door refuses before first
## capture, recall (assign_to_squad) always stays open.
func assign_to_work(creature_id: String, job: String = "") -> bool:
	if not workers_unlocked():
		return false
	for creature in roster():
		if creature["id"] == creature_id:
			var ok: bool = homestead.assign_worker(creature, job)
			refresh_guards()
			return ok
	return false


## The watch on claimed nodes, read off real posts: awake
## workers on Guard and Hunt work guard one node per job
## rank. A knocked out guard keeps the post but covers
## nothing until it wakes, same as every other chore.
## Hungry is half work on this post too, same as the card
## word and the hunt: half the rank, rounded up so a
## rank one watch still stands over its one node.
func refresh_guards() -> Array:
	if expedition == null or homestead == null:
		return []
	var guards: Array = []
	for worker in homestead.workers:
		if String(worker.get("assigned_job", "")) != "guard_hunt":
			continue
		if int(worker.get("ko_days", 0)) > 0:
			continue
		var rank: int = homestead.job_rank(worker, "guard_hunt")
		if bool(worker.get("hungry", false)):
			rank = (rank + 1) / 2
		guards.append({
			"name": String(worker.get("name", worker.get("id", ""))),
			"rank": rank,
		})
	return expedition.apply_guard_coverage(guards)


## Resolve a finished battle through the empire, not the
## map alone: a claim (or a raided node won back) lands
## under the watch already posted the same day. Guard
## coverage used to refresh only at sleep, so the map
## called a guarded claim unguarded until night.
func resolve_battle(node: Dictionary, won: bool, captured: Array,
		dead_wild: int, fighter_ids: Array = []) -> Dictionary:
	var result: Dictionary = expedition.resolve_battle(
		node, won, captured, dead_wild, fighter_ids)
	refresh_guards()
	return result


func assign_to_squad(creature_id: String) -> bool:
	homestead.unassign_worker(creature_id)
	for creature in roster():
		if creature["id"] == creature_id:
			creature["assignment"] = "squad"
			refresh_guards()
			return true
	refresh_guards()
	return false


## End of day across the empire: the farm runs the rest of
## the day that just ended, then nodes pay, dens respawn,
## and the knocked out wake for tomorrow, then everyone
## eats and bond grows on favorites. Farm first, or a
## creature that wakes tonight works today retroactively
## and tonight's node seed sows before it lands.
func end_day() -> Dictionary:
	refresh_guards()
	var left: float = 720.0 - homestead.clock.seconds_into_day
	homestead.advance(left)
	var expedition_result: Dictionary = expedition.end_day()
	refresh_guards()
	var feeding: Dictionary = homestead.feed_day(roster())
	# Tonight's feeding moves the watch by morning: a guard
	# fed tonight covers full rank, a guard who went hungry
	# covers half, and the map must say so before the player
	# trusts it, not at the next night's raid roll.
	refresh_guards()
	save_game()
	return {"expedition": expedition_result, "feeding": feeding,
		"day": expedition.day,
		"report": night_report(expedition_result, feeding)}


## The first night is a report card, not counts: who ate a
## favorite and bonded, who went hungry, what the nodes paid,
## what was raided, which dens refilled, who woke up.
func night_report(exp: Dictionary, feeding: Dictionary) -> String:
	var lines: Array = ["Night report, day %d" % int(exp.get("day", expedition.day))]
	var names := {}
	for creature in roster():
		names[String(creature["id"])] = String(creature.get("name", creature["id"]))
	for cid in feeding.get("bonded", []):
		var meal := ""
		for creature in roster():
			if String(creature["id"]) == String(cid):
				meal = Bloodlines.display_name(String(
					Bloodlines.FAVORITE_MEAL.get(
						creature.get("dominant", ""), "")))
		lines.append("%s ate a favorite (%s). Bond +1." % [names.get(String(cid), cid), meal])
	var plain: Array = []
	for cid in feeding.get("fed", []):
		if not feeding.get("bonded", []).has(cid):
			plain.append(String(names.get(String(cid), cid)))
	if not plain.is_empty():
		lines.append("Ate plain: %s." % ", ".join(plain))
	for cid in feeding.get("rested", []):
		lines.append("%s is Tireless and needed no meal tonight." % names.get(String(cid), cid))
	for cid in feeding.get("hungry", []):
		# Hungry cost by post, same truth as the card
		# word: marching slower, worker half work,
		# benched or knocked out plain hungry.
		var cost := ""
		for creature in roster():
			if String(creature["id"]) == String(cid):
				var hungry_creature: Dictionary = creature.duplicate()
				hungry_creature["hungry"] = true
				var word := state_word_for(hungry_creature)
				if word.ends_with("hungry, slower"):
					cost = " Slower until fed."
				elif word.ends_with("hungry, half work"):
					cost = " Half work until fed."
		lines.append("%s went hungry.%s" % [
			names.get(String(cid), cid), cost])
	var yields: Dictionary = exp.get("yields", {})
	if yields.is_empty():
		# Empty pay has two truths: nothing claimed yet, or
		# every claimed node stands raided. Never tell a
		# player to claim a node they already own.
		var owns_raided := not (exp.get("raided", []) as Array).is_empty()
		if not owns_raided and expedition != null:
			for node in expedition.nodes:
				if bool(node.get("claimed", false)) \
						and bool(node.get("raided", false)):
					owns_raided = true
					break
		lines.append("Nodes paid nothing. Raided nodes pay " \
			+ "again once you win them back." if owns_raided else
			"Nodes paid nothing. Claim a farmstead, sawmill, " \
			+ "or mine and it pays every day.")
	else:
		var parts: Array = []
		for item in yields:
			parts.append("%d %s" % [int(yields[item]),
				Bloodlines.display_name(String(item))])
		lines.append("Nodes paid: %s." % ", ".join(parts))
	for nid in exp.get("raided", []):
		lines.append(("%s was raided and paid nothing tonight. " \
			+ "Win it back, then guard it with a Fang on " \
			+ "Guard and Hunt work.") % _node_name(String(nid)))
	for nid in exp.get("respawned", []):
		lines.append("Wild creatures returned to %s." % _node_name(String(nid)))
	for cid in exp.get("woke", []):
		# A worker wakes to its post, not the squad, and
		# past the cap a squad creature wakes benched:
		# the report names the morning it actually gets,
		# read off the same state word as its card.
		var morning := "can march again"
		for creature in roster():
			if String(creature["id"]) == String(cid):
				if String(creature.get(
						"assignment", "squad")) == "working":
					morning = "returns to work"
				elif state_word_for(creature).begins_with(
						"benched"):
					morning = "benched, squad full"
		lines.append("%s woke up%s." % [
			names.get(String(cid), cid),
			", " + morning if morning.begins_with("benched")
				else " and " + morning])
	return "\n".join(lines)


func _node_name(node_id: String) -> String:
	for node in expedition.nodes:
		if String(node["id"]) == node_id:
			return String(node["name"])
	return node_id


## Fuse two roster creatures. Costs come out of the shared
## pantry; parents stay in the codex; the child joins the roster.
func fuse(a_id: String, b_id: String, opts: Dictionary = {}) -> Dictionary:
	var a: Dictionary = {}
	var b: Dictionary = {}
	for creature in roster():
		if creature["id"] == a_id:
			a = creature
		if creature["id"] == b_id:
			b = creature
	if a.is_empty() or b.is_empty():
		return {"ok": false, "errors": ["both parents must be on the roster"]}
	var staffed: Array = []
	for worker in homestead.workers:
		if worker["id"] != a_id and worker["id"] != b_id:
			staffed.append(String(worker.get("assigned_job", "")))
	var preview_opts := opts.duplicate()
	preview_opts["roster_size"] = roster().size()
	preview_opts["inventory"] = inventory
	preview_opts["staffed_jobs"] = staffed
	var preview := Fusion.preview(a, b, preview_opts)
	if not bool(preview["ok"]):
		return preview
	# Working parents leave their posts before confirming.
	homestead.unassign_worker(a_id)
	homestead.unassign_worker(b_id)
	refresh_guards()
	var done := Fusion.confirm(roster(), inventory, preview)
	if bool(done["ok"]):
		expedition.roster = done["roster"]
		codex.append_array(done["codex"])
		save_game()
	return done


# --- save and load -------------------------------------------------

## Saves written before the serial was kept can hold two
## creatures under one id. Rename the later one, so work orders
## and fusion reach exactly the creature that was picked.
## Borrowed identity leaves here too: the capture gate
## refuses a foe wearing your id or a warlord's, but load
## repaired only duplicates inside the roster, so a record
## naming player_avatar (mangled save) marched beside you
## under one id, fighter naming reaching only the first,
## and a wl_ record did the same at a stronghold. Your id
## stands taken before the roster reads, and a warlord
## prefix renames off the reserved shape; honest ids stand.
func _repair_ids() -> void:
	var seen := {"player_avatar": true}
	for parent in codex:
		seen[String(parent.get("id", ""))] = true
	for creature in roster():
		var base := String(creature.get("id", ""))
		if base.begins_with("wl_"):
			base = "roster_" + base
		var id := base
		var n := 2
		while seen.has(id):
			id = "%s_%d" % [base, n]
			n += 1
		creature["id"] = id
		seen[id] = true


func _highest_serial() -> int:
	var pattern := RegEx.create_from_string("wild_[a-z_]+?_(\\d+)")
	var highest := 0
	for found in pattern.search_all(JSON.stringify(_encode([roster(), codex]))):
		highest = maxi(highest, int(found.get_string(1)))
	return highest


## Dice continue where they left off. A save with no state
## (older than the field, or junk) gets fresh random dice,
## never the seed replay: random is the point.
func _restore_rng(rng: RandomNumberGenerator, raw: Variant) -> void:
	if raw is String and String(raw).is_valid_int():
		rng.state = int(raw)
	else:
		rng.randomize()


func _encode(value: Variant) -> Variant:
	if value is Vector2i:
		return {"__v2i": [value.x, value.y]}
	if value is Dictionary:
		var out := {}
		for key in value:
			out[key] = _encode(value[key])
		return out
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_encode(item))
		return out
	return value


func _decode(value: Variant) -> Variant:
	if value is Dictionary:
		if value.has("__v2i"):
			var pair: Variant = value["__v2i"]
			if pair is Array and pair.size() >= 2:
				return Vector2i(SaveClean.integer(pair[0]),
					SaveClean.integer(pair[1]))
			return Vector2i.ZERO
		var out := {}
		for key in value:
			out[key] = _decode(value[key])
		return out
	if value is Array:
		var out: Array = []
		for item in value:
			out.append(_decode(item))
		return out
	return value


## Leaving for the title always saves first, so Continue on
## the title screen picks up exactly where the player left.
func return_to_title(tree, path: String = SAVE_PATH) -> bool:
	var saved := save_game(path)
	tree.change_scene_to_file("res://title.tscn")
	return saved


func save_game(path: String = SAVE_PATH) -> bool:
	var data := {
		"version": 1,
		"inventory": inventory,
		"codex": _encode(codex),
		"expedition": {
			"day": expedition.day,
			"warband_pos": _encode(expedition.warband_pos),
			"move_left": expedition.move_left,
			"roster": _encode(expedition.roster),
			"nodes": _encode(expedition.nodes),
			"ascension_wins": expedition.ascension_wins,
			"explored": expedition.explored,
			# A cache pays once, ever: the taken set is
			# empire state, or Continue refills every
			# cache the road already paid.
			"caches_taken": expedition.caches_taken,
			"capture_serial": expedition._capture_serial,
			# Random stays random (Micheal, 2026-12-25): the
			# dice sequence is saved, so Continue never
			# replays raid and spawn rolls from the seed and
			# reloading cannot scum a better roll. State is
			# a string; it outgrows JSON-safe integers.
			"rng_state": str(expedition._rng.state),
		},
		"homestead": {
			"rng_state": str(homestead._rng.state),
			"plots": _encode(homestead.plots),
			"hens": _encode(homestead.hens),
			"stations": _encode(homestead.stations),
			"day": homestead.clock.day,
			"seconds_into_day": homestead.clock.seconds_into_day,
		},
	}
	# Atomic write: a crash mid-save leaves the old empire or
	# the new one, never a torn file Continue cannot read.
	return AtomicJson.write(path, data)


## A list of record dicts from the save, or the fresh-game
## fallback when the field is missing, the wrong type, or
## holds no real records. Junk rows drop; positions of real
## rows never shift into a crash.
func _clean_records(raw: Variant, fallback: Array,
		allow_empty: bool = false) -> Array:
	if not raw is Array:
		return fallback
	var out: Array = []
	for row in raw:
		if out.size() >= 256:
			break
		if row is Dictionary:
			out.append(_decode(row))
	if out.is_empty() and not allow_empty:
		return fallback
	return out


static func _claim_road(places: Array,
		end: Vector2i = Vector2i(-1, -1)) -> int:
	# Shortest road from home through every place, in
	# hexes, ending at end when one is named. At most
	# eight places can stand claimed, so every order
	# is cheap to walk at load.
	if places.is_empty():
		return Expedition._hex_distance(
			Vector2i(8, 100), end) if end.x >= 0 else 0
	var best := -1
	for i in range(places.size()):
		var rest: Array = places.duplicate()
		var first: Vector2i = rest[i]
		rest.remove_at(i)
		var road := Expedition._hex_distance(
			Vector2i(8, 100), first) \
			+ _claim_road_from(first, rest, end)
		if best < 0 or road < best:
			best = road
	return best


static func _claim_road_from(
		here: Vector2i, places: Array,
		end: Vector2i = Vector2i(-1, -1)) -> int:
	if places.is_empty():
		return Expedition._hex_distance(here, end) \
			if end.x >= 0 else 0
	var best := -1
	for i in range(places.size()):
		var rest: Array = places.duplicate()
		var next: Vector2i = rest[i]
		rest.remove_at(i)
		var road := Expedition._hex_distance(here, next) \
			+ _claim_road_from(next, rest, end)
		if best < 0 or road < best:
			best = road
	return best


static func _stood_tree(places: Array, limit: int) -> int:
	# Shortest tree through every place stood on, in
	# hexes (Prim). Any road that stood on all of
	# them carries a tree through them inside it, so
	# the tree bounds that road from below however
	# many caches the record names. Stops once the
	# tree passes limit: past it the purse is empty
	# either way and the exact weight changes nothing.
	var unique: Array = []
	var seen := {}
	for place in places:
		var key := "%d,%d" % [place.x, place.y]
		if not seen.has(key):
			seen[key] = true
			unique.append(place)
	if unique.size() < 2:
		return 0
	var nearest: Array = []
	nearest.resize(unique.size())
	for i in range(unique.size()):
		nearest[i] = Expedition._hex_distance(
			unique[0], unique[i])
	nearest[0] = -1
	var weight := 0
	for _step in range(unique.size() - 1):
		var pick := -1
		for i in range(unique.size()):
			if int(nearest[i]) >= 0 and (pick < 0
					or int(nearest[i])
						< int(nearest[pick])):
				pick = i
		weight += int(nearest[pick])
		if weight > limit:
			return weight
		nearest[pick] = -1
		for i in range(unique.size()):
			if int(nearest[i]) >= 0:
				nearest[i] = mini(int(nearest[i]),
					Expedition._hex_distance(
						unique[pick], unique[i]))
	return weight


func load_game(path: String = SAVE_PATH) -> bool:
	# Safe parse first, mutate nothing until the save proves
	# its shape: a torn or foreign file refuses cleanly and
	# the caller starts fresh, instead of half-loading.
	var parsed: Dictionary = AtomicJson.read(path)
	if parsed.is_empty() \
			or SaveClean.integer(parsed.get("version", 0)) != 1:
		return false
	var saved_exp: Variant = parsed.get("expedition")
	var saved_farm: Variant = parsed.get("homestead")
	if not saved_exp is Dictionary or not saved_farm is Dictionary:
		return false
	# Fresh defaults underneath: any field the save mangled
	# falls back to a playable value, never a script error.
	new_game()
	# Pantry holds the named items: load replaced the
	# fresh pantry wholesale, so a partial record left
	# named items missing where battle, map, and craft
	# read keys directly (a script error, not an empty
	# shelf), and an invented item stood in the pantry.
	# The fresh keys are the named set; a missing or
	# junk-typed count stands at zero, never refilled
	# to the starter grant, and honest counts stand.
	var saved_pantry := SaveClean.int_map(
		parsed.get("inventory"), 0, 999999,
		inventory.keys())
	for item in inventory:
		inventory[item] = int(saved_pantry.get(item, 0))
	homestead.inventory = inventory
	expedition.inventory = inventory
	# Codex rows are real retired parents: a junk row
	# alone (mangled save) unlocked gambits and workers
	# before any capture, and a duplicate parent stood
	# twice. Keep named creatures of a real bloodline,
	# first copy stands; honest parents keep the earn.
	# Parents retire in pairs at full bond: fusion
	# refuses a parent under full bond and confirm
	# retires exactly two, so a lone or unbonded row
	# is a shape play never writes, yet it unlocked
	# gambits and workers the same way. Keep
	# full-bond parents in complete pairs only; an
	# incomplete tail leaves with the junk.
	codex = []
	var codex_seen := {}
	for parent in _clean_records(parsed.get("codex"), [], true):
		var parent_id := SaveClean.text(parent.get("id"), 64).strip_edges()
		var parent_name := SaveClean.text(parent.get("name"), 64).strip_edges()
		if parent_id == "" or parent_name == "" \
				or codex_seen.has(parent_id) \
				or SaveClean.integer(parent.get("bond")) \
					!= Fusion.FULL_BOND \
				or not String(parent.get("dominant", "")) \
					in Bloodlines.WHEEL:
			continue
		codex_seen[parent_id] = true
		codex.append(parent)
	if codex.size() % 2 == 1:
		codex.pop_back()
	expedition.day = SaveClean.clamped_int(
		saved_exp.get("day"), 1, 9999, expedition.day)
	# One day across the empire, read early: the road
	# bound below and the bond, codex, and tier bounds
	# further down all pay the later of the two
	# records, so the day is settled once here and
	# restated where the farm clock lands.
	var empire_day := maxi(expedition.day,
		SaveClean.clamped_int(saved_farm.get("day"),
			1, 9999, 1))
	var pos: Variant = _decode(saved_exp.get("warband_pos"))
	# Off the 200x200 country is no place to stand: an
	# off-map record keeps the fresh homestead ground
	# instead of stranding the warband over void.
	if pos is Vector2i and expedition.in_bounds(pos):
		expedition.warband_pos = pos
	# The road stands at days marched: tier stood at
	# nights lived, but a day 1 record naming the
	# warband at the Spire (mangled save) stood 180
	# hexes east before a single march. A day marches
	# MOVE_PER_DAY and every hex costs at least one,
	# so ground past that a day from home was never
	# reached; the warband heals home, the one ground
	# always known. Ground the days paid stands.
	if Expedition._hex_distance(Vector2i(8, 100),
			expedition.warband_pos) \
			> Expedition.MOVE_PER_DAY * empire_day:
		expedition.warband_pos = Vector2i(8, 100)
	expedition.move_left = SaveClean.clamped_int(
		saved_exp.get("move_left"), 0,
		Expedition.MOVE_PER_DAY, expedition.move_left)
	# Move stands at road marched together: the road
	# stood at days marched and move_left at the
	# day's grant, but each paid the same march in
	# full, so a day 1 record naming the warband at
	# the farmstead with a full thirty move (mangled
	# save) marched twenty-two hexes and kept the
	# whole purse. Every hex costs at least one and
	# end_day is the only refill, so move left stands
	# at most at the march the days paid less the
	# ground from home; the ground stands, and an
	# honest purse stands untouched.
	expedition.move_left = mini(expedition.move_left,
		maxi(Expedition.MOVE_PER_DAY * empire_day
			- Expedition._hex_distance(
				Vector2i(8, 100),
				expedition.warband_pos), 0))
	# Roster rows are real creatures: dicts loaded as
	# named let two junk rows unlock gambits and
	# workers before any capture, standing as
	# creatures with no bloodline. Keep named
	# creatures of a real bloodline only; a roster
	# with none real keeps the fresh starter, so
	# Continue always lands playable.
	var real_roster: Array = []
	for creature in _clean_records(
			saved_exp.get("roster"), [], true):
		if SaveClean.text(creature.get("id"), 64) \
				.strip_edges() == "" \
				or SaveClean.text(creature.get("name"), 64) \
					.strip_edges() == "" \
				or not String(creature.get("dominant", "")) \
					in Bloodlines.WHEEL:
			continue
		real_roster.append(creature)
	if not real_roster.is_empty():
		expedition.roster = real_roster
	# Creature fields stand at earned bounds: rows were
	# real creatures, but their fields loaded as named,
	# so a mangled record stood tier 99 with bond 99,
	# level 99, a second bloodline at tier 1, a job it
	# cannot hold, and stats no fusion or level can
	# reach. Heal to the caps the game actually pays:
	# tier 4, full bond 3, level 10 with xp inside its
	# threshold, second bloodline only from fusion
	# (tier 2 up), work only at a job the creature can
	# hold, stats inside four times base (three tier
	# ups and nine levels compound under that; speed
	# never scales, so its bound stays near base).
	for creature in expedition.roster:
		creature["tier"] = SaveClean.clamped_int(
			creature.get("tier"), 1, 4, 1)
		creature["bond"] = SaveClean.clamped_int(
			creature.get("bond"), 0, 3, 0)
		creature["level"] = SaveClean.clamped_int(
			creature.get("level"), 1, 10, 1)
		creature["xp"] = 0 if int(creature["level"]) >= 10 \
			else SaveClean.clamped_int(
				creature.get("xp"), 0,
				100 * int(creature["level"]) - 1, 0)
		var second := String(creature.get("second", ""))
		if int(creature["tier"]) < 2 \
				or not second in Bloodlines.WHEEL:
			second = ""
		creature["second"] = second
		var held_jobs: Array = [String(Bloodlines.JOBS.get(
			String(creature.get("dominant", "")), ""))]
		if second != "":
			held_jobs.append(String(
				Bloodlines.JOBS.get(second, "")))
		if not String(creature.get("assigned_job", "")) \
				in held_jobs:
			creature["assigned_job"] = ""
		if String(creature.get("assignment", "")) \
				!= "working" \
				or String(creature["assigned_job"]) == "":
			creature["assignment"] = "squad"
		var raw_stats: Variant = creature.get("stats")
		var stats: Dictionary = {}
		if raw_stats is Dictionary:
			for key in Bloodlines.BASE_STATS:
				if raw_stats.has(key):
					var cap := 20 if key == "speed" \
						else 4 * int(
							Bloodlines.BASE_STATS[key])
					stats[key] = SaveClean.clamped_int(
						raw_stats[key], 1, cap,
						int(Bloodlines.BASE_STATS[key]))
		creature["stats"] = stats
		# Parts are real parts in their own slots: parts
		# loaded as named, so a mangled record wore an
		# invented head, a head part on its limbs, a
		# number for hide, and no tail, and another
		# record's parts were a bare word. Battle reads
		# parts as a slot map and fusion indexes all
		# four slots, so junk parts crash both. A slot
		# keeps its named part only when that part is
		# real and belongs in the slot, else the
		# dominant bloodline's own part stands. Deep
		# lineage carries a grandparent's part, so a
		# real part in its slot stands whatever
		# bloodline it came from.
		var raw_parts: Variant = creature.get("parts")
		var own_parts: Dictionary = Bloodlines.OWN_PARTS.get(
			String(creature.get("dominant", "")), {})
		var parts: Dictionary = {}
		for slot in ["head", "limbs", "hide", "tail"]:
			var part_id := ""
			if raw_parts is Dictionary:
				part_id = SaveClean.text(
					raw_parts.get(slot), 32)
			if String(Bloodlines.part(part_id)
					.get("slot", "")) != slot:
				part_id = String(own_parts.get(slot, ""))
			parts[slot] = part_id
		creature["parts"] = parts
		# Identity is real identity: parts stood in
		# their slots, but species, trait, signature,
		# immunity, lineage, and the look genome loaded
		# as named, so a tier 1 record (mangled save)
		# stood as an invented species with an invented
		# trait, a signature and immunity no fusion
		# paid, three parents, and a bare word for its
		# look, which the body builder reads as a map.
		# Species heals to a real species of its
		# bloodlines, trait to a real trait or none,
		# signature and immunity restate from the
		# bloodlines themselves, lineage keeps at most
		# the two parents fusion pays and only past
		# tier 1, and the look genome heals field by
		# field: real species in the species seats,
		# bloodline words for pattern and iris, ratio
		# inside its range, a real tail at the tip,
		# the vein only on a forbidden pair, ancestry
		# real species only. Tier 1 wears no genome.
		var dominant := String(creature.get(
			"dominant", ""))
		var real_species: Array = []
		for line in [dominant, second]:
			for row in Creatures.SPECIES.get(line, []):
				real_species.append(
					String(row.get("name", "")))
		var species := SaveClean.text(
			creature.get("species"), 64)
		if not species in real_species:
			# A wild creature is named for its species,
			# so an old record with no species field
			# still knows what it is by its name.
			var by_name := SaveClean.text(
				creature.get("name"), 64)
			species = by_name if by_name in real_species \
				else String(Creatures.SPECIES.get(
					dominant, [{}])[0].get("name", ""))
		creature["species"] = species
		var trait_id := SaveClean.text(
			creature.get("trait"), 32)
		creature["trait"] = trait_id \
			if Bloodlines.TRAITS.has(trait_id) else ""
		var signature: Dictionary = \
			Bloodlines.signature_for(dominant, second)
		creature["signature"] = String(
			signature.get("name", ""))
		creature["immunity"] = \
			Bloodlines.immunity_for(second)
		var lineage: Array = []
		if int(creature["tier"]) >= 2 \
				and creature.get("lineage") is Array:
			for parent_id in creature["lineage"]:
				var clean_id := SaveClean.text(
					parent_id, 64).strip_edges()
				if clean_id != "" \
						and lineage.size() < 2:
					lineage.append(clean_id)
		creature["lineage"] = lineage
		var look: Dictionary = {}
		if int(creature["tier"]) >= 2:
			var raw_look: Variant = creature.get("look")
			if raw_look is Dictionary:
				var any_species: Array = []
				for line in Bloodlines.WHEEL:
					for row in Creatures.SPECIES.get(
							line, []):
						any_species.append(String(
							row.get("name", "")))
				for seat in ["posture_species",
						"skin_species", "ear_source"]:
					var seated := SaveClean.text(
						raw_look.get(seat), 64)
					look[seat] = seated \
						if seated in any_species \
						else species
				for seat in ["pattern", "iris"]:
					var word := SaveClean.text(
						raw_look.get(seat), 32)
					look[seat] = word \
						if word in Bloodlines.WHEEL \
						else second
				look["pattern_ratio"] = clampf(
					SaveClean.number(raw_look.get(
						"pattern_ratio"), 0.34),
					0.0, 1.0)
				var tail_tip := SaveClean.text(
					raw_look.get("tail_tip"), 32)
				look["tail_tip"] = tail_tip \
					if String(Bloodlines.part(tail_tip)
						.get("slot", "")) == "tail" \
					else String(parts.get("tail", ""))
				look["forbidden_vein"] = bool(
					signature.get("forbidden", false))
				var ancestry: Array = []
				if raw_look.get("ancestry") is Array:
					for name in raw_look["ancestry"]:
						var clean_name := SaveClean.text(
							name, 64)
						if clean_name in any_species \
								and ancestry.size() < 2:
							ancestry.append(clean_name)
				look["ancestry"] = ancestry
		creature["look"] = look
		# Gambit lines are real lines: identity stood
		# real, but gambits loaded as named, so a bare
		# word for the program, junk rows among the
		# lines, a line missing its if/do (the editor
		# indexes both directly), junk clause and on
		# fields, and more lines than the editor can
		# ever write (mangled save) crashed battle and
		# the editor. Keep at most the written lines,
		# dict rows only, text if/do with the plain
		# fallback, a text clause, a bool on; unknown
		# words stand, the editor warns on them in the
		# core's own words instead of failing silently.
		var gambit_lines: Array = []
		if creature.get("gambits") is Array:
			for raw_line in creature["gambits"]:
				if gambit_lines.size() \
						>= Battle.MAX_GAMBIT_LINES:
					break
				if not raw_line is Dictionary:
					continue
				var line := {}
				var cond := SaveClean.text(
					raw_line.get("if"), 32).strip_edges()
				line["if"] = cond if cond != "" \
					else "always_nearest"
				var action := SaveClean.text(
					raw_line.get("do"), 32).strip_edges()
				line["do"] = action if action != "" \
					else "head"
				for clause_key in ["and", "not"]:
					var clause := SaveClean.text(
						raw_line.get(clause_key),
						32).strip_edges()
					if clause != "":
						line[clause_key] = clause
				if raw_line.get("on") is bool:
					line["on"] = bool(raw_line["on"])
				gambit_lines.append(line)
		creature["gambits"] = gambit_lines
		# Knockout is a day, hunger is a fact: gambit
		# lines stood real, but ko_days and hungry loaded
		# as named, so a record naming 99 (mangled save)
		# benched a creature for a season against the
		# knockout-a-day law, a dict ko_days crashed
		# every int() read of it, and junk hungry read
		# as starving. Battle pays one day at most;
		# clamp to it, junk types stand at zero, and
		# hungry stands only as a real bool.
		creature["ko_days"] = SaveClean.clamped_int(
			creature.get("ko_days"), 0, 1, 0)
		creature["hungry"] = creature.get("hungry") is bool \
			and bool(creature.get("hungry"))
		# Day state is real day state: meal_rest,
		# work_toggle, and hunt_timer loaded as named,
		# so junk meal_rest rested a Tireless creature
		# unfed, junk work_toggle flipped the hungry
		# half-work phase, and a hunt_timer past a day
		# paid free meat on the first step (a dict
		# timer crashed float()). Meal rest stands
		# only as a real bool on a Tireless creature,
		# work_toggle only as a real bool, and the
		# hunt timer only inside the day it counts;
		# outside stands at zero, never clamped to
		# the edge where meat is nearly free.
		creature["meal_rest"] = creature.get("meal_rest") is bool \
			and bool(creature.get("meal_rest")) \
			and String(creature.get("trait", "")) == "tireless"
		creature["work_toggle"] = creature.get("work_toggle") is bool \
			and bool(creature.get("work_toggle"))
		var hunt_timer := SaveClean.number(
			creature.get("hunt_timer"), 0.0)
		creature["hunt_timer"] = hunt_timer \
			if hunt_timer >= 0.0 and hunt_timer < 720.0 else 0.0
	expedition.nodes = _clean_records(
		saved_exp.get("nodes"), expedition.nodes)
	expedition.heal_node_identity()
	# Claimed ground stands at days marched too: the
	# warband healed home, but a day 1 record naming
	# both strongholds claimed (mangled save) opened
	# the Spire past ground no march reached. A claim
	# lands standing on the place, so a claim past
	# MOVE_PER_DAY a day from home was never stood
	# on; it leaves with its watch and its raid. Home
	# and ground the days paid stand, and every earn
	# bound below reads the healed map.
	for node in expedition.nodes:
		if bool(node.get("claimed", false)) \
				and String(node.get("kind", "")) \
					!= "homestead" \
				and Expedition._hex_distance(
					Vector2i(8, 100), node["pos"]) \
					> Expedition.MOVE_PER_DAY \
						* empire_day:
			node["claimed"] = false
			node["guarded"] = false
			node["guard_name"] = ""
			node["raided"] = false
	# Claimed ground stands at road marched together:
	# claimed ground stood at days marched by
	# distance, but every claim inside that reach
	# stood in full, so a day 3 record naming the
	# Sawmill and the Crag Mine claimed (mangled
	# save) held both on ninety move when the
	# shortest road home through both runs
	# ninety-eight. A claim lands standing on the
	# place and every hex costs at least one, so
	# claimed ground stands only while the shortest
	# road through it fits the march the days paid,
	# nearest standing; ground past the road leaves
	# with its watch and its raid, and an honest
	# conquest stands untouched.
	var claimed_places: Array = []
	for node in expedition.nodes:
		if bool(node.get("claimed", false)) \
				and String(node.get("kind", "")) \
					!= "homestead":
			claimed_places.append(node)
	claimed_places.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var da := Expedition._hex_distance(
				Vector2i(8, 100), a["pos"])
			var db := Expedition._hex_distance(
				Vector2i(8, 100), b["pos"])
			return da < db if da != db \
				else String(a["id"]) < String(b["id"]))
	var standing_places: Array = []
	for node in claimed_places:
		var trial: Array = standing_places.duplicate()
		trial.append(node["pos"])
		if _claim_road(trial) \
				<= Expedition.MOVE_PER_DAY * empire_day:
			standing_places = trial
		else:
			node["claimed"] = false
			node["guarded"] = false
			node["guard_name"] = ""
			node["raided"] = false
	# Move stands at claimed road together: move
	# stood at road marched together and claimed
	# ground at road marched together, but each paid
	# the same march in full, so a day 3 record
	# naming the Sawmill claimed with the warband
	# back at the farmstead and a full thirty move
	# (mangled save) held a purse the road home
	# through the claim never left: home to Sawmill
	# to farmstead runs a hundred hexes on ninety
	# move. A claim lands standing on the place and
	# every hex costs at least one, so the purse
	# stands at most at the march the days paid less
	# the shortest road through claimed ground to
	# the ground under the warband; the claim and
	# the ground stand, and an honest purse stands
	# untouched.
	expedition.move_left = mini(expedition.move_left,
		maxi(Expedition.MOVE_PER_DAY * empire_day
			- _claim_road(standing_places,
				expedition.warband_pos), 0))
	# Cleared dens stand at road marched together
	# (2026-12-31 watchdog): claimed ground stood at
	# road marched together, but a won den paid
	# nothing, so a day 1 record naming Thorn, Bog,
	# and Night dens won with a full thirty move
	# (mangled save) emptied ground a hundred
	# forty-two hexes east and kept the whole
	# purse. A den is won standing on its hex and
	# every hex costs at least one, so the shortest
	# tree through home, the warband, claimed
	# ground, and won dens bounds the road marched
	# from below: dens stand nearest first while
	# the tree fits the march the days paid, a den
	# past the road refills, and the purse stands
	# at most at what the march left past the tree.
	# Won dens then stand with claimed ground in
	# standing_places, so the cache and fog trees
	# below pay the same road. An honest conquest
	# stands untouched: its tree fits the march
	# that paid it by construction.
	var won_dens: Array = []
	for node in expedition.nodes:
		if String(node.get("kind", "")) == "den" \
				and (int(node.get("respawn_days", 0)) > 0
					or node.get("cleared") == true):
			won_dens.append(node)
	won_dens.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var da := Expedition._hex_distance(
				Vector2i(8, 100), a["pos"])
			var db := Expedition._hex_distance(
				Vector2i(8, 100), b["pos"])
			return da < db if da != db \
				else String(a["id"]) < String(b["id"]))
	var den_march := Expedition.MOVE_PER_DAY * empire_day
	var den_tree := _stood_tree(
		[Vector2i(8, 100), expedition.warband_pos]
			+ standing_places, den_march)
	for node in won_dens:
		var trial: Array = [Vector2i(8, 100),
			expedition.warband_pos] + standing_places
		trial.append(node["pos"])
		var trial_tree := _stood_tree(trial, den_march)
		if trial_tree <= den_march:
			standing_places.append(node["pos"])
			den_tree = trial_tree
		else:
			node["respawn_days"] = 0
			node["cleared"] = false
	expedition.move_left = mini(expedition.move_left,
		maxi(den_march - den_tree, 0))
	# Ascension wins are earned at load too: wins
	# loaded as named, so a record naming five wins
	# (mangled save) with no stronghold claimed
	# stood past the Spire gate both strongholds
	# pay, skipping the first Spire win in the
	# objective and flipping the sealed Spire's
	# squad parity on wins nobody fought. A win
	# only ever lands through the gated resolve,
	# and strongholds never unclaim, so wins stand
	# only where the Spire stands open.
	expedition.ascension_wins = SaveClean.clamped_int(
		saved_exp.get("ascension_wins"), 0, 999, 0) \
		if expedition.spire_unlocked() else 0
	# Ascension wins stand at road marched together
	# (2026-12-31 watchdog): wins stood past the
	# Spire gate and dens stood at the road marched,
	# but a win paid no road, so a day 9 record
	# naming both strongholds claimed and two wins
	# with a full thirty move (mangled save) held
	# wins from a Spire no march reached: the tree
	# through home and both holds runs 262 of the
	# 270 the days paid, through the Spire 298. A
	# win is won standing on the Spire hex and
	# every hex costs at least one, so the shortest
	# tree through home, the warband, stood ground,
	# and the Spire bounds the road marched from
	# below: past it the wins leave and the holds
	# stand, inside it the Spire joins stood ground
	# for the cache and fog trees below and the
	# purse stands at most at what the march left
	# past the tree. One standing pays every win:
	# the Spire refights from its own hex. An honest
	# ascension stands untouched, its tree fits the
	# march that paid it by construction.
	if expedition.ascension_wins > 0:
		var spire_pos: Vector2i = expedition \
			.node_by_id("spire")["pos"]
		var spire_tree := _stood_tree(
			[Vector2i(8, 100), expedition.warband_pos]
				+ standing_places + [spire_pos],
			den_march)
		if spire_tree > den_march:
			expedition.ascension_wins = 0
		else:
			standing_places.append(spire_pos)
			expedition.move_left = mini(
				expedition.move_left,
				maxi(den_march - spire_tree, 0))
	# Cores and catalysts are earned at load too:
	# wins stood only past the Spire gate, but the
	# pantry loaded as named, so a record naming
	# five Heirloom Cores and five Pristine
	# Catalysts (mangled save) with no stronghold
	# claimed paid for Forbidden fusions and tier 3
	# grafts nobody earned. The only sources are
	# the first stronghold (one Core) and each
	# Spire win (one of each), strongholds never
	# unclaim, and spending only lowers the count,
	# so the pantry stands at most at what was
	# ever paid.
	inventory["heirloom_core"] = mini(
		int(inventory.get("heirloom_core", 0)),
		expedition.ascension_wins
			+ (1 if expedition._any_stronghold_claimed()
				else 0))
	inventory["pristine_catalyst"] = mini(
		int(inventory.get("pristine_catalyst", 0)),
		expedition.ascension_wins)
	# Tier 4 is earned at load too: the pantry stood
	# at what was ever paid, but a roster record
	# naming tier 4 (mangled save) with no Spire win
	# stood at the cap anyway, reading six gambit
	# lines and rank 4 work nobody earned. Tier 4
	# only lands from two tier 3s paying a Pristine
	# Catalyst, and a Catalyst only lands from a
	# Spire win, so with no win the record stands
	# at tier 3, the most fusion alone pays; past a
	# win the cap stands as earned.
	if expedition.ascension_wins <= 0:
		for creature in expedition.roster:
			if int(creature.get("tier", 1)) > 3:
				creature["tier"] = 3
	# Forbidden is earned at load too: tier 4 stood
	# only past a Spire win, but a roster record
	# naming a Forbidden pair (mangled save) with no
	# stronghold claimed wore Blood Furnace anyway,
	# gold vein and all. First obtain costs an
	# Heirloom Core, a Core only lands from the first
	# stronghold or a Spire win, and strongholds never
	# unclaim, so where no Core was ever paid the
	# forbidden second leaves; signature, immunity,
	# and vein restate, and the second's job leaves
	# with it. Past one claimed hold it stands earned.
	if expedition.ascension_wins <= 0 \
			and not expedition._any_stronghold_claimed():
		for creature in expedition.roster:
			var worn: Dictionary = Bloodlines.signature_for(
				String(creature.get("dominant", "")),
				String(creature.get("second", "")))
			if not bool(worn.get("forbidden", false)):
				continue
			creature["second"] = ""
			creature["signature"] = ""
			creature["immunity"] = \
				Bloodlines.immunity_for("")
			if creature.get("look") is Dictionary:
				creature["look"]["forbidden_vein"] = false
			var own_job := String(Bloodlines.JOBS.get(
				String(creature.get("dominant", "")), ""))
			if String(creature.get("assigned_job", "")) \
					!= own_job:
				creature["assigned_job"] = ""
				creature["assignment"] = "squad"
	# Explored stands only on the map: fog paint reads
	# each key as a tile index, so an off-map or bare
	# word key (mangled save) painted a wrong tile or
	# crashed the beacon pass. Keep canonical in-bounds
	# cells only; the map itself caps the count.
	# Fog stands at days marched too: the road stood
	# at days marched, but a day 1 record naming the
	# Spire explored (mangled save) lifted the fog
	# 180 hexes east before a single march. A day
	# marches MOVE_PER_DAY and sight reaches one
	# ragged hex past REVEAL_RADIUS, so ground past
	# that a day from home was never seen and leaves;
	# ground the days paid stands.
	var explored: Dictionary = {}
	var raw_explored: Variant = saved_exp.get("explored")
	if raw_explored is Dictionary:
		for key in raw_explored:
			var cell := SaveClean.text(key, 16)
			var parts := cell.split(",")
			if parts.size() != 2 \
					or not parts[0].is_valid_int() \
					or not parts[1].is_valid_int() \
					or not SaveClean.bool_field(
						raw_explored, key):
				continue
			var cell_pos := Vector2i(int(parts[0]), int(parts[1]))
			if expedition.in_bounds(cell_pos) \
					and Expedition._hex_distance(
						Vector2i(8, 100), cell_pos) \
						<= Expedition.MOVE_PER_DAY \
							* empire_day \
							+ Expedition.REVEAL_RADIUS \
							+ 1:
				explored["%d,%d" % [cell_pos.x, cell_pos.y]] = true
	expedition.explored = explored
	# The ground under your feet stands explored:
	# explored healed to real cells, but a partial
	# record (mangled save) left the warband standing
	# in fog on Continue, its own hex unseen until
	# the next march revealed it. Marching reveals
	# around the warband at every step, so load does
	# the same once; far country stays fogged.
	expedition.reveal(expedition.warband_pos,
		Expedition.REVEAL_RADIUS)
	# Explored stands at steps marched together:
	# fog stood at days marched by distance, but
	# every hex inside that reach stood explored
	# in full, so a day 1 record naming the whole
	# disc to the fog bound (mangled save) lifted
	# fog over ground no march ever neared. Fog
	# lifts only around hexes stepped on, a day
	# marches MOVE_PER_DAY and every hex costs at
	# least one, and one reveal disc (radius plus
	# its ragged ring) holds at most sixty-one
	# hexes, so explored stands at most at a disc
	# a step plus home. The ground under the
	# warband and nearest ground stand; an honest
	# road stands untouched.
	var fog_paid := 61 * (Expedition.MOVE_PER_DAY
			* empire_day + 1)
	if expedition.explored.size() > fog_paid:
		var fog_keys: Array = \
			expedition.explored.keys()
		fog_keys.sort_custom(
			func(a: String, b: String) -> bool:
				var pa := a.split(",")
				var pb := b.split(",")
				var ca := Vector2i(
					int(pa[0]), int(pa[1]))
				var cb := Vector2i(
					int(pb[0]), int(pb[1]))
				var under_a := Expedition \
					._hex_distance(
						expedition.warband_pos, ca) \
					<= Expedition.REVEAL_RADIUS + 1
				var under_b := Expedition \
					._hex_distance(
						expedition.warband_pos, cb) \
					<= Expedition.REVEAL_RADIUS + 1
				if under_a != under_b:
					return under_a
				var da := Expedition._hex_distance(
					Vector2i(8, 100), ca)
				var db := Expedition._hex_distance(
					Vector2i(8, 100), cb)
				return da < db if da != db else a < b)
		var healed_fog: Dictionary = {}
		for i in range(fog_paid):
			healed_fog[fog_keys[i]] = true
		expedition.explored = healed_fog
	# Taken caches stay taken across Continue; an old
	# save without the field starts empty and playable.
	# Taken stands only on real cache cells: keys loaded
	# as named let junk words, off-map cells, and ground
	# holding no cache stand in the set and crowd the cap
	# ahead of an honest taken cache, refilling it. Keep
	# canonical in-bounds cells cache_at pays on only.
	# Taken stands at days marched too: fog stood at
	# days marched, but a day 1 record naming a far
	# cache taken (mangled save) emptied ground no
	# march ever stepped on, so it never paid when
	# the road reached it. A cache pays only stepped
	# on and a day marches MOVE_PER_DAY, so taken
	# past that a day from home leaves; ground the
	# days paid stands.
	var caches_taken: Dictionary = {}
	var raw_caches: Variant = saved_exp.get("caches_taken")
	if raw_caches is Dictionary:
		for key in raw_caches:
			if caches_taken.size() >= 4096:
				break
			var cell := SaveClean.text(key, 16)
			var parts := cell.split(",")
			if parts.size() != 2 \
					or not parts[0].is_valid_int() \
					or not parts[1].is_valid_int() \
					or not SaveClean.bool_field(
						raw_caches, key):
				continue
			var cell_pos := Vector2i(int(parts[0]), int(parts[1]))
			if expedition.in_bounds(cell_pos) \
					and Expedition.cache_at(cell_pos) != "" \
					and Expedition._hex_distance(
						Vector2i(8, 100), cell_pos) \
						<= Expedition.MOVE_PER_DAY \
							* empire_day:
				caches_taken["%d,%d" % [cell_pos.x, cell_pos.y]] = true
	# Taken caches stand at steps marched together:
	# taken stood at days marched by distance, but
	# every cache inside that reach stood taken in
	# full, so a day 1 record naming forty caches
	# taken (mangled save) emptied forty hexes and
	# paid the timber bound for all of them on
	# thirty move. A cache pays only stepped on and
	# every hex costs at least one, so taken stands
	# at most at the steps the days paid, nearest
	# ground standing; an honest road stands
	# untouched, and the timber bound below reads
	# healed taken, never named taken.
	var steps_paid := Expedition.MOVE_PER_DAY * empire_day
	if caches_taken.size() > steps_paid:
		var taken_keys: Array = caches_taken.keys()
		taken_keys.sort_custom(func(a: String, b: String) -> bool:
			var pa := a.split(",")
			var pb := b.split(",")
			var da := Expedition._hex_distance(
				Vector2i(8, 100),
				Vector2i(int(pa[0]), int(pa[1])))
			var db := Expedition._hex_distance(
				Vector2i(8, 100),
				Vector2i(int(pb[0]), int(pb[1])))
			return da < db if da != db else a < b)
		var healed_taken: Dictionary = {}
		for i in range(steps_paid):
			healed_taken[taken_keys[i]] = true
		caches_taken = healed_taken
	expedition.caches_taken = caches_taken
	# Move stands at taken caches together: move
	# stood at claimed road together and taken
	# caches at steps marched together, but each
	# paid the same march in full, so a day 1
	# record naming thirty caches taken with a
	# full thirty move (mangled save) emptied
	# thirty hexes and kept the whole purse. A
	# cache pays only stepped on and every hex
	# costs at least one, so the purse stands at
	# most at the march the days paid less the
	# caches taken; the caches stand, and an
	# honest purse stands untouched.
	expedition.move_left = mini(expedition.move_left,
		maxi(Expedition.MOVE_PER_DAY * empire_day
			- expedition.caches_taken.size(), 0))
	# Taken caches stand at claimed ground
	# together, and move stands at both together.
	# The tree bound holds with no claim too
	# (2026-12-31 watchdog): gated on a standing
	# claim, a day 2 record naming five caches far
	# north and no claim kept all five and a full
	# purse on sixty move when the tree through
	# home and the caches runs seventy-eight.
	# move stood at claimed road together and at
	# taken caches together, but each paid the
	# same march in full, so a day 2 record naming
	# the farmstead claimed and five caches taken
	# far north (mangled save) kept sixteen move
	# and then both grounds on sixty move when no
	# road stood on both for a hundred. Every
	# place stood on hangs off the road marched,
	# so the shortest tree through home, the
	# warband, claimed ground, and taken caches
	# bounds that road from below: caches stand
	# only while the tree fits the march the days
	# paid, nearest to the road standing (Prim,
	# one pass however many caches are named),
	# the claim stands and caches past the road
	# refill, and the purse stands at most at
	# what the march left past the tree. An
	# honest road stands untouched: its tree fits
	# the march that paid it by construction.
	if not expedition.caches_taken.is_empty():
		var march_paid := Expedition.MOVE_PER_DAY \
			* empire_day
		var stood_places: Array = [Vector2i(8, 100),
			expedition.warband_pos]
		stood_places.append_array(standing_places)
		var tree_weight := _stood_tree(stood_places,
			march_paid)
		var cache_keys: Array = \
			expedition.caches_taken.keys()
		cache_keys.sort()
		var cache_pos: Array = []
		var cache_near: Array = []
		for key in cache_keys:
			var parts := String(key).split(",")
			var cell := Vector2i(int(parts[0]),
				int(parts[1]))
			cache_pos.append(cell)
			var near := -1
			for place in stood_places:
				var dist := Expedition \
					._hex_distance(place, cell)
				if near < 0 or dist < near:
					near = dist
			cache_near.append(near)
		var kept_caches: Dictionary = {}
		while not cache_keys.is_empty():
			var pick := 0
			for i in range(cache_keys.size()):
				if int(cache_near[i]) \
						< int(cache_near[pick]):
					pick = i
			if tree_weight + int(cache_near[pick]) \
					> march_paid:
				break
			tree_weight += int(cache_near[pick])
			kept_caches[cache_keys[pick]] = true
			var picked_pos: Vector2i = \
				cache_pos[pick]
			cache_keys.remove_at(pick)
			cache_pos.remove_at(pick)
			cache_near.remove_at(pick)
			for i in range(cache_pos.size()):
				cache_near[i] = mini(
					int(cache_near[i]),
					Expedition._hex_distance(
						picked_pos, cache_pos[i]))
		expedition.caches_taken = kept_caches
		expedition.move_left = mini(
			expedition.move_left,
			maxi(march_paid - tree_weight, 0))
	# Move stands at explored ground together: move
	# stood at claimed ground and taken caches
	# together, but explored ground paid nothing, so
	# a day 1 record naming ground thirty-four hexes
	# east explored with a full thirty move (mangled
	# save) saw thirty hexes of road and kept the
	# whole purse. Fog lifts only around hexes
	# stepped on and sight reaches REVEAL_RADIUS
	# plus its ragged hex past the last step, so the
	# farthest explored cell bounds the road from
	# below by its distance from home less that
	# sight; the purse stands at most at the march
	# the days paid less that reach, the explored
	# ground stands, and an honest purse stands
	# untouched. The reach is read off healed fog,
	# never named fog.
	var fog_reach := 0
	var fog_ends: Array = []
	var fog_end_vals: Array = []
	for key in expedition.explored:
		var parts := String(key).split(",")
		if parts.size() != 2:
			continue
		var cell := Vector2i(int(parts[0]),
			int(parts[1]))
		fog_reach = maxi(fog_reach,
			Expedition._hex_distance(
				Vector2i(8, 100), cell)
				- Expedition.REVEAL_RADIUS - 1)
		var axial_q := cell.x \
			- (cell.y - (cell.y & 1)) / 2
		var axial_s := -axial_q - cell.y
		var end_vals := [axial_q, -axial_q,
			cell.y, -cell.y, axial_s, -axial_s]
		for i in range(end_vals.size()):
			if fog_ends.size() <= i:
				fog_ends.append(cell)
				fog_end_vals.append(end_vals[i])
			elif int(end_vals[i]) \
					> int(fog_end_vals[i]):
				fog_ends[i] = cell
				fog_end_vals[i] = end_vals[i]
	# Move stands at explored extremes together:
	# move stood at the farthest explored cell, but
	# opposite extremes each paid that reach in
	# full, so a day 2 record naming ground
	# thirty-four hexes north and thirty-four south
	# explored with a full thirty move (mangled
	# save) saw both ends of the country and kept
	# the whole purse. Each extreme was seen from a
	# hex stepped on within sight, so the shortest
	# tree through home and both extremes, less
	# sight at each end, bounds the road marched
	# from below; the purse stands at most at the
	# march the days paid less that tree, the
	# explored ground stands, and an honest purse
	# stands untouched. The axial extremes are the
	# ends any road is judged by, so six cells
	# carry the bound however much fog stands.
	# Move stands at explored ground and stood
	# ground together (2026-12-31 watchdog): the
	# extremes tree hung off home alone, so a day 2
	# record naming ground thirty hexes north
	# explored and a cache taken thirty-two hexes
	# south (mangled save) paid each end of the
	# country separately and kept nearly the whole
	# purse on sixty move. The warband, claimed
	# ground, and taken caches were stood on, and
	# each extreme was seen from within sight, so
	# one tree through all of them, less sight at
	# each end, bounds the road marched from below;
	# the explored ground and the cache stand, and
	# an honest purse stands untouched.
	var fog_stood: Array = [Vector2i(8, 100),
		expedition.warband_pos]
	fog_stood.append_array(standing_places)
	for key in expedition.caches_taken:
		var cparts := String(key).split(",")
		if cparts.size() == 2:
			fog_stood.append(Vector2i(
				int(cparts[0]), int(cparts[1])))
	var fog_sight := Expedition.REVEAL_RADIUS + 1
	# Move stands at every explored extreme together
	# (2026-12-31 watchdog): extremes stood in pairs
	# and triples, but a fourth extreme paid only
	# what triples already charged, so a day 3 record
	# naming ground thirty-one hexes north, thirty
	# south, east, and northwest explored with a full thirty move
	# (mangled save) saw four ends of the country and
	# kept twelve on ninety move. The six axial
	# extremes are the ends any road is judged by, so
	# every subset of them stands in one tree through
	# stood ground, less sight at each end; no count
	# of extremes pays less than the tree that saw
	# them all, the explored ground stands, and an
	# honest purse stands untouched.
	var fog_unique: Array = []
	for end_cell in fog_ends:
		if not fog_unique.has(end_cell):
			fog_unique.append(end_cell)
	for mask in range(1, 1 << fog_unique.size()):
		var fog_trial: Array = fog_stood.duplicate()
		var ends := 0
		for i in range(fog_unique.size()):
			if mask & (1 << i):
				fog_trial.append(fog_unique[i])
				ends += 1
		if ends < 2:
			continue
		fog_reach = maxi(fog_reach,
			_stood_tree(fog_trial,
				Expedition.MOVE_PER_DAY
					* empire_day
					+ ends * fog_sight)
				- ends * fog_sight)
	expedition.move_left = mini(expedition.move_left,
		maxi(Expedition.MOVE_PER_DAY * empire_day
			- fog_reach, 0))
	# Old saves can hold battle-shaped roster records: a
	# capture that joined as a battle unit, a fusion child
	# carrying birth hp. Heal those records to identity
	# shape; bond and assignment are earned, keep them.
	for i in range(expedition.roster.size()):
		var record: Dictionary = expedition.roster[i]
		if record.has("captured") or record.has("statuses") \
				or record.has("hp") or record.has("max_hp"):
			expedition.roster[i] = Expedition.heal_record(record)
	# Battle state does not ride the roster: battle
	# shape healed only when hp, captured, statuses,
	# or max_hp named it, so a plain roster record
	# carrying ct, warlord, player_avatar, keep,
	# dead, or shield loaded as named (mangled save).
	# The next fight read ct raw (a dict crashes
	# float(), a pile starts ready), fielded a roster
	# creature as a warlord wearing your net hand,
	# and team/wild said foe. Battle keys leave
	# every roster record, after the rebuild above
	# has read the flat fields it heals from; team
	# and wild restate as yours, the shape starter,
	# capture, and fusion all write.
	for creature in expedition.roster:
		for battle_key in Expedition.BATTLE_KEYS:
			creature.erase(battle_key)
		creature["team"] = "player"
		creature["wild"] = false
	_repair_ids()
	# Older saves have no serial: read it off the ids they hold.
	expedition._capture_serial = maxi(_highest_serial(),
		SaveClean.clamped_int(saved_exp.get("capture_serial"), 0, 999999999, 0))
	_restore_rng(expedition._rng, saved_exp.get("rng_state"))
	_restore_rng(homestead._rng, saved_farm.get("rng_state"))
	homestead.plots = _clean_records(
		saved_farm.get("plots"), homestead.plots)
	# Plots are the sixteen named plots: heal whatever
	# arrived before the farm reads it.
	homestead.heal_plots()
	homestead.hens = _clean_records(
		saved_farm.get("hens"), homestead.hens)
	# Hens are the four named hens: heal whatever
	# arrived before the farm reads it. The farm
	# clock pays the settled empire day first:
	# eggs waiting stand at three a day laid, and
	# healing against the fresh day 1 clock clamped
	# an honest day 20 hen to three on Continue.
	homestead.clock.day = empire_day
	homestead.heal_hens()
	# Stations are a name -> record map, not a list.
	var raw_stations: Variant = saved_farm.get("stations")
	if raw_stations is Dictionary and not raw_stations.is_empty():
		var stations: Dictionary = {}
		for key in raw_stations:
			var station_id := SaveClean.text(key, 32)
			if station_id != "" and raw_stations[key] is Dictionary:
				stations[station_id] = _decode(raw_stations[key])
		if not stations.is_empty():
			homestead.stations = stations
	# Stations are the named mill and oven: heal whatever
	# arrived before the kitchen reads it.
	homestead.heal_stations()
	homestead.clock.day = SaveClean.clamped_int(
		saved_farm.get("day"), 1, 9999, homestead.clock.day)
	# One day across the empire: the two records named
	# the day separately, so a record naming farm day
	# ahead of map day (or the reverse) kept both and
	# the farm and the map disagreed forever. The
	# later day is the empire's day; honest records
	# already agree and stand untouched.
	empire_day = maxi(expedition.day,
		homestead.clock.day)
	expedition.day = empire_day
	homestead.clock.day = empire_day
	# Bond stands at nights lived: roster bond
	# clamped only to the cap, so a day 1 record
	# naming two full-bond creatures (mangled
	# save) stood ready to fuse before a single
	# favorite meal was ever fed. Bond grows one
	# a night and never past full, so it stands
	# at most at the nights lived; an honestly
	# bonded pair past its third night stands.
	for creature in expedition.roster:
		creature["bond"] = mini(
			int(creature.get("bond", 0)),
			mini(Fusion.FULL_BOND, empire_day - 1))
	# Retired parents stand at nights lived:
	# roster bond stood at nights lived, but a
	# day 1 record naming a full-bond codex pair
	# (mangled save) unlocked gambits and workers
	# before any parent could have bonded, let
	# alone fused. Parents retire only at full
	# bond, three nights in, so before day 4 the
	# codex stands empty; a day 4 pair stands.
	if empire_day - 1 < Fusion.FULL_BOND:
		codex = []
	# Tier stands at nights lived: retired parents
	# stood at nights lived, but a day 1 record
	# naming a tier 3 chimera (mangled save) stood
	# fused twice before any parent could have
	# bonded. A tier up needs two full-bond
	# parents and the child starts bond at zero,
	# so tier 2 lands day 4 at earliest, tier 3
	# day 7, tier 4 day 10 past its Spire gate;
	# the record stands at the tier nights paid.
	# A drop to tier 1 sheds what fusion paid:
	# second bloodline, signature, immunity,
	# lineage, look, and the second's job.
	var tier_paid := 1 + (empire_day - 1) \
			/ Fusion.FULL_BOND
	for creature in expedition.roster:
		if int(creature.get("tier", 1)) <= tier_paid:
			continue
		creature["tier"] = tier_paid
		if tier_paid >= 2:
			continue
		creature["second"] = ""
		creature["signature"] = ""
		creature["immunity"] = \
			Bloodlines.immunity_for("")
		creature["lineage"] = []
		creature["look"] = {}
		var own_species: Array = []
		for row in Creatures.SPECIES.get(
				String(creature.get("dominant", "")),
				[]):
			own_species.append(
				String(row.get("name", "")))
		if not String(creature.get("species", "")) \
				in own_species:
			creature["species"] = String(
				own_species[0]) \
				if not own_species.is_empty() else ""
		var own_job := String(Bloodlines.JOBS.get(
			String(creature.get("dominant", "")), ""))
		if String(creature.get("assigned_job", "")) \
				!= own_job:
			creature["assigned_job"] = ""
			creature["assignment"] = "squad"
	# Retired parents stand at tier lived together
	# (2026-12-31 watchdog): roster tier stood at
	# nights lived, but a retired parent's tier loaded
	# as named, so a day 4 record naming a tier 99
	# Gale parent beside a tier 2 Mire parent (mangled
	# save) charged the fusion meal as a graft at the
	# Gale's omelet exactly and kept a second
	# bloodline no tier 1 parent ever wore. A parent
	# bonded full at its tier before retiring and the
	# child starts bond at zero, so a parent's tier
	# lands a generation behind the roster's: tier 1
	# parents retire day 4, tier 2 day 7, tier 4 day
	# 13. Parents stand at the tier that generation
	# paid, a drop to tier 1 sheds the second, and an
	# honest lineage stands untouched.
	var parent_tier_paid := 1 + maxi(empire_day - 4, 0) \
			/ Fusion.FULL_BOND
	for parent in codex:
		parent["tier"] = SaveClean.clamped_int(
			parent.get("tier"), 1,
			mini(4, parent_tier_paid), 1)
		if int(parent["tier"]) < 2 or not String(
				parent.get("second", "")) \
				in Bloodlines.WHEEL:
			parent["second"] = ""
	# A full day elapsed is dawn, not a time inside the
	# day: 720 exactly left Sleep advancing zero every
	# night and the farm frozen while raids and hunger
	# kept running. Wrap it like Clock.advance does.
	homestead.clock.seconds_into_day = fmod(clampf(
		SaveClean.number(saved_farm.get("seconds_into_day"),
			homestead.clock.seconds_into_day), 0.0, 720.0),
		720.0)
	# Growth stands at seconds lived: eggs waiting
	# survived Continue at days lived, but plot
	# growth clamped only to the crop's own time,
	# so a day 1 record naming ready wheat and
	# full-grown ember (mangled save) harvested a
	# field nobody grew. Growth pays at most a
	# second a second from Minute 1 (unwatered
	# pays half), so it stands at most at the
	# seconds lived; a ready crop short of its
	# time stands growing at what the clock paid.
	# A field honestly grown stands untouched.
	var seconds_lived: float = float(empire_day - 1) * 720.0 \
			+ homestead.clock.seconds_into_day
	for plot in homestead.plots:
		if not String(plot.get("state", "")) \
				in ["growing", "ready"]:
			continue
		var crop_time := float(Homestead.CROPS.get(
			String(plot.get("crop", "")), {})
			.get("grow_seconds", 0.0))
		if crop_time <= 0.0:
			continue
		plot["growth"] = minf(
			float(plot.get("growth", 0.0)),
			seconds_lived)
		if String(plot["state"]) == "ready" \
				and float(plot["growth"]) < crop_time:
			plot["state"] = "growing"
	# Kitchen stands at seconds lived: growth stood
	# at seconds lived, but station progress clamped
	# only to the recipe's own time, so a day 1
	# record at second zero naming the mill and
	# oven a breath from done (mangled save)
	# finished both on the first tick, meals nobody
	# cooked. Progress pays at most a second a
	# second from Minute 1, so it stands at most
	# at the seconds lived; a kitchen honestly
	# underway stands untouched.
	for station_id in homestead.stations:
		var station: Dictionary = \
			homestead.stations[station_id]
		station["progress"] = minf(
			float(station.get("progress", 0.0)),
			seconds_lived)
	# Hunt stands at seconds lived: kitchen stood
	# at seconds lived, but hunt_timer clamped only
	# inside its day, so a day 1 record at second
	# zero naming a hunter a breath from done
	# (mangled save) paid meat on the first step,
	# a hunt nobody hunted. The timer pays at most
	# a second a second from Minute 1, so it stands
	# at most at the seconds lived; a hunter
	# honestly underway stands untouched.
	for creature in expedition.roster:
		creature["hunt_timer"] = minf(
			float(creature.get("hunt_timer", 0.0)),
			seconds_lived)
	# Laying stands at seconds lived: hunt stood
	# at seconds lived, but egg_timer clamped only
	# inside one laying cycle, so a day 1 record
	# at second zero naming a hen a breath from
	# laying (mangled save) laid on the first
	# step, an egg nobody waited for. The timer
	# pays at most a second a second from Minute
	# 1, so it stands at most at the seconds
	# lived; a hen honestly underway stands
	# untouched, and past one cycle the cycle
	# clamp already bounds it.
	for hen in homestead.hens:
		hen["egg_timer"] = minf(
			float(hen.get("egg_timer", 0.0)),
			seconds_lived)
	# Pantry eggs stand at days laid: laying stood
	# at seconds lived and eggs waiting at three a
	# day a hen, but pantry eggs loaded as named,
	# so a day 1 record naming a million eggs
	# (mangled save) cooked omelets nobody laid.
	# Hens are the only egg source and four hens
	# lay twelve a day, so the pantry stands at
	# most at twelve a day lived; cooking only
	# lowers it, and an honest pantry stands.
	# Pantry and waiting stand together too: each
	# bound paid the same hens in full, so twelve
	# in the pantry beside twelve waiting held
	# twenty-four eggs the hens laid twelve of.
	# Waiting stands, the pantry stands at what
	# is left of what the hens laid.
	var eggs_waiting := 0
	for hen in homestead.hens:
		eggs_waiting += int(hen.get("eggs_waiting", 0))
	inventory["egg"] = mini(
		int(inventory.get("egg", 0)),
		maxi(Homestead.HEN_COUNT * 3 * empire_day
			- eggs_waiting, 0))
	# Pantry meals stand at bakes lived: pantry eggs
	# stood at days laid, but cooked meals loaded as
	# named, so a day 1 record naming a million bread
	# and omelets (mangled save) fed favorites nobody
	# baked. The one oven is the only meal source and
	# a bake takes BAKE_SECONDS of the 720-second day,
	# so meals stand at most at twelve a day lived
	# across every meal; eating only lowers the
	# count, and an honest pantry stands untouched.
	var meals_paid := int(720.0 \
		/ Homestead.BAKE_SECONDS) * empire_day
	for meal in Homestead.MEALS:
		var held := mini(
			int(inventory.get(meal, 0)), meals_paid)
		inventory[meal] = held
		meals_paid -= held
	# Pantry flour stands at grinds lived: pantry
	# meals stood at bakes lived, but flour loaded
	# as named, so a day 1 record naming a million
	# flour (mangled save) baked bread nobody
	# ground. The one mill is the only flour source
	# and a grind takes MILL_SECONDS of the
	# 720-second day, so flour stands at most at
	# twenty-four a day lived; baking only lowers
	# it, and an honest pantry stands untouched.
	inventory["flour"] = mini(
		int(inventory.get("flour", 0)),
		int(720.0 / Homestead.MILL_SECONDS)
			* empire_day)
	# Pantry crops stand at harvests lived: pantry
	# flour stood at grinds lived, but wheat,
	# turnips, and ember peppers loaded as named,
	# so a day 1 record naming a million of each
	# (mangled save) milled and cooked a harvest
	# nobody grew. Harvest is the only crop source:
	# PLOT_COUNT plots at most, two a harvest, a
	# crop's grow_seconds to grow, so each crop
	# stands at most at the harvests the days
	# lived could have paid; milling and cooking
	# only lower it, and an honest pantry stands.
	for crop in Homestead.CROPS:
		var grow_seconds := float(
			Homestead.CROPS[crop].get(
				"grow_seconds", 0.0))
		if grow_seconds <= 0.0:
			continue
		inventory[crop] = mini(
			int(inventory.get(crop, 0)),
			int(720.0 / grow_seconds
				* float(Homestead.PLOT_COUNT * 2))
				* empire_day)
	# Pantry seeds stand at harvests lived: pantry
	# crops stood at harvests lived, but wheat,
	# turnip, and ember seeds loaded as named, so a
	# day 1 record naming a million of each (mangled
	# save) sowed a field nobody seeded. Seed sources
	# are the starter grant, one seed back a harvest
	# across PLOT_COUNT plots, and node yields read
	# off the specs, so each seed stands at most at
	# the grant plus what the days lived could have
	# paid; sowing only lowers it, and an honest
	# pantry stands untouched.
	var seed_grant := {"wheat_seed": 8,
		"turnip_seed": 4, "ember_pepper_seed": 2}
	var seed_named := {}
	for crop in Homestead.CROPS:
		var seed_item := String(
			Homestead.CROPS[crop].get("seed", ""))
		var seed_grow := float(
			Homestead.CROPS[crop].get(
				"grow_seconds", 0.0))
		if seed_item == "" or seed_grow <= 0.0:
			continue
		seed_named[seed_item] = int(
			inventory.get(seed_item, 0))
		var node_pay := 0
		for spec in Expedition.NODE_SPECS:
			node_pay += int((spec[4] as Dictionary)
				.get(seed_item, 0))
		# Pantry seeds stand at seeds sown together:
		# seeds stood at harvests lived in full beside
		# the field, so a day 1 record naming the full
		# bound beside crops already growing (mangled
		# save) held the sown seeds twice. Sowing
		# spends the seed at the tap and it stands in
		# the ground until harvest returns it, so the
		# field stands and the pantry stands at what
		# is left of what was paid; an honest pantry
		# stands untouched.
		var sown := 0
		for plot in homestead.plots:
			if String(plot.get("crop", "")) == crop \
					and String(plot.get("state", "")) \
						in ["growing", "ready"]:
				sown += 1
		inventory[seed_item] = mini(
			int(inventory.get(seed_item, 0)),
			maxi(int(seed_grant.get(seed_item, 0))
				+ (int(720.0 / seed_grow
					* float(Homestead.PLOT_COUNT))
					+ node_pay) * empire_day
				- sown, 0))
	# Pantry timber stands at caches taken: pantry
	# seeds stood at harvests lived, but wood, fiber,
	# and stone loaded as named, so a day 1 record
	# naming a million of each (mangled save) crafted
	# nets and cleared plots nobody gathered for.
	# Sources are caches stepped on at two apiece,
	# read off the healed taken record, and node
	# yields read off the specs, so each stands at
	# most at what the record and the days lived
	# could have paid; crafting and clearing only
	# lower it, and an honest pantry stands untouched.
	var timber_paid := {}
	for timber in ["wood", "fiber", "stone"]:
		var cache_paid := 0
		for key in expedition.caches_taken:
			var parts := String(key).split(",")
			if parts.size() == 2 and Expedition.cache_at(
					Vector2i(int(parts[0]),
						int(parts[1]))) == timber:
				cache_paid += 2
		var timber_node_pay := 0
		for spec in Expedition.NODE_SPECS:
			timber_node_pay += int(
				(spec[4] as Dictionary).get(timber, 0))
		timber_paid[timber] = cache_paid \
			+ timber_node_pay * empire_day
		inventory[timber] = mini(
			int(inventory.get(timber, 0)),
			int(timber_paid[timber]))
	# Pantry nets stand at timber paid: pantry timber
	# stood at caches taken, but nets loaded as named,
	# so a day 1 record naming a million nets (mangled
	# save) netted every den nobody crafted for. Nets
	# are the starter three plus one crafted per wood
	# and fiber ever paid, so they stand at most at
	# three plus the lesser timber bound above;
	# throwing only lowers the count, and an honest
	# pantry stands untouched.
	inventory["net"] = mini(
		int(inventory.get("net", 0)),
		3 + mini(int(timber_paid.get("wood", 0)),
			int(timber_paid.get("fiber", 0))))
	# Cleared plots stand at timber paid: pantry nets
	# stood at timber paid, but plot unlocks loaded as
	# named, so a day 1 record naming all sixteen
	# plots cleared (mangled save) farmed ground
	# nobody cleared. Clearing past the starter four
	# costs CLEAR_WOOD_COST wood a plot and wood only
	# ever paid what the timber bound above paid, so
	# cleared ground past the starter four stands at
	# most at that bound over the cost, first plots
	# in field order standing; ground past it stands
	# locked and bare, as uncleared ground does.
	# Crafting nets only competes for the same wood,
	# so an honest field stands untouched.
	# Cleared plots stand at timber crafted together:
	# pantry timber stood at timber thrown together,
	# but cleared ground stood at wood paid in full
	# beside the nets, so a day 1 record naming seven
	# nets and three plots cleared past the starter
	# (mangled save) spent ten wood of the six ever
	# paid. Nets past the starter three were crafted
	# from a wood apiece, held and thrown together
	# read off healed creatures and capped at the
	# timber ever paid, so cleared ground stands at
	# what wood is left; the nets stand, and an
	# honest field stands untouched.
	var nets_thrown_early := maxi(
		expedition.roster.size() - 1, 0) \
		+ codex.size() / 2
	var crafted_early := clampi(
		int(inventory.get("net", 0))
			+ nets_thrown_early - 3,
		0, mini(int(timber_paid.get("wood", 0)),
			int(timber_paid.get("fiber", 0))))
	var cleared_paid := maxi(
		int(timber_paid.get("wood", 0))
			- crafted_early, 0) \
		/ Homestead.CLEAR_WOOD_COST
	for i in range(homestead.plots.size()):
		if i < 4 \
				or not bool(homestead.plots[i].get(
					"unlocked", false)):
			continue
		if cleared_paid > 0:
			cleared_paid -= 1
			continue
		homestead.plots[i] = {"state": "bare",
			"crop": "", "growth": 0.0,
			"watered": false, "unlocked": false}
	# Pantry seeds stand at cleared ground together
	# (2026-12-31 watchdog): pantry seeds stood at
	# seeds sown together, but the sown count read
	# the field before this heal, so a day 1 record
	# naming twenty-eight wheat seed beside sixteen
	# wheat growing on sixteen unlocked plots
	# (mangled save) lost its seed to nine crops
	# the heal itself reset bare. Seeds stand last,
	# off the field that stands: the seed named
	# before the sown cut, less only the crops
	# still in cleared ground, read off the specs;
	# an honest pantry stands untouched.
	for crop in Homestead.CROPS:
		var cleared_seed := String(
			Homestead.CROPS[crop].get("seed", ""))
		var cleared_grow := float(
			Homestead.CROPS[crop].get(
				"grow_seconds", 0.0))
		if cleared_seed == "" or cleared_grow <= 0.0:
			continue
		var cleared_node_pay := 0
		for spec in Expedition.NODE_SPECS:
			cleared_node_pay += int(
				(spec[4] as Dictionary)
					.get(cleared_seed, 0))
		var sown_standing := 0
		for plot in homestead.plots:
			if String(plot.get("crop", "")) == crop \
					and String(plot.get("state", "")) \
						in ["growing", "ready"]:
				sown_standing += 1
		inventory[cleared_seed] = mini(
			int(seed_named.get(cleared_seed, 0)),
			maxi(int(seed_grant.get(cleared_seed, 0))
				+ (int(720.0 / cleared_grow
					* float(Homestead.PLOT_COUNT))
					+ cleared_node_pay) * empire_day
				- sown_standing, 0))
	# Pantry timber stands at timber spent together:
	# pantry timber, nets, and cleared plots each
	# stood at timber paid in full, so a day 1 record
	# naming six wood, four fiber, seven nets, and
	# every plot cleared (mangled save) spent the
	# same timber three times. Nets past the starter
	# three were crafted from a wood and a fiber
	# apiece (thrown nets only raise what was
	# crafted), and cleared ground past the starter
	# four cost CLEAR_WOOD_COST wood a plot, so the
	# pantry stands at what is left of what was
	# paid; nets and cleared ground stand, and an
	# honest pantry stands untouched.
	var crafted_min := maxi(
		int(inventory.get("net", 0)) - 3, 0)
	var cleared_past_starter := 0
	for i in range(4, homestead.plots.size()):
		if bool(homestead.plots[i].get(
				"unlocked", false)):
			cleared_past_starter += 1
	inventory["wood"] = mini(
		int(inventory.get("wood", 0)),
		maxi(int(timber_paid.get("wood", 0))
			- crafted_min
			- cleared_past_starter
				* Homestead.CLEAR_WOOD_COST, 0))
	inventory["fiber"] = mini(
		int(inventory.get("fiber", 0)),
		maxi(int(timber_paid.get("fiber", 0))
			- crafted_min, 0))
	# Kitchen queue stands at bakes lived: pantry meals
	# stood at bakes lived, but station queues loaded
	# as named, so a day 1 record naming a thousand
	# bread and flour queued (mangled save) baked and
	# milled work nobody paid for, walking straight
	# past the pantry bounds. The one oven bakes a
	# meal per BAKE_SECONDS of the 720-second day and
	# the one mill grinds per MILL_SECONDS, so each
	# queue stands at most at a day's work a day
	# lived, head of the queue standing; an honest
	# queue stands untouched.
	for station_id in homestead.stations:
		var station_queue: Array = \
			homestead.stations[station_id]["queue"]
		var station_seconds := Homestead.MILL_SECONDS \
			if station_id == "mill" \
			else Homestead.BAKE_SECONDS
		var queue_paid := int(720.0 / station_seconds) \
			* empire_day
		while station_queue.size() > queue_paid:
			station_queue.pop_back()
	# Pantry eggs stand at eggs cooked together:
	# pantry and waiting eggs stood at days laid
	# together, but eggs already cooked into held
	# meals and spent into the oven queue drew the
	# same hens again, so a day 1 record naming
	# twelve pantry eggs beside four omelets, two
	# elixirs, and an omelet queued (mangled save)
	# held twenty-four eggs four hens laid at most
	# twelve of. Queueing spends its inputs at the
	# tap, so cooked and queued eggs are laid eggs
	# already spent, read off the recipes; they
	# stand, and the pantry stands at what is left
	# of what the hens laid. Meals and queue stand
	# at their own bounds above first, so this
	# reads healed cooking, never named cooking.
	var eggs_cooked := 0
	for recipe_id in Homestead.RECIPES:
		var egg_cost := int((Homestead.RECIPES[recipe_id]
			.get("inputs", {}) as Dictionary)
			.get("egg", 0))
		if egg_cost <= 0:
			continue
		eggs_cooked += egg_cost * int(
			inventory.get(recipe_id, 0))
		var recipe_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				recipe_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				eggs_cooked += egg_cost
	var egg_named := int(inventory.get("egg", 0))
	inventory["egg"] = mini(
		int(inventory.get("egg", 0)),
		maxi(Homestead.HEN_COUNT * 3 * empire_day
			- eggs_waiting - eggs_cooked, 0))
	# Pantry flour stands at flour baked together:
	# pantry eggs stood at eggs cooked together, but
	# flour already baked into held bread and spent
	# into the oven queue drew the same mill again,
	# so a day 1 record naming twenty-four flour
	# beside eight bread and four bread queued
	# (mangled save) held thirty-six flour the one
	# mill ground at most twenty-four of. Queueing
	# spends its inputs at the tap, so baked and
	# queued flour is ground flour already spent,
	# read off the recipes; it stands, and the
	# pantry stands at what is left of what the
	# mill ground. Meals and queue stand at their
	# own bounds above first, so this reads healed
	# baking, never named baking.
	var flour_baked := 0
	for recipe_id in Homestead.RECIPES:
		var flour_cost := int((Homestead.RECIPES[recipe_id]
			.get("inputs", {}) as Dictionary)
			.get("flour", 0))
		if flour_cost <= 0:
			continue
		flour_baked += flour_cost * int(
			inventory.get(recipe_id, 0))
		var flour_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				flour_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				flour_baked += flour_cost
	var flour_named := int(inventory.get("flour", 0))
	inventory["flour"] = mini(
		int(inventory.get("flour", 0)),
		maxi(int(720.0 / Homestead.MILL_SECONDS)
			* empire_day - flour_baked, 0))
	# Pantry wheat stands at wheat milled together:
	# pantry flour stood at flour baked together, but
	# wheat already milled into held flour, baked
	# into held bread, and spent into both queues
	# drew the same harvest again, so a day 1 record
	# naming thirty-two wheat beside twelve flour,
	# eight bread, four bread queued, and four flour
	# queued (mangled save) held sixty wheat sixteen
	# plots harvested at most thirty-two of. Queueing
	# spends its inputs at the tap, so held flour,
	# baked and queued flour, and queued milling are
	# harvested wheat already spent, read off the
	# recipes; they stand, and the pantry stands at
	# what is left of the harvest. Flour, meals, and
	# queues stand at their own bounds above first,
	# so this reads healed milling, never named
	# milling; eaten bread only raises what was
	# milled, so an honest pantry stands untouched.
	var wheat_milled := int(inventory.get("flour", 0)) \
		+ flour_baked
	for waiting in homestead.stations.get(
			"mill", {}).get("queue", []):
		wheat_milled += int((Homestead.RECIPES.get(
			String(waiting), {}).get("inputs", {})
			as Dictionary).get("wheat", 0))
	var wheat_named := int(inventory.get("wheat", 0))
	var wheat_grow := float(Homestead.CROPS["wheat"]
		.get("grow_seconds", 0.0))
	if wheat_grow > 0.0:
		inventory["wheat"] = mini(
			int(inventory.get("wheat", 0)),
			maxi(int(720.0 / wheat_grow
				* float(Homestead.PLOT_COUNT * 2))
				* empire_day - wheat_milled, 0))
	# Pantry turnips stand at turnips cooked
	# together: pantry wheat stood at wheat milled
	# together, but turnips already cooked into
	# held stew and elixir and spent into the oven
	# queue drew the same harvest again, so a day 1
	# record naming thirty-two turnips beside eight
	# stew, four elixirs, and two stew queued
	# (mangled save) held fifty-six turnips sixteen
	# plots harvested at most thirty-two of.
	# Queueing spends its inputs at the tap, so
	# cooked and queued turnips are harvested
	# turnips already spent, read off the recipes;
	# they stand, and the pantry stands at what is
	# left of the harvest. Meals and queue stand at
	# their own bounds above first, so this reads
	# healed cooking, never named cooking; eaten
	# stew only raises what was cooked, so an
	# honest pantry stands untouched.
	var turnips_cooked := 0
	for recipe_id in Homestead.RECIPES:
		var turnip_cost := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("turnip", 0))
		if turnip_cost <= 0:
			continue
		turnips_cooked += turnip_cost * int(
			inventory.get(recipe_id, 0))
		var turnip_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				turnip_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				turnips_cooked += turnip_cost
	var turnip_named := int(inventory.get("turnip", 0))
	var turnip_grow := float(Homestead.CROPS["turnip"]
		.get("grow_seconds", 0.0))
	if turnip_grow > 0.0:
		inventory["turnip"] = mini(
			int(inventory.get("turnip", 0)),
			maxi(int(720.0 / turnip_grow
				* float(Homestead.PLOT_COUNT * 2))
				* empire_day - turnips_cooked, 0))
	# Pantry ember peppers stand at peppers cooked
	# together: pantry turnips stood at turnips
	# cooked together, but peppers already cooked
	# into held skewers and spent into the oven
	# queue drew the same harvest again, so a day 1
	# record naming sixteen peppers beside eight
	# skewers and two skewers queued (mangled save)
	# held twenty-six peppers sixteen plots
	# harvested at most sixteen of. Queueing spends
	# its inputs at the tap, so cooked and queued
	# peppers are harvested peppers already spent,
	# read off the recipes; they stand, and the
	# pantry stands at what is left of the harvest.
	# Meals and queue stand at their own bounds
	# above first, so this reads healed cooking,
	# never named cooking; eaten skewers only raise
	# what was cooked, so an honest pantry stands
	# untouched.
	var peppers_cooked := 0
	for recipe_id in Homestead.RECIPES:
		var pepper_cost := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("ember_pepper", 0))
		if pepper_cost <= 0:
			continue
		peppers_cooked += pepper_cost * int(
			inventory.get(recipe_id, 0))
		var pepper_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				pepper_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				peppers_cooked += pepper_cost
	var pepper_named := int(
		inventory.get("ember_pepper", 0))
	var pepper_grow := float(
		Homestead.CROPS["ember_pepper"]
			.get("grow_seconds", 0.0))
	if pepper_grow > 0.0:
		inventory["ember_pepper"] = mini(
			int(inventory.get("ember_pepper", 0)),
			maxi(int(720.0 / pepper_grow
				* float(Homestead.PLOT_COUNT * 2))
				* empire_day - peppers_cooked, 0))
	# Roster stands at nets paid: pantry nets stood at
	# timber paid, but the roster loaded as named, so a
	# day 1 record naming fifty creatures (mangled
	# save) fielded a workforce nobody netted. Every
	# capture spends a thrown net, nets are the starter
	# three plus one crafted per wood and fiber ever
	# paid, and fusion only shrinks the roster (two
	# parents retire, one child joins), so the roster
	# stands at most at the starter plus the nets ever
	# paid, first in roster order standing; an honest
	# roster stands untouched.
	var roster_paid := 1 + 3 + mini(
		int(timber_paid.get("wood", 0)),
		int(timber_paid.get("fiber", 0)))
	while expedition.roster.size() > roster_paid:
		expedition.roster.pop_back()
	# Codex stands at captures paid: roster stood at
	# nets paid, but the codex loaded as named, so a
	# day 4 record naming fifty retired parents
	# (mangled save) kept a lineage nobody fused.
	# Every fusion retires two parents and shrinks
	# the roster by one, captures are the only roster
	# source past the starter, and captures stand at
	# nets paid, so retired parents stand at most at
	# twice the roster the nets paid for less the
	# roster still standing, first pairs standing;
	# an honest lineage stands untouched.
	var codex_paid := 2 * maxi(
		roster_paid - expedition.roster.size(), 0)
	while codex.size() > codex_paid:
		codex.pop_back()
		codex.pop_back()
	# Gambit lines stand at lines earned: codex stood
	# at captures paid, but a roster record's program
	# loaded as named up to six lines, so a day 1
	# creature (mangled save) carried a full program
	# past its two earned lines, locked only until
	# bond and tier grew, then woke as lines nobody
	# wrote, the same wake the capture gate refuses.
	# The editor adds no line past the cap and the
	# cap only grows, so lines past the healed cap
	# were never written; first lines standing, an
	# honest program stands untouched.
	for creature in expedition.roster:
		var lines: Array = creature.get("gambits", [])
		var line_cap := Battle.gambit_line_cap(creature)
		while lines.size() > line_cap:
			lines.pop_back()
		creature["gambits"] = lines
	# Tier 1 stats stand at the species roll: gambit
	# lines stood at lines earned, but a tier 1
	# record's stats loaded as named up to four times
	# base, so a day 1 creature (mangled save) fought
	# at a fused elder's strength before a single
	# level. A tier 1 never fused: its stats are its
	# species base rolled at most a tenth over (the
	# capture band), grown three percent a level past
	# the first, speed never grown. Fused tiers keep
	# the wider cap their generations can honestly
	# reach; an honest tier 1 stands untouched.
	for creature in expedition.roster:
		if int(creature.get("tier", 1)) != 1:
			continue
		var stat_dominant := String(creature.get(
			"dominant", ""))
		var species_index := 0
		var species_list: Array = Creatures.SPECIES.get(
			stat_dominant, [])
		for i in range(species_list.size()):
			if String(species_list[i].get("name", "")) \
					== String(creature.get(
						"species", "")):
				species_index = i
		var species_stats := Creatures.species_base(
			stat_dominant, species_index)
		var held_stats: Dictionary = creature.get(
			"stats", {})
		for key in held_stats:
			if not species_stats.has(key):
				continue
			var stat_cap := maxi(1, int(roundf(
				float(species_stats[key]) * 1.10)))
			if key != "speed":
				for grown in range(
						int(creature.get(
							"level", 1)) - 1):
					stat_cap = maxi(1, int(roundf(
						float(stat_cap) * 1.03)))
			held_stats[key] = mini(
				int(held_stats[key]), stat_cap)
		creature["stats"] = held_stats
	# Fused stats stand at generations lived:
	# tier 1 stats stood at the species roll, but
	# a fused record's stats loaded as named up
	# to four times base, so a day 4 tier 2
	# (mangled save) fought at an elder's
	# strength one generation in. Every fusion
	# needs two full-bond parents and a child
	# starts bond at zero, so generations lived
	# are at most a third of the nights: each
	# generation compounds the best species roll
	# by nine levels a parent and a fifth a tier
	# up, grafts compounding levels alone, speed
	# never scaling past the fastest roll. The
	# cap reads the best species base per stat,
	# so a stat taken from the other parent
	# stands; an honest elder stands untouched.
	var generations_lived := (empire_day - 1) \
			/ Fusion.FULL_BOND
	var best_species := {}
	for bloodline in Creatures.SPECIES:
		for i in range(
				Creatures.SPECIES[bloodline].size()):
			var base_stats := Creatures.species_base(
				bloodline, i)
			for key in base_stats:
				best_species[key] = maxi(
					int(best_species.get(key, 0)),
					int(base_stats[key]))
	for creature in expedition.roster:
		var fused_tier := int(creature.get("tier", 1))
		if fused_tier < 2:
			continue
		var fused_stats: Dictionary = creature.get(
			"stats", {})
		var fused_level := int(creature.get(
			"level", 1))
		for key in fused_stats:
			if not best_species.has(key):
				continue
			var fused_cap := maxi(1, int(roundf(
				float(best_species[key]) * 1.10)))
			if key != "speed":
				fused_cap = int(ceilf(
					float(best_species[key]) * 1.10
					* pow(1.03, 9 * generations_lived)
					* pow(1.2, fused_tier - 1)
					* pow(1.03, fused_level - 1))) \
					+ generations_lived + fused_level
			fused_stats[key] = mini(
				int(fused_stats[key]), fused_cap)
		creature["stats"] = fused_stats
	# Pantry meat stands at meat cooked together:
	# pantry ember peppers stood at peppers cooked
	# together, but meat already cooked into held
	# roast and skewers and spent into the oven
	# queue drew the same kills and hunts again, so
	# a day 1 record naming eighty-six raw meat
	# beside six roast, four skewers, and two roast
	# queued (mangled save) held ninety-eight meat
	# kills and hunts paid at most eighty-six of.
	# Meat pays only from foes fielded, read off the
	# specs (warlord squads field three), and a
	# hunter's rank a day across the roster the nets
	# paid for, rank at most five. Queueing spends
	# its inputs at the tap, so cooked and queued
	# meat is killed and hunted meat already spent,
	# read off the recipes; it stands, and the
	# pantry stands at what is left. Meals and queue
	# stand at their own bounds above first, so this
	# reads healed cooking, never named cooking;
	# eaten roast only raises what was cooked, so an
	# honest pantry stands untouched.
	var meat_paid := 5 * roster_paid
	for spec in Expedition.NODE_SPECS:
		meat_paid += 3 if String(spec[1]) \
				in ["stronghold", "spire"] \
			else (spec[3] as Array).size()
	var meat_cooked := 0
	for recipe_id in Homestead.RECIPES:
		var meat_cost := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("raw_meat", 0))
		if meat_cost <= 0:
			continue
		meat_cooked += meat_cost * int(
			inventory.get(recipe_id, 0))
		var meat_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				meat_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				meat_cooked += meat_cost
	var meat_named := int(inventory.get("raw_meat", 0))
	inventory["raw_meat"] = mini(
		int(inventory.get("raw_meat", 0)),
		maxi(meat_paid * empire_day - meat_cooked, 0))
	# Pantry cores and catalysts stand at relics
	# spent together: pantry meat stood at meat
	# cooked together, but Heirloom Cores and
	# Pristine Catalysts stood at what was ever
	# paid in full, so a day 12 record naming three
	# Cores and two Catalysts beside three distinct
	# Forbidden signatures and a tier 4 (mangled
	# save) spent the same relics twice. First
	# obtain of each Forbidden signature costs a
	# Core and a carried signature waives the next,
	# so distinct signatures standing on the roster
	# or retired in the codex are Cores already
	# spent; the first tier 4 costs a Catalyst and
	# a tier 4 graft pays none, so any tier 4
	# standing is one Catalyst already spent. The
	# creatures stand, and the pantry stands at
	# what is left of what was paid. Roster and
	# codex stand at their own bounds above first,
	# so this reads healed creatures, never named
	# ones; an honest pantry stands untouched.
	var forbidden_worn := {}
	var catalyst_spent := 0
	for creature in expedition.roster + codex:
		var worn := Bloodlines.signature_for(
			String(creature.get("dominant", "")),
			String(creature.get("second", "")))
		if bool(worn.get("forbidden", false)):
			forbidden_worn[String(
				worn.get("name", ""))] = true
		if int(creature.get("tier", 1)) >= 4:
			catalyst_spent = 1
	inventory["heirloom_core"] = mini(
		int(inventory.get("heirloom_core", 0)),
		maxi(expedition.ascension_wins
			+ (1 if expedition._any_stronghold_claimed()
				else 0)
			- forbidden_worn.size(), 0))
	inventory["pristine_catalyst"] = mini(
		int(inventory.get("pristine_catalyst", 0)),
		maxi(expedition.ascension_wins
			- catalyst_spent, 0))
	# Pantry nets stand at nets thrown together:
	# pantry seeds stood at seeds sown together, but
	# pantry nets stood at timber paid in full beside
	# the roster, so a day 1 record naming seven nets
	# beside four creatures (mangled save) held the
	# thrown nets twice. Every capture past the
	# starter spends a thrown net and every fusion
	# shrinks the roster by one, so the roster past
	# the starter plus half the codex is nets already
	# thrown, read off healed creatures; failed
	# throws only raise what was thrown, so an honest
	# pantry stands untouched. The creatures stand,
	# and the pantry stands at what is left of what
	# was paid.
	var nets_thrown := maxi(
		expedition.roster.size() - 1, 0) \
		+ codex.size() / 2
	inventory["net"] = mini(
		int(inventory.get("net", 0)),
		maxi(3 + mini(
			int(timber_paid.get("wood", 0)),
			int(timber_paid.get("fiber", 0)))
			- nets_thrown, 0))
	# Pantry timber stands at timber thrown together:
	# pantry nets stood at nets thrown together, but
	# pantry timber stood at held nets only, so a
	# day 1 record naming six wood, four fiber, and
	# four nets beside four creatures (mangled save)
	# held the timber the thrown nets were crafted
	# from twice. Held plus thrown past the starter
	# three is nets crafted, a wood and a fiber
	# apiece, read off healed creatures; failed
	# throws only raise what was crafted, so an
	# honest pantry stands untouched. The creatures
	# and nets stand, and the pantry stands at what
	# is left of what was paid.
	var crafted_total := maxi(
		int(inventory.get("net", 0)) + nets_thrown - 3, 0)
	inventory["wood"] = mini(
		int(inventory.get("wood", 0)),
		maxi(int(timber_paid.get("wood", 0))
			- crafted_total
			- cleared_past_starter
				* Homestead.CLEAR_WOOD_COST, 0))
	inventory["fiber"] = mini(
		int(inventory.get("fiber", 0)),
		maxi(int(timber_paid.get("fiber", 0))
			- crafted_total, 0))
	# Pantry meals stand at meals eaten together
	# (2026-12-31 watchdog): pantry meals stood at
	# bakes lived in full, but a day 4 record naming
	# forty-eight bread beside a full-bond creature,
	# a retired pair, and two bread queued (mangled
	# save) held sixty bakes of the forty-eight the
	# one oven paid. Every bond point ate a favorite
	# meal, retired parents ate theirs before they
	# retired, every fusion ate its meal, and queued
	# meals are bakes already spent, so held meals
	# stand at what is left of the bakes the days
	# paid, first meals standing. Roster, codex, and
	# queue stand at their own bounds above first,
	# so this reads healed creatures and cooking,
	# never named ones; plain meals eaten only raise
	# what was baked, so an honest pantry stands.
	var meals_eaten := codex.size() / 2
	for creature in expedition.roster + codex:
		meals_eaten += int(creature.get("bond", 0))
	# Oven queue stands at meals eaten together
	# (2026-12-31 watchdog): pantry meals and every
	# ingredient stood at meals eaten together, but
	# the oven queue stood at bakes lived in full, so
	# a day 4 record naming forty-eight skewers
	# queued beside a full-bond Kiln and a retired
	# Briar and Shell pair (mangled save) claimed
	# fifty-eight bakes of the forty-eight the one
	# oven paid. The queue stands at what is left of
	# the bakes the days paid after the meals eaten,
	# head of the queue standing, and held meals
	# stand at what is left after the queue below;
	# an honest queue stands untouched.
	var oven_queue: Array = homestead.stations.get(
		"oven", {}).get("queue", [])
	var queue_left := maxi(
		int(720.0 / Homestead.BAKE_SECONDS)
			* empire_day - meals_eaten, 0)
	while oven_queue.size() > queue_left:
		oven_queue.pop_back()
	var meals_queued := 0
	for waiting in homestead.stations.get(
			"oven", {}).get("queue", []):
		if String(waiting) in Homestead.MEALS:
			meals_queued += 1
	var meals_left := maxi(
		int(720.0 / Homestead.BAKE_SECONDS)
			* empire_day - meals_eaten - meals_queued,
		0)
	for meal in Homestead.MEALS:
		var held_meal := mini(
			int(inventory.get(meal, 0)), meals_left)
		inventory[meal] = held_meal
		meals_left -= held_meal
	# Pantry flour stands at meals eaten together
	# (2026-12-31 watchdog): pantry wheat stood at
	# flour that stands, but pantry flour was cut
	# against bread named before this heal, so a
	# day 4 record naming fifty-five flour beside
	# forty-eight bread, a full-bond Kiln, a retired
	# Briar and Shell pair, and two bread queued
	# (mangled save) lost its flour to twelve bread
	# the heal itself removed. Baked flour stands
	# last, off the bread that stands: held and
	# queued bread is the flour already spent, read
	# off the recipes, and the flour heals below
	# read the flour named before the baked cut;
	# an honest pantry stands untouched.
	flour_baked = 0
	for recipe_id in Homestead.RECIPES:
		var standing_flour := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("flour", 0))
		if standing_flour <= 0:
			continue
		flour_baked += standing_flour * int(
			inventory.get(recipe_id, 0))
		var standing_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				standing_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				flour_baked += standing_flour
	# Pantry eggs stand at meals eaten together
	# (2026-12-31 watchdog): pantry flour stood at
	# meals eaten together, but pantry eggs were cut
	# against elixirs named before this heal, so a
	# day 4 record naming ten eggs beside forty-eight
	# elixirs, a full-bond Kiln, a retired Briar and
	# Shell pair, and two elixirs queued (mangled
	# save) lost its eggs to twelve elixirs the heal
	# itself removed. Cooked eggs stand last, off the
	# meals that stand: held and queued meals is the
	# eggs already spent, read off the recipes, and
	# the egg heal below reads the eggs named before
	# the cooked cut; an honest pantry stands.
	eggs_cooked = 0
	for recipe_id in Homestead.RECIPES:
		var standing_eggs := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("egg", 0))
		if standing_eggs <= 0:
			continue
		eggs_cooked += standing_eggs * int(
			inventory.get(recipe_id, 0))
		var egg_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				egg_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				eggs_cooked += standing_eggs
	# Pantry turnips stand at meals eaten together
	# (2026-12-31 watchdog): pantry eggs stood at
	# meals eaten together, but pantry turnips were
	# cut against elixirs named before this heal, so
	# a day 4 record naming eighty-four turnips
	# beside forty-eight elixirs, a full-bond Kiln,
	# a retired Briar and Shell pair, and two
	# elixirs queued (mangled save) lost its turnips
	# to twelve elixirs the heal itself removed.
	# Cooked turnips stand last, off the meals that
	# stand: held and queued meals is the turnips
	# already spent, read off the recipes, and the
	# turnip heal below reads the turnips named
	# before the cooked cut; an honest pantry stands.
	turnips_cooked = 0
	for recipe_id in Homestead.RECIPES:
		var standing_turnips := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("turnip", 0))
		if standing_turnips <= 0:
			continue
		turnips_cooked += standing_turnips * int(
			inventory.get(recipe_id, 0))
		var turnip_meal_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				turnip_meal_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				turnips_cooked += standing_turnips
	# Pantry ember peppers stand at meals eaten
	# together (2026-12-31 watchdog): pantry turnips
	# stood at meals eaten together, but pantry
	# peppers were cut against skewers named before
	# this heal, so a day 4 record naming
	# twenty-three peppers beside forty-eight
	# skewers, a full-bond Kiln, a retired Briar and
	# Shell pair, and two skewers queued (mangled
	# save) lost its peppers to twelve skewers the
	# heal itself removed. Cooked peppers stand
	# last, off the meals that stand: held and
	# queued meals is the peppers already spent,
	# read off the recipes, and the pepper heal
	# below reads the peppers named before the
	# cooked cut; an honest pantry stands.
	peppers_cooked = 0
	for recipe_id in Homestead.RECIPES:
		var standing_peppers := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("ember_pepper", 0))
		if standing_peppers <= 0:
			continue
		peppers_cooked += standing_peppers * int(
			inventory.get(recipe_id, 0))
		var pepper_meal_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				pepper_meal_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				peppers_cooked += standing_peppers
	# Pantry raw meat stands at meals eaten together
	# (2026-12-31 watchdog): pantry peppers stood at
	# meals eaten together, but pantry meat was cut
	# against skewers named before this heal, so a
	# day 4 record naming 543 raw meat beside
	# forty-eight skewers, a full-bond Kiln, a retired
	# Briar and Shell pair, and two skewers queued
	# (mangled save) lost its meat to twelve skewers
	# the heal itself removed. Cooked meat stands
	# last, off the meals that stand: held and queued
	# meals is the meat already spent, read off the
	# recipes, and the meat heal below reads the meat
	# named before the cooked cut; an honest pantry
	# stands untouched.
	meat_cooked = 0
	for recipe_id in Homestead.RECIPES:
		var standing_meat := int(
			(Homestead.RECIPES[recipe_id]
				.get("inputs", {}) as Dictionary)
				.get("raw_meat", 0))
		if standing_meat <= 0:
			continue
		meat_cooked += standing_meat * int(
			inventory.get(recipe_id, 0))
		var meat_meal_station := String(
			Homestead.RECIPES[recipe_id]
				.get("station", ""))
		for waiting in homestead.stations.get(
				meat_meal_station, {}).get("queue", []):
			if String(waiting) == recipe_id:
				meat_cooked += standing_meat
	# Pantry stands at fusion meal eaten together
	# (2026-12-31 watchdog): pantry ingredients stood
	# at bond meals eaten together, but every fusion
	# also ate a parent's favorite meal, so a day 4
	# record naming forty-eight eggs beside a
	# full-bond Gale and a retired Gale pair (mangled
	# save) held the omelet eggs twice. Same tier, the
	# meal was either parent's favorite, so each
	# ingredient stands at the least either could
	# have eaten; a graft ate the higher tier
	# parent's favorite exactly. Codex pairs stand at
	# their own bounds above first, so this reads
	# healed parents, never named ones; an honest
	# pantry already paid the meal and stands.
	var fusion_eaten := {}
	var pair_index := 0
	while pair_index + 1 < codex.size():
		var parent_a: Dictionary = codex[pair_index]
		var parent_b: Dictionary = codex[pair_index + 1]
		pair_index += 2
		var tier_a := int(parent_a.get("tier", 1))
		var tier_b := int(parent_b.get("tier", 1))
		var meal_parents := [parent_a, parent_b]
		if tier_a != tier_b:
			meal_parents = [parent_a if tier_a > tier_b \
				else parent_b]
		var meal_inputs: Array = []
		for parent in meal_parents:
			var meal_favorite := String(
				Bloodlines.FAVORITE_MEAL.get(
					String(parent.get("dominant", "")), ""))
			meal_inputs.append(
				(Homestead.RECIPES.get(meal_favorite, {})
					.get("inputs", {}) as Dictionary))
		var meal_items := {}
		for inputs in meal_inputs:
			for item in inputs:
				meal_items[item] = true
		for item in meal_items:
			var least := -1
			for inputs in meal_inputs:
				var amount := int(inputs.get(item, 0))
				least = amount if least < 0 \
					else mini(least, amount)
			fusion_eaten[item] = int(
				fusion_eaten.get(item, 0)) + least
	# Pantry eggs stand at eggs eaten together
	# (2026-12-31 watchdog): pantry meals stood at
	# meals eaten together, but pantry eggs stood
	# at eggs cooked into held and queued meals
	# only, so a day 4 record naming forty-eight
	# eggs beside a full-bond Gale, a retired Gale,
	# and a retired Mire (mangled save) held the
	# eggs their bond meals ate twice. Every bond
	# point ate the bloodline's favorite and only
	# a favorite builds bond, so Gale bond ate
	# omelets and Mire bond ate elixirs, read off
	# the recipes; the creatures stand and the
	# pantry stands at what is left of what the
	# hens laid. Roster and codex stand at their
	# own bounds above first, so this reads healed
	# creatures, never named ones; plain meals
	# eaten only raise what was cooked, so an
	# honest pantry stands untouched.
	var eggs_eaten := int(fusion_eaten.get("egg", 0))
	for creature in expedition.roster + codex:
		var favorite := String(
			Bloodlines.FAVORITE_MEAL.get(
				String(creature.get("dominant", "")), ""))
		var favorite_eggs := int(
			(Homestead.RECIPES.get(favorite, {})
				.get("inputs", {}) as Dictionary)
				.get("egg", 0))
		eggs_eaten += favorite_eggs \
			* int(creature.get("bond", 0))
	inventory["egg"] = mini(egg_named,
		maxi(Homestead.HEN_COUNT * 3 * empire_day
			- eggs_waiting - eggs_cooked - eggs_eaten, 0))
	# Pantry turnips stand at turnips eaten together
	# (2026-12-31 watchdog): pantry eggs stood at
	# eggs eaten together, but pantry turnips stood
	# at turnips cooked into held and queued meals
	# only, so a day 4 record naming 128 turnips
	# beside a full-bond Briar, a retired Briar, and
	# a retired Mire (mangled save) held the turnips
	# their bond meals ate twice. Every bond point
	# ate the bloodline's favorite and only a
	# favorite builds bond, so Briar bond ate stews
	# and Mire bond ate elixirs, read off the
	# recipes; the creatures stand and the pantry
	# stands at what is left of the harvest. Roster
	# and codex stand at their own bounds above
	# first, so this reads healed creatures, never
	# named ones; plain meals eaten only raise what
	# was cooked, so an honest pantry stands.
	var turnips_eaten := int(fusion_eaten.get("turnip", 0))
	for creature in expedition.roster + codex:
		var turnip_favorite := String(
			Bloodlines.FAVORITE_MEAL.get(
				String(creature.get("dominant", "")), ""))
		var favorite_turnips := int(
			(Homestead.RECIPES.get(turnip_favorite, {})
				.get("inputs", {}) as Dictionary)
				.get("turnip", 0))
		turnips_eaten += favorite_turnips \
			* int(creature.get("bond", 0))
	if turnip_grow > 0.0:
		inventory["turnip"] = mini(
			turnip_named,
			maxi(int(720.0 / turnip_grow
				* float(Homestead.PLOT_COUNT * 2))
				* empire_day - turnips_cooked
				- turnips_eaten, 0))
	# Pantry flour stands at flour eaten together
	# (2026-12-31 watchdog): pantry turnips stood at
	# turnips eaten together, but pantry flour stood
	# at flour baked into held and queued bread only,
	# so a day 4 record naming 96 flour beside a
	# full-bond Shell, a retired Shell, and a retired
	# Shell (mangled save) held the flour their bond
	# bread ate twice. Every bond point ate the
	# bloodline's favorite and only a favorite builds
	# bond, so Shell bond ate bread, read off the
	# recipes; the creatures stand and the pantry
	# stands at what is left of what the mill ground.
	# Roster and codex stand at their own bounds
	# above first, so this reads healed creatures,
	# never named ones; plain meals eaten only raise
	# what was baked, so an honest pantry stands.
	var flour_eaten := int(fusion_eaten.get("flour", 0))
	for creature in expedition.roster + codex:
		var flour_favorite := String(
			Bloodlines.FAVORITE_MEAL.get(
				String(creature.get("dominant", "")), ""))
		var favorite_flour := int(
			(Homestead.RECIPES.get(flour_favorite, {})
				.get("inputs", {}) as Dictionary)
				.get("flour", 0))
		flour_eaten += favorite_flour \
			* int(creature.get("bond", 0))
	inventory["flour"] = mini(flour_named,
		maxi(int(720.0 / Homestead.MILL_SECONDS)
			* empire_day - flour_baked
			- flour_eaten, 0))
	# Pantry ember peppers stand at peppers eaten
	# together (2026-12-31 watchdog): pantry flour
	# stood at flour eaten together, but pantry
	# peppers stood at peppers cooked into held and
	# queued skewers only, so a day 4 record naming
	# 64 peppers beside a full-bond Kiln, a retired
	# Kiln, and a retired Kiln (mangled save) held
	# the peppers their bond skewers ate twice.
	# Every bond point ate the bloodline's favorite
	# and only a favorite builds bond, so Kiln bond
	# ate skewers, read off the recipes; the
	# creatures stand and the pantry stands at what
	# is left of the harvest. Roster and codex stand
	# at their own bounds above first, so this reads
	# healed creatures, never named ones; plain
	# meals eaten only raise what was cooked, so an
	# honest pantry stands untouched.
	var peppers_eaten := int(fusion_eaten.get("ember_pepper", 0))
	for creature in expedition.roster + codex:
		var pepper_favorite := String(
			Bloodlines.FAVORITE_MEAL.get(
				String(creature.get("dominant", "")), ""))
		var favorite_peppers := int(
			(Homestead.RECIPES.get(pepper_favorite, {})
				.get("inputs", {}) as Dictionary)
				.get("ember_pepper", 0))
		peppers_eaten += favorite_peppers \
			* int(creature.get("bond", 0))
	if pepper_grow > 0.0:
		inventory["ember_pepper"] = mini(
			pepper_named,
			maxi(int(720.0 / pepper_grow
					* float(Homestead.PLOT_COUNT * 2))
				* empire_day - peppers_cooked
				- peppers_eaten, 0))
	# Pantry raw meat stands at meat eaten together
	# (2026-12-31 watchdog): pantry peppers stood at
	# peppers eaten together, but pantry meat stood
	# at meat cooked into held and queued meals only,
	# so a day 4 record naming 584 raw meat beside a
	# full-bond Fang, a retired Fang, and a retired
	# Kiln (mangled save) held the meat their bond
	# meals ate twice. Every bond point ate the
	# bloodline's favorite and only a favorite builds
	# bond, so Fang bond ate roast meat and Kiln bond
	# ate skewers, read off the recipes; the
	# creatures stand and the pantry stands at what
	# is left of what kills and hunts paid. Roster
	# and codex stand at their own bounds above
	# first, so this reads healed creatures, never
	# named ones; plain meals eaten only raise what
	# was cooked, so an honest pantry stands.
	var meat_eaten := int(fusion_eaten.get("raw_meat", 0))
	for creature in expedition.roster + codex:
		var meat_favorite := String(
			Bloodlines.FAVORITE_MEAL.get(
				String(creature.get("dominant", "")), ""))
		var favorite_meat := int(
			(Homestead.RECIPES.get(meat_favorite, {})
				.get("inputs", {}) as Dictionary)
				.get("raw_meat", 0))
		meat_eaten += favorite_meat \
			* int(creature.get("bond", 0))
	inventory["raw_meat"] = mini(meat_named,
		maxi(meat_paid * empire_day - meat_cooked
			- meat_eaten, 0))
	# Pantry wheat stands at wheat eaten together
	# (2026-12-31 watchdog): pantry meat stood at
	# meat eaten together, and pantry flour at flour
	# eaten together, but pantry wheat stood at wheat
	# milled into held flour, held and queued bread,
	# and queued milling only, so a day 4 record
	# naming 128 wheat beside a full-bond Shell, a
	# retired Shell, and a retired Shell (mangled
	# save) held the wheat their bond bread ate
	# twice. Every bond point ate the bloodline's
	# favorite and only a favorite builds bond, so
	# Shell bond ate bread, its flour milled from
	# wheat, read off the recipes; the creatures
	# stand and the pantry stands at what is left of
	# the harvest. Roster and codex stand at their
	# own bounds above first, so this reads healed
	# creatures, never named ones; plain meals eaten
	# only raise what was milled, so an honest pantry
	# stands untouched.
	var wheat_eaten := flour_eaten * int(
		(Homestead.RECIPES.get("flour", {})
			.get("inputs", {}) as Dictionary)
			.get("wheat", 0))
	if wheat_grow > 0.0:
		inventory["wheat"] = mini(
			int(inventory.get("wheat", 0)),
			maxi(int(720.0 / wheat_grow
				* float(Homestead.PLOT_COUNT * 2))
				* empire_day - wheat_milled
				- wheat_eaten, 0))
	# Mill queue stands at flour eaten together
	# (2026-12-31 watchdog): the oven queue stood at
	# meals eaten together, but the mill queue stood
	# at grinds lived in full, so a day 4 record
	# naming ninety-six flour queued beside a
	# full-bond Shell and a retired Shell pair
	# (mangled save) claimed a hundred and six
	# grinds of the ninety-six the one mill paid.
	# Baked and eaten flour is grinds already spent,
	# read off the recipes and the healed creatures
	# above, so the queue stands at what is left of
	# the grinds the days paid, head of the queue
	# standing, and held flour stands at what is
	# left after it below; an honest queue stands
	# untouched.
	var mill_queue: Array = homestead.stations.get(
		"mill", {}).get("queue", [])
	var mill_left := maxi(
		int(720.0 / Homestead.MILL_SECONDS)
			* empire_day - flour_baked - flour_eaten, 0)
	while mill_queue.size() > mill_left:
		mill_queue.pop_back()
	# Pantry flour stands at flour queued together
	# (2026-12-31 watchdog): pantry meals stood at
	# meals eaten together with the oven queue
	# counted, but pantry flour stood at flour baked
	# and eaten only, so a day 2 record naming
	# forty-eight flour beside twenty-four flour
	# queued at the mill (mangled save) held
	# seventy-two flour the one mill ground at most
	# forty-eight of. The queue stands at its own
	# bound above first, and the pantry stands at
	# what is left of what the mill ground; an
	# honest pantry stands untouched.
	var flour_queued := 0
	for waiting in homestead.stations.get(
			"mill", {}).get("queue", []):
		if String(waiting) == "flour":
			flour_queued += 1
	inventory["flour"] = mini(
		int(inventory.get("flour", 0)),
		maxi(int(720.0 / Homestead.MILL_SECONDS)
			* empire_day - flour_baked
			- flour_eaten - flour_queued, 0))
	# Pantry wheat stands at flour queued together
	# (2026-12-31 watchdog): pantry flour stood at
	# flour queued together, but pantry wheat was
	# cut against the flour named before the eaten
	# and queued heals, so a day 2 record naming
	# sixteen wheat beside forty-eight flour and
	# twenty-four flour queued (mangled save) lost
	# its wheat to flour the heal itself removed.
	# Wheat stands last, off the flour that stands:
	# held, baked, and queued flour plus eaten
	# flour is the wheat already spent, read off
	# the recipes; an honest pantry stands.
	if wheat_grow > 0.0:
		var wheat_spent := (int(inventory.get(
				"flour", 0)) + flour_baked
			+ flour_queued) * int(
			(Homestead.RECIPES.get("flour", {})
				.get("inputs", {}) as Dictionary)
				.get("wheat", 0))
		inventory["wheat"] = mini(wheat_named,
			maxi(int(720.0 / wheat_grow
					* float(Homestead.PLOT_COUNT * 2))
				* empire_day - wheat_spent
				- wheat_eaten, 0))
	# Workers rejoin their posts from roster assignments.
	# Workers are earned at load too: assign_to_work
	# refuses before first capture (FB-21), but this
	# rejoin read the record straight, so a lone starter
	# saved as working (mangled save) posted itself
	# with no capture ever earned. Locked lands in the
	# squad; an earned roster rejoins as before.
	homestead.workers = []
	for creature in roster():
		if String(creature.get("assignment", "")) == "working":
			if workers_unlocked():
				homestead.assign_worker(creature, String(creature.get("assigned_job", "")))
			else:
				creature["assignment"] = "squad"
	# Guarded is derived from posts, never trusted from disk:
	# a stale save cannot claim a watch nobody is standing.
	refresh_guards()
	empire_live = true
	return true
