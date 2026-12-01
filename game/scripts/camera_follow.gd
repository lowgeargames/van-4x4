extends Node3D

## A apresentação da van terminou (ou foi pulada) e a lente está na pose de condução.
signal intro_finished

const CameraIntro = preload("res://scripts/camera_intro.gd")

@export_category("Follow")

@export var follow_speed: float = 6.0
@export var rotation_speed: float = 5.0
## Deslocamento da van em um quadro acima do qual a câmera encaixa em vez de deslizar
## (reposicionamento por R ou recuperação de queda).
@export_range(5.0, 200.0) var snap_distance: float = 25.0

@export_category("Proteção contra o terreno")
@export var collision_enabled: bool = true
@export_flags_3d_physics var collision_mask: int = 1
## Folga entre a linha de visão e o chão na altura da lente, em metros.
@export_range(0.2, 3.0) var ground_clearance: float = 1.1
## Quanto a câmera pode subir para olhar por cima do relevo.
@export_range(0.0, 15.0) var max_lift: float = 8.0
## Sobe depressa para não entrar no morro e desce devagar para não quicar.
@export_range(1.0, 30.0) var lift_rise_speed: float = 10.0
@export_range(0.2, 20.0) var lift_fall_speed: float = 2.5

@export_category("Subidas")
## Inclinação à frente a partir da qual a lente passa a acompanhar o aclive, em graus.
@export_range(0.0, 30.0) var climb_dead_angle: float = 7.0
## Quanto do aclive excedente o braço gira (0 = comportamento antigo).
@export_range(0.0, 1.0) var climb_follow: float = 0.85
@export_range(0.0, 45.0) var climb_max_angle: float = 27.0
@export_range(0.5, 12.0) var climb_response: float = 3.0
## Quanto o ponto olhado avança pela rampa no giro máximo, em metros.
@export_range(0.0, 15.0) var climb_look_ahead: float = 7.0

@export_category("Campo de visão")
@export var dynamic_fov: bool = true
## Abertura somada ao campo da cena em alta velocidade, em graus.
@export_range(0.0, 20.0) var fov_speed_boost: float = 10.0
## Abertura extra com o turbo, só com a van já em movimento.
@export_range(0.0, 10.0) var fov_turbo_boost: float = 4.0
## Velocidade horizontal (m/s) em que a abertura começa e em que chega ao máximo.
@export var fov_speed_range := Vector2(9.0, 35.0)
@export_range(0.5, 8.0) var fov_response: float = 2.2

@export_category("Acrobacias")
## Em saltos e capotamentos a câmera segue o deslocamento, se afasta e mantém a van à vista.
@export var stunt_camera: bool = true
## Tempo seguido fora do chão até entrar nesse enquadramento, em segundos.
@export_range(0.1, 1.5) var wild_delay: float = 0.3
## Afastamento extra para trás (fração do braço) e elevação extra, em metros.
@export_range(0.0, 1.5) var wild_distance: float = 0.5
@export_range(0.0, 6.0) var wild_height: float = 1.8
## Giro máximo do enquadramento na acrobacia e na volta, em graus por segundo.
@export_range(30.0, 360.0) var wild_turn_speed: float = 100.0
## Tempo para voltar ao enquadramento normal depois de recuperado o controle.
@export_range(0.3, 3.0) var wild_return_time: float = 1.4
## Subida extra quando relevo ou pedra escondem a van.
@export_range(0.0, 10.0) var reveal_lift: float = 6.0

@export_category("Impacto de pouso")
@export var landing_shake: bool = true
## Queda (m/s) em que o pouso começa a balançar a câmera e em que o balanço é máximo.
@export var landing_speed_range := Vector2(6.0, 18.0)
## Mergulho máximo da câmera, em metros, e inclinação máxima, em graus.
@export_range(0.0, 1.0) var landing_drop: float = 0.4
@export_range(0.0, 5.0) var landing_tilt: float = 1.8

