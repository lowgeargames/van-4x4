extends "res://scripts/tow/tow_load.gd"
## Carretinha do gerador (WP-12A): corpo rígido sobre quatro rodas com suspensão própria. Rola, derrapa,
## tomba, capota, salta e continua rebocável de cabeça para baixo (aí só a carcaça raspa). Nada é
## reposicionado quadro a quadro: quem a move é o cabo e a física. Começa atolada.

signal unstuck

const Model = preload("res://scripts/tow/trailer_model.gd")

const MASS: float = 320.0
const MOUNT_Y: float = -0.19
const TRAVEL: float = 0.2
const RAY_OFFSET: float = 0.45
const WHEELS := [Vector3(-0.87, MOUNT_Y, -0.42), Vector3(0.87, MOUNT_Y, -0.42), Vector3(-0.87, MOUNT_Y, 0.46), Vector3(0.87, MOUNT_Y, 0.46)]
const HOOK := Vector3(0.0, -0.13, -2.66)
## Freio do atoleiro por roda, em N (cede conforme ela é arrastada) e a distância até soltar.
const BOG_FORCE: float = 950.0
const BOG_DISTANCE: float = 3.5
## Recuperação junto da van: além disto ela fica onde está (o R não transporta a carga).
const FOLLOW_LIMIT: float = 60.0
const MURK := Color(0.4, 0.29, 0.17)

## 1 = atolada; 0 = solta.
var bog: float = 1.0
var wheels_down: int = 0
## Definidos por quem a cria.
var surfaces: RefCounted
var limits: Node
var towing: bool = false

## Carroceria visível (a central do repetidor a faz tremer na partida).
var visual_body: Node3D
var _wheel_nodes: Array[MeshInstance3D] = []
var _lengths: Array[float] = [TRAVEL, TRAVEL, TRAVEL, TRAVEL]
var _spin: float = 0.0
var _safe := Transform3D.IDENTITY
var _safe_time: float = 0.0


func setup(body_mass: float = MASS, _size: Vector3 = Vector3.ZERO) -> void:
	mass = body_mass
	can_sleep = false
	continuous_cd = true
	linear_damp = 0.02
	angular_damp = 0.6
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.14, -0.02)
	ground_friction = 0.42
	var surface := PhysicsMaterial.new()
	surface.friction = ground_friction
	physics_material_override = surface
	# Cabo mais macio que o da caçamba, que levanta junto nos saltos e não solta no R.
	cable_stiffness = 24000.0
	cable_damping = 3200.0
	cable_force = 10000.0
	cable_length_max = 4.4
	cable_snap = 5.5
	lift_share = 0.65
	facing_limit = -1.2
	stays_hooked = true
	for shape: Array in [
			[Vector3(0, 0.5, 0.1), Vector3(1.48, 1.7, 2.34)], [Vector3(0, 0.1, -1.3), Vector3(1.1, 0.5, 0.5)],
			[Vector3(0, -0.14, -1.95), Vector3(0.34, 0.13, 0.9)],
			[Vector3(-0.88, 0.07, 0.02), Vector3(0.3, 0.2, 1.7)], [Vector3(0.88, 0.07, 0.02), Vector3(0.3, 0.2, 1.7)]]:
		var box := BoxShape3D.new()
		box.size = shape[1]
		var collider := CollisionShape3D.new()
		collider.shape = box
		collider.position = shape[0]
		add_child(collider)
	add_to_group(GROUP)
	visual_body = Model.body()
	add_child(visual_body)
	var mesh: ArrayMesh = Model.wheel()
	for at: Vector3 in WHEELS:
		var wheel: MeshInstance3D = Parts.visual(mesh, at + Vector3.DOWN * 0.13)
		wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(wheel)
		_wheel_nodes.append(wheel)
	for side: float in [-1.0, 1.0]:
		var spray: GPUParticles3D = _make_dust(Vector3(1.6, 1.0, 1.0))
		spray.position = Vector3(side * 0.9, -0.6, 0.75)
		add_child(spray)
		_dust.append(spray)
	add_hook(HOOK, Vector3.FORWARD)


