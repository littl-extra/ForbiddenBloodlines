extends RefCounted
## Homestead slice: wheat, hens, mill and oven by hand, on the
## 720-second day clock. Seasons off for v1 (docs/DECISIONS.md),
## so no crop dies to a calendar while the food math proves out.
## Jobs for workers are the next slice; every chore here is a hand
## action, exactly as the design doc's build order says.
##
## Starter math as shipped: four unlocked plots and 4 hens, one
## mill and one oven. Wheat yields 1 to 2 grain (average 1.25)
## plus its seed back, so bread alone lands 4 to 8 a cycle (5
## average); bread plus omelets through the one oven lands 10
## to 12 meals. The doc's 8-plot, 10-bread stage is earned by
## clearing four more plots (8 wood), not day one. One oven
## tops out at 12 bakes a day: a bake takes 60 game seconds
## and a day holds twelve of them.

const Clock = preload("res://src/clock.gd")
const Bloodlines = preload("res://src/bloodlines.gd")

const PLOT_COUNT := 16
const CLEAR_WOOD_COST := 2
const HEN_COUNT := 4
const BAKE_SECONDS := 60.0
const MILL_SECONDS := 30.0
const EGG_SECONDS := 240.0 # a grown hen lays three eggs a day

const CROPS := {
	"wheat": {"grow_seconds": 720.0, "seed": "wheat_seed"},
	"turnip": {"grow_seconds": 720.0, "seed": "turnip_seed"},
	"ember_pepper": {"grow_seconds": 1440.0, "seed": "ember_pepper_seed"},
}

# Station recipes. Cooked meat is a station recipe here, not an
# instant hand craft, so a Kiln can cook it when jobs land (the
# design doc's data fix). Turnips return seed on harvest, so an
# automated turnip field cannot stall (the doc's other fix).
const RECIPES := {
	"flour": {"station": "mill", "inputs": {"wheat": 1}, "seconds": MILL_SECONDS},
	"bread": {"station": "oven", "inputs": {"flour": 1}, "seconds": BAKE_SECONDS},
	"omelet": {"station": "oven", "inputs": {"egg": 2}, "seconds": BAKE_SECONDS},
	"roast_meat": {"station": "oven", "inputs": {"raw_meat": 1}, "seconds": BAKE_SECONDS},
	"turnip_stew": {"station": "oven", "inputs": {"turnip": 2}, "seconds": BAKE_SECONDS},
	"ember_pepper_skewer": {"station": "oven", "inputs": {"ember_pepper": 1, "raw_meat": 1}, "seconds": BAKE_SECONDS},
	"elixir": {"station": "oven", "inputs": {"turnip": 1, "egg": 1}, "seconds": BAKE_SECONDS},
}

var clock = Clock.new()
var inventory: Dictionary = {}
var plots: Array = [] # {state, crop, growth, watered}
var hens: Array = [] # {egg_timer, eggs_waiting}
var stations: Dictionary = {
	"mill": {"queue": [], "progress": 0.0},
	"oven": {"queue": [], "progress": 0.0},
}
var log_lines: Array = []
var workers: Array = [] # creature dictionaries, assignment "working"
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 20261224) -> void:
	_rng.seed = seed_value
	inventory = {
		"wheat_seed": 8, "turnip_seed": 4, "ember_pepper_seed": 2,
		"wheat": 0, "flour": 0, "bread": 0, "egg": 0,
		"turnip": 0, "ember_pepper": 0, "raw_meat": 0,
		"omelet": 0, "roast_meat": 0, "turnip_stew": 0,
		"ember_pepper_skewer": 0, "elixir": 0,
	}
	for i in range(PLOT_COUNT):
		plots.append({"state": "bare", "crop": "", "growth": 0.0, "watered": false, "unlocked": i < 4})
	for i in range(HEN_COUNT):
		hens.append({"egg_timer": 0.0, "eggs_waiting": 0})


func count(item: String) -> int:
	return int(inventory.get(item, 0))


func _add(item: String, amount: int) -> void:
	inventory[item] = count(item) + amount


func _log(text: String) -> void:
	log_lines.append(text)


# --- plots, by hand ------------------------------------------------

