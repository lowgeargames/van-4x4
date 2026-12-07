extends Node3D
## Complexo industrial (WP-12C), montado sobre a cena antiga (só o ponto de serviço fica): armazém,
## oficina pesada, silos, tanques, contêineres e o pátio de carga sob a ponte rolante. Geometria fundida;
## só a ponte, o gancho, o módulo e as luzes de estado ficam em nós próprios, parados fora do carregamento.

const Parts = preload("res://scripts/mission_parts.gd")
const Site = preload("res://scripts/serra_yard_site.gd")
const Effects = preload("res://scripts/plantao_effects.gd")
const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const Sfx = preload("res://audio/repeater_sfx.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const BARREL = preload("res://scenes/physics_barrel.tscn")
const CONE = preload("res://scenes/physics_cone.tscn")

const SHEET := Color(0.47, 0.5, 0.53)
const SHEET_DARK := Color(0.34, 0.37, 0.4)
const ROOF := Color(0.24, 0.26, 0.29)
const BLUE := Color(0.19, 0.34, 0.5)
const BLUE_DARK := Color(0.12, 0.22, 0.34)
const RED := Color(0.58, 0.19, 0.12)
const CREAM := Color(0.7, 0.67, 0.58)
const PAD := Color(0.5, 0.48, 0.44)
const GLASS := Color(0.09, 0.13, 0.17)
const INSIDE := Color(0.045, 0.05, 0.06)
const PAINT := Color(0.9, 0.68, 0.1)

## Do ponto de içamento (a trave do gancho) até a base do módulo pendurado.
const HANG: float = 1.35
## Altura do gancho parado.
const PARK_HOOK: float = 4.4

var module: Node3D

var _frame: Node3D
var _detail: Node3D
var _guide: Node3D
var _beacon: Node3D
var _bridge: Node3D
var _trolley: Node3D
var _cable: MeshInstance3D
var _hook: Node3D
var _lamps: Array[Node3D] = []
var _motor: AudioStreamPlayer3D
var _clunk: AudioStreamPlayer3D


func _ready() -> void:
	_strip()
	_frame = _holder("Estrutura")
	_detail = _holder("Detalhes")
	_build_gates()
	_build_court()
	_build_dock()
	_build_warehouse()
	_build_workshop()
	_build_silos()
	_build_tanks()
	_build_container_yard()
	_build_west_yard()
	_build_markings()
	_build_lights()
	Parts.bake(_frame)
	Parts.bake(_detail)
	_build_zone_guide()
	_build_crane()
	_build_module()
	_build_lamps()
	_build_sound()
	_build_props()
	set_state(0)


# Da cena antiga ficam só o corpo de colisão (vazio) e o ponto de serviço, que passa à vaga de carga.
func _strip() -> void:
	var doomed: Array[Node] = []
	for child: Node in get_children():
		if child.name == &"Colisoes":
			doomed.append_array(child.get_children())
		elif child.name != &"PontoServico":
			doomed.append(child)
	for node: Node in doomed:
		node.get_parent().remove_child(node)
		node.free()
	(get_node("PontoServico") as Node3D).position = Site.LOAD_ZONE
	set_meta("keep_out", [])


# ---- Estados e animação --------------------------------------------------------------------------

## O losango sobre o módulo some durante o carregamento (taparia a cena).
func hide_beacon() -> void:
	_beacon.hide()


## 0 aguardando (vermelho), 1 carregando (âmbar), 2 carga pronta (verde).
func set_state(state: int) -> void:
	for i in _lamps.size():
		_lamps[i].visible = i == state


## Contorno aceso da vaga.
func set_guide(active: bool) -> void:
	_guide.visible = active


func has_module() -> bool:
	return module.visible


## O módulo deixa o pátio (agora é o do teto da van).
func take_module() -> void:
	module.hide()
	_beacon.hide()


func module_rest() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Site.MODULE_REST)


## Leva a ponte e o carro até (x, z) e o gancho à altura dada, tudo em coordenadas do pátio.
func set_crane(x: float, z: float, hook_y: float) -> void:
	_bridge.position.x = x
	_trolley.position.z = z - Site.GATE_Z
	var length: float = maxf(0.1, Site.CRANE_HEIGHT - hook_y)
	_cable.position = Vector3(0.0, -length * 0.5, 0.0)
	_cable.scale.y = length
	_hook.position = Vector3(0.0, -length, 0.0)


func park_crane() -> void:
	set_crane(Site.MODULE_REST.x, Site.MODULE_REST.z, PARK_HOOK)
	run_motor(false)


func run_motor(running: bool) -> void:
	# Antes do som pronto (montagem) não há o que ligar.
	if _motor == null:
		return
	if running and not _motor.playing:
		_motor.play()
	elif not running:
		_motor.stop()
	_motor.global_position = _trolley.global_position


func play_clunk() -> void:
	_clunk.global_position = module.global_position
	_clunk.play()


# ---- Entradas ------------------------------------------------------------------------------------

# Dois portões largos na frente, voltados para a estrada, e a cerca só entre eles.
func _build_gates() -> void:
	for gate: Array in [[-16.0, 2.0], [22.0, 37.0]]:
		var middle: float = (gate[0] + gate[1]) * 0.5
		var span: float = gate[1] - gate[0]
		for z: float in [gate[0], gate[1]]:
			_box(_frame, Vector3(13.0, 3.5, z), Vector3(0.5, 7.0, 0.5), ROOF, 0.0, 0.0, true)
			_stripes(Vector3(13.0, 0.0, z), 0.62, 5)
			_solid(Vector3(13.0, 1.8, z), Vector3(0.6, 3.6, 0.6), 0.0, true)
		_box(_frame, Vector3(13.0, 6.8, middle), Vector3(0.35, 0.45, span), ROOF, 0.0, 0.0, true)
		_box(_frame, Vector3(13.0, 5.9, middle), Vector3(0.16, 0.16, span), PAINT)
		for i in 7:
			_rod(_detail, Vector3(13.0, 5.9, gate[0] + span * i / 7.0), Vector3(13.0, 6.6, gate[0] + span * (i + 0.5) / 7.0), 0.045, PAINT)
		_sign(Vector3(12.75, 6.45, middle), -PI * 0.5, "COMPLEXO INDUSTRIAL DA SERRA", 0.0082, true)
		_sign(Vector3(13.25, 6.45, middle), PI * 0.5, "SAÍDA", 0.0085, true)
	for run: Array in [[-21.0, -16.4], [2.4, 21.6], [37.4, 45.5]]:
		_fence(Vector3(13.0, 0.0, run[0]), Vector3(13.0, 0.0, run[1]))
	_fence(Vector3(13.4, 0.0, 45.8), Vector3(60.0, 0.0, 45.8))
	_fence(Vector3(65.4, 0.0, -41.0), Vector3(65.4, 0.0, 20.0))


