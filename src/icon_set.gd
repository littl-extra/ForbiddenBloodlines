extends RefCounted
## One painted icon language for every scene (art channel,
## 2026-12-25). The 88 shipped icons were roster-only; this
## table wires them into battle orders, the lab preview,
## gambit chips, map nodes and resources, and farm doors
## and stations. Pure mapping first: every id the core can
## name resolves to a shipped icon, junk falls back to the
## slot or family generic, never to a missing file. Icons
## sit beside plain words, never replace them: a new player
## reads the word, a returning player reads the picture.
## Palette law holds: icons are heraldry at button size,
## gold and indigo carry the chrome.

const DIR := "res://assets/icons/"

## The 24 part-specific icons, one per part id.
const PARTS := [
	"ember_lob", "vine_lash", "ram", "rend", "arc_beak",
	"bile_spit", "blast_hop", "rootstride", "burrow",
	"pounce", "wings", "slither", "char_skin", "sap_skin",
	"plating", "blood_scent", "slipstream", "ooze",
	"smoke_veil", "pollen_puff", "upheave", "mark",
	"tailwind", "siphon",
]
const SLOTS := ["head", "limbs", "hide", "tail"]

## Battle orders and gambit actions share one table, so a
## gambit chip and the button it fires wear the same face.
## Head and tail resolve part-specific at the call site.
const ACTIONS := {
	"head": "icon_part_head",
	"tail": "icon_part_tail",
	"net": "icon_action_net",
	"keep": "icon_ui_keep",
	"wait": "icon_action_wait",
	"retreat": "icon_action_retreat",
	"advance": "icon_action_advance",
	"hold": "icon_action_hold",
	"take_ground": "icon_action_take_ground",
	"auto": "icon_ui_auto",
	"gambits": "icon_manual_gambit",
}

## Every gambit condition the core can name. Status
## conditions wear their status icon, body conditions wear
## the stat they judge, ground wears the ground icon.
const CONDITIONS := {
	"always_nearest": "icon_action_advance",
	"foe_weakest": "icon_stat_hp",
	"stunned_keep_foe": "icon_status_stun",
	"foe_stunned": "icon_status_stun",
	"foe_weak_to_head": "icon_part_head",
	"ally_under_half": "icon_stat_hp",
	"foe_poisoned": "icon_status_poison",
	"foe_burning": "icon_status_burn",
	"foe_rooted": "icon_status_root",
	"foe_poised": "icon_stat_poise",
	"ally_under_quarter": "icon_stat_hp",
	"self_under_half": "icon_stat_hp",
	"foe_adjacent": "icon_action_advance",
	"high_ground_in_reach": "icon_action_take_ground",
	"foe_marked": "icon_status_mark",
	"foe_bleeding": "icon_status_bleed",
	"foe_strong_vs_me": "icon_stat_power",
	"self_poised": "icon_stat_poise",
	"ally_stunned": "icon_status_stun",
	"foe_on_high_ground": "icon_action_take_ground",
	"ally_ko_risk": "icon_stat_poise",
	"foe_unmarked": "icon_status_mark",
	"foe_unpoisoned": "icon_status_poison",
	"ally_statused": "icon_status_shock",
	"keep_foe_poised": "icon_stat_poise",
	"keep_foe_healthy": "icon_stat_hp",
	"no_nets_left": "icon_res_net",
	"rare_trait_foe": "icon_ui_objective",
	"foe_on_fire_tile": "icon_status_burn",
	"foe_in_briar": "icon_status_root",
	"ally_next_turn_soon": "icon_stat_speed",
	"foe_next_turn_soon": "icon_stat_speed",
	"self_on_fire_tile": "icon_status_burn",
	"foe_is_warlord": "icon_node_stronghold",
	"only_keep_left": "icon_ui_keep",
	"foes_outnumber_us": "icon_ui_fight",
	"ally_count_down": "icon_status_ko",
}

## Worker jobs as the core names them, plus the plain
## station words the farm doors use.
const JOBS := {
	"cook": "icon_job_oven",
	"farm": "icon_job_till",
	"haul_mine": "icon_job_haul",
	"guard_hunt": "icon_job_guard",
	"mill": "icon_job_mill",
	"water_brew": "icon_job_water",
	"till": "icon_job_till",
	"water": "icon_job_water",
	"oven": "icon_job_oven",
	"guard": "icon_job_guard",
	"hunt": "icon_job_hunt",
	"haul": "icon_job_haul",
	"coop": "icon_meal_egg",
}