func _ready() -> void:
	super()
	_safe = home


func is_upright() -> bool:
	return global_basis.y.y > 0.8


func ease_friction() -> void:
	super()
	bog *= 0.5


## Fora do mapa ela volta ao último lugar onde esteve de pé, nunca adiante dele.
func send_home() -> void:
	home = _safe
	super()


## A van foi reposicionada com o cabo preso: a carretinha volta para trás dela, de pé. Falso se estiver
## longe demais (fica onde está). Atolada, ela não sai do lugar.
func follow_van(van: RigidBody3D) -> bool:
	if global_position.distance_to(van.global_position) > FOLLOW_LIMIT:
		return false
	if bog > 0.0:
		return global_position.distance_to(van.global_position) < 12.0
	var forward: Vector3 = (-van.global_basis.z).slide(Vector3.UP).normalized()
	if forward.length_squared() < 0.5:
		forward = Vector3.FORWARD
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var room := BoxShape3D.new()
	room.size = Vector3(2.2, 1.3, 4.4)
	var chosen := Transform3D.IDENTITY
	var found: bool = false
	for turn: float in [0.0, 0.6, -0.6, 1.25, -1.25, PI]:
		var back: Vector3 = (-forward).rotated(Vector3.UP, turn)
		var at: Vector3 = van.global_position + back * 6.2
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 5.0, at + Vector3.DOWN * 10.0, collision_mask, [get_rid(), van.get_rid()])
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty():
			continue
		var place := Transform3D(Basis.looking_at(-back), hit.position + Vector3.UP * 0.95)
		if not found:
			chosen = place
			found = true
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = room
		query.transform = place.translated(Vector3.UP * 0.55)
		query.exclude = [get_rid(), van.get_rid()]
		if space.intersect_shape(query, 1).is_empty():
			chosen = place
			break
	if not found:
		return false
	_place(chosen)
	return true


func _place(at: Transform3D) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = at
	reset_physics_interpolation()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if state.linear_velocity.length_squared() > 45.0 * 45.0:
		state.linear_velocity = state.linear_velocity.limit_length(45.0)
	state.angular_velocity = state.angular_velocity.limit_length(10.0)
	wheels_down = 0
	var basis_now: Basis = state.transform.basis
	var up: Vector3 = basis_now.y
	var corner_mass: float = mass / 4.0
	var spring: float = corner_mass * 140.0
	var damper: float = 1.4 * sqrt(spring * corner_mass)
	var space: PhysicsDirectSpaceState3D = state.get_space_state()
	var center: Vector3 = basis_now * center_of_mass
	var muddy: bool = surfaces != null and surfaces.mud_at(state.transform.origin)
	var wet: bool = surfaces != null and surfaces.water_at(state.transform.origin + Vector3.DOWN * 0.5)
	var forward_speed: float = state.linear_velocity.dot(-basis_now.z)
	_spin = wrapf(_spin + forward_speed * state.step / Model.WHEEL_RADIUS, -PI, PI)
	# Solta, o freio de inércia a segura logo; parada, fica no lugar mesmo em ladeira.
	var parked: bool = state.linear_velocity.length() < 1.2
	for i in WHEELS.size():
		var mount: Vector3 = state.transform * (WHEELS[i] as Vector3)
		var from: Vector3 = mount + up * RAY_OFFSET
		var query := PhysicsRayQueryParameters3D.create(from, mount - up * (TRAVEL + Model.WHEEL_RADIUS), collision_mask, [get_rid()])
		var hit: Dictionary = space.intersect_ray(query)
		_lengths[i] = TRAVEL
		if hit.is_empty() or up.y < 0.3 or hit.normal.dot(up) < 0.4:
			continue
		var length: float = clampf(from.distance_to(hit.position) - RAY_OFFSET - Model.WHEEL_RADIUS, 0.0, TRAVEL)
		_lengths[i] = length
		wheels_down += 1
		var normal: Vector3 = hit.normal
		var offset: Vector3 = hit.position - state.transform.origin
		var velocity: Vector3 = state.linear_velocity + state.angular_velocity.cross(offset - center)
		var load_force: float = clampf(spring * (TRAVEL - length) - damper * velocity.dot(normal), 0.0, corner_mass * 40.0)
		state.apply_force(normal * load_force, offset)
		var forward: Vector3 = (-basis_now.z).slide(normal).normalized()
		var right: Vector3 = forward.cross(normal).normalized()
		var side_speed: float = velocity.dot(right)
		var roll_speed: float = velocity.dot(forward)
		# Aderência lateral limitada: de lado, ela escorrega (e pode tombar). Na lama escorrega mais.
		var grip: float = 0.55 if muddy else (0.75 if wet else 1.05)
		var side: float = clampf(-side_speed * corner_mass * 12.0, -grip * load_force, grip * load_force)
		var drag: float = corner_mass * (0.8 + 0.2 * absf(roll_speed) if muddy else 0.4)
		var limit: float = drag + bog * BOG_FORCE
		if not towing:
			limit = maxf(limit, load_force * (1.0 if parked else 0.3))
		var roll: float = clampf(-roll_speed * corner_mass * 20.0, -limit, limit)
		# Aplicadas acima do contato: tomba numa guinada forte, não em qualquer curva.
		var point: Vector3 = offset + up * 0.3
		state.apply_force(right * side + forward * roll, point)
	if wet:
		var flat := Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
		state.apply_central_force(-flat * mass * 0.7)