# ---- Pátio de carga ------------------------------------------------------------------------------

# Contêineres nos lados, mureta na frente com a entrada no meio, e os pilares da ponte do lado de fora.
func _build_court() -> void:
	var length: float = Site.COURT_BACK - Site.COURT_FRONT
	var colors: Array[Color] = [BLUE, RED, SHEET_DARK]
	for side: float in [-1.0, 1.0]:
		var z: float = Site.COURT_NORTH - 1.2 if side < 0.0 else Site.COURT_SOUTH + 1.2
		for i in 3:
			var x: float = Site.COURT_FRONT + length * (i + 0.5) / 3.0
			_container(Vector3(x, 0.0, z), PI * 0.5, colors[(i + int(side) + 3) % 3], length / 3.0 - 0.06)
		if side < 0.0:
			for i in 2:
				_container(Vector3(Site.COURT_FRONT + length * (i + 1.5) / 3.0, 2.6, z), PI * 0.5, colors[(i + 1) % 3], length / 3.0 - 0.06)
		_solid(Vector3(Site.COURT_FRONT + length * 0.5, 1.3, z), Vector3(length, 2.6, 2.4), 0.0, false, 0.05)
	for wall: Array in [[Site.COURT_NORTH, Site.GATE_Z - Site.GATE_HALF], [Site.GATE_Z + Site.GATE_HALF, Site.COURT_SOUTH]]:
		var span: float = wall[1] - wall[0]
		var middle: float = (wall[0] + wall[1]) * 0.5
		for row in 2:
			for i in 4:
				_box(_frame, Vector3(Site.COURT_FRONT, 0.34 + row * 0.68, wall[0] + span * (i + 0.5) / 4.0),
					Vector3(0.6, 0.64, span / 4.0 - 0.05), PAD.darkened(0.06 * float((i + row) % 3)), 0.0, 0.0, true)
		for i in 5:
			_box(_detail, Vector3(Site.COURT_FRONT, 1.9, wall[0] + 0.1 + (span - 0.2) * i / 4.0), Vector3(0.1, 1.1, 0.1), Parts.STEEL)
		for y: float in [1.88, 2.4]:
			_box(_detail, Vector3(Site.COURT_FRONT, y, middle), Vector3(0.08, 0.1, span), PAINT)
		_solid(Vector3(Site.COURT_FRONT, 1.22, middle), Vector3(0.6, 2.45, span), 0.0, true, 0.05)
	for end: float in [Site.GATE_Z - Site.GATE_HALF - 0.2, Site.GATE_Z + Site.GATE_HALF + 0.2]:
		_stripes(Vector3(Site.COURT_FRONT, 0.0, end), 0.66, 6)
		_solid(Vector3(Site.COURT_FRONT, 1.5, end), Vector3(0.66, 3.0, 0.4), 0.0, true, 0.05)
	_box(_detail, Vector3(Site.COURT_FRONT + (Site.DOCK_X - Site.COURT_FRONT) * 0.5, 0.012, Site.GATE_Z),
		Vector3(Site.DOCK_X - Site.COURT_FRONT, 0.024, Site.COURT_SOUTH - Site.COURT_NORTH), PAD)
	# Pórtico da ponte: quatro pilares, os trilhos e a travessa da frente com a placa.
	var north: float = Site.COURT_NORTH - 2.9
	var south: float = Site.COURT_SOUTH + 2.9
	for z: float in [north, south]:
		for x: float in [Site.COURT_FRONT + 0.4, Site.COURT_BACK - 0.5]:
			_box(_frame, Vector3(x, Site.CRANE_HEIGHT * 0.5, z), Vector3(0.45, Site.CRANE_HEIGHT, 0.45), PAINT, 0.0, 0.0, true)
			_box(_detail, Vector3(x, 0.2, z), Vector3(0.9, 0.4, 0.9), PAD)
			_solid(Vector3(x, 2.0, z), Vector3(0.5, 4.0, 0.5), 0.0, true)
		_box(_frame, Vector3((Site.COURT_FRONT + Site.COURT_BACK) * 0.5, Site.CRANE_HEIGHT + 0.12, z),
			Vector3(length, 0.28, 0.4), ROOF, 0.0, 0.0, true)
	_box(_frame, Vector3(Site.COURT_FRONT + 0.4, Site.CRANE_HEIGHT + 0.5, Site.GATE_Z), Vector3(0.3, 0.3, south - north), ROOF)
	_sign(Vector3(Site.COURT_FRONT + 0.18, Site.CRANE_HEIGHT + 0.5, Site.GATE_Z), -PI * 0.5, "ÁREA DE CARGA · MÓDULOS", 0.0075, true)