func _plot_unlocked(index: int) -> bool:
	# Starter ground is yours from Minute 1 and clearing
	# only ever unlocks, so the first four never lock,
	# whatever a record names.
	return index < 4 \
		or bool(plots[index].get("unlocked", false))


## Locked land clears in core, not on the screen: 2 wood
## from the shared pantry, once, locked plots only. The
## farm screen names the price from CLEAR_WOOD_COST and
## pays through here, so no caller clears free or twice.
func clear_plot(index: int) -> bool:
	if index < 0 or index >= plots.size() or _plot_unlocked(index):
		return false
	if count("wood") < CLEAR_WOOD_COST:
		return false
	_add("wood", -CLEAR_WOOD_COST)
	plots[index]["unlocked"] = true
	plots[index]["state"] = "bare"
	plots[index]["crop"] = ""
	_log("Cleared plot %d." % (index + 1))
	return true


func till(index: int) -> bool:
	if index < 0 or index >= plots.size() or plots[index]["state"] != "bare" \
			or not _plot_unlocked(index):
		return false
	plots[index]["state"] = "tilled"
	return true


func sow(index: int, crop: String) -> bool:
	if index < 0 or index >= plots.size() or plots[index]["state"] != "tilled" \
			or not _plot_unlocked(index):
		return false
	if not CROPS.has(crop):
		return false
	var seed_item := String(CROPS[crop]["seed"])
	if count(seed_item) <= 0:
		return false
	_add(seed_item, -1)
	plots[index]["state"] = "growing"
	plots[index]["crop"] = crop
	plots[index]["growth"] = 0.0
	plots[index]["watered"] = false
	return true


func water(index: int) -> bool:
	if index < 0 or index >= plots.size() or plots[index]["state"] != "growing" \
			or not _plot_unlocked(index):
		return false
	plots[index]["watered"] = true
	return true


## One tap does the next chore on a plot: till, sow wheat, water,
## harvest. The homestead screen drives chores through this.
func tend(index: int, crop: String = "wheat") -> String:
	if index < 0 or index >= plots.size():
		return ""
	match String(plots[index]["state"]):
		"bare":
			return "tilled" if till(index) else ""
		"tilled":
			return "sown" if sow(index, crop) else ""
		"growing":
			if not bool(plots[index]["watered"]):
				return "watered" if water(index) else ""
			return ""
		"ready":
			return "harvested" if harvest(index) else ""
	return ""


func harvest(index: int) -> bool:
	if index < 0 or index >= plots.size() or plots[index]["state"] != "ready" \
			or not _plot_unlocked(index):
		return false
	var crop := String(plots[index]["crop"])
	match crop:
		"wheat":
			_add("wheat", 2 if _rng.randf() < 0.25 else 1)
			_add("wheat_seed", 1)
		"turnip":
			_add("turnip", 2)
			_add("turnip_seed", 1) # seed drop: the field sustains itself
		"ember_pepper":
			_add("ember_pepper", 2)
			_add("ember_pepper_seed", 1)
	# The plot remembers its crop: seed choice is the
	# player's, and a Briar worker resows that choice so a
	# turnip or pepper field keeps cycling while the
	# player campaigns. Bare/tilled crop reads as history,
	# never as a growing plant.
	plots[index] = {"state": "bare", "crop": crop, "growth": 0.0, "watered": false, "unlocked": true}
	_log("Harvested %s." % crop)
	return true


