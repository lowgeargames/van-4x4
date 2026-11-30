extends Marker3D
## Escapamento da LG-01 (WP-04B). O próprio marcador é a boca do cano, com +Z apontando para fora.
## Fumaça em pulsos na marcha lenta e mais densa em aceleração; com o turbo ativo, fogo preso à boca
## e faíscas; ao soltar, um bafo escuro. Só apresentação: lê o controlador e o motor.

const Kit = preload("res://scripts/fx_kit.gd")

const SMOKE_AMOUNT: int = 44
const SPARK_AMOUNT: int = 30
const IDLE_SMOKE := Color(0.80, 0.78, 0.75, 0.42)
const LOAD_SMOKE := Color(0.42, 0.40, 0.39, 0.50)
const BURNT_SMOKE := Color(0.24, 0.22, 0.21, 0.60)

## Multiplica a fumaça (0 desliga).
@export_range(0.0, 2.0) var smoke_intensity: float = 1.0
## Tamanho do fogo: comprimento em metros e escala do conjunto (0 desliga).
@export_range(0.0, 3.0) var flame_length: float = 2.35
@export_range(0.0, 2.0) var flame_scale: float = 1.0
## Segundos de bafo escuro depois do turbo.
@export_range(0.0, 2.0) var afterburn_time: float = 0.7

## Quanto o fogo está aceso, de 0 a 1.
var flame_weight: float = 0.0

var _smoke: GPUParticles3D
var _sparks: GPUParticles3D
var _flame := Node3D.new()
var _flame_materials: Array[ShaderMaterial] = []
var _time: float = 0.0
var _ignition: float = 0.0
var _afterburn: float = 0.0
var _was_boosting: bool = false
var _previous_speed: float = 0.0
var _acceleration: float = 0.0
var _sparks_idle: float = 0.0
var _previous_position := Vector3.ZERO
@onready var _van: RigidBody3D = get_parent() as RigidBody3D


func _ready() -> void:
	var smoke_material: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
	smoke_material.emission_box_extents = Vector3(0.025, 0.025, 0.05)
	smoke_material.spread = 14.0
	smoke_material.gravity = Vector3(0.0, 1.5, 0.0)
	smoke_material.damping_min = 1.6
	smoke_material.damping_max = 2.6
	_smoke = Kit.emitter("Smoke", SMOKE_AMOUNT, 1.25, Kit.puff_mesh(), smoke_material)
	# A fumaça nasce junto à lente em poses fechadas: o esmaecer fica mais curto que o da poeira.
	(_smoke.draw_pass_1.surface_get_material(0) as ShaderMaterial).set_shader_parameter("near_fade", Vector2(1.2, 3.0))
	_smoke.visible = false
	add_child(_smoke)

	var spark_material: ParticleProcessMaterial = Kit.process(Kit.Motion.DART)
	spark_material.emission_box_extents = Vector3(0.04, 0.04, 0.04)
	spark_material.direction = Vector3(0.0, 0.18, 1.0)
	spark_material.spread = 24.0
	spark_material.initial_velocity_min = 5.0
	spark_material.initial_velocity_max = 11.0
	spark_material.gravity = Vector3(0.0, -9.0, 0.0)
	spark_material.color = Color(1.0, 0.72, 0.18)
	spark_material.scale_min = 0.16
	spark_material.scale_max = 0.42
	_sparks = Kit.emitter("Sparks", SPARK_AMOUNT, 0.4, Kit.streak_mesh(1.1), spark_material)
	_sparks.visible = false
	add_child(_sparks)

	_flame.name = "Flame"
	add_child(_flame)
	# Casca laranja com línguas abertas e um miolo curto, claro e azulado.
	_add_flame("Outer", Kit.flame_mesh(0.36, 12, 6), {"length_m": 1.0, "curl": 0.34})
	_add_flame("Core", Kit.flame_mesh(0.18, 8, 0), {
		"length_m": 0.46, "curl": 0.09,
		"color_base": Color(0.45, 0.72, 1.0), "color_mid": Color(0.82, 0.96, 1.0), "color_tip": Color(1.0, 0.86, 0.35),
	}, 1)
	_flame.visible = false
	_previous_position = global_position


func _add_flame(label: String, mesh: ArrayMesh, parameters: Dictionary, priority: int = 0) -> void:
	var material := ShaderMaterial.new()
	material.shader = Kit.FLAME
	material.render_priority = priority
	for key: String in parameters:
		material.set_shader_parameter(key, parameters[key])
	material.set_meta(&"length", parameters.length_m)
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O shader estica e balança a malha além da caixa original.
	visual.custom_aabb = AABB(Vector3(-1.6, -1.2, -0.2), Vector3(3.2, 3.2, 4.4))
	visual.add_to_group(Kit.WARMUP_GROUP)
	_flame.add_child(visual)
	_flame_materials.append(material)