# Doca elevada ao fundo, com a borda zebrada, os para-choques de borracha e o painel da ponte.
func _build_dock() -> void:
	var depth: float = Site.COURT_BACK - Site.DOCK_X
	var middle: float = Site.DOCK_X + depth * 0.5
	_box(_frame, Vector3(middle, Site.DOCK_HEIGHT * 0.5, Site.GATE_Z), Vector3(depth, Site.DOCK_HEIGHT, 14.0), PAD.darkened(0.12), 0.0, 0.0, true)
	for i in 28:
		_box(_detail, Vector3(Site.DOCK_X - 0.01, Site.DOCK_HEIGHT - 0.12, 0.25 + i * 0.5), Vector3(0.04, 0.22, 0.5),
			PAINT if i % 2 == 0 else Parts.DARK)
	for i in 6:
		_box(_detail, Vector3(Site.DOCK_X - 0.1, 0.42, 1.2 + i * 2.32), Vector3(0.22, 0.6, 0.5), Parts.DARK)
	_solid(Vector3(middle, Site.DOCK_HEIGHT * 0.5, Site.GATE_Z), Vector3(depth, Site.DOCK_HEIGHT, 14.0), 0.0, false, 0.05)
	# Berço do módulo.
	for z: float in [-0.62, 0.62]:
		_box(_detail, Site.MODULE_REST + Vector3(0.0, 0.02, z), Vector3(1.7, 0.06, 0.12), PAINT)
	# Painel da ponte, no canto: o equipamento do ponto de serviço.
	var cabinet := Vector3(Site.DOCK_X - 0.9, 0.0, Site.COURT_SOUTH - 0.7)
	_box(_frame, cabinet + Vector3.UP * 0.95, Vector3(1.5, 1.9, 0.9), PAINT, 0.0, 0.0, true)
	_box(_detail, cabinet + Vector3(0.0, 1.35, -0.47), Vector3(1.0, 0.55, 0.04), Parts.DARK)
	for i in 3:
		_box(_detail, cabinet + Vector3(-0.28 + i * 0.28, 0.75, -0.47), Vector3(0.14, 0.14, 0.05), Parts.STEEL)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 1.9, 0.9)
	var collider := CollisionShape3D.new()
	collider.name = "Col_GeradorPatio"
	collider.shape = shape
	collider.position = cabinet + Vector3.UP * 0.95
	get_node("Colisoes").add_child(collider)
	# Pilha de caixas ao lado do módulo, na própria doca.
	for crate: Array in [[1.9, 0.5, 1.0], [2.9, 0.4, 0.8], [11.9, 0.6, 1.2], [12.9, 0.45, 0.9]]:
		_box(_frame, Vector3(Site.COURT_BACK - 1.0, Site.DOCK_HEIGHT + crate[1], crate[0]), Vector3(crate[2], crate[1] * 2.0, crate[2]),
			Color(0.52, 0.38, 0.2), 0.0, 0.1, true)


# ---- Prédios -------------------------------------------------------------------------------------

# Armazém central, de duas águas, com o vão aberto atrás da doca.
func _build_warehouse() -> void:
	var center := Vector3(58.0, 0.0, 8.0)
	var size := Vector3(12.0, 9.0, 30.0)
	_shell(center, size, SHEET)
	var face: float = center.x - size.x * 0.5
	# Telhado: duas águas ao longo do comprimento e o oitão escalonado.
	for side: float in [-1.0, 1.0]:
		var tilt := Vector3(0.0, 0.0, -side * 0.36)
		Parts.box(_frame, center + Vector3(side * 3.1, size.y + 1.15, 0.0), Vector3(6.8, 0.22, size.z + 0.8), BLUE_DARK, 0.0, tilt, true)
	_box(_frame, center + Vector3(0.0, size.y + 2.38, 0.0), Vector3(0.7, 0.2, size.z + 0.9), ROOF)
	for end: float in [-1.0, 1.0]:
		for i in 3:
			_box(_frame, center + Vector3(0.0, size.y + 0.35 + i * 0.62, end * (size.z * 0.5 - 0.15)), Vector3(10.0 - i * 3.3, 0.68, 0.3), SHEET_DARK)
	for i in 3:
		_cylinder(_detail, center + Vector3(0.0, size.y + 2.8, -9.0 + i * 9.0), 0.6, 0.8, Parts.STEEL)
	# Vão da doca: escuro, com prateleiras e carga ao fundo, e a moldura zebrada.
	_box(_detail, Vector3(face - 0.02, 3.8, Site.GATE_Z), Vector3(0.05, 5.6, 10.0), INSIDE)
	for level: float in [2.4, 4.2]:
		_box(_detail, Vector3(face - 0.06, level, Site.GATE_Z), Vector3(0.05, 0.12, 9.6), Parts.STEEL)
		for i in 7:
			_box(_detail, Vector3(face - 0.07, level + 0.42, Site.GATE_Z - 4.0 + i * 1.3), Vector3(0.06, 0.5 + 0.2 * float(i % 3), 0.85),
				[Color(0.34, 0.26, 0.15), BLUE_DARK, Color(0.3, 0.13, 0.08)][(i + int(level)) % 3])
	for side: float in [-5.2, 5.2]:
		_box(_frame, Vector3(face - 0.1, 3.8, Site.GATE_Z + side), Vector3(0.2, 5.7, 0.4), PAINT)
	_box(_frame, Vector3(face - 0.1, 6.8, Site.GATE_Z), Vector3(0.2, 0.4, 10.8), PAINT)
	_sign(Vector3(face - 0.16, 8.1, Site.GATE_Z), -PI * 0.5, "ARMAZÉM 02", 0.012, true)
	for z: float in [-4.0, 19.0]:
		_window(Vector3(face, 6.4, z), -PI * 0.5, Vector2(2.4, 1.2))
	_person_door(Vector3(face, 0.0, 20.8), -PI * 0.5)


