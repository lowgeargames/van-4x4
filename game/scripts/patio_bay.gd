extends Node3D
## A caçamba que trava o pátio de carga (WP-07, nova posição no WP-12C): atravessada na frente da única
## entrada. Calços impedem de empurrá-la para dentro; sai puxada pelo cabo para qualquer lado (ou por
## qualquer ideia melhor que a física aceite). Posta no centro do complexo; as medidas vêm de
## serra_yard_site.gd.

signal path_changed(clear: bool)

const Parts = preload("res://scripts/mission_parts.gd")
const Load = preload("res://scripts/tow/tow_load.gd")
const Site = preload("res://scripts/serra_yard_site.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const VanController = preload("res://scripts/van_controller.gd")

const SKIP_SIZE := Vector3(2.0, 2.1, 4.2)
const SKIP_START := Site.SKIP_START
const SKIP_MASS: float = 900.0
## Folga que a caçamba tem para dentro antes de encostar nos calços.
const SKIP_GIVE: float = 0.12
## Largura que a van precisa para passar pela entrada.
const LANE_WIDTH: float = 2.8
const CHECK_INTERVAL: float = 0.2
## Quanto de aproximação reta, para fora da entrada, também precisa estar livre.
const APPROACH: float = 7.0
## Freio de batente do pátio de carga: junto à doca e às laterais só passa a
## velocidade que ainda dá para parar. VAN_HALF é a meia largura e o meio comprimento.
const CUSHION_X: float = 46.8
const CUSHION_RATE: float = 3.5
const CUSHION_BRAKE: float = 90.0
const CUSHION_BACK: float = 0.6
const VAN_HALF := Vector2(1.1, 2.3)
const THUD_SPEED: float = 5.0

var skip: Load
## Há passagem pela entrada e a vaga de carga está desimpedida.
var clear: bool = false

var _yard: Node3D
var _van: VanController
var _thud: AudioStreamPlayer
var _quiet: float = 0.0
var _lamp_blocked: Node3D
var _lamp_clear: Node3D
var _check: float = 0.0


## Chamar antes de entrar na árvore; "yard" é o complexo montado no mundo.
func setup(yard: Node3D, van: VanController) -> void:
	_yard = yard
	_van = van


func _ready() -> void:
	_build_stops()
	_build_lamps()
	_build_skip()
	_thud = AudioKit.player(self, AudioKit.sound("sfx/gameplay/carroceria/carroceria_2.wav"), &"SFX")


## Para o preparo gráfico.
func get_warmup_nodes() -> Array[GeometryInstance3D]:
	return [_lamp_clear.get_child(0) as GeometryInstance3D, skip.get_warmup_node()]


## Centro da vaga de carregamento.
func service_position() -> Vector3:
	return global_position + Site.LOAD_ZONE


## Contorno aceso da vaga de carga.
func set_guide(active: bool) -> void:
	_yard.set_guide(active)


func take_module() -> void:
	_yard.take_module()


func has_module() -> bool:
	return _yard.has_module()


func _physics_process(delta: float) -> void:
	_cushion(delta)
	_check += delta
	if _check < CHECK_INTERVAL:
		return
	_check = 0.0
	var now: bool = _way_open() and not _in_load_zone()
	if now != clear:
		clear = now
		_lamp_clear.visible = clear
		_lamp_blocked.visible = not clear
		path_changed.emit(clear)


# Vale para a van de pé dentro do pátio. Acelerando sem parar numa parede, a física a faria subir por
# ela e ficar de nariz para cima: o batente corta a velocidade de chegada à doca e às duas laterais.
func _cushion(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)
	if _van == null or _van.freeze or _van.is_reset_pending() or _van.global_basis.y.y < 0.6:
		return
	var local: Vector3 = _van.global_position - global_position
	if local.x < Site.COURT_FRONT or local.x > Site.DOCK_X or local.y > 2.5 or local.z < Site.COURT_NORTH or local.z > Site.COURT_SOUTH:
		return
	_brake(CUSHION_X - local.x, Vector3.LEFT, delta)
	# Meia medida da van na direção das laterais, conforme a posição em que está virada.
	var forward: Vector3 = -_van.global_basis.z
	var reach: float = absf(forward.z) * VAN_HALF.y + absf(forward.x) * VAN_HALF.x
	_brake(local.z - Site.COURT_NORTH - reach, Vector3.BACK, delta)
	_brake(Site.COURT_SOUTH - local.z - reach, Vector3.FORWARD, delta)


# "room" é o que falta até o batente e "away" o sentido que afasta dele.
func _brake(room: float, away: Vector3, delta: float) -> void:
	var into: float = -_van.linear_velocity.dot(away)
	var allowed: float = maxf(-CUSHION_BACK, room * CUSHION_RATE)
	if into <= allowed:
		return
	if into - allowed > THUD_SPEED and _quiet <= 0.0:
		_quiet = 1.0
		AudioKit.shot(_thud, -5.0, 0.7)
	_van.apply_central_force(away * minf((into - allowed) / delta, CUSHION_BRAKE) * _van.mass)


# Basta sobrar, em qualquer altura da entrada, uma faixa reta da largura da van.
func _way_open() -> bool:
	var first: float = Site.GATE_Z - Site.GATE_HALF + LANE_WIDTH * 0.5
	var last: float = Site.GATE_Z + Site.GATE_HALF - LANE_WIDTH * 0.5
	for lane in 8:
		var z: float = lerpf(first, last, lane / 7.0)
		if not _touches(Vector2(Site.COURT_FRONT - APPROACH, Site.COURT_FRONT + 1.2), Vector2(z - LANE_WIDTH * 0.5, z + LANE_WIDTH * 0.5)):
			return true
	return false


func _in_load_zone() -> bool:
	return _touches(Vector2(Site.LOAD_ZONE.x - 2.4, Site.LOAD_ZONE.x + 2.4), Vector2(Site.LOAD_ZONE.z - 1.2, Site.LOAD_ZONE.z + 1.2))


# Amostra um retângulo do pátio e pergunta se algum ponto cai dentro da caçamba.
func _touches(across: Vector2, along: Vector2) -> bool:
	var into: Transform3D = skip.global_transform.affine_inverse()
	for i in 11:
		for k in 7:
			var spot := Vector3(lerpf(across.x, across.y, i / 10.0), SKIP_START.y, lerpf(along.x, along.y, k / 6.0))
			var local: Vector3 = into * (global_position + spot)
			if absf(local.x) <= SKIP_SIZE.x * 0.5 and absf(local.z) <= SKIP_SIZE.z * 0.5 and absf(local.y) <= SKIP_SIZE.y:
				return true
	return false


# Calços pintados atrás da caçamba. Só desenho: quem a segura é o encosto do próprio corpo (um colisor
# ali enganchava a van na passagem).
func _build_stops() -> void:
	var holder := Node3D.new()
	add_child(holder)
	for i in 8:
		Parts.box(holder, Vector3(SKIP_START.x + SKIP_SIZE.x * 0.5 + 0.25, 0.07, Site.GATE_Z - 1.75 + i * 0.5),
			Vector3(0.26, 0.14, 0.5), Parts.AMBER if i % 2 == 1 else Parts.DARK)
	Parts.bake(holder)


# Vermelho enquanto trava, verde com a passagem livre, no alto dos dois pilares da entrada.
func _build_lamps() -> void:
	_lamp_blocked = Node3D.new()
	_lamp_clear = Node3D.new()
	for holder: Node3D in [_lamp_blocked, _lamp_clear]:
		add_child(holder)
		for side: float in [-1.0, 1.0]:
			Parts.box(holder, Vector3(Site.COURT_FRONT, 3.2, Site.GATE_Z + side * (Site.GATE_HALF + 0.2)), Vector3(0.4, 0.4, 0.4),
				Parts.FAULT if holder == _lamp_blocked else Parts.READY, 1.1)
		Parts.bake(holder)
	_lamp_clear.hide()


func _build_skip() -> void:
	skip = Load.new()
	skip.name = "Cacamba"
	skip.setup(SKIP_MASS, SKIP_SIZE)
	skip.position = SKIP_START
	skip.stop_x = global_position.x + SKIP_START.x + SKIP_GIVE
	skip.stop_side = -1.0
	skip.stop_z = global_position.z + Site.GATE_Z
	skip.stop_reach = Site.GATE_HALF + 2.0
	var hull := Node3D.new()
	hull.name = "Casco"
	skip.add_child(hull)
	_dress_skip(hull)
	Parts.bake(hull)
	# Olhais só nas duas faces compridas: o de fora puxa para longe da entrada.
	for facing: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
		skip.add_hook(facing * (SKIP_SIZE.x * 0.5 + 0.08) + Vector3.UP * 0.3, facing)
	add_child(skip)


# Caçamba enferrujada com a borda amarela e sucata sobrando por cima (a colisão vai até o topo).
func _dress_skip(body: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		Parts.box(body, Vector3(side * 0.68, -0.95, 0.0), Vector3(0.28, 0.2, 4.14), Parts.DARK)
	Parts.box(body, Vector3(0.0, -0.3, 0.0), Vector3(1.82, 1.12, 3.94), Parts.RUST, 0.0, Vector3.ZERO, true)
	Parts.box(body, Vector3(0.0, 0.42, 0.0), Vector3(1.96, 0.34, 4.14), Parts.RUST * 1.18, 0.0, Vector3.ZERO, true)
	Parts.box(body, Vector3(0.0, 0.62, 0.0), Vector3(2.02, 0.1, 4.2), Parts.AMBER, 0.15)
	for z: float in [-1.7, -0.85, 0.85, 1.7]:
		Parts.box(body, Vector3(0.0, -0.3, z), Vector3(1.94, 1.1, 0.14), Parts.RUST * 0.7)
	for end: float in [-1.0, 1.0]:
		for i in 6:
			Parts.box(body, Vector3(end * 0.93, -0.62, -1.5 + i * 0.6), Vector3(0.04, 0.42, 0.18),
				Parts.AMBER, 0.2, Vector3(0.6 * end, 0.0, 0.0))
	# Sucata: [centro, medidas, cor, giro].
	for junk: Array in [
			[Vector3(0.1, 0.8, -0.9), Vector3(0.26, 0.26, 2.2), Parts.STEEL, Vector3(0.12, 0.35, 0.2)],
			[Vector3(-0.35, 0.86, 0.7), Vector3(0.2, 0.2, 2.4), Parts.RUST * 0.8, Vector3(-0.1, -0.4, 0.0)],
			[Vector3(0.3, 0.76, 1.1), Vector3(0.8, 0.3, 0.7), Parts.STEEL * 1.5, Vector3(0.0, 0.5, 0.14)],
			[Vector3(-0.2, 0.74, -1.4), Vector3(0.7, 0.34, 0.6), Parts.BLUE, Vector3(0.2, -0.3, 0.0)]]:
		Parts.box(body, junk[0], junk[1], junk[2], 0.0, junk[3], true)