# Rumo confiável só enquanto a van está de pé e com o nariz longe da vertical.
const HEADING_MIN_UP: float = 0.2
const HEADING_MIN_FLAT_SQUARED: float = 0.1
## Corpos neste grupo (troncos finos) não empurram a câmera.
const IGNORE_GROUP: StringName = &"camera_ignore"
# Ponto da van que precisa continuar visível.
const FOCUS_HEIGHT: float = 1.2
const BODY_HEIGHT: float = 0.5
const GROUND_SAMPLES: int = 8
# Com a câmera no alto, o braço encurta um pouco para a van não ficar pequena.
const LIFT_SHORTENING: float = 0.25
const MIN_BOOM: float = 0.35
# Distâncias à frente em que o aclive é medido, e o peso da mais próxima.
const CLIMB_NEAR: float = 7.0
const CLIMB_FAR: float = 15.0
const CLIMB_NEAR_WEIGHT: float = 0.55
# Velocidade horizontal mínima para o deslocamento ditar o rumo na acrobacia.
const TRAVEL_HEADING_SPEED: float = 5.0
# Rumo oposto ao atual (quique para trás) só é aceito se persistir por este tempo.
const REVERSAL_DELAY: float = 0.6
# Tempo seguido de pé e apoiada para a acrobacia terminar.
const CALM_TIME: float = 0.5
# Balanços muito próximos saem reduzidos, para um capotamento não virar tremedeira.
const SHAKE_COOLDOWN: float = 1.2

## Quanto o enquadramento de acrobacia está aplicado, de 0 a 1.
var wild_weight: float = 0.0
## Força atual do balanço de pouso, de 0 a 1.
var shake_strength: float = 0.0

var _heading: float = 0.0
var _target_transform: Transform3D = Transform3D.IDENTITY
var _rest_offset: Vector3 = Vector3.ZERO
var _rest_look: Vector3 = Vector3.ZERO
var _lift: float = 0.0
var _boom: float = 1.0
var _climb: float = 0.0
var _query := PhysicsRayQueryParameters3D.new()
var _excluded: Array[RID] = []
var _base_fov: float = 75.0
var _wild: bool = false
var _air_time: float = 0.0
var _calm_time: float = 0.0
var _fall_speed: float = 0.0
var _reversal_time: float = 0.0
var _reveal: float = 0.0
var _shake_time: float = 0.0
var _shake_cooldown: float = 0.0
## Abertura da lente de condução, à parte da apresentação.
var _fov: float = 75.0
var _intro: CameraIntro
var _intro_running: bool = false

@onready var target: Node3D = get_node_or_null("../VanPrototype") as Node3D
@onready var _camera: Camera3D = get_node_or_null("FollowCamera") as Camera3D


func _ready() -> void:
	if target == null:
		push_error("CameraFollow: o irmão VanPrototype não foi encontrado.")
		set_process(false)
		set_physics_process(false)
		return
	# A câmera é movida em _process; interpolá-la no tick de física atrasaria a imagem.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _camera != null:
		# A pose de repouso é a da cena; o ponto olhado é onde o eixo da lente cruza a van.
		_rest_offset = _camera.position
		var axis: Vector3 = -_camera.transform.basis.z
		_rest_look = _rest_offset + axis * (_rest_offset.z / maxf(-axis.z, 0.01))
		_base_fov = _camera.fov
		_fov = _base_fov
	_heading = target.global_rotation.y
	# Os troncos entram no grupo no _ready de outros nós; a lista é montada depois.
	_collect_excluded.call_deferred()
	_snap_to_target()


# Estado da van, lido no passo da física: só leitura de valores que ela já calcula.
func _physics_process(delta: float) -> void:
	var body := target as RigidBody3D
	if body == null or body.freeze or not "ground_contacts" in body:
		return
	var contacts: int = body.get("ground_contacts")
	var touching: bool = contacts > 0 or body.get_contact_count() > 0
	var up: float = body.global_basis.y.y
	var spin: float = body.angular_velocity.length()
	if touching:
		if _air_time >= wild_delay * 0.8:
			_kick(_fall_speed)
		_air_time = 0.0
		_fall_speed = 0.0
	else:
		_air_time += delta
		_fall_speed = maxf(_fall_speed, -body.linear_velocity.y)
	if _air_time >= wild_delay or up < 0.5 or (spin > 3.0 and up < 0.85):
		_wild = true
		_calm_time = 0.0
	elif _wild:
		_calm_time = _calm_time + delta if contacts >= 2 and up > 0.8 and spin < 2.0 else 0.0
		_wild = _calm_time < CALM_TIME


# Pouso: mergulho curto e amortecido, proporcional à queda.
func _kick(fall_speed: float) -> void:
	if not landing_shake:
		return
	var strength: float = smoothstep(landing_speed_range.x, landing_speed_range.y, fall_speed)
	if _shake_cooldown > 0.0:
		strength *= 0.35
	if strength <= shake_strength * exp(-8.0 * _shake_time) or strength <= 0.02:
		return
	shake_strength = strength
	_shake_time = 0.0
	_shake_cooldown = SHAKE_COOLDOWN


