extends Node3D
## Procedural life for a creature body. No keyframes: breathing,
## head bob, tail wag, wing flap, squash, all math with a per-
## creature phase so a squad never moves in lockstep. States:
## idle, stun, ko. Impulses: attack lunge, hit shake.

var state := "idle"
var _phase := 0.0
var _time := 0.0
var _attack_t := 0.0
var _hit_t := 0.0
var _prev_pos := Vector3.ZERO
var _speed := 0.0
var _attack_style := ""


func _ready() -> void:
	_phase = float(absi(name.hash()) % 628) / 100.0


func set_state(next: String) -> void:
	state = next


func play_attack(style: String = "") -> void:
	_attack_style = style
	_attack_t = 0.38


func play_hit() -> void:
	_hit_t = 0.32
	_flash(0.18)


func _flash(dur: float) -> void:
	var meshes: Array = []
	_collect_meshes(self, meshes)
	for mesh in meshes:
		var mat := mesh.material_override as StandardMaterial3D
		if mat == null:
			continue
		var original := mat.albedo_color
		mat.albedo_color = original.lightened(0.75)
		var tween := create_tween()
		tween.tween_interval(dur)
		tween.tween_callback(func() -> void:
			if is_instance_valid(mat):
				mat.albedo_color = original)


func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_meshes(child, out)


func _socket(socket_name: String) -> Node3D:
	return get_node_or_null("Rig/" + socket_name) as Node3D


func _process(delta: float) -> void:
	_time += delta
	if delta > 0.0:
		_speed = lerpf(_speed, global_position.distance_to(_prev_pos) / delta, delta * 8.0)
	_prev_pos = global_position
	var rig := get_node_or_null("Rig") as Node3D
	if rig == null:
		return
	var t := _time * 2.2 + _phase
	# Status tells live on the root, outside the rig, so a KO
	# fall never buries the stars. Each moves like its status.
	var stars := get_node_or_null("StunTell") as Node3D
	if stars and stars.visible:
		stars.rotation.y = _time * 3.2 + _phase
		stars.position.y = 1.35 + 0.06 * sin(_time * 5.0 + _phase)
	var mark := get_node_or_null("MarkTell") as Node3D
	if mark and mark.visible:
		mark.rotation.y = -_time * 1.6
		mark.position.y = 1.45 + 0.05 * sin(_time * 3.0 + _phase)
	var burn := get_node_or_null("BurnTell") as Node3D
	if burn and burn.visible:
		burn.scale = Vector3.ONE * (1.0 + 0.16 * sin(_time * 11.0 + _phase))
	var poison := get_node_or_null("PoisonTell") as Node3D
	if poison and poison.visible:
		poison.position.y = 0.08 * sin(_time * 2.4 + _phase)
	if state == "ko":
		rig.rotation.z = lerpf(rig.rotation.z, PI / 2.2, delta * 6.0)
		rig.position.y = lerpf(rig.position.y, 0.05, delta * 6.0)
		return
	rig.rotation.z = lerpf(rig.rotation.z, 0.0, delta * 8.0)
	# Breathing bob and squash: alive, never still.
	var breathe := sin(t)
	var moving := clampf(_speed / 2.5, 0.0, 1.0)
	# Walk bob rides over breathing when the body glides hexes.
	rig.position.y = 0.03 + 0.035 * breathe + moving * 0.07 * absf(sin(_time * 9.0 + _phase))
	rig.rotation.z += moving * 0.06 * sin(_time * 9.0 + _phase)
	rig.scale = Vector3(1.0 - 0.02 * breathe, 1.0 + 0.03 * breathe, 1.0 - 0.02 * breathe)
	var head := _socket("Head")
	if head:
		head.rotation.z = 0.07 * sin(t * 1.4)
		head.rotation.y = 0.10 * sin(t * 0.6)
	var tail := _socket("Tail")
	if tail:
		tail.rotation.y = (0.28 + 0.30 * moving) * sin(t * 2.6 + moving * _time * 4.0)
		tail.rotation.z = 0.08 * sin(t * 2.6 + 1.2)
	var limbs := _socket("Limbs")
	if limbs:
		# Wings flap, legs shift weight; moving, legs swing and
		# wings beat harder. Same socket, one rhythm.
		limbs.rotation.x = (0.10 + 0.35 * moving) * sin(t * 3.4 + moving * _time * 6.0)
		limbs.rotation.z = 0.03 * sin(t) + moving * 0.30 * sin(_time * 9.0 + _phase)
	var hide := _socket("Hide")
	if hide:
		hide.scale = Vector3.ONE * (1.0 + 0.02 * sin(t + 0.5))
	if state == "stun":
		rig.rotation.z = 0.16 * sin(_time * 7.0 + _phase)
		if head:
			head.rotation.z = -0.35 + 0.12 * sin(_time * 5.0)
	if _attack_t > 0.0:
		_attack_t -= delta
		var k := sin(clampf(_attack_t / 0.38, 0.0, 1.0) * PI)
		match _attack_style:
			"ram": # full charge, head down
				rig.position.x = 0.55 * k
				rig.rotation.z -= 0.35 * k
			"ember_lob", "bile_spit": # ranged lob, hop and recoil
				rig.position.x = -0.12 * k
				rig.position.y += 0.30 * k
				rig.rotation.z += 0.25 * k
			"vine_lash": # stretch long
				rig.scale.x *= 1.0 + 0.35 * k
				rig.position.x = 0.20 * k
			"rend": # slash twist
				rig.position.x = 0.40 * k
				rig.rotation.y += 0.7 * k
			"arc_beak": # double peck
				rig.position.x = 0.30 * absf(sin(clampf(_attack_t / 0.38, 0.0, 1.0) * PI * 2.0))
				rig.rotation.z -= 0.30 * k
			"smoke_veil": # crouch down into the smoke
				rig.position.y -= 0.16 * k
				rig.scale.y *= 1.0 - 0.18 * k
			"pollen_puff": # rear up and shake the pollen loose
				rig.position.y += 0.14 * k
				rig.rotation.z += 0.18 * k + 0.06 * sin(_time * 30.0) * k
			"upheave": # slam down, the ground answers
				rig.position.y += 0.28 * k - 0.20 * k * k
				rig.rotation.z -= 0.30 * k
			"mark": # lean in and point the target out
				rig.position.x = 0.22 * k
				rig.rotation.z -= 0.12 * k
				if tail:
					tail.rotation.y += 0.6 * k
			"tailwind": # lean into the gust, tail streaming
				rig.position.x = 0.30 * k
				rig.rotation.z -= 0.28 * k
				if tail:
					tail.rotation.z += 0.5 * k
			"siphon": # lean back and pull the life in
				rig.position.x = -0.26 * k
				rig.rotation.z += 0.30 * k
			_: # net: rear up
				rig.position.x = 0.34 * k
				rig.rotation.z -= 0.22 * k
	else:
		rig.position.x = lerpf(rig.position.x, 0.0, delta * 10.0)
	if _hit_t > 0.0:
		_hit_t -= delta
		var k := _hit_t / 0.32
		rig.position.x -= 0.16 * k
		rig.rotation.y = 0.25 * sin(_time * 40.0) * k
	else:
		rig.rotation.y = lerpf(rig.rotation.y, 0.0, delta * 10.0)
