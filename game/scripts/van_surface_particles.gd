extends Node3D
## Efeitos das quatro rodas (WP-04B): poeira, torrões, capim, pedrisco, jatos de lama e água.
## Só apresentação: lê os raios, as zonas e a velocidade que o controlador já tem; não aplica forças.
## Cada roda tem três emissores permanentes; trocar de piso muda apenas números e a malha do pedaço.

const Kit = preload("res://scripts/fx_kit.gd")
const ScreenEffects = preload("res://scripts/screen_effects.gd")

## Os três primeiros seguem VanController.Surface; lama e água vêm das zonas; o asfalto fica no fim.
enum Ground { DIRT, GRASS, ROCK, MUD, WATER, ASPHALT }
const Surface = preload("res://scripts/van_controller.gd").Surface

const PUFF_AMOUNT: int = 22
const CHUNK_AMOUNT: int = 18
const DART_AMOUNT: int = 32
const PUFF_LIFE: float = 1.35
const CHUNK_LIFE: float = 0.85
const DART_LIFE: float = 0.7
# Distância do raio (ponto de apoio físico) ao meio do pneu desenhado.
const TYRE_INSET: float = 0.17
# Queda (m/s) no toque a partir da qual a roda levanta uma nuvem de pouso.
const LANDING_SPEED: float = 4.0

## Aparência por piso: cor, tamanho (mín., máx.), subida e gravidade de cada tipo; "puff", "chunk" e
## "dart" são os pesos da emissão (0 desliga o tipo).
const STYLES := {
	Ground.DIRT: {
		"puff_color": Color(0.93, 0.76, 0.55, 0.64), "puff_size": Vector2(1.0, 2.1), "puff_lift": 1.0,
		"chunk_color": Color(0.50, 0.30, 0.15), "chunk_size": Vector2(0.15, 0.34), "chunk_shape": 0,
		"puff": 1.0, "chunk": 0.85, "dart": 0.0,
	},
	Ground.GRASS: {
		"puff_color": Color(0.80, 0.79, 0.52, 0.50), "puff_size": Vector2(0.9, 1.8), "puff_lift": 0.7,
		"chunk_color": Color(0.74, 0.92, 0.26), "chunk_size": Vector2(0.4, 0.85), "chunk_shape": 1,
		"puff": 0.45, "chunk": 1.9, "dart": 0.0,
	},
	Ground.ROCK: {
		"puff_color": Color(0.88, 0.85, 0.78, 0.58), "puff_size": Vector2(0.9, 1.8), "puff_lift": 0.6,
		"chunk_color": Color(0.80, 0.75, 0.64), "chunk_size": Vector2(0.17, 0.38), "chunk_shape": 0,
		"puff": 0.6, "chunk": 1.5, "dart": 0.0,
	},
	Ground.MUD: {
		"puff_color": Color(0.42, 0.27, 0.14, 0.62), "puff_size": Vector2(0.8, 1.7), "puff_lift": 0.8,
		"chunk_color": Color(0.33, 0.18, 0.07), "chunk_size": Vector2(0.22, 0.62), "chunk_shape": 0,
		"dart_color": Color(0.38, 0.21, 0.08), "dart_size": Vector2(0.5, 1.3),
		"puff": 0.35, "chunk": 1.0, "dart": 1.0,
	},
	Ground.WATER: {
		"puff_color": Color(0.90, 0.97, 1.0, 0.44), "puff_size": Vector2(0.8, 1.8), "puff_lift": 1.0,
		"chunk_color": Color(0.82, 0.95, 1.0), "chunk_size": Vector2(0.08, 0.2), "chunk_shape": 2,
		"dart_color": Color(0.74, 0.91, 0.97), "dart_size": Vector2(0.35, 0.95),
		"puff": 0.75, "chunk": 0.8, "dart": 1.0,
	},
	# Asfalto limpo: só a fumaça do pneu quando escorrega ou patina.
	Ground.ASPHALT: {
		"puff_color": Color(0.88, 0.88, 0.90, 0.46), "puff_size": Vector2(0.9, 2.2), "puff_lift": 0.9,
		"chunk_color": Color(0.2, 0.2, 0.21), "chunk_size": Vector2(0.05, 0.1), "chunk_shape": 0,
		"puff": 1.0, "chunk": 0.0, "dart": 0.0,
	},
}