## Plots are the sixteen named plots, nothing else: a
## mangled record with an invented growing crop, a
## locked plot mid-harvest, junk growth, or the wrong
## count (mangled save) crashed the plot step on
## CROPS[crop] or farmed ground never cleared. The
## heal keeps honest state, crop, and growth in range;
## a locked plot stands bare, as uncleared ground
## does, and missing plots stand fresh.
func heal_plots() -> void:
	var healed: Array = []
	for i in range(PLOT_COUNT):
		var fresh := {"state": "bare", "crop": "",
			"growth": 0.0, "watered": false,
			"unlocked": i < 4}
		var raw: Variant = plots[i] if i < plots.size() else {}
		if not raw is Dictionary:
			healed.append(fresh)
			continue
		var unlocked: Variant = raw.get("unlocked", i < 4)
		# Starter plots never lock: the first four stand
		# open from Minute 1, so a record naming them
		# locked heals open instead of charging wood for
		# ground already yours. Cleared land past them
		# stands as named.
		fresh["unlocked"] = i < 4 \
			or (unlocked is bool and bool(unlocked))
		if not fresh["unlocked"]:
			healed.append(fresh)
			continue
		var crop: Variant = raw.get("crop", "")
		fresh["crop"] = crop if crop is String \
			and CROPS.has(crop) else ""
		var state: Variant = raw.get("state", "bare")
		if state in ["tilled", "growing", "ready"] \
				and (state == "tilled" or fresh["crop"] != ""):
			fresh["state"] = state
		var growth: Variant = raw.get("growth", 0.0)
		if fresh["state"] == "growing" \
				and typeof(growth) in [TYPE_INT, TYPE_FLOAT] \
				and is_finite(float(growth)):
			fresh["growth"] = clampf(float(growth), 0.0,
				float(CROPS[fresh["crop"]]["grow_seconds"]))
		elif fresh["state"] == "ready":
			fresh["growth"] = float(
				CROPS[fresh["crop"]]["grow_seconds"])
		var watered: Variant = raw.get("watered", false)
		fresh["watered"] = watered if watered is bool else false
		healed.append(fresh)
	plots = healed


# --- stations ------------------------------------------------------

## Stations are the named mill and oven, nothing else: a
## mangled record naming an invented station, junk or the
## other station's work in a queue, or progress past the
## recipe (mangled save) crashed the kitchen rows and the
## station step, or baked for free. The heal keeps each
## named station's own recipes in order; progress stands
## only inside the head recipe's time, where honest work
## leaves it. A missing station stands fresh and empty.
func heal_stations() -> void:
	var healed := {}
	for station_id in ["mill", "oven"]:
		var queue: Array = []
		var progress := 0.0
		var raw: Variant = stations.get(station_id, {})
		if raw is Dictionary:
			var raw_queue: Variant = raw.get("queue", [])
			if raw_queue is Array:
				for waiting in raw_queue:
					if waiting is String \
							and RECIPES.has(waiting) \
							and String(RECIPES[waiting][
								"station"]) == station_id:
						queue.append(waiting)
			var raw_progress: Variant = raw.get("progress", 0.0)
			if typeof(raw_progress) in [TYPE_INT, TYPE_FLOAT] \
					and is_finite(float(raw_progress)):
				progress = float(raw_progress)
		if queue.is_empty():
			progress = 0.0
		else:
			var seconds := float(RECIPES[queue[0]]["seconds"])
			if progress < 0.0 or progress >= seconds:
				progress = 0.0
		healed[station_id] = {"queue": queue,
			"progress": progress}
	stations = healed


## What a recipe costs, in words: "2 Turnip", "Ember Pepper + Raw Meat".
## The farm buttons print this so cost is read before the tap.
func recipe_cost_line(recipe_id: String) -> String:
	if not RECIPES.has(recipe_id):
		return ""
	var parts: Array = []
	for item in RECIPES[recipe_id]["inputs"]:
		var amount := int(RECIPES[recipe_id]["inputs"][item])
		var name := Bloodlines.display_name(item)
		parts.append(name if amount == 1 else "%d %s" % [amount, name])
	return " + ".join(parts)


## True only when the pantry can pay right now. Buttons disable on
## this; queue_recipe checks the same rule before spending.
func can_queue_recipe(recipe_id: String) -> bool:
	if not RECIPES.has(recipe_id):
		return false
	for item in RECIPES[recipe_id]["inputs"]:
		if count(item) < int(RECIPES[recipe_id]["inputs"][item]):
			return false
	return true


func queue_recipe(recipe_id: String) -> bool:
	if not can_queue_recipe(recipe_id):
		return false
	heal_stations()
	var recipe: Dictionary = RECIPES[recipe_id]
	for item in recipe["inputs"]:
		_add(item, -int(recipe["inputs"][item]))
	stations[recipe["station"]]["queue"].append(recipe_id)
	return true


func station_queue(station: String) -> int:
	heal_stations()
	return stations.get(station, {}).get("queue", []).size()