# Oficina pesada, azul, com dois portões de enrolar (um meio aberto).
func _build_workshop() -> void:
	var center := Vector3(50.0, 0.0, -29.0)
	var size := Vector3(20.0, 7.5, 13.0)
	_shell(center, size, BLUE)
	_box(_frame, center + Vector3.UP * (size.y + 0.18), Vector3(size.x + 0.6, 0.36, size.z + 0.6), ROOF, 0.0, 0.0, true)
	for i in 4:
		_box(_frame, center + Vector3(-7.0 + i * 4.6, size.y + 0.85, 0.0), Vector3(2.6, 1.0, size.z - 2.0), SHEET_DARK, 0.0, 0.0, true)
		_box(_detail, center + Vector3(-7.0 + i * 4.6, size.y + 0.85, size.z * 0.5 - 0.98), Vector3(2.4, 0.7, 0.04), GLASS)
	var face: float = center.z + size.z * 0.5
	_roll_door(Vector3(44.5, 0.0, face), 5.2, 4.8, 0.0)
	_roll_door(Vector3(53.0, 0.0, face), 5.2, 4.8, 0.55)
	_person_door(Vector3(58.2, 0.0, face), 0.0)
	for x: float in [41.5, 48.7, 57.8]:
		_window(Vector3(x, 5.6, face), 0.0, Vector2(1.6, 1.1))
	_sign(Vector3(48.8, 6.7, face + 0.12), 0.0, "OFICINA PESADA", 0.01, true)
	# Chaminé alta atrás, o marco do complexo visto de longe.
	var stack := Vector3(63.0, 0.0, -38.0)
	for i in 8:
		_cylinder(_frame, stack + Vector3.UP * (1.5 + i * 3.0), 1.35 - i * 0.06, 3.0, RED if i % 2 == 1 else CREAM)
	_cylinder(_detail, stack + Vector3.UP * 24.1, 1.05, 0.25, ROOF)
	_box(_detail, stack + Vector3.UP * 24.4, Vector3(0.4, 0.4, 0.4), Parts.FAULT, 1.5)
	_solid(stack + Vector3.UP * 4.0, Vector3(2.6, 8.0, 2.6))
	# Tubulação sobre apoios entre a oficina e o armazém.
	for z: float in [-20.0, -13.5]:
		_box(_frame, Vector3(62.0, 2.6, z), Vector3(0.24, 5.2, 0.24), ROOF)
		_solid(Vector3(62.0, 2.0, z), Vector3(0.3, 4.0, 0.3), 0.0, true)
	for pipe: Array in [[61.6, RED], [62.4, CREAM]]:
		_rod(_frame, Vector3(pipe[0], 5.35, -23.0), Vector3(pipe[0], 5.35, -7.0), 0.28, pipe[1])
	# Empilhadeira parada junto aos portões.
	_forklift(Vector3(39.2, 0.0, -20.5), 0.5)


func _build_silos() -> void:
	for x: float in [28.0, 35.2]:
		var at := Vector3(x, 0.0, -34.0)
		_cylinder(_frame, at + Vector3.UP * 6.2, 2.7, 10.0, CREAM, Vector3.ZERO, 14)
		_cone(_frame, at + Vector3.UP * 12.1, 2.85, 0.3, 1.8, SHEET_DARK)
		_cone(_frame, at + Vector3.UP * 0.8, 0.5, 2.7, 1.6, SHEET_DARK)
		for k in 4:
			var leg: Vector3 = Vector3(2.0, 0.0, 0.0).rotated(Vector3.UP, PI * 0.25 + k * PI * 0.5)
			_box(_frame, at + leg + Vector3.UP * 0.9, Vector3(0.3, 1.8, 0.3), ROOF)
		for y: float in [3.4, 8.8]:
			_cylinder(_detail, at + Vector3.UP * y, 2.76, 0.22, Parts.RUST, Vector3.ZERO, 14)
		for i in 22:
			_box(_detail, at + Vector3(-0.5, 1.4 + i * 0.5, 2.82), Vector3(0.5, 0.06, 0.06), Parts.STEEL)
		for side: float in [-0.75, -0.25]:
			_rod(_detail, at + Vector3(side, 1.2, 2.82), at + Vector3(side, 12.4, 2.82), 0.04, Parts.STEEL)
		_solid(at + Vector3.UP * 4.0, Vector3(4.8, 8.0, 4.8))
	_sign(Vector3(31.6, 4.6, -31.1), 0.0, "SILOS", 0.011, true)
	# Correia inclinada do alto dos silos até a cobertura da oficina.
	_rod(_frame, Vector3(35.2, 12.6, -34.0), Vector3(43.0, 8.6, -30.0), 0.45, PAINT)
	_rod(_frame, Vector3(28.0, 12.9, -34.0), Vector3(35.2, 12.9, -34.0), 0.35, PAINT)


func _build_tanks() -> void:
	var big := Vector3(56.5, 0.0, 35.5)
	_cylinder(_frame, big + Vector3.UP * 3.6, 4.6, 7.2, CREAM, Vector3.ZERO, 16)
	_cone(_frame, big + Vector3.UP * 7.7, 4.7, 0.4, 1.0, SHEET_DARK)
	for y: float in [1.2, 5.6]:
		_cylinder(_detail, big + Vector3.UP * y, 4.66, 0.3, RED, Vector3.ZERO, 16)
	for i in 14:
		_box(_detail, big + Vector3(-4.72, 0.5 + i * 0.5, 0.0), Vector3(0.08, 0.07, 0.6), Parts.STEEL)
	_solid(big + Vector3.UP * 3.6, Vector3(8.2, 7.2, 8.2))
	_sign(big + Vector3(-4.85, 3.4, 0.0), -PI * 0.5, "DIESEL", 0.011, true)
	for z: float in [29.5, 36.0]:
		var at := Vector3(44.5, 1.85, z)
		_cylinder(_frame, at, 1.35, 7.4, Parts.RUST if z < 32.0 else RED, Vector3(0.0, 0.0, PI * 0.5), 12)
		for end: float in [-3.75, 3.75]:
			_cylinder(_detail, at + Vector3(end, 0.0, 0.0), 1.1, 0.18, SHEET_DARK, Vector3(0.0, 0.0, PI * 0.5), 12)
		for x: float in [-2.4, 2.4]:
			_box(_frame, Vector3(at.x + x, 0.4, z), Vector3(0.6, 0.8, 2.4), PAD)
		_solid(at, Vector3(7.8, 3.4, 2.7))
		_rod(_detail, at + Vector3(2.0, 1.3, 0.0), at + Vector3(2.0, 2.2, 0.0), 0.14, Parts.STEEL)
	_rod(_frame, Vector3(46.5, 4.0, 29.5), Vector3(46.5, 4.0, 36.0), 0.16, PAINT)
	_rod(_frame, Vector3(46.5, 4.0, 36.0), Vector3(52.0, 4.0, 35.5), 0.16, PAINT)
	# Linha até o armazém.
	_rod(_frame, Vector3(58.5, 4.6, 31.0), Vector3(58.5, 4.6, 23.0), 0.24, RED)
	_rod(_frame, Vector3(58.5, 7.2, 31.0), Vector3(58.5, 4.5, 31.0), 0.24, RED)
	for z: float in [30.0, 37.5]:
		_bollard(Vector3(39.4, 0.0, z))


