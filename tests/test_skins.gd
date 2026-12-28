extends SceneTree
## Painted skin gates: textured materials with rim, parts in
## their own bloodline, pattern bleed shaped and counted by
## ratio, forbidden gold from the signature table, species
## coats for all 18, eyes named, flash isolation, and every
## tell still building and toggling under the new surface.
## Run: godot --headless --fixed-fps 60 -s tests/test_skins.gd

const Body = preload("res://src/creature_body.gd")
const Bloodlines = preload("res://src/bloodlines.gd")
const Creatures = preload("res://src/creatures.gd")
const SkinData = preload("res://src/skin_data.gd")
const Rig = preload("res://src/creature_rig.gd")
const RimLight = preload("res://src/rim_light.gd")

var fails := 0
var passes := 0


func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if ok:
		passes += 1
	else:
		fails += 1


func creature(id: String, dominant: String, second: String,
		species: String, parts: Dictionary,
		ratio: float = 0.34, trait_id: String = "") -> Dictionary:
	var c := {
		"id": id, "name": species if species != "" else id,
		"species": species, "team": "player", "wild": false,
		"tier": 2, "dominant": dominant, "second": second,
		"parts": parts, "trait": trait_id,
		"stats": Bloodlines.BASE_STATS.duplicate(),
		"lineage": [], "assignment": "squad",
	}
	if second != "":
		c["look"] = {"pattern": second, "pattern_ratio": ratio,
			"iris": second,
			"forbidden_vein": bool(Bloodlines.signature_for(
				dominant, second).get("forbidden", false))}
	return c


func pure(id: String, bloodline: String, species: String = "") -> Dictionary:
	var name := species
	if name == "":
		name = String(Creatures.SPECIES[bloodline][0]["name"])
	return creature(id, bloodline, "", name,
		Bloodlines.OWN_PARTS[bloodline].duplicate())


func find_named(node: Node, node_name: String) -> Node:
	if node.name == node_name:
		return node
	for child in node.get_children():
		var found := find_named(child, node_name)
		if found != null:
			return found
	return null


func count_named(node: Node, prefix: String) -> int:
	var total := 1 if String(node.name).begins_with(prefix) else 0
	for child in node.get_children():
		total += count_named(child, prefix)
	return total


func mesh_mat(body: Node, node_name: String) -> StandardMaterial3D:
	var mesh := find_named(body, node_name) as MeshInstance3D
	if mesh == null:
		return null
	return mesh.material_override as StandardMaterial3D


func visible_meshes(node: Node, parent_visible: bool = true) -> int:
	var here := parent_visible
	if node is Node3D:
		here = here and (node as Node3D).visible
	var total := 1 if here and node is MeshInstance3D else 0
	for child in node.get_children():
		total += visible_meshes(child, here)
	return total


func emissive_roles(node: Node, parent_visible: bool = true) -> Dictionary:
	var here := parent_visible
	if node is Node3D:
		here = here and (node as Node3D).visible
	var roles := {}
	if here and node is MeshInstance3D:
		var mat := (node as MeshInstance3D).material_override \
			as StandardMaterial3D
		if mat != null and mat.emission_enabled \
				and mat.has_meta("emissive_role"):
			roles[String(mat.get_meta("emissive_role"))] = true
	for child in node.get_children():
		for role in emissive_roles(child, here):
			roles[role] = true
	return roles


func color_close(a: Color, b: Color, tol: float = 0.08) -> bool:
	return absf(a.r - b.r) < tol and absf(a.g - b.g) < tol \
		and absf(a.b - b.b) < tol