func _process(delta: float) -> void:
	# Com a interpolação de física ligada, a posição desenhada da van fica entre dois
	# ticks; seguir o valor do tick faria a câmera tremer acima de 60 Hz.
	var previous_position: Vector3 = _target_transform.origin
	_target_transform = target.get_global_transform_interpolated()
	if previous_position.distance_to(_target_transform.origin) > snap_distance:
		_snap_to_target()
		return
	var wild_now: bool = _wild and stunt_camera
	wild_weight = move_toward(wild_weight, 1.0 if wild_now else 0.0, delta / (0.45 if wild_now else wild_return_time))
	if wild_now:
		_follow_travel(delta)
	else:
		_reversal_time = 0.0
		_update_heading(_target_transform.basis)
	_shake_cooldown = maxf(0.0, _shake_cooldown - delta)
	_shake_time += delta
	follow_target(delta)
	follow_rotation(delta)
	_protect_camera(delta)
	_update_fov(delta)
	if _intro != null:
		_apply_intro(delta)


## Enquadra o começo da apresentação e espera start_intro(). "short" é a volta curta dos reinícios.
func prepare_intro(short: bool) -> void:
	if _camera == null or target == null:
		return
	_snap_to_target()
	var ignored: Array[RID] = []
	if target is CollisionObject3D:
		ignored.append((target as CollisionObject3D).get_rid())
	_intro = CameraIntro.new()
	_intro.setup(get_world_3d().direct_space_state, target.global_transform, ignored, short)
	_intro_running = false
	_apply_intro(0.0)


func start_intro() -> void:
	_intro_running = true


## Encurta o caminho até a pose de condução, sem corte.
func skip_intro() -> void:
	if _intro != null:
		_intro_running = true
		_intro.skip()


func is_intro_active() -> bool:
	return _intro != null


func get_intro() -> CameraIntro:
	return _intro


# A pose de condução do quadro já está na câmera; a apresentação parte dela e volta a ela.
func _apply_intro(delta: float) -> void:
	var rig: Transform3D = _camera.global_transform
	var pose: Array = _intro.advance(delta if _intro_running else 0.0, rig, _fov)
	_camera.global_transform = pose[0]
	_camera.fov = pose[1]
	if _intro.is_done():
		_intro = null
		intro_finished.emit()


# Só a abertura da lente muda com a velocidade real; o acompanhamento e a proteção ficam iguais.
func _update_fov(delta: float) -> void:
	if _camera == null:
		return
	var goal: float = _base_fov
	var body := target as RigidBody3D
	if dynamic_fov and body != null:
		var speed: float = Vector2(body.linear_velocity.x, body.linear_velocity.z).length()
		goal += fov_speed_boost * smoothstep(fov_speed_range.x, fov_speed_range.y, speed)
		if body.get(&"turbo_active") == true:
			goal += fov_turbo_boost * smoothstep(fov_speed_range.x * 0.6, fov_speed_range.x * 2.2, speed)
	_fov = lerpf(_fov, goal, 1.0 - exp(-fov_response * delta))
	_camera.fov = _fov


func follow_target(delta: float) -> void:
	var weight := 1.0 - exp(-follow_speed * (1.0 + wild_weight * 0.8) * delta)

	global_position = global_position.lerp(
		_target_transform.origin,
		weight
	)


func follow_rotation(delta: float) -> void:
	var weight := 1.0 - exp(-rotation_speed * delta)
	var step: float = angle_difference(rotation.y, _heading) * weight
	# Na acrobacia e na volta dela o enquadramento gira com teto, sem chicotadas.
	if wild_weight > 0.0:
		var limit: float = lerpf(TAU * 2.0, deg_to_rad(wild_turn_speed), minf(wild_weight * 2.0, 1.0)) * delta
		step = clampf(step, -limit, limit)
	rotation.y += step

	# A câmera não deve inclinar junto quando a van
	# sobe rampas ou capota.
	rotation.x = 0.0
	rotation.z = 0.0


func _update_heading(body_basis: Basis) -> void:
	# Mesmo rumo de global_rotation.y em pose normal. O yaw em ângulos de Euler salta
	# 180° quando o nariz passa pela vertical ou a van fica de cabeça para baixo;
	# nesses casos o último rumo confiável é mantido.
	var flat_forward := Vector3(-body_basis.z.x, 0.0, -body_basis.z.z)
	if body_basis.y.y > HEADING_MIN_UP and flat_forward.length_squared() > HEADING_MIN_FLAT_SQUARED:
		_heading = atan2(-flat_forward.x, -flat_forward.z)


