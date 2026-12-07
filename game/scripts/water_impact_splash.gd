extends Node3D
## Efeito visual: lê a van e o contorno da WaterZone, sem aplicar forças.

signal splash_triggered(impact_speed: float, strength: float)

const Kit = preload("res://scripts/fx_kit.gd")

@export_range(0.1, 15.0) var minimum_impact_speed: float = 3.5
@export_range(5.0, 40.0) var strong_impact_speed: float = 20.0
@export_range(0.0, 1.0) var horizontal_weight: float = 0.6
@export_range(0.1, 3.0) var impact_cooldown: float = 1.0
@export_range(0.2, 2.0) var reset_grace_time: float = 0.6
@export_range(0.1, 2.0) var rearm_clearance: float = 0.45
## Cor da água: branca no lago, barrenta no pântano (definir antes de entrar na árvore).
var tint := Color.WHITE

var _polygon = PackedVector2Array()
var _body: RigidBody3D
var _collision: CollisionShape3D
var _hull = PackedVector3Array()
var _wheels: Array[Node3D] = []
var _wet: bool = false
var _armed: bool = true
var _clear_time: float = 0.0
var _cooldown: float = 0.0
var _reset_grace: float = 0.0
var _wheel_radius: float = 0.45
var _linger: float = 0.0
# Jatos da coroa (Spray), névoa, anel de espuma no impacto e esteira durante a travessia.
var _material: ParticleProcessMaterial
var _mist: GPUParticles3D
var _ring: GPUParticles3D
var _wake: GPUParticles3D
@onready var _zone: Area3D = get_parent() as Area3D
@onready var _emitter: GPUParticles3D = $Spray


func _ready() -> void:
	_build_effects()
	add_to_group(&"water_splash")
	var volume: CollisionShape3D = _zone.get_node_or_null("WaterVolume") as CollisionShape3D
	if volume == null or not volume.shape is ConvexPolygonShape3D:
		push_error("WaterImpactSplash: WaterVolume deve conter o volume convexo do lago.")
		set_physics_process(false)
		return
	var points: PackedVector3Array = volume.shape.points
	for i in range(0, points.size(), 2):
		var p: Vector3 = volume.global_transform * points[i]
		_polygon.append(Vector2(p.x, p.z))
	_zone.body_entered.connect(_on_body_entered)
	_zone.body_exited.connect(_on_body_exited)
	set_physics_process(false)


func _build_effects() -> void:
	_material = Kit.process(Kit.Motion.DART)
	_material.emission_box_extents = Vector3(1.35, 0.05, 1.8)
	_material.direction = Vector3(0.0, 1.0, 0.0)
	_material.spread = 58.0
	_material.gravity = Vector3(0.0, -13.0, 0.0)
	_material.color = Color(0.82, 0.95, 0.98) * tint
	_emitter.process_material = _material
	_emitter.draw_pass_1 = Kit.streak_mesh(0.95)
	_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_emitter.fixed_fps = 0
	_emitter.visible = false

	var mist: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
	mist.emission_box_extents = Vector3(1.4, 0.15, 1.9)
	mist.direction = Vector3(0.0, 1.0, 0.0)
	mist.spread = 65.0
	mist.gravity = Vector3(0.0, -2.5, 0.0)
	mist.color = Color(0.94, 0.99, 1.0, 0.44) * tint
	var spray: Mesh = Kit.puff_mesh()
	(spray.surface_get_material(0) as ShaderMaterial).set_shader_parameter("ground_lift", 0.3)
	_mist = _add_emitter("Mist", 22, 1.0, spray, mist, true)

	var ring: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
	ring.emission_box_extents = Vector3(0.3, 0.0, 0.5)
	ring.spread = 0.0
	ring.initial_velocity_min = 0.0
	ring.initial_velocity_max = 0.0
	ring.gravity = Vector3.ZERO
	ring.color = Color(0.93, 0.98, 0.97, 0.9) * tint
	_ring = _add_emitter("Ring", 3, 1.5, Kit.foam_mesh(), ring, true)

	var wake: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
	wake.emission_box_extents = Vector3(0.9, 0.0, 0.35)
	wake.spread = 0.0
	wake.initial_velocity_min = 0.0
	wake.initial_velocity_max = 0.0
	wake.gravity = Vector3.ZERO
	wake.color = Color(0.90, 0.97, 0.96, 0.62) * tint
	_wake = _add_emitter("Wake", 48, 2.1, Kit.foam_mesh(), wake, false)


