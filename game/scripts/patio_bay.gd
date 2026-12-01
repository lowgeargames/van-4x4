extends Node3D
## Baia do módulo no pátio industrial (WP-07): muros de blocos, o módulo reserva no fundo e uma
## caçamba de sucata travando a entrada. Dois calços atrás dela impedem de empurrar para dentro: ela
## sai puxada pelo cabo (ou por qualquer ideia melhor que a física aceite). Montada sobre a área
## reservada para obstáculos; todas as medidas são em metros a partir do centro do pátio.

signal path_changed(clear: bool)

const Parts = preload("res://scripts/mission_parts.gd")
const Load = preload("res://scripts/tow/tow_load.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const VanController = preload("res://scripts/van_controller.gd")

## A baia abre para o leste (+x).
const CENTER_Z: float = -6.0
const INNER_HALF: float = 2.3
const WALL: float = 0.6
## Muros laterais pouco acima do assoalho da van: um raspão por dentro não a derruba de lado.
const WALL_HEIGHT: float = 1.35
## Grade sobre os muros, recuada para fora: por dentro não encosta, por fora impede pular a baia.
const RAIL_TOP: float = 2.45
const RAIL_DEPTH: float = 0.3
const BACK_X: float = -12.7
const MOUTH_X: float = -6.0
const SKIP_SIZE := Vector3(2.0, 2.1, 4.2)
const SKIP_START := Vector3(-6.45, 1.07, CENTER_Z)
const SKIP_MASS: float = 900.0
const STOP_X: float = -7.72
const STOP_REACH: float = 0.5
const STOP_HEIGHT: float = 0.16
## Folga que a caçamba tem para dentro antes de encostar nos calços.
const SKIP_GIVE: float = 0.12
## Faixa da entrada (x, z) que precisa estar livre: passa da boca o bastante para a van manobrar.
const LANE := Rect2(-7.3, -7.2, 5.8, 2.4)
## Centro e meias medidas da área de coleta: basta entrar de verdade na baia.
const SERVICE := Vector3(-9.3, 0.0, CENTER_Z)
const SERVICE_HALF := Vector2(2.6, 1.6)
const STAND := Vector3(BACK_X, 0.0, CENTER_Z)
const BACK_HEIGHT: float = 2.5
## Barreira de pneus no fundo: freia a van antes do muro, que de frente a faria empinar e travar ali.
## Daqui para dentro só passa a velocidade que ainda dá para parar.
const CUSHION_X: float = -10.4
const CUSHION_RATE: float = 3.5
const CUSHION_BRAKE: float = 90.0
const THUD_SPEED: float = 5.0
const CHECK_INTERVAL: float = 0.2

var skip: Load
## Verdadeiro quando a faixa da entrada está livre.
var clear: bool = false

var _module: Node3D
var _lamp_blocked: MeshInstance3D
var _lamp_clear: MeshInstance3D
var _check: float = 0.0
var _van: VanController
var _thud: AudioStreamPlayer
var _quiet: float = 0.0
## Peças que nunca mudam, fundidas numa malha só.
var _fixed: Node3D


## Chamar antes de entrar na árvore.
func setup(van: VanController) -> void:
	_van = van


func _ready() -> void:
	_fixed = Node3D.new()
	_fixed.name = "Fixos"
	add_child(_fixed)
	_build_walls()
	_build_stand()
	_build_tires()
	_build_lamp()
	_build_skip()
	Parts.bake(_fixed)
	Parts.bake(_module)
	_thud = AudioKit.player(self, AudioKit.sound("sfx/gameplay/carroceria/carroceria_2.wav"), &"SFX")


## Para o preparo gráfico.
func get_warmup_nodes() -> Array[GeometryInstance3D]:
	return [_lamp_clear, skip.get_warmup_node()]


func service_position() -> Vector3:
	return global_position + SERVICE


func take_module() -> void:
	_module.hide()


func has_module() -> bool:
	return _module.visible


func _physics_process(delta: float) -> void:
	_cushion(delta)
	_check += delta
	if _check < CHECK_INTERVAL:
		return
	_check = 0.0
	var now: bool = not _lane_blocked()
	if now != clear:
		clear = now
		_lamp_clear.visible = clear
		_lamp_blocked.visible = not clear
		path_changed.emit(clear)


# Vale para a van de pé dentro da baia, indo para o fundo (de frente ou de ré).
func _cushion(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)
	if _van == null or _van.is_reset_pending() or _van.global_basis.y.y < 0.6:
		return
	var local: Vector3 = _van.global_position - global_position
	if local.x > MOUTH_X or local.x < BACK_X or local.y > 2.5 or absf(local.z - CENTER_Z) > INNER_HALF:
		return
	var into: float = -_van.linear_velocity.x
	var allowed: float = maxf(0.0, (local.x - CUSHION_X) * CUSHION_RATE)
	if into <= allowed:
		return
	if into - allowed > THUD_SPEED and _quiet <= 0.0:
		_quiet = 1.0
		AudioKit.shot(_thud, -5.0, 0.7)
	_van.apply_central_force(Vector3.RIGHT * minf((into - allowed) / delta, CUSHION_BRAKE) * _van.mass)


# Pneus velhos empilhados contra o muro do fundo (só o desenho; quem freia é _cushion).
func _build_tires() -> void:
	var tire: ArrayMesh = Parts.cylinder_mesh(0.52, 0.34, Parts.DARK)
	var hub: ArrayMesh = Parts.cylinder_mesh(0.2, 0.38, Parts.STEEL * 1.6, 8)
	for row in 2:
		for i in 4:
			var at := Vector3(BACK_X + WALL * 0.5 + 0.18, 0.55 + row * 1.0, CENTER_Z - 1.65 + i * 1.1)
			for mesh: ArrayMesh in [tire, hub]:
				_fixed.add_child(Parts.visual(mesh, at, Vector3(0.0, 0.0, PI * 0.5)))


# Amostra a faixa da entrada e pergunta se algum ponto cai dentro da caçamba.
func _lane_blocked() -> bool:
	var into: Transform3D = skip.global_transform.affine_inverse()
	for i in 9:
		for k in 5:
			var spot := Vector3(LANE.position.x + LANE.size.x * i / 8.0, 0.0, LANE.position.y + LANE.size.y * k / 4.0)
			var local: Vector3 = into * (global_position + spot + Vector3.UP * SKIP_START.y)
			if absf(local.x) <= SKIP_SIZE.x * 0.5 and absf(local.z) <= SKIP_SIZE.z * 0.5 and absf(local.y) <= SKIP_SIZE.y:
				return true
	return false


# Muros de blocos em duas fiadas, lisos para a caçamba deslizar sem prender.
func _build_walls() -> void:
	var side_length: float = MOUTH_X - BACK_X + WALL * 0.5
	var side_x: float = MOUTH_X - side_length * 0.5
	for side: float in [-1.0, 1.0]:
		var z: float = CENTER_Z + side * (INNER_HALF + WALL * 0.5)
		_blocks(Vector3(side_x, 0.0, z), side_length, false, WALL_HEIGHT)
		Parts.collider(self, Vector3(side_x, WALL_HEIGHT * 0.5, z), Vector3(side_length, WALL_HEIGHT, WALL), false, 0.05)
		_build_rail(side_x, z + side * (WALL - RAIL_DEPTH) * 0.5, side_length)
		# Ponta do muro pintada, para a boca da baia aparecer de longe.
		Parts.box(_fixed, Vector3(MOUTH_X + 0.02, WALL_HEIGHT * 0.5, z), Vector3(0.08, WALL_HEIGHT, WALL + 0.04), Parts.AMBER, 0.2)
		# Calços pintados atrás da caçamba. Só desenho: quem a segura é o encosto do próprio corpo
		# (um colisor ali enganchava a traseira da van na saída).
		var stop_z: float = CENTER_Z + side * (INNER_HALF - STOP_REACH * 0.5)
		for i in 3:
			Parts.box(_fixed, Vector3(STOP_X, STOP_HEIGHT * 0.5, stop_z + (i - 1) * STOP_REACH / 3.0),
				Vector3(0.3, STOP_HEIGHT, STOP_REACH / 3.0), Parts.AMBER if i % 2 == 1 else Parts.DARK)
	var back_length: float = (INNER_HALF + WALL) * 2.0
	_blocks(Vector3(BACK_X, 0.0, CENTER_Z), back_length, true, BACK_HEIGHT)
	Parts.collider(self, Vector3(BACK_X, BACK_HEIGHT * 0.5, CENTER_Z), Vector3(WALL, BACK_HEIGHT, back_length), false, 0.05)


# Montantes e duas travessas de aço; a colisão é uma placa fina que a câmera atravessa.
func _build_rail(x: float, z: float, length: float) -> void:
	var height: float = RAIL_TOP - WALL_HEIGHT
	var count: int = ceili(length / 1.5)
	for i in count + 1:
		var offset: float = -length * 0.5 + 0.08 + (length - 0.16) * i / count
		Parts.box(_fixed, Vector3(x + offset, WALL_HEIGHT + height * 0.5, z), Vector3(0.1, height, 0.1), Parts.STEEL)
	for level: float in [RAIL_TOP - 0.06, WALL_HEIGHT + height * 0.5]:
		Parts.box(_fixed, Vector3(x, level, z), Vector3(length, 0.1, 0.08), Parts.YELLOW * 0.9)
	Parts.collider(self, Vector3(x, WALL_HEIGHT + height * 0.5, z), Vector3(length, height, RAIL_DEPTH), true, 0.05)


func _blocks(base: Vector3, length: float, across: bool, height: float) -> void:
	var count: int = ceili(length / 1.45)
	var piece: float = length / count
	var rows: int = ceili(height / 0.9)
	var level: float = height / rows
	for row in rows:
		for i in count:
			var offset: float = -length * 0.5 + piece * (i + 0.5)
			var at: Vector3 = base + Vector3(0.0 if across else offset, level * (row + 0.5), offset if across else 0.0)
			var size := Vector3(WALL if across else piece - 0.05, level - 0.04, piece - 0.05 if across else WALL)
			var shade: float = 0.9 + 0.2 * float((i * 7 + row * 3) % 5) / 4.0
			Parts.box(_fixed, at, size, Parts.CONCRETE * shade, 0.0, Vector3.ZERO, true)


# O módulo reserva preso no alto do muro do fundo, fora do caminho: nada baixo para a van tropeçar.
# A haste com luz aparece de longe, por cima dos muros.
func _build_stand() -> void:
	Parts.box(_fixed, STAND + Vector3(0.0, BACK_HEIGHT + 0.05, 0.0), Vector3(0.8, 0.12, 1.2), Parts.STEEL)
	_module = Node3D.new()
	add_child(_module)
	var base: Vector3 = STAND + Vector3(0.0, BACK_HEIGHT + 0.1, 0.0)
	Parts.box(_module, base + Vector3.UP * 0.3, Vector3(0.6, 0.55, 0.8), Parts.YELLOW, 0.3)
	Parts.box(_module, base + Vector3.UP * 0.4, Vector3(0.64, 0.1, 0.84), Parts.WATER_LIGHT, 1.2)
	Parts.box(_module, base + Vector3.UP * 1.2, Vector3(0.08, 1.3, 0.08), Parts.STEEL)
	Parts.box(_module, base + Vector3.UP * 2.05, Vector3(0.44, 0.44, 0.44), Parts.WATER_LIGHT, 1.6, Vector3(PI * 0.25, 0.0, PI * 0.25))


func _build_lamp() -> void:
	var base := Vector3(MOUTH_X - 0.35, 0.0, CENTER_Z + INNER_HALF + WALL * 0.5)
	Parts.box(_fixed, base + Vector3.UP * 2.15, Vector3(0.12, 0.9, 0.12), Parts.STEEL)
	_lamp_blocked = Parts.box(self, base + Vector3.UP * 2.75, Vector3(0.36, 0.36, 0.36), Parts.FAULT, 1.1)
	_lamp_clear = Parts.box(self, base + Vector3.UP * 2.75, Vector3(0.42, 0.42, 0.42), Parts.READY, 1.6)
	_lamp_clear.hide()


func _build_skip() -> void:
	skip = Load.new()
	skip.name = "Cacamba"
	skip.setup(SKIP_MASS, SKIP_SIZE)
	skip.position = SKIP_START
	skip.stop_x = global_position.x + SKIP_START.x - SKIP_GIVE
	skip.stop_z = global_position.z + CENTER_Z
	skip.stop_reach = INNER_HALF
	var hull := Node3D.new()
	hull.name = "Casco"
	skip.add_child(hull)
	_dress_skip(hull)
	Parts.bake(hull)
	# Olhais só nas duas faces compridas: na baia, o da frente puxa para fora; os das pontas ficariam
	# contra os muros e prenderiam a caçamba atravessada.
	for facing: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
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
