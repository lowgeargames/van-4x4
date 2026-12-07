extends RigidBody3D
## Objeto que a van pode puxar: um corpo rígido comum com olhais. Quem o cria monta a forma e o
## visual; aqui ficam os olhais, a poeira e o som do arrasto, o alívio quando emperra e a volta para
## casa se ele sumir do mapa. Reutilizável: basta criar, dar olhais e pôr na cena antes do preparo.

## O corpo foi devolvido ao lugar de origem (o cabo precisa soltar).
signal returned_home

const Parts = preload("res://scripts/mission_parts.gd")
const Kit = preload("res://scripts/fx_kit.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const Swamp = preload("res://scripts/serra_swamp.gd")

const GROUP := &"tow_load"
## Só volta sozinho se sair do mundo: além da borda do mapa ou abaixo do relevo mais baixo (os
## mesmos limites do MapLimits). Arrastado para longe, fica onde foi deixado.
const MAP_EDGE: float = 495.0
const LOWEST_Y: float = 20.0
const LOWEST_FRICTION: float = 0.25
const DUST_COLOR := Color(0.55, 0.42, 0.29, 0.85)

## Como o cabo trata este objeto (os padrões são os da caçamba): mola, amortecimento, teto de força,
## comprimento máximo e folga até escapar.
var cable_stiffness: float = 55000.0
var cable_damping: float = 8000.0
var cable_force: float = 22000.0
var cable_length_max: float = 6.5 # igual a TowCable.LENGTH_MAX
var cable_snap: float = 3.0
## Parcela da tração vertical que chega ao objeto (0 = só arrasta no plano).
var lift_share: float = 0.0
## Quantos metros o engate pode estar atrás do olhal para ainda prender (negativo).
var facing_limit: float = -0.3
## Preso mesmo com a van tombada ou reposicionada; precisa ter follow_van().
var stays_hooked: bool = false
## Atrito com o chão: define o peso que se sente no cabo.
var ground_friction: float = 0.62
var home := Transform3D.IDENTITY
## Olhais em coordenadas do corpo.
var hooks: Array[Vector3] = []
## Encosto de mão única: dentro da faixa "stop_reach" em torno de z = "stop_z", o corpo não passa
## de "stop_x" (para x menor, ou para x maior com "stop_side" = -1). Segura até uma pancada sem pôr no
## chão nada em que a van enganche.
var stop_x: float = -INF
var stop_side: float = 1.0
var stop_z: float = 0.0
var stop_reach: float = 0.0

var _marks: Array[Node3D] = []
var _dust: Array[GPUParticles3D] = []
var _drag: AudioStreamPlayer
var _highlight: int = -1
var _clock: float = 0.0


## Chamar antes de entrar na árvore.
func setup(body_mass: float, size: Vector3) -> void:
	mass = body_mass
	can_sleep = false
	continuous_cd = true
	linear_damp = 0.05
	angular_damp = 2.0
	# Pesado e baixo: desliza e gira no plano, sem tombar.
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	var surface := PhysicsMaterial.new()
	surface.friction = ground_friction
	physics_material_override = surface
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	add_to_group(GROUP)
	for side: float in [-1.0, 1.0]:
		var dust: GPUParticles3D = _make_dust(size)
		dust.position = Vector3(side * size.x * 0.42, -size.y * 0.46, 0.0)
		add_child(dust)
		_dust.append(dust)


## Olhal onde o cabo engata, com um aro que pulsa quando a van está ao alcance.
func add_hook(local: Vector3, facing: Vector3) -> void:
	hooks.append(local)
	var mark := Node3D.new()
	# O pulso é aplicado no _process.
	mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mark.position = local
	mark.basis = Basis.looking_at(facing, Vector3.UP)
	add_child(mark)
	# Aro quadrado de quatro barras, na cor de coisa que se pega.
	for bar: Array in [[Vector3(0, 0.2, 0), Vector3(0.5, 0.1, 0.1)], [Vector3(0, -0.2, 0), Vector3(0.5, 0.1, 0.1)],
			[Vector3(0.2, 0, 0), Vector3(0.1, 0.3, 0.1)], [Vector3(-0.2, 0, 0), Vector3(0.1, 0.3, 0.1)]]:
		Parts.box(mark, bar[0], bar[1], Parts.AMBER, 0.85)
	Parts.bake(mark)
	_marks.append(mark)


func _ready() -> void:
	home = global_transform
	_drag = AudioKit.player(self, AudioKit.loop("loops/scrape.wav"), &"SFX")


func hook_position(index: int, smooth: bool = false) -> Vector3:
	var placed: Transform3D = get_global_transform_interpolated() if smooth else global_transform
	return placed * hooks[index]


## Direção para onde o olhal aponta, no mundo.
func hook_facing(index: int) -> Vector3:
	return global_basis * -_marks[index].basis.z


## Índice do olhal a destacar; -1 apaga.
func highlight(index: int) -> void:
	_highlight = index


func get_warmup_node() -> GeometryInstance3D:
	return _dust[0]


## Emperrado: o atrito cede aos poucos até o corpo voltar a andar.
func ease_friction() -> void:
	physics_material_override.friction = maxf(LOWEST_FRICTION, physics_material_override.friction - 0.12)


func restore_friction() -> void:
	physics_material_override.friction = ground_friction


func send_home() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = home
	reset_physics_interpolation()
	restore_friction()
	returned_home.emit()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var placed: Transform3D = state.transform
	if (placed.origin.x - stop_x) * stop_side < 0.0 and absf(placed.origin.z - stop_z) < stop_reach:
		placed.origin.x = stop_x
		state.transform = placed
		var speed: Vector3 = state.linear_velocity
		speed.x = maxf(speed.x * stop_side, 0.0) * stop_side
		state.linear_velocity = speed


func _physics_process(_delta: float) -> void:
	var at: Vector3 = global_position
	if at.y < LOWEST_Y or not Swamp.playable(Vector2(at.x, at.z), 500.0 - MAP_EDGE):
		send_home()


func _process(delta: float) -> void:
	_clock += delta
	for i in _marks.size():
		var pulse: float = 1.0 + 0.22 * (0.5 + 0.5 * sin(_clock * 7.0)) if i == _highlight else 1.0
		_marks[i].scale = Vector3.ONE * pulse
	var speed: float = Vector2(linear_velocity.x, linear_velocity.z).length()
	var dragging: bool = speed > 0.35 and absf(linear_velocity.y) < 2.5
	for dust: GPUParticles3D in _dust:
		dust.emitting = dragging
		dust.amount_ratio = clampf(speed / 5.0, 0.25, 1.0)
	AudioKit.drive(_drag, clampf((speed - 0.2) / 3.0, 0.0, 1.0) if dragging else 0.0, -7.0, 0.65 + minf(speed, 8.0) * 0.04)


func _make_dust(size: Vector3) -> GPUParticles3D:
	var motion: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
	motion.emission_box_extents = Vector3(0.15, 0.05, size.z * 0.5)
	motion.direction = Vector3(0.0, 1.0, 0.0)
	motion.spread = 70.0
	motion.initial_velocity_min = 0.5
	motion.initial_velocity_max = 1.8
	motion.gravity = Vector3(0.0, 0.4, 0.0)
	motion.scale_min = 0.7
	motion.scale_max = 1.5
	motion.color = DUST_COLOR
	return Kit.emitter("Poeira", 22, 1.1, Kit.puff_mesh(), motion)