func _physics_process(delta: float) -> void:
	var at: Vector3 = global_position
	var flat_speed: float = Vector2(linear_velocity.x, linear_velocity.z).length()
	if bog > 0.0 and towing and flat_speed > 0.25:
		bog = maxf(0.0, bog - flat_speed * delta / BOG_DISTANCE)
		if bog == 0.0:
			unstuck.emit()
	var under: bool = limits != null and at.y < limits.ground_height(at.x, at.z) - 3.0
	if under or at.y < LOWEST_Y or not Swamp.playable(Vector2(at.x, at.z), 5.0):
		send_home()
		return
	_safe_time += delta
	if _safe_time >= 1.0 and wheels_down == 4 and is_upright() and Swamp.playable(Vector2(at.x, at.z), 30.0):
		_safe_time = 0.0
		var forward: Vector3 = (-global_basis.z).slide(Vector3.UP).normalized()
		_safe = Transform3D(Basis.looking_at(forward), at + Vector3.UP * 0.4)


func _process(delta: float) -> void:
	_clock += delta
	for i in _marks.size():
		var pulse: float = 1.0 + 0.22 * (0.5 + 0.5 * sin(_clock * 7.0)) if i == _highlight else 1.0
		# Aro menor que o da caçamba, na proporção do engate.
		_marks[i].scale = Vector3.ONE * pulse * 0.55
	var speed: float = Vector2(linear_velocity.x, linear_velocity.z).length()
	for i in _wheel_nodes.size():
		# Atolada, os pneus aparecem meio enterrados.
		_wheel_nodes[i].position = (WHEELS[i] as Vector3) + Vector3.DOWN * (_lengths[i] + bog * 0.15)
		_wheel_nodes[i].rotation = Vector3(-_spin, 0.0, 0.0)
	var wet: bool = surfaces != null and surfaces.water_at(global_position + Vector3.DOWN * 0.5)
	var muddy: bool = surfaces != null and surfaces.mud_at(global_position)
	var spraying: bool = speed > 1.0 and wheels_down > 0
	for spray: GPUParticles3D in _dust:
		spray.emitting = spraying
		spray.amount_ratio = clampf(speed / 9.0, 0.2, 1.0)
		var material := spray.process_material as ParticleProcessMaterial
		material.color = Color(0.55, 0.45, 0.28, 0.75) if wet else (Color(MURK, 0.9) if muddy else DUST_COLOR)
	# O arrasto de metal só quando ela está de lado ou de teto.
	var scraping: bool = global_basis.y.y < 0.6 and speed > 0.4
	AudioKit.drive(_drag, clampf((speed - 0.2) / 4.0, 0.0, 1.0) if scraping else 0.0, -7.0, 0.7 + minf(speed, 8.0) * 0.04)