const MURK := Color(0.66, 0.5, 0.3)

## Multiplica toda a emissão das rodas (0 desliga; opção gráfica futura).
@export_range(0.0, 2.0) var intensity: float = 1.0
## Parcela das rodas dianteiras em relação às traseiras.
@export_range(0.0, 1.0) var front_share: float = 0.6
## Velocidade horizontal a partir da qual rodar levanta material, em m/s.
@export_range(0.1, 5.0) var min_speed: float = 1.5
## Segundos em que os pneus continuam soltando água depois de sair dela.
@export_range(0.0, 5.0) var wet_time: float = 2.2
@export_category("Tela")
## Barro e gotas na lente.
@export var lens_dirt_enabled: bool = true
## Força das linhas de velocidade nas bordas (0 desliga).
@export_range(0.0, 1.0) var speed_lines_opacity: float = 0.6

var screen: CanvasLayer
## Piso sob cada roda no último quadro (-1 = no ar), para diagnóstico e testes.
var wheel_ground: Array[int] = [-1, -1, -1, -1]

var _wheels: Array[Dictionary] = []
var _chunk_meshes: Array[Mesh] = []
# Barro e água usam o mesmo shader com brilhos diferentes.
var _dart_meshes: Array[Mesh] = []
var _prop_burst: GPUParticles3D
var _previous_position := Vector3.ZERO
var _previous_speed: float = 0.0
var _acceleration: float = 0.0
var _mud_splat_debt: float = 0.0
var _water_drop_debt: float = 0.0
@onready var _van: RigidBody3D = get_parent() as RigidBody3D


func _ready() -> void:
	# Os emissores são reposicionados em _process; a interpolação de física os atrasaria.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var puff: Mesh = Kit.puff_mesh()
	(puff.surface_get_material(0) as ShaderMaterial).set_shader_parameter("near_fade", Vector2(2.8, 6.5))
	(puff.surface_get_material(0) as ShaderMaterial).set_shader_parameter("ground_lift", 0.32)
	_dart_meshes = [Kit.streak_mesh(), Kit.streak_mesh(0.95)]
	_chunk_meshes = [Kit.chunk_mesh(), Kit.leaf_mesh(0.2), Kit.chunk_mesh(0.95)]
	var names := ["FrontLeft", "FrontRight", "RearLeft", "RearRight"]
	for i in 4:
		var ray := _van.get_node("Wheel" + names[i]) as RayCast3D
		var wheel := {
			"ray": ray, "visual": ray.get_node("WheelVisual") as Node3D, "front": i < 2,
			"side": signf(ray.position.x), "ground": -1, "wet": 0.0, "air_time": 0.0, "fall": 0.0, "landing": 0.0,
			"puff": Kit.emitter("Puff" + names[i], PUFF_AMOUNT, PUFF_LIFE, puff, Kit.process(Kit.Motion.DRIFT)),
			"chunk": Kit.emitter("Chunk" + names[i], CHUNK_AMOUNT, CHUNK_LIFE, _chunk_meshes[0], Kit.process(Kit.Motion.TUMBLE)),
			"dart": Kit.emitter("Dart" + names[i], DART_AMOUNT, DART_LIFE, _dart_meshes[0], Kit.process(Kit.Motion.DART)),
		}
		for key: String in ["puff", "chunk", "dart"]:
			var emitter: GPUParticles3D = wheel[key]
			emitter.top_level = true
			emitter.visible = false
			add_child(emitter)
		_wheels.append(wheel)
		_apply_style(wheel, Ground.DIRT)
	# Estilhaços de caixas, barris e cones, onde a cena tiver o observador de props.
	_prop_burst = Kit.emitter("PropBurst", 24, 0.9, _chunk_meshes[0], Kit.process(Kit.Motion.TUMBLE))
	_prop_burst.top_level = true
	_prop_burst.one_shot = true
	_prop_burst.explosiveness = 0.95
	_prop_burst.visible = false
	add_child(_prop_burst)
	screen = ScreenEffects.new()
	screen.name = "ScreenEffects"
	screen.setup(_van)
	screen.lens_dirt_enabled = lens_dirt_enabled
	screen.speed_lines_opacity = speed_lines_opacity
	screen.speed_lines_enabled = speed_lines_opacity > 0.0
	add_child(screen)
	_previous_position = _van.global_position
	_connect_scene.call_deferred()


