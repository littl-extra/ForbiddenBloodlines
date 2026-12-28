extends RefCounted
## 3D creature composer. Everything is 3D: a creature visibly
## wears its four parts, each part in its own bloodline painted
## material, species coat under the second bloodline bleed.
## Primitive-built on purpose, no external models; silhouettes
## differ per part so a chimera reads at a glance.

const Creatures = preload("res://src/creatures.gd")
const Rig = preload("res://src/creature_rig.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const SkinData = preload("res://src/skin_data.gd")
const Textures = preload("res://addons/skins/textures.gd")
const ArtQuality = preload("res://addons/skins/art_quality.gd")
const RimLight = preload("res://src/rim_light.gd")

## Every status the battle core can lay has a body tell, so
## state reads on the creature, not only on the nameplate.
## Smoke veil keeps its shell; stun and KO share orbiting stars.
const STATUS_TELLS := {
	"burn": "BurnTell",
	"poison": "PoisonTell",
	"bleed": "BleedTell",
	"root": "RootTell",
	"mark": "MarkTell",
	"smoke_veil": "SmokeShell",
	# Presentation ready if the core ever lays them; the rig
	# never invents the mechanic, it only shows real state.
	"slow": "SlowTell",
	"hold": "HoldTell",
}


## Every hide passive reads on the body while it is live, not
## only in the damage math. One tell per hide part; the core
## decides when it is earned (battle.hide_passive_active), so
## Slipstream shows only inside its window and Blood Scent
## only while a foe is wounded enough to matter.
## A rare trait is identity, not state: it reads on the body
## at all times, so a 1-in-20 wild is worth spotting before
## the Net, not only on its card after capture. Shape and
## place differ per trait, so color is never the only signal.
const TRAIT_TELLS := {
	"quickblood": "QuickbloodTell",
	"stonebelly": "StonebellyTell",
	"longstride": "LongstrideTell",
	"far_voice": "FarVoiceTell",
	"green_thumb": "GreenThumbTell",
	"tireless": "TirelessTell",
}


## Show this creature's trait tell and no other trait's.
## No trait, or an unknown one, shows nothing.
static func apply_trait_tell(root: Node3D, trait_id: String) -> void:
	for trait_name in TRAIT_TELLS:
		var tell := root.get_node_or_null(TRAIT_TELLS[trait_name])
		if tell != null:
			tell.visible = trait_name == trait_id


const HIDE_TELLS := {
	"char_skin": "CharTell",
	"sap_skin": "SapTell",
	"plating": "PlatingTell",
	"blood_scent": "BloodScentTell",
	"slipstream": "SlipstreamTell",
	"ooze": "OozeTell",
}


## Show this creature's hide tell exactly when active, and no
## other hide's tell ever. Unknown hides show nothing.
static func apply_hide_tell(root: Node3D, hide_id: String,
		active: bool) -> void:
	for hide in HIDE_TELLS:
		var tell := root.get_node_or_null(HIDE_TELLS[hide])
		if tell != null:
			tell.visible = active and hide == hide_id


## Show exactly the tells the unit's real state earns.
static func apply_status_tells(root: Node3D, statuses: Dictionary,
		stunned: bool) -> void:
	for status in STATUS_TELLS:
		var tell := root.get_node_or_null(STATUS_TELLS[status])
		if tell != null:
			tell.visible = statuses.has(status)
	var stars := root.get_node_or_null("StunTell")
	if stars != null:
		stars.visible = stunned


## Persistent state the nameplate alone used to carry, or
## nobody carried: Heat Sink stacks, the Ironroot shield pool,
## and poison stacks. Counts read as counts on the body: one
## ember pip per heat stack, one bubble per poison stack, a
## gold dome whose size tracks the shield pool. Clamped to
## what the core can actually hold, so a tell never overclaims.
static func shield_scale(shield: int) -> float:
	return 0.82 + 0.33 * clampf(float(shield) / 20.0, 0.0, 1.0)


## Net moment shape, not a word: a heart pulses over a stunned wild foe,
## the flagged foe for exactly as long as the flag holds.
static func apply_keep_tell(root: Node3D, keep: bool) -> void:
	var heart := root.get_node_or_null("KeepTell")
	if heart != null:
		heart.visible = keep


## The net window, pure: open only on a stunned wild foe the
## core would let a net take. Urgency climbs as the stun
## runs out, so the last turn pulses fastest and reddest.
static func net_window_spec(ready: bool,
		stun_turns: int) -> Dictionary:
	if not ready:
		return {"visible": false, "urgency": 0.0,
			"color": Color(1.0, 0.84, 0.25, 0.0), "pulse_hz": 0.0}
	var urgency := 1.0 if stun_turns <= 1 else \
		(0.55 if stun_turns == 2 else 0.25)
	# Capture green, warming as the window closes. Gold
	# belongs to the actor now; green means Net.
	return {"visible": true, "urgency": urgency,
		"color": Color(0.38 + 0.55 * urgency,
			0.95 - 0.45 * urgency,
			0.52 - 0.30 * urgency, 0.95),
		"pulse_hz": 1.6 + 2.6 * urgency}


## Show or hide the gold net ring over a prey whose window
## is open. The rig pulses it; this only sets truth.
static func apply_net_window(root: Node3D, ready: bool,
		stun_turns: int) -> void:
	var tell := root.get_node_or_null("NetWindowTell") as Node3D
	if tell == null:
		return
	var spec := net_window_spec(ready, stun_turns)
	tell.visible = bool(spec["visible"])
	tell.set_meta("urgency", float(spec["urgency"]))
	tell.set_meta("pulse_hz", float(spec["pulse_hz"]))
	for child in tell.get_children():
		var mesh := child as MeshInstance3D
		if mesh != null and mesh.material_override != null:
			(mesh.material_override as StandardMaterial3D) \
				.albedo_color = spec["color"]


static func apply_state_tells(root: Node3D, heat_stacks: int,
		shield: int, poison_stacks: int) -> void:
	var heat := root.get_node_or_null("HeatTell")
	if heat != null:
		var stacks := clampi(heat_stacks, 0, 3)
		heat.visible = stacks > 0
		for i in range(heat.get_child_count()):
			heat.get_child(i).visible = i < stacks
	var dome := root.get_node_or_null("ShieldTell")
	if dome != null:
		dome.visible = shield > 0
		dome.set_meta("base_scale", shield_scale(shield))
		dome.scale = Vector3.ONE * shield_scale(shield)
	var poison := root.get_node_or_null("PoisonTell")
	if poison != null:
		poison.set_meta("stacks", clampi(poison_stacks, 0, 3))
		var bubbles := clampi(poison_stacks, 0, 3)
		for i in range(poison.get_child_count()):
			poison.get_child(i).visible = i < bubbles


## Poise reads as five real pips over the head, not font
## glyphs: the block characters the plate used to print
## render as tofu boxes under the default font, so the
## capture meter was invisible exactly where a new player
## needs it. Filled pips stand tall and gold; empty ones
## lie flat and dark, so shape carries it, not color alone.
## A stunned creature's pips turn green: the capture window
## is open, whatever the count says. The plate keeps the
## word poise above them, so the row is labeled.
const POISE_PIPS := 5


## How many pips a poise value earns. Junk reads empty:
## no max, a negative, or a NaN never invents progress.
static func poise_filled(poise: float, poise_max: float) -> int:
	if poise_max <= 0.0 or is_nan(poise) or is_nan(poise_max):
		return 0
	var frac := clampf(poise / poise_max, 0.0, 1.0)
	return int(roundf(frac * float(POISE_PIPS)))


## One pip's look: color and height scale for its state.
static func poise_pip_spec(index: int, filled: int,
		stunned: bool) -> Dictionary:
	var is_filled := index < filled
	if stunned:
		return {"color": Color(0.35, 0.95, 0.45) if is_filled
			else Color(0.16, 0.38, 0.20),
			"height": 1.0 if is_filled else 0.45}
	return {"color": Color(1.0, 0.82, 0.25) if is_filled
		else Color(0.30, 0.30, 0.40),
		"height": 1.0 if is_filled else 0.45}


## Show the poise row with the unit's real count. Only
## battle calls this; every other scene leaves it hidden,
## so the map and farm never wear a capture meter.
static func apply_poise_tell(root: Node3D, poise: float,
		poise_max: float, stunned: bool) -> void:
	var tell := root.get_node_or_null("PoiseTell")
	if tell == null:
		return
	tell.visible = true
	var filled := poise_filled(poise, poise_max)
	for i in range(tell.get_child_count()):
		var pip := tell.get_child(i) as MeshInstance3D
		if pip == null:
			continue
		var spec := poise_pip_spec(i, filled, stunned)
		pip.scale = Vector3(1.0, float(spec["height"]), 1.0)
		var mat := pip.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = spec["color"]
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA \
				if spec["color"].a < 0.999 \
				else BaseMaterial3D.TRANSPARENCY_DISABLED


const COLORS := {
	"kiln": Color(0.85, 0.35, 0.15),
	"briar": Color(0.30, 0.65, 0.30),
	"shell": Color(0.55, 0.50, 0.42),
	"fang": Color(0.45, 0.25, 0.55),
	"gale": Color(0.35, 0.65, 0.85),
	"mire": Color(0.35, 0.55, 0.35),
}


## Painted skin tables (docs/ART.md palette, SKINS_BLENDS spec).
## Lit is the rim and highlight family, accent the signature
## trim. Body and hide kinds are the procedural texture each
## bloodline wears; a part wears its own bloodline kind, the
## hide wears the hide part bloodline kind.
const LIT := {
	"kiln": Color(1.0, 0.72, 0.25),
	"briar": Color(0.62, 0.88, 0.35),
	"shell": Color(0.85, 0.76, 0.58),
	"fang": Color(0.78, 0.52, 0.92),
	"gale": Color(0.88, 0.94, 1.0),
	"mire": Color(0.62, 0.85, 0.35),
}
const RIM_COLORS := {
	"kiln": Color(1.0, 0.72, 0.25),
	"briar": Color(0.96, 0.62, 0.78),
	"shell": Color(0.85, 0.76, 0.58),
	"fang": Color(0.82, 0.55, 0.95),
	"gale": Color(1.0, 0.90, 0.30),
	"mire": Color(0.72, 0.95, 0.30),
}
const RIM_AMOUNTS := {
	"kiln": 0.5, "briar": 0.35, "shell": 0.3,
	"fang": 0.55, "gale": 0.6, "mire": 0.45,
}
const BODY_KINDS := {
	"kiln": "scale", "briar": "bark", "shell": "stone",
	"fang": "fur", "gale": "cloth", "mire": "scale",
}
const HIDE_KINDS := {
	"kiln": "scale", "briar": "leaf", "shell": "stone",
	"fang": "fur", "gale": "cloth", "mire": "scale",
}
const CREATURE_KINDS := ["scale", "bark", "leaf", "stone",
	"fur", "cloth", "metal"]
const GOLD := Color(1.0, 0.82, 0.30)
const BONE := Color(0.88, 0.82, 0.70)
## Greyscale pattern multiplies albedo, so tints lift about
## this far or bodies render muddier than the flat seed.
const TINT_LIFT := 0.12
## One quality pin for the whole game, owned here. Best tier
## is the phone default (detail saturates there per
## art_quality measurements); no scene pins its own tier.
static var _quality_pinned := false
static var _applied_quality := ""


static func ensure_quality() -> void:
	if not _quality_pinned:
		_applied_quality = preload(
			"res://src/settings_live.gd").quality_name()
		Textures.set_quality(_applied_quality)
		_quality_pinned = true


## Settings Quality changed: re-pin so the next body
## built wears the new tier, not the boot tier forever,
## and warm that tier like boot does. Re-pin alone left
## the first body after a change paying synchronous
## generation for every kind, the hitch warm_skins
## exists to prevent; warm_async no-ops kinds already
## cached or queued, so an unchanged row costs nothing.
## Reports whether the tier actually moved, so the
## apply path refreshes on-screen skins only then:
## _apply_live runs on every slider tick, and swapping
## textures per tick would churn for nothing.
static func repin_quality() -> bool:
	var before := _applied_quality
	_quality_pinned = false
	warm_skins()
	return _applied_quality != before


## Quality applies to bodies already on screen, like
## Camera distance previews live: re-pin only dressed
## the next body built, so choosing a tier on the farm
## changed nothing visible until the next scene. Swap
## each skin material's textures to the pinned tier in
## place (skin_kind meta names the kind; tint, rim, and
## role overrides ride the material and stay). Shared
## materials swap once. Returns materials refreshed.
static func refresh_skins(root_node: Node) -> int:
	ensure_quality()
	var seen := {}
	var swapped := 0
	var stack: Array = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not node is MeshInstance3D:
			continue
		var mat := (node as MeshInstance3D) \
			.material_override as StandardMaterial3D
		if mat == null or seen.has(mat.get_instance_id()):
			continue
		seen[mat.get_instance_id()] = true
		var kind := String(mat.get_meta("skin_kind", ""))
		if kind == "":
			continue
		var tex := Textures.texture(kind)
		mat.albedo_texture = tex
		mat.roughness_texture = tex
		if Textures.NORMAL_KINDS.has(kind):
			mat.normal_texture = Textures.normal_texture(kind)
			mat.normal_scale = Textures.NORMAL_SCALE_MAXIMUM \
				if _applied_quality == "maximum" \
				else Textures.NORMAL_SCALE_ULTRA \
				if _applied_quality == "ultra" \
				else Textures.NORMAL_SCALE_BEST \
				if _applied_quality == "best" \
				else Textures.NORMAL_SCALE
		swapped += 1
	return swapped


## Title entry warm: queue the seven creature kinds on worker
## threads, poll from the title process loop. A missed warm is
## a synchronous hitch on first build, never a crash.
static func warm_skins() -> void:
	ensure_quality()
	Textures.warm_async(CREATURE_KINDS)


static func poll_skins() -> int:
	return Textures.poll_async()


## Torso proportions per bloodline: the animal's build before
## any crest. A chimera's torso blends from its dominant
## build toward its second at the look genome ratio (about a
## third), so the second bloodline reads in the body itself,
## not only in spots and accents. The crest stays the
## dominant's alone; silhouette identity is not shared.
const TORSO_SCALES := {
	"kiln": Vector3(1.08, 1.12, 1.0),
	"briar": Vector3(0.95, 1.05, 0.9),
	"shell": Vector3(1.15, 0.82, 1.18),
	"fang": Vector3(1.12, 0.95, 0.82),
	"gale": Vector3(0.9, 1.08, 0.8),
	"mire": Vector3(1.1, 0.78, 1.1),
}


## Pure and unknown-second creatures keep the dominant build
## exactly; ratio clamps so a stray genome cannot invert a body.
static func torso_scale(dominant: String, second: String,
		ratio: float) -> Vector3:
	var base: Vector3 = TORSO_SCALES.get(dominant, Vector3.ONE)
	if not TORSO_SCALES.has(dominant) or not TORSO_SCALES.has(second):
		return base
	return base.lerp(TORSO_SCALES[second], clampf(ratio, 0.0, 1.0))


## Skin tint blends at half the genome ratio: a full third of
## the second color muddies both bloodlines past reading,
## half still moves the hue toward the second at a glance.
static func body_tint(dominant: String, second: String,
		ratio: float) -> Color:
	var base: Color = COLORS.get(dominant, Color.WHITE)
	if not COLORS.has(dominant) or not COLORS.has(second):
		return base
	return base.lerp(COLORS[second], clampf(ratio, 0.0, 1.0) * 0.5)


static func _pivot(socket: Node3D, joint: Vector3) -> void:
	for child in socket.get_children():
		if child is Node3D:
			child.position -= joint
	socket.position = joint


static func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 0.999:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.85
	return material


static func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color,
		scale_v: Vector3 = Vector3.ONE, rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.scale = scale_v
	instance.rotation = rotation_v
	instance.material_override = _mat(color)
	parent.add_child(instance)
	return instance


static func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color,
		scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _mesh(parent, mesh, pos, color, scale_v)


static func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color,
		rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, pos, color, Vector3.ONE, rotation_v)


