extends SceneTree
## Teste focal da dirigibilidade (WP-04A), sem frameworks, em rampas sintéticas. Executar com:
##   godot --headless --path game --script res://tests/driving_feel_test.gd
## Cobre estacionar, derrapar sem capotar, acelerar e acabar o turbo sem degrau e derrubar árvores.
## Não substitui o playtest: sensação, mata real, lama, água e áudio são conferidos à parte.

const VAN := "res://scenes/van_prototype.tscn"
const Nature := preload("res://scripts/nature_interactions.gd")
const DT: float = 1.0 / 60.0

var van: RigidBody3D
var _stage: Node3D
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print("[ok]    " if condition else "[FALHA] ", message)
	_failures += int(not condition)


func _seconds(duration: float) -> void:
	for i in roundi(duration / DT):
		await physics_frame


# Rampa que sobe no sentido -Z, com a van apoiada nela; "yaw" gira a van sobre a rampa.
func _spawn(angle: float, yaw: float = 0.0, speed: float = 0.0, height: float = 0.52) -> void:
	for action in ["accelerate", "reverse", "steer_left", "steer_right", "handbrake", "turbo"]:
		Input.action_release(action)
	if _stage != null:
		_stage.queue_free()
		await physics_frame
	_stage = Node3D.new()
	root.add_child(_stage)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(angle))
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2000, 4, 2000)
	shape.shape = box
	ground.add_child(shape)
	ground.transform = Transform3D(tilt, -tilt.y * 2.0)
	_stage.add_child(ground)
	van = (load(VAN) as PackedScene).instantiate()
	van.turbo_energy_enabled = true
	van.fall_recovery_height = -10000.0
	var basis := tilt * Basis(Vector3.UP, yaw)
	van.transform = Transform3D(basis, tilt.y * height)
	_stage.add_child(van)
	van.linear_velocity = -basis.z * speed
	await physics_frame


# Deslocamento em 3 s depois de assentar.
func _drift_after_rest(angle: float, yaw: float, action: String) -> float:
	await _spawn(angle, yaw)
	if action != "":
		Input.action_press(action)
	await _seconds(1.0)
	var start: Vector3 = van.global_position
	await _seconds(3.0)
	return start.distance_to(van.global_position)


# Uma árvore sintética 14 m à frente, com os mesmos nós de uma cena de natureza.
func _plant_tree() -> Node3D:
	var nature: Node3D = Nature.new()
	var visual := MultiMeshInstance3D.new()
	visual.name = "Tree"
	visual.multimesh = MultiMesh.new()
	visual.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	visual.multimesh.mesh = BoxMesh.new()
	# O buffer é entregue pronto: o renderizador headless não o monta pela contagem.
	visual.multimesh.instance_count = 1
	visual.multimesh.buffer = PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, -14])
	nature.add_child(visual)
	var pose := Transform3D(Basis.IDENTITY, Vector3(0, 0, -14))
	for holder: Array in [["TreeContacts", Area3D.new(), 0.54], ["StandingTrunks", StaticBody3D.new(), 0.45]]:
		var body: CollisionObject3D = holder[1]
		body.name = holder[0]
		var trunk := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = holder[2]
		capsule.height = 4.0
		trunk.shape = capsule
		trunk.position = pose.origin + Vector3.UP * 2.0
		trunk.set_meta("tree_index", 0)
		body.add_child(trunk)
		nature.add_child(body)
	var fragments := GPUParticles3D.new()
	fragments.name = "BreakFragments"
	fragments.emitting = false
	var leaves := GPUParticles3D.new()
	leaves.name = "Leaves"
	leaves.emitting = false
	fragments.add_child(leaves)
	nature.add_child(fragments)
	nature.van_path = NodePath("../" + van.name)
	var bindings: Array[Dictionary] = [{"path": NodePath("Tree"), "instance": 0, "transform": pose}]
	nature.tree_bindings = bindings
	_stage.add_child(nature)
	return nature


