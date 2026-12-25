extends RefCounted
## Colored rim light for creature skins. The painted
## StandardMaterial3D keeps albedo pattern, clearcoat, and
## roughness; this attaches a fresnel next pass in the
## rim color creature_body already chose (own lit pure,
## second bloodline chimera, gold forbidden). Materials
## are duplicated per creature by the body factory, and
## each gets its own ShaderMaterial params here, so one
## creature flashing or recoloring never touches a
## squadmate. Eyes, glow, alpha tells, and the hit flash
## overlay shell carry no skin role and are skipped.
##
## Quality fallback: low build quality or the normal
## texture tier keeps the plain StandardMaterial rim
## (amount and tint, no hue) and pays no extra pass.
## Settings quality best and up gets the colored rim.

const RimShader := preload("res://src/creature_rim.gdshader")

## Roles that wear rim. Bone included, eye and glow not.
const RIM_ROLES := ["body", "hide", "part", "bone"]

## Base strength per dominant bloodline, mirroring the
## body RIM_AMOUNTS table so shell stays quiet and gale
## stays airy. Chimera second accent adds a step, apex
## adds more, forbidden gold is strongest.
const BASE_STRENGTH := {
	"kiln": 0.50, "briar": 0.35, "shell": 0.30,
	"fang": 0.55, "gale": 0.60, "mire": 0.45,
}
const SECOND_STEP := 0.08
const APEX_STEP := 0.20
const FORBIDDEN_STRENGTH := 0.85
const MAX_STRENGTH := 0.90


## Pure: how strong this creature rims. Junk bloodlines
## read the quiet default, never a crash or a neon edge.
static func strength(dominant: String, second: String,
		forbidden: bool, apex: bool) -> float:
	if forbidden:
		return FORBIDDEN_STRENGTH
	var value := float(BASE_STRENGTH.get(dominant, 0.40))
	if apex:
		value += APEX_STEP
	elif second != "" and second != dominant:
		value += SECOND_STEP
	return minf(value, MAX_STRENGTH)


## Pure: stronger rim falls off wider, so apex and
## forbidden read at phone size without a hard shell.
static func power(strength_value: float) -> float:
	return lerpf(2.8, 1.7, clampf(strength_value, 0.0, 1.0))


## Pure quality gate. Plain material fallback is the
## low build and the normal texture tier; every shipped
## settings tier (best, ultra, maximum) gets the shader.
static func enabled(quality_name: String,
		build_quality: String) -> bool:
	if build_quality == "low":
		return false
	return quality_name != "normal" and quality_name != "low"


## Attach the rim pass to every opaque skin material
## under root. Returns how many materials gained the
## pass. Shared materials inside one creature attach
## once. Standard rim turns off where the shader lands
## so the white tint rim never washes the hue out; the
## fallback path never calls this and keeps it.
static func attach(root: Node, rim_color: Color,
		strength_value: float) -> int:
	var seen := {}
	var attached := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var mat := mesh.material_override as StandardMaterial3D
		if mat == null or seen.has(mat.get_instance_id()):
			continue
		seen[mat.get_instance_id()] = true
		if String(mat.get_meta("skin_role", "")) not in RIM_ROLES:
			continue
		if mat.albedo_color.a < 0.999 or mat.next_pass != null:
			continue
		var color: Color = mat.get_meta("rim_color", rim_color)
		var pass_mat := ShaderMaterial.new()
		pass_mat.shader = RimShader
		pass_mat.set_shader_parameter("rim_color", color)
		pass_mat.set_shader_parameter("rim_strength",
			strength_value * 0.85)
		pass_mat.set_shader_parameter("rim_power",
			power(strength_value))
		mat.next_pass = pass_mat
		mat.rim_enabled = false
		mat.set_meta("rim_shader", true)
		mat.set_meta("rim_strength", strength_value)
		attached += 1
	return attached