# Estoque de contêineres sob o pórtico amarelo, no fundo sul.
func _build_container_yard() -> void:
	var colors: Array[Color] = [RED, BLUE, SHEET_DARK, Color(0.24, 0.4, 0.26)]
	for i in 3:
		_container(Vector3(19.6 + i * 6.3, 0.0, 43.0), PI * 0.5, colors[i], 6.0)
		_solid(Vector3(19.6 + i * 6.3, 1.3, 43.0), Vector3(6.0, 2.6, 2.4))
	for i in 2:
		_container(Vector3(22.6 + i * 6.3, 2.6, 43.0), PI * 0.5, colors[3 - i], 6.0)
	for x: float in [16.2, 36.6]:
		for z: float in [39.8, 45.0]:
			_box(_frame, Vector3(x, 4.6, z), Vector3(0.5, 9.2, 0.5), PAINT, 0.0, 0.0, true)
			_box(_detail, Vector3(x, 0.25, z), Vector3(0.8, 0.5, 1.3), Parts.DARK)
			_solid(Vector3(x, 2.0, z), Vector3(0.6, 4.0, 0.6), 0.0, true)
		_box(_frame, Vector3(x, 8.7, 42.4), Vector3(0.4, 0.4, 5.2), PAINT)
		_rod(_detail, Vector3(x, 5.4, 39.8), Vector3(x, 8.5, 42.4), 0.09, PAINT)
		_rod(_detail, Vector3(x, 5.4, 45.0), Vector3(x, 8.5, 42.4), 0.09, PAINT)
	_box(_frame, Vector3(26.4, 9.3, 42.4), Vector3(21.4, 0.7, 0.7), PAINT, 0.0, 0.0, true)
	_box(_frame, Vector3(31.4, 8.75, 42.4), Vector3(1.4, 0.5, 1.2), ROOF)
	_rod(_detail, Vector3(31.4, 8.6, 42.4), Vector3(31.4, 7.0, 42.4), 0.05, Parts.DARK)
	_container(Vector3(31.4, 4.9, 42.4), PI * 0.5, BLUE, 4.2, 2.0)


# Depósito do outro lado da estrada: contêineres, a caixa d'água alta e tambores.
func _build_west_yard() -> void:
	for slot: Array in [[-20.2, 0.0, RED], [-13.8, 0.0, SHEET_DARK], [-17.0, 2.6, BLUE]]:
		_container(Vector3(slot[0], slot[1], -17.6), PI * 0.5, slot[2], 6.0)
	_solid(Vector3(-17.0, 1.3, -17.6), Vector3(12.4, 2.6, 2.4))
	var tower := Vector3(-18.0, 0.0, -8.0)
	for x: float in [-1.8, 1.8]:
		for z: float in [-1.8, 1.8]:
			_box(_frame, tower + Vector3(x, 4.4, z), Vector3(0.28, 8.8, 0.28), ROOF, 0.0, 0.0, true)
			_solid(tower + Vector3(x, 2.0, z), Vector3(0.34, 4.0, 0.34), 0.0, true)
	for y: float in [3.0, 6.2]:
		for side: float in [-1.8, 1.8]:
			_rod(_detail, tower + Vector3(-1.8, y, side), tower + Vector3(1.8, y + 2.4, side), 0.06, Parts.STEEL)
			_rod(_detail, tower + Vector3(side, y, -1.8), tower + Vector3(side, y + 2.4, 1.8), 0.06, Parts.STEEL)
	_cylinder(_frame, tower + Vector3.UP * 10.4, 2.8, 3.2, Parts.RUST, Vector3.ZERO, 12)
	_cone(_frame, tower + Vector3.UP * 12.5, 3.0, 0.2, 1.0, ROOF)
	_cylinder(_detail, tower + Vector3.UP * 10.4, 2.86, 0.3, CREAM, Vector3.ZERO, 12)


# Pintura do chão: setas dos portões para a carga e as vagas de estacionamento.
func _build_markings() -> void:
	for arrow: Array in [[Vector3(19.0, 0.0, -6.0), 1.15], [Vector3(27.0, 0.0, 1.0), 1.15], [Vector3(19.0, 0.0, 29.0), 2.1],
			[Vector3(27.0, 0.0, 17.5), 2.1], [Vector3(32.0, 0.0, 7.0), PI * 0.5]]:
		_arrow(arrow[0], arrow[1])
	for i in 5:
		_box(_detail, Vector3(18.0 + i * 3.6, 0.014, -17.6), Vector3(0.14, 0.028, 5.0), CREAM)
	_box(_detail, Vector3(25.2, 0.014, -20.1), Vector3(14.6, 0.028, 0.14), CREAM)
	for slab: Array in [[Vector3(50.0, 0.0, -19.5), Vector2(20.0, 6.0)], [Vector3(50.5, 0.0, 33.0), Vector2(22.0, 13.0)],
			[Vector3(26.4, 0.0, 42.4), Vector2(22.0, 5.6)]]:
		_box(_detail, slab[0] + Vector3.UP * 0.008, Vector3(slab[1].x, 0.016, slab[1].y), PAD)


