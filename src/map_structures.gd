extends RefCounted
## Map structures, readable silhouettes, honest fog
## (Micheal, 2026-12-25). Each node kind wears its own
## shape inside one hex: house, barn and silo, saw
## disc and logs, mine mouth in rock, twin-tower
## stronghold, crystal spire, burrow den, glinting
## cache chest. Indigo Dawn roles, claimed gold,
## raided rose, locked spire dim until both
## strongholds fall. Presentation only: which nodes
## exist, who holds them, and what is explored stays
## core truth in src/expedition.gd.
##
## Fog law, pinned: a structure shows only where the
## hex is explored or the node is claimed and so
## known. Unexplored unclaimed ground shows nothing,
## never a silhouette through mist. Caches glint only
## on explored hexes, same as core already pays them.

const Palette = preload("res://src/palette.gd")

const KINDS := ["homestead", "farmstead", "sawmill",
	"mine", "stronghold", "spire", "den", "cache"]


## The fog gate, pure. Claimed means known: your own
## places never hide from you. Everything else waits
## for explored ground.
static func structure_shown(node: Dictionary,
		explored: bool) -> bool:
	if node.is_empty():
		return false
	return explored or bool(node.get("claimed", false))


static func cache_shown(explored: bool,
		taken: bool) -> bool:
	return explored and not taken


## The one fog exception, locked in PROGRESSION:
## destination always visible, Spire on every
## horizon. The painted plate Spire sits behind the
## fog field in the live frame (eyes 2026-12-27), so
## the horizon read is a gated silhouette, east at
## screen right where the road runs. It carries no
## name, icon, state, defender, or ground: those
## wait for explored hexes like everything else.
## Once its ground is explored the real structure
## stands and the silhouette leaves; panning east
## past it hides it rather than pointing backwards.
static func horizon_shown(node: Dictionary,
		explored: bool, past_spire: bool) -> bool:
	return String(node.get("kind", "")) == "spire" \
		and not explored and not past_spire


## Sealed horizon dim in mist, open horizon bright:
## same read as the crystal role color, at distance.
static func horizon_tint(spire_unlocked: bool) -> Color:
	return Color(1.0, 0.98, 1.0, 0.78) if spire_unlocked \
		else Color(0.46, 0.48, 0.62, 0.40)


## Plain state words under a node name, pure. An empty
## den and a sealed Spire used to read only as a missing
## defender and a dim crystal while name and icon stood
## unchanged; the map says it now, earn source named.
## Stocked, open, and every other node carry no line.
static func state_line(node: Dictionary,
		spire_unlocked: bool) -> String:
	match String(node.get("kind", "")):
		"den":
			var days := int(node.get("respawn_days", 0))
			if days > 0:
				return "Empty - wild back tomorrow" \
					if days == 1 else \
					"Empty - wild back in %d days" % days
		"spire":
			if not spire_unlocked:
				return "Sealed - claim both strongholds"
	return ""


## Color roles resolve in one place so claimed and
## raided read the same on every kind: gold trim when
## yours, dawn rose banner when raided, dim crystal
## while the Spire gate holds.
static func role_color(role: String, claimed: bool,
		raided: bool, spire_unlocked: bool) -> Color:
	match role:
		"wall":
			return Color(0.85, 0.76, 0.60)
		"wall_dark":
			return Color(0.62, 0.54, 0.42)
		"roof":
			return Palette.INDIGO_STONE
		"roof_warm":
			return Color(0.62, 0.30, 0.22)
		"wood":
			return Color(0.45, 0.33, 0.22)
		"wood_dark":
			return Color(0.34, 0.24, 0.15)
		"stone":
			return Color(0.52, 0.50, 0.46)
		"stone_dark":
			return Color(0.38, 0.37, 0.40)
		"dark":
			return Color(0.13, 0.10, 0.16)
		"glow":
			return Color(1.0, 0.72, 0.32)
		"steel":
			return Color(0.66, 0.72, 0.80)
		"trim":
			if raided:
				return Palette.DAWN_ROSE
			return Palette.BRIGHT_GOLD if claimed \
				else Palette.GOLD
		"banner":
			if raided:
				return Palette.DAWN_ROSE
			return Palette.INDIGO_RAISED if claimed \
				else Color(0.36, 0.30, 0.34)
		"crystal":
			return Color(0.72, 0.68, 0.98) \
				if spire_unlocked \
				else Color(0.36, 0.36, 0.48)
		"earth":
			return Palette.CLIFF_EARTH
		"moss":
			return Palette.MEADOW
		"hay":
			return Color(0.78, 0.64, 0.32)
		"leaf":
			return Palette.CANOPY
	return Color.WHITE