## Kitchen rows for the recipe panel, in chain order: flour
## first because bread needs it, then every meal. One builder
## owns the words so the panel cannot lie: have-counts read the
## pantry, can_craft is the same gate queue_recipe spends on,
## and the description names whose favorite a meal is (a
## favorite builds bond at night) or says plainly that flour
## is not a meal. Queued work is named in the output line.
func recipe_rows() -> Array:
	heal_stations()
	var rows: Array = []
	for recipe_id in RECIPES:
		var recipe: Dictionary = RECIPES[recipe_id]
		var inputs: Array = []
		for item in recipe["inputs"]:
			inputs.append({
				"label": Bloodlines.display_name(item),
				"have": count(item),
				"need": int(recipe["inputs"][item]),
			})
		var description := ""
		if recipe_id == "flour":
			description = "Not a meal. Bake flour into bread."
		else:
			for bloodline in Bloodlines.FAVORITE_MEAL:
				if Bloodlines.FAVORITE_MEAL[bloodline] == recipe_id:
					description = "%s favorite. A favorite meal builds bond at night." % Bloodlines.display_name(bloodline)
		var output := "1 %s, have %d" % [
			Bloodlines.display_name(recipe_id), count(recipe_id)]
		var queued := 0
		for waiting in stations[recipe["station"]]["queue"]:
			if waiting == recipe_id:
				queued += 1
		if queued > 0:
			output += ", %d queued" % queued
		rows.append({
			"id": recipe_id,
			"title": Bloodlines.display_name(recipe_id),
			"description": description,
			"inputs": inputs,
			"output_label": output,
			"station": "Mill" if recipe["station"] == "mill" else "Oven",
			"time": float(recipe["seconds"]),
			"can_craft": can_queue_recipe(recipe_id),
		})
	return rows


# --- hens ----------------------------------------------------------

## Hens are the four named hens, nothing else: a
## mangled record with a timer past laying, missing
## keys, junk or negative eggs, or a fifth hen
## (mangled save) laid hundreds of free eggs in one
## step, crashed collect on the missing key, or
## subtracted from the pantry. The heal keeps honest
## timers inside one laying cycle; a missing hen
## stands fresh, a fifth hen does not stand. Eggs
## waiting are earned too: a hen lays three a day,
## so waiting stands at most at three a day for
## every day lived, never a pantry nobody laid. A
## hen honestly holding weeks uncollected stands.
func heal_hens() -> void:
	var healed: Array = []
	for i in range(HEN_COUNT):
		var fresh := {"egg_timer": 0.0, "eggs_waiting": 0}
		var raw: Variant = hens[i] if i < hens.size() else {}
		if raw is Dictionary:
			var timer: Variant = raw.get("egg_timer", 0.0)
			if typeof(timer) in [TYPE_INT, TYPE_FLOAT] \
					and is_finite(float(timer)) \
					and float(timer) >= 0.0 \
					and float(timer) < EGG_SECONDS:
				fresh["egg_timer"] = float(timer)
			var eggs: Variant = raw.get("eggs_waiting", 0)
			if typeof(eggs) in [TYPE_INT, TYPE_FLOAT] \
					and is_finite(float(eggs)):
				fresh["eggs_waiting"] = clampi(
					int(eggs), 0,
					3 * maxi(clock.day, 1))
		healed.append(fresh)
	hens = healed


func collect_eggs() -> int:
	heal_hens()
	var total := 0
	for hen in hens:
		total += int(hen["eggs_waiting"])
		hen["eggs_waiting"] = 0
	_add("egg", total)
	if total > 0:
		_log("Collected %d eggs." % total)
	return total


# --- time ----------------------------------------------------------

## Advance the homestead. Steps of 30 game seconds, matching the
## clock's skipped-day rule: one big jump is a single batch,
## because nobody replants or empties the stations mid-jump.
## Unwatered crops grow at half rate. Returns days crossed.
## Wait an hour (30 game seconds) without crossing
## dawn alone: the farm day and the map day are one
## day, and Sleep owns the night (nodes pay, dens
## refill, everyone eats). At dusk the wait settles
## at evening and returns false, so the page can say
## so instead of running a day nobody ate through.
func wait_hour() -> bool:
	var left: float = Clock.DAY_SECONDS \
		- clock.seconds_into_day
	if left > Clock.STEP_SECONDS:
		advance(Clock.STEP_SECONDS)
		return true
	advance(maxf(0.0, left - 1.0))
	return false