const NODES := {
	"den": "icon_node_den",
	"farmstead": "icon_node_farmstead",
	"homestead": "icon_node_homestead",
	"sawmill": "icon_node_sawmill",
	"mine": "icon_node_mine",
	"stronghold": "icon_node_stronghold",
	"spire": "icon_node_spire",
}

const RESOURCES := {
	"wood": "icon_res_wood",
	"stone": "icon_res_stone",
	"fiber": "icon_res_fiber",
	"net": "icon_res_net",
	"heirloom_core": "icon_res_heirloom_core",
	"pristine_catalyst": "icon_res_pristine_catalyst",
}

const MEALS := {
	"bread": "icon_meal_bread",
	"omelet": "icon_meal_omelet",
	"roast_meat": "icon_meal_roast",
	"turnip_stew": "icon_meal_stew",
	"ember_pepper_skewer": "icon_meal_skewer",
	"elixir": "icon_meal_elixir",
	"flour": "icon_meal_flour",
	"egg": "icon_meal_egg",
	"wheat": "icon_meal_wheat",
	"raw_meat": "icon_meal_raw_meat",
}

## Every inventory id core tables can name. Crops and seeds
## wear their own painted item; meals/resources keep theirs.
const ITEMS := {
	"wood": "icon_res_wood", "stone": "icon_res_stone",
	"fiber": "icon_res_fiber", "net": "icon_gear_net_coil",
	"heirloom_core": "icon_relic_heirloom_seal",
	"pristine_catalyst": "icon_relic_catalyst_seal",
	"wheat": "icon_meal_wheat", "wheat_seed": "icon_item_wheat_seed",
	"turnip": "icon_item_turnip", "turnip_seed": "icon_item_turnip_seed",
	"ember_pepper": "icon_item_ember_pepper",
	"ember_pepper_seed": "icon_item_ember_pepper_seed",
	"flour": "icon_meal_flour", "egg": "icon_meal_egg",
	"raw_meat": "icon_meal_raw_meat", "bread": "icon_meal_bread",
	"omelet": "icon_meal_omelet", "roast_meat": "icon_meal_roast",
	"turnip_stew": "icon_meal_stew",
	"ember_pepper_skewer": "icon_meal_skewer",
	"elixir": "icon_meal_elixir",
}

## Presentation tools for existing jobs and chores. No tool
## inventory or stats: the face names work already in core.
const TOOLS := {
	"hoe": "icon_tool_hoe", "till": "icon_tool_hoe",
	"watering_can": "icon_tool_watering_can",
	"water": "icon_tool_watering_can",
	"axe": "icon_tool_axe", "pickaxe": "icon_tool_pickaxe",
	"harvest_basket": "icon_tool_harvest_basket",
	"ladle": "icon_tool_ladle", "cook": "icon_tool_ladle",
}

## Avatar gear and manuals as presentation faces for existing
## avatar, gambit, farm, and plot truth. No gear core invented.
const GEAR := {
	"cloak": "icon_gear_cloak", "satchel": "icon_gear_satchel",
	"boots": "icon_gear_boots", "gloves": "icon_gear_gloves",
	"net_coil": "icon_gear_net_coil",
	"gambit_manual": "icon_manual_gambit",
	"farm_manual": "icon_manual_farm",
	"egg_basket": "icon_item_egg_basket",
	"sprout": "icon_plot_sprout",
	"ready_sheaf": "icon_plot_ready_sheaf",
	"locked_sign": "icon_plot_locked_sign",
}

## Your own faces, never borrowed creature parts
## (Micheal, 2026-12-26: Strike wore the ember dragon
## head and stopped there). Strike is your ember spear,
## Club your wooden club, Net the coil you throw, face
## the ranger cloak. Human weapons for the human.
const AVATAR := {
	"strike": "icon_avatar_strike",
	"club": "icon_avatar_club",
	"net": "icon_gear_net_coil",
	"face": "icon_gear_cloak",
}