static func _p(name: String, purpose: String, kind: String,
		pos: Vector3, size: Vector3, role: String,
		rot := Vector3.ZERO, emission := 0.0) -> Dictionary:
	return {"name": name, "purpose": purpose, "kind": kind,
		"pos": pos, "size": size, "role": role,
		"rot": rot, "emission": emission}


## Silhouette table per kind, offsets from hex center,
## footprint inside the 0.56 hex radius. Height is
## identity: spire tallest, den lowest, stronghold
## widest. Tests pin all three so kinds cannot drift
## back into one box with a cone.
## Ground apron every landmark stands on: packed earth
## or stone disc inside the hex, so a structure sits
## in its place instead of floating on terrain color.
static func _apron(role: String) -> Dictionary:
	return _p("ground_apron",
		"packed ground apron roots the landmark",
		"cyl", Vector3(0, 0.03, 0),
		Vector3(1.06, 0.06, 1.06), role)


static func pieces(kind: String) -> Array:
	var out: Array = []
	match kind:
		"homestead":
			out.append(_apron("earth"))
			out.append(_p("house_body",
				"cream house is home ground", "box",
				Vector3(0, 0.34, 0),
				Vector3(0.72, 0.68, 0.62), "wall"))
			out.append(_p("house_roof",
				"indigo roof caps the house", "cone",
				Vector3(0, 0.92, 0),
				Vector3(1.02, 0.52, 0.88), "roof"))
			out.append(_p("house_chimney",
				"chimney says the hearth is lit", "box",
				Vector3(-0.22, 1.05, -0.10),
				Vector3(0.16, 0.42, 0.16), "stone_dark"))
			out.append(_p("house_window",
				"warm window faces the road", "box",
				Vector3(0.16, 0.38, 0.33),
				Vector3(0.20, 0.24, 0.05), "glow",
				Vector3.ZERO, 1.5))
			out.append(_p("house_door",
				"door faces the road home", "box",
				Vector3(-0.16, 0.28, 0.33),
				Vector3(0.20, 0.44, 0.05), "wood_dark"))
			out.append(_p("house_banner",
				"banner marks claimed home ground", "box",
				Vector3(0.40, 0.72, 0.18),
				Vector3(0.05, 0.44, 0.26), "banner"))
			for i in range(3):
				out.append(_p("house_path_stone",
					"path stones walk to the door",
					"cyl",
					Vector3(-0.16 + 0.05 * float(i),
						0.07, 0.40 + 0.09 * float(i)),
					Vector3(0.20 - 0.03 * float(i),
						0.05, 0.14), "stone"))
			for sx in [-0.44, 0.44]:
				out.append(_p("house_fence_post",
					"fence post marks the home yard",
					"box", Vector3(sx, 0.22, 0.40),
					Vector3(0.08, 0.44, 0.08), "wood"))
			out.append(_p("house_flower_box",
				"flower box under the warm window",
				"box", Vector3(0.16, 0.22, 0.36),
				Vector3(0.26, 0.10, 0.10), "leaf"))
		"farmstead":
			out.append(_apron("earth"))
			out.append(_p("barn_body",
				"wide barn is a working farmstead", "box",
				Vector3(-0.08, 0.30, 0),
				Vector3(0.78, 0.60, 0.60), "roof_warm"))
			out.append(_p("barn_roof",
				"steep roof sheds weather off hay", "cone",
				Vector3(-0.08, 0.82, 0),
				Vector3(1.02, 0.48, 0.84), "wood_dark"))
			out.append(_p("barn_door",
				"big barn door takes a cart", "box",
				Vector3(-0.08, 0.26, 0.32),
				Vector3(0.34, 0.46, 0.05), "wood_dark"))
			out.append(_p("silo",
				"silo stores the farmstead yield", "cyl",
				Vector3(0.38, 0.52, -0.14),
				Vector3(0.30, 1.04, 0.30), "stone"))
			out.append(_p("silo_cap",
				"silo cap keeps grain dry", "cone",
				Vector3(0.38, 1.16, -0.14),
				Vector3(0.40, 0.26, 0.40), "trim"))
			out.append(_p("fence_rail",
				"fence rail pens the farmyard", "box",
				Vector3(0.05, 0.20, 0.44),
				Vector3(0.85, 0.07, 0.07), "wood"))
			for sx in [-0.42, 0.42]:
				out.append(_p("fence_post",
					"fence post holds the farmyard rail",
					"box", Vector3(sx, 0.20, 0.44),
					Vector3(0.08, 0.40, 0.08), "wood_dark"))
			out.append(_p("hay_bale",
				"hay bale waits by the barn door",
				"cyl", Vector3(0.34, 0.17, 0.34),
				Vector3(0.34, 0.30, 0.34), "hay",
				Vector3(90, 0, 0)))
			out.append(_p("hay_bale_small",
				"small hay bale stacks the harvest",
				"cyl", Vector3(-0.44, 0.13, 0.30),
				Vector3(0.26, 0.24, 0.26), "hay",
				Vector3(90, 0, 20)))
		"sawmill":
			out.append(_apron("earth"))
			out.append(_p("mill_shed",
				"open shed houses the saw", "box",
				Vector3(-0.12, 0.32, -0.08),
				Vector3(0.66, 0.64, 0.58), "wood"))
			out.append(_p("mill_roof",
				"lean roof keeps the blade dry", "box",
				Vector3(-0.12, 0.72, -0.08),
				Vector3(0.82, 0.10, 0.74), "roof",
				Vector3(0, 0, 7)))
			out.append(_p("saw_disc",
				"steel saw disc names the sawmill", "cyl",
				Vector3(0.30, 0.48, 0.22),
				Vector3(0.62, 0.06, 0.62), "steel",
				Vector3(90, 0, 0)))
			out.append(_p("saw_hub",
				"gold hub is the saw axle", "sphere",
				Vector3(0.30, 0.48, 0.27),
				Vector3(0.16, 0.16, 0.16), "trim"))
			for i in range(3):
				out.append(_p("log_stack",
					"stacked logs are what the mill eats",
					"cyl",
					Vector3(-0.34 + 0.20 * float(i % 2),
						0.13 + 0.20 * float(i / 2),
						0.36),
					Vector3(0.19, 0.62, 0.19), "wood",
					Vector3(0, 0, 90)))
			for i in range(3):
				out.append(_p("plank_stack",
					"cut planks stack beside the saw",
					"box",
					Vector3(0.38, 0.10 + 0.09 * float(i),
						-0.30),
					Vector3(0.44, 0.07, 0.20), "wood"))
			out.append(_p("saw_frame_post",
				"frame post carries the saw disc",
				"box", Vector3(0.30, 0.24, 0.16),
				Vector3(0.09, 0.48, 0.09), "wood_dark"))
		"mine":
			out.append(_apron("stone_dark"))
			out.append(_p("mine_rock",
				"rock face is the mine hill", "cone",
				Vector3(0, 0.52, -0.06),
				Vector3(1.05, 1.04, 0.95), "stone_dark"))
			out.append(_p("mine_mouth",
				"dark mouth is the shaft entrance", "box",
				Vector3(0, 0.30, 0.34),
				Vector3(0.40, 0.52, 0.10), "dark"))
			out.append(_p("mine_frame_top",
				"timber frame holds the shaft mouth", "box",
				Vector3(0, 0.60, 0.38),
				Vector3(0.56, 0.12, 0.10), "wood_dark"))
			for sx in [-0.26, 0.26]:
				out.append(_p("mine_frame_post",
					"timber post props the shaft mouth",
					"box", Vector3(sx, 0.30, 0.38),
					Vector3(0.11, 0.60, 0.10), "wood_dark"))
			out.append(_p("mine_cart",
				"ore cart waits on the rails", "box",
				Vector3(0.34, 0.18, 0.42),
				Vector3(0.34, 0.24, 0.26), "wood"))
			out.append(_p("mine_glint",
				"gold glint in the cart is the yield",
				"box", Vector3(0.34, 0.34, 0.42),
				Vector3(0.16, 0.16, 0.16), "trim",
				Vector3(0, 30, 45), 0.7))
			for sx in [-0.14, 0.14]:
				out.append(_p("mine_rail",
					"rail runs from shaft to cart",
					"box", Vector3(0.17 + sx, 0.08, 0.46),
					Vector3(0.05, 0.05, 0.34), "steel"))
			out.append(_p("mine_lantern_post",
				"lantern post lights the shaft mouth",
				"box", Vector3(-0.42, 0.34, 0.36),
				Vector3(0.07, 0.68, 0.07), "wood_dark"))
			out.append(_p("mine_lantern",
				"lantern glow marks the working mine",
				"sphere", Vector3(-0.42, 0.74, 0.36),
				Vector3(0.16, 0.18, 0.16), "glow",
				Vector3.ZERO, 1.6))
		"stronghold":
			out.append(_apron("stone_dark"))
			out.append(_p("keep_wall",
				"keep wall joins the towers", "box",
				Vector3(0, 0.44, -0.10),
				Vector3(0.92, 0.88, 0.55), "stone"))
			for sx in [-0.38, 0.38]:
				out.append(_p("tower",
					"twin towers name the stronghold",
					"cyl", Vector3(sx, 0.62, 0.16),
					Vector3(0.40, 1.24, 0.40), "stone_dark"))
				out.append(_p("tower_cap",
					"indigo cap roofs the tower", "cone",
					Vector3(sx, 1.42, 0.16),
					Vector3(0.54, 0.40, 0.54), "roof"))
			out.append(_p("keep_gate",
				"dark gate is the only way in", "box",
				Vector3(0, 0.30, 0.20),
				Vector3(0.34, 0.58, 0.08), "dark"))
			out.append(_p("keep_banner",
				"banner over the gate shows the holder",
				"box", Vector3(0, 0.92, 0.20),
				Vector3(0.30, 0.44, 0.06), "banner"))
			out.append(_p("keep_banner_diamond",
				"diamond on the banner is the holder mark",
				"box", Vector3(0, 0.92, 0.25),
				Vector3(0.17, 0.17, 0.05), "trim",
				Vector3(0, 0, 45), 0.5))
			for sx in [-0.38, 0.38]:
				out.append(_p("tower_torch",
					"torch glow watches from the tower",
					"sphere", Vector3(sx, 1.10, 0.38),
					Vector3(0.15, 0.17, 0.15), "glow",
					Vector3.ZERO, 1.5))
			for i in range(4):
				out.append(_p("keep_crenellation",
					"crenellation teeth crown the wall",
					"box",
					Vector3(-0.36 + 0.24 * float(i),
						0.96, 0.14),
					Vector3(0.14, 0.16, 0.12), "stone_dark"))
		"spire":
			out.append(_apron("stone_dark"))
			out.append(_p("spire_base",
				"stone base roots the crystal", "cyl",
				Vector3(0, 0.16, 0),
				Vector3(0.78, 0.32, 0.78), "stone_dark"))
			out.append(_p("spire_crystal",
				"tall crystal is the Astral Spire", "cone",
				Vector3(0, 1.12, 0),
				Vector3(0.62, 1.95, 0.62), "crystal",
				Vector3.ZERO, 0.85))
			out.append(_p("spire_shard",
				"floating shard orbits the spire", "cone",
				Vector3(0.42, 1.30, 0.18),
				Vector3(0.24, 0.62, 0.24), "crystal",
				Vector3(0, 0, 24), 0.85))
			out.append(_p("spire_ring",
				"gold ring marks the gate terms", "cyl",
				Vector3(0, 0.36, 0),
				Vector3(0.92, 0.07, 0.92), "trim",
				Vector3.ZERO, 0.55))
			out.append(_p("spire_shard_small",
				"small shard orbits opposite the first",
				"cone", Vector3(-0.44, 0.92, -0.10),
				Vector3(0.18, 0.44, 0.18), "crystal",
				Vector3(0, 0, -20), 0.85))
			for i in range(4):
				var angle := float(i) * TAU / 4.0 + 0.4
				out.append(_p("spire_rune_stone",
					"rune stone anchors the spire ring",
					"box",
					Vector3(cos(angle) * 0.46, 0.16,
						sin(angle) * 0.46),
					Vector3(0.13, 0.32, 0.13),
					"stone_dark",
					Vector3(0, -angle * 57.3, 0)))
		"den":
			out.append(_apron("earth"))
			out.append(_p("den_mound",
				"low earth mound is the burrow", "sphere",
				Vector3(0, 0.10, -0.05),
				Vector3(0.95, 0.55, 0.85), "earth"))
			out.append(_p("den_mouth",
				"dark burrow mouth faces the road", "sphere",
				Vector3(0, 0.20, 0.34),
				Vector3(0.46, 0.42, 0.24), "dark"))
			for i in range(3):
				out.append(_p("den_thorn",
					"thorns guard the den mouth", "cone",
					Vector3(-0.34 + 0.34 * float(i), 0.34,
						0.30),
					Vector3(0.16, 0.52, 0.16), "moss",
					Vector3(18, 0, -14 + 14 * float(i))))
			out.append(_p("den_bone",
				"bone by the mouth warns of residents",
				"cyl", Vector3(0.36, 0.10, 0.42),
				Vector3(0.09, 0.42, 0.09), "wall",
				Vector3(90, 0, 35)))
			out.append(_p("den_bone_cross",
				"crossed bone doubles the warning",
				"cyl", Vector3(-0.38, 0.09, 0.40),
				Vector3(0.08, 0.36, 0.08), "wall",
				Vector3(90, 0, -30)))
			out.append(_p("den_scratch_rock",
				"scratched rock marks the territory",
				"sphere", Vector3(0.44, 0.14, -0.18),
				Vector3(0.30, 0.26, 0.26), "stone"))
		"cache":
			# Chest at ground truth; the beacon above
			# the trees is src/cache_beacon.gd. The old
			# buried glint cube is gone, not covered.
			out.append(_p("cache_chest",
				"chest body holds the find", "box",
				Vector3(0, 0.17, 0),
				Vector3(0.46, 0.30, 0.36), "wood_dark"))
			out.append(_p("cache_lid",
				"curved lid caps the chest", "cyl",
				Vector3(0, 0.34, 0),
				Vector3(0.36, 0.48, 0.36), "wood",
				Vector3(0, 0, 90)))
			out.append(_p("cache_band",
				"gold band straps the chest shut", "box",
				Vector3(0, 0.24, 0),
				Vector3(0.12, 0.44, 0.40), "trim",
				Vector3.ZERO, 0.5))
			out.append(_p("cache_coins",
				"coin spill glints beside the chest",
				"sphere", Vector3(0.30, 0.06, 0.22),
				Vector3(0.26, 0.10, 0.20), "trim",
				Vector3.ZERO, 0.6))
	return out