func _process(delta: float) -> void:
	# No preparo gráfico a van fica congelada e os nós são do preparo.
	if _van.freeze:
		return
	var engine: Node = _van.get_node_or_null("VanEngineAudio")
	var running: bool = engine == null or engine.engine_enabled
	var forward: float = _van.linear_velocity.dot(-_van.global_basis.z)
	var speed: float = _van.linear_velocity.length()
	if global_position.distance_to(_previous_position) > maxf(3.0, speed * delta * 3.0):
		clear()
	_previous_position = global_position
	_acceleration = lerpf(_acceleration, clampf((speed - _previous_speed) / maxf(delta, 0.001) / 8.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	_previous_speed = speed
	var throttle: float = absf(Input.get_axis("reverse", "accelerate")) if _van.player_input_enabled else 0.0
	var boosting: bool = running and _van.turbo_active
	if boosting and not _was_boosting:
		_ignition = 0.22
	elif _was_boosting and not boosting:
		_afterburn = afterburn_time
	_was_boosting = boosting
	_time += delta
	_ignition = maxf(0.0, _ignition - delta)
	_afterburn = maxf(0.0, _afterburn - delta)
	flame_weight = move_toward(flame_weight, 1.0 if boosting else 0.0, (9.0 if boosting else 5.0) * delta)
	_update_flame()
	_update_smoke(running, forward, speed, throttle)
	_sparks.emitting = boosting and flame_scale > 0.0
	if _sparks.emitting:
		_sparks.visible = true
		_sparks.global_transform = global_transform
		_sparks_idle = 0.0
	elif _sparks.visible:
		# Some depois que a última faísca apaga, para não custar desenho.
		_sparks_idle += delta
		_sparks.visible = _sparks_idle < 0.6


func _update_flame() -> void:
	_flame.visible = flame_weight > 0.02 and flame_scale > 0.0
	if not _flame.visible:
		return
	# Estouro na partida do turbo, depois um tremor constante.
	var pop: float = 1.0 + _ignition * 2.2
	_flame.scale = Vector3.ONE * flame_scale * (0.55 + 0.45 * flame_weight) * (1.0 + _ignition)
	for material: ShaderMaterial in _flame_materials:
		material.set_shader_parameter("time", _time)
		material.set_shader_parameter("strength", clampf(flame_weight * 1.4, 0.0, 1.0))
		material.set_shader_parameter("length_m", float(material.get_meta(&"length")) * flame_length * flame_weight * pop)


func _update_smoke(running: bool, forward: float, speed: float, throttle: float) -> void:
	var ratio: float = 0.0
	var color: Color = IDLE_SMOKE
	var size := Vector2(0.34, 0.62)
	if running and flame_weight < 0.35:
		if speed < 1.2 and throttle < 0.1:
			# Marcha lenta: tosse em pulsos.
			ratio = 0.12 + 0.34 * pow(maxf(0.0, sin(_time * 8.5)), 3.0)
		else:
			ratio = 0.34 + 0.5 * maxf(_acceleration, throttle * clampf(1.0 - speed / 14.0, 0.0, 1.0))
			color = IDLE_SMOKE.lerp(LOAD_SMOKE, _acceleration)
			size = Vector2(0.42, 0.8)
		if _afterburn > 0.0:
			ratio = 1.0
			color = BURNT_SMOKE.lerp(color, 1.0 - _afterburn / maxf(afterburn_time, 0.01))
			size = Vector2(0.7, 1.35)
	ratio = clampf(ratio * smoke_intensity, 0.0, 1.0)
	_smoke.emitting = ratio > 0.01
	if not _smoke.emitting:
		return
	_smoke.visible = true
	_smoke.global_transform = global_transform
	_smoke.amount_ratio = ratio
	var material := _smoke.process_material as ParticleProcessMaterial
	material.color = color
	material.scale_min = size.x
	material.scale_max = size.y
	material.direction = Vector3(0.0, 0.1, 1.0).normalized()
	# De ré a van avança sobre a própria fumaça: ela sai mais rápido para não entrar na carroceria.
	var push: float = maxf(0.0, -forward) * 0.9
	material.initial_velocity_min = 1.1 + push
	material.initial_velocity_max = 2.2 + push + throttle


## Apaga fumaça e faíscas (reposicionamento da van).
func clear() -> void:
	flame_weight = 0.0
	_afterburn = 0.0
	_ignition = 0.0
	_was_boosting = false
	_flame.visible = false
	for emitter: GPUParticles3D in [_smoke, _sparks]:
		emitter.restart()
		emitter.emitting = false