const GENERIC := "icon_ui_objective"

static var _cache: Dictionary = {}


## Part icon by part id; an unknown part wears its slot
## generic, an unknown slot wears the objective generic.
static func part_icon(part_id: String, slot: String = "") -> String:
	if part_id in PARTS:
		return "icon_part_" + part_id
	if slot in SLOTS:
		return "icon_part_" + slot
	return GENERIC


## Face for a battle unit in the CT strip and cards.
## You wear the ranger cloak, your real painted face,
## never a creature head borrowed from kiln parts.
## Creatures wear their own head part.
static func unit_icon(u: Dictionary) -> String:
	if bool(u.get("player_avatar", false)):
		return avatar_icon("face")
	var parts: Dictionary = u.get("parts", {})
	return part_icon(String(parts.get("head", "")), "head")


static func avatar_icon(verb: String) -> String:
	return String(AVATAR.get(verb, AVATAR["face"]))


static func action_icon(action_id: String) -> String:
	return String(ACTIONS.get(action_id, GENERIC))


static func condition_icon(condition_id: String) -> String:
	return String(CONDITIONS.get(condition_id, "icon_ui_gambit"))


static func job_icon(job_id: String) -> String:
	return String(JOBS.get(job_id, GENERIC))


static func node_icon(kind: String) -> String:
	return String(NODES.get(kind, GENERIC))


static func resource_icon(resource_id: String) -> String:
	return String(RESOURCES.get(resource_id, GENERIC))


static func meal_icon(meal_id: String) -> String:
	return String(MEALS.get(meal_id, GENERIC))


static func item_icon(item_id: String) -> String:
	return String(ITEMS.get(item_id, GENERIC))


static func tool_icon(tool_id: String) -> String:
	return String(TOOLS.get(tool_id, GENERIC))


static func gear_icon(gear_id: String) -> String:
	return String(GEAR.get(gear_id, GENERIC))


static func path(icon_name: String) -> String:
	return DIR + icon_name + ".webp"


## Phone-size texture, cached per icon and size. The
## shipped masters are 256; buttons wear 34 to 44, chips
## 40, so one resize at first use beats expand_icon
## stretching a master across a text button.
static func texture(icon_name: String, px: int = 40) -> Texture2D:
	var key := "%s@%d" % [icon_name, px]
	if _cache.has(key):
		return _cache[key]
	# Imported texture load, never load_from_file on
	# res://: that path dies in exported builds.
	var source := load(path(icon_name)) as Texture2D
	if source == null:
		source = load(path(GENERIC)) as Texture2D
	if source == null:
		return null
	var img := source.get_image()
	if img == null:
		return null
	img = img.duplicate() as Image
	img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Put an icon on a text button without moving its words:
## icon left, text stays, alignment stays centered as a
## pair. Tight trims content margins for narrow bar
## slots so face plus words fit the declared rect and
## the button never grows past it. Idempotent; safe to
## call on every refresh.
static func on_button(button: Button, icon_name: String,
		px: int = 36, tight: bool = false) -> void:
	if button == null:
		return
	button.icon = texture(icon_name, px)
	button.expand_icon = false
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("h_separation", 6)
	if tight:
		for state in ["normal", "hover", "pressed", "focus",
				"disabled"]:
			var box := button.get_theme_stylebox(state) \
				as StyleBoxFlat
			if box != null:
				var trimmed := box.duplicate() as StyleBoxFlat
				trimmed.content_margin_left = 4
				trimmed.content_margin_right = 4
				trimmed.content_margin_top = 2
				trimmed.content_margin_bottom = 2
				button.add_theme_stylebox_override(state, trimmed)


## A small icon-plus-words chip for socket rows and the
## resource bar. Returns an HBox the caller places; the
## label rides along so tests and refresh can find it.
static func chip(icon_name: String, text: String,
		px: int = 40, font: int = 24) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rect := TextureRect.new()
	rect.name = "ChipIcon"
	rect.texture = texture(icon_name, px)
	rect.custom_minimum_size = Vector2(px, px)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rect)
	var label := Label.new()
	label.name = "ChipLabel"
	label.text = text
	label.add_theme_font_size_override("font_size", font)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box