func _build_lights() -> void:
	for at: Vector3 in [Vector3(15.0, 0.0, -19.5), Vector3(15.0, 0.0, 39.0), Vector3(34.0, 0.0, -19.0), Vector3(34.0, 0.0, 24.0),
			Vector3(63.5, 0.0, 26.0), Vector3(-9.0, 0.0, -19.0)]:
		_cylinder(_frame, at + Vector3.UP * 5.5, 0.14, 11.0, Parts.STEEL)
		_box(_detail, at + Vector3.UP * 11.1, Vector3(1.4, 0.4, 0.6), Parts.DARK)
		_box(_detail, at + Vector3(0.0, 10.86, 0.0), Vector3(1.2, 0.1, 0.45), Color(1.0, 0.9, 0.65), 1.1)
		_solid(at + Vector3.UP * 1.8, Vector3(0.34, 3.6, 0.34), 0.0, true)


# ---- Peças que se mexem ou acendem ---------------------------------------------------------------

func _build_zone_guide() -> void:
	var paint: Node3D = _holder("VagaDeCarga")
	_guide = _holder("GuiaDeCarga")
	_guide.visible = false
	var half: Vector2 = Site.LOAD_HALF
	for side: float in [-1.0, 1.0]:
		var along := Site.LOAD_ZONE + Vector3(0.0, 0.032, side * half.y)
		var across := Site.LOAD_ZONE + Vector3(side * half.x, 0.032, 0.0)
		_box(paint, along, Vector3(half.x * 2.0 + 0.24, 0.02, 0.24), PAINT)
		_box(paint, across, Vector3(0.24, 0.02, half.y * 2.0), PAINT)
		_box(_guide, along + Vector3.UP * 0.02, Vector3(half.x * 2.0 + 0.28, 0.02, 0.28), Parts.AMBER, 1.5)
		_box(_guide, across + Vector3.UP * 0.02, Vector3(0.28, 0.02, half.y * 2.0), Parts.AMBER, 1.5)
		for i in 5:
			_box(paint, Site.LOAD_ZONE + Vector3(side * (half.x - 0.65), 0.034, -1.8 + i * 0.9), Vector3(1.0, 0.02, 0.22), PAINT, 0.0, 0.7)
	Parts.bake(paint)
	Parts.bake(_guide)


func _build_crane() -> void:
	_bridge = _holder("Ponte")
	_bridge.position = Vector3(Site.MODULE_REST.x, Site.CRANE_HEIGHT, Site.GATE_Z)
	var span: float = Site.COURT_SOUTH - Site.COURT_NORTH + 5.8
	_box(_bridge, Vector3(0.0, 0.5, 0.0), Vector3(0.55, 0.5, span), PAINT, 0.0, 0.0, true)
	for i in 12:
		_box(_bridge, Vector3(0.0, 0.5, -span * 0.5 + 1.0 + i * 2.0), Vector3(0.58, 0.52, 0.45), Parts.DARK)
	for end: float in [-span * 0.5, span * 0.5]:
		_box(_bridge, Vector3(0.0, 0.34, end), Vector3(1.3, 0.34, 0.5), ROOF)
	Parts.bake(_bridge)
	_trolley = Node3D.new()
	_trolley.name = "Carro"
	_bridge.add_child(_trolley)
	var cart := Node3D.new()
	_trolley.add_child(cart)
	_box(cart, Vector3(0.0, 0.1, 0.0), Vector3(1.1, 0.42, 0.9), ROOF, 0.0, 0.0, true)
	_box(cart, Vector3(0.0, 0.36, 0.0), Vector3(0.5, 0.18, 0.5), Parts.RUST)
	Parts.bake(cart)
	_cable = Parts.box(_trolley, Vector3.ZERO, Vector3(0.09, 1.0, 0.09), Parts.DARK)
	_hook = Node3D.new()
	_trolley.add_child(_hook)
	# Gancho, trave e as quatro correntes até a base do módulo.
	_box(_hook, Vector3(0.0, 0.02, 0.0), Vector3(0.34, 0.34, 0.34), PAINT)
	_box(_hook, Vector3(0.0, -0.22, 0.0), Vector3(1.5, 0.12, 0.14), PAINT)
	for x: float in [-0.7, 0.7]:
		_box(_hook, Vector3(x, -0.22, 0.0), Vector3(0.12, 0.12, 1.1), PAINT)
		for z: float in [-0.5, 0.5]:
			_rod(_hook, Vector3(x, -0.24, z), Vector3(x, 0.1 - HANG, z), 0.03, Parts.STEEL)
	Parts.bake(_hook)
	park_crane()


func _build_module() -> void:
	module = Effects.module_model()
	module.name = "Modulo"
	add_child(module)
	module.position = Site.MODULE_REST
	# Haste com o losango aceso: é o que se procura de longe.
	_beacon = _holder("Sinal")
	var post := Vector3(Site.COURT_BACK - 0.5, Site.DOCK_HEIGHT, Site.MODULE_REST.z - 1.7)
	_box(_beacon, post + Vector3.UP * 1.3, Vector3(0.1, 2.6, 0.1), Parts.STEEL)
	Parts.box(_beacon, post + Vector3.UP * 2.8, Vector3(0.46, 0.46, 0.46), Parts.WATER_LIGHT, 1.6, Vector3(PI * 0.25, 0.0, PI * 0.25))
	Parts.bake(_beacon)


# Colunas de sinalização nos dois pilares da frente: vermelho, âmbar ou verde.
func _build_lamps() -> void:
	var spots: Array[Vector3] = []
	for z: float in [Site.COURT_NORTH - 2.9, Site.COURT_SOUTH + 2.9]:
		spots.append(Vector3(Site.COURT_FRONT + 0.1, 4.6, z))
	spots.append(Vector3(Site.DOCK_X - 0.9, 2.15, Site.COURT_SOUTH - 0.7))
	var colors: Array[Color] = [Parts.FAULT, Parts.AMBER, Parts.READY]
	for i in 3:
		var holder: Node3D = _holder("Luz%d" % i)
		for spot: Vector3 in spots:
			_box(holder, spot, Vector3(0.4, 0.4, 0.4), colors[i], 1.2)
		Parts.bake(holder)
		_lamps.append(holder)