## Ownership dressing (Micheal, 2026-12-26:
## farmstead takeover intuitive). The base silhouette
## says what the place is; this layer says whose it
## is. Claimed farmstead: indigo banner with gold
## diamond on a tall pole, two lit lanterns, flower
## boxes, path stones, gold fence trim. Wild held:
## brambles at the door, a broken tilted rail, a dark
## lantern, a torn grey banner. Raided: rose banner,
## dark lantern, broken rail, bramble back. Color
## roles already resolve claimed gold and raided
## rose, so dressing and trim can never disagree.
## Sawmill and mine wear the claimed banner and
## lantern smaller, same language, less ceremony.
static func state_pieces(kind: String, claimed: bool,
		raided: bool) -> Array:
	var out: Array = []
	if kind == "farmstead":
		if claimed and not raided:
			out.append(_p("claim_banner_pole",
				"banner pole announces the new holder",
				"cyl", Vector3(-0.46, 0.72, 0.30),
				Vector3(0.07, 1.44, 0.07), "wood_dark"))
			out.append(_p("claim_banner",
				"indigo banner is your flag over the barn",
				"box", Vector3(-0.31, 1.22, 0.30),
				Vector3(0.30, 0.40, 0.05), "banner"))
			out.append(_p("claim_banner_diamond",
				"gold diamond is the holder mark",
				"box", Vector3(-0.31, 1.22, 0.34),
				Vector3(0.16, 0.16, 0.04), "trim",
				Vector3(0, 0, 45), 0.5))
			for sx in [-0.34, 0.26]:
				out.append(_p("claim_lantern_post",
					"lantern post lights the claimed yard",
					"box", Vector3(sx, 0.34, 0.46),
					Vector3(0.06, 0.68, 0.06),
					"wood_dark"))
				out.append(_p("claim_lantern",
					"lit lantern says somebody lives here now",
					"sphere", Vector3(sx, 0.74, 0.46),
					Vector3(0.15, 0.17, 0.15), "glow",
					Vector3.ZERO, 1.6))
			for sx in [-0.28, 0.12]:
				out.append(_p("claim_flower_box",
					"flower box tends the claimed barn",
					"box", Vector3(sx, 0.10, 0.40),
					Vector3(0.24, 0.12, 0.12), "leaf"))
				out.append(_p("claim_bloom",
					"blooms answer the dawn over the yard",
					"sphere", Vector3(sx, 0.20, 0.40),
					Vector3(0.20, 0.10, 0.10), "trim",
					Vector3.ZERO, 0.35))
			for i in range(3):
				out.append(_p("claim_path_stone",
					"path stones walk to the barn door",
					"cyl",
					Vector3(-0.08, 0.06, 0.42 + 0.02 * i),
					Vector3(0.22 - 0.03 * i, 0.05, 0.13),
					"stone"))
			out.append(_p("claim_fence_trim",
				"gold fence trim mends the farmyard rail",
				"box", Vector3(0.05, 0.30, 0.44),
				Vector3(0.85, 0.05, 0.05), "trim",
				Vector3.ZERO, 0.35))
		else:
			out.append(_p("wild_banner_pole",
				"leaning pole holds the old holder flag",
				"cyl", Vector3(-0.46, 0.56, 0.30),
				Vector3(0.07, 1.12, 0.07), "wood_dark",
				Vector3(0, 0, 7)))
			out.append(_p("wild_banner",
				"torn banner says not yours yet",
				"box", Vector3(-0.36, 0.92, 0.30),
				Vector3(0.22, 0.30, 0.05), "banner",
				Vector3(0, 0, 9)))
			out.append(_p("wild_lantern_post",
				"lantern post stands unlit in the wild yard",
				"box", Vector3(0.26, 0.34, 0.46),
				Vector3(0.06, 0.68, 0.06), "wood_dark"))
			out.append(_p("wild_lantern_dark",
				"dark lantern says nobody tends this place",
				"sphere", Vector3(0.26, 0.74, 0.46),
				Vector3(0.15, 0.17, 0.15), "dark"))
			out.append(_p("wild_broken_rail",
				"broken rail hangs off the farmyard fence",
				"box", Vector3(0.18, 0.12, 0.48),
				Vector3(0.52, 0.06, 0.06), "wood",
				Vector3(0, 0, -14)))
			for i in range(3):
				out.append(_p("wild_bramble",
					"brambles guard the untended barn door",
					"cone",
					Vector3(-0.30 + 0.22 * float(i),
						0.20, 0.42),
					Vector3(0.18, 0.40, 0.18), "moss",
					Vector3(14, 0, -12 + 12 * i)))
	elif kind in ["sawmill", "mine"] and claimed \
			and not raided:
		out.append(_p("claim_banner_pole",
			"banner pole announces the new holder", "cyl",
			Vector3(-0.46, 0.60, 0.30),
			Vector3(0.07, 1.20, 0.07), "wood_dark"))
		out.append(_p("claim_banner",
			"indigo banner is your flag over the works",
			"box", Vector3(-0.33, 1.02, 0.30),
			Vector3(0.26, 0.34, 0.05), "banner"))
		out.append(_p("claim_lantern",
			"lit lantern says the works are tended",
			"sphere", Vector3(0.42, 0.66, 0.40),
			Vector3(0.15, 0.17, 0.15), "glow",
			Vector3.ZERO, 1.6))
	return out