func advance(seconds: float) -> int:
	if not is_finite(seconds) or seconds <= 0.0:
		return 0
	heal_stations()
	heal_plots()
	heal_hens()
	var crossed := 0
	var left := seconds
	while left > 0.0:
		var step: float = minf(left, Clock.STEP_SECONDS)
		left -= step
		crossed += clock.advance(step)
		_step_workers(step)
		_step_plots(step)
		_step_hens(step)
		_step_stations(step)
	return crossed


func _step_plots(step: float) -> void:
	for plot in plots:
		if plot["state"] != "growing":
			continue
		var rate := 1.0 if bool(plot["watered"]) else 0.5
		plot["growth"] = float(plot["growth"]) + step * rate
		if float(plot["growth"]) >= float(CROPS[plot["crop"]]["grow_seconds"]):
			plot["state"] = "ready"


func _step_hens(step: float) -> void:
	for hen in hens:
		hen["egg_timer"] = float(hen["egg_timer"]) + step
		while float(hen["egg_timer"]) >= EGG_SECONDS:
			hen["egg_timer"] = float(hen["egg_timer"]) - EGG_SECONDS
			hen["eggs_waiting"] = int(hen["eggs_waiting"]) + 1


func _step_stations(step: float) -> void:
	for station_id in stations:
		var station: Dictionary = stations[station_id]
		var budget := step
		while budget > 0.0 and not station["queue"].is_empty():
			var recipe_id := String(station["queue"][0])
			var needed := float(RECIPES[recipe_id]["seconds"]) - float(station["progress"])
			var used: float = minf(budget, needed)
			station["progress"] = float(station["progress"]) + used
			budget -= used
			if float(station["progress"]) >= float(RECIPES[recipe_id]["seconds"]):
				station["queue"].pop_front()
				station["progress"] = 0.0
				_add(recipe_id, 1)
				_log("%s ready." % recipe_id)


# --- worker jobs ---------------------------------------------------
## A creature is either marching or working. The dominant job's
## rank equals the tier, the second bloodline's job is one lower,
## an Apex works its one job at tier + 1. Each rank covers 4 plots
## (hens count) or 2 stations. A hungry worker does half the work.
## This is the industrial snowball's first turn: chores leave your
## hands one assigned creature at a time.

func job_rank(creature: Dictionary, job: String) -> int:
	# Rank is earned, not named: tier caps at 4 (fusion),
	# so a record naming tier 99 works at the cap, Apex
	# rank 5, never rank 99 queueing the whole pantry or
	# hunting a season of meat in a day. No tier, no post.
	var tier := int(creature.get("tier", 1))
	if tier < 1:
		return 0
	tier = mini(tier, 4)
	var dominant := String(creature.get("dominant", ""))
	var second := String(creature.get("second", ""))
	if Bloodlines.JOBS.get(dominant, "") == job:
		return tier + 1 if second == dominant else tier
	if second != "" and Bloodlines.JOBS.get(second, "") == job:
		return maxi(0, tier - 1)
	return 0


func assign_worker(creature: Dictionary, job: String = "") -> bool:
	var chosen := job if job != "" else String(Bloodlines.JOBS.get(creature.get("dominant", ""), ""))
	# Knocked out for a day means down, not reassigned: a fresh
	# post waits for waking, a job change included. A creature
	# already holding a post keeps it through the KO (save
	# restore rejoins it here, same job named); _step_workers
	# pauses its work until it wakes.
	if int(creature.get("ko_days", 0)) > 0 \
			and not (String(creature.get("assignment", "squad")) \
				== "working" \
				and String(creature.get("assigned_job", "")) \
					== chosen):
		return false
	if chosen == "" or job_rank(creature, chosen) <= 0:
		return false
	# Rejoining the same post (save restore, relaunch)
	# keeps hunt progress and the hungry half-work
	# phase; a fresh post or a job change starts clean.
	# Zeroing on rejoin cost a nearly finished hunt its
	# meat every time the app closed at dusk.
	var same_post := String(creature.get("assignment", "")) \
			== "working" \
		and String(creature.get("assigned_job", "")) == chosen
	creature["assignment"] = "working"
	creature["assigned_job"] = chosen
	creature["hungry"] = bool(creature.get("hungry", false))
	if not same_post:
		creature["work_toggle"] = false
		creature["hunt_timer"] = 0.0
	for existing in workers:
		if existing["id"] == creature["id"]:
			return true
	workers.append(creature)
	_log("%s assigned to %s." % [creature.get("name", creature["id"]),
		Bloodlines.display_name(chosen)])
	return true


