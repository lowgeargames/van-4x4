extends Node3D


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

# Rumo confiável só enquanto a van está de pé e com o nariz longe da vertical.
const HEADING_MIN_UP: float = 0.2
const HEADING_MIN_FLAT_SQUARED: float = 0.1
## Corpos neste grupo (troncos finos) não empurram a câmera.
const IGNORE_GROUP: StringName = &"camera_ignore"
# Ponto da van que precisa continuar visível.
const FOCUS_HEIGHT: float = 1.2
const GROUND_SAMPLES: int = 8
# Com a câmera no alto, o braço encurta um pouco para a van não ficar pequena.
const LIFT_SHORTENING: float = 0.25
const MIN_BOOM: float = 0.35
# Distâncias à frente em que o aclive é medido, e o peso da mais próxima.
const CLIMB_NEAR: float = 7.0
const CLIMB_FAR: float = 15.0
const CLIMB_NEAR_WEIGHT: float = 0.55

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

@onready var target: Node3D = get_node_or_null("../VanPrototype") as Node3D
@onready var _camera: Camera3D = get_node_or_null("FollowCamera") as Camera3D


func _ready() -> void:
	if target == null:
		push_error("CameraFollow: o irmão VanPrototype não foi encontrado.")
		set_process(false)
		return
	# A câmera é movida em _process; interpolá-la no tick de física atrasaria a imagem.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _camera != null:
		# A pose de repouso é a da cena; o ponto olhado é onde o eixo da lente cruza a van.
		_rest_offset = _camera.position
		var axis: Vector3 = -_camera.transform.basis.z
		_rest_look = _rest_offset + axis * (_rest_offset.z / maxf(-axis.z, 0.01))
		_base_fov = _camera.fov
	_heading = target.global_rotation.y
	# Os troncos entram no grupo no _ready de outros nós; a lista é montada depois.
	_collect_excluded.call_deferred()
	_snap_to_target()


func _process(delta: float) -> void:
	# Com a interpolação de física ligada, a posição desenhada da van fica entre dois
	# ticks; seguir o valor do tick faria a câmera tremer acima de 60 Hz.
	var previous_position: Vector3 = _target_transform.origin
	_target_transform = target.get_global_transform_interpolated()
	_update_heading(_target_transform.basis)
	if previous_position.distance_to(_target_transform.origin) > snap_distance:
		_snap_to_target()
		return
	follow_target(delta)
	follow_rotation(delta)
	_protect_camera(delta)
	_update_fov(delta)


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
	_camera.fov = lerpf(_camera.fov, goal, 1.0 - exp(-fov_response * delta))


func follow_target(delta: float) -> void:
	var weight := 1.0 - exp(-follow_speed * delta)

	global_position = global_position.lerp(
		_target_transform.origin,
		weight
	)


func follow_rotation(delta: float) -> void:
	var weight := 1.0 - exp(-rotation_speed * delta)

	rotation.y = lerp_angle(
		rotation.y,
		_heading,
		weight
	)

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


func _snap_to_target() -> void:
	_target_transform = target.get_global_transform_interpolated()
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
	var shortening: float = 1.0 - LIFT_SHORTENING * clampf(_lift / maxf(max_lift, 0.01), 0.0, 1.0)
	var offset := Vector3(_rest_offset.x, _rest_offset.y, _rest_offset.z * shortening)
	# Em aclive o braço gira para baixo atrás da van e o olhar sobe pela rampa: a lente mostra o
	# caminho e o fim da subida em vez do teto. Sem aclive à frente, nada muda.
	_climb = lerpf(_climb, _climb_target(space), 1.0 - exp(-climb_response * delta))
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

	var boom: float = 1.0
	var hit: Dictionary = _cast(space, focus, position_now)
	if not hit.is_empty():
		var length: float = focus.distance_to(position_now)
		boom = clampf((focus.distance_to(hit.position) - 0.35) / maxf(length, 0.01), MIN_BOOM, 1.0)
	# Encurta na hora (nunca atravessa) e volta ao comprimento normal sem pressa.
	_boom = boom if boom < _boom else lerpf(_boom, boom, 1.0 - exp(-lift_fall_speed * delta))
	position_now = focus.lerp(position_now, _boom)
	position_now.y = maxf(position_now.y, _ground_below(space, position_now, ceiling) + ground_clearance * 0.6)

	var ahead: float = climb_look_ahead * _climb / maxf(deg_to_rad(climb_max_angle), 0.01)
	var look: Vector3 = global_transform * (_rest_look + Vector3(0.0, ahead * tan(_climb), -ahead))
	var flat: float = Vector2(look.x - position_now.x, look.z - position_now.z).length()
	var pitch: float = clampf(atan2(look.y - position_now.y, maxf(flat, 0.5)), -1.25, 0.6)
	_camera.global_transform = Transform3D(
		Basis(Vector3.UP, rotation.y) * Basis(Vector3.RIGHT, pitch), position_now
	)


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