func _run() -> void:
	print("== Teste de dirigibilidade (Godot %s) ==" % Engine.get_version_info().string)
	for case: Array in [[0.0, 0.0, ""], [20.0, 0.0, ""], [20.0, PI * 0.5, ""], [20.0, PI * 0.5, "handbrake"], [32.0, 0.0, "handbrake"]]:
		var moved: float = await _drift_after_rest(case[0], case[1], case[2])
		_check(moved < 0.05, "parada em %d graus%s (%s): %.3f m em 3 s" % [case[0], " de lado" if case[1] != 0.0 else "", "freio de mão" if case[2] != "" else "sem comando", moved])
	var slid: float = await _drift_after_rest(40.0, 0.0, "")
	_check(slid > 1.0, "rampa extrema continua escorregando: %.1f m" % slid)

	await _spawn(0.0, 0.0, 6.0, 12.0)
	Input.action_press("handbrake")
	var from: Vector3 = van.global_position
	await _seconds(1.0)
	_check(from.y - van.global_position.y > 4.0 and from.z - van.global_position.z > 5.5, "no ar nada segura a van: caiu %.1f m e avançou %.1f m" % [from.y - van.global_position.y, from.z - van.global_position.z])

	await _spawn(0.0, 0.0, 22.0)
	Input.action_press("handbrake")
	Input.action_press("steer_left")
	var tilt: float = 0.0
	for i in 90:
		await physics_frame
		tilt = maxf(tilt, van.global_basis.y.angle_to(Vector3.UP))
	Input.action_release("handbrake")
	Input.action_release("steer_left")
	for i in 90:
		await physics_frame
		tilt = maxf(tilt, van.global_basis.y.angle_to(Vector3.UP))
	var slip: float = absf(van.linear_velocity.dot(van.global_basis.x))
	_check(rad_to_deg(tilt) < 25.0 and slip < 1.0, "derrapagem longa volta à aderência sem capotar: %.1f graus, %.2f m/s de lado" % [rad_to_deg(tilt), slip])

	await _spawn(0.0)
	Input.action_press("accelerate")
	await _seconds(7.0)
	var cruise: float = van.linear_velocity.length() * 3.6
	_check(cruise > 85.0 and cruise < 100.0, "velocidade de cruzeiro na terra: %.1f km/h" % cruise)
	Input.action_press("turbo")
	await _seconds(3.0)
	var boosted: float = van.linear_velocity.length() * 3.6
	_check(boosted > 120.0 and boosted < 145.0, "turbo em 3 s: %.1f km/h" % boosted)
	Input.action_release("turbo")
	var previous: float = van.linear_velocity.length()
	var worst: float = 0.0
	for i in 120:
		await physics_frame
		worst = minf(worst, (van.linear_velocity.length() - previous) / DT)
		previous = van.linear_velocity.length()
	_check(worst > -6.0 and previous * 3.6 > 105.0, "fim do turbo sem degrau: pior %.1f m/s², %.1f km/h após 2 s" % [worst, previous * 3.6])

	await _spawn(0.0, 0.0, 18.0)
	var nature := _plant_tree()
	var before: float = 0.0
	for i in 90:
		if nature.broken_count == 0:
			before = van.linear_velocity.length()
		await physics_frame
		if nature.broken_count > 0:
			break
	await _seconds(0.1)
	var kept: float = van.linear_velocity.length() / maxf(before, 0.01)
	_check(nature.broken_count == 1 and kept > 0.75 and kept < 0.95, "árvore a %.0f km/h quebra e a van mantém %d%%" % [before * 3.6, roundi(kept * 100.0)])

	await _spawn(0.0, 0.0, 4.0)
	van.global_position.z = -9.0
	nature = _plant_tree()
	for i in 150:
		if van.linear_velocity.length() < 4.0:
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		await physics_frame
	_check(nature.broken_count == 0 and van.global_position.z > -12.0, "devagar o tronco segura a van (z=%.1f)" % van.global_position.z)

	Input.action_release("accelerate")
	_stage.queue_free()
	await physics_frame
	await create_timer(0.3).timeout
	print("== %d falha(s) ==" % _failures)
	quit(1 if _failures > 0 else 0)
