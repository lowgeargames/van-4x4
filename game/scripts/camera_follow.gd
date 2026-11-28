extends Node3D


@export_category("Follow")

@export var follow_speed: float = 6.0
@export var rotation_speed: float = 5.0
## Deslocamento da van em um quadro acima do qual a câmera encaixa em vez de deslizar
## (reposicionamento por R ou recuperação de queda).
@export_range(5.0, 200.0) var snap_distance: float = 25.0

# Rumo confiável só enquanto a van está de pé e com o nariz longe da vertical.
const HEADING_MIN_UP: float = 0.2
const HEADING_MIN_FLAT_SQUARED: float = 0.1

var _heading: float = 0.0
var _target_transform: Transform3D = Transform3D.IDENTITY

@onready var target: Node3D = get_node_or_null("../VanPrototype") as Node3D


func _ready() -> void:
	if target == null:
		push_error("CameraFollow: o irmão VanPrototype não foi encontrado.")
		set_process(false)
		return
	# A câmera é movida em _process; interpolá-la no tick de física atrasaria a imagem.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_heading = target.global_rotation.y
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