static func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float,
		color: Color, rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _mesh(parent, mesh, pos, color, Vector3.ONE, rotation_v)


static func _cone(parent: Node3D, pos: Vector3, radius: float, height: float,
		color: Color, rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	return _mesh(parent, mesh, pos, color, Vector3.ONE, rotation_v)


## Painted material factory. Starts from the cached skins
## template for the bloodline kind, duplicates it per creature
## (textures stay shared, where the memory lives) so the rig
## hit flash mutating albedo can never flash a squadmate, then
## applies role overrides. world=false always: world triplanar
## would fix the pattern in space and swim over a moving body.
## The cached template itself is never mutated.
##
## Roles: body, hide, part, bone, eye, glow. opts may carry
## kind, scale, roughness, clearcoat, rim_amount, rim_color,
## emissive (Color), emissive_energy, emissive_role, lift,
## alpha. Rim note: StandardMaterial3D rim has amount and
## tint but no color channel, so the intended rim color rides
## in material meta here and build() attaches the colored
## fresnel next pass (src/rim_light.gd) over these materials.
## Low quality keeps this plain rim as the fallback.
static func _skin_mat(role: String, bloodline: String,
		color: Color, opts: Dictionary = {}) -> StandardMaterial3D:
	ensure_quality()
	var kind := String(opts.get("kind", ""))
	if kind == "":
		match role:
			"hide":
				kind = String(HIDE_KINDS.get(bloodline, "fur"))
			"bone":
				kind = "cloth"
			"eye", "glow":
				kind = ""
			_:
				kind = String(BODY_KINDS.get(bloodline, "fur"))
	var lift := float(opts.get("lift", TINT_LIFT))
	var tint := color.lightened(lift) if kind != "" else color
	if opts.has("alpha"):
		tint.a = float(opts["alpha"])
	var mat: StandardMaterial3D
	if kind != "":
		var tex_scale := float(opts.get("scale",
			1.6 if role in ["body", "hide"] else 2.4))
		mat = Textures.material(kind, tint, tex_scale, false).duplicate()
	else:
		mat = StandardMaterial3D.new()
		mat.albedo_color = tint
	if tint.a < 0.999:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Surface overrides per bloodline and role.
	if opts.has("roughness"):
		mat.roughness = float(opts["roughness"])
	elif role == "bone":
		mat.roughness = 0.6
	elif role == "eye":
		mat.roughness = 0.22
	elif bloodline == "fang" and kind == "fur":
		mat.roughness = 0.55 # wet sheen, fur table says 1.0
	elif bloodline == "shell" and kind == "stone":
		mat.roughness = 0.9
	var clearcoat := float(opts.get("clearcoat", 0.0))
	if clearcoat <= 0.0 and role == "hide":
		if bloodline == "briar":
			clearcoat = 0.6
			if not opts.has("roughness"):
				mat.roughness = 0.35 # glossy sap over leaf
		elif bloodline == "mire":
			clearcoat = 1.0
			if not opts.has("roughness"):
				mat.roughness = 0.25 # ooze gloss, never alpha
	if clearcoat > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = clearcoat
		mat.clearcoat_roughness = 0.35
	# Rim on every creature surface; eyes and glow skip it.
	if role in ["body", "hide", "part", "bone"]:
		var rim_amount := float(opts.get("rim_amount",
			RIM_AMOUNTS.get(bloodline, 0.4)))
		if rim_amount > 0.0:
			mat.rim_enabled = true
			mat.rim = rim_amount
			mat.rim_tint = 0.6
	# Emissive is rationed by the caller: at most two roles
	# per creature, energies on the spec table.
	if opts.has("emissive"):
		mat.emission_enabled = true
		mat.emission = opts["emissive"]
		mat.emission_energy_multiplier = float(
			opts.get("emissive_energy", 0.4))
		mat.set_meta("emissive_role",
			String(opts.get("emissive_role", "glow")))
	mat.set_meta("skin_kind", kind)
	mat.set_meta("skin_bloodline", bloodline)
	mat.set_meta("skin_role", role)
	mat.set_meta("rim_color", opts.get("rim_color",
		RIM_COLORS.get(bloodline, Color.WHITE)))
	return mat


## The bloodline a part belongs to, from the one table that
## knows. Unknown parts wear the dominant so a stray id
## degrades to body color, never a crash.
static func part_bloodline(part_id: String,
		fallback: String) -> String:
	var entry := Bloodlines.part(part_id)
	return String(entry.get("bloodline", fallback))


static func _part_mat(part_id: String, fallback: String,
		rim_color: Color, opts: Dictionary = {}) -> StandardMaterial3D:
	var bloodline := part_bloodline(part_id, fallback)
	var merged := {"rim_color": rim_color}
	for key in opts:
		merged[key] = opts[key]
	return _skin_mat("part", bloodline,
		COLORS.get(bloodline, Color.WHITE), merged)


static func _mesh_mat(parent: Node3D, mesh: Mesh, pos: Vector3,
		mat: Material, scale_v: Vector3 = Vector3.ONE,
		rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.scale = scale_v
	instance.rotation = rotation_v
	instance.material_override = mat
	parent.add_child(instance)
	return instance


static func _sphere_mat(parent: Node3D, pos: Vector3, radius: float,
		mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _mesh_mat(parent, mesh, pos, mat, scale_v)


static func _box_mat(parent: Node3D, pos: Vector3, size: Vector3,
		mat: Material, rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh_mat(parent, mesh, pos, mat, Vector3.ONE, rotation_v)


static func _cylinder_mat(parent: Node3D, pos: Vector3, radius: float,
		height: float, mat: Material,
		rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _mesh_mat(parent, mesh, pos, mat, Vector3.ONE, rotation_v)


static func _cone_mat(parent: Node3D, pos: Vector3, radius: float,
		height: float, mat: Material,
		rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	return _mesh_mat(parent, mesh, pos, mat, Vector3.ONE, rotation_v)


## Pupil shape by head part: scale only, no new geometry.
## Facing is +X, so the face plane is Y up and Z across.
static func pupil_scale(head_part: String) -> Vector3:
	match head_part:
		"rend":
			return Vector3(0.7, 1.35, 0.4) # vertical slit
		"ram":
			return Vector3(0.7, 0.4, 1.5) # horizontal bar
		"arc_beak":
			return Vector3(1.35, 1.35, 1.35) # round and large
		"vine_lash":
			return Vector3(0.7, 1.25, 0.7) # oval tall
		"bile_spit":
			return Vector3(0.7, 0.75, 1.35) # wide oval
	return Vector3.ONE # ember_lob and default: round


## Eye seat per head part, relative to head_pos. Each skull
## shape carries its eyes on its own face plane so a foreign
## head never buries or floats its eyes.
static func head_eye_offset(head_part: String) -> Vector3:
	match head_part:
		"ember_lob":
			return Vector3(0.22, 0.10, 0.17)
		"vine_lash":
			return Vector3(0.18, 0.12, 0.14)
		"ram":
			return Vector3(0.26, 0.0, 0.20)
		"rend":
			return Vector3(0.16, 0.10, 0.15)
		"arc_beak":
			return Vector3(0.18, 0.10, 0.17)
		"bile_spit":
			return Vector3(0.20, 0.15, 0.19)
	return Vector3(0.20, 0.08, 0.16)


## Crown seat height above head_pos per head part, so the
## forbidden crown sits on every skull shape, slither low
## heads included, never floating at a fixed world height.
static func head_crown_lift(head_part: String) -> float:
	match head_part:
		"ember_lob":
			return 0.40
		"vine_lash":
			return 0.40
		"ram":
			return 0.36
		"rend":
			return 0.38
		"arc_beak":
			return 0.42
		"bile_spit":
			return 0.30
	return 0.37


static func _torus_mat(parent: Node3D, pos: Vector3,
		inner: float, outer: float, mat: Material,
		rotation_v: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	return _mesh_mat(parent, mesh, pos, mat, Vector3.ONE, rotation_v)


## Six head silhouettes per docs/ART.md, one per head part,
## skull and weapon shape in the head part own bloodline
## material so a chimera head reads on a foreign body.
## Facing is +X. Mesh budget: five to seven per head,
## named HeadMesh (skull) and HeadPartMesh (weapon shape).
static func _build_head(socket: Node3D, head_id: String,
		head_pos: Vector3, dominant: String,
		rim_color: Color) -> void:
	var bloodline := part_bloodline(head_id, dominant)
	var skull_mat := _part_mat(head_id, dominant, rim_color)
	var dark_mat := _skin_mat("part", bloodline,
		COLORS.get(bloodline, Color.WHITE).darkened(0.25),
		{"rim_color": rim_color})
	var lit_mat := _skin_mat("part", bloodline,
		LIT.get(bloodline, Color.WHITE), {"rim_color": rim_color})
	var bone_mat := _skin_mat("bone", bloodline, BONE,
		{"rim_color": rim_color})
	match head_id:
		"ember_lob":
			# Furnace throat: wide skull, dropped jaw, glowing
			# coal in the open mouth, ember crest swept back.
			var skull := _sphere_mat(socket, head_pos, 0.28,
				skull_mat, Vector3(1.05, 0.9, 1.0))
			skull.name = "HeadMesh"
			var jaw_joint := Node3D.new()
			jaw_joint.name = "Jaw"
			jaw_joint.position = head_pos + Vector3(0.02, -0.16, 0)
			socket.add_child(jaw_joint)
			var jaw := _box_mat(jaw_joint,
				Vector3(0.26, -0.10, 0),
				Vector3(0.46, 0.10, 0.38), dark_mat,
				Vector3(0, 0, -0.16))
			jaw.name = "HeadPartMesh"
			var throat := _sphere_mat(socket, head_pos + Vector3(0.30, -0.14, 0),
				0.11, _skin_mat("glow", bloodline,
					Color(1.0, 0.5, 0.12),
					{"emissive": Color(1.0, 0.45, 0.10),
					"emissive_energy": 0.9,
					"emissive_role": "kiln"}),
				Vector3(1.0, 0.7, 0.9))
			throat.name = "ThroatGlow"
			for crest in [[-0.02, 0.32, 0.0, 0.50],
					[-0.16, 0.26, 0.14, 0.38],
					[-0.16, 0.26, -0.14, 0.38]]:
				_cone_mat(socket, head_pos + Vector3(crest[0],
					crest[1], crest[2]), 0.11, crest[3],
					lit_mat, Vector3(0, 0, 0.85))
		"vine_lash":
			# Tall narrow skull, leaf frill behind the jaw,
			# prehensile vine tongue with a thorn hook tip.
			var skull := _sphere_mat(socket, head_pos, 0.26,
				skull_mat, Vector3(0.9, 1.15, 0.8))
			skull.name = "HeadMesh"
			for side in [-1.0, 1.0]:
				var frill := _cone_mat(socket,
					head_pos + Vector3(-0.14, 0.02, 0.22 * side),
					0.26, 0.54, skull_mat,
					Vector3(1.25 * side, 0, 0.5))
				frill.scale = Vector3(1.0, 1.0, 0.35)
				if side < 0.0:
					frill.name = "HeadPartMesh"
			var tongue := _cylinder_mat(socket, head_pos + Vector3(0.40, -0.10, 0),
				0.04, 0.68, dark_mat, Vector3(0, 0, 1.12))
			tongue.name = "VineTongue"
			var coil := _torus_mat(socket,
				head_pos + Vector3(0.28, -0.14, 0),
				0.07, 0.13, lit_mat, Vector3(PI / 2.0, 0, 0))
			coil.name = "VineCoil"
			_cone_mat(socket, head_pos + Vector3(0.66, -0.28, 0),
				0.06, 0.24, bone_mat, Vector3(0, 0, -2.25))
		"ram":
			# Flat armored brow plate over a wide skull, curled
			# horns at the cheeks, blunt muzzle. The wall face.
			var skull := _sphere_mat(socket, head_pos, 0.29,
				skull_mat, Vector3(1.0, 0.82, 1.15))
			skull.name = "HeadMesh"
			var brow := _box_mat(socket,
				head_pos + Vector3(0.22, 0.16, 0),
				Vector3(0.24, 0.20, 0.58), dark_mat)
			brow.name = "HeadPartMesh"
			_box_mat(socket, head_pos + Vector3(0.30, -0.13, 0),
				Vector3(0.26, 0.20, 0.34), skull_mat)
			for side in [-1.0, 1.0]:
				_torus_mat(socket,
					head_pos + Vector3(-0.06, 0.04, 0.31 * side),
					0.05, 0.11, bone_mat,
					Vector3(PI / 2.0, 0, 0))
		"rend":
			# Narrow skull and long muzzle, oversized fangs,
			# scar stripes in the lit accent on both cheeks.
			var skull := _sphere_mat(socket, head_pos, 0.26,
				skull_mat, Vector3(1.15, 0.85, 0.75))
			skull.name = "HeadMesh"
			var jaw_joint := Node3D.new()
			jaw_joint.name = "Jaw"
			jaw_joint.position = head_pos + Vector3(0.10, -0.10, 0)
			socket.add_child(jaw_joint)
			var muzzle := _box_mat(jaw_joint,
				Vector3(0.28, 0.03, 0),
				Vector3(0.44, 0.20, 0.26), dark_mat,
				Vector3(0, 0, -0.06))
			muzzle.name = "HeadPartMesh"
			for side in [-1.0, 1.0]:
				var fang := _cone_mat(jaw_joint,
					Vector3(0.42, -0.18, 0.09 * side),
					0.055, 0.40, bone_mat, Vector3(0, 0, PI))
				fang.name = "FangL" if side < 0.0 else "FangR"
				var scar := _box_mat(socket,
					head_pos + Vector3(0.02, 0.06, 0.20 * side),
					Vector3(0.30, 0.045, 0.02), lit_mat,
					Vector3(0, 0, 0.6))
				scar.name = "ScarL" if side < 0.0 else "ScarR"
		"arc_beak":
			# Round skull, hooked golden beak with a glowing
			# groove dot, swept crest fin behind.
			var skull := _sphere_mat(socket, head_pos, 0.27,
				skull_mat, Vector3(0.95, 0.95, 0.85))
			skull.name = "HeadMesh"
			var beak_mat := _skin_mat("bone", bloodline,
				Color(0.95, 0.78, 0.28), {"rim_color": rim_color})
			var beak := _cone_mat(socket,
				head_pos + Vector3(0.42, 0.03, 0), 0.14, 0.52,
				beak_mat, Vector3(0, 0, -PI / 2.0))
			beak.scale = Vector3(1.0, 1.0, 0.65)
			beak.name = "HeadPartMesh"
			var jaw_joint := Node3D.new()
			jaw_joint.name = "Jaw"
			jaw_joint.position = head_pos + Vector3(0.30, -0.06, 0)
			socket.add_child(jaw_joint)
			_cone_mat(jaw_joint, Vector3(0.33, -0.07, 0),
				0.085, 0.30, beak_mat, Vector3(0, 0, PI - 0.25))
			for side in [1.0]:
				var arc_tell := _torus_mat(socket,
					head_pos + Vector3(0.48, 0.16, 0.14 * side),
					0.045, 0.075,
					_skin_mat("glow", bloodline,
						Color(0.75, 0.92, 1.0),
						{"emissive": Color(0.55, 0.85, 1.0),
						"emissive_energy": 0.8,
						"emissive_role": "gale"}),
					Vector3(PI / 2.0, 0, 0.4 * side))
				arc_tell.name = "ArcTell"
			_box_mat(socket, head_pos + Vector3(-0.10, 0.32, 0),
				Vector3(0.40, 0.24, 0.045), skull_mat,
				Vector3(0, 0, 0.45))
			_sphere_mat(socket, head_pos + Vector3(0.46, 0.13, 0),
				0.035, _skin_mat("glow", bloodline,
					Color(1.0, 0.90, 0.30),
					{"emissive": Color(1.0, 0.88, 0.25),
					"emissive_energy": 0.5,
					"emissive_role": "gale"}))
		"bile_spit":
			# Wide flat skull, swollen translucent throat sac,
			# dripping chin, brow bumps carrying the eyes.
			var skull := _sphere_mat(socket, head_pos, 0.29,
				skull_mat, Vector3(1.05, 0.72, 1.2))
			skull.name = "HeadMesh"
			var sac := _sphere_mat(socket,
				head_pos + Vector3(0.24, -0.27, 0), 0.19,
				_skin_mat("part", bloodline,
					LIT.get(bloodline, Color.WHITE),
					{"clearcoat": 0.8, "roughness": 0.3,
					"rim_color": rim_color}),
				Vector3(1.0, 0.85, 1.05))
			sac.name = "HeadPartMesh"
			for side in [-1.0, 1.0]:
				_sphere_mat(socket,
					head_pos + Vector3(0.16, 0.17, 0.17 * side),
					0.09, dark_mat)
				var drip := _cone_mat(socket,
					head_pos + Vector3(0.34, -0.50, 0.10 * side),
					0.045, 0.24, lit_mat, Vector3(0, 0, PI))
				drip.name = "SacDripL" if side < 0.0 else "SacDripR"
		_:
			var skull := _sphere_mat(socket, head_pos, 0.27,
				skull_mat)
			skull.name = "HeadMesh"

## Pattern mark count from the look genome ratio: a 75/25
## grandchild visibly carries less of the second bloodline
## than a half. Ratio 0.34 lands five marks plus belly.
static func pattern_mark_count(ratio: float) -> int:
	return clampi(int(roundf(clampf(ratio, 0.0, 1.0) * 15.0)), 1, 8)


## Mark seats on the torso surface, spine first, alternating
## flanks. Slither bodies stretch long and low, so seats run
## along the long axis instead of floating at standing height.
static func _mark_offsets(count: int, slither: bool) -> Array:
	var standing := [
		Vector3(0.28, 0.86, 0.24), Vector3(-0.05, 0.95, -0.22),
		Vector3(-0.38, 0.78, 0.24), Vector3(0.08, 0.62, 0.36),
		Vector3(-0.22, 0.60, -0.36), Vector3(0.38, 0.70, -0.28),
		Vector3(-0.48, 0.88, -0.10), Vector3(0.18, 0.98, 0.05),
	]
	var slithering := [
		Vector3(0.45, 0.42, 0.18), Vector3(0.05, 0.48, -0.16),
		Vector3(-0.35, 0.42, 0.18), Vector3(-0.62, 0.36, -0.14),
		Vector3(0.25, 0.34, 0.26), Vector3(-0.15, 0.34, -0.26),
		Vector3(0.62, 0.36, -0.12), Vector3(-0.05, 0.52, 0.02),
	]
	var seats: Array = slithering if slither else standing
	return seats.slice(0, clampi(count, 0, seats.size()))


## Second-bloodline pattern bleed over the species coat,
## shaped by which bloodline is bleeding in. Returns the mark
## seats so forbidden gold veins can thread the marks instead
## of running as a separate row. Gale bleeds as lightening:
## gradient belly and pale tips, no spot marks at all.
static func _pattern_bleed(torso: Node3D, limbs_socket: Node3D,
		tail_socket: Node3D, bleed: String, ratio: float,
		rim_color: Color, slither: bool, apex: bool,
		tail_base: Vector3) -> Array:
	var count := pattern_mark_count(ratio)
	if apex:
		count = mini(8, count * 2) # purity turned up
	var seats := _mark_offsets(count, slither)
	var mark_color: Color = LIT.get(bleed, Color.WHITE) if apex \
		else COLORS.get(bleed, Color.WHITE)
	var mark_mat := _skin_mat("part", bleed, mark_color,
		{"rim_color": rim_color})
	var glow_mat: StandardMaterial3D = null
	if bleed == "kiln" and not apex:
		glow_mat = _skin_mat("glow", bleed, Color(1.0, 0.5, 0.12),
			{"emissive": Color(1.0, 0.45, 0.10),
			"emissive_energy": 0.5, "emissive_role": "kiln"})
	elif bleed == "mire" and not apex:
		glow_mat = _skin_mat("glow", bleed, Color(0.85, 0.95, 0.80),
			{"emissive": Color(0.70, 0.95, 0.55),
			"emissive_energy": 0.25, "emissive_role": "mire"})
	var placed: Array = []
	if bleed == "gale" and not apex:
		var belly := _sphere_mat(torso,
			Vector3(0.05, 0.30, 0) if slither else Vector3(0.05, 0.38, 0),
			0.34, _skin_mat("part", bleed, Color(0.92, 0.96, 1.0),
				{"rim_color": rim_color}),
			Vector3(1.15, 0.55, 0.75))
		belly.name = "PatternGradient"
	else:
		for i in range(seats.size()):
			var seat: Vector3 = seats[i]
			var use_glow := glow_mat != null and i < 2
			var mat: Material = glow_mat if use_glow else mark_mat
			var mark: MeshInstance3D
			match bleed:
				"kiln": # ember freckles, small, spine clustered
					mark = _sphere_mat(torso, seat, 0.065, mat,
						Vector3(1.0, 0.5, 0.45))
				"briar": # leaf dapple, larger, asymmetric
					mark = _sphere_mat(torso, seat, 0.13, mat,
						Vector3(1.15, 0.65, 0.5))
				"shell": # plate patches aligned to the spine
					mark = _box_mat(torso,
						Vector3(seat.x, seat.y + 0.06, seat.z * 0.45),
						Vector3(0.26, 0.07, 0.30), mat,
						Vector3(0, 0, 0.08 * signf(seat.x)))
				"fang": # scar stripes angled across the flank
					mark = _box_mat(torso, seat,
						Vector3(0.30, 0.045, 0.06), mat,
						Vector3(0, 0.5 * signf(seat.z), -0.55))
				"mire": # bubble spots, round and pearl topped
					mark = _sphere_mat(torso, seat, 0.10,
						glow_mat if glow_mat != null else mat,
						Vector3(1.0, 0.85, 0.7))
				_: # gale apex marks in own lit cloth
					mark = _sphere_mat(torso, seat, 0.10, mat,
						Vector3(1.1, 0.6, 0.5))
			mark.name = "PatternMark%d" % i
			placed.append(mark.position)
		var belly := _sphere_mat(torso,
			Vector3(0.05, 0.24, 0) if slither else Vector3(0.05, 0.38, 0),
			0.34, _skin_mat("part", bleed,
				mark_color.lightened(0.45), {"rim_color": rim_color}),
			Vector3(1.15, 0.55, 0.75))
		belly.name = "PatternBelly"
	# Limb tips and tail tip carry the bleed to the extremities.
	var tip_color: Color = Color(0.92, 0.96, 1.0) \
		if bleed == "gale" and not apex else mark_color
	var tip_mat := _skin_mat("part", bleed, tip_color,
		{"rim_color": rim_color})
	var tip_seats: Array = []
	if slither:
		tip_seats = [Vector3(0.55, 0.16, 0.24),
			Vector3(-0.55, 0.16, -0.24)]
	else:
		tip_seats = [Vector3(0.32, 0.09, 0.26),
			Vector3(0.32, 0.09, -0.26)]
	for i in range(tip_seats.size()):
		var tip := _sphere_mat(limbs_socket, tip_seats[i], 0.095,
			tip_mat, Vector3(1.0, 0.75, 1.0))
		tip.name = "PatternTip%d" % i
	var tail_tip := _sphere_mat(tail_socket,
		tail_base + (Vector3(-0.61, 0.39, 0) if slither
			else Vector3(-0.52, 0.42, 0)), 0.10, tip_mat)
	tail_tip.name = "PatternTailTip"
	return placed


## Ear graft from the look genome ear source species: the
## other parent ears on the posture parent head, shape from
## skin_data ear id, worn in that species coat color. Only
## built when the source differs from the posture species;
## ear "none" grafts nothing and the feature stays.
static func _genome_ears(head_socket: Node3D,
		ear_skin: Dictionary, head_pos: Vector3,
		rim_color: Color) -> void:
	var ear_id := String(ear_skin.get("ear", ""))
	if ear_id == "" or ear_id == "none":
		return
	var ear_mat := _skin_mat("part",
		String(ear_skin.get("bloodline", "kiln")),
		ear_skin.get("coat_color", Color.WHITE),
		{"rim_color": rim_color})
	var ears := Node3D.new()
	ears.name = "GenomeEars"
	head_socket.add_child(ears)
	for side in [-1.0, 1.0]:
		var seat := head_pos + Vector3(-0.05, 0.34,
			0.16 * side)
		var ear_mesh: MeshInstance3D
		match ear_id:
			"flame":
				ear_mesh = _cone_mat(ears, seat, 0.10, 0.36,
					ear_mat, Vector3(0.25 * side, 0, 0.2))
			"thorn":
				ear_mesh = _cone_mat(ears, seat
					+ Vector3(0, 0.12, 0), 0.07, 0.62,
					ear_mat, Vector3(0.3 * side, 0, 0.25))
			"crescent":
				ear_mesh = _box_mat(ears, seat,
					Vector3(0.16, 0.32, 0.04), ear_mat,
					Vector3(0.3 * side, 0, -0.3))
			"big":
				ear_mesh = _sphere_mat(ears, seat, 0.17,
					ear_mat, Vector3(0.7, 1.3, 0.5))
			"tall":
				ear_mesh = _cone_mat(ears, seat
					+ Vector3(0, 0.06, 0), 0.08, 0.48,
					ear_mat, Vector3(0.2 * side, 0, 0.15))
			"pointed":
				ear_mesh = _cone_mat(ears, seat, 0.09, 0.34,
					ear_mat, Vector3(0.25 * side, 0, 0.2))
			"crest":
				ear_mesh = _box_mat(ears, seat
					+ Vector3(-0.04, 0.04, -0.08 * side),
					Vector3(0.30, 0.24, 0.04), ear_mat,
					Vector3(0, 0, 0.35))
			"eyestalk":
				_cylinder_mat(ears, seat
					+ Vector3(0.08, 0.02, -0.02 * side),
					0.035, 0.34, ear_mat,
					Vector3(0.2 * side, 0, -0.25))
				ear_mesh = _sphere_mat(ears, seat
					+ Vector3(0.14, 0.20, -0.04 * side),
					0.09, ear_mat)
			_:
				ear_mesh = _sphere_mat(ears, seat, 0.09,
					ear_mat, Vector3(1.0, 0.8, 0.6))
		ear_mesh.name = "GenomeEarL" if side < 0.0 \
			else "GenomeEarR"


## Species coat and signature feature, worn under the bleed:
## wild spawns wear this pure; a fused child wears the skin
## parent coat (look.skin_species) under the bleed and keeps
## the posture parent signature feature, unless the ear graft
## replaces an ear feature. Geometry is small on purpose;
## silhouette and one feature carry the species read.
static func _species_coat(torso: Node3D, head_socket: Node3D,
		coat_skin: Dictionary, feature_skin: Dictionary,
		dominant: String, rim_color: Color,
		head_pos: Vector3, slither: bool,
		suppress_ear_feature: bool = false) -> void:
	if coat_skin.is_empty() and feature_skin.is_empty():
		return
	var coat_color: Color = coat_skin.get("coat_color",
		Color.WHITE)
	var coat_mat := _skin_mat("part", dominant, coat_color,
		{"rim_color": rim_color})
	var coat := Node3D.new()
	coat.name = "SpeciesCoat"
	torso.add_child(coat)
	match String(coat_skin.get("coat", "plain")):
		"freckle":
			for seat in _mark_offsets(4, slither):
				_sphere_mat(coat, seat, 0.07, coat_mat,
					Vector3(1.0, 0.7, 0.55))
		"dapple":
			for seat in _mark_offsets(4, slither):
				_sphere_mat(coat, seat, 0.12, coat_mat,
					Vector3(1.15, 0.65, 0.5))
		"stripe":
			for i in range(3):
				_box_mat(coat, Vector3(0.30 - 0.30 * i,
					0.42 if slither else 0.92, 0),
					Vector3(0.16, 0.06, 0.52), coat_mat,
					Vector3(0, 0, 0.12))
		"gradient":
			_sphere_mat(coat,
				Vector3(0.05, 0.26, 0) if slither
				else Vector3(0.05, 0.40, 0),
				0.33, coat_mat, Vector3(1.15, 0.55, 0.75))
	var feature := Node3D.new()
	feature.name = "SpeciesFeature"
	var bone_mat := _skin_mat("bone", dominant, BONE,
		{"rim_color": rim_color})
	var feature_color: Color = feature_skin.get(
		"coat_color", coat_color)
	var feature_mat := _skin_mat("part", dominant,
		feature_color, {"rim_color": rim_color})
	var dark_mat := _skin_mat("part", dominant,
		feature_color.darkened(0.45), {"rim_color": rim_color})
	var feature_id := String(feature_skin.get("feature", ""))
	if suppress_ear_feature and feature_id in ["flame_ears",
			"thorn_ears", "crescent_ears",
			"cloud_fluff_big_ears"]:
		feature_id = ""
	match feature_id:
		"flame_ears":
			head_socket.add_child(feature)
			for side in [-1.0, 1.0]:
				_cone_mat(feature, head_pos
					+ Vector3(-0.05, 0.34, 0.16 * side),
					0.10, 0.36, feature_mat, Vector3(0.25 * side, 0, 0.2))
		"ash_bristles_tusks":
			torso.add_child(feature)
			_sphere_mat(feature, Vector3(-0.05, 0.88, 0), 0.40,
				_skin_mat("part", dominant, coat_color,
					{"kind": "fur", "rim_color": rim_color}),
				Vector3(1.2, 0.55, 0.9))
			for side in [-1.0, 1.0]:
				_cone_mat(feature, Vector3(0.78, 0.80, 0.16 * side),
					0.05, 0.30, bone_mat, Vector3(0, 0, -0.7))
		"ember_socks":
			torso.add_child(feature)
			var ember_mat := _skin_mat("part", dominant,
				Color(0.92, 0.42, 0.14), {"rim_color": rim_color})
			for side in [-1.0, 1.0]:
				_cone_mat(feature, Vector3(0.50, 1.28, 0.15 * side),
					0.09, 0.38, feature_mat, Vector3(0.2 * side, 0, 0.1))
				_sphere_mat(feature, Vector3(0.32, 0.10, 0.26 * side),
					0.10, ember_mat, Vector3(1.0, 0.8, 1.0))
			_sphere_mat(feature, Vector3(-0.95, 1.05, 0), 0.12,
				ember_mat)
		"thorn_ears":
			head_socket.add_child(feature)
			for side in [-1.0, 1.0]:
				_cone_mat(feature, head_pos
					+ Vector3(-0.08, 0.42, 0.14 * side),
					0.07, 0.62, feature_mat, Vector3(0.3 * side, 0, 0.25))
		"moss_blanket_antlers":
			torso.add_child(feature)
			_sphere_mat(feature, Vector3(-0.08, 0.90, 0), 0.42,
				_skin_mat("part", dominant, coat_color,
					{"kind": "leaf", "rim_color": rim_color}),
				Vector3(1.2, 0.5, 0.92))
			var bark_mat := _skin_mat("part", dominant,
				Color(0.42, 0.32, 0.20), {"rim_color": rim_color})
			for side in [-1.0, 1.0]:
				_cylinder_mat(feature, Vector3(0.48, 1.42, 0.20 * side),
					0.035, 0.55, bark_mat, Vector3(0.65 * side, 0, -0.35))
				_sphere_mat(feature, Vector3(0.36, 1.62, 0.34 * side),
					0.07, feature_mat, Vector3(0.8, 1.3, 0.8))
		"spine_stripe":
			torso.add_child(feature)
			_box_mat(feature, Vector3(-0.05, 0.98, 0),
				Vector3(0.85, 0.10, 0.18), dark_mat)
			for i in range(3):
				_cone_mat(feature, Vector3(0.28 - 0.28 * i, 1.08, 0),
					0.06, 0.22, feature_mat, Vector3(0, 0, -0.3))
		"peak_dome":
			torso.add_child(feature)
			_sphere_mat(feature, Vector3(-0.05, 0.82, 0), 0.46,
				feature_mat, Vector3(1.2, 0.62, 1.0))
			_cone_mat(feature, Vector3(-0.10, 1.22, 0), 0.18, 0.42,
				dark_mat)
		"crenellated_wall_claws":
			torso.add_child(feature)
			for i in range(5):
				var angle := -0.9 + 0.45 * i
				_box_mat(feature, Vector3(-0.05 + 0.42 * sin(angle),
					1.02, 0.42 * cos(angle)),
					Vector3(0.14, 0.20, 0.14), feature_mat,
					Vector3(0, angle, 0))
			for side in [-1.0, 1.0]:
				_box_mat(feature, Vector3(0.52, 0.42, 0.44 * side),
					Vector3(0.16, 0.52, 0.34), dark_mat,
					Vector3(0, 0.35 * side, 0))
		"pebble_cluster":
			torso.add_child(feature)
			var pebbles := [Vector3(0.22, 0.98, 0.14),
				Vector3(-0.05, 1.04, -0.10), Vector3(-0.32, 0.96, 0.16),
				Vector3(0.02, 0.94, 0.28), Vector3(-0.18, 1.10, 0.02)]
			for i in range(pebbles.size()):
				_sphere_mat(feature, pebbles[i],
					0.09 + 0.02 * float(i % 3),
					feature_mat if i % 2 == 0 else dark_mat)
		"crescent_ears":
			head_socket.add_child(feature)
			for side in [-1.0, 1.0]:
				_cone_mat(feature, head_pos
					+ Vector3(-0.06, 0.32, 0.17 * side),
					0.10, 0.34, dark_mat, Vector3(0.25 * side, 0, 0.15))
				_sphere_mat(feature, head_pos
					+ Vector3(0.02, 0.38, 0.20 * side),
					0.05, feature_mat, Vector3(0.6, 1.2, 0.6))
		"grey_mane_scar":
			head_socket.add_child(feature)
			_sphere_mat(feature, head_pos + Vector3(-0.20, 0.02, 0),
				0.32, _skin_mat("part", dominant, coat_color,
					{"kind": "fur", "rim_color": rim_color}),
				Vector3(0.7, 1.05, 1.05))
			for i in range(2):
				_box_mat(feature, head_pos
					+ Vector3(0.24, -0.02 - 0.09 * i, 0.14),
					Vector3(0.16, 0.03, 0.04), feature_mat,
					Vector3(0, 0.4, -0.5))
		"mask_band":
			head_socket.add_child(feature)
			_box_mat(feature, head_pos + Vector3(0.16, 0.07, 0),
				Vector3(0.20, 0.18, 0.50), dark_mat)
			for side in [-1.0, 1.0]:
				_cone_mat(feature, head_pos
					+ Vector3(-0.08, 0.28, 0.16 * side),
					0.07, 0.20, dark_mat, Vector3(0.3 * side, 0, 0.1))
		"white_belly_cheek":
			torso.add_child(feature)
			_sphere_mat(feature, Vector3(0.10, 0.42, 0), 0.34,
				feature_mat, Vector3(1.1, 0.6, 0.72))
			for side in [-1.0, 1.0]:
				_sphere_mat(feature, Vector3(0.62, 0.92, 0.24 * side),
					0.08, _skin_mat("part", dominant,
						Color(1.0, 0.88, 0.30),
						{"rim_color": rim_color}),
					Vector3(0.8, 0.8, 0.5))
		"lightning_streaks":
			torso.add_child(feature)
			for side in [-1.0, 1.0]:
				_box_mat(feature, Vector3(-0.05, 0.92, 0.38 * side),
					Vector3(0.42, 0.05, 0.07), feature_mat,
					Vector3(0, 0.3 * side, -0.45))
				_box_mat(feature, Vector3(-0.28, 0.76, 0.40 * side),
					Vector3(0.30, 0.05, 0.07), feature_mat,
					Vector3(0, 0.3 * side, 0.55))
		"cloud_fluff_big_ears":
			torso.add_child(feature)
			for offset in [Vector3(0.18, 0.82, 0.20),
					Vector3(-0.25, 0.86, -0.15),
					Vector3(-0.02, 0.66, 0.30)]:
				_sphere_mat(feature, offset, 0.24, feature_mat)
			for side in [-1.0, 1.0]:
				_cone_mat(feature, Vector3(0.50, 1.30, 0.18 * side),
					0.12, 0.42, feature_mat, Vector3(0.3 * side, 0, 0.1))
		"lily_pad_warts":
			torso.add_child(feature)
			_cylinder_mat(feature, Vector3(-0.08, 0.98, 0), 0.26,
				0.05, _skin_mat("part", dominant, coat_color,
					{"kind": "leaf", "rim_color": rim_color}))
			var wart_mat := _skin_mat("glow", dominant,
				Color(0.85, 0.95, 0.80),
				{"emissive": Color(0.70, 0.95, 0.55),
				"emissive_energy": 0.25, "emissive_role": "mire"})
			for offset in [Vector3(0.28, 0.88, 0.26),
					Vector3(-0.38, 0.84, -0.22),
					Vector3(0.05, 0.78, 0.38)]:
				_sphere_mat(feature, offset, 0.09, wart_mat)
		"gradient_fin_frill":
			torso.add_child(feature)
			for i in range(3):
				_sphere_mat(feature, Vector3(0.40 - 0.40 * i,
					0.40, 0), 0.26,
					_skin_mat("part", dominant,
						coat_color.lightened(0.12 * i),
						{"rim_color": rim_color}),
					Vector3(1.1, 0.6, 0.75))
				_box_mat(feature, Vector3(0.40 - 0.40 * i,
					0.60, 0), Vector3(0.22, 0.22, 0.04),
					feature_mat, Vector3(0, 0, 0.3))
		"spiral_shell_eyestalks":
			torso.add_child(feature)
			for i in range(3):
				var ring := MeshInstance3D.new()
				var torus := TorusMesh.new()
				torus.inner_radius = 0.30 - 0.09 * i
				torus.outer_radius = 0.40 - 0.09 * i
				ring.mesh = torus
				ring.position = Vector3(-0.12 + 0.05 * i,
					0.92 + 0.10 * i, 0)
				ring.rotation = Vector3(PI / 2.0, 0, 0)
				ring.material_override = feature_mat if i % 2 == 0 \
					else dark_mat
				feature.add_child(ring)
			for side in [-1.0, 1.0]:
				_cylinder_mat(feature, Vector3(0.62, 0.95, 0.14 * side),
					0.035, 0.42, feature_mat, Vector3(0.2 * side, 0, -0.25))
				_sphere_mat(feature, Vector3(0.72, 1.18, 0.18 * side),
					0.06, dark_mat)
		_:
			torso.add_child(feature)
	if slither and feature_id in [
			"lily_pad_warts", "spiral_shell_eyestalks"]:
		feature.position.y -= 0.30


## Six hide silhouettes per docs/ART.md, one per hide part,
## worn on the back in the hide part own bloodline material
## so a foreign hide reads on any body. Segmented and dorsal
## on purpose: gaps and a narrow spine line leave flank
## pattern marks and the belly visible over the hide, never
## buried under one cap. Slither hides drop and stretch
## along the long low body. Mesh budget: nine to fourteen
## per hide, named HideMesh and HidePartMesh.
static func _build_hide(socket: Node3D, hide_id: String,
		dominant: String, rim_color: Color,
		body_color: Color, slither: bool) -> void:
	var bloodline := part_bloodline(hide_id, dominant)
	var base: Color = COLORS.get(bloodline, body_color)
	match hide_id:
		"char_skin":
			# Broken roof of blackened shards, emissive cracks
			# glowing in the gaps between plates.
			var char_mat := _skin_mat("hide", bloodline,
				Color(0.40, 0.27, 0.34),
				{"rim_color": rim_color, "lift": 0.12})
			var crack_mat := _skin_mat("glow", bloodline,
				Color(1.0, 0.45, 0.10),
				{"emissive": Color(1.0, 0.42, 0.08),
				"emissive_energy": 0.6, "emissive_role": "kiln"})
			for i in range(5):
				var x := 0.34 - 0.17 * i
				var shard := _box_mat(socket,
					Vector3(x, 1.01 + 0.03 * sin(float(i) * 1.2), 0),
					Vector3(0.20, 0.12, 0.62), char_mat,
					Vector3(0.10 * (1 if i % 2 == 0 else -1), 0,
						0.16 * (1 if i % 2 == 0 else -1)))
				if i == 2:
					shard.name = "HideMesh"
			for i in range(4):
				var crack := _box_mat(socket,
					Vector3(0.255 - 0.17 * i, 0.99, 0),
					Vector3(0.05, 0.09, 0.54), crack_mat,
					Vector3(0, 0, 0.1))
				if i == 1:
					crack.name = "HidePartMesh"
			for offset in [Vector3(0.18, 1.04, 0.16),
					Vector3(-0.22, 1.02, -0.14)]:
				_sphere_mat(socket, offset, 0.055, crack_mat)
		"sap_skin":
			# Smooth glossy dome, sap beads swelling and
			# dripping at the rim, leaf fringe between beads.
			var sap_mat := _skin_mat("hide", bloodline,
				Color(0.55, 0.72, 0.28).lerp(
					LIT.get(bloodline, Color.WHITE), 0.35),
				{"rim_color": rim_color})
			var bead_mat := _skin_mat("part", bloodline,
				Color(0.95, 0.72, 0.22),
				{"kind": "leaf", "clearcoat": 0.9,
				"roughness": 0.2, "rim_color": rim_color})
			var leaf_mat := _skin_mat("part", bloodline,
				base.darkened(0.1), {"kind": "leaf",
				"rim_color": rim_color})
			var dome := _sphere_mat(socket, Vector3(-0.05, 0.84, 0),
				0.40, sap_mat, Vector3(1.15, 0.52, 0.84))
			dome.name = "HideMesh"
			for x in [0.30, 0.0, -0.30]:
				for side in [-1.0, 1.0]:
					var bead := _sphere_mat(socket,
						Vector3(x, 0.74 if x == 0.0 else 0.80,
							0.35 * side), 0.09, bead_mat,
						Vector3(0.85, 1.25, 0.85))
					if x == 0.0 and side < 0.0:
						bead.name = "HidePartMesh"
					_box_mat(socket,
						Vector3(x - 0.15, 0.84, 0.35 * side),
						Vector3(0.16, 0.03, 0.10), leaf_mat,
						Vector3(0.6 * side, 0.3 * side, 0.2))
		"plating":
			# Stepped overlapping stone plates, front wall
			# tallest, bronze rivets, moss in the seams.
			var plate_mat := _skin_mat("hide", bloodline,
				Color(0.42, 0.40, 0.54), {"rim_color": rim_color})
			var rivet_mat := _skin_mat("part", bloodline,
				Color(0.72, 0.52, 0.28),
				{"kind": "metal", "rim_color": rim_color})
			var moss_mat := _skin_mat("part", "briar",
				Color(0.35, 0.60, 0.28), {"kind": "leaf",
				"rim_color": rim_color})
			for i in range(4):
				var plate := _box_mat(socket,
					Vector3(0.28 - 0.19 * i, 0.97 - 0.015 * i, 0),
					Vector3(0.30, 0.09, 0.68), plate_mat,
					Vector3(0, 0, -0.14))
				if i == 1:
					plate.name = "HideMesh"
			var wall := _box_mat(socket, Vector3(0.47, 0.84, 0),
				Vector3(0.10, 0.36, 0.62), plate_mat,
				Vector3(0, 0, -0.18))
			wall.name = "HidePartMesh"
			for offset in [Vector3(0.30, 1.03, 0.24),
					Vector3(0.30, 1.03, -0.24),
					Vector3(-0.08, 1.04, 0.24),
					Vector3(-0.08, 1.04, -0.24),
					Vector3(0.50, 0.96, 0.20),
					Vector3(0.50, 0.96, -0.20)]:
				_sphere_mat(socket, offset, 0.042, rivet_mat)
			for offset in [Vector3(0.18, 1.00, 0.30),
					Vector3(-0.20, 0.99, -0.30),
					Vector3(-0.38, 0.95, 0.26)]:
				_box_mat(socket, offset, Vector3(0.14, 0.04, 0.10),
					moss_mat, Vector3(0.3, 0.4, 0.1))
		"blood_scent":
			# Red dorsal spike ridge over a narrow fur mantle,
			# pale scar stripes on the flanks.
			var mantle_mat := _skin_mat("hide", bloodline,
				base.darkened(0.25), {"rim_color": rim_color})
			var spike_mat := _skin_mat("hide", bloodline,
				Color(0.65, 0.12, 0.18), {"rim_color": rim_color})
			var scar_mat := _skin_mat("part", bloodline,
				Color(0.88, 0.78, 0.72), {"kind": "cloth",
				"rim_color": rim_color})
			var mantle := _sphere_mat(socket,
				Vector3(-0.02, 0.86, 0), 0.40, mantle_mat,
				Vector3(1.2, 0.40, 0.64))
			mantle.name = "HidePartMesh"
			for i in range(5):
				var tall := 0.58 - 0.06 * absf(float(i) - 1.5)
				var spike := _cone_mat(socket,
					Vector3(0.34 - 0.17 * i, 1.10, 0),
					0.105, tall, spike_mat, Vector3(0, 0, -0.55))
				if i == 1:
					spike.name = "HideMesh"
			for i in range(3):
				for side in [-1.0, 1.0]:
					if i == 2 and side > 0.0:
						continue
					_box_mat(socket,
						Vector3(0.22 - 0.22 * i, 0.76, 0.30 * side),
						Vector3(0.20, 0.035, 0.045), scar_mat,
						Vector3(0, 0.4 * side, -0.6))
		"slipstream":
			# Swept flank fins in three feather pairs, dorsal
			# keel, streamers trailing behind.
			var fin_mat := _skin_mat("hide", bloodline, base,
				{"rim_color": rim_color})
			var vane_mat := _skin_mat("part", bloodline,
				LIT.get(bloodline, base), {"kind": "cloth",
				"rim_color": rim_color})
			var keel := _box_mat(socket, Vector3(-0.05, 0.98, 0),
				Vector3(0.66, 0.24, 0.05), fin_mat,
				Vector3(0, 0, 0.22))
			keel.name = "HidePartMesh"
			for i in range(3):
				for side in [-1.0, 1.0]:
					var fin := _box_mat(socket,
						Vector3(0.18 - 0.20 * i, 0.88 - 0.04 * i,
							(0.34 + 0.06 * i) * side),
						Vector3(0.46, 0.035, 0.20),
						fin_mat if i % 2 == 0 else vane_mat,
						Vector3(0.55 * side, -0.38 * side, 0.28))
					if i == 0 and side < 0.0:
						fin.name = "HideMesh"
			for side in [-1.0, 1.0]:
				_box_mat(socket, Vector3(-0.58, 0.92, 0.13 * side),
					Vector3(0.44, 0.03, 0.08), vane_mat,
					Vector3(0.2 * side, 0.25 * side, 0.30))
		"ooze":
			# Melting gel lumps, drip columns pulling down the
			# flanks, pearl bubbles rising off the top.
			var ooze_mat := _skin_mat("hide", bloodline,
				base.lightened(0.12), {"rim_color": rim_color})
			var bubble_mat := _skin_mat("glow", bloodline,
				Color(0.85, 0.95, 0.80),
				{"emissive": Color(0.70, 0.95, 0.55),
				"emissive_energy": 0.25, "emissive_role": "mire"})
			var coat := _sphere_mat(socket, Vector3(-0.05, 0.78, 0),
				0.44, ooze_mat, Vector3(1.15, 0.50, 0.86))
			coat.name = "HideMesh"
			for offset in [Vector3(0.22, 0.94, 0.14),
					Vector3(-0.08, 0.99, -0.12),
					Vector3(-0.36, 0.90, 0.16),
					Vector3(0.05, 0.92, -0.26)]:
				_sphere_mat(socket, offset, 0.17, ooze_mat,
					Vector3(1.0, 0.75, 1.0))
			for x in [0.26, -0.28]:
				for side in [-1.0, 1.0]:
					var drip := _sphere_mat(socket,
						Vector3(x, 0.60, 0.35 * side), 0.09,
						ooze_mat, Vector3(0.6, 1.7, 0.6))
					if x > 0.0 and side < 0.0:
						drip.name = "HidePartMesh"
			for offset in [Vector3(0.18, 1.06, 0.18),
					Vector3(-0.30, 1.02, -0.15),
					Vector3(-0.02, 1.12, 0.02)]:
				_sphere_mat(socket, offset, 0.07, bubble_mat)
		_:
			var cap := _sphere_mat(socket, Vector3(-0.05, 0.82, 0),
				0.42, _skin_mat("hide", bloodline, base,
					{"rim_color": rim_color}),
				Vector3(1.15, 0.5, 0.88))
			cap.name = "HideMesh"
	if slither:
		for child in socket.get_children():
			if child is Node3D:
				child.position.y -= 0.30
				child.position.x *= 1.18


## Tail seat from a relative offset. Slither plan stretches
## the tail long and low behind the ribbon body; standing
## plans arc it up. The pattern tail tip seat in
## _pattern_bleed mirrors these two plans.
static func _tail_pos(base: Vector3, rel: Vector3,
		slither: bool) -> Vector3:
	if slither:
		return base + Vector3(rel.x * 1.18, rel.y * 0.92, rel.z)
	return base + rel


## Six tail silhouettes per docs/ART.md, last of the 24
## parts. The tip shape names the quick skill: smokestack
## puffs, flower bud, stone club, red stinger flag, feather
## vane fan, translucent siphon bulb. Own bloodline material
## throughout so a foreign tail reads on any body. Named
## TailMesh (stem) and TailPartMesh (tip shape); the whole
## tail hangs on the Tail socket the rig wags. Mesh budget
## five to eight per tail.
static func _build_tail(socket: Node3D, tail_id: String,
		tail_base: Vector3, dominant: String,
		rim_color: Color, slither: bool) -> void:
	var bloodline := part_bloodline(tail_id, dominant)
	var tail_mat := _part_mat(tail_id, dominant, rim_color)
	var lit_mat := _skin_mat("part", bloodline,
		LIT.get(bloodline, Color.WHITE),
		{"rim_color": rim_color})
	match tail_id:
		"smoke_veil":
			# Smokestack: charred stack leaning back, grey
			# puffs drifting up and away, ember flecks inside.
			var stack := _cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.16, 0.14, 0),
					slither), 0.11, 0.52, tail_mat,
				Vector3(0, 0, 0.85))
			stack.name = "TailMesh"
			_torus_mat(socket,
				_tail_pos(tail_base, Vector3(-0.34, 0.32, 0),
					slither), 0.07, 0.13, lit_mat,
				Vector3(0, 0, 0.85))
			var puff_mat := _skin_mat("part", bloodline,
				Color(0.58, 0.57, 0.62),
				{"alpha": 0.82, "rim_color": rim_color})
			var puff_seats := [
				[Vector3(-0.42, 0.44, 0.02), 0.20],
				[Vector3(-0.58, 0.62, -0.08), 0.26],
				[Vector3(-0.78, 0.82, 0.06), 0.32]]
			for i in range(puff_seats.size()):
				var puff := _sphere_mat(socket,
					_tail_pos(tail_base, puff_seats[i][0],
						slither), puff_seats[i][1], puff_mat,
					Vector3(1.1, 0.85, 1.0))
				if i == 2:
					puff.name = "TailPartMesh"
			var ember_mat := _skin_mat("glow", bloodline,
				Color(1.0, 0.5, 0.12),
				{"emissive": Color(1.0, 0.45, 0.10),
				"emissive_energy": 0.6,
				"emissive_role": "kiln"})
			for offset in [Vector3(-0.58, 0.66, 0.14)]:
				_sphere_mat(socket,
					_tail_pos(tail_base, offset, slither),
					0.045, ember_mat)
		"pollen_puff":
			# Flower bud: two stem segments curving up, five
			# pink petals opening around a gold pollen heart,
			# leaf pair at the stem base.
			var stem := _cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.26, 0.24, 0),
					slither), 0.055, 0.66, tail_mat,
				Vector3(0, 0, 0.85))
			stem.name = "TailMesh"
			for side in [1.0]:
				_box_mat(socket,
					_tail_pos(tail_base,
						Vector3(-0.22, 0.14, 0.14 * side),
						slither), Vector3(0.26, 0.03, 0.12),
					lit_mat, Vector3(0.5 * side, 0.4 * side, 0.5))
			var petal_mat := _skin_mat("part", bloodline,
				Color(0.96, 0.62, 0.78),
				{"kind": "leaf", "rim_color": rim_color})
			var bud_center := Vector3(-0.56, 0.52, 0)
			for i in range(5):
				var angle := TAU * float(i) / 5.0
				_cone_mat(socket,
					_tail_pos(tail_base, bud_center + Vector3(
						-0.05, 0.13 * sin(angle),
						0.16 * cos(angle)), slither),
					0.115, 0.40, petal_mat,
					Vector3(cos(angle) * 0.9, 0,
						0.55 + 0.35 * sin(angle)))
			var heart := _sphere_mat(socket,
				_tail_pos(tail_base, bud_center, slither),
				0.145, _skin_mat("glow", bloodline,
					Color(0.98, 0.80, 0.30),
					{"emissive": Color(0.95, 0.72, 0.22),
					"emissive_energy": 0.35,
					"emissive_role": "briar"}))
			heart.name = "TailPartMesh"
		"upheave":
			# Club tail dragging low: thick two-segment drag,
			# cracked mossy stone block at the end, furrow
			# weight reads before the slam does.
			var drag := _cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.20, 0.02, 0),
					slither), 0.10, 0.52, tail_mat,
				Vector3(0, 0, 1.25))
			drag.name = "TailMesh"
			_cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.44, 0.06, 0),
					slither), 0.085, 0.34, tail_mat,
				Vector3(0, 0, 1.45))
			var block := _box_mat(socket,
				_tail_pos(tail_base, Vector3(-0.66, 0.16, 0),
					slither), Vector3(0.44, 0.42, 0.44),
				tail_mat, Vector3(0.12, 0.3, 0.10))
			block.name = "TailPartMesh"
			_box_mat(socket,
				_tail_pos(tail_base, Vector3(-0.86, 0.34, 0.14),
					slither), Vector3(0.22, 0.20, 0.22),
				tail_mat, Vector3(0.3, 0.5, 0.2))
			var crack_mat := _skin_mat("part", bloodline,
				Color(0.16, 0.15, 0.20),
				{"kind": "stone", "rim_color": rim_color})
			_box_mat(socket,
				_tail_pos(tail_base, Vector3(-0.66, 0.38, 0.05),
					slither), Vector3(0.36, 0.035, 0.05),
				crack_mat, Vector3(0, 0.4, 0.15))
			var moss_mat := _skin_mat("part", bloodline,
				Color(0.35, 0.60, 0.28),
				{"kind": "leaf", "rim_color": rim_color})
			for offset in [Vector3(-0.58, 0.40, -0.12)]:
				_box_mat(socket,
					_tail_pos(tail_base, offset, slither),
					Vector3(0.18, 0.045, 0.14), moss_mat,
					Vector3(0.2, 0.4, 0.1))
		"mark":
			# Thin hunting tail rising to a red stinger flag:
			# two slim segments, dark bands, flag cone and
			# pennant pointing back at the marked foe.
			var whip := _cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.20, 0.14, 0),
					slither), 0.045, 0.56, tail_mat,
				Vector3(0, 0, 0.95))
			whip.name = "TailMesh"
			_cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.46, 0.38, 0),
					slither), 0.035, 0.44, tail_mat,
				Vector3(0, 0, 0.55))
			var band_mat := _skin_mat("part", bloodline,
				Color(0.20, 0.12, 0.28),
				{"rim_color": rim_color})
			for offset in [Vector3(-0.42, 0.36, 0)]:
				_torus_mat(socket,
					_tail_pos(tail_base, offset, slither),
					0.028, 0.055, band_mat, Vector3(0, 0, 0.8))
			var flag_mat := _skin_mat("part", bloodline,
				Color(0.85, 0.15, 0.20),
				{"rim_color": rim_color})
			var stinger := _cone_mat(socket,
				_tail_pos(tail_base, Vector3(-0.64, 0.62, 0),
					slither), 0.09, 0.36, flag_mat,
				Vector3(0, 0, 0.85))
			stinger.name = "TailPartMesh"
			_box_mat(socket,
				_tail_pos(tail_base, Vector3(-0.78, 0.52, 0),
					slither), Vector3(0.34, 0.16, 0.025),
				flag_mat, Vector3(0, 0, -0.35))
		"tailwind":
			# Three feather vanes fanned wide, lit tips, so
			# the gust reads from behind and from the side.
			for i in range(3):
				var spread := float(i - 1)
				var vane := _box_mat(socket,
					_tail_pos(tail_base, Vector3(
						-0.42, 0.30 + 0.15 * spread,
						0.22 * spread), slither),
					Vector3(0.72, 0.035, 0.20), tail_mat,
					Vector3(0.45 * spread, -0.42 * spread, 0.38))
				if i == 1:
					vane.name = "TailMesh"
				var tip := _box_mat(socket,
					_tail_pos(tail_base, Vector3(
						-0.70, 0.42 + 0.17 * spread,
						0.32 * spread), slither),
					Vector3(0.30, 0.03, 0.16), lit_mat,
					Vector3(0.45 * spread, -0.42 * spread, 0.38))
				if i == 1:
					tip.name = "TailPartMesh"
		"siphon":
			# Tube tail curling up to a translucent bulb
			# reservoir, green fill inside, nozzle at the tip.
			var tube := _cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.20, 0.12, 0),
					slither), 0.06, 0.56, tail_mat,
				Vector3(0, 0, 1.0))
			tube.name = "TailMesh"
			_cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.46, 0.32, 0),
					slither), 0.05, 0.40, tail_mat,
				Vector3(0, 0, 0.5))
			var bulb := _sphere_mat(socket,
				_tail_pos(tail_base, Vector3(-0.64, 0.56, 0.16),
					slither), 0.23,
				_skin_mat("part", bloodline,
					Color(0.55, 0.85, 0.45),
					{"alpha": 0.72, "clearcoat": 0.8,
					"roughness": 0.2, "rim_color": rim_color}),
				Vector3(0.9, 1.15, 0.9))
			bulb.name = "TailPartMesh"
			_sphere_mat(socket,
				_tail_pos(tail_base, Vector3(-0.64, 0.47, 0.16),
					slither), 0.155,
				_skin_mat("glow", bloodline,
					Color(0.45, 0.95, 0.35),
					{"emissive": Color(0.40, 0.90, 0.30),
					"emissive_energy": 0.4,
					"emissive_role": "mire"}),
				Vector3(0.9, 0.8, 0.9))
			_cone_mat(socket,
				_tail_pos(tail_base, Vector3(-0.72, 0.74, 0.16),
					slither), 0.055, 0.24, lit_mat,
				Vector3(0, 0, 0.5))
			for offset in [Vector3(-0.52, 0.68, 0.24)]:
				_sphere_mat(socket,
					_tail_pos(tail_base, offset, slither),
					0.05, lit_mat)
		_:
			var plain := _cylinder_mat(socket,
				_tail_pos(tail_base, Vector3(-0.24, 0.16, 0),
					slither), 0.06, 0.62, tail_mat,
				Vector3(0, 0, 0.95))
			plain.name = "TailMesh"
			var tuft := _sphere_mat(socket,
				_tail_pos(tail_base, Vector3(-0.52, 0.42, 0),
					slither), 0.11, lit_mat)
			tuft.name = "TailPartMesh"