# Ligações com nós da cena, quando existirem; a van também roda sozinha em testes.
func _connect_scene() -> void:
	if not is_inside_tree():
		return
	for splash: Node in get_tree().get_nodes_in_group(&"water_splash"):
		if not splash.splash_triggered.is_connected(_on_water_impact):
			splash.splash_triggered.connect(_on_water_impact)
	var tracker: Node = _van.get_parent().get_node_or_null("PropImpactTracker")
	if tracker != null:
		tracker.prop_hit.connect(_on_prop_hit)


func _process(delta: float) -> void:
	if _van.freeze:
		_stop_all(delta)
		return
	var position_now: Vector3 = _van.global_position
	var velocity: Vector3 = _van.linear_velocity
	var speed: float = Vector2(velocity.x, velocity.z).length()
	# R, resgate ou reinício: nada do lugar antigo acompanha a van.
	if position_now.distance_to(_previous_position) > maxf(3.0, speed * delta * 3.0):
		clear()
	_previous_position = position_now
	var rate: float = (speed - _previous_speed) / maxf(delta, 0.001)
	_previous_speed = speed
	_acceleration = lerpf(_acceleration, clampf(rate / 8.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	var throttle: float = Input.get_axis("reverse", "accelerate") if _van.player_input_enabled else 0.0
	var handbrake: bool = _van.player_input_enabled and Input.is_action_pressed("handbrake")
	var mud_force: float = 0.0
	var water_force: float = 0.0
	for i in _wheels.size():
		var forces: Vector2 = _update_wheel(_wheels[i], delta, velocity, speed, throttle, handbrake)
		wheel_ground[i] = _wheels[i].ground
		mud_force += forces.x
		water_force += forces.y
	_dirty_screen(delta, mud_force / 4.0, water_force / 4.0, speed)
	if _prop_burst.visible and not _prop_burst.emitting:
		_rest(_prop_burst, delta)


# Devolve quanto esta roda está jogando de lama (x) e água (y), para a sujeira na lente.
func _update_wheel(wheel: Dictionary, delta: float, velocity: Vector3, speed: float, throttle: float, handbrake: bool) -> Vector2:
	var ray: RayCast3D = wheel.ray
	wheel.wet = maxf(0.0, wheel.wet - delta / maxf(wet_time, 0.01))
	wheel.landing = maxf(0.0, wheel.landing - delta)
	var contact: bool = _van.ground_contacts > 0 and ray.is_colliding()
	var point := Vector3.ZERO
	var normal := Vector3.UP
	if contact:
		point = ray.get_collision_point()
		normal = ray.get_collision_normal()
		# Proximidade no limite do raio não é apoio. Apenas lê os resultados existentes.
		var reach: float = _van.SUSPENSION_LENGTH + _van.WHEEL_RADIUS + _van.RAY_ORIGIN_OFFSET
		contact = (
			normal.dot(Vector3.UP) > 0.35 and normal.dot(_van.global_basis.y) > 0.5
			and ray.global_position.distance_to(point) < reach - 0.015
		)
	if not contact:
		wheel.ground = -1
		wheel.air_time += delta
		wheel.fall = maxf(0.0, -velocity.y)
		_stop(wheel, delta)
		return Vector2.ZERO
	if wheel.air_time > 0.15 and wheel.fall > LANDING_SPEED:
		# Pouso mais forte levanta a nuvem por mais tempo.
		wheel.landing = lerpf(0.15, 0.45, clampf((wheel.fall - LANDING_SPEED) / 12.0, 0.0, 1.0))
	wheel.air_time = 0.0

	var ground: int = _ground_at(point)
	if ground == Ground.WATER:
		wheel.wet = 1.0
		point.y = maxf(point.y, float(_van.get_meta("water_surface_height", point.y)))
	var murky: bool = ground == Ground.WATER and _van.has_meta("murky_water")
	if ground != wheel.ground or murky != wheel.get("murky", false):
		wheel.murky = murky
		_apply_style(wheel, ground)
		wheel.ground = ground

	# Rumo da roda desenhada (já esterçada): o eixo não muda com o giro do pneu.
	var forward: Vector3 = normal.cross((wheel.visual as Node3D).global_basis.y).normalized()
	var van_right: Vector3 = _van.global_basis.x
	var offset: Vector3 = point - _van.global_transform * _van.center_of_mass
	var contact_velocity: Vector3 = velocity + _van.angular_velocity.cross(offset)
	var rolling: float = contact_velocity.dot(forward)
	var sliding: float = contact_velocity.dot(van_right)
	var way: float = signf(rolling) if absf(rolling) > 1.0 else (signf(throttle) if throttle != 0.0 else 1.0)
	# Joga para trás do pneu. A dianteira esterçada abre para o lado oposto à curva, e a van
	# escorregando empurra o material para fora dela, no sentido em que está indo.
	var throw: Vector3 = -forward * way
	throw += van_right * clampf(velocity.dot(van_right) * 0.13, -0.9, 0.9)
	if wheel.front:
		throw -= van_right * forward.dot(van_right) * 1.3
	if ground == Ground.MUD or ground == Ground.WATER:
		throw += van_right * wheel.side * 0.65
	throw = throw.slide(normal).normalized()

	var move: float = clampf((speed - min_speed) / 15.0, 0.0, 1.0)
	var moving: float = 1.0 if speed > min_speed else 0.0
	# Esforço: arrancando, patinando em baixa com o acelerador, escorregando ou com turbo.
	var spin: float = absf(throttle) * clampf(1.0 - absf(rolling) / 11.0, 0.0, 1.0)
	var slip: float = clampf(absf(sliding) / 5.0, 0.0, 1.0) + (0.6 if handbrake and speed > 3.0 else 0.0)
	var work: float = clampf(_acceleration * 0.8 + spin * 0.9 + slip + (0.35 if _van.turbo_active else 0.0), 0.0, 1.5)
	var share: float = (front_share if wheel.front else 1.0) * intensity
	var landing: float = 1.0 if wheel.landing > 0.0 else 0.0
	var style: Dictionary = STYLES[ground]

	var dry: float = 1.0 - wheel.wet * 0.85 if ground != Ground.WATER else 1.0
	var puff: float = (moving * (0.16 + move * 0.55) + work * 0.45) * style.puff * dry * share + landing
	var chunk: float = (move * 0.28 + work * 0.75) * style.chunk * dry * share + landing * 0.8
	if ground == Ground.ASPHALT:
		puff = clampf(slip + spin * 0.6 - 0.3, 0.0, 1.0) * dry * share * moving + landing * 0.5
		chunk = 0.0
	var dart: float = 0.0
	if ground == Ground.MUD:
		dart = (move * 0.45 + work * 0.95 + moving * 0.1) * share
	elif ground == Ground.WATER:
		dart = (move * 0.85 + work * 0.45 + moving * 0.18) * share
	var drip: float = 0.0
	if ground != Ground.WATER and wheel.wet > 0.0 and ground != Ground.MUD:
		# Pneus molhados continuam respingando até secar.
		drip = wheel.wet * (moving * (0.25 + move * 0.5) + work * 0.3) * share
	_set_wet_drops(wheel, ground, drip > 0.0)
	dart = maxf(dart, drip)

	var force: float = move * 0.7 + work * 0.8
	var side_offset: Vector3 = -van_right * float(wheel.side) * TYRE_INSET
	var base := Basis(normal.cross(throw), normal, throw).orthonormalized()
	var place := Transform3D(base, point + side_offset + normal * 0.1 + throw * 0.12)
	_drive(wheel.puff, puff, place, speed * 0.06 + 0.4, speed * 0.14 + 1.3 + work, float(style.puff_lift), delta)
	_drive(wheel.chunk, chunk, place, 1.6 + speed * 0.08 + work, 3.2 + speed * 0.2 + work * 2.6, 0.75, delta)
	var lift: float = 1.1 if ground == Ground.WATER else 0.85
	_drive(wheel.dart, dart, place, 2.5 + speed * 0.1 + work, 4.8 + speed * 0.22 + work * 3.4, lift, delta)
	return Vector2(
		dart * force if ground == Ground.MUD else 0.0,
		dart * move if ground == Ground.WATER else drip * move * 0.3)


func _drive(emitter: GPUParticles3D, ratio: float, place: Transform3D, slow: float, fast: float, lift: float, delta: float) -> void:
	if ratio <= 0.03:
		_rest(emitter, delta)
		return
	emitter.emitting = true
	emitter.visible = true
	emitter.set_meta(&"idle", 0.0)
	emitter.global_transform = place
	emitter.amount_ratio = clampf(ratio, 0.0, 1.0)
	var material := emitter.process_material as ParticleProcessMaterial
	material.direction = Vector3(0.0, lift, 1.0).normalized()
	material.initial_velocity_min = slow
	material.initial_velocity_max = maxf(fast, slow)


# Parado, o emissor some depois que a última partícula morre e deixa de custar desenho.
func _rest(emitter: GPUParticles3D, delta: float) -> void:
	emitter.emitting = false
	if not emitter.visible:
		return
	var idle: float = float(emitter.get_meta(&"idle", 0.0)) + delta
	emitter.set_meta(&"idle", idle)
	emitter.visible = idle < emitter.lifetime + 0.25


func _stop(wheel: Dictionary, delta: float) -> void:
	for key: String in ["puff", "chunk", "dart"]:
		_rest(wheel[key], delta)


func _stop_all(delta: float) -> void:
	for wheel: Dictionary in _wheels:
		_stop(wheel, delta)
	_rest(_prop_burst, delta)


## Apaga o que estiver no ar (reposicionamento da van).
func clear() -> void:
	for wheel: Dictionary in _wheels:
		wheel.wet = 0.0
		wheel.landing = 0.0
		wheel.air_time = 0.0
		for key: String in ["puff", "chunk", "dart"]:
			var emitter: GPUParticles3D = wheel[key]
			emitter.restart()
			emitter.emitting = false
	screen.clear()


func _ground_at(point: Vector3) -> int:
	# O lago informa altura e contorno; as zonas antigas só o estado da van.
	if _van.in_water:
		if not _van.has_meta("water_surface_height"):
			return Ground.WATER
		if (
			point.y <= float(_van.get_meta("water_surface_height")) + 0.05
			and (not _van.has_meta("water_surface_polygon")
				or Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), _van.get_meta("water_surface_polygon")))
		):
			return Ground.WATER
	# No pântano cada roda lê o próprio piso: poça com a van fora dela, lama na beira.
	if _van.surface_source != null and _van.surface_source.has_method("water_at"):
		if _van.surface_source.water_at(point):
			return Ground.WATER
		if point.x < -500.0 and _van.surface_source.mud_at(point):
			return Ground.MUD
	if _van.in_mud:
		return Ground.MUD
	if _van.surface_source != null:
		var surface: int = _van.surface_source.surface_at(point)
		return Ground.ASPHALT if surface == Surface.ASPHALT else surface
	return Ground.DIRT


