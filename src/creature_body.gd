extends RefCounted
## 3D creature composer. Everything is 3D: a creature visibly
## wears its four parts, colored by its dominant bloodline with
## accents from its second. Primitive-built on purpose, no external
## models; silhouettes differ per part so a chimera reads at a
## glance before any art pass.

const Creatures = preload("res://src/creatures.gd")
const Rig = preload("res://src/creature_rig.gd")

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
		else Color(0.20, 0.20, 0.26),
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


## Build a body for a creature dictionary. Facing is +X local.
static func build(creature: Dictionary, hide_plate: bool = false) -> Node3D:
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
	var body_color: Color = body_tint(dominant, second, blend_ratio)
	var accent: Color = COLORS.get(second, body_color.lightened(0.35))
	var parts: Dictionary = creature.get("parts", {})
	var limbs := String(parts.get("limbs", ""))
	root.set("limbs_part", limbs)
	var slither := limbs == "slither"

	# Torso. Slither stretches long and low; everyone else stands.
	if slither:
		_sphere(sockets["Torso"], Vector3(0, 0.28, 0), 0.42, body_color, Vector3(1.7, 0.65, 0.8))
	else:
		_sphere(sockets["Torso"], Vector3(0, 0.62, 0), 0.42, body_color, Vector3(1.25, 0.95, 0.85))

	# Dominant bloodline silhouette: read the animal before the
	# nameplate. Proportions blend toward the second bloodline;
	# the crest is the dominant's alone.
	var torso: Node3D = sockets["Torso"]
	torso.scale = torso_scale(dominant, second, blend_ratio)
	match dominant:
		"kiln":
			_cone(torso, Vector3(-0.1, 1.22, 0), 0.14, 0.5, Color(1.0, 0.5, 0.12))
		"briar":
			for side in [-1.0, 1.0]:
				_cylinder(torso, Vector3(0.45, 1.3, 0.22 * side), 0.035, 0.55, Color(0.4, 0.3, 0.18),
					Vector3(0.7 * side, 0, -0.4))
		"fang":
			for i in range(3):
				_cone(torso, Vector3(0.25 - 0.25 * i, 1.08, 0), 0.08, 0.36, accent,
					Vector3(0, 0, -0.45))
		"gale":
			_box(torso, Vector3(-0.15, 1.18, 0), Vector3(0.6, 0.34, 0.05), accent,
				Vector3(0, 0, 0.35))
		"mire":
			for offset in [Vector3(0.2, 1.0, 0.2), Vector3(-0.3, 0.95, -0.15)]:
				_sphere(torso, offset, 0.13, accent.lightened(0.35))

	# Look genome pattern bleed: second bloodline spots and
	# belly, forbidden gold veining. Pure creatures skip it.
	if second != "":
		var pattern_color: Color = COLORS.get(String(look.get("pattern", second)), accent)
		for offset in [Vector3(0.28, 0.78, 0.30), Vector3(-0.05, 0.92, -0.32),
				Vector3(-0.38, 0.70, 0.28), Vector3(0.05, 0.55, 0.36)]:
			_sphere(sockets["Torso"], offset, 0.11, pattern_color.lightened(0.1),
				Vector3(1.0, 0.7, 0.55))
		_sphere(sockets["Torso"], Vector3(0.05, 0.38, 0), 0.34,
			pattern_color.lightened(0.45), Vector3(1.15, 0.55, 0.75))
		if bool(look.get("forbidden_vein", false)):
			for i in range(4):
				_box(sockets["Torso"], Vector3(0.35 - 0.22 * i, 0.98 - 0.05 * i, 0.30),
					Vector3(0.16, 0.035, 0.035), Color(1.0, 0.82, 0.30),
					Vector3(0, 0.4, -0.5))
				_box(sockets["Torso"], Vector3(0.35 - 0.22 * i, 0.98 - 0.05 * i, -0.30),
					Vector3(0.16, 0.035, 0.035), Color(1.0, 0.82, 0.30),
					Vector3(0, -0.4, -0.5))

	# Hide: the passive worn on the back.
	match String(parts.get("hide", "")):
		"plating":
			_sphere(sockets["Hide"], Vector3(-0.05, 0.82, 0), 0.44, accent.darkened(0.15), Vector3(1.2, 0.55, 0.95))
		"char_skin":
			_sphere(sockets["Hide"], Vector3(-0.05, 0.80, 0), 0.43, Color(0.16, 0.13, 0.12), Vector3(1.2, 0.6, 0.9))
			for offset in [Vector3(0.15, 0.98, 0.15), Vector3(-0.25, 0.95, -0.12), Vector3(0.0, 1.02, -0.2)]:
				_sphere(sockets["Hide"], offset, 0.07, Color(1.0, 0.45, 0.10))
		"sap_skin":
			_sphere(sockets["Hide"], Vector3(-0.05, 0.84, 0), 0.40, accent.lightened(0.2), Vector3(1.15, 0.5, 0.9))
		"blood_scent":
			for i in range(4):
				_cone(sockets["Hide"], Vector3(0.28 - 0.18 * i, 1.02, 0), 0.09, 0.34, Color(0.65, 0.12, 0.18),
					Vector3(0, 0, -0.5))
		"slipstream":
			for side in [-1.0, 1.0]:
				_box(sockets["Hide"], Vector3(-0.1, 0.85, 0.34 * side), Vector3(0.55, 0.05, 0.22), accent,
					Vector3(0.5 * side, 0, 0.25))
		"ooze":
			_sphere(sockets["Hide"], Vector3(-0.05, 0.78, 0), 0.44, accent.lightened(0.25), Vector3(1.25, 0.6, 0.95))

	# Head, forward and up, shaped by the head part.
	var head_pos := Vector3(0.55, 0.95, 0) if not slither else Vector3(0.72, 0.48, 0)
	_sphere(sockets["Head"], head_pos, 0.27, body_color.lightened(0.12))
	# Eyes, glossy and alive: white, iris in the second
	# bloodline (or dominant), dark pupil, catchlight. Each
	# eye hangs on its own named pivot so the rig can blink
	# it (scale y) without moving where it sits.
	var iris_color: Color = COLORS.get(String(look.get("iris", second if second != "" else dominant)), accent)
	for side in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.name = "EyeL" if side < 0.0 else "EyeR"
		eye.position = head_pos + Vector3(0.20, 0.08, 0.16 * side)
		sockets["Head"].add_child(eye)
		_sphere(eye, Vector3.ZERO, 0.075, Color(0.97, 0.97, 0.95))
		_sphere(eye, Vector3(0.045, 0.0, 0.02 * side), 0.048, iris_color.darkened(0.1))
		_sphere(eye, Vector3(0.075, 0.0, 0.03 * side), 0.026, Color(0.05, 0.05, 0.08))
		_sphere(eye, Vector3(0.085, 0.035, 0.045 * side), 0.014, Color.WHITE)
	match String(parts.get("head", "")):
		"ember_lob":
			_cone(sockets["Head"], head_pos + Vector3(0.1, 0.34, 0), 0.16, 0.42, Color(1.0, 0.5, 0.12))
		"vine_lash":
			_cylinder(sockets["Head"], head_pos + Vector3(0.35, 0.05, 0), 0.045, 0.7, accent,
				Vector3(0, 0, PI / 2.3))
		"ram":
			_box(sockets["Head"], head_pos + Vector3(0.22, 0.05, 0), Vector3(0.34, 0.34, 0.42), accent.darkened(0.1))
			for side in [-1.0, 1.0]:
				_cone(sockets["Head"], head_pos + Vector3(0.02, 0.22, 0.26 * side), 0.09, 0.34, Color(0.85, 0.8, 0.7),
					Vector3(0.9 * side, 0, 0))
		"rend":
			for side in [-1.0, 1.0]:
				_cone(sockets["Head"], head_pos + Vector3(0.24, -0.14, 0.12 * side), 0.05, 0.3, Color.WHITE,
					Vector3(0, 0, PI))
		"arc_beak":
			_cone(sockets["Head"], head_pos + Vector3(0.42, 0.0, 0), 0.13, 0.5, Color(0.95, 0.8, 0.25),
				Vector3(0, 0, -PI / 2.0))
		"bile_spit":
			_sphere(sockets["Head"], head_pos + Vector3(0.26, -0.12, 0), 0.16, accent.lightened(0.3))
	# Limbs: how it moves, worn where it moves.
	match limbs:
		"wings":
			for side in [-1.0, 1.0]:
				_box(sockets["Limbs"], Vector3(-0.08, 0.92, 0.42 * side), Vector3(0.58, 0.035, 0.46), accent,
					Vector3(0.38 * side, 0.18 * side, 0.12))
				_box(sockets["Limbs"], Vector3(-0.22, 1.02, 0.72 * side), Vector3(0.42, 0.03, 0.34), accent.lightened(0.18),
					Vector3(0.55 * side, 0.30 * side, 0.22))
			_legs(sockets["Limbs"], body_color.darkened(0.2), 0.34)
		"blast_hop":
			_legs(sockets["Limbs"], body_color.darkened(0.2), 0.55)
		"burrow":
			_legs(sockets["Limbs"], body_color.darkened(0.25), 0.26)
			for side in [-1.0, 1.0]:
				_cone(sockets["Limbs"], Vector3(0.42, 0.18, 0.3 * side), 0.09, 0.34, Color(0.85, 0.8, 0.7),
					Vector3(0, 0, -PI / 2.2))
		"rootstride":
			for x in [0.3, -0.3]:
				for side in [-1.0, 1.0]:
					_cylinder(sockets["Limbs"], Vector3(x, 0.25, 0.26 * side), 0.07, 0.55, accent.darkened(0.2),
						Vector3(0.25 * side, 0, 0.18 * signf(x)))
		"pounce":
			_legs(sockets["Limbs"], body_color.darkened(0.2), 0.44)
		"slither":
			pass # no legs, that is the point
		_:
			_legs(sockets["Limbs"], body_color.darkened(0.2), 0.4)

	# Tail: the quick skill, worn behind.
	var tail_base := Vector3(-0.55, 0.72, 0) if not slither else Vector3(-0.75, 0.35, 0)
	match String(parts.get("tail", "")):
		"smoke_veil":
			_sphere(sockets["Tail"], tail_base + Vector3(-0.25, 0.25, 0), 0.3, Color(0.55, 0.55, 0.58, 0.85))
			_sphere(sockets["Tail"], tail_base + Vector3(-0.5, 0.45, 0.12), 0.22, Color(0.65, 0.65, 0.68, 0.8))
		"pollen_puff":
			_cylinder(sockets["Tail"], tail_base + Vector3(-0.18, 0.12, 0), 0.05, 0.5, accent,
				Vector3(0, 0, PI / 3.0))
			_sphere(sockets["Tail"], tail_base + Vector3(-0.42, 0.38, 0), 0.17, Color(0.95, 0.75, 0.85))
		"upheave":
			_cylinder(sockets["Tail"], tail_base + Vector3(-0.25, 0.1, 0), 0.09, 0.6, body_color.darkened(0.15),
				Vector3(0, 0, PI / 2.6))
			_box(sockets["Tail"], tail_base + Vector3(-0.55, 0.32, 0), Vector3(0.34, 0.34, 0.34), accent.darkened(0.1))
		"mark":
			_cylinder(sockets["Tail"], tail_base + Vector3(-0.25, 0.15, 0), 0.05, 0.65, body_color.darkened(0.15),
				Vector3(0, 0, PI / 3.0))
			_cone(sockets["Tail"], tail_base + Vector3(-0.55, 0.48, 0), 0.1, 0.3, Color(0.85, 0.15, 0.2))
		"tailwind":
			for i in range(3):
				_box(sockets["Tail"], tail_base + Vector3(-0.35, 0.12 + 0.1 * i, (i - 1) * 0.16),
					Vector3(0.6, 0.04, 0.16), accent, Vector3(0, (i - 1) * 0.35, 0.3))
		"siphon":
			_cylinder(sockets["Tail"], tail_base + Vector3(-0.3, 0.2, 0), 0.06, 0.75, accent,
				Vector3(0, 0, PI / 3.2))
			_sphere(sockets["Tail"], tail_base + Vector3(-0.62, 0.52, 0), 0.12, accent.lightened(0.3))
		_:
			_cylinder(sockets["Tail"], tail_base + Vector3(-0.22, 0.12, 0), 0.06, 0.55, body_color.darkened(0.15),
				Vector3(0, 0, PI / 3.0))

	# Tier reads in size; signature reads as an aura ring in the
	# second bloodline's color. Forbidden pairs wear a gold crown.
	var tier := int(creature.get("tier", 1))
	rig.scale = Vector3.ONE * (1.0 + 0.13 * float(tier - 1))
	var species_name := String(creature.get("species", ""))
	if species_name != "":
		for entry in Creatures.SPECIES.get(dominant, []):
			if String(entry["name"]) == species_name:
				rig.scale *= entry["plan"]
				break
	if second != "":
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.52
		torus.outer_radius = 0.60
		ring.mesh = torus
		ring.position = Vector3(0, 0.06, 0)
		ring.material_override = _mat(accent)
		ring.name = "SignatureRing"
		root.add_child(ring)
		var pair := [dominant, second]
		pair.sort()
		if pair in [["fang", "kiln"], ["briar", "gale"], ["mire", "shell"]]:
			for i in range(5):
				var angle := TAU * float(i) / 5.0
				_cone(sockets["Head"], Vector3(0.55 + 0.16 * cos(angle), 1.32, 0.16 * sin(angle)),
					0.05, 0.28, Color(1.0, 0.84, 0.25))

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
		Color(0.62, 0.62, 0.66, 0.34), Vector3(1.0, 1.08, 1.0))
	shell.name = "SmokeShell"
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
			Vector3(0.13, 0.12, 0.04), Color(0.20, 0.20, 0.26))
		var pip_mat := pip.material_override as StandardMaterial3D
		pip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pip_mat.no_depth_test = true
		pip_mat.render_priority = 9

	# Nameplate.
	var label := Label3D.new()
	label.name = "Nameplate"
	label.text = String(creature.get("name", ""))
	label.position = Vector3(0, 1.62, 0)
	label.font_size = 48
	label.pixel_size = 0.0042
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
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
	return root


static func _legs(root: Node3D, color: Color, height: float) -> void:
	for x in [0.32, -0.32]:
		for side in [-1.0, 1.0]:
			_cylinder(root, Vector3(x, height / 2.0, 0.26 * side), 0.08, height, color)
