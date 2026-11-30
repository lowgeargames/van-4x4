extends Node3D
## Uma leitura de velocidade por passo; as árvores reagem por sinais de contato.

signal tree_broken(index: int, impact_speed: float)

## Camada física só dos troncos (somada à 1), consultada à frente da van.
const TREE_LAYER: int = 10
## Passos de física olhados à frente: o tronco precisa sair antes do contato sólido.
const LOOKAHEAD_STEPS: float = 1.6
## Um raspão conta como impacto por esta fração da velocidade da van.
const GLANCE_SHARE: float = 0.75
## Raios de tronco entre os quais o preço do impacto cresce, em metros.
const TRUNK_RADII := Vector2(0.25, 0.9)
## Derrubando em sequência, cada árvore seguinte cobra metade.
const SEQUENCE_WINDOW: float = 0.35
## Desvio da trajetória (rad) e balanço (rad/s) num impacto de canto.
const DEFLECT: float = 0.12
const YAW_KICK: float = 0.9
const PITCH_KICK: float = 0.35

@export var van_path: NodePath = NodePath("../VanPrototype")
@export_range(2.0, 20.0) var break_speed: float = 7.0
## Fração da velocidade horizontal mantida ao derrubar de frente um tronco fino e um grosso.
@export_range(0.5, 1.0) var kept_speed_thin: float = 0.9
@export_range(0.5, 1.0) var kept_speed_thick: float = 0.78
@export_range(0.2, 1.0) var fall_duration: float = 0.45
@export var tree_bindings: Array[Dictionary] = []
@export var rock_multimeshes: Array[NodePath] = []

var broken_count: int = 0
var _recent_velocity: Vector3 = Vector3.ZERO
var _previous_velocity: Vector3 = Vector3.ZERO
var _reset_grace: float = 0.0
var _multis: Array[MultiMeshInstance3D] = []
var _original_transforms: Array[Transform3D] = []
# Colisor sólido e sensor de cada árvore, na ordem de tree_bindings.
var _trunk_shapes: Array[CollisionShape3D] = []
var _contact_shapes: Array[CollisionShape3D] = []
var _broken = PackedByteArray()
var _since_hit: float = 1000.0
# Consulta reaproveitada: a forma da van projetada onde ela estará em instantes.
var _ahead: PhysicsShapeQueryParameters3D
var _body_pose := Transform3D.IDENTITY
@onready var _van: RigidBody3D = get_node_or_null(van_path) as RigidBody3D
@onready var _detector: Area3D = $TreeContacts
@onready var _trunks: StaticBody3D = $StandingTrunks
@onready var _fragments: GPUParticles3D = $BreakFragments
@onready var _leaves: GPUParticles3D = $BreakFragments/Leaves


func _ready() -> void:
	# Fragmentos são posicionados por evento, fora do tick de física: sem interpolação.
	_fragments.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _van == null:
		push_error("NatureInteractions: van_path deve apontar para a van.")
		set_physics_process(false)
		return
	var copied: Dictionary = {}
	# Lista própria: add_tree() não pode crescer a lista da cena em memória.
	tree_bindings = tree_bindings.duplicate()
	_broken.resize(tree_bindings.size())
	_trunks.add_to_group(&"camera_ignore")
	for i in tree_bindings.size():
		_trunk_shapes.append(_trunks.get_child(i) as CollisionShape3D)
		_contact_shapes.append(_detector.get_child(i) as CollisionShape3D)
		_mark_trunk(_trunk_shapes[i], i)
	var body := _van.get_node_or_null("BodyCollision") as CollisionShape3D
	if body != null:
		_body_pose = body.transform
		_ahead = PhysicsShapeQueryParameters3D.new()
		_ahead.shape = body.shape
		_ahead.collision_mask = 1 << (TREE_LAYER - 1)
	for binding in tree_bindings:
		var multi: MultiMeshInstance3D = get_node(binding.path) as MultiMeshInstance3D
		# Obstáculos sólidos não podem desaparecer por distância do grupo visual.
		multi.visibility_range_end = 0.0
		# Não alterar recursos compartilhados com terrain_showcase ou outras partidas.
		if not copied.has(multi):
			multi.multimesh = multi.multimesh.duplicate() as MultiMesh
			copied[multi] = true
		_multis.append(multi)
		_original_transforms.append(binding.transform)
	for path in rock_multimeshes:
		get_node(path).visibility_range_end = 0.0
	watch_contacts(_detector)