func _build_sound() -> void:
	_motor = _speaker(Sfx.motor(), -13.0)
	_clunk = _speaker(Sfx.plug(), 2.0)


func _speaker(stream: AudioStream, volume: float) -> AudioStreamPlayer3D:
	var node := AudioStreamPlayer3D.new()
	node.stream = stream
	node.bus = &"SFX"
	node.volume_db = volume
	node.unit_size = 10.0
	node.max_distance = 70.0
	add_child(node)
	return node


# Tambores e cones soltos, longe das rotas.
func _build_props() -> void:
	for at: Vector3 in [Vector3(61.5, 0.0, -20.8), Vector3(60.4, 0.0, -20.2), Vector3(61.0, 0.0, -19.2), Vector3(38.0, 0.0, 40.5),
			Vector3(39.1, 0.0, 41.0), Vector3(-21.0, 0.0, -13.5), Vector3(-19.9, 0.0, -13.9), Vector3(-20.3, 0.0, -12.6)]:
		_prop(BARREL, at + Vector3.UP * 0.63)
	for at: Vector3 in [Vector3(16.5, 0.0, -13.8), Vector3(20.0, 0.0, -13.8), Vector3(34.0, 0.0, -3.5), Vector3(34.0, 0.0, 17.5)]:
		_prop(CONE, at + Vector3.UP * 0.47)


func _prop(scene: PackedScene, at: Vector3) -> void:
	var body := scene.instantiate() as Node3D
	body.position = at
	add_child(body)


# ---- Peças ---------------------------------------------------------------------------------------

func _holder(title: String) -> Node3D:
	var node := Node3D.new()
	node.name = title
	add_child(node)
	return node


func _box(holder: Node3D, center: Vector3, size: Vector3, color: Color, glow: float = 0.0, yaw: float = 0.0, shadow: bool = false) -> void:
	Parts.box(holder, center, size, color, glow, Vector3(0.0, yaw, 0.0), shadow)


func _cylinder(holder: Node3D, center: Vector3, radius: float, height: float, color: Color, turn: Vector3 = Vector3.ZERO, sides: int = 10) -> void:
	var node: MeshInstance3D = Parts.visual(Parts.cylinder_mesh(radius, height, color, sides), center, turn)
	if radius > 1.0:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(node)


# Tronco de cone (funis e coberturas dos silos e tanques).
func _cone(holder: Node3D, center: Vector3, bottom: float, top: float, height: float, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 14
	shape.rings = 0
	holder.add_child(Parts.visual(Parts._painted(shape, color, 0.0), center))


# Barra entre dois pontos (tubos, cabos e treliça).
func _rod(holder: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var along: Vector3 = to - from
	var node: MeshInstance3D = Parts.visual(Parts.cylinder_mesh(radius, along.length(), color, 6), (from + to) * 0.5)
	node.basis = Basis(Quaternion(Vector3.UP, along.normalized()))
	holder.add_child(node)


func _solid(center: Vector3, size: Vector3, yaw: float = 0.0, thin: bool = false, friction: float = 1.0) -> void:
	Parts.collider(self, center, size, thin, friction).rotation.y = yaw


# Corpo de um prédio de chapa: paredes, rodapé de concreto, nervuras e o colisor.
func _shell(center: Vector3, size: Vector3, color: Color) -> void:
	_box(_frame, center + Vector3.UP * size.y * 0.5, size, color, 0.0, 0.0, true)
	_box(_frame, center + Vector3.UP * 0.45, Vector3(size.x + 0.16, 0.9, size.z + 0.16), PAD.darkened(0.3))
	var dark: Color = color.darkened(0.18)
	for i in int(size.x / 2.0) + 1:
		var x: float = -size.x * 0.5 + size.x * i / float(int(size.x / 2.0))
		for side: float in [-1.0, 1.0]:
			_box(_detail, center + Vector3(x, size.y * 0.5 + 0.4, side * (size.z * 0.5 + 0.04)), Vector3(0.14, size.y - 0.8, 0.08), dark)
	for i in int(size.z / 2.0) + 1:
		var z: float = -size.z * 0.5 + size.z * i / float(int(size.z / 2.0))
		for side: float in [-1.0, 1.0]:
			_box(_detail, center + Vector3(side * (size.x * 0.5 + 0.04), size.y * 0.5 + 0.4, z), Vector3(0.08, size.y - 0.8, 0.14), dark)
	_solid(center + Vector3.UP * size.y * 0.5, Vector3(size.x + 0.2, size.y, size.z + 0.2))


# Portão de enrolar voltado para +z; "open" levanta a folha e mostra o escuro de dentro.
func _roll_door(foot: Vector3, width: float, height: float, open: float) -> void:
	_box(_detail, foot + Vector3(0.0, height * 0.5, 0.1), Vector3(width, height, 0.06), INSIDE)
	var drop: float = height * (1.0 - open)
	_box(_detail, foot + Vector3(0.0, height - drop * 0.5, 0.16), Vector3(width - 0.1, drop, 0.06), SHEET_DARK)
	for i in int(drop / 0.45):
		_box(_detail, foot + Vector3(0.0, height - 0.3 - i * 0.45, 0.2), Vector3(width - 0.1, 0.05, 0.04), Parts.STEEL)
	for side: float in [-1.0, 1.0]:
		for i in 11:
			_box(_detail, foot + Vector3(side * (width * 0.5 + 0.18), 0.23 + i * 0.45, 0.14), Vector3(0.3, 0.45, 0.14),
				PAINT if i % 2 == 0 else Parts.DARK)
	_box(_detail, foot + Vector3(0.0, height + 0.18, 0.16), Vector3(width + 0.7, 0.36, 0.2), ROOF)


func _person_door(foot: Vector3, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, foot + out * Vector3(0, 1.15, 0.12), Vector3(1.2, 2.3, 0.06), ROOF, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0, 1.1, 0.16), Vector3(1.0, 2.15, 0.05), Parts.RUST, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0.32, 1.05, 0.2), Vector3(0.08, 0.2, 0.05), CREAM, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0, 2.5, 0.45), Vector3(1.6, 0.1, 0.7), ROOF, 0.0, yaw)