## Build a body for a creature dictionary. Facing is +X local.
## Application order: plan, dominant material, species coat,
## hide, parts in their own bloodline colors, pattern bleed
## over the coat, forbidden or apex marks, trait tells, eyes
## last. quality "phone" is the default every existing caller
## gets; "portrait" adds body clearcoat and iris glint for
## title, lab and roster cards without flipping the one
## global texture pin.
static func build(creature: Dictionary, hide_plate: bool = false,
		quality: String = "phone") -> Node3D:
	ensure_quality()
	var root := Node3D.new()
	root.set_script(Rig)
	root.name = "Body_%s" % creature.get("id", "creature")
	var rig := Node3D.new()
	rig.name = "Rig"
	root.add_child(rig)
	var sockets := {}
	for socket_name in ["Torso", "Hide", "Head", "Limbs", "Tail"]:
		var socket := Node3D.new()
		socket.name = socket_name
		rig.add_child(socket)
		sockets[socket_name] = socket
	var dominant := String(creature.get("dominant", "kiln"))
	var second := String(creature.get("second", ""))
	var look: Dictionary = creature.get("look", {})
	var blend_ratio := float(look.get("pattern_ratio", 0.34)) \
		if second != "" else 0.0
	var signature := Bloodlines.signature_for(dominant, second)
	var forbidden := bool(signature.get("forbidden", false))
	var apex := second != "" and second == dominant
	var species_name := String(creature.get("species", ""))
	# Look genome consumption: posture species carries the
	# plan and signature feature, skin species carries the
	# coat, ear source grafts its ears. No genome (wild, pure,
	# old saves) reads as the creature own species throughout.
	var posture_species := String(look.get(
		"posture_species", species_name))
	if posture_species == "":
		posture_species = species_name
	var skin_species := String(look.get(
		"skin_species", species_name))
	if skin_species == "":
		skin_species = species_name
	var ear_source := String(look.get(
		"ear_source", species_name))
	if ear_source == "":
		ear_source = species_name
	var skin := SkinData.skin_for(skin_species)
	var posture_skin := SkinData.skin_for(posture_species)
	var ear_skin := SkinData.skin_for(ear_source)
	var graft_ears := ear_source != posture_species \
		and String(ear_skin.get("ear", "")) not in ["", "none"]
	var body_color: Color = body_tint(dominant, second, blend_ratio)
	if not skin.is_empty():
		body_color = body_color.lerp(skin["coat_color"],
			float(skin.get("coat_blend", 0.0)))
	# Rim color: second bloodline on a chimera so rim and ring
	# agree, own lit when pure, gold when forbidden.
	var rim_color: Color = GOLD if forbidden else \
		RIM_COLORS.get(second, RIM_COLORS.get(dominant, Color.WHITE)) \
		if second != "" and not apex else \
		RIM_COLORS.get(dominant, Color.WHITE)
	var rim_amount := RimLight.strength(dominant, second,
		forbidden, apex)
	var body_opts := {"rim_color": rim_color,
		"rim_amount": rim_amount}
	if quality == "portrait":
		body_opts["clearcoat"] = 0.35
	var body_mat := _skin_mat("body", dominant, body_color, body_opts)
	var given_parts = creature.get("parts", {})
	var parts: Dictionary = given_parts if given_parts is Dictionary else {}
	var limbs := String(parts.get("limbs", ""))
	root.set("limbs_part", limbs)
	var slither := limbs == "slither"
	var torso: Node3D = sockets["Torso"]

	# Torso. Slither stretches long and low; everyone else stands.
	var torso_mesh: MeshInstance3D
	if slither:
		torso_mesh = _sphere_mat(torso, Vector3(0, 0.28, 0), 0.42,
			body_mat, Vector3(1.7, 0.65, 0.8))
	else:
		torso_mesh = _sphere_mat(torso, Vector3(0, 0.62, 0), 0.42,
			body_mat, Vector3(1.25, 0.95, 0.85))
	torso_mesh.name = "TorsoMesh"

	# Dominant bloodline silhouette: read the animal before the
	# nameplate. Proportions blend toward the second bloodline;
	# the crest is the dominant's alone, in dominant material.
	torso.scale = torso_scale(dominant, second, blend_ratio)
	var crest_mat := _skin_mat("part", dominant,
		COLORS.get(dominant, Color.WHITE).lerp(
			LIT.get(dominant, Color.WHITE), 0.25),
		{"rim_color": rim_color})
	match dominant:
		"kiln":
			_cone_mat(torso, Vector3(-0.1, 1.22, 0), 0.14, 0.5,
				_skin_mat("glow", dominant, Color(1.0, 0.5, 0.12),
					{"emissive": Color(1.0, 0.45, 0.10),
					"emissive_energy": 0.5,
					"emissive_role": "kiln"}))
		"briar":
			var bark_mat := _skin_mat("part", dominant,
				Color(0.42, 0.32, 0.20), {"rim_color": rim_color})
			for side in [-1.0, 1.0]:
				_cylinder_mat(torso, Vector3(0.45, 1.3, 0.22 * side),
					0.035, 0.55, bark_mat, Vector3(0.7 * side, 0, -0.4))
		"fang":
			for i in range(3):
				_cone_mat(torso, Vector3(0.25 - 0.25 * i, 1.08, 0),
					0.08, 0.36, crest_mat, Vector3(0, 0, -0.45))
		"gale":
			_box_mat(torso, Vector3(-0.15, 1.14, 0),
				Vector3(0.52, 0.26, 0.05), crest_mat,
				Vector3(0, 0, 0.35))
		"mire":
			var bubble_mat := _skin_mat("glow", dominant,
				Color(0.85, 0.95, 0.80),
				{"emissive": Color(0.70, 0.95, 0.55),
				"emissive_energy": 0.25, "emissive_role": "mire"})
			for offset in [Vector3(0.2, 1.0, 0.2),
					Vector3(-0.3, 0.95, -0.15)]:
				_sphere_mat(torso, offset, 0.13, bubble_mat)

	# Species coat and signature feature, under everything the
	# second bloodline will bleed over it.
	var head_pos := Vector3(0.55, 0.95, 0) if not slither \
		else Vector3(0.72, 0.48, 0)
	var tail_base := Vector3(-0.55, 0.72, 0) if not slither \
		else Vector3(-0.75, 0.35, 0)
	var coat_skin := skin.duplicate()
	if second != "" and String(coat_skin.get("coat", "")) == "gradient":
		coat_skin["coat"] = "plain" # pattern belly covers it
	_species_coat(torso, sockets["Head"], coat_skin,
		posture_skin, dominant, rim_color, head_pos, slither,
		graft_ears)
	if graft_ears:
		_genome_ears(sockets["Head"], ear_skin, head_pos,
			rim_color)

	# Hide: the passive worn on the back, six silhouettes in
	# the hide part own bloodline kind and color. Sap skin on
	# a Shell body is glossy leaf over stone; that is the
	# recipe showing.
	var hide_id := String(parts.get("hide", ""))
	_build_hide(sockets["Hide"], hide_id, dominant, rim_color,
		body_color, slither)

	# Head, forward and up: six silhouettes per ART.md, skull
	# and weapon shape in the head part own bloodline, so the
	# recipe reads on a foreign body.
	var head_id := String(parts.get("head", ""))
	_build_head(sockets["Head"], head_id, head_pos, dominant,
		rim_color)

	# Limbs: how it moves, worn where it moves, in the limbs
	# part bloodline. Legs darken that color, never the body's.
	_build_limbs(sockets["Limbs"], limbs, dominant,
		rim_color, body_color)
	# Tail: the quick skill, worn behind, six silhouettes in
	# the tail part own bloodline, tip shape naming the skill.
	# Tail tip genome names the tail built; fusion writes it
	# from the chosen tail part, so preview and child agree.
	var tail_id := String(look.get("tail_tip", ""))
	if tail_id == "":
		tail_id = String(parts.get("tail", ""))
	_build_tail(sockets["Tail"], tail_id, tail_base, dominant,
		rim_color, slither)

	# Pattern bleed over the coat, shaped per second bloodline.
	# Forbidden gold veins thread the marks; the signature
	# table, not a hardcoded pair list, says what is forbidden.
	var mark_seats: Array = []
	if second != "":
		mark_seats = _pattern_bleed(torso, sockets["Limbs"],
			sockets["Tail"], second, blend_ratio, rim_color,
			slither, apex, tail_base)
	if forbidden:
		var veins := Node3D.new()
		veins.name = "GoldVeins"
		torso.add_child(veins)
		var vein_mat := _skin_mat("glow", dominant, GOLD,
			{"emissive": GOLD, "emissive_energy": 0.4,
			"emissive_role": "forbidden"})
		var vein_seats: Array = mark_seats.slice(0, 3) \
			if not mark_seats.is_empty() else _mark_offsets(3, slither)
		for seat in vein_seats:
			_box_mat(veins, seat + Vector3(0, 0.05, 0),
				Vector3(0.20, 0.035, 0.035), vein_mat,
				Vector3(0, 0.4 * signf(seat.z), -0.5))

	# Tier reads in size; signature reads as an aura ring in the
	# second bloodline color, gold when forbidden, doubled and
	# own-lit when apex. Forbidden pairs wear a gold crown.
	var tier := int(creature.get("tier", 1))
	rig.scale = Vector3.ONE * (1.0 + 0.13 * float(tier - 1))
	if posture_species != "":
		for bloodline in Creatures.SPECIES:
			var plan_found := false
			for entry in Creatures.SPECIES[bloodline]:
				if String(entry["name"]) == posture_species:
					rig.scale *= entry["plan"]
					plan_found = true
					break
			if plan_found:
				break
	root.set("base_scale", rig.scale)
	root.call("configure", {"dominant": dominant,
		"second": second, "parts": parts,
		"trait": String(creature.get("trait", "")),
		"tier": tier,
		"job": String(creature.get("job", ""))})
	if second != "":
		var ring_color: Color = GOLD if forbidden else \
			LIT.get(dominant, Color.WHITE) if apex else \
			COLORS.get(second, Color.WHITE)
		var ring_role := "forbidden" if forbidden else "signature"
		for ring_index in range(2 if apex else 1):
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.52 + 0.10 * ring_index
			torus.outer_radius = 0.60 + 0.10 * ring_index
			ring.mesh = torus
			ring.position = Vector3(0, 0.06 + 0.05 * ring_index, 0)
			ring.material_override = _skin_mat("glow",
				dominant if apex else second, ring_color,
				{"emissive": ring_color, "emissive_energy": 0.35,
				"emissive_role": ring_role})
			ring.name = "SignatureRing" if ring_index == 0 \
				else "SignatureRing2"
			root.add_child(ring)
		if forbidden:
			var crown := Node3D.new()
			crown.name = "ForbiddenCrown"
			crown.position = Vector3(head_pos.x,
				head_pos.y + head_crown_lift(head_id), 0)
			sockets["Head"].add_child(crown)
			var crown_mat := _skin_mat("part", dominant, GOLD,
				{"kind": "metal", "emissive": GOLD,
				"emissive_energy": 0.4,
				"emissive_role": "forbidden",
				"rim_color": GOLD})
			var spike_mesh := CylinderMesh.new()
			spike_mesh.top_radius = 0.0
			spike_mesh.bottom_radius = 0.05
			spike_mesh.height = 0.28
			spike_mesh.material = crown_mat
			var spikes := MultiMesh.new()
			spikes.transform_format = MultiMesh.TRANSFORM_3D
			spikes.mesh = spike_mesh
			spikes.instance_count = 5
			for i in range(5):
				var angle := TAU * float(i) / 5.0
				spikes.set_instance_transform(i,
					Transform3D(Basis.IDENTITY, Vector3(
						0.16 * cos(angle), 0,
						0.16 * sin(angle))))
			var crown_spikes := MultiMeshInstance3D.new()
			crown_spikes.name = "CrownSpikes"
			crown_spikes.multimesh = spikes
			crown.add_child(crown_spikes)

	# Eyes last, on top of everything: white, iris in the
	# second bloodline (or dominant), pupil shaped by the head
	# part, catchlight. Each eye hangs on its own named pivot
	# so the rig can blink it (scale y) without moving it.
	var iris_color: Color = COLORS.get(String(look.get("iris",
		second if second != "" else dominant)), body_color)
	for side in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.name = "EyeL" if side < 0.0 else "EyeR"
		var eye_offset := head_eye_offset(head_id)
		eye.position = head_pos + Vector3(eye_offset.x,
			eye_offset.y, eye_offset.z * side)
		sockets["Head"].add_child(eye)
		_sphere_mat(eye, Vector3.ZERO, 0.075,
			_skin_mat("eye", dominant, Color(0.97, 0.96, 0.92)))
		var iris_opts := {}
		if quality == "portrait":
			iris_opts = {"emissive": iris_color,
				"emissive_energy": 0.2, "emissive_role": "iris"}
		_sphere_mat(eye, Vector3(0.045, 0.0, 0.02 * side), 0.048,
			_skin_mat("eye", dominant, iris_color.darkened(0.1),
				iris_opts))
		var pupil := _sphere_mat(eye,
			Vector3(0.075, 0.0, 0.03 * side), 0.026,
			_skin_mat("eye", dominant, Color(0.05, 0.05, 0.08)),
			pupil_scale(head_id))
		pupil.name = "Pupil"
		_sphere_mat(eye, Vector3(0.085, 0.035, 0.045 * side),
			0.014, _skin_mat("eye", dominant,
				Color(0.99, 0.99, 0.97)))

	# True joint pivots: move socket origin to the joint, shift
	# children back, so rig rotations bend at neck, shoulder,
	# hip and tail base instead of the ground.
	_pivot(sockets["Head"], Vector3(0.5, 0.9, 0))
	_pivot(sockets["Limbs"], Vector3(0, 0.45, 0))
	_pivot(sockets["Tail"], Vector3(-0.5, 0.65, 0))
	_pivot(sockets["Hide"], Vector3(0, 0.75, 0))

	# Smoke Veil shell: hidden until the status is on, then the
	# veiled creature visibly sits inside translucent smoke.
	var shell := _sphere(root, Vector3(0, 0.78, 0), 0.80,
		Color(0.62, 0.62, 0.66, 0.20), Vector3(1.0, 1.08, 1.0))
	shell.name = "SmokeShell"
	# Cloud puffs orbit the shell so the veil reads as smoke
	# with weather in it, not a glass dome. The rig turns
	# this ring slowly while the status persists.
	var puffs := Node3D.new()
	puffs.name = "SmokePuffs"
	shell.add_child(puffs)
	for i in range(7):
		var puff_angle := TAU * float(i) / 7.0
		_sphere(puffs, Vector3(0.72 * cos(puff_angle),
			-0.23 + 0.42 * float(i % 3) / 2.0,
			0.72 * sin(puff_angle)), 0.36,
			Color(0.78, 0.78, 0.84, 0.58),
			Vector3(1.25, 0.72, 1.0))
	shell.visible = false

	# Status tells, hidden until apply_status_tells earns them.
	# Flames lick up the sides, poison bubbles at the shoulders,
	# bleed drips low, roots grip the legs, a mark reticle hangs
	# overhead, stun stars orbit the head. Shape and place
	# differ per status, so color is never the only signal.
	var burn_tell := Node3D.new()
	burn_tell.name = "BurnTell"
	root.add_child(burn_tell)
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		_cone(burn_tell, Vector3(0.45 * cos(angle), 0.55, 0.38 * sin(angle)),
			0.11, 0.42, Color(1.0, 0.45, 0.10, 0.85))
	var poison_tell := Node3D.new()
	poison_tell.name = "PoisonTell"
	root.add_child(poison_tell)
	for offset in [Vector3(0.35, 1.05, 0.25), Vector3(-0.3, 1.15, -0.2),
			Vector3(0.0, 1.3, 0.3)]:
		_sphere(poison_tell, offset, 0.12, Color(0.45, 0.95, 0.35, 0.75))
	var bleed_tell := Node3D.new()
	bleed_tell.name = "BleedTell"
	root.add_child(bleed_tell)
	for i in range(3):
		_cone(bleed_tell, Vector3(0.3 - 0.3 * i, 0.28, 0.34),
			0.07, 0.26, Color(0.85, 0.12, 0.18), Vector3(PI, 0, 0))
	var root_tell := Node3D.new()
	root_tell.name = "RootTell"
	root.add_child(root_tell)
	for x in [0.32, -0.32]:
		for side in [-1.0, 1.0]:
			_cylinder(root_tell, Vector3(x, 0.22, 0.26 * side), 0.05, 0.5,
				Color(0.20, 0.45, 0.18), Vector3(0.5 * side, 0, 0.4))
	var mark_tell := Node3D.new()
	mark_tell.name = "MarkTell"
	mark_tell.position = Vector3(0, 1.45, 0)
	root.add_child(mark_tell)
	var reticle := MeshInstance3D.new()
	var reticle_mesh := TorusMesh.new()
	reticle_mesh.inner_radius = 0.26
	reticle_mesh.outer_radius = 0.32
	reticle.mesh = reticle_mesh
	reticle.material_override = _mat(Color(0.95, 0.20, 0.25))
	mark_tell.add_child(reticle)
	_box(mark_tell, Vector3.ZERO, Vector3(0.72, 0.05, 0.05),
		Color(0.95, 0.20, 0.25))
	_box(mark_tell, Vector3.ZERO, Vector3(0.05, 0.05, 0.72),
		Color(0.95, 0.20, 0.25))
	# The point: a cone under the reticle aims at the foe, so
	# mark reads as chosen, not merely decorated.
	_cone(mark_tell, Vector3(0, -0.28, 0), 0.13, 0.34,
		Color(0.95, 0.20, 0.25), Vector3(PI, 0, 0))
	var stun_tell := Node3D.new()
	stun_tell.name = "StunTell"
	stun_tell.position = Vector3(0, 1.35, 0)
	root.add_child(stun_tell)
	for i in range(3):
		var star_angle := TAU * float(i) / 3.0
		_cone(stun_tell, Vector3(0.34 * cos(star_angle), 0.0,
			0.34 * sin(star_angle)), 0.09, 0.26, Color(1.0, 0.85, 0.25))
	# Persistent state tells, hidden until apply_state_tells
	# earns them. Heat stacks orbit as ember pips at shoulder
	# height; the shield is a gold dome with a waist ring, a
	# different shape and color from the grey smoke shell.
	var heat_tell := Node3D.new()
	heat_tell.name = "HeatTell"
	root.add_child(heat_tell)
	for i in range(3):
		var pip_angle := TAU * float(i) / 3.0
		var pip := Node3D.new()
		pip.name = "Pip%d" % i
		pip.position = Vector3(0.62 * cos(pip_angle), 0.95,
			0.62 * sin(pip_angle))
		heat_tell.add_child(pip)
		_sphere(pip, Vector3.ZERO, 0.10, Color(1.0, 0.55, 0.12, 0.92))
		_cone(pip, Vector3(0, 0.16, 0), 0.06, 0.20,
			Color(1.0, 0.78, 0.25, 0.9))
	var shield_tell := Node3D.new()
	shield_tell.name = "ShieldTell"
	root.add_child(shield_tell)
	_sphere(shield_tell, Vector3(0, 0.72, 0), 0.74,
		Color(1.0, 0.84, 0.35, 0.20), Vector3(1.0, 1.05, 1.0))
	var shield_ring := MeshInstance3D.new()
	var shield_torus := TorusMesh.new()
	shield_torus.inner_radius = 0.68
	shield_torus.outer_radius = 0.75
	shield_ring.mesh = shield_torus
	shield_ring.position = Vector3(0, 0.42, 0)
	shield_ring.material_override = _mat(Color(1.0, 0.84, 0.35, 0.75))
	shield_tell.add_child(shield_ring)
	# Reaction and ceremony tells, hidden until earned.
	# Hit flash is an overlay shell: it never mutates a body
	# material, so overlapping hits cannot capture a lightened
	# albedo and leave a creature washed out.
	var flash_tell := Node3D.new()
	flash_tell.name = "HitFlashTell"
	root.add_child(flash_tell)
	var flash_shell := _sphere(flash_tell, Vector3(0, 0.72, 0),
		0.66, Color(1.0, 0.96, 0.88, 0.0), Vector3(1.0, 1.05, 1.0))
	flash_shell.name = "FlashShell"
	(flash_shell.material_override as StandardMaterial3D) \
		.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_tell.visible = false
	# Poise crack: a shard ring that bursts outward on break.
	var crack_tell := Node3D.new()
	crack_tell.name = "PoiseCrackTell"
	crack_tell.position = Vector3(0, 0.95, 0)
	root.add_child(crack_tell)
	for i in range(8):
		var crack_angle := TAU * float(i) / 8.0
		_cone(crack_tell, Vector3(0.55 * cos(crack_angle), 0,
			0.55 * sin(crack_angle)), 0.09, 0.42,
			Color(0.65, 0.90, 1.0, 0.95),
			Vector3(sin(crack_angle) * 1.2, 0,
				-cos(crack_angle) * 1.2))
	crack_tell.visible = false
	# Keep heart: two lobes and a point, pink against any coat.
	var keep_tell := Node3D.new()
	keep_tell.name = "KeepTell"
	keep_tell.position = Vector3(0, 1.78, 0)
	root.add_child(keep_tell)
	_sphere(keep_tell, Vector3(0, 0.08, 0.11), 0.13,
		Color(1.0, 0.38, 0.55))
	_sphere(keep_tell, Vector3(0, 0.08, -0.11), 0.13,
		Color(1.0, 0.38, 0.55))
	_cone(keep_tell, Vector3(0, -0.10, 0), 0.20, 0.34,
		Color(1.0, 0.38, 0.55), Vector3(PI, 0, 0))
	keep_tell.visible = false
	# KO sleep drift: three Z shapes built from bars, rising
	# and fading in the rig. Down for a day, never death.
	var ko_tell := Node3D.new()
	ko_tell.name = "KoTell"
	root.add_child(ko_tell)
	for z_i in range(3):
		var zed := Node3D.new()
		zed.name = "Zed%d" % z_i
		ko_tell.add_child(zed)
		var zc := Color(0.82, 0.88, 1.0, 0.9)
		_box(zed, Vector3(0, 0.11, 0), Vector3(0.05, 0.05, 0.26), zc)
		_box(zed, Vector3(0, -0.11, 0), Vector3(0.05, 0.05, 0.26), zc)
		_box(zed, Vector3.ZERO, Vector3(0.05, 0.05, 0.30), zc,
			Vector3(0.72, 0, 0))
	ko_tell.visible = false
	# Slow drag bands and hold ground chevrons: shape first,
	# so a slowed or braced body reads with color ignored.
	var slow_tell := Node3D.new()
	slow_tell.name = "SlowTell"
	root.add_child(slow_tell)
	for i in range(3):
		var band := MeshInstance3D.new()
		var band_mesh := TorusMesh.new()
		band_mesh.inner_radius = 0.52 - 0.07 * float(i)
		band_mesh.outer_radius = 0.60 - 0.07 * float(i)
		band.mesh = band_mesh
		band.position = Vector3(0, 0.24 + 0.30 * float(i), 0)
		band.material_override = _mat(Color(0.45, 0.70, 1.0, 0.75))
		slow_tell.add_child(band)
	slow_tell.visible = false
	var hold_tell := Node3D.new()
	hold_tell.name = "HoldTell"
	root.add_child(hold_tell)
	for i in range(4):
		var hold_angle := TAU * float(i) / 4.0 + PI / 4.0
		_cone(hold_tell, Vector3(0.72 * cos(hold_angle), 0.10,
			0.72 * sin(hold_angle)), 0.14, 0.34,
			Color(1.0, 0.84, 0.35, 0.95),
			Vector3(sin(hold_angle) * 0.9, 0,
				-cos(hold_angle) * 0.9))
	var hold_ring := MeshInstance3D.new()
	var hold_mesh := TorusMesh.new()
	hold_mesh.inner_radius = 0.62
	hold_mesh.outer_radius = 0.70
	hold_ring.mesh = hold_mesh
	hold_ring.position = Vector3(0, 0.06, 0)
	hold_ring.material_override = _mat(Color(1.0, 0.84, 0.35, 0.85))
	hold_tell.add_child(hold_ring)
	hold_tell.visible = false
	# Capture cinch ring and victory motes ride the ceremony
	# beats the rig already times.
	var capture_tell := Node3D.new()
	capture_tell.name = "CaptureTell"
	root.add_child(capture_tell)
	for ring_y in [0.35, 0.75, 1.10]:
		var cinch := MeshInstance3D.new()
		var cinch_mesh := TorusMesh.new()
		cinch_mesh.inner_radius = 0.58
		cinch_mesh.outer_radius = 0.65
		cinch.mesh = cinch_mesh
		cinch.position = Vector3(0, ring_y, 0)
		cinch.material_override = _mat(Color(0.95, 0.85, 0.40, 0.95))
		capture_tell.add_child(cinch)
	capture_tell.visible = false
	# Net window: a gold net ring with weighted beads and
	# down chevrons hovering over prey a net can take now.
	# Shape says net, pulse speed says how long is left.
	var net_window := Node3D.new()
	net_window.name = "NetWindowTell"
	net_window.position = Vector3(0, 2.05, 0)
	root.add_child(net_window)
	var nw_ring := MeshInstance3D.new()
	var nw_mesh := TorusMesh.new()
	nw_mesh.inner_radius = 0.46
	nw_mesh.outer_radius = 0.55
	nw_ring.mesh = nw_mesh
	nw_ring.material_override = _mat(Color(1.0, 0.84, 0.25, 0.95))
	net_window.add_child(nw_ring)
	for i in range(3):
		var nw_cord := MeshInstance3D.new()
		var nw_box := BoxMesh.new()
		nw_box.size = Vector3(0.92, 0.035, 0.035)
		nw_cord.mesh = nw_box
		nw_cord.material_override = _mat(Color(1.0, 0.84, 0.25, 0.9))
		nw_cord.rotation.y = PI * float(i) / 3.0
		net_window.add_child(nw_cord)
	for i in range(8):
		var nw_angle := TAU * float(i) / 8.0
		_sphere(net_window, Vector3(0.50 * cos(nw_angle), -0.05,
			0.50 * sin(nw_angle)), 0.065,
			Color(1.0, 0.84, 0.25, 0.95))
	for i in range(4):
		var nw_angle2 := TAU * float(i) / 4.0 + PI / 4.0
		_cone(net_window, Vector3(0.34 * cos(nw_angle2), -0.30,
			0.34 * sin(nw_angle2)), 0.09, 0.26,
			Color(1.0, 0.84, 0.25, 0.95), Vector3(PI, 0, 0))
	net_window.visible = false
	var victory_tell := Node3D.new()
	victory_tell.name = "VictoryTell"
	root.add_child(victory_tell)
	for i in range(8):
		var mote_angle := TAU * float(i) / 8.0
		_sphere(victory_tell, Vector3(0.68 * cos(mote_angle),
			0.75 + 0.35 * float(i % 3) / 2.0,
			0.68 * sin(mote_angle)), 0.07,
			Color(1.0, 0.88, 0.35, 0.95))
	victory_tell.visible = false
	# Hide tells, hidden until apply_hide_tell earns them.
	# Shape and place differ per passive, so color is never the
	# only signal: char embers along the spine, sap motes
	# rising off the back, plating as a pale front guard (the
	# side it actually protects), blood scent wisps reaching
	# forward over the head, slipstream as a translucent
	# afterimage trailing behind, ooze dripping low at the
	# flanks.
	var char_tell := Node3D.new()
	char_tell.name = "CharTell"
	root.add_child(char_tell)
	for i in range(4):
		_cone(char_tell, Vector3(0.32 - 0.22 * i, 1.06, 0),
			0.07, 0.26, Color(1.0, 0.50, 0.12, 0.9))
	var sap_tell := Node3D.new()
	sap_tell.name = "SapTell"
	root.add_child(sap_tell)
	for offset in [Vector3(0.25, 1.15, 0.18), Vector3(-0.05, 1.30, -0.15),
			Vector3(-0.35, 1.18, 0.12)]:
		_sphere(sap_tell, offset, 0.07, Color(0.55, 0.95, 0.45, 0.8))
	var plating_tell := Node3D.new()
	plating_tell.name = "PlatingTell"
	root.add_child(plating_tell)
	for i in range(3):
		_box(plating_tell, Vector3(0.62, 0.72, (i - 1) * 0.30),
			Vector3(0.08, 0.62, 0.26), Color(0.92, 0.90, 0.82, 0.55),
			Vector3(0, (1 - i) * 0.45, 0))
	var scent_tell := Node3D.new()
	scent_tell.name = "BloodScentTell"
	root.add_child(scent_tell)
	for i in range(3):
		_cone(scent_tell, Vector3(0.78 + 0.16 * i, 1.12 + 0.07 * i, 0),
			0.06, 0.24, Color(0.85, 0.15, 0.22, 0.85),
			Vector3(0, 0, -PI / 2.0))
	var slip_tell := Node3D.new()
	slip_tell.name = "SlipstreamTell"
	root.add_child(slip_tell)
	_sphere(slip_tell, Vector3(-0.55, 0.70, 0), 0.42,
		Color(0.55, 0.80, 1.0, 0.30), Vector3(1.25, 0.95, 0.85))
	for side in [-1.0, 1.0]:
		_box(slip_tell, Vector3(-0.85, 0.85, 0.30 * side),
			Vector3(0.70, 0.04, 0.10), Color(0.65, 0.88, 1.0, 0.6))
	var ooze_tell := Node3D.new()
	ooze_tell.name = "OozeTell"
	root.add_child(ooze_tell)
	for offset in [Vector3(0.30, 0.34, 0.40), Vector3(-0.25, 0.30, -0.40),
			Vector3(0.0, 0.26, 0.44)]:
		_sphere(ooze_tell, offset, 0.09, Color(0.45, 0.80, 0.55, 0.85),
			Vector3(0.8, 1.7, 0.8))
	for tell in [burn_tell, poison_tell, bleed_tell, root_tell,
			mark_tell, stun_tell, heat_tell, shield_tell,
			char_tell, sap_tell, plating_tell, scent_tell,
			slip_tell, ooze_tell]:
		tell.visible = false

	# Trait tells, one per rare trait, shown only for the trait
	# this creature actually holds: swept fins for Quickblood,
	# stone plates low on the belly for Stonebelly, gold stride
	# bands at the feet for Longstride, voice rings ahead of the
	# head for Far Voice, a sprout on the back for Green Thumb,
	# a pale crescent over the shoulder for Tireless.
	var quick_tell := Node3D.new()
	quick_tell.name = "QuickbloodTell"
	root.add_child(quick_tell)
	for i in range(3):
		_cone(quick_tell, Vector3(0.28 - 0.30 * i, 1.04, 0),
			0.09, 0.46, Color(0.55, 0.90, 1.0, 0.9),
			Vector3(0, 0, 1.15))
	var stone_tell := Node3D.new()
	stone_tell.name = "StonebellyTell"
	root.add_child(stone_tell)
	for i in range(3):
		_box(stone_tell, Vector3(0.34 - 0.34 * i, 0.34, 0),
			Vector3(0.30, 0.34, 0.72), Color(0.62, 0.58, 0.50),
			Vector3(0, 0, (i - 1) * 0.18))
	var stride_tell := Node3D.new()
	stride_tell.name = "LongstrideTell"
	root.add_child(stride_tell)
	for x in [0.32, -0.32]:
		for side in [-1.0, 1.0]:
			var band := MeshInstance3D.new()
			var band_mesh := TorusMesh.new()
			band_mesh.inner_radius = 0.11
			band_mesh.outer_radius = 0.16
			band.mesh = band_mesh
			band.position = Vector3(x, 0.10, 0.26 * side)
			band.material_override = _mat(Color(1.0, 0.84, 0.25))
			stride_tell.add_child(band)
	var voice_tell := Node3D.new()
	voice_tell.name = "FarVoiceTell"
	root.add_child(voice_tell)
	for i in range(2):
		var voice_ring := MeshInstance3D.new()
		var voice_mesh := TorusMesh.new()
		voice_mesh.inner_radius = 0.16 + 0.13 * i
		voice_mesh.outer_radius = 0.21 + 0.13 * i
		voice_ring.mesh = voice_mesh
		voice_ring.position = Vector3(0.92 + 0.24 * i, 1.02, 0)
		voice_ring.rotation = Vector3(0, PI / 2.0, 0)
		voice_ring.material_override = _mat(
			Color(0.85, 0.70, 1.0, 0.85 - 0.3 * i))
		voice_tell.add_child(voice_ring)
	var thumb_tell := Node3D.new()
	thumb_tell.name = "GreenThumbTell"
	root.add_child(thumb_tell)
	_cylinder(thumb_tell, Vector3(-0.05, 1.16, 0), 0.035, 0.34,
		Color(0.25, 0.60, 0.25))
	for side in [-1.0, 1.0]:
		_sphere(thumb_tell, Vector3(-0.05, 1.38, 0.14 * side),
			0.13, Color(0.40, 0.85, 0.35), Vector3(0.7, 0.35, 1.4))
	var tireless_tell := Node3D.new()
	tireless_tell.name = "TirelessTell"
	root.add_child(tireless_tell)
	for i in range(5):
		var crescent_angle := -1.1 + 0.55 * i
		_sphere(tireless_tell,
			Vector3(0.42 + 0.20 * cos(crescent_angle),
				1.52 + 0.20 * sin(crescent_angle), 0.30),
			0.075, Color(0.95, 0.92, 0.75))
	apply_trait_tell(root, String(creature.get("trait", "")))

	# Poise pips, hidden until battle earns them. Outside
	# the rig like the status tells, so a KO fall never
	# buries them; battle counter-rotates the row to the
	# camera, since facing turns the body under it.
	var poise_tell := Node3D.new()
	poise_tell.name = "PoiseTell"
	poise_tell.visible = false
	root.add_child(poise_tell)
	for i in range(POISE_PIPS):
		var pip := _box(poise_tell,
			Vector3(-0.34 + 0.17 * float(i), 1.18, 0),
			Vector3(0.13, 0.12, 0.04), Color(0.30, 0.30, 0.40))
		var pip_mat := pip.material_override as StandardMaterial3D
		pip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pip_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		pip_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		pip_mat.no_depth_test = true
		# Below HP fill, above HP track: one bar stack,
		# no shared priority to fight over (BattleRead).
		pip_mat.render_priority = 8

	# Nameplate.
	var label := Label3D.new()
	label.name = "Nameplate"
	label.text = String(creature.get("name", ""))
	label.position = Vector3(0, 1.62, 0)
	label.font_size = 48
	label.pixel_size = 0.0042
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10 # plate above bar stack
	label.modulate = Color.WHITE
	label.outline_size = 12
	label.visible = not hide_plate
	root.add_child(label)
	# Knocked out is a state, not a scene's opinion: a creature
	# down for the day builds already settled on the ground,
	# eyes shut, stars orbiting, wherever it is shown (card,
	# farm post, lab ring). Battle still drives its own fall
	# arc through set_state, because battle units build awake.
	if int(creature.get("ko_days", 0)) > 0:
		root.set("state", "ko")
		stun_tell.visible = true
	# Colored rim last, over the finished body: second
	# bloodline accent on a chimera, gold on forbidden,
	# apex stronger than pure. Low quality falls back to
	# the plain StandardMaterial rim already on the skins.
	if RimLight.enabled(
			preload("res://src/settings_live.gd").quality_name(),
			quality):
		RimLight.attach(root, rim_color, rim_amount)
	return root


