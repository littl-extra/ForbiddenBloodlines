extends SceneTree
## Homestead gates: starter math, seed sustainability, station
## throughput, hens, meals and bond. Numbers from docs/DESIGN.md.
## Run: godot --headless --fixed-fps 60 -s tests/test_homestead.gd

const Homestead = preload("res://src/homestead.gd")
const CreatureRig = preload("res://src/creature_rig.gd")
const FarmScene = preload("res://homestead.gd")
const Chatter = preload("res://src/chatter.gd")
const TalkBubble = preload("res://addons/talk_bubble/talk_bubble.gd")
const Ambience = preload("res://src/ambience.gd")
const RecipePanel = preload("res://addons/recipe_panel/recipe_panel.gd")
const DawnBanner = preload("res://src/dawn_banner.gd")
const SettingsLive = preload("res://src/settings_live.gd")

var fails := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if ok:
		passes += 1
	else:
		fails += 1


func _init() -> void:
	# Chores by hand: till, sow, water, grow a day, harvest.
	var farm = Homestead.new(42)
	check("starts with 8 wheat seed", farm.count("wheat_seed") == 8)
	check("tend tills bare plot", farm.tend(0) == "tilled")
	check("tend sows tilled plot", farm.tend(0) == "sown")
	check("seed spent", farm.count("wheat_seed") == 7)
	check("tend waters growing plot", farm.tend(0) == "watered")
	farm.advance(720.0)
	check("wheat ready after one watered day", farm.plots[0]["state"] == "ready")
	check("tend harvests ready plot", farm.tend(0) == "harvested")
	check("harvest returns seed", farm.count("wheat_seed") == 8)
	check("harvest yields wheat", farm.count("wheat") >= 1)

	# Unwatered grows at half rate.
	var dry = Homestead.new(42)
	dry.tend(0)
	dry.tend(0)
	dry.advance(720.0)
	check("unwatered wheat not ready in a day", dry.plots[0]["state"] == "growing")
	dry.advance(720.0)
	check("unwatered wheat ready in two days", dry.plots[0]["state"] == "ready")

	# Turnip seed drop: the field sustains itself.
	var turnips = Homestead.new(42)
	turnips.till(0)
	turnips.sow(0, "turnip")
	turnips.water(0)
	turnips.advance(720.0)
	var turnip_seed_before := turnips.count("turnip_seed")
	turnips.harvest(0)
	check("turnip harvest returns seed", turnips.count("turnip_seed") == turnip_seed_before + 1)
	check("turnip harvest yields 2", turnips.count("turnip") == 2)

	# Locked land: the gate lives in core, not the screen.
	# Sow, water, and harvest refuse a locked plot even if
	# its state was forced, and harvest never unlocks free.
	var locked = Homestead.new(42)
	check("locked plot refuses till", not locked.till(4))
	locked.plots[4]["state"] = "tilled"
	var locked_seed := locked.count("wheat_seed")
	check("locked plot refuses sow", not locked.sow(4, "wheat"))
	check("locked sow spends no seed", locked.count("wheat_seed") == locked_seed)
	locked.plots[4]["state"] = "growing"
	locked.plots[4]["crop"] = "wheat"
	check("locked plot refuses water", not locked.water(4))
	locked.plots[4]["state"] = "ready"
	check("locked plot refuses harvest", not locked.harvest(4))
	check("locked harvest yields nothing", locked.count("wheat") == 0)
	check("locked plot stays locked", not bool(locked.plots[4]["unlocked"]))
	# Clearing is core truth: 2 wood, once, locked plots only.
	var clearing = Homestead.new(42)
	check("core owns clearing", clearing.has_method("clear_plot"))
	if clearing.has_method("clear_plot"):
		check("clear refuses without wood", not clearing.clear_plot(4))
		clearing.inventory["wood"] = 2
		check("clear pays 2 wood", clearing.clear_plot(4) and clearing.count("wood") == 0)
		check("cleared plot unlocked", bool(clearing.plots[4]["unlocked"]))
		clearing.inventory["wood"] = 2
		check("clear refuses twice, no charge", not clearing.clear_plot(4) and clearing.count("wood") == 2)
		check("clear refuses starter plot, no charge", not clearing.clear_plot(0) and clearing.count("wood") == 2)
		check("clear refuses junk index", not clearing.clear_plot(99) and not clearing.clear_plot(-1))
		check("cleared plot tills by hand", clearing.tend(4) == "tilled")

	# Hens: three eggs a day each.
	var hens = Homestead.new(42)
	hens.advance(720.0)
	check("4 hens lay 12 eggs a day", hens.collect_eggs() == 12)
	check("eggs in inventory", hens.count("egg") == 12)
	check("second collect is empty", hens.collect_eggs() == 0)

	# Stations: mill then oven, oven caps at 12 bread a day.
	var bakery = Homestead.new(42)
	bakery.inventory["wheat"] = 20
	var milled := 0
	while bakery.queue_recipe("flour"):
		milled += 1
	check("mill queue takes all wheat", milled == 20)
	bakery.advance(720.0)
	check("mill finishes within the day", bakery.count("flour") == 20)
	var queued := 0
	while bakery.queue_recipe("bread"):
		queued += 1
	check("oven queue takes all flour", queued == 20)
	bakery.advance(720.0)
	check("one oven tops out at 12 bread a day", bakery.count("bread") == 12)
	check("oven queue holds the rest", bakery.station_queue("oven") == 8)
	bakery.advance(720.0)
	check("queued bread finishes next day", bakery.count("bread") == 20)

	# Recipes refuse without inputs, spend inputs when queued.
	var poor = Homestead.new(42)
	check("bread refused without flour", not poor.queue_recipe("bread"))
	poor.inventory["egg"] = 2
	check("omelet queues with 2 eggs", poor.queue_recipe("omelet"))
	check("omelet spent the eggs", poor.count("egg") == 0)
	poor.advance(60.0)
	check("omelet cooked in 60 seconds", poor.count("omelet") == 1)
	poor.inventory["raw_meat"] = 1
	check("roast meat is a station recipe", poor.queue_recipe("roast_meat"))
	poor.advance(60.0)
	check("roast meat cooked", poor.count("roast_meat") == 1)

	# Starter math, as shipped: four unlocked plots (the other
	# twelve are locked land) and four hens. The old pin forced
	# plots 5-8 unlocked to make an 8-plot claim pass; that stage
	# is earned by clearing, it is not day one. Bread alone lands
	# 4 to 8, averaging 5; bread plus omelets through the one
	# oven lands 10 to 12 meals a cycle, so the starter farm
	# feeds a squad of 4 plus 5 workers (9) on eggs as much as
	# on wheat. Clearing four more plots (8 wood) is what makes
	# bread alone average 10.
	var total_bread := 0
	var runs := 20
	var in_range := 0
	var meals_in_range := 0
	for s in range(runs):
		var starter = Homestead.new(1000 + s * 131)
		for i in range(4):
			starter.till(i)
			starter.sow(i, "wheat")
			starter.water(i)
		if s == 0:
			check("locked plot refuses tend", starter.tend(4) == "")
		starter.advance(720.0)
		for i in range(4):
			starter.harvest(i)
		starter.collect_eggs()
		while starter.queue_recipe("flour"):
			pass
		starter.advance(360.0)
		while starter.queue_recipe("bread"):
			pass
		while starter.queue_recipe("omelet"):
			pass
		starter.advance(720.0)
		total_bread += starter.count("bread")
		if starter.count("bread") >= 4 and starter.count("bread") <= 8:
			in_range += 1
		if starter.meals_available() >= 10 \
				and starter.meals_available() <= 12:
			meals_in_range += 1
	check("starter bread in 4..8 range (%d/%d runs)" % [in_range, runs], in_range == runs)
	var average := float(total_bread) / float(runs)
	check("starter bread averages near 5 (%.2f)" % average, average >= 4.0 and average <= 6.0)
	check("starter meals in 10..12 range (%d/%d runs)" % [meals_in_range, runs], meals_in_range == runs)

	# Night one: wheat is still growing, so the first meal is an
	# omelet. Hens lay from minute four; collect, queue, bake,
	# and the one starter creature eats before any harvest.
	var night_one = Homestead.new(42)
	night_one.advance(480.0)
	check("night one eggs waiting", night_one.collect_eggs() == 8)
	check("night one omelet queues", night_one.queue_recipe("omelet"))
	night_one.advance(60.0)
	var night_feed: Dictionary = night_one.feed_day(
		[{"id": "starter", "dominant": "kiln", "bond": 0}])
	check("starter eats night one, before harvest",
		night_feed["fed"] == ["starter"] and night_feed["hungry"].is_empty())

	# Meals: favorite first with bond, hungry never dies.
	var kitchen = Homestead.new(42)
	kitchen.inventory["bread"] = 1
	kitchen.inventory["omelet"] = 1
	var roster: Array = [
		{"id": "shell_one", "dominant": "shell", "bond": 0},
		{"id": "gale_one", "dominant": "gale", "bond": 0},
		{"id": "kiln_one", "dominant": "kiln", "bond": 0},
	]
	var result: Dictionary = kitchen.feed_day(roster)
	check("shell eats favorite bread", result["bonded"].has("shell_one"))
	check("gale eats favorite omelet", result["bonded"].has("gale_one"))
	check("bond grew from favorite meals", int(roster[0]["bond"]) == 1 and int(roster[1]["bond"]) == 1)
	check("third creature hungry, not dead", result["hungry"] == ["kiln_one"])
	check("meals spent", kitchen.meals_available() == 0)

	# Full bond is full (TODO 6): bond caps at 3, a full
	# creature eats plain first so its favorite survives
	# for fusion or a kin still bonding, and a favorite-only
	# night feeds without claiming Bond +1 past the cap.
	var full_kitchen = Homestead.new(42)
	full_kitchen.inventory["bread"] = 1
	full_kitchen.inventory["omelet"] = 1
	var full_roster: Array = [
		{"id": "shell_full", "dominant": "shell", "bond": 3},
	]
	var full_result: Dictionary = full_kitchen.feed_day(full_roster)
	check("full bond eats plain, favorite saved",
		int(full_kitchen.count("bread")) == 1
		and int(full_kitchen.count("omelet")) == 0
		and full_result["fed"] == ["shell_full"])
	check("full bond stays at cap, no bonded claim",
		int(full_roster[0]["bond"]) == 3
		and full_result["bonded"].is_empty())
	var fav_only = Homestead.new(42)
	fav_only.inventory["bread"] = 1
	var fav_roster: Array = [
		{"id": "shell_fav", "dominant": "shell", "bond": 7},
	]
	var fav_result: Dictionary = fav_only.feed_day(fav_roster)
	check("favorite-only night feeds, legacy bond clamps",
		fav_result["fed"] == ["shell_fav"]
		and fav_result["bonded"].is_empty()
		and int(fav_roster[0]["bond"]) == 3)

	# Favorites are reserved for bonding kin (TODO 8):
	# a plain eater earlier in the roster must not spend
	# the bread a Shell would bond on while another meal
	# stands. The plain eater still feeds.
	var reserve_kitchen = Homestead.new(42)
	reserve_kitchen.inventory["bread"] = 1
	reserve_kitchen.inventory["omelet"] = 1
	var reserve_roster: Array = [
		{"id": "fang_plain", "dominant": "fang", "bond": 0},
		{"id": "shell_bonding", "dominant": "shell", "bond": 0},
	]
	var reserve_result: Dictionary = reserve_kitchen.feed_day(
		reserve_roster)
	check("plain eater leaves favorite for bonding kin",
		reserve_result["bonded"] == ["shell_bonding"]
		and reserve_result["fed"].has("fang_plain")
		and reserve_result["hungry"].is_empty()
		and int(reserve_roster[1]["bond"]) == 1)

	# Skipped days: one big jump, stations finish their queue only.
	var skipped = Homestead.new(42)
	skipped.inventory["flour"] = 3
	skipped.queue_recipe("bread")
	skipped.queue_recipe("bread")
	var crossed := skipped.advance(720.0 * 5.0)
	check("five days crossed in one jump", crossed == 5 and skipped.clock.day == 6)
	check("queued bread done, nothing auto-queued", skipped.count("bread") == 2 and skipped.count("flour") == 1)

	# Worker jobs: rank from tier, second job one lower, Apex +1.
	var jobs_farm = Homestead.new(42)
	var briar_worker := {"id": "w_briar", "name": "Thorn Hare", "dominant": "briar", "second": "", "tier": 1}
	check("tier 1 dominant job rank 1", jobs_farm.job_rank(briar_worker, "farm") == 1)
	var hybrid := {"id": "w_hybrid", "name": "Hybrid", "dominant": "briar", "second": "mire", "tier": 3}
	check("tier 3 dominant rank 3", jobs_farm.job_rank(hybrid, "farm") == 3)
	check("second job rank one lower", jobs_farm.job_rank(hybrid, "water_brew") == 2)
	var apex := {"id": "w_apex", "name": "Apex", "dominant": "briar", "second": "briar", "tier": 2}
	check("apex job rank tier + 1", jobs_farm.job_rank(apex, "farm") == 3)
	check("wrong job rank 0", jobs_farm.job_rank(briar_worker, "cook") == 0)
	# Job rank is earned, not named: tier caps at 4, so a
	# record naming tier 99 works at rank 4 (Apex 5, second
	# job 3), never rank 99 queueing the whole pantry; a
	# record with no tier at all holds no post.
	var named_tier := {"id": "w_named", "name": "Named",
		"dominant": "briar", "second": "mire", "tier": 99}
	check("named tier past the cap works at the cap",
		jobs_farm.job_rank(named_tier, "farm") == 4
		and jobs_farm.job_rank(named_tier, "water_brew") == 3
		and jobs_farm.job_rank({"id": "w_named_apex",
			"name": "Named Apex", "dominant": "briar",
			"second": "briar", "tier": 99}, "farm") == 5)
	check("no tier holds no post",
		jobs_farm.job_rank({"id": "w_none", "name": "None",
			"dominant": "briar", "second": "briar",
			"tier": 0}, "farm") == 0)
	check("assign refuses wrong job", not jobs_farm.assign_worker(briar_worker.duplicate(), "cook"))

	# Automation: Briar farms, Mire waters, Gale mills, Kiln cooks,
	# Shell hauls. No hand actions after assignment.
	var auto = Homestead.new(42)
	auto.assign_worker({"id": "a_briar", "name": "Thorn Hare", "dominant": "briar", "second": "", "tier": 3})
	auto.assign_worker({"id": "a_mire", "name": "Bog Toad", "dominant": "mire", "second": "", "tier": 3})
	auto.assign_worker({"id": "a_gale", "name": "Squall Jay", "dominant": "gale", "second": "", "tier": 1})
	auto.assign_worker({"id": "a_kiln", "name": "Ember Pup", "dominant": "kiln", "second": "", "tier": 1})
	auto.assign_worker({"id": "a_shell", "name": "Crag Turtle", "dominant": "shell", "second": "", "tier": 1})
	auto.advance(720.0 * 3.0)
	check("workers produce bread with no hand chores", auto.count("bread") + auto.station_queue("oven") > 0)
	check("workers keep the field cycling", auto.count("wheat_seed") >= 0 and auto.plots[0]["state"] != "bare")
	check("hauler collects eggs", auto.count("egg") + auto.count("omelet") > 0)

	# Empire while campaigning (TODO 8): the player's seed
	# choice survives harvest. A Briar resows the crop that
	# plot last grew, so turnip and pepper fields keep
	# feeding stew, elixir, and skewer without hand sowing;
	# wheat stays the default on a plot with no history.
	var rotation = Homestead.new(42)
	rotation.till(0)
	rotation.sow(0, "turnip")
	rotation.till(1)
	rotation.sow(1, "ember_pepper")
	rotation.plots[0]["state"] = "ready"
	rotation.plots[1]["state"] = "ready"
	rotation.assign_worker({"id": "r_briar", "name": "Thorn Hare", "dominant": "briar", "second": "", "tier": 1})
	rotation.advance(90.0) # harvest, till, sow steps
	check("briar resows the player's turnip choice",
		rotation.plots[0]["state"] == "growing"
		and String(rotation.plots[0]["crop"]) == "turnip")
	check("briar resows the player's pepper choice",
		rotation.plots[1]["state"] == "growing"
		and String(rotation.plots[1]["crop"]) == "ember_pepper")
	check("plot with no history still sows wheat",
		rotation.plots[2]["state"] == "growing"
		and String(rotation.plots[2]["crop"]) == "wheat")

	# The Kiln cooks every favorite, not only bread, omelet,
	# and roast: skewer, elixir, and stew ingredients in the
	# pantry become meals while the player campaigns.
	var campaign_kitchen = Homestead.new(42)
	campaign_kitchen.inventory["ember_pepper"] = 1
	campaign_kitchen.inventory["raw_meat"] = 1
	campaign_kitchen.inventory["turnip"] = 3
	campaign_kitchen.inventory["egg"] = 1
	campaign_kitchen.assign_worker({"id": "k_kiln", "name": "Ember Pup", "dominant": "kiln", "second": "", "tier": 1})
	campaign_kitchen.advance(720.0)
	check("kiln cooks the skewer favorite",
		campaign_kitchen.count("ember_pepper_skewer") == 1)
	check("kiln cooks the elixir favorite",
		campaign_kitchen.count("elixir") == 1)
	check("kiln cooks the stew favorite",
		campaign_kitchen.count("turnip_stew") == 1)

	# A lone Briar field grows at half rate without Mire watering.
	var lone = Homestead.new(42)
	lone.assign_worker({"id": "l_briar", "name": "Thorn Hare", "dominant": "briar", "second": "", "tier": 1})
	lone.advance(720.0)
	check("lone briar plots growing unwatered", lone.plots[0]["state"] == "growing" and not bool(lone.plots[0]["watered"]))

	# Locked land must not eat worker coverage: clearing the
	# far row first still earns a round that reaches it.
	# Rank 2 covers 8 plots; the 8 unlocked are 0-3 and 12-15,
	# so every one is farmed and watered, locked 4-11 untouched.
	var far_row = Homestead.new(42)
	far_row.inventory["wood"] = 8
	for i in range(12, 16):
		far_row.clear_plot(i)
	far_row.assign_worker({"id": "f_briar", "name": "Thorn Hare", "dominant": "briar", "second": "", "tier": 2})
	far_row.assign_worker({"id": "f_mire", "name": "Bog Toad", "dominant": "mire", "second": "", "tier": 2})
	far_row.advance(60.0) # till step, then sow and water step
	var far_worked := true
	for i in [0, 1, 2, 3, 12, 13, 14, 15]:
		far_worked = far_worked and far_row.plots[i]["state"] == "growing" \
			and bool(far_row.plots[i]["watered"])
	check("cleared far row joins the worker round", far_worked)
	check("locked plots stay untouched in the round",
		far_row.plots[4]["state"] == "bare"
		and not bool(far_row.plots[4].get("unlocked", false)))

	# Haul pays coverage like farm and water (TODO 8): a
	# rank 1 Shell harvests its 4 covered plots, not the
	# whole 16-plot field, so fusion rank still widens the
	# round. Rank 4 covers all 16 as the positive control.
	var haul_round = Homestead.new(42)
	haul_round.inventory["wood"] = 24
	for i in range(4, 16):
		haul_round.clear_plot(i)
	for i in range(16):
		haul_round.plots[i]["state"] = "ready"
		haul_round.plots[i]["crop"] = "wheat"
	haul_round.assign_worker({"id": "h_shell", "name": "Crag Turtle", "dominant": "shell", "second": "", "tier": 1})
	haul_round.advance(30.0)
	var haul_covered := true
	for i in range(4):
		haul_covered = haul_covered and haul_round.plots[i]["state"] == "bare"
	check("rank 1 hauler harvests its covered plots", haul_covered)
	check("rank 1 hauler leaves the far field standing",
		haul_round.plots[4]["state"] == "ready"
		and haul_round.plots[15]["state"] == "ready")
	var haul_full = Homestead.new(42)
	haul_full.inventory["wood"] = 24
	for i in range(4, 16):
		haul_full.clear_plot(i)
	for i in range(16):
		haul_full.plots[i]["state"] = "ready"
		haul_full.plots[i]["crop"] = "wheat"
	haul_full.assign_worker({"id": "h_shell4", "name": "Crag Turtle", "dominant": "shell", "second": "shell", "tier": 3})
	haul_full.advance(30.0)
	var haul_all := true
	for i in range(16):
		haul_all = haul_all and haul_full.plots[i]["state"] == "bare"
	check("rank 4 hauler harvests the whole field", haul_all)

	# Hungry workers do half work.
	var hungry_farm = Homestead.new(42)
	hungry_farm.inventory["wheat"] = 10
	var hungry_gale := {"id": "h_gale", "name": "Squall Jay", "dominant": "gale", "second": "", "tier": 1, "hungry": true}
	hungry_farm.assign_worker(hungry_gale)
	hungry_farm.advance(30.0)
	var queued_after_one_step := hungry_farm.station_queue("mill")
	hungry_farm.advance(30.0)
	check("hungry worker skips alternate steps", queued_after_one_step == 0 and hungry_farm.station_queue("mill") > 0)

	# Fang hunts meat once a day.
	var hunt = Homestead.new(42)
	hunt.assign_worker({"id": "h_fang", "name": "Dusk Cat", "dominant": "fang", "second": "", "tier": 1})
	hunt.advance(720.0)
	check("fang brings back meat daily", hunt.count("raw_meat") == 1)
	# Hunt yield pays job rank like guard coverage and
	# station rounds: a fused Fang brings more home.
	var hunt_big = Homestead.new(42)
	hunt_big.assign_worker({"id": "h_fang4", "name": "Dusk Cat",
		"dominant": "fang", "second": "fang", "tier": 3})
	hunt_big.advance(720.0)
	check("rank 4 fang brings back 4 meat daily",
		hunt_big.count("raw_meat") == 4)
	# Hunt progress survives a relaunch (TODO 8): save
	# restore rejoins the post through assign_worker, and
	# that rejoin must not zero a nearly finished hunt,
	# or closing the app at dusk costs the day's meat.
	# A real job change still starts the new post fresh.
	var hunt_save = Homestead.new(42)
	var hunt_fang := {"id": "h_save", "name": "Dusk Cat",
		"dominant": "fang", "second": "shell", "tier": 2}
	hunt_save.assign_worker(hunt_fang)
	hunt_save.advance(690.0)
	hunt_save.assign_worker(hunt_fang, "guard_hunt")
	hunt_save.advance(30.0)
	check("rejoining the same post keeps hunt progress",
		hunt_save.count("raw_meat") == 2)
	hunt_fang["hunt_timer"] = 690.0
	hunt_save.assign_worker(hunt_fang, "haul_mine")
	check("changing jobs starts the hunt fresh",
		float(hunt_fang["hunt_timer"]) == 0.0)

	# Same-job crews stack coverage (TODO 8): two rank 1
	# Briars cover eight plots between them, not the same
	# first four twice, so a second farmer is never wasted.
	# One Briar alone still covers four (positive control
	# is the lone field above).
	var crew = Homestead.new(42)
	crew.inventory["wood"] = 24
	for i in range(4, 16):
		crew.clear_plot(i)
	crew.assign_worker({"id": "c_briar1", "name": "Thorn Hare",
		"dominant": "briar", "second": "", "tier": 1})
	crew.assign_worker({"id": "c_briar2", "name": "Bramble Hare",
		"dominant": "briar", "second": "", "tier": 1})
	crew.advance(30.0)
	var crew_tilled := true
	for i in range(8):
		crew_tilled = crew_tilled \
			and crew.plots[i]["state"] == "tilled"
	check("two rank 1 briars till eight plots", crew_tilled)
	check("crew leaves the far field bare",
		crew.plots[8]["state"] == "bare"
		and crew.plots[15]["state"] == "bare")
	var crew_haul = Homestead.new(42)
	crew_haul.inventory["wood"] = 24
	for i in range(4, 16):
		crew_haul.clear_plot(i)
	for i in range(16):
		crew_haul.plots[i]["state"] = "ready"
		crew_haul.plots[i]["crop"] = "wheat"
	crew_haul.assign_worker({"id": "c_shell1",
		"name": "Crag Turtle", "dominant": "shell",
		"second": "", "tier": 1})
	crew_haul.assign_worker({"id": "c_shell2",
		"name": "Reef Turtle", "dominant": "shell",
		"second": "", "tier": 1})
	crew_haul.advance(30.0)
	var crew_hauled := true
	for i in range(8):
		crew_hauled = crew_hauled \
			and crew_haul.plots[i]["state"] == "bare"
	check("two rank 1 haulers harvest eight plots",
		crew_hauled and crew_haul.plots[8]["state"] == "ready")

	# Homestead scene loads.
	var scene = load("res://homestead.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check("homestead scene builds", scene.farm != null and scene.farm.plots.size() == 16)
	check("homestead scene is 3D", scene is Node3D)
	# Settings door in farm Menu (TODO 1): same surface,
	# Close returns to the Menu it opened from.
	var farm_settings: Button = null
	for control in scene._menu_panel.get_children():
		if control is Button and control.text == "Settings":
			farm_settings = control
	check("farm menu carries Settings, panel hidden",
		farm_settings != null
		and not scene._settings_panel.visible)
	scene._menu_panel.visible = true
	farm_settings.pressed.emit()
	check("farm Settings opens the one surface",
		scene._settings_panel.visible
		and not scene._menu_panel.visible)
	scene._settings_panel.close()
	check("farm Settings close returns to Menu",
		not scene._settings_panel.visible
		and scene._menu_panel.visible)
	# Back closes Settings first and saves like Close:
	# frame cap edited, Back pressed, value applied and
	# the Menu it opened from is back (TODO 1).
	farm_settings.pressed.emit()
	scene._settings_panel._frames.selected = \
		0 if scene._settings_res.frame_cap == 60 else 1
	var farm_cap: int = scene._settings_panel._frames \
		.get_selected_id()
	scene._notification(
		Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("farm Back saves Settings, returns to Menu",
		not scene._settings_panel.visible
		and scene._menu_panel.visible
		and scene._settings_res.frame_cap == farm_cap
		and Engine.max_fps == farm_cap)
	Engine.max_fps = 30
	# Camera distance previews while the panel is open,
	# like volume: dragging the row moves the farm
	# camera behind the panel, not only on Close.
	farm_settings.pressed.emit()
	var cam_before: Vector3 = scene._camera.position
	var dist_before: float = scene._settings_panel._dist.value
	scene._settings_panel._dist.value = \
		30.0 if dist_before < 20.0 else 6.0
	var cam_previewed: bool = scene._settings_panel.visible \
		and scene._camera.position.distance_to(cam_before) > 0.5
	scene._settings_panel._dist.value = dist_before
	check("camera distance previews live before close",
		cam_previewed
		and scene._camera.position.distance_to(cam_before) < 0.01)
	scene._settings_panel.close()
	scene._menu_panel.visible = false
	# Farm pan pays Camera distance like map and fight:
	# the row moves the farm camera, but pan speed and
	# pan bounds read the raw pinch zoom, so at distance
	# 30 the ground crawled under the finger and the
	# target could still park in a corner the far camera
	# already shows whole. Default distance is the
	# positive control, exact authored pan.
	scene._settings_res.camera_distance = 9.0
	SettingsLive.adopt(scene._settings_res)
	scene._cam_target = Vector3.ZERO
	scene._dragging = true
	scene._drag_dist = 100.0
	var farm_drag := InputEventMouseMotion.new()
	farm_drag.relative = Vector2(10, 0)
	scene._unhandled_input(farm_drag)
	var pan_default: float = scene._cam_target.length()
	scene._settings_res.camera_distance = 30.0
	SettingsLive.adopt(scene._settings_res)
	scene._cam_target = Vector3.ZERO
	scene._drag_dist = 100.0
	scene._unhandled_input(farm_drag)
	var pan_far: float = scene._cam_target.length()
	scene._cam_target = Vector3(8, 0, 7)
	scene._apply_camera()
	var bounds_far: Vector3 = scene._cam_target
	scene._settings_res.camera_distance = dist_before
	SettingsLive.adopt(scene._settings_res)
	scene._dragging = false
	scene._apply_camera()
	check("farm pan speed pays camera distance",
		pan_default > 0.0
		and absf(pan_far / pan_default - 30.0 / 9.0) < 0.01)
	check("farm pan bounds pay camera distance",
		bounds_far.x <= 2.81 and bounds_far.z <= 2.41)
	# Panels own the ground (TODO 3): Settings refused
	# taps behind it, Kitchen/report refused the tap
	# only, and the Menu refused nothing, so a ground
	# tap with the Menu open walked or tended behind
	# it and a drag panned behind Kitchen/report.
	# One guard now; a closed panel is the positive
	# control, the same tap walks.
	var tap_at: Vector2 = scene.get_viewport() \
		.get_visible_rect().size * 0.5
	var tap_press := InputEventMouseButton.new()
	tap_press.button_index = MOUSE_BUTTON_LEFT
	tap_press.pressed = true
	tap_press.position = tap_at
	var tap_release := InputEventMouseButton.new()
	tap_release.button_index = MOUSE_BUTTON_LEFT
	tap_release.pressed = false
	tap_release.position = tap_at
	scene._avatar_target = Vector3(99, 0, 99)
	scene._pending_plot = -7
	scene._menu_panel.visible = true
	scene._unhandled_input(tap_press)
	scene._unhandled_input(tap_release)
	var menu_tap_refused: bool = \
		scene._avatar_target == Vector3(99, 0, 99) \
		and scene._pending_plot == -7
	scene._menu_panel.visible = false
	scene._unhandled_input(tap_press)
	scene._unhandled_input(tap_release)
	check("menu open refuses ground tap, closed walks",
		menu_tap_refused
		and scene._avatar_target != Vector3(99, 0, 99))
	scene._cam_target = Vector3.ZERO
	scene._dragging = true
	scene._drag_dist = 100.0
	scene._recipe_panel.visible = true
	scene._unhandled_input(farm_drag)
	var kitchen_pan_refused: bool = \
		scene._cam_target == Vector3.ZERO
	scene._recipe_panel.visible = false
	scene._dragging = true
	scene._drag_dist = 100.0
	scene._unhandled_input(farm_drag)
	check("kitchen open refuses pan, closed pans",
		kitchen_pan_refused
		and scene._cam_target.length() > 0.0)
	scene._dragging = false
	scene._cam_target = Vector3.ZERO
	scene._apply_camera()
	# Recipe truth: cost in words, can_queue matches the pantry.
	var pantry = Homestead.new(7)
	check("stew cost names 2 turnip", pantry.recipe_cost_line("turnip_stew") == "2 Turnip")
	check("skewer cost names both inputs", pantry.recipe_cost_line("ember_pepper_skewer") == "Ember Pepper + Raw Meat")
	check("unknown recipe has no cost line", pantry.recipe_cost_line("nope") == "" and not pantry.can_queue_recipe("nope"))
	check("empty pantry cannot queue stew", not pantry.can_queue_recipe("turnip_stew"))
	pantry.inventory["turnip"] = 2
	check("stocked pantry can queue stew", pantry.can_queue_recipe("turnip_stew"))
	check("queue spends through the same gate", pantry.queue_recipe("turnip_stew") and pantry.count("turnip") == 0)
	# Kitchen rows tell the truth before any tap spends: chain
	# order, have against need, whose favorite, flour is no meal.
	var rows: Array = pantry.recipe_rows()
	check("kitchen lists every recipe, flour first",
		rows.size() == 7 and rows[0]["id"] == "flour"
		and rows[1]["id"] == "bread")
	var stew_row: Dictionary = {}
	for row in rows:
		if row["id"] == "turnip_stew":
			stew_row = row
	check("stew row names Briar and the bond",
		String(stew_row["description"]).contains("Briar favorite"))
	check("flour row says it is not a meal",
		String(rows[0]["description"]).contains("Not a meal"))
	check("row have-counts read the pantry",
		int(stew_row["inputs"][0]["have"]) == 0
		and int(stew_row["inputs"][0]["need"]) == 2
		and not bool(stew_row["can_craft"]))
	pantry.inventory["turnip"] = 2
	pantry.queue_recipe("turnip_stew")
	var queued_row: Dictionary = {}
	for row in pantry.recipe_rows():
		if row["id"] == "turnip_stew":
			queued_row = row
	check("queued work is named in the output line",
		String(queued_row["output_label"]).contains("2 queued"))
	# Scene kitchen: one door, panel hidden until opened, a
	# craft tap queues through the core gate and rows refresh.
	check("kitchen door stands, panel hidden",
		scene._kitchen_button.text == "Kitchen"
		and not scene._recipe_panel.visible)
	scene.farm.inventory["turnip"] = 2
	scene._open_kitchen()
	check("kitchen opens on all seven recipes",
		scene._recipe_panel.visible
		and scene._recipe_panel.recipe_count() == 7)
	check("panel craft gate matches the pantry",
		RecipePanel.can_craft_recipe(
			scene._recipe_panel.find_recipe("turnip_stew"))
		and not RecipePanel.can_craft_recipe(
			scene._recipe_panel.find_recipe("bread")))
	check("kitchen craft tap queues and spends",
		scene._recipe_panel.request_craft("turnip_stew")
		and scene.farm.station_queue("oven") == 1
		and scene.farm.count("turnip") == 0)
	check("rows refresh after queueing, stew now missing",
		not RecipePanel.can_craft_recipe(
			scene._recipe_panel.find_recipe("turnip_stew")))
	scene._recipe_panel.close()
	check("kitchen closes", not scene._recipe_panel.visible)
	# Collect eggs by hand (TODO 3): eggs waited in the
	# nests with no player caller; only workers collected.
	# Tap the coop, walk there, one press collects all.
	check("coop tap zone is named", scene.has_method("tap_is_coop")
		and FarmScene.tap_is_coop(Vector2(6.2, 4.6))
		and FarmScene.tap_is_coop(Vector2(5.4, 6.7))
		and not FarmScene.tap_is_coop(Vector2(8.2, 7.4))
		and not FarmScene.tap_is_coop(Vector2(-8.2, -2.2)))
	check("hand collect door stands", scene.has_method("_collect_eggs_by_hand"))
	if scene.has_method("_collect_eggs_by_hand"):
		scene.farm.hens[0]["eggs_waiting"] = 2
		scene.farm.hens[1]["eggs_waiting"] = 1
		var eggs_before: int = scene.farm.count("egg")
		check("hand collect gathers every nest",
			scene._collect_eggs_by_hand() == 3
			and scene.farm.count("egg") == eggs_before + 3)
		check("hand collect says what happened",
			String(scene._message).contains("Collected 3 eggs"))
		check("empty nests collect nothing, plain words",
			scene._collect_eggs_by_hand() == 0
			and String(scene._message).contains("No eggs yet"))
	check("creatures button always open", not scene._eggs_button.disabled and scene._eggs_button.text == "Creatures")
	check("workers button plain words", scene._workers_button.text == "Put creatures to work")
	# First minute (TODO 2): you and your one creature both
	# stand on the farm. Squad creatures idle beside you,
	# workers keep their chores, nobody stands twice.
	var bodies: Array = FarmScene.farm_bodies(
		[{"id": "w1", "assigned_job": "mill"}],
		[{"id": "starter", "assignment": "squad"},
			{"id": "second", "assignment": "squad"},
			{"id": "w1", "assignment": "working"}])
	var squad_homes: Array = []
	for entry in bodies:
		if String(entry["job"]) == "idle":
			squad_homes.append(entry["home"])
	check("squad creatures stand on the farm beside you",
		bodies.size() == 3 and squad_homes.size() == 2
		and (squad_homes[0] as Vector3).distance_to(
			Vector3(0, 0, 4.2)) < 2.0
		and squad_homes[0] != squad_homes[1])
	# Layout truth (audit 18 remainder): farm rows ride the
	# bottom and right edges, the night report centers, words
	# wrap inside the frame on a taller or wider phone.
	check("farm bar anchors to the bottom",
		scene._kitchen_button.anchor_top == 1.0
		and scene._kitchen_button.offset_top == -76.0
		and scene._eggs_button.anchor_top == 1.0
		and scene._eggs_button.offset_top == -76.0)
	# The scroll carries the full-width anchor now
	# (long report, TODO 3); the label rides inside it.
	check("farm night report centers on any frame",
		scene._report_panel.anchor_left == 0.5
		and scene._report_panel.anchor_top == 0.5
		and scene._report_scroll.anchor_right == 1.0)
	check("farm status wraps inside the frame",
		scene._status.anchor_right == 1.0
		and scene._status.autowrap_mode != TextServer.AUTOWRAP_OFF)
	# Objective one line (TODO 2): the farm top panel
	# carries the same objective words the map and dawn
	# banner read, above the status line, not instead of it.
	var obj_label = scene.get("_objective")
	var gs_obj = root.get_node_or_null("GameState")
	check("farm top panel carries the objective line",
		obj_label != null
		and obj_label.anchor_right == 1.0
		and obj_label.autowrap_mode != TextServer.AUTOWRAP_OFF
		and obj_label.offset_top < scene._status.offset_top
		and (gs_obj == null or gs_obj.homestead != scene.farm
			or obj_label.text == gs_obj.objective()))
	check("farm status stays one plain line under objective",
		scene._status.text.length() <= 52
		and not scene._status.text.contains("\n"))
	check("homestead camera pitches down",
		-scene._camera.global_transform.basis.z.y < -0.35)
	# Farm life: every chore reads differently, bounded, and
	# unknown jobs invent no work. Lean dips forward
	# (negative), as travelling lean does.
	var dig_peak := 0.0
	var dig_rest := 1.0
	for i in range(120):
		var pose := CreatureRig.chore_pose("farm",
			float(i) * 0.05, 0.0)
		dig_peak = maxf(dig_peak, -float(pose["lean"]))
		dig_rest = minf(dig_rest, -float(pose["lean"]))
	check("digging dips deep then rests",
		dig_peak > 0.3 and dig_rest < 0.02)
	var pour := CreatureRig.chore_pose("water_brew", 1.0, 0.0)
	check("pouring holds its lean",
		float(pour["lean"]) < -0.18)
	var mill_a := CreatureRig.chore_pose("mill", 0.0, 0.0)
	var mill_b := CreatureRig.chore_pose("mill", 1.0, 0.0)
	check("milling walks its circle",
		(mill_a["offset"] as Vector3).distance_to(
			mill_b["offset"] as Vector3) > 0.2
		and float(mill_b["turn"]) > float(mill_a["turn"]))
	var stir := CreatureRig.chore_pose("cook", 0.7, 0.0)
	check("cooking stays at the stove",
		(stir["offset"] as Vector3).length() < 0.12
		and float(stir["lean"]) < -0.2)
	var haul_east := CreatureRig.chore_pose("haul_mine",
		0.2, 0.0)
	var haul_west := CreatureRig.chore_pose("haul_mine",
		3.7, 0.0)
	check("hauling paces and turns at the ends",
		(haul_east["offset"] as Vector3).x > 0.05
		and (haul_west["offset"] as Vector3).x < -0.05
		and absf(float(haul_east["turn"])
			- float(haul_west["turn"])) > 2.0)
	var guard_a := CreatureRig.chore_pose("guard_hunt",
		0.0, 0.0)
	var guard_b := CreatureRig.chore_pose("guard_hunt",
		3.5, 0.0)
	check("guarding scans from one spot",
		(guard_a["offset"] as Vector3).length() < 0.06
		and absf(float(guard_a["turn"])
			- float(guard_b["turn"])) > 0.5)
	var idle := CreatureRig.chore_pose("nope", 2.0, 0.0)
	check("unknown job invents no work",
		(idle["offset"] as Vector3) == Vector3.ZERO
		and float(idle["lean"]) == 0.0
		and float(idle["turn"]) == 0.0)
	var bounded := true
	for job in ["farm", "water_brew", "mill", "cook",
			"haul_mine", "guard_hunt"]:
		for i in range(200):
			var pose := CreatureRig.chore_pose(job,
				float(i) * 0.11, 1.3)
			if (pose["offset"] as Vector3).length() > 0.75 \
					or absf(float(pose["lean"])) > 0.45:
				bounded = false
	check("every chore stays at its spot", bounded)
	# Hens peck in bursts, head up most of the cycle, and
	# wander only around their spot.
	var peck_peak := 0.0
	var head_up := 0
	for i in range(200):
		var hen := FarmScene.hen_pose(float(i) * 0.05, 0.0)
		peck_peak = maxf(peck_peak, float(hen["peck"]))
		if float(hen["peck"]) < 0.05:
			head_up += 1
		if (hen["offset"] as Vector3).length() > 0.3:
			head_up = -999
	check("hens peck in bursts, head up most of the time",
		peck_peak > 0.8 and head_up > 100)
	check("farm scene tracks hens and wheel for life",
		scene._hens.size() == scene.farm.hens.size()
		and scene._mill_wheel != null)
	# Banner arrival wired on the farm too (TODO 1): the
	# dawn banner drops in row off, rests exact row on.
	var saved_farm_reduce: bool = \
		SettingsLive.res().reduce_motion
	SettingsLive.res().reduce_motion = false
	var farm_banner = scene._hud.find_child(
		"Banner", true, false)
	var farm_banner_base: float = farm_banner.offset_top
	scene._pending_dawn = DawnBanner.spec(2, [], "Objective: sow")
	scene._fire_dawn()
	check("farm dawn banner drops in, row off",
		farm_banner.visible
		and farm_banner.modulate.a == 0.0
		and farm_banner.offset_top < farm_banner_base)
	scene._hud.dismiss_banner()
	SettingsLive.res().reduce_motion = true
	scene._pending_dawn = DawnBanner.spec(3, [], "Objective: sow")
	scene._fire_dawn()
	check("farm dawn banner rests exact, reduce motion",
		farm_banner.visible
		and farm_banner.modulate.a == 1.0
		and farm_banner.offset_top == farm_banner_base
		and farm_banner.scale == Vector2.ONE)
	SettingsLive.res().reduce_motion = saved_farm_reduce
	scene._hud.dismiss_banner()
	# Sleep report owns the morning (TODO 3): the bar and
	# Menu stayed live behind the night report, so a second
	# Sleep could end another day under it, and Back
	# dismissed the report without firing the dawn banner
	# Morning fires. Doors refuse while it stands; every
	# dismissal fires dawn once; closed is the control.
	var farm_menu_button: Button = null
	var farm_sleep_button: Button = null
	for node in scene.find_children("*", "Button", true, false):
		if node.text == "Menu":
			farm_menu_button = node
		if node.text == "Sleep: new day":
			farm_sleep_button = node
	var crop_before: String = scene._sow_crop
	var farm_day_before: int = scene.farm.clock.day
	scene._pending_dawn = DawnBanner.spec(2, [], "Objective: sow")
	scene._show_report("Night report, day 2")
	scene._sow_button.pressed.emit()
	scene._kitchen_button.pressed.emit()
	farm_menu_button.pressed.emit()
	farm_sleep_button.pressed.emit()
	check("night report refuses farm doors and second sleep",
		scene._sow_crop == crop_before
		and not scene._recipe_panel.visible
		and not scene._menu_panel.visible
		and scene.farm.clock.day == farm_day_before
		and scene._report_panel.visible)
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("farm Back dismisses report and fires dawn",
		not scene._report_panel.visible
		and scene._pending_dawn.is_empty()
		and farm_banner.visible)
	scene._hud.dismiss_banner()
	farm_menu_button.pressed.emit()
	check("farm doors work again after report, control",
		scene._menu_panel.visible)
	# Landscape eyes: the centered panel ran under the
	# bottom bar and Morning clipped. Its wide rect must
	# end above the bar (720 canvas, bar top 632).
	var farm_wide: Array = scene._report_panel.get_meta(
		"wide_rect", [])
	check("farm report landscape rect clears the bar",
		farm_wide.size() == 8
		and 360.0 + float(farm_wide[7]) <= 620.0
		and 360.0 + float(farm_wide[5]) >= 12.0)
	# Long report at full roster (TODO 3): every bonded,
	# hungry, rested, raided, respawned, and woke line
	# lands in one label, so a full house overflows the
	# panel and the tail (raids, wakes) clipped unseen
	# with no way to reach it. The words scroll inside
	# the panel, Morning stays put below them, a short
	# report needs no scroll, and each morning starts
	# back at the top.
	var long_lines: Array = ["Night report, day 9"]
	for i in 24:
		long_lines.append(
			"Creature %d went hungry. Slower until fed." % i)
	long_lines.append("The sawmill was raided.")
	scene._show_report("\n".join(long_lines))
	await process_frame
	await process_frame
	var farm_scrolls: Array = scene._report_panel.find_children(
		"*", "ScrollContainer", true, false)
	var farm_scroll: ScrollContainer = farm_scrolls[0] \
		if not farm_scrolls.is_empty() else null
	var farm_bar: VScrollBar = farm_scroll.get_v_scroll_bar() \
		if farm_scroll != null else null
	check("farm long night report scrolls to its tail",
		farm_scroll != null
		and farm_bar != null
		and farm_bar.max_value > farm_bar.page
		and scene._report_label.size.y > farm_scroll.size.y
		and farm_scroll.scroll_vertical == 0)
	if farm_scroll != null:
		farm_scroll.scroll_vertical = int(farm_bar.max_value)
	scene._show_report("Night report, day 10")
	await process_frame
	await process_frame
	check("farm short night report needs no scroll, top reset",
		farm_scroll != null
		and farm_bar.max_value <= farm_bar.page
		and farm_scroll.scroll_vertical == 0)
	scene._report_panel.visible = false
	scene._menu_panel.visible = false
	# Put creatures to work keeps one marching (TODO 8):
	# a knocked out squad creature does not march, so it
	# cannot be the one kept back while the only awake
	# creature is sent to a chore and nobody can Fight.
	var gs_work = root.get_node_or_null("GameState")
	if gs_work != null:
		gs_work.new_game(7)
		scene.farm = gs_work.homestead
		var second: Dictionary = gs_work.roster()[0].duplicate(true)
		second["id"] = "work_second"
		gs_work.roster().append(second)
		scene._assign_demo_workers()
		check("work button keeps one awake marching, control",
			gs_work.expedition.marching_squad().size() == 1
			and gs_work.homestead.workers.size() == 1)
		scene._assign_demo_workers()
		gs_work.roster()[1]["ko_days"] = 1
		scene._assign_demo_workers()
		check("work button never strands the march on a KO",
			gs_work.expedition.marching_squad().size() == 1
			and gs_work.homestead.workers.is_empty()
			and String(scene._message).contains("Nobody free"))
		gs_work.roster()[1]["ko_days"] = 0
		for creature in gs_work.roster():
			gs_work.assign_to_squad(String(creature["id"]))
		DirAccess.remove_absolute(gs_work.SAVE_PATH)
		gs_work.empire_live = false
	scene.queue_free()
	await process_frame


	# Tireless truth (DESIGN): eats every other day. A rested
	# day spends no meal, gains no bond, and is not hunger; a
	# hungry Tireless creature stays due instead of resting.
	var tireless_kitchen = Homestead.new(42)
	tireless_kitchen.inventory["bread"] = 3
	var tireless_one := {"id": "t_one", "dominant": "shell",
		"bond": 0, "trait": "tireless"}
	var day1: Dictionary = tireless_kitchen.feed_day([tireless_one])
	check("tireless eats on its due day",
		day1["fed"] == ["t_one"] and tireless_kitchen.count("bread") == 2
		and int(tireless_one["bond"]) == 1)
	var day2: Dictionary = tireless_kitchen.feed_day([tireless_one])
	check("tireless rests the next day, no meal, no bond, not hungry",
		day2["rested"] == ["t_one"] and day2["fed"].is_empty()
		and day2["hungry"].is_empty()
		and tireless_kitchen.count("bread") == 2
		and int(tireless_one["bond"]) == 1
		and not bool(tireless_one["hungry"]))
	var day3: Dictionary = tireless_kitchen.feed_day([tireless_one])
	check("tireless is due again after resting",
		day3["fed"] == ["t_one"] and tireless_kitchen.count("bread") == 1)
	var starved_kitchen = Homestead.new(42)
	var starved_one := {"id": "t_two", "dominant": "shell",
		"bond": 0, "trait": "tireless"}
	var starved_day: Dictionary = starved_kitchen.feed_day([starved_one])
	starved_kitchen.inventory["bread"] = 1
	var recovery_day: Dictionary = starved_kitchen.feed_day([starved_one])
	check("hungry tireless stays due, does not rest empty",
		starved_day["hungry"] == ["t_two"]
		and recovery_day["fed"] == ["t_two"]
		and recovery_day["rested"].is_empty())
	# A rested Tireless creature frees its meal for the next mouth.
	var shared_kitchen = Homestead.new(42)
	shared_kitchen.inventory["bread"] = 1
	var resting := {"id": "t_three", "dominant": "shell", "bond": 0,
		"trait": "tireless", "meal_rest": true}
	var hungry_kin := {"id": "t_kin", "dominant": "gale", "bond": 0}
	var shared_day: Dictionary = shared_kitchen.feed_day(
		[resting, hungry_kin])
	check("rested tireless frees the meal for another creature",
		shared_day["rested"] == ["t_three"]
		and shared_day["fed"] == ["t_kin"]
		and shared_day["hungry"].is_empty())

	# Chatter: quiet longer than a bubble lives, one voice
	# at a time, never the same twice running with company.
	var chat_rng := RandomNumberGenerator.new()
	chat_rng.seed = 99
	var gaps_ok := true
	for i in range(200):
		var g := Chatter.gap(chat_rng)
		if g < Chatter.GAP_MIN or g > Chatter.GAP_MAX \
				or g <= TalkBubble.LIFE_SEC:
			gaps_ok = false
	check("chatter gaps bounded past bubble life", gaps_ok)
	var picks_ok := true
	var last := -1
	for i in range(200):
		var who := Chatter.pick(6, last, chat_rng)
		if who < 0 or who >= 6 or who == last:
			picks_ok = false
		last = who
	check("chatter never repeats a speaker with company",
		picks_ok)
	check("chatter silent with nobody there",
		Chatter.pick(0, -1, chat_rng) == -1)
	check("lone worker may mutter to itself",
		Chatter.pick(1, 0, chat_rng) == 0)
	var kinds_ok := true
	for i in range(200):
		var content: Dictionary = \
			TalkBubble.roll_content(chat_rng)
		if not TalkBubble.WEIGHTS.has(content["kind"]) \
				or String(content["text"]).is_empty():
			kinds_ok = false
	check("bubble content always a known kind with text",
		kinds_ok)
	# Reduce motion rests the bubble pop at full size
	# from frame one; row off keeps the overshoot pop
	# (positive control), junk clock rests too.
	check("reduce motion rests bubble pop",
		TalkBubble.pop_scale(0.0, true) == 1.0
		and TalkBubble.pop_scale(
			TalkBubble.POP_SEC * 0.5, true) == 1.0
		and TalkBubble.pop_scale(NAN, false) == 1.0)
	check("bubble pop overshoots with row off",
		TalkBubble.pop_scale(0.0, false) < 0.3
		and TalkBubble.pop_scale(
			TalkBubble.POP_SEC * 0.75, false) > 1.0
		and TalkBubble.pop_scale(
			TalkBubble.POP_SEC, false) == 1.0)

	# Farm ambience: sound means real work. The oven crackles
	# only while it cooks, the mill creaks only while grain
	# waits, hens cluck only while hens exist, and most of
	# the schedule is silence under play.
	var amb_kinds := {}
	var amb_silent := 0
	for step in range(64):
		var note := Ambience.farm_note(step, true, true, 3)
		if note.is_empty():
			amb_silent += 1
		else:
			amb_kinds[String(note["kind"])] = true
	check("busy farm sounds cluck, crackle and creak",
		amb_kinds.has("cluck") and amb_kinds.has("crackle")
		and amb_kinds.has("creak"))
	check("most farm ambience steps are silence",
		amb_silent > 32)
	var idle_lies := false
	for step in range(64):
		var note := Ambience.farm_note(step, false, false, 0)
		if not note.is_empty():
			idle_lies = true
	check("idle farm with no hens is silent", not idle_lies)
	var oven_lies := false
	var mill_lies := false
	for step in range(64):
		var no_oven := Ambience.farm_note(step, false, true, 3)
		if String(no_oven.get("kind", "")) == "crackle":
			oven_lies = true
		var no_mill := Ambience.farm_note(step, true, false, 3)
		if String(no_mill.get("kind", "")) == "creak":
			mill_lies = true
	check("no crackle without cooking, no creak without grain",
		not oven_lies and not mill_lies)
	check("farm ambience is deterministic and junk-safe",
		Ambience.farm_note(9, true, true, 3)
			== Ambience.farm_note(9, true, true, 3)
		and Ambience.farm_note(-1, true, true, 3).is_empty())
	var amb_quiet := true
	for step in range(64):
		var note := Ambience.farm_note(step, true, true, 3)
		if not note.is_empty() \
				and float(note["volume_db"]) > -20.0:
			amb_quiet = false
	check("farm ambience sits under play", amb_quiet)

	# Knocked out for a day: no fresh post, no work from a kept
	# post, work resumes on waking. Assignment is the post, KO
	# is the state; neither may impersonate the other.
	var ko_farm = Homestead.new(42)
	ko_farm.inventory["wheat"] = 10
	var ko_gale := {"id": "ko_gale", "name": "Squall Jay",
		"dominant": "gale", "second": "", "tier": 1, "ko_days": 1}
	check("knocked out creature takes no fresh post",
		not ko_farm.assign_worker(ko_gale)
		and ko_farm.workers.is_empty()
		and String(ko_gale.get("assignment", "squad")) == "squad")
	ko_gale["assignment"] = "working"
	ko_gale["assigned_job"] = "mill"
	check("knocked out post-holder rejoins its post on restore",
		ko_farm.assign_worker(ko_gale, "mill")
		and ko_farm.workers.size() == 1)
	ko_farm.advance(120.0)
	check("knocked out worker does no work",
		ko_farm.station_queue("mill") == 0)
	ko_gale["ko_days"] = 0
	ko_farm.advance(60.0)
	check("woken worker works again",
		ko_farm.station_queue("mill") > 0)

	# Station workers keep the pantry theirs (TODO 8): a
	# Kiln or Gale refills its station as it drains, it
	# does not spend the whole pantry into a multi-day
	# queue the player cannot take back. Throughput is
	# the station's either way: 12 bakes, 24 mills a day.
	var queue_farm = Homestead.new(42)
	queue_farm.inventory["flour"] = 40
	queue_farm.assign_worker({"id": "q_kiln", "name": "Ember Boar",
		"dominant": "kiln", "second": "", "tier": 1})
	queue_farm.advance(720.0)
	check("kiln bakes a full day without locking the pantry",
		queue_farm.count("bread") == 12
		and queue_farm.station_queue("oven") <= 2
		and queue_farm.count("flour") >= 25)
	var mill_farm = Homestead.new(42)
	mill_farm.inventory["wheat"] = 40
	mill_farm.assign_worker({"id": "q_gale", "name": "Squall Jay",
		"dominant": "gale", "second": "", "tier": 1})
	mill_farm.advance(720.0)
	check("gale mills a full day without locking the pantry",
		mill_farm.count("flour") == 24
		and mill_farm.station_queue("mill") <= 2
		and mill_farm.count("wheat") >= 10)

	# Stations are the named mill and oven (TODO 8): a
	# mangled record naming an invented station, junk and
	# mill work in the oven queue, and progress past the
	# bake must not crash the kitchen or bake for free.
	# The honest bread in that queue still stands.
	var named_farm = Homestead.new(42)
	named_farm.stations = {
		"evil": {"queue": ["bread"], "progress": 0.0},
		"oven": {"queue": ["junk", "flour", "bread"],
			"progress": 9999.0},
	}
	check("stations are the named mill and oven only",
		named_farm.station_queue("oven") == 1
		and named_farm.station_queue("mill") == 0
		and not named_farm.stations.has("evil")
		and float(named_farm.stations["oven"]["progress"]) == 0.0)
	var honest_farm = Homestead.new(42)
	honest_farm.stations["oven"] = {"queue": ["bread"],
		"progress": 30.0}
	honest_farm.advance(30.0)
	check("honest station work still finishes, control",
		honest_farm.count("bread") == 1
		and honest_farm.station_queue("oven") == 0)

	# Plots are the sixteen named plots (TODO 8): a
	# mangled record with an invented growing crop, a
	# locked plot mid-harvest, junk growth, or the wrong
	# count crashed the plot step or farmed for free.
	# The honest growing wheat still stands.
	var plot_farm = Homestead.new(42)
	# Restated 2026-12-29: plot 1 is starter ground and
	# never locks, so the locked-mid-harvest row stands
	# at plot 4, past the starter four.
	plot_farm.plots = [
		{"state": "growing", "crop": "evil", "growth": 10.0,
			"watered": true, "unlocked": true},
		{"state": "ready", "crop": "wheat", "growth": 720.0,
			"watered": false, "unlocked": false},
		{"state": "growing", "crop": "wheat", "growth": "junk",
			"watered": "yes", "unlocked": true},
		{},
		{"state": "ready", "crop": "wheat", "growth": 720.0,
			"watered": false, "unlocked": false},
	]
	plot_farm.advance(30.0)
	check("plots are the sixteen named plots only",
		plot_farm.plots.size() == Homestead.PLOT_COUNT
		and String(plot_farm.plots[0]["state"]) == "bare"
		and String(plot_farm.plots[1]["state"]) == "ready"
		and bool(plot_farm.plots[1]["unlocked"])
		and String(plot_farm.plots[4]["state"]) == "bare"
		and not bool(plot_farm.plots[4]["unlocked"])
		and String(plot_farm.plots[2]["state"]) == "growing"
		and float(plot_farm.plots[2]["growth"]) == 15.0)
	var crop_farm = Homestead.new(42)
	crop_farm.plots[0] = {"state": "growing", "crop": "wheat",
		"growth": 700.0, "watered": true, "unlocked": true}
	crop_farm.advance(30.0)
	check("honest crop still ripens, control",
		String(crop_farm.plots[0]["state"]) == "ready")

	# Hens are the four named hens (TODO 8): a mangled
	# record with a timer past laying, missing keys,
	# junk or negative eggs, or a fifth hen (mangled
	# save) laid hundreds of free eggs, crashed collect
	# on the missing key, or subtracted from the pantry.
	# The honest hen near laying still lays.
	var hen_farm = Homestead.new(42)
	hen_farm.hens = [
		{"egg_timer": 99999.0, "eggs_waiting": 9999999},
		{},
		{"egg_timer": "junk", "eggs_waiting": -5},
		{"egg_timer": 230.0, "eggs_waiting": 2},
		{"egg_timer": 0.0, "eggs_waiting": 50},
	]
	hen_farm.advance(30.0)
	check("hens are the four named hens only",
		hen_farm.hens.size() == Homestead.HEN_COUNT
		and float(hen_farm.hens[0]["egg_timer"]) == 30.0
		and int(hen_farm.hens[0]["eggs_waiting"]) == 3
		and float(hen_farm.hens[1]["egg_timer"]) == 30.0
		and int(hen_farm.hens[1]["eggs_waiting"]) == 0
		and float(hen_farm.hens[2]["egg_timer"]) == 30.0
		and int(hen_farm.hens[2]["eggs_waiting"]) == 0
		and float(hen_farm.hens[3]["egg_timer"]) == 20.0
		and int(hen_farm.hens[3]["eggs_waiting"]) == 3)
	var lay_farm = Homestead.new(42)
	lay_farm.hens[0] = {"egg_timer": 230.0, "eggs_waiting": 0}
	lay_farm.advance(30.0)
	check("honest hen still lays, control",
		lay_farm.collect_eggs() == 1
		and lay_farm.count("egg") == 1)

	# Eggs waiting are earned too (TODO 8): a hen lays
	# three a day, but the heal clamped waiting eggs to
	# the pantry range, so a day 1 record naming a
	# million waiting (mangled save) collected a pantry
	# nobody laid. Waiting stands at most at three a
	# day for every day lived; a day 20 hen honestly
	# holding fifty uncollected stands as control.
	var eggday_farm = Homestead.new(42)
	eggday_farm.hens[0]["eggs_waiting"] = 9999999
	var eggday_collected: int = eggday_farm.collect_eggs()
	var eggold_farm = Homestead.new(42)
	eggold_farm.clock.day = 20
	eggold_farm.hens[0]["eggs_waiting"] = 50
	check("eggs waiting stand at three a day laid",
		eggday_collected == 3
		and eggold_farm.collect_eggs() == 50)

	# One day across the empire: Wait an hour at dusk
	# crossed dawn on the farm alone, so farm day ran
	# ahead of map day forever and crops, hens, and
	# workers ran a day nobody ate through. Waiting
	# settles at evening; Sleep owns the night. A
	# morning wait still passes its full hour, control.
	var dusk_farm = Homestead.new(42)
	dusk_farm.clock.seconds_into_day = 700.0
	var dusk_full: bool = dusk_farm.wait_hour()
	check("wait at dusk settles at evening, same day",
		not dusk_full and dusk_farm.clock.day == 1
		and dusk_farm.clock.seconds_into_day < 720.0)
	var morn_farm = Homestead.new(42)
	check("morning wait passes its hour, control",
		morn_farm.wait_hour()
		and morn_farm.clock.seconds_into_day == 30.0
		and morn_farm.clock.day == 1)


	# Starter plots never lock (2026-12-29 watchdog):
	# the first four plots stand unlocked from Minute 1
	# and clearing only ever unlocks, so a record naming
	# them locked (mangled save) charged wood for ground
	# already yours and refused the first till. Starter
	# ground stands open; a cleared fifth plot stands
	# open and a locked sixth stands locked as controls.
	var starter_farm = Homestead.new(42)
	for i in range(4):
		starter_farm.plots[i]["unlocked"] = false
	starter_farm.plots[4]["unlocked"] = true
	starter_farm.heal_plots()
	check("starter plots never lock",
		bool(starter_farm.plots[0]["unlocked"])
		and bool(starter_farm.plots[3]["unlocked"])
		and starter_farm.till(0)
		and bool(starter_farm.plots[4]["unlocked"])
		and not bool(starter_farm.plots[5]["unlocked"]))

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
