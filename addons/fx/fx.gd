extends Node
## One-shot juice: floating damage numbers, particle bursts, ground
## splats. Everything frees itself; the game just calls and forgets.
## Copied from the Hero3D toolbox fx addon (2026-12-25); the
## hero-specific fan/roundhouse/wand/slash shapes stayed in the
## toolbox, per ADDON_AUDIT. Local guards: splat rides the height
## it is given (hex tops are raised, a fixed ground y buried the
## mark), burst cleanup rides a tween bound to the burst itself
## so a scene exit mid-burst cannot call into a freed node, and
## damage numbers use this game's floater scale.

static func damage_number(parent: Node, at: Vector3, text: String, color: Color = Color(1, 0.8, 0.2)) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 64
	label.pixel_size = 0.005
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	label.global_position = at
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", at.y + 1.0, 0.8)
	tween.tween_property(label, "modulate:a", 0.0, 0.8)
	tween.chain().tween_callback(label.queue_free)
	return label

## A flat mark left where the hit landed, riding just above the
## height in `at` so it sits on a raised hex top instead of
## buried under it. Fades over two seconds and frees itself.
static func splat(parent: Node, at: Vector3, color: Color = Color(0.6, 0.05, 0.05), radius := 0.35) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.02
	disc.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = material
	parent.add_child(disc)
	disc.global_position = Vector3(at.x, at.y + 0.03, at.z)
	var tween := disc.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 2.0)
	tween.tween_callback(disc.queue_free)
	return disc

static func burst(parent: Node, at: Vector3, color: Color = Color(1, 0.7, 0.2), count := 12) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = count
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.6
	var material := ParticleProcessMaterial.new()
	material.direction = Vector3(0, 1, 0)
	material.spread = 60.0
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 5.0
	material.gravity = Vector3(0, -9.8, 0)
	material.scale_min = 0.05
	material.scale_max = 0.12
	material.color = color
	p.process_material = material
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	p.draw_pass_1 = mesh
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	var cleanup := p.create_tween()
	cleanup.tween_interval(1.5)
	cleanup.tween_callback(p.queue_free)
	return p