## Liga uma área de sensores. Cada forma dela precisa da meta "tree_index".
func watch_contacts(area: Area3D) -> void:
	area.body_shape_entered.connect(_on_tree_contact.bind(area))


## Acrescenta em execução uma árvore sólida e quebrável (mata da Serra). O MultiMesh
## precisa ser exclusivo desta partida, porque o abate altera a instância.
func add_tree(multi: MultiMeshInstance3D, instance: int, local: Transform3D, trunk: CollisionShape3D, contact: CollisionShape3D) -> void:
	contact.set_meta("tree_index", tree_bindings.size())
	_mark_trunk(trunk, tree_bindings.size())
	tree_bindings.append({"path": get_path_to(multi), "instance": instance, "transform": local})
	_multis.append(multi)
	_original_transforms.append(local)
	_trunk_shapes.append(trunk)
	_contact_shapes.append(contact)
	_broken.append(0)


## Colisores da árvore de um índice, para alinhá-los ao modelo visível.
func get_tree_shapes(index: int) -> Array[CollisionShape3D]:
	return [_trunk_shapes[index], _contact_shapes[index]]


func _physics_process(delta: float) -> void:
	_reset_grace = maxf(0.0, _reset_grace - delta)
	_previous_velocity = _recent_velocity
	_recent_velocity = _van.linear_velocity
	if Input.is_action_pressed("reset_vehicle"):
		_reset_grace = 0.5
		_previous_velocity = Vector3.ZERO
		_recent_velocity = Vector3.ZERO
	_since_hit += delta
	if _reset_grace <= 0.0 and not _van.freeze:
		_break_ahead(delta)


func _mark_trunk(trunk: CollisionShape3D, index: int) -> void:
	trunk.set_meta("tree_index", index)
	(trunk.get_parent() as CollisionObject3D).set_collision_layer_value(TREE_LAYER, true)


# Derruba, antes do passo de física, os troncos que a van vai atingir com velocidade de sobra: assim
# o colisor sólido não zera o embalo. Devagar nada muda e a árvore segura a van.
func _break_ahead(delta: float) -> void:
	var velocity: Vector3 = _van.linear_velocity
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed: float = flat.length()
	if _ahead == null or speed < break_speed or _van.is_reset_pending():
		return
	var pose: Transform3D = _van.global_transform * _body_pose
	pose.origin += velocity * delta * LOOKAHEAD_STEPS
	_ahead.transform = pose
	var offset: float = 0.0
	var radius: float = -1.0
	for hit: Dictionary in _van.get_world_3d().direct_space_state.intersect_shape(_ahead, 6):
		var trunks := hit.collider as CollisionObject3D
		var shape := trunks.shape_owner_get_owner(trunks.shape_find_owner(hit.shape)) as CollisionShape3D
		var index: int = int(shape.get_meta("tree_index"))
		if _broken[index] != 0:
			continue
		var toward: Vector3 = (shape.global_position - _van.global_position).slide(Vector3.UP)
		var direction: Vector3 = toward.normalized()
		var closing: float = flat.dot(direction)
		var impact: float = maxf(closing, speed * GLANCE_SHARE)
		if closing < 0.5 or impact < break_speed:
			continue
		var world: Transform3D = _multis[index].global_transform * _original_transforms[index]
		_break_tree(index, world, direction, impact)
		# Com vários troncos no mesmo passo, vale o mais grosso.
		var thickness: float = (shape.shape as CapsuleShape3D).radius
		if thickness > radius:
			radius = thickness
			offset = clampf(toward.dot((flat / speed).cross(Vector3.UP)) / (1.0 + thickness), -1.0, 1.0)
	if radius >= 0.0:
		_slow_van(radius, offset)