# Na acrobacia a carroceria não manda: o rumo é para onde a van está indo.
func _follow_travel(delta: float) -> void:
	var body := target as RigidBody3D
	if body == null:
		return
	var travel := Vector3(body.linear_velocity.x, 0.0, body.linear_velocity.z)
	if travel.length() < TRAVEL_HEADING_SPEED:
		_reversal_time = 0.0
		return
	var wanted: float = atan2(-travel.x, -travel.z)
	if absf(angle_difference(_heading, wanted)) > deg_to_rad(130.0):
		_reversal_time += delta
		if _reversal_time < REVERSAL_DELAY:
			return
	_reversal_time = 0.0
	_heading = wanted


func _snap_to_target() -> void:
	_target_transform = target.get_global_transform_interpolated()
	_wild = false
	wild_weight = 0.0
	_air_time = 0.0
	_fall_speed = 0.0
	shake_strength = 0.0
	_reveal = 0.0
	_update_heading(_target_transform.basis)
	global_position = _target_transform.origin
	rotation = Vector3(0.0, _heading, 0.0)
	_lift = 0.0
	_boom = 1.0
	# Delta grande: a proteção chega ao valor final no mesmo quadro.
	_protect_camera(100.0)
	_update_fov(100.0)


# Mantém a lente acima do relevo e com a van à vista: primeiro sobe o braço, e só
# encurta quando algo sólido ainda corta a linha de visão.
func _protect_camera(delta: float) -> void:
	if _camera == null or not collision_enabled or not is_inside_tree():
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var focus: Vector3 = _target_transform.origin + Vector3.UP * FOCUS_HEIGHT
	var wide: float = smoothstep(0.0, 1.0, wild_weight)
	var shortening: float = 1.0 - LIFT_SHORTENING * clampf(_lift / maxf(max_lift, 0.01), 0.0, 1.0)
	var offset := Vector3(_rest_offset.x, _rest_offset.y, _rest_offset.z * shortening)
	offset.z *= 1.0 + wild_distance * wide
	offset.y += wild_height * wide
	# Em aclive o braço gira para baixo atrás da van e o olhar sobe pela rampa: a lente mostra o
	# caminho e o fim da subida em vez do teto. Sem aclive à frente, nada muda.
	_climb = lerpf(_climb, _climb_target(space) * (1.0 - wide), 1.0 - exp(-climb_response * delta))
	offset = Basis(Vector3.RIGHT, _climb) * offset
	var desired: Vector3 = global_transform * offset

	var ceiling: float = maxf(focus.y, desired.y) + max_lift + 6.0
	var needed: float = 0.0
	for i in range(1, GROUND_SAMPLES + 1):
		var t: float = float(i) / GROUND_SAMPLES
		var point: Vector3 = focus.lerp(desired, t)
		var floor_y: float = _ground_below(space, point, ceiling)
		# A folga cresce com a distância: junto da van a linha passa perto do chão.
		needed = maxf(needed, (floor_y + ground_clearance * t - focus.y) / t - (desired.y - focus.y))
	needed = clampf(needed, 0.0, max_lift)
	var speed: float = lift_rise_speed if needed > _lift else lift_fall_speed
	_lift = lerpf(_lift, needed, 1.0 - exp(-speed * delta))
	var position_now: Vector3 = desired + Vector3.UP * _lift
	position_now.y += _update_reveal(space, position_now, delta)

	var boom: float = 1.0
	var hit: Dictionary = _cast(space, focus, position_now)
	if not hit.is_empty():
		var length: float = focus.distance_to(position_now)
		boom = clampf((focus.distance_to(hit.position) - 0.35) / maxf(length, 0.01), MIN_BOOM, 1.0)
	# Encurta na hora (nunca atravessa) e volta ao comprimento normal sem pressa. Na acrobacia o
	# encurtamento é amortecido: pedras passando não dão solavancos.
	if boom < _boom:
		_boom = lerpf(_boom, boom, maxf(1.0 - wide, 1.0 - exp(-10.0 * delta)))
	else:
		_boom = lerpf(_boom, boom, 1.0 - exp(-lift_fall_speed * delta))
	position_now = focus.lerp(position_now, _boom)
	position_now.y = maxf(position_now.y, _ground_below(space, position_now, ceiling) + ground_clearance * 0.6)

	var ahead: float = climb_look_ahead * _climb / maxf(deg_to_rad(climb_max_angle), 0.01)
	var look: Vector3 = global_transform * (_rest_look + Vector3(0.0, ahead * tan(_climb), -ahead))
	if wide > 0.0:
		look = look.lerp(_stunt_look(space, ceiling), wide)
	var flat: float = Vector2(look.x - position_now.x, look.z - position_now.z).length()
	var pitch: float = clampf(atan2(look.y - position_now.y, maxf(flat, 0.5)), -1.25, 0.6)
	if shake_strength > 0.0:
		var decay: float = exp(-8.0 * _shake_time)
		position_now.y -= landing_drop * shake_strength * decay * sin(18.0 * _shake_time + 0.6)
		pitch -= deg_to_rad(landing_tilt) * shake_strength * decay * sin(24.0 * _shake_time)
		if decay < 0.01:
			shake_strength = 0.0
	_camera.global_transform = Transform3D(
		Basis(Vector3.UP, rotation.y) * Basis(Vector3.RIGHT, pitch), position_now
	)