## Six limb silhouettes per docs/ART.md, one per limbs part,
## worn in the part own bloodline material so foreign limbs
## read on any body. Facing is +X, feet land on y=0, the
## Limbs socket pivot at hip height carries rig swing and
## flap. Mesh budget: 7 to 16 per part, named LimbsMesh
## (primary shape) and LimbsPartMesh (the tell shape).
## Slither builds no legs: fin ridge and wet trail instead.
static func _build_limbs(socket: Node3D, limbs: String,
		dominant: String, rim_color: Color,
		body_color: Color) -> void:
	var bloodline := part_bloodline(limbs, dominant)
	var base: Color = COLORS.get(bloodline, body_color)
	var leg_mat := _skin_mat("part", bloodline,
		base.darkened(0.2), {"rim_color": rim_color})
	var lit_mat := _skin_mat("part", bloodline,
		LIT.get(bloodline, base), {"rim_color": rim_color})
	var dark_mat := _skin_mat("part", bloodline,
		base.darkened(0.55), {"rim_color": rim_color})
	var bone_mat := _skin_mat("bone", dominant, BONE,
		{"rim_color": rim_color})
	match limbs:
		"blast_hop":
			# Piston hind legs dwarf the front pair, ember
			# vents glow at the heel, feet scorched dark.
			var vent_mat := _skin_mat("glow", bloodline,
				Color(1.0, 0.5, 0.12),
				{"emissive": Color(1.0, 0.45, 0.10),
				"emissive_energy": 0.55,
				"emissive_role": "kiln"})
			for side in [-1.0, 1.0]:
				var thigh := _sphere_mat(socket,
					Vector3(-0.36, 0.44, 0.28 * side), 0.20,
					leg_mat, Vector3(1.25, 1.35, 0.8))
				if side < 0.0:
					thigh.name = "LimbsMesh"
				_cylinder_mat(socket,
					Vector3(-0.42, 0.20, 0.27 * side), 0.075,
					0.42, lit_mat, Vector3(0, 0, 0.28))
				_box_mat(socket,
					Vector3(-0.30, 0.045, 0.27 * side),
					Vector3(0.32, 0.09, 0.17), dark_mat)
				var vent := _sphere_mat(socket,
					Vector3(-0.56, 0.18, 0.28 * side), 0.075,
					vent_mat)
				if side < 0.0:
					vent.name = "LimbsPartMesh"
				_cylinder_mat(socket,
					Vector3(0.32, 0.25, 0.24 * side), 0.07,
					0.5, leg_mat)
				_box_mat(socket,
					Vector3(0.37, 0.04, 0.24 * side),
					Vector3(0.24, 0.08, 0.15), dark_mat)
		"rootstride":
			# Tapered root legs, bark knees, toe tendrils
			# gripping ahead of the front feet, leaf ankles.
			var root_mat := _skin_mat("part", bloodline,
				Color(0.42, 0.32, 0.20).lerp(base, 0.35),
				{"rim_color": rim_color})
			for x in [0.32, -0.32]:
				for side in [-1.0, 1.0]:
					var root_leg := _cone_mat(socket,
						Vector3(x, 0.31, 0.27 * side), 0.125,
						0.62, root_mat,
						Vector3(PI + 0.16 * side, 0,
							0.14 * signf(x)))
					if x > 0.0 and side < 0.0:
						root_leg.name = "LimbsMesh"
					_sphere_mat(socket,
						Vector3(x + 0.05 * signf(x), 0.36,
							0.29 * side), 0.09, root_mat,
						Vector3(1.0, 0.85, 1.0))
			for side in [-1.0, 1.0]:
				for toe in [-0.08, 0.0, 0.08]:
					var tendril := _cone_mat(socket,
						Vector3(0.50, 0.05,
							0.27 * side + toe), 0.045, 0.30,
						root_mat,
						Vector3(0, toe * 2.0, -PI / 2.2))
					if side < 0.0 and toe == 0.0:
						tendril.name = "LimbsPartMesh"
				_box_mat(socket,
					Vector3(-0.34, 0.14, 0.32 * side),
					Vector3(0.18, 0.03, 0.11), lit_mat,
					Vector3(0.5 * side, 0.3 * side, 0.2))
		"burrow":
			# Low wide stance, shovel claws ahead, dirt
			# skirt kicked up around the base.
			var dirt_mat := _skin_mat("part", bloodline,
				Color(0.40, 0.30, 0.20).lerp(base, 0.25),
				{"rim_color": rim_color})
			var skirt := _sphere_mat(socket,
				Vector3(0, 0.04, 0), 0.55, dirt_mat,
				Vector3(1.3, 0.16, 1.1))
			skirt.name = "LimbsPartMesh"
			for x in [0.32, -0.32]:
				for side in [-1.0, 1.0]:
					var leg := _cylinder_mat(socket,
						Vector3(x, 0.17, 0.34 * side), 0.11,
						0.34, leg_mat,
						Vector3(0.38 * side, 0, 0))
					if x > 0.0 and side < 0.0:
						leg.name = "LimbsMesh"
			for side in [-1.0, 1.0]:
				_box_mat(socket,
					Vector3(0.54, 0.07, 0.30 * side),
					Vector3(0.36, 0.06, 0.25), bone_mat,
					Vector3(0, 0.15 * side, -0.18))
				_box_mat(socket,
					Vector3(-0.40, 0.05, 0.34 * side),
					Vector3(0.26, 0.08, 0.21), dark_mat)
		"pounce":
			# Digitigrade zigzag: upper leg rakes back,
			# lower leg springs forward to the paw, hind
			# dewclaw blades trail behind.
			for x in [0.32, -0.32]:
				for side in [-1.0, 1.0]:
					var upper := _cylinder_mat(socket,
						Vector3(x - 0.07, 0.42, 0.25 * side),
						0.068, 0.40, leg_mat,
						Vector3(0, 0, 0.55))
					if x > 0.0 and side < 0.0:
						upper.name = "LimbsMesh"
					_cylinder_mat(socket,
						Vector3(x + 0.07, 0.17, 0.25 * side),
						0.05, 0.36, lit_mat,
						Vector3(0, 0, -0.48))
					_box_mat(socket,
						Vector3(x + 0.17, 0.035, 0.25 * side),
						Vector3(0.21, 0.07, 0.13), dark_mat)
			for side in [-1.0, 1.0]:
				var blade := _cone_mat(socket,
					Vector3(-0.50, 0.24, 0.28 * side), 0.04,
					0.22, bone_mat, Vector3(0, 0, 2.25))
				if side < 0.0:
					blade.name = "LimbsPartMesh"
		"wings":
			# Two-segment wings: inner arm segment, outer
			# feather fan in accent gradient, strong chest,
			# small legs that never carry the hover.
			# No chest sphere: the body is the chest, and
			# the mesh budget belongs to layered feathers.
			for side in [-1.0, 1.0]:
				# Inner arm in two tapered steps, not one slab:
				# shoulder thick, wrist thin, so the wing reads
				# jointed before the feathers even start.
				var inner := _box_mat(socket,
					Vector3(0.02, 0.96, 0.40 * side),
					Vector3(0.46, 0.045, 0.34), leg_mat,
					Vector3(0.40 * side, -0.10 * side, 0.12))
				inner.name = "LimbsMesh" if side < 0.0 \
					else "LimbsPartMesh"
				_box_mat(socket,
					Vector3(-0.16, 1.03, 0.62 * side),
					Vector3(0.38, 0.032, 0.26), leg_mat,
					Vector3(0.52 * side, -0.22 * side, 0.20))
				# Four layered feathers, longest at the tip
				# row, each narrower and lighter than the last:
				# a fan with a taper, never three equal slabs.
				for i in range(4):
					var feather_mat := _skin_mat("part",
						bloodline,
						base.lerp(LIT.get(bloodline, base),
							0.06 + 0.15 * float(i)),
						{"rim_color": rim_color})
					var flen := 0.34 + 0.11 * float(i)
					_box_mat(socket,
						Vector3(-0.18 - 0.07 * i,
							1.04 + 0.035 * i,
							(0.70 + 0.085 * i) * side),
						Vector3(flen, 0.026, 0.17 - 0.018 * i),
						feather_mat,
						Vector3(0.58 * side,
							(-0.20 - 0.13 * i) * side,
							0.22 + 0.05 * i))
			_legs(socket, leg_mat, 0.34)
		"slither":
			# No legs, that is the point: fin ridge down
			# the long low back, side fins, wet trail gloss
			# pooled under the body.
			var trail_mat := _skin_mat("part", bloodline,
				base.darkened(0.35),
				{"alpha": 0.8, "rim_color": rim_color})
			var trail := _sphere_mat(socket,
				Vector3(0, 0.03, 0), 0.60, trail_mat,
				Vector3(1.55, 0.07, 0.8))
			trail.name = "LimbsPartMesh"
			var ridge_x := [0.45, 0.15, -0.15, -0.45]
			var ridge_y := [0.60, 0.66, 0.64, 0.56]
			for i in range(4):
				var fin := _box_mat(socket,
					Vector3(ridge_x[i], ridge_y[i], 0),
					Vector3(0.22, 0.36, 0.04), lit_mat,
					Vector3(0, 0, -0.25))
				if i == 1:
					fin.name = "LimbsMesh"
			for side in [-1.0, 1.0]:
				_box_mat(socket,
					Vector3(-0.05, 0.30, 0.42 * side),
					Vector3(0.36, 0.03, 0.20), leg_mat,
					Vector3(0.55 * side, 0, 0.15))
		_:
			_legs(socket, leg_mat, 0.4)

	_joint_limbs(socket, limbs)