# Cobra o impacto: perde parte do embalo, sai um pouco para o lado oposto e balança. A velocidade
# só diminui; a direção vertical fica como estava.
func _slow_van(radius: float, offset: float) -> void:
	var velocity: Vector3 = _van.linear_velocity
	var kept: float = lerpf(
		kept_speed_thin, kept_speed_thick, smoothstep(TRUNK_RADII.x, TRUNK_RADII.y, radius)
	)
	kept = lerpf(kept, 0.96, offset * offset * 0.6)
	if _since_hit < SEQUENCE_WINDOW:
		kept = 1.0 - (1.0 - kept) * 0.5
	_since_hit = 0.0
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).rotated(Vector3.UP, offset * DEFLECT) * kept
	_van.linear_velocity = Vector3(flat.x, velocity.y, flat.z)
	_van.angular_velocity += (
		Vector3.UP * (-offset * YAW_KICK) + _van.global_basis.x * PITCH_KICK
	)


func _on_tree_contact(_rid: RID, body: Node3D, _body_shape: int, local_shape: int, area: Area3D) -> void:
	if body != _van or _reset_grace > 0.0 or _van.freeze:
		return
	var shape: CollisionShape3D = area.shape_owner_get_owner(area.shape_find_owner(local_shape)) as CollisionShape3D
	var index: int = int(shape.get_meta("tree_index"))
	if _broken[index] != 0:
		return
	var world: Transform3D = _multis[index].global_transform * _original_transforms[index]
	var direction: Vector3 = (world.origin - _van.global_position).slide(Vector3.UP).normalized()
	# Recupera a aproximação anterior à resposta do contato sólido, sem devolver impulso.
	var speed: float = maxf(_van.linear_velocity.dot(direction), maxf(_recent_velocity.dot(direction), _previous_velocity.dot(direction)))
	if speed >= break_speed:
		_break_tree(index, world, direction, speed)


func _break_tree(index: int, world: Transform3D, direction: Vector3, speed: float) -> void:
	_broken[index] = 1
	broken_count += 1
	_trunk_shapes[index].set_deferred("disabled", true)
	_contact_shapes[index].set_deferred("disabled", true)
	var hidden: Transform3D = _original_transforms[index]
	hidden.basis = hidden.basis.scaled(Vector3.ONE * 0.0001)
	_multis[index].multimesh.set_instance_transform(tree_bindings[index].instance, hidden)
	# Só a árvore atingida vira um visual temporário; nenhuma física de pedaços.
	var falling = MeshInstance3D.new()
	falling.mesh = _multis[index].multimesh.mesh
	# Animada por Tween em _process; a interpolação de física a atrasaria.
	falling.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(falling)
	falling.global_transform = world
	var axis = Vector3.UP.cross(direction).normalized()
	var tween = create_tween()
	tween.tween_method(_fall_pose.bind(falling, world, axis), 0.0, PI * 0.48, fall_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(0.35)
	tween.tween_property(falling, "scale", Vector3.ONE * 0.01, 0.3)
	tween.tween_callback(falling.queue_free)
	# Fragmentos visuais próximos ao contato da frente da van com o tronco.
	_fragments.global_position = world.origin - direction * 0.3 + Vector3.UP * 1.9
	_fragments.emitting = true
	_fragments.restart()
	_leaves.emitting = true
	_leaves.restart()
	tree_broken.emit(index, speed)


func _fall_pose(angle: float, visual: Node3D, world: Transform3D, axis: Vector3) -> void:
	visual.global_transform = Transform3D(Basis(axis, angle) * world.basis, world.origin)