func unassign_worker(creature_id: String) -> bool:
	for i in range(workers.size()):
		if workers[i]["id"] == creature_id:
			workers[i]["assignment"] = "squad"
			workers.remove_at(i)
			return true
	return false


## The plots a worker's round reaches: the first covered
	# count of UNLOCKED plots, in plot order. Locked land
	# never eats coverage, so clearing the far row first
	# still earns a round that reaches it; the locked pads
	# between are not work anyone can do. Plots a same-job
	# crewmate already claimed this step are skipped and
	# this round claims its own, so two rank 1 Briars cover
	# eight plots between them instead of the same first
	# four twice; a second farmer is never wasted.
func _covered_plots(creature: Dictionary, rank: int,
		claimed: Dictionary = {}) -> Array:
	var coverage := rank * 4
	if String(creature.get("trait", "")) == "green_thumb":
		coverage += 2
	var covered: Array = []
	for i in range(plots.size()):
		if covered.size() >= coverage:
			break
		if _plot_unlocked(i) and not claimed.has(i):
			covered.append(i)
			claimed[i] = true
	return covered


func _step_workers(step: float) -> void:
	var claimed_by_job: Dictionary = {}
	for worker in workers:
		if int(worker.get("ko_days", 0)) > 0:
			continue # down for the day: post kept, no work done
		if bool(worker.get("hungry", false)):
			worker["work_toggle"] = not bool(worker.get("work_toggle", false))
			if bool(worker["work_toggle"]):
				continue # half work while hungry, never death
		var job := String(worker.get("assigned_job", ""))
		var rank := job_rank(worker, job)
		if rank <= 0:
			continue
		match job:
			"farm":
				# Briar tills, sows, harvests. Watering is Mire's
				# chore, so a lone Briar field grows at half rate
				# until a Mire joins. That gap is the design.
				for i in _covered_plots(worker, rank,
					claimed_by_job.get_or_add(job, {})):
					match String(plots[i]["state"]):
						"ready":
							harvest(i)
						"bare":
							till(i)
						"tilled":
							# Resow the player's choice for
							# this plot; wheat is the
							# no-history default and the
							# fallback when that seed is out.
							var chosen := String(
								plots[i].get("crop", ""))
							if not CROPS.has(chosen) \
									or not sow(i, chosen):
								sow(i, "wheat")
			"water_brew":
				for i in _covered_plots(worker, rank,
					claimed_by_job.get_or_add(job, {})):
					if plots[i]["state"] == "growing" and not bool(plots[i]["watered"]):
						water(i)
				collect_eggs()
			"haul_mine":
				# Haul pays the same coverage as farm and
				# water: rank 1 reaches 4 plots, fusion
				# rank widens the round to the whole field.
				for i in _covered_plots(worker, rank,
					claimed_by_job.get_or_add(job, {})):
					if plots[i]["state"] == "ready":
						harvest(i)
				collect_eggs()
			"mill":
				# Gale runs the mill and sawmill. Refill the
				# covered stations as they drain; never spend
				# the whole pantry into a multi-day queue the
				# player cannot take back. Throughput is the
				# station's either way, and unqueued wheat
				# stays the player's to redirect.
				while station_queue("mill") < rank * 2:
					if not queue_recipe("flour"):
						break
			"cook":
				# Every favorite, scarce-ingredient meals
				# first, so skewer, elixir, and stew are not
				# starved by bread, omelet, and roast eating
				# their meat, eggs, and turnips. Ingredients
				# only exist because the player grew or
				# hunted them; the Kiln just keeps the oven
				# working while they campaign. Same refill
				# rule as the mill: covered stations waiting,
				# the rest of the pantry stays unspent, so a
				# scarce favorite arriving mid-day still
				# queues ahead of plain meals not yet spent.
				while station_queue("oven") < rank * 2:
					var queued := false
					for meal in ["ember_pepper_skewer",
							"elixir", "turnip_stew", "bread",
							"omelet", "roast_meat"]:
						if queue_recipe(meal):
							queued = true
							break
					if not queued:
						break
			"guard_hunt":
				# Hunt yield pays rank like guard coverage:
				# one meat per rank each day, so fusing a
				# Fang widens the hunt, not only the watch.
				worker["hunt_timer"] = float(worker.get("hunt_timer", 0.0)) + step
				if float(worker["hunt_timer"]) >= 720.0:
					worker["hunt_timer"] = 0.0
					_add("raw_meat", rank)
					_log("%s brings back meat." % worker.get("name", worker["id"]))