## Named limb joints for per-limb gait. Meshes are built in
## body space first, then reparented under hip, shoulder or
## fin joints with offsets preserved, so silhouettes do not
## move a hair and the rig can swing each leg, beat each
## wing segment, and wave the slither fin ridge. Seat
## decides: low and wide is a leg quadrant, high and wide
## is a wing segment, ridge fins stand on the spine line.
## Center pieces (dirt skirt, wet trail, chest) stay on
## the socket where they belong.
static func _joint_limbs(socket: Node3D, limbs: String) -> void:
	var meshes: Array = []
	for child in socket.get_children():
		if child is MeshInstance3D:
			meshes.append(child)
	var joints := {}
	# Ridge fin order is read before any reparenting moves
	# a seat, head to tail by x.
	var fin_index := {}
	if limbs == "slither":
		var ridge: Array = []
		for mesh in meshes:
			if absf(mesh.position.z) < 0.12 and mesh.position.y > 0.45:
				ridge.append(mesh)
		ridge.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.position.x > b.position.x)
		for i in range(ridge.size()):
			fin_index[ridge[i]] = i
	for mesh in meshes:
		var pos: Vector3 = mesh.position
		var joint_name := ""
		var joint_at := Vector3.ZERO
		var parent: Node3D = socket
		if limbs == "wings" and pos.y > 0.80 and absf(pos.z) > 0.12:
			var side := signf(pos.z)
			var side_name := "L" if side > 0.0 else "R"
			var inner_at := Vector3(0.0, 0.92, 0.22 * side)
			var inner := _make_joint(socket, joints,
				"Wing" + side_name + "Inner", inner_at)
			if absf(pos.z) > 0.60:
				joint_at = Vector3(-0.20, 1.02, 0.62 * side)
				joint_name = "Wing" + side_name + "Outer"
				parent = inner
				var outer := _make_joint(parent, joints,
					joint_name, joint_at - inner_at)
				_reparent_to(socket, mesh, outer, joint_at)
				continue
			joint_name = "Wing" + side_name + "Inner"
			joint_at = inner_at
		elif limbs == "slither" and absf(pos.z) < 0.12 and pos.y > 0.45:
			joint_name = "Fin%d" % int(fin_index.get(mesh, 0))
			joint_at = Vector3(pos.x, 0.45, 0.0)
		elif limbs == "slither" and absf(pos.z) > 0.30:
			var side := signf(pos.z)
			joint_name = "SideFinL" if side > 0.0 else "SideFinR"
			joint_at = Vector3(pos.x, 0.30, 0.18 * side)
		elif pos.y < 0.70 and absf(pos.z) > 0.12:
			joint_name = "Leg" + ("F" if pos.x > 0.0 else "B") \
				+ ("L" if pos.z > 0.0 else "R")
			joint_at = Vector3(0.32 if pos.x > 0.0 else -0.32,
				0.45, 0.26 * signf(pos.z))
		if joint_name != "":
			var joint := _make_joint(parent, joints, joint_name, joint_at)
			_reparent_to(socket, mesh, joint, joint_at)


static func _make_joint(parent: Node3D, joints: Dictionary,
		joint_name: String, at: Vector3) -> Node3D:
	if joints.has(joint_name):
		return joints[joint_name]
	var joint := Node3D.new()
	joint.name = joint_name
	joint.position = at
	parent.add_child(joint)
	joints[joint_name] = joint
	return joint


static func _reparent_to(socket: Node3D, mesh: Node3D,
		joint: Node3D, joint_at: Vector3) -> void:
	var pos: Vector3 = mesh.position
	socket.remove_child(mesh)
	joint.add_child(mesh)
	mesh.position = pos - joint_at


static func _legs(root: Node3D, mat: Material, height: float) -> void:
	for x in [0.32, -0.32]:
		for side in [-1.0, 1.0]:
			var leg := _cylinder_mat(root,
				Vector3(x, height / 2.0, 0.26 * side), 0.08, height, mat)
			if x > 0.0 and side < 0.0:
				leg.name = "LimbsMesh"