func _add_emitter(label: String, amount: int, lifetime: float, mesh: Mesh, process: ParticleProcessMaterial, burst: bool) -> GPUParticles3D:
	var emitter: GPUParticles3D = Kit.emitter(label, amount, lifetime, mesh, process)
	emitter.top_level = true
	emitter.one_shot = burst
	emitter.explosiveness = 0.9 if burst else 0.0
	emitter.visible = false
	add_child(emitter)
	return emitter


## Poças sem área própria (pântano): quem controla informa o contorno ao entrar e ao sair.
func engage(body: Node3D, polygon: PackedVector2Array) -> void:
	_polygon = polygon
	_on_body_entered(body)


func disengage(body: Node3D) -> void:
	_on_body_exited(body)


func _on_body_entered(body: Node3D) -> void:
	if not body is RigidBody3D or not body.has_method("enter_water"):
		return
	_body = body as RigidBody3D
	_wheel_radius = float(body.get_script().get_script_constant_map().get("WHEEL_RADIUS", 0.45))
	_collision = body.get_node("BodyCollision") as CollisionShape3D
	_hull = _collision.shape.points
	_wheels.clear()
	for name_text in ["WheelFrontLeft", "WheelFrontRight", "WheelRearLeft", "WheelRearRight"]:
		_wheels.append(body.get_node(name_text + "/WheelVisual") as Node3D)
	_body.set_meta("water_surface_polygon", _polygon)
	_wet = false
	_armed = true
	_clear_time = 0.0
	set_physics_process(true)


func _on_body_exited(body: Node3D) -> void:
	if body != _body:
		return
	if body.has_meta("water_surface_polygon"):
		body.remove_meta("water_surface_polygon")
	_body = null
	_wet = false
	_wake.emitting = false
	# Os efeitos ainda no ar terminam antes de os emissores sumirem.
	_linger = _wake.lifetime + 0.3


func _surface_probe() -> Vector3:
	var lowest = Vector3(0, INF, 0)
	for wheel in _wheels:
		var p = wheel.global_position - Vector3.UP * _wheel_radius
		if p.y < lowest.y and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), _polygon):
			lowest = p
	# O casco também permite detectar o impacto de lado ou de cabeça para baixo.
	var transform_now: Transform3D = _collision.global_transform
	for vertex in _hull:
		var p = transform_now * vertex
		if p.y < lowest.y and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), _polygon):
			lowest = p
	return lowest


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_reset_grace = maxf(0.0, _reset_grace - delta)
	if not is_instance_valid(_body):
		_linger = maxf(0.0, _linger - delta)
		if _cooldown == 0.0 and _reset_grace == 0.0 and _linger == 0.0:
			for emitter: GPUParticles3D in [_emitter, _mist, _ring, _wake]:
				emitter.visible = false
			set_physics_process(false)
		return
	if Input.is_action_pressed("reset_vehicle") or _body.freeze:
		_reset_grace = reset_grace_time
		_armed = false
	var probe = _surface_probe()
	var touching: bool = probe.y <= _zone.global_position.y + 0.05
	_update_wake(touching)
	if touching and not _wet:
		if _armed and _cooldown == 0.0 and _reset_grace == 0.0:
			var offset = probe - (_body.global_transform * _body.center_of_mass)
			var velocity = _body.linear_velocity + _body.angular_velocity.cross(offset)
			var falling = maxf(0.0, -velocity.y)
			var horizontal = Vector2(velocity.x, velocity.z).length() * horizontal_weight
			var impact_speed = sqrt(falling * falling + horizontal * horizontal)
			if impact_speed >= minimum_impact_speed:
				_emit_impact(impact_speed, probe)
		_armed = false
	if probe.y > _zone.global_position.y + rearm_clearance:
		_clear_time += delta
		if _clear_time >= 0.3 and _reset_grace == 0.0:
			_armed = true
	else:
		_clear_time = 0.0
	_wet = touching