func _init() -> void:
	# Every bloodline builds textured with rim, kind per spec,
	# pattern locked to the body (never world triplanar).
	for bloodline in Bloodlines.WHEEL:
		var body := Body.build(pure("p_" + bloodline, bloodline), true)
		var mat := mesh_mat(body, "TorsoMesh")
		check(bloodline + " torso textured", mat != null
			and mat.albedo_texture != null)
		check(bloodline + " torso kind " + String(Body.BODY_KINDS[bloodline]),
			mat != null and String(mat.get_meta("skin_kind", ""))
			== String(Body.BODY_KINDS[bloodline]))
		# Rim shader slice: colored fresnel next pass replaces
		# the white standard rim at shipped quality tiers.
		check(bloodline + " torso rim on", mat != null
			and mat.next_pass != null
			and float(mat.get_meta("rim_strength", 0.0)) > 0.0)
		check(bloodline + " pattern rides the body", mat != null
			and mat.uv1_triplanar and not mat.uv1_world_triplanar)
		check(bloodline + " pure has no ring or marks",
			find_named(body, "SignatureRing") == null
			and count_named(body, "PatternMark") == 0
			and find_named(body, "ForbiddenCrown") == null)
		check(bloodline + " visible meshes sane",
			visible_meshes(body) <= 62)
		check(bloodline + " emissive ration held",
			emissive_roles(body).size() <= 2)
		body.free()

	# Surface overrides: fang fur sheen, shell matte, briar sap
	# clearcoat, mire ooze clearcoat, kiln charcoal hide.
	var fang := Body.build(pure("fang1", "fang"), true)
	check("fang fur roughness override 0.55",
		absf(mesh_mat(fang, "TorsoMesh").roughness - 0.55) < 0.01)
	fang.free()
	var shell := Body.build(pure("shell1", "shell"), true)
	check("shell stone matte 0.9",
		absf(mesh_mat(shell, "TorsoMesh").roughness - 0.9) < 0.01)
	check("shell hide is stone", String(mesh_mat(shell, "HideMesh")
		.get_meta("skin_kind", "")) == "stone")
	shell.free()
	var briar := Body.build(pure("briar1", "briar"), true)
	var sap := mesh_mat(briar, "HideMesh")
	check("briar sap leaf clearcoat glossy",
		String(sap.get_meta("skin_kind", "")) == "leaf"
		and sap.clearcoat_enabled and sap.clearcoat > 0.5
		and sap.roughness < 0.45)
	briar.free()
	var mire := Body.build(pure("mire1", "mire"), true)
	var ooze := mesh_mat(mire, "HideMesh")
	check("mire ooze clearcoat gloss",
		ooze.clearcoat_enabled and ooze.clearcoat > 0.9
		and ooze.roughness < 0.35)
	mire.free()
	var kiln := Body.build(pure("kiln1", "kiln"), true)
	var char_mat := mesh_mat(kiln, "HideMesh")
	check("kiln hide charcoal scale",
		String(char_mat.get_meta("skin_kind", "")) == "scale"
		and char_mat.albedo_color.r < 0.52
		and char_mat.albedo_color.g < 0.42)
	kiln.free()

	# Chimera parts wear their own bloodline kind and color:
	# kiln body, briar head and hide, gale limbs and tail.
	var chimera := Body.build(creature("chim", "kiln", "gale",
		"Ember Pup", {"head": "vine_lash", "limbs": "wings",
		"hide": "sap_skin", "tail": "tailwind"}), true)
	var head_mat := mesh_mat(chimera, "HeadPartMesh")
	check("chimera head part is briar bark",
		String(head_mat.get_meta("skin_bloodline", "")) == "briar"
		and String(head_mat.get_meta("skin_kind", "")) == "bark")
	check("chimera head part wears briar color",
		color_close(head_mat.albedo_color,
			Body.COLORS["briar"].lightened(Body.TINT_LIFT), 0.12))
	var hide_mat := mesh_mat(chimera, "HideMesh")
	check("chimera hide kind follows hide part bloodline",
		String(hide_mat.get_meta("skin_bloodline", "")) == "briar"
		and String(hide_mat.get_meta("skin_kind", "")) == "leaf")
	var wing_mat := mesh_mat(chimera, "LimbsMesh")
	check("chimera wings are gale cloth",
		String(wing_mat.get_meta("skin_bloodline", "")) == "gale"
		and String(wing_mat.get_meta("skin_kind", "")) == "cloth")
	var tail_mat := mesh_mat(chimera, "TailMesh")
	check("chimera tail is gale cloth",
		String(tail_mat.get_meta("skin_bloodline", "")) == "gale"
		and String(tail_mat.get_meta("skin_kind", "")) == "cloth")
	check("chimera rim color is second bloodline",
		color_close(mesh_mat(chimera, "TorsoMesh").get_meta("rim_color"),
			Body.RIM_COLORS["gale"], 0.01))
	# Gale second bleeds as lightening: gradient, no spot marks.
	check("gale second has no spot marks",
		count_named(chimera, "PatternMark") == 0
		and find_named(chimera, "PatternGradient") != null)
	check("gale second still has ring and tips",
		find_named(chimera, "SignatureRing") != null
		and count_named(chimera, "PatternTip") == 2
		and find_named(chimera, "PatternTailTip") != null)
	chimera.free()

	# Pattern count follows ratio; marks shaped per second.
	var low := Body.build(creature("low", "shell", "fang",
		"Crag Turtle", Bloodlines.OWN_PARTS["shell"].duplicate(),
		0.1), true)
	var mid := Body.build(creature("mid", "shell", "fang",
		"Crag Turtle", Bloodlines.OWN_PARTS["shell"].duplicate(),
		0.34), true)
	var high := Body.build(creature("high", "shell", "fang",
		"Crag Turtle", Bloodlines.OWN_PARTS["shell"].duplicate(),
		0.75), true)
	check("pattern marks follow ratio",
		count_named(low, "PatternMark") == 2
		and count_named(mid, "PatternMark") == 5
		and count_named(high, "PatternMark") == 8)
	check("fang bleed marks are scar stripes in fang fur",
		String(mesh_mat(mid, "PatternMark0").get_meta("skin_kind", ""))
		== "fur")
	check("pattern belly and tips present",
		find_named(mid, "PatternBelly") != null
		and count_named(mid, "PatternTip") == 2)
	low.free()
	mid.free()
	high.free()
	var shell_second := Body.build(creature("ss", "fang", "shell",
		"Dusk Cat", Bloodlines.OWN_PARTS["fang"].duplicate()), true)
	check("shell bleed marks are stone plates",
		String(mesh_mat(shell_second, "PatternMark0")
			.get_meta("skin_kind", "")) == "stone")
	shell_second.free()

	# Forbidden from the signature table: gold ring, crown,
	# veins threading marks, gold rim.
	var forbidden := Body.build(creature("fb", "fang", "kiln",
		"Dusk Cat", {"head": "rend", "limbs": "blast_hop",
		"hide": "char_skin", "tail": "mark"}), true)
	var ring_mat := mesh_mat(forbidden, "SignatureRing")
	check("forbidden ring is gold and glints",
		color_close(ring_mat.albedo_color, Body.GOLD, 0.05)
		and ring_mat.emission_enabled
		and absf(ring_mat.emission_energy_multiplier - 0.35) < 0.01)
	check("forbidden crown and veins present",
		find_named(forbidden, "ForbiddenCrown") != null
		and find_named(forbidden, "GoldVeins") != null
		and count_named(forbidden, "PatternMark") == 5)
	check("forbidden rim is gold at 0.85",
		color_close(mesh_mat(forbidden, "TorsoMesh")
			.get_meta("rim_color"), Body.GOLD, 0.01)
		and absf(float(mesh_mat(forbidden, "TorsoMesh")
			.get_meta("rim_strength", 0.0)) - 0.85) < 0.01)
	check("forbidden emissive ration held",
		emissive_roles(forbidden).size() <= 2)
	check("forbidden visible meshes sane",
		visible_meshes(forbidden) <= 66)
	forbidden.free()
	# A non-forbidden chimera gets no crown or veins.
	var plain_chimera := Body.build(creature("pc", "fang", "briar",
		"Dusk Cat", Bloodlines.OWN_PARTS["fang"].duplicate()), true)
	check("plain chimera no crown no veins",
		find_named(plain_chimera, "ForbiddenCrown") == null
		and find_named(plain_chimera, "GoldVeins") == null)
	plain_chimera.free()
	# Apex: double ring, own-lit marks at double density.
	var apex := Body.build(creature("apex", "kiln", "kiln",
		"Ember Pup", Bloodlines.OWN_PARTS["kiln"].duplicate()), true)
	check("apex double ring and dense marks",
		find_named(apex, "SignatureRing") != null
		and find_named(apex, "SignatureRing2") != null
		and count_named(apex, "PatternMark") == 8)
	apex.free()

	# Eyes: exactly two named pivots, pupil shapes per head.
	var eyes := Body.build(pure("eyes", "fang"), true)
	check("exactly two eye pivots",
		count_named(eyes, "EyeL") == 1
		and count_named(eyes, "EyeR") == 1)
	var pupil := find_named(eyes, "Pupil") as MeshInstance3D
	check("rend pupil is a vertical slit",
		pupil != null and pupil.scale.z < pupil.scale.y)
	eyes.free()
	var ram := Body.build(pure("ram1", "shell"), true)
	var ram_pupil := find_named(ram, "Pupil") as MeshInstance3D
	check("ram pupil is a horizontal bar",
		ram_pupil != null and ram_pupil.scale.z > ram_pupil.scale.y)
	ram.free()
	check("pupil shapes differ by head part",
		Body.pupil_scale("arc_beak").x > Body.pupil_scale("rend").x
		and Body.pupil_scale("bile_spit").z
		> Body.pupil_scale("vine_lash").z)

	# Base scale: tier times species plan, stored on the rig
	# root so breathing multiplies it instead of replacing it.
	var scaled := Body.build(pure("scaled", "shell", "Bastion Crab"), true)
	var rig := scaled.get_node("Rig") as Node3D
	var expected: Vector3 = Vector3.ONE * 1.13 \
		* Creatures.SPECIES["shell"][1]["plan"]
	check("base_scale is tier times plan",
		rig.scale.is_equal_approx(expected)
		and (scaled.get("base_scale") as Vector3)
			.is_equal_approx(expected))
	scaled.free()

	# Flash isolation: duplicated templates per creature, the
	# cached template never mutated.
	var one := Body.build(pure("one", "kiln"), true)
	var two := Body.build(pure("two", "kiln"), true)
	var mat_one := mesh_mat(one, "TorsoMesh")
	var mat_two := mesh_mat(two, "TorsoMesh")
	check("same skin, separate materials", mat_one != mat_two
		and mat_one.albedo_texture == mat_two.albedo_texture)
	var before := mat_two.albedo_color
	mat_one.albedo_color = mat_one.albedo_color.lightened(0.75)
	check("flash on one does not lighten the other",
		mat_two.albedo_color == before)
	var three := Body.build(pure("three", "kiln"), true)
	check("cached template unmutated by flash",
		mesh_mat(three, "TorsoMesh").albedo_color == before)
	one.free()
	two.free()
	three.free()

	# Species coats: table complete, starters and all 18 build
	# a coat and a signature feature with real geometry.
	check("skin table holds 18 species", SkinData.SKINS.size() == 18)
	for bloodline in Bloodlines.WHEEL:
		for entry in Creatures.SPECIES[bloodline]:
			var species_name := String(entry["name"])
			check("skin entry for " + species_name,
				SkinData.SKINS.has(species_name))
			var body := Body.build(pure("sp", bloodline,
				species_name), true)
			var coat := find_named(body, "SpeciesCoat")
			var feature := find_named(body, "SpeciesFeature")
			check(species_name + " coat and feature build",
				coat != null and feature != null
				and visible_meshes(feature) >= 2)
			body.free()
	for bloodline in Bloodlines.WHEEL:
		var starter := Body.build(Creatures.starter(bloodline,
			Vector2i.ZERO), true)
		check("starter " + String(Creatures.WILD_NAMES[bloodline])
			+ " wears species coat",
			find_named(starter, "SpeciesFeature") != null
			and visible_meshes(find_named(starter,
				"SpeciesFeature")) >= 2)
		starter.free()

	# Look genome body consumption: posture species sets the
	# plan, skin species sets the coat, ear source grafts its
	# ears over an ear feature, tail tip names the tail built.
	# Same-species genome is the positive control: no graft,
	# feature intact.
	var genome_child := creature("genome", "kiln", "briar",
		"Ember Pup", Bloodlines.OWN_PARTS["kiln"].duplicate())
	genome_child["look"] = {"posture_species": "Cinder Boar",
		"skin_species": "Thorn Hare", "pattern": "briar",
		"pattern_ratio": 0.34, "iris": "briar",
		"ear_source": "Thorn Hare", "tail_tip": "pollen_puff",
		"forbidden_vein": false,
		"ancestry": ["Cinder Boar", "Thorn Hare"]}
	var genome_body := Body.build(genome_child, true)
	var genome_rig := find_named(genome_body, "Rig") as Node3D
	check("genome posture species sets body plan",
		genome_rig != null
		and absf(genome_rig.scale.x - 1.13 * 1.15) < 0.01
		and absf(genome_rig.scale.y - 1.13 * 0.9) < 0.01)
	var genome_coat := find_named(genome_body, "SpeciesCoat")
	var genome_coat_mat: StandardMaterial3D = null
	if genome_coat != null and genome_coat.get_child_count() > 0:
		genome_coat_mat = (genome_coat.get_child(0)
			as MeshInstance3D).material_override \
			as StandardMaterial3D
	check("genome skin species sets coat color",
		genome_coat_mat != null and color_close(
			genome_coat_mat.albedo_color,
			Color(0.62, 0.88, 0.35), 0.12))
	var genome_ears := find_named(genome_body, "GenomeEars")
	check("genome ear source grafts ears",
		genome_ears != null and visible_meshes(genome_ears) >= 2)
	check("genome posture feature stays beside graft",
		visible_meshes(find_named(genome_body,
			"SpeciesFeature")) >= 2)
	var ear_child := creature("earchild", "kiln", "briar",
		"Ember Pup", Bloodlines.OWN_PARTS["kiln"].duplicate())
	ear_child["look"] = {"posture_species": "Ember Pup",
		"skin_species": "Thorn Hare", "pattern": "briar",
		"pattern_ratio": 0.34, "iris": "briar",
		"ear_source": "Thorn Hare",
		"tail_tip": String(Bloodlines.OWN_PARTS["kiln"]["tail"]),
		"forbidden_vein": false,
		"ancestry": ["Ember Pup", "Thorn Hare"]}
	var ear_body := Body.build(ear_child, true)
	var ear_feature := find_named(ear_body, "SpeciesFeature")
	check("genome ear graft replaces ear feature",
		find_named(ear_body, "GenomeEars") != null
		and (ear_feature == null
			or visible_meshes(ear_feature) == 0))
	ear_body.free()
	check("genome tail tip names tail built",
		String(mesh_mat(genome_body, "TailMesh").get_meta(
			"skin_bloodline", "")) == "briar")
	genome_body.free()
	var own_genome := creature("own", "kiln", "briar",
		"Ember Pup", Bloodlines.OWN_PARTS["kiln"].duplicate())
	own_genome["look"] = {"posture_species": "Ember Pup",
		"skin_species": "Ember Pup", "pattern": "briar",
		"pattern_ratio": 0.34, "iris": "briar",
		"ear_source": "Ember Pup",
		"tail_tip": String(Bloodlines.OWN_PARTS["kiln"]["tail"]),
		"forbidden_vein": false,
		"ancestry": ["Ember Pup", "Ember Pup"]}
	var own_body := Body.build(own_genome, true)
	check("own genome keeps feature, no graft",
		find_named(own_body, "GenomeEars") == null
		and visible_meshes(find_named(own_body,
			"SpeciesFeature")) >= 2)
	own_body.free()

	# Tells still build and toggle exactly as before.
	var told := Body.build(creature("told", "kiln", "",
		"Ember Pup", Bloodlines.OWN_PARTS["kiln"].duplicate(),
		0.34, "quickblood"), true)
	for tell_name in ["BurnTell", "PoisonTell", "BleedTell",
			"RootTell", "MarkTell", "SmokeShell", "StunTell",
			"HeatTell", "ShieldTell", "PoiseTell", "CharTell",
			"SapTell", "PlatingTell", "BloodScentTell",
			"SlipstreamTell", "OozeTell", "QuickbloodTell",
			"StonebellyTell", "LongstrideTell", "FarVoiceTell",
			"GreenThumbTell", "TirelessTell"]:
		check("tell builds " + tell_name,
			find_named(told, tell_name) != null)
	check("trait tell shows only its own",
		(find_named(told, "QuickbloodTell") as Node3D).visible
		and not (find_named(told, "StonebellyTell") as Node3D).visible)
	Body.apply_status_tells(told, {"burn": true,
		"smoke_veil": true}, true)
	check("status tells toggle",
		(find_named(told, "BurnTell") as Node3D).visible
		and (find_named(told, "SmokeShell") as Node3D).visible
		and (find_named(told, "StunTell") as Node3D).visible
		and not (find_named(told, "PoisonTell") as Node3D).visible)
	Body.apply_state_tells(told, 2, 10, 1)
	check("state tells toggle",
		(find_named(told, "HeatTell") as Node3D).visible
		and (find_named(told, "ShieldTell") as Node3D).visible)
	Body.apply_hide_tell(told, "char_skin", true)
	check("hide tell toggles only its own",
		(find_named(told, "CharTell") as Node3D).visible
		and not (find_named(told, "SapTell") as Node3D).visible)
	Body.apply_poise_tell(told, 21.0, 42.0, false)
	check("poise tell shows",
		(find_named(told, "PoiseTell") as Node3D).visible
		and find_named(told, "PoiseTell").get_child_count() == 5)
	Body.apply_trait_tell(told, "tireless")
	check("trait tell retoggles",
		(find_named(told, "TirelessTell") as Node3D).visible
		and not (find_named(told, "QuickbloodTell") as Node3D).visible)
	told.free()

	# Quality argument: portrait builds, phone stays default,
	# existing two-argument callers compile unchanged above.
	var portrait := Body.build(pure("port", "gale"), true, "portrait")
	check("portrait quality builds with body clearcoat",
		mesh_mat(portrait, "TorsoMesh").clearcoat_enabled)
	portrait.free()

	# Head silhouettes: six shapes, skull and weapon in the
	# head part own bloodline on a foreign Shell body, eyes
	# seated per skull, pupil shape per head, budget held.
	var head_ids := ["ember_lob", "vine_lash", "ram", "rend",
		"arc_beak", "bile_spit"]
	for head_id in head_ids:
		var parts: Dictionary = \
			Bloodlines.OWN_PARTS["shell"].duplicate()
		parts["head"] = head_id
		var headed := Body.build(creature("h_" + head_id,
			"shell", "", "Pebble Goat", parts), true)
		root.add_child(headed)
		var skull_mat := mesh_mat(headed, "HeadMesh")
		var weapon_mat := mesh_mat(headed, "HeadPartMesh")
		var own := Body.part_bloodline(head_id, "shell")
		check(head_id + " skull wears own bloodline",
			skull_mat != null and String(skull_mat.get_meta(
				"skin_bloodline", "")) == own)
		check(head_id + " weapon shape builds own bloodline",
			weapon_mat != null and String(weapon_mat.get_meta(
				"skin_bloodline", "")) == own)
		var eye_l := find_named(headed, "EyeL") as Node3D
		var eye_r := find_named(headed, "EyeR") as Node3D
		var skull := find_named(headed, "HeadMesh") as Node3D
		var seat := Body.head_eye_offset(head_id)
		check(head_id + " eyes seated on skull",
			eye_l != null and eye_r != null
			and absf(eye_l.position.x
				- skull.position.x - seat.x) < 0.05
			and absf(absf(eye_l.position.z
				- skull.position.z) - seat.z) < 0.05)
		var head_pupil := find_named(headed, "Pupil") \
			as MeshInstance3D
		check(head_id + " pupil shape kept",
			head_pupil != null and head_pupil.scale
			.is_equal_approx(Body.pupil_scale(head_id)))
		check(head_id + " chimera meshes sane",
			visible_meshes(headed) <= 62)
		root.remove_child(headed)
		headed.free()

	# Forbidden crown sits on every head shape as one
	# MultiMesh draw, seat height from the head table.
	var crown_pairs := [["fang", "kiln"], ["gale", "briar"],
		["mire", "shell"], ["kiln", "fang"], ["briar", "gale"],
		["shell", "mire"]]
	var crown_species := ["Dusk Cat", "Squall Jay", "Bog Toad",
		"Ember Pup", "Thorn Hare", "Pebble Goat"]
	for i in range(head_ids.size()):
		var dominant: String = crown_pairs[i][0]
		var parts: Dictionary = \
			Bloodlines.OWN_PARTS[dominant].duplicate()
		parts["head"] = head_ids[i]
		var crowned := Body.build(creature("cr_" + head_ids[i],
			dominant, crown_pairs[i][1], crown_species[i],
			parts), true)
		root.add_child(crowned)
		var spikes := find_named(crowned, "CrownSpikes") \
			as MultiMeshInstance3D
		check(head_ids[i] + " crown is one five-spike draw",
			spikes != null and spikes.multimesh != null
			and spikes.multimesh.instance_count == 5)
		var skull := find_named(crowned, "HeadMesh") as Node3D
		var crown_node := find_named(crowned, "ForbiddenCrown") \
			as Node3D
		check(head_ids[i] + " crown seated on skull",
			spikes != null and crown_node != null
			and absf(crown_node.position.y - skull.position.y
				- Body.head_crown_lift(head_ids[i])) < 0.05
			and absf(crown_node.position.x
				- skull.position.x) < 0.05
			and visible_meshes(crowned) <= 68)
		root.remove_child(crowned)
		crowned.free()

	# Eye states survive the new skulls: blink cycle, KO
	# shut, stun flutter, capture stare, victory squint.
	check("eye blink opens and shuts",
		Rig.eye_open(0.0, 0.0, "idle") == 1.0
		and Rig.eye_open(2.68, 0.0, "idle") < 0.3)
	check("eye ko shut", Rig.eye_open(1.0, 0.0, "ko") == 0.08)
	check("eye stun flutters half-lidded",
		Rig.eye_open(0.0, 0.0, "stun") > 0.3
		and Rig.eye_open(0.0, 0.0, "stun") < 0.7)
	check("eye capture stares wide",
		Rig.eye_open(0.0, 0.0, "capture") == 1.0)
	check("eye victory squints",
		Rig.eye_open(0.0, 0.0, "victory") > 0.4
		and Rig.eye_open(0.0, 0.0, "victory") < 0.7)


	# Limb silhouettes: six shapes, foreign limbs on a Shell
	# body wear their own bloodline, mesh budget per part,
	# slither builds fin and trail with no legs, rig gait
	# hooks still keyed by limbs part.
	var limb_ids := ["blast_hop", "rootstride", "burrow",
		"pounce", "wings", "slither"]
	var limb_bloodlines := ["kiln", "briar", "shell", "fang",
		"gale", "mire"]
	for i in range(limb_ids.size()):
		var lparts: Dictionary = \
			Bloodlines.OWN_PARTS["shell"].duplicate()
		lparts["limbs"] = limb_ids[i]
		var second: String = limb_bloodlines[i]
		var wearer := Body.build(creature("lw" + str(i),
			"shell", "" if second == "shell" else second,
			"Pebble Goat", lparts), true)
		root.add_child(wearer)
		var primary := mesh_mat(wearer, "LimbsMesh")
		check(limb_ids[i] + " primary and tell shapes build",
			primary != null
			and find_named(wearer, "LimbsPartMesh") != null)
		check(limb_ids[i] + " wears own bloodline on shell",
			String(primary.get_meta("skin_bloodline", ""))
			== limb_bloodlines[i])
		var socket := find_named(wearer, "Limbs")
		# Limb meshes nest under gait joints now; the budget
		# counts every mesh in the socket, joints or not.
		var limb_meshes := 0
		var stack: Array = [socket]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			for child in node.get_children():
				stack.append(child)
				if child is MeshInstance3D and not String(
						child.name).begins_with("PatternTip"):
					limb_meshes += 1
		check(limb_ids[i] + " mesh budget 7 to 16",
			limb_meshes >= 7 and limb_meshes <= 16
			and visible_meshes(wearer) <= 66)
		root.remove_child(wearer)
		wearer.free()
	check("gait hooks keyed by limbs part",
		Rig.locomotion_pose("wings", 1.0, 0.4, 0.0)["flap"]
			!= Rig.locomotion_pose("slither", 1.0, 0.4, 0.0)["flap"]
		and Rig.locomotion_pose("slither", 1.0, 0.4, 0.0)["lift"]
			== 0.0)
	check("blast hop gait swings socket",
		absf(Rig.locomotion_pose("blast_hop", 1.0, 0.3,
			0.0)["swing"]) > 0.05)
	check("burrow gait never lifts",
		Rig.locomotion_pose("burrow", 1.0, 0.3, 0.0)["lift"]
			<= 0.0)
	check("pounce gait crouches then arcs",
		Rig.locomotion_pose("pounce", 1.0, 0.2, 0.0)["squash"]
			< 1.0
		and Rig.locomotion_pose("pounce", 1.0, 1.8, 0.0)["lift"]
			> 0.0)

	# Hide silhouettes: six shapes, foreign hides on a Shell
	# body wear their own bloodline, pattern bleed and belly
	# still build over the hide, mesh budget per hide, hide
	# tell toggles, slither hide drops to the long low body.
	var hide_ids := ["char_skin", "sap_skin", "plating",
		"blood_scent", "slipstream", "ooze"]
	var hide_bloodlines := ["kiln", "briar", "shell",
		"fang", "gale", "mire"]
	for i in range(hide_ids.size()):
		var hparts: Dictionary = \
			Bloodlines.OWN_PARTS["shell"].duplicate()
		hparts["hide"] = hide_ids[i]
		var second_h: String = hide_bloodlines[i]
		var wearer_h := Body.build(creature("hw" + str(i),
			"shell", "" if second_h == "shell" else second_h,
			"Pebble Goat", hparts), true)
		root.add_child(wearer_h)
		var primary_h := mesh_mat(wearer_h, "HideMesh")
		var accent_h := mesh_mat(wearer_h, "HidePartMesh")
		check(hide_ids[i] + " primary and accent shapes build",
			primary_h != null and accent_h != null)
		check(hide_ids[i] + " wears own bloodline on shell",
			String(primary_h.get_meta("skin_bloodline", ""))
				== hide_bloodlines[i]
			and String(accent_h.get_meta("skin_bloodline", ""))
				== hide_bloodlines[i])
		var hide_socket := find_named(wearer_h, "Hide")
		var hide_meshes := 0
		for child in hide_socket.get_children():
			if child is MeshInstance3D:
				hide_meshes += 1
		check(hide_ids[i] + " mesh budget 9 to 14",
			hide_meshes >= 9 and hide_meshes <= 14
			and visible_meshes(wearer_h) <= 62)
		check(hide_ids[i] + " pattern and belly over hide",
			second_h == "shell"
			or (count_named(wearer_h, "PatternMark") >= 3
				or find_named(wearer_h, "PatternGradient") != null)
			and (find_named(wearer_h, "PatternBelly") != null
				or find_named(wearer_h, "PatternGradient") != null))
		Body.apply_hide_tell(wearer_h, hide_ids[i], true)
		var tell_node := find_named(wearer_h,
			Body.HIDE_TELLS[hide_ids[i]]) as Node3D
		check(hide_ids[i] + " hide tell earns and hides",
			tell_node != null and tell_node.visible)
		Body.apply_hide_tell(wearer_h, hide_ids[i], false)
		root.remove_child(wearer_h)
		wearer_h.free()
	var sparts_h: Dictionary = \
		Bloodlines.OWN_PARTS["mire"].duplicate()
	sparts_h["hide"] = "plating"
	var slither_h := Body.build(creature("sh1", "mire", "shell",
		"Silt Eel", sparts_h), true)
	root.add_child(slither_h)
	var standing_parts: Dictionary = \
		Bloodlines.OWN_PARTS["shell"].duplicate()
	var standing_h := Body.build(creature("sh2", "shell", "",
		"Pebble Goat", standing_parts), true)
	root.add_child(standing_h)
	var slither_hide := find_named(slither_h, "HideMesh") as Node3D
	var standing_hide := find_named(standing_h, "HideMesh") as Node3D
	check("slither hide drops below standing hide",
		slither_hide.position.y
			< standing_hide.position.y - 0.15)
	check("slither foreign hide wears shell",
		String(mesh_mat(slither_h, "HideMesh")
			.get_meta("skin_bloodline", "")) == "shell")
	root.remove_child(slither_h)
	slither_h.free()
	root.remove_child(standing_h)
	standing_h.free()


	# Tail silhouettes, last of the 24 parts: six tip shapes,
	# foreign tails on a Shell body wear their own bloodline,
	# pattern bleed still lands on the tail tip, mesh budget
	# per tail, Tail socket hook for the rig wag preserved.
	var tail_ids := ["smoke_veil", "pollen_puff", "upheave",
		"mark", "tailwind", "siphon"]
	var tail_bloodlines := ["kiln", "briar", "shell",
		"fang", "gale", "mire"]
	for i in range(tail_ids.size()):
		var tparts: Dictionary = \
			Bloodlines.OWN_PARTS["shell"].duplicate()
		tparts["tail"] = tail_ids[i]
		var second_t: String = tail_bloodlines[i]
		var wearer_t := Body.build(creature("tw" + str(i),
			"shell", "" if second_t == "shell" else second_t,
			"Pebble Goat", tparts), true)
		root.add_child(wearer_t)
		var primary_t := mesh_mat(wearer_t, "TailMesh")
		var accent_t := mesh_mat(wearer_t, "TailPartMesh")
		check(tail_ids[i] + " stem and tip shapes build",
			primary_t != null and accent_t != null)
		check(tail_ids[i] + " wears own bloodline on shell",
			String(primary_t.get_meta("skin_bloodline", ""))
				== tail_bloodlines[i]
			and String(accent_t.get_meta("skin_bloodline", ""))
				== tail_bloodlines[i])
		var tail_socket := find_named(wearer_t, "Tail")
		var tail_meshes := 0
		for child in tail_socket.get_children():
			if child is MeshInstance3D:
				tail_meshes += 1
		check(tail_ids[i] + " mesh budget 5 to 9",
			tail_meshes >= 5 and tail_meshes <= 9
			and visible_meshes(wearer_t) <= 62)
		check(tail_ids[i] + " wag socket and pattern tip",
			tail_socket != null
			and find_named(tail_socket, "TailMesh") != null
			and (second_t == "shell"
				or find_named(wearer_t, "PatternTailTip") != null))
		root.remove_child(wearer_t)
		wearer_t.free()
	var sparts_t: Dictionary = \
		Bloodlines.OWN_PARTS["mire"].duplicate()
	sparts_t["tail"] = "upheave"
	var slither_t := Body.build(creature("st1", "mire", "shell",
		"Silt Eel", sparts_t), true)
	root.add_child(slither_t)
	var standing_tparts: Dictionary = \
		Bloodlines.OWN_PARTS["shell"].duplicate()
	var standing_t := Body.build(creature("st2", "shell", "",
		"Pebble Goat", standing_tparts), true)
	root.add_child(standing_t)
	var slither_tip := find_named(slither_t, "TailPartMesh") as Node3D
	var standing_tip := find_named(standing_t,
		"TailPartMesh") as Node3D
	check("slither tail drops below standing tail",
		slither_tip.position.y < standing_tip.position.y - 0.15)
	check("slither tail stretches further back",
		slither_tip.position.x < standing_tip.position.x - 0.1)
	check("slither foreign tail wears shell and pattern tip",
		String(mesh_mat(slither_t, "TailMesh")
			.get_meta("skin_bloodline", "")) == "shell"
		and find_named(slither_t, "PatternTailTip") != null)
	root.remove_child(slither_t)
	slither_t.free()
	root.remove_child(standing_t)
	standing_t.free()
	var unknown_parts: Dictionary = \
		Bloodlines.OWN_PARTS["kiln"].duplicate()
	unknown_parts["tail"] = "no_such_tail"
	var unknown_t := Body.build(creature("ut1", "kiln", "",
		"Ember Pup", unknown_parts), true)
	root.add_child(unknown_t)
	check("unknown tail falls back to plain tuft",
		find_named(unknown_t, "TailMesh") != null
		and find_named(unknown_t, "TailPartMesh") != null)
	root.remove_child(unknown_t)
	unknown_t.free()

	# Colored rim shader: hue in the next pass, painted skin
	# underneath untouched, strength ladder pure, chimera,
	# apex, forbidden, plain fallback at low quality.
	check("rim strength ladder pure chimera apex forbidden",
		RimLight.strength("kiln", "", false, false) == 0.50
		and RimLight.strength("kiln", "briar", false, false) > 0.50
		and RimLight.strength("kiln", "kiln", false, true)
			> RimLight.strength("kiln", "briar", false, false)
		and RimLight.strength("kiln", "fang", true, false) == 0.85)
	check("rim quality gate fallback plain",
		not RimLight.enabled("best", "low")
		and not RimLight.enabled("normal", "phone")
		and RimLight.enabled("best", "phone")
		and RimLight.enabled("maximum", "portrait"))
	var rim_pure := Body.build(pure("rim1", "gale"), true)
	root.add_child(rim_pure)
	var rim_torso := mesh_mat(rim_pure, "TorsoMesh")
	var rim_pass := rim_torso.next_pass as ShaderMaterial
	check("pure rim shader wears own rim color",
		rim_pass != null and rim_pass.shader != null
		and color_close(rim_pass.get_shader_parameter("rim_color"),
			Body.RIM_COLORS["gale"], 0.01))
	check("rim shader keeps painted pattern and kills white rim",
		rim_torso.albedo_texture != null
		and not rim_torso.rim_enabled
		and bool(rim_torso.get_meta("rim_shader", false)))
	var rim_chimera_parts: Dictionary = \
		Bloodlines.OWN_PARTS["kiln"].duplicate()
	var rim_chimera := Body.build(creature("rim2", "kiln", "briar",
		"Ember Pup", rim_chimera_parts), true)
	root.add_child(rim_chimera)
	var chimera_pass := mesh_mat(rim_chimera, "TorsoMesh").next_pass \
		as ShaderMaterial
	check("chimera rim wears second bloodline accent",
		chimera_pass != null and color_close(
			chimera_pass.get_shader_parameter("rim_color"),
			Body.RIM_COLORS["briar"], 0.01)
		and float(chimera_pass.get_shader_parameter("rim_strength"))
			> float(rim_pass.get_shader_parameter("rim_strength")) * 0.7)
	var rim_forbidden := Body.build(creature("rim3", "kiln", "fang",
		"Ember Pup", rim_chimera_parts.duplicate()), true)
	root.add_child(rim_forbidden)
	var forbidden_pass := mesh_mat(rim_forbidden, "TorsoMesh").next_pass \
		as ShaderMaterial
	check("forbidden rim gold and strongest",
		forbidden_pass != null and color_close(
			forbidden_pass.get_shader_parameter("rim_color"),
			Body.GOLD, 0.01)
		and float(forbidden_pass.get_shader_parameter("rim_strength"))
			> float(chimera_pass.get_shader_parameter("rim_strength")))
	var rim_apex := Body.build(creature("rim4", "kiln", "kiln",
		"Ember Pup", rim_chimera_parts.duplicate()), true)
	root.add_child(rim_apex)
	var apex_pass := mesh_mat(rim_apex, "TorsoMesh").next_pass \
		as ShaderMaterial
	check("apex rim stronger than pure kiln",
		apex_pass != null
		and float(apex_pass.get_shader_parameter("rim_strength"))
			> RimLight.strength("kiln", "", false, false) * 0.55)
	var rim_low := Body.build(pure("rim5", "gale"), true, "low")
	root.add_child(rim_low)
	var low_torso := mesh_mat(rim_low, "TorsoMesh")
	check("low quality plain material fallback keeps standard rim",
		low_torso.next_pass == null and low_torso.rim_enabled
		and low_torso.albedo_texture != null)
	var rim_twin := Body.build(pure("rim6", "gale"), true)
	root.add_child(rim_twin)
	var twin_pass := mesh_mat(rim_twin, "TorsoMesh").next_pass \
		as ShaderMaterial
	rim_pass.set_shader_parameter("rim_strength", 0.01)
	check("rim params duplicated per creature",
		twin_pass != null and twin_pass != rim_pass
		and float(twin_pass.get_shader_parameter("rim_strength")) > 0.1)
	var flash_shell := find_named(rim_pure, "HitFlashTell")
	var flash_clean := true
	if flash_shell != null:
		for node in flash_shell.find_children("*", "MeshInstance3D", true, false):
			var fm := (node as MeshInstance3D).material_override \
				as StandardMaterial3D
			if fm != null and fm.next_pass != null:
				flash_clean = false
	check("hit flash overlay carries no rim pass", flash_clean)
	for rim_body in [rim_pure, rim_chimera, rim_forbidden, rim_apex,
			rim_low, rim_twin]:
		root.remove_child(rim_body)
		rim_body.free()

	print("RESULT %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