func _window(center: Vector3, yaw: float, size: Vector2) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.1), Vector3(size.x + 0.18, size.y + 0.18, 0.07), ROOF, 0.0, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.145), Vector3(size.x, size.y, 0.03), GLASS, 0.0, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.17), Vector3(0.07, size.y, 0.03), ROOF, 0.0, yaw)


# Contêiner com as nervuras da chapa; "foot" é o centro da base.
func _container(foot: Vector3, yaw: float, color: Color, length: float, height: float = 2.6) -> void:
	var out := Basis(Vector3.UP, yaw)
	var middle: Vector3 = foot + Vector3.UP * height * 0.5
	_box(_frame, middle, Vector3(2.36, height - 0.06, length), color, 0.0, yaw, true)
	var ribs: int = int(length / 0.6)
	for side: float in [-1.0, 1.0]:
		for i in ribs:
			_box(_detail, middle + out * Vector3(side * 1.2, 0.0, -length * 0.5 + (i + 0.5) * length / ribs),
				Vector3(0.07, height - 0.4, 0.18), color.darkened(0.2), 0.0, yaw)
		for y: float in [-height * 0.5 + 0.1, height * 0.5 - 0.1]:
			_box(_detail, middle + out * Vector3(side * 1.19, y, 0.0), Vector3(0.1, 0.18, length), Parts.DARK, 0.0, yaw)
	for x: float in [-0.35, 0.35]:
		_box(_detail, middle + out * Vector3(x, 0.0, length * 0.5 + 0.02), Vector3(0.06, height - 0.3, 0.05), Parts.STEEL, 0.0, yaw)


# Faixas amarelas e pretas num pilar.
func _stripes(foot: Vector3, width: float, count: int) -> void:
	for i in count:
		_box(_detail, foot + Vector3.UP * (0.22 + i * 0.44), Vector3(width, 0.44, width), PAINT if i % 2 == 0 else Parts.DARK)


func _bollard(at: Vector3) -> void:
	_stripes(at, 0.34, 3)
	_solid(at + Vector3.UP * 0.66, Vector3(0.36, 1.32, 0.36), 0.0, true)


func _fence(from: Vector3, to: Vector3) -> void:
	var along: Vector3 = to - from
	var length: float = along.length()
	var count: int = maxi(1, ceili(length / 2.6))
	var yaw: float = atan2(along.x, along.z)
	for i in count + 1:
		_box(_detail, from + along * (float(i) / count) + Vector3.UP * 0.9, Vector3(0.12, 1.8, 0.12), Parts.STEEL, 0.0, yaw)
	for y: float in [0.45, 1.05, 1.65]:
		_box(_detail, from + along * 0.5 + Vector3.UP * y, Vector3(0.05, 0.07, length), Parts.STEEL, 0.0, yaw)
	_solid(from + along * 0.5 + Vector3.UP * 0.9, Vector3(0.2, 1.8, length), yaw, true, 0.05)


func _forklift(at: Vector3, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_frame, at + out * Vector3(0, 0.75, 0.2), Vector3(1.4, 0.8, 2.0), PAINT, 0.0, yaw, true)
	_box(_detail, at + out * Vector3(0, 1.35, 0.9), Vector3(1.3, 0.5, 0.6), Parts.DARK, 0.0, yaw)
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.45, 0.85]:
			_cylinder(_detail, at + out * Vector3(x * 1.2, 0.4, z), 0.4, 0.3, Parts.DARK, Vector3(0.0, yaw, PI * 0.5))
		_box(_detail, at + out * Vector3(x, 1.85, 0.5), Vector3(0.08, 1.4, 0.08), Parts.STEEL, 0.0, yaw)
		_box(_frame, at + out * Vector3(x * 0.8, 1.5, -0.95), Vector3(0.14, 2.8, 0.14), ROOF, 0.0, yaw)
		_box(_detail, at + out * Vector3(x * 0.5, 0.18, -1.6), Vector3(0.14, 0.1, 1.3), Parts.STEEL, 0.0, yaw)
	_box(_detail, at + out * Vector3(0, 2.55, 0.3), Vector3(1.4, 0.1, 1.3), Parts.DARK, 0.0, yaw)
	_solid(at + Vector3.UP * 1.0, Vector3(1.6, 2.0, 2.4), yaw)


func _arrow(at: Vector3, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, at + out * Vector3(0, 0.016, -0.4), Vector3(0.45, 0.03, 2.2), PAINT, 0.0, yaw)
	for side: float in [-1.0, 1.0]:
		_box(_detail, at + out * Vector3(side * 0.48, 0.018, 0.62), Vector3(0.4, 0.03, 1.5), PAINT, 0.0, yaw - side * 0.72)


func _sign(center: Vector3, yaw: float, text: String, pixel: float, board: bool) -> void:
	var out := Basis(Vector3.UP, yaw)
	if board:
		var size := Vector3(text.length() * 96.0 * pixel * 0.5 + 0.4, 96.0 * pixel * 1.2 + 0.18, 0.08)
		_box(_detail, center - out * Vector3(0, 0, 0.05), size, PAINT, 0.0, yaw)
		_box(_detail, center - out * Vector3(0, 0, 0.03), size - Vector3(0.1, 0.1, 0.02), Color(0.1, 0.11, 0.12), 0.0, yaw)
	var label := Label3D.new()
	label.text = text
	label.font = ArcadeUi.STRONG
	label.font_size = 96
	label.outline_size = 0
	label.pixel_size = pixel
	label.modulate = Color(0.96, 0.93, 0.82)
	label.double_sided = false
	label.position = center + out * Vector3(0, 0, 0.03)
	label.rotation.y = yaw
	label.visibility_range_end = 160.0
	add_child(label)