# Só valores: o molde do material (e o shader) não muda.
func _apply_style(wheel: Dictionary, ground: int) -> void:
	var style: Dictionary = STYLES[ground]
	var puff := (wheel.puff as GPUParticles3D).process_material as ParticleProcessMaterial
	puff.color = style.puff_color
	puff.scale_min = style.puff_size.x
	puff.scale_max = style.puff_size.y
	puff.gravity = Vector3(0.0, -3.5 if ground == Ground.WATER else 0.35, 0.0)
	puff.spread = 28.0
	puff.emission_box_extents = Vector3(0.18, 0.05, 0.3)
	var chunk := (wheel.chunk as GPUParticles3D).process_material as ParticleProcessMaterial
	chunk.color = style.chunk_color
	chunk.scale_min = style.chunk_size.x
	chunk.scale_max = style.chunk_size.y
	chunk.gravity = Vector3(0.0, -6.0 if ground == Ground.GRASS else -13.0, 0.0)
	chunk.spread = 34.0
	(wheel.chunk as GPUParticles3D).draw_pass_1 = _chunk_meshes[style.chunk_shape]
	var dart := (wheel.dart as GPUParticles3D).process_material as ParticleProcessMaterial
	dart.gravity = Vector3(0.0, -13.0, 0.0)
	dart.spread = 30.0 if ground == Ground.MUD else 22.0
	if style.dart > 0.0:
		dart.color = style.dart_color
		dart.scale_min = style.dart_size.x
		dart.scale_max = style.dart_size.y
	(wheel.dart as GPUParticles3D).draw_pass_1 = _dart_meshes[0 if ground == Ground.MUD else 1]
	# Água do pântano: o mesmo respingo, barrento.
	if ground == Ground.WATER and wheel.get("murky", false):
		puff.color *= MURK
		chunk.color *= MURK
		dart.color *= MURK