# --- meals and upkeep ----------------------------------------------

const MEALS: Array = [
	"bread", "omelet", "roast_meat", "turnip_stew",
	"ember_pepper_skewer", "elixir",
]


func meals_available() -> int:
	var total := 0
	for meal in MEALS:
		total += count(meal)
	return total


## Feed a roster for a day. Every creature eats 1 meal. Favorite
## meals are eaten first and build bond. A hungry creature never
## dies; it works at half rate or fights at -2 Speed, which the
## caller applies from the returned hungry list. Tireless eats
## every other day, per DESIGN: after a day it actually ate, the
## next day it needs no meal, is not hungry, and gains no bond;
## a Tireless creature that went hungry stays due the next day
## instead of resting on an empty stomach. The rested list
## names who skipped, so the night report can say why no meal
## was spent on them. Full bond is full (TODO 6): bond caps
## at 3, the fusion and gambit gate, and a full creature eats
## plain first so its favorite survives for fusion or a kin
## still bonding; a favorite-only night still feeds, with no
## Bond +1 claimed past the cap. Favorites are reserved
## roster-wide (TODO 8): bonding kin eat favorites in a
## first pass, so a plain eater earlier in the roster
## cannot spend the meal another creature would bond on
## while a different meal stands for it.
const FULL_BOND := 3


func feed_day(roster: Array) -> Dictionary:
	var fed: Array = []
	var hungry: Array = []
	var bonded: Array = []
	var rested: Array = []
	var settled: Dictionary = {}
	# Pass one reserves favorites for bonding kin; pass
	# two feeds everyone left plain. Rested Tireless
	# settles in pass one and never reaches pass two.
	for favorite_pass in [true, false]:
		for creature in roster:
			if settled.has(creature["id"]):
				continue
			if String(creature.get("trait", "")) == "tireless" \
					and bool(creature.get("meal_rest", false)):
				creature["meal_rest"] = false
				creature["hungry"] = false
				rested.append(creature["id"])
				settled[creature["id"]] = true
				continue
			var bond := clampi(int(creature.get("bond", 0)), 0, FULL_BOND)
			creature["bond"] = bond
			var favorite := String(Bloodlines.FAVORITE_MEAL.get(creature.get("dominant", ""), ""))
			if favorite_pass:
				if bond < FULL_BOND and favorite != "" and count(favorite) > 0:
					_add(favorite, -1)
					creature["bond"] = bond + 1
					creature["hungry"] = false
					creature["meal_rest"] = String(
						creature.get("trait", "")) == "tireless"
					fed.append(creature["id"])
					bonded.append(creature["id"])
					settled[creature["id"]] = true
				continue
			var ate := false
			for meal in MEALS:
				# Plain before favorite at full bond; the favorite
				# is the last meal standing, never skipped hungry.
				if bond >= FULL_BOND and meal == favorite \
						and meals_available() > count(favorite):
					continue
				if count(meal) > 0:
					_add(meal, -1)
					creature["hungry"] = false
					creature["meal_rest"] = String(
						creature.get("trait", "")) == "tireless"
					fed.append(creature["id"])
					ate = true
					break
			if not ate:
				creature["hungry"] = true
				hungry.append(creature["id"])
	return {"fed": fed, "hungry": hungry, "bonded": bonded,
		"rested": rested}