## Base silhouette plus ownership dressing, one list
## the builder and height read share.
static func pieces_for(kind: String, claimed: bool = false,
		raided: bool = false) -> Array:
	var out := pieces(kind)
	out.append_array(state_pieces(kind, claimed, raided))
	return out


## Tallest piece top per kind, pure, so labels and
## icons clear the silhouette instead of crossing it.
static func height_of(kind: String, claimed: bool = false,
		raided: bool = false) -> float:
	var top := 0.0
	for piece in pieces_for(kind, claimed, raided):
		var pos: Vector3 = piece["pos"]
		var size: Vector3 = piece["size"]
		top = maxf(top, pos.y + size.y * 0.5)
	return top


static func label_height(kind: String,
		claimed: bool = false, raided: bool = false) -> float:
	return height_of(kind, claimed, raided) + 0.42


## Build one structure at a hex center. Caller owns
## the fog gate: only call where structure_shown or
## cache_shown already said yes.
static func build(parent: Node3D, kind: String,
		base: Vector3, claimed: bool = false,
		raided: bool = false,
		spire_unlocked: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Structure_%s" % kind
	root.position = base
	parent.add_child(root)
	for piece in pieces_for(kind, claimed, raided):
		var instance := MeshInstance3D.new()
		instance.name = String(piece["name"])
		var size: Vector3 = piece["size"]
		match String(piece["kind"]):
			"sphere":
				var mesh := SphereMesh.new()
				mesh.radius = 0.5
				mesh.height = 1.0
				instance.mesh = mesh
				instance.scale = size
			"cyl":
				var mesh := CylinderMesh.new()
				mesh.top_radius = size.x * 0.5
				mesh.bottom_radius = size.x * 0.5
				mesh.height = size.y
				mesh.radial_segments = 14
				instance.mesh = mesh
				if size.z != size.x:
					instance.scale = Vector3(1, 1,
						size.z / size.x)
			"cone":
				var mesh := CylinderMesh.new()
				mesh.top_radius = 0.0
				mesh.bottom_radius = size.x * 0.5
				mesh.height = size.y
				mesh.radial_segments = 6
				instance.mesh = mesh
				if size.z != size.x:
					instance.scale = Vector3(1, 1,
						size.z / size.x)
			_:
				var mesh := BoxMesh.new()
				mesh.size = size
				instance.mesh = mesh
		instance.position = piece["pos"]
		instance.rotation_degrees = piece["rot"]
		var color := role_color(String(piece["role"]),
			claimed, raided, spire_unlocked)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.82
		var emission := float(piece["emission"])
		if emission > 0.0:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = emission
		instance.material_override = mat
		root.add_child(instance)
	return root