# Fora da água e da lama, o jato vira o pingo dos pneus molhados.
func _set_wet_drops(wheel: Dictionary, ground: int, dripping: bool) -> void:
	if ground == Ground.WATER or ground == Ground.MUD or not dripping:
		return
	var dart := (wheel.dart as GPUParticles3D).process_material as ParticleProcessMaterial
	dart.color = STYLES[Ground.WATER].dart_color
	dart.scale_min = 0.18
	dart.scale_max = 0.45
	(wheel.dart as GPUParticles3D).draw_pass_1 = _dart_meshes[1]


func _dirty_screen(delta: float, mud: float, water: float, speed: float) -> void:
	if not _van.player_input_enabled:
		return
	# Acumula "dívida" de manchas pela intensidade: pouca força quase não suja.
	_mud_splat_debt = _mud_splat_debt + delta * (mud - 0.14) * 9.0 if mud > 0.14 else 0.0
	if _mud_splat_debt >= 1.0:
		_mud_splat_debt -= 1.0
		screen.add_mud(1, clampf(mud, 0.0, 1.0))
	_water_drop_debt = _water_drop_debt + delta * maxf(0.0, water - 0.2) * 6.0 if water > 0.2 and speed > 4.0 else 0.0
	if _water_drop_debt >= 1.0:
		_water_drop_debt -= 1.0
		screen.add_drops(1, clampf(water, 0.0, 1.0))


func _on_water_impact(_impact_speed: float, strength: float) -> void:
	screen.add_drops(roundi(lerpf(3.0, 12.0, strength)), strength)


func _on_prop_hit(instance_id: int, category: String, approach_speed: float) -> void:
	var prop := instance_from_id(instance_id) as Node3D
	if prop == null:
		return
	var material := _prop_burst.process_material as ParticleProcessMaterial
	material.color = {"crate": Color(0.70, 0.48, 0.24), "barrel": Color(0.60, 0.30, 0.16), "cone": Color(1.0, 0.45, 0.07)}.get(category, Color(0.6, 0.5, 0.4))
	material.scale_min = 0.12
	material.scale_max = 0.34
	material.spread = 65.0
	material.direction = Vector3(0.0, 0.8, 0.0)
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 3.0 + approach_speed * 0.35
	material.gravity = Vector3(0.0, -12.0, 0.0)
	material.emission_box_extents = Vector3(0.4, 0.4, 0.4)
	_prop_burst.global_position = prop.global_position + Vector3.UP * 0.5
	_prop_burst.visible = true
	_prop_burst.set_meta(&"idle", 0.0)
	_prop_burst.restart()