func _emit_impact(impact_speed: float, contact_point: Vector3) -> void:
	var strength = clampf(impact_speed / maxf(strong_impact_speed, minimum_impact_speed), 0.0, 1.0)
	_cooldown = impact_cooldown
	_material.initial_velocity_min = lerpf(2.5, 6.0, strength)
	_material.initial_velocity_max = lerpf(7.0, 15.0, strength)
	_material.scale_min = lerpf(0.45, 0.8, strength)
	_material.scale_max = lerpf(0.9, 2.1, strength)
	_emitter.amount_ratio = lerpf(0.35, 1.0, strength)
	var mist := _mist.process_material as ParticleProcessMaterial
	mist.initial_velocity_min = lerpf(1.0, 2.5, strength)
	mist.initial_velocity_max = lerpf(3.0, 7.0, strength)
	mist.scale_min = lerpf(0.8, 1.5, strength)
	mist.scale_max = lerpf(1.3, 2.5, strength)
	_mist.amount_ratio = lerpf(0.4, 1.0, strength)
	var ring := _ring.process_material as ParticleProcessMaterial
	ring.scale_min = lerpf(2.5, 4.0, strength)
	ring.scale_max = lerpf(4.0, 7.5, strength)
	var center = _body.global_position
	if not Geometry2D.is_point_in_polygon(Vector2(center.x, center.z), _polygon):
		center = contact_point
	# A coroa nasce comprida no sentido da van e um pouco à frente, onde ela vai bater.
	var flat := Vector3(_body.linear_velocity.x, 0.0, _body.linear_velocity.z)
	var turn: Basis = Basis.looking_at(flat.normalized()) if flat.length_squared() > 1.0 else Basis.IDENTITY
	var at := Vector3(center.x, _zone.global_position.y + 0.12, center.z) + flat * 0.05
	for emitter: GPUParticles3D in [_emitter, _mist, _ring]:
		emitter.visible = true
		emitter.global_transform = Transform3D(turn, at + (Vector3.DOWN * 0.04 if emitter == _ring else Vector3.ZERO))
		emitter.emitting = true
		emitter.restart()
	splash_triggered.emit(impact_speed, strength)


# Esteira de espuma atrás da van enquanto ela se move dentro da água.
func _update_wake(touching: bool) -> void:
	var flat := Vector3(_body.linear_velocity.x, 0.0, _body.linear_velocity.z)
	var speed: float = flat.length()
	var center: Vector3 = _body.global_position
	var on: bool = (
		touching and speed > 1.5 and not _body.freeze and _reset_grace == 0.0
		and Geometry2D.is_point_in_polygon(Vector2(center.x, center.z), _polygon)
	)
	_wake.emitting = on
	if not on:
		return
	_wake.visible = true
	var material := _wake.process_material as ParticleProcessMaterial
	material.scale_min = 1.1 + minf(speed * 0.08, 0.9)
	material.scale_max = 1.9 + minf(speed * 0.16, 1.8)
	_wake.amount_ratio = clampf(0.25 + speed / 12.0, 0.0, 1.0)
	var back: Vector3 = center - flat / speed * 1.9
	_wake.global_transform = Transform3D(Basis.looking_at(flat / speed), Vector3(back.x, _zone.global_position.y + 0.05, back.z))