# Na acrobacia o olhar vai um pouco à frente do deslocamento e desce na direção do pouso.
func _stunt_look(space: PhysicsDirectSpaceState3D, ceiling: float) -> Vector3:
	var origin: Vector3 = _target_transform.origin
	var body := target as RigidBody3D
	var lead := Vector3.ZERO
	if body != null:
		lead = (Vector3(body.linear_velocity.x, 0.0, body.linear_velocity.z) * 0.16).limit_length(4.0)
	var floor_y: float = _ground_below(space, origin + lead, ceiling)
	var drop: float = clampf((origin.y - floor_y) * 0.3, 0.0, 3.0) if floor_y != -INF else 0.0
	return origin + lead + Vector3.UP * (0.6 - drop)


# Se relevo ou pedra escondem a carroceria, sobe até enxergar (poucos raios, só quando preciso).
func _update_reveal(space: PhysicsDirectSpaceState3D, position_now: Vector3, delta: float) -> float:
	var wanted: float = 0.0
	var body_point: Vector3 = _target_transform.origin + Vector3.UP * BODY_HEIGHT
	if reveal_lift > 0.0 and not _cast(space, body_point, position_now).is_empty():
		wanted = reveal_lift
		for share: float in [0.35, 0.65]:
			if _cast(space, body_point, position_now + Vector3.UP * reveal_lift * share).is_empty():
				wanted = reveal_lift * share
				break
	var speed: float = 5.0 if wanted > _reveal else 1.4
	_reveal = lerpf(_reveal, wanted, 1.0 - exp(-speed * delta))
	return _reveal


# Giro desejado do braço, em radianos, pelo relevo à frente. Medido no chão, e não na inclinação
# da van, para não balançar em saltos, quiques e capotamentos.
func _climb_target(space: PhysicsDirectSpaceState3D) -> float:
	if climb_follow <= 0.0:
		return 0.0
	var origin: Vector3 = _target_transform.origin
	var forward := Vector3(-sin(_heading), 0.0, -cos(_heading))
	var ceiling: float = origin.y + CLIMB_FAR + 6.0
	var here: float = _ground_below(space, origin, ceiling)
	var near: float = _ground_below(space, origin + forward * CLIMB_NEAR, ceiling)
	var far: float = _ground_below(space, origin + forward * CLIMB_FAR, ceiling)
	if here == -INF or near == -INF or far == -INF:
		return _climb
	var slope: float = lerpf(atan2(far - here, CLIMB_FAR), atan2(near - here, CLIMB_NEAR), CLIMB_NEAR_WEIGHT)
	return clampf((slope - deg_to_rad(climb_dead_angle)) * climb_follow, 0.0, deg_to_rad(climb_max_angle))


func _ground_below(space: PhysicsDirectSpaceState3D, point: Vector3, ceiling: float) -> float:
	var hit: Dictionary = _cast(space, Vector3(point.x, ceiling, point.z), Vector3(point.x, point.y - 30.0, point.z))
	return hit.position.y if not hit.is_empty() else -INF


# Primeiro obstáculo fixo no trecho; objetos soltos (props) não movem a câmera.
func _cast(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	_query.from = from
	_query.to = to
	_query.collision_mask = collision_mask
	for attempt in 4:
		_query.exclude = _excluded
		var hit: Dictionary = space.intersect_ray(_query)
		if hit.is_empty() or not hit.collider is RigidBody3D:
			return hit
		_excluded.append(hit.rid)
	return {}


func _collect_excluded() -> void:
	if target is CollisionObject3D:
		_excluded.append((target as CollisionObject3D).get_rid())
	for node: Node in get_tree().get_nodes_in_group(IGNORE_GROUP):
		if node is CollisionObject3D:
			_excluded.append((node as CollisionObject3D).get_rid())
