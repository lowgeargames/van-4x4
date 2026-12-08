extends "res://scripts/site_builder.gd"
## Captação da serra (WP-12D), montada sobre a cena antiga (só o ponto de serviço fica): casa de bombas,
## reservatórios, filtragem, bombas externas, tubulação até a tomada d'água e a estação de manutenção
## sob o pórtico. Parada, mostra luzes vermelhas e painéis em falha; em operação, bombas giram, a água
## corre pelos tubos e enche o tanque. Geometria fundida; só o que se mexe ou acende fica em nós próprios.

## O que muda de um lado para o outro quando a água volta.
signal started

const Site = preload("res://scripts/serra_intake_site.gd")
const Effects = preload("res://scripts/plantao_effects.gd")
const Sfx = preload("res://audio/repeater_sfx.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const VanController = preload("res://scripts/van_controller.gd")
const BARREL = preload("res://scenes/physics_barrel.tscn")
const CONE = preload("res://scenes/physics_cone.tscn")

const WALL := Color(0.66, 0.63, 0.55)
const CONCRETE := Color(0.5, 0.49, 0.45)
const PIPE := Color(0.13, 0.36, 0.55)
const PIPE_LIGHT := Color(0.22, 0.5, 0.68)
const TANK := Color(0.52, 0.6, 0.64)
const RED := Color(0.62, 0.15, 0.1)
const WATER := Color(0.12, 0.42, 0.55)

## Do ponto de içamento (a trave do gancho) até a base do módulo pendurado.
const HANG: float = 1.35
const PARK_HOOK: float = 4.4
## Freio de batente junto ao conjunto de bombeamento (mesma ideia do pátio de carga).
const CUSHION_RATE: float = 3.5
const CUSHION_BRAKE: float = 90.0
const CUSHION_BACK: float = 0.6
const VAN_HALF := Vector2(1.1, 2.3)
## Onde ficam as três bombas externas.
const PUMPS := [Vector3(7.0, 0.0, -18.0), Vector3(11.0, 0.0, -18.0), Vector3(15.0, 0.0, -18.0)]
const BASIN := Vector3(5.8, 0.0, -22.3)

## Módulo instalado no berço (escondido até a manutenção).
var module: Node3D
## Abastecimento funcionando.
var operating: bool = false
var van: VanController

var _guide: Node3D
var _beacon: Node3D
var _bridge: Node3D
var _trolley: Node3D
var _cable: MeshInstance3D
var _hook: Node3D
var _lamps: Array[Node3D] = []
var _panels_off: Node3D
var _panels_on: Node3D
var _confirm: Node3D
var _spinners: Array[Node3D] = []
var _flows: Array[Dictionary] = []
var _basin_water: Node3D
var _clock: float = 0.0
var _motor: AudioStreamPlayer3D
var _clunk: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _start: AudioStreamPlayer3D
var _chime: AudioStreamPlayer3D
var _hush_db: float = 0.0


func _ready() -> void:
	_strip(Site.BAY)
	_frame = _holder("Estrutura")
	_detail = _holder("Detalhes")
	_build_station()
	_build_pump_house()
	_build_water_tower()
	_build_filters()
	_build_pumps()
	_build_pipes()
	_build_water_intake()
	_build_reservoirs()
	_build_portal()
	_build_control_room()
	_build_yard()
	Parts.bake(_frame)
	Parts.bake(_detail)
	_build_guide()
	_build_gantry()
	_build_module()
	_build_states()
	_build_sound()
	_build_props()
	set_process(false)
	set_state(0)


# ---- Estados e animação --------------------------------------------------------------------------

## 0 parada (vermelho), 1 em manutenção (âmbar), 2 pronta (verde).
func set_state(state: int) -> void:
	for i in _lamps.size():
		_lamps[i].visible = i == state


func set_guide(active: bool) -> void:
	_guide.visible = active


## O losango sobre o berço some quando a instalação começa.
func hide_beacon() -> void:
	_beacon.hide()


func has_module() -> bool:
	return module.visible


## Módulo encaixado: acende o indicador do berço e deixa a estação à espera da pressão.
func confirm_module() -> void:
	_confirm.show()
	set_state(1)


## Onde o módulo assenta.
func socket() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Site.SOCKET)


func set_crane(x: float, z: float, hook_y: float) -> void:
	_bridge.position.z = z
	_trolley.position.x = x - _bridge.position.x
	var length: float = maxf(0.1, Site.RAIL_HEIGHT - hook_y)
	_cable.position = Vector3(0.0, -length * 0.5, 0.0)
	_cable.scale.y = length
	_hook.position = Vector3(0.0, -length, 0.0)


func park_crane() -> void:
	set_crane(Site.SOCKET.x, Site.GANTRY_NORTH + 0.6, PARK_HOOK)
	run_motor(false)


func run_motor(running: bool) -> void:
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


## Pressão estabilizada: o toque de confirmação junto ao manômetro.
func play_confirm() -> void:
	_chime.play()


## Recua o zumbido das bombas e os avisos em "db" abaixo do normal (o encerramento).
func hush(db: float) -> void:
	for player: AudioStreamPlayer3D in [_hum, _start, _chime]:
		player.volume_db += db - _hush_db
	_hush_db = db


## Liga as instalações. "silent": sem o som de partida (cena pulada).
func operate(silent: bool = false) -> void:
	if operating:
		return
	operating = true
	set_state(2)
	_panels_off.hide()
	_panels_on.show()
	for flow: Dictionary in _flows:
		(flow.node as Node3D).show()
	_basin_water.show()
	_hum.play()
	set_process(true)
	if silent:
		_basin_water.position.y = 0.0
	else:
		_start.play()
		_basin_water.position.y = -0.4
		create_tween().tween_property(_basin_water, "position:y", 0.0, 2.0)
	started.emit()


# Só roda com o abastecimento ligado: eixos girando e a água correndo pelos tubos.
func _process(delta: float) -> void:
	_clock += delta
	for spinner: Node3D in _spinners:
		spinner.rotate_object_local(Vector3.UP, delta * 7.0)
	for flow: Dictionary in _flows:
		var ratio: float = fposmod(_clock * float(flow.speed) + float(flow.offset), 1.0)
		(flow.node as Node3D).position = (flow.from as Vector3).lerp(flow.to, ratio)


# Acelerando sem parar contra o conjunto, a física faria a van subir por ele: o batente corta a chegada.
func _physics_process(delta: float) -> void:
	if van == null or van.freeze or van.is_reset_pending() or van.global_basis.y.y < 0.6:
		return
	var local: Vector3 = van.global_position - global_position
	if local.x < Site.SOCKET.x - 4.6 or local.x > Site.SOCKET.x + 4.6 or local.y > 2.5 or local.z < Site.SKID_FRONT or local.z > Site.BAY.z:
		return
	var forward: Vector3 = -van.global_basis.z
	var reach: float = absf(forward.z) * VAN_HALF.y + absf(forward.x) * VAN_HALF.x
	var into: float = -van.linear_velocity.z
	var allowed: float = maxf(-CUSHION_BACK, (local.z - Site.SKID_FRONT - reach) * CUSHION_RATE)
	if into > allowed:
		van.apply_central_force(Vector3.BACK * minf((into - allowed) / delta, CUSHION_BRAKE) * van.mass)


# ---- Estação de manutenção -----------------------------------------------------------------------

# Conjunto de bombeamento com o berço do módulo no meio, motores nas pontas e o painel.
func _build_station() -> void:
	var skid := Vector3(Site.SOCKET.x, 0.0, Site.SOCKET.z)
	var size: Vector3 = Site.SKID_SIZE
	_box(_frame, skid + Vector3.UP * size.y * 0.5, size, CONCRETE, 0.0, 0.0, true)
	_box(_detail, skid + Vector3(0.0, size.y - 0.06, 0.0), Vector3(size.x + 0.1, 0.14, size.z + 0.1), Parts.STEEL)
	for i in 12:
		_box(_detail, skid + Vector3(-2.75 + i * 0.5, 0.84, size.z * 0.5 + 0.015), Vector3(0.5, 0.2, 0.03),
			PAINT if i % 2 == 0 else Parts.DARK)
	_named_collider("Col_BombaPrincipal", skid + Vector3.UP * size.y * 0.5, size)
	# Berço: dois trilhos amarelos e os batentes.
	for z: float in [-0.62, 0.62]:
		_box(_detail, Site.SOCKET + Vector3(0.0, -0.02, z), Vector3(1.8, 0.08, 0.14), PAINT, 0.25)
	for x: float in [-0.92, 0.92]:
		_box(_detail, Site.SOCKET + Vector3(x, 0.05, 0.0), Vector3(0.12, 0.2, 1.4), PAINT)
	# Motor a oeste e voluta a leste, com os flanges que chegam ao berço.
	_cylinder(_frame, skid + Vector3(-2.1, 1.65, -0.2), 0.55, 1.5, PAINT, Vector3(0.0, 0.0, PI * 0.5), 12)
	for i in 4:
		_cylinder(_detail, skid + Vector3(-2.55 + i * 0.3, 1.65, -0.2), 0.6, 0.07, Parts.DARK, Vector3(0.0, 0.0, PI * 0.5), 12)
	_cylinder(_frame, skid + Vector3(2.0, 1.7, -0.45), 0.62, 0.7, PIPE_LIGHT, Vector3(PI * 0.5, 0.0, 0.0), 12)
	for side: float in [-1.0, 1.0]:
		_rod(_frame, Site.SOCKET + Vector3(side * 0.92, 0.35, -0.2), Site.SOCKET + Vector3(side * 1.45, 0.52, -0.2), 0.2, PIPE, 10)
	# Mostradores redondos sobre a tubulação do conjunto.
	for x: float in [-1.3, 1.35]:
		_rod(_detail, skid + Vector3(x, 1.15, 0.7), skid + Vector3(x, 1.75, 0.7), 0.05, Parts.STEEL)
		_cylinder(_detail, skid + Vector3(x, 1.9, 0.74), 0.22, 0.1, Parts.DARK, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cylinder(_detail, skid + Vector3(x, 1.9, 0.8), 0.17, 0.03, CREAM, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_box(_detail, skid + Vector3(x, 1.94, 0.825), Vector3(0.03, 0.13, 0.01), RED)
	# Painel de comando na ponta leste, com a placa do conjunto acima do berço.
	var cabinet := skid + Vector3(2.55, 1.1, 0.35)
	_box(_frame, cabinet + Vector3.UP * 0.75, Vector3(0.8, 1.5, 0.55), PAINT, 0.0, 0.0, true)
	_box(_detail, cabinet + Vector3(0.0, 1.0, 0.285), Vector3(0.62, 0.5, 0.02), Parts.DARK)
	_box(_detail, skid + Vector3(0.0, 1.55, -1.28), Vector3(0.1, 1.0, 0.1), Parts.STEEL)
	_sign(skid + Vector3(0.0, 2.5, -1.25), 0.0, "MÓDULO · LINHA PRINCIPAL", 0.0042, true)
	# Piso de concreto e pintura da vaga.
	_box(_detail, Vector3(-8.0, 0.008, -14.0), Vector3(15.0, 0.016, 18.0), CONCRETE.lightened(0.06))
	var half: Vector2 = Site.BAY_HALF
	for side: float in [-1.0, 1.0]:
		_box(_detail, Site.BAY + Vector3(0.0, 0.026, side * half.y), Vector3(half.x * 2.0 + 0.24, 0.02, 0.24), PAINT)
		_box(_detail, Site.BAY + Vector3(side * half.x, 0.026, 0.0), Vector3(0.24, 0.02, half.y * 2.0), PAINT)
		for i in 7:
			_box(_detail, Site.BAY + Vector3(side * (half.x + 0.75), 0.024, -3.6 + i * 1.2), Vector3(0.9, 0.018, 0.32), PAINT, 0.0, 0.75)
	for i in 14:
		_box(_detail, Vector3(Site.SOCKET.x - 3.25 + i * 0.5, 0.03, Site.SKID_FRONT + 0.1), Vector3(0.5, 0.022, 0.4),
			PAINT if i % 2 == 0 else Parts.DARK)
	_floor_text(Site.BAY + Vector3(0.0, 0.05, half.y - 0.8), "MANUTENÇÃO", 0.011)
	_arrow(Vector3(Site.BAY.x, 0.0, -3.4), 0.0)


func _floor_text(at: Vector3, text: String, pixel: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = ArcadeUi.STRONG
	label.font_size = 96
	label.pixel_size = pixel
	label.outline_size = 0
	label.modulate = PAINT
	label.position = at
	label.rotation.x = -PI * 0.5
	label.visibility_range_end = 90.0
	add_child(label)


# ---- Prédios e equipamentos ----------------------------------------------------------------------

func _build_pump_house() -> void:
	var center := Vector3(-24.0, 0.0, -31.0)
	var size := Vector3(24.0, 8.5, 11.0)
	var face: float = center.z + size.z * 0.5
	_box(_frame, center + Vector3.UP * size.y * 0.5, size, WALL, 0.0, 0.0, true)
	_box(_frame, center + Vector3.UP * 0.6, Vector3(size.x + 0.2, 1.2, size.z + 0.2), CONCRETE.darkened(0.2))
	_box(_frame, center + Vector3.UP * (size.y - 1.0), Vector3(size.x + 0.14, 0.5, size.z + 0.14), PIPE)
	_box(_frame, center + Vector3.UP * (size.y + 0.25), Vector3(size.x + 0.7, 0.5, size.z + 0.7), ROOF, 0.0, 0.0, true)
	# Pilastras de concreto na fachada.
	for i in 6:
		_box(_detail, Vector3(center.x - size.x * 0.5 + 0.3 + i * (size.x - 0.6) / 5.0, size.y * 0.5, face + 0.12),
			Vector3(0.5, size.y, 0.24), CONCRETE)
	_solid(center + Vector3.UP * size.y * 0.5, Vector3(size.x + 0.3, size.y, size.z + 0.3))
	_roll_door(Vector3(-31.2, 0.0, face), 3.6, 3.8, 0.0)
	_roll_door(Vector3(-16.8, 0.0, face), 3.6, 3.8, 0.4)
	_person_door(Vector3(-24.0, 0.0, face), 0.0)
	for x: float in [-33.6, -28.8, -26.4, -21.6, -19.2, -14.4]:
		_window(Vector3(x, 5.6, face), 0.0, Vector2(1.3, 1.7))
	_sign(Vector3(-24.0, 4.0, face + 0.3), 0.0, "CASA DE BOMBAS PRINCIPAL", 0.0068, true)
	_sign(Vector3(-24.0, 9.6, face + 0.35), 0.0, "CAPTAÇÃO DA SERRA", 0.0135, true)
	# Respiros e a chaminé de ventilação no telhado.
	for i in 3:
		var at := Vector3(-31.0 + i * 7.0, size.y + 0.5, center.z - 1.0)
		_box(_frame, at + Vector3.UP * 0.6, Vector3(2.4, 1.2, 2.4), SHEET_DARK, 0.0, 0.0, true)
		_cylinder(_detail, at + Vector3.UP * 1.45, 0.9, 0.5, Parts.STEEL)
	_cylinder(_frame, Vector3(-35.0, size.y + 2.4, -34.0), 0.55, 4.4, PIPE)


# Caixa d'água elevada: o marco da captação visto de longe.
func _build_water_tower() -> void:
	var tower := Vector3(-3.0, 0.0, -35.0)
	for x: float in [-2.2, 2.2]:
		for z: float in [-2.2, 2.2]:
			_box(_frame, tower + Vector3(x, 5.8, z), Vector3(0.3, 11.6, 0.3), ROOF, 0.0, 0.0, true)
			_solid(tower + Vector3(x, 2.0, z), Vector3(0.36, 4.0, 0.36), 0.0, true)
	for y: float in [2.6, 6.8]:
		for side: float in [-2.2, 2.2]:
			_rod(_detail, tower + Vector3(-2.2, y, side), tower + Vector3(2.2, y + 3.2, side), 0.07, Parts.STEEL)
			_rod(_detail, tower + Vector3(side, y, -2.2), tower + Vector3(side, y + 3.2, 2.2), 0.07, Parts.STEEL)
	_cone(_frame, tower + Vector3.UP * 12.2, 1.2, 3.4, 1.4, TANK.darkened(0.15))
	_cylinder(_frame, tower + Vector3.UP * 14.9, 3.4, 4.0, TANK, Vector3.ZERO, 14)
	_cylinder(_detail, tower + Vector3.UP * 14.9, 3.46, 0.9, PIPE, Vector3.ZERO, 14)
	_cone(_frame, tower + Vector3.UP * 17.5, 3.6, 0.3, 1.2, ROOF)
	_cylinder(_frame, tower + Vector3.UP * 5.8, 0.35, 11.6, PIPE)
	_sign(tower + Vector3(0.0, 14.9, 3.55), 0.0, "ÁGUA", 0.014, false)


# Três filtros em linha, com a passarela na frente e a escada.
func _build_filters() -> void:
	for i in 3:
		var at := Vector3(6.0 + i * 4.0, 0.0, -31.0)
		_cylinder(_frame, at + Vector3.UP * 3.1, 1.75, 5.0, TANK, Vector3.ZERO, 14)
		_cone(_frame, at + Vector3.UP * 6.0, 1.8, 0.35, 0.8, PIPE)
		_cylinder(_detail, at + Vector3.UP * 0.35, 1.95, 0.7, CONCRETE, Vector3.ZERO, 14)
		for y: float in [1.6, 4.6]:
			_cylinder(_detail, at + Vector3.UP * y, 1.82, 0.16, Parts.STEEL, Vector3.ZERO, 14)
		_cylinder(_detail, at + Vector3(0.0, 2.6, 1.78), 0.32, 0.14, Parts.DARK, Vector3(PI * 0.5, 0.0, 0.0))
		_solid_round(at + Vector3.UP * 3.0, 1.8, 6.0)
		_valve(at + Vector3(0.0, 1.15, 2.05))
	_rod(_frame, Vector3(6.0, 6.7, -31.0), Vector3(14.0, 6.7, -31.0), 0.3, PIPE, 10)
	for x: float in [6.0, 10.0, 14.0]:
		_rod(_frame, Vector3(x, 6.2, -31.0), Vector3(x, 6.7, -31.0), 0.3, PIPE, 10)
	_catwalk(Vector3(4.4, 3.4, -28.8), Vector3(15.6, 3.4, -28.8))
	_ladder(Vector3(4.2, 0.0, -28.8), 3.6, -PI * 0.5)
	_sign(Vector3(10.0, 4.7, -28.9), 0.0, "FILTRAGEM", 0.0095, true)


# Três bombas externas sobre blocos, ligadas ao coletor.
func _build_pumps() -> void:
	for at: Vector3 in PUMPS:
		_box(_frame, at + Vector3.UP * 0.3, Vector3(2.0, 0.6, 3.4), CONCRETE, 0.0, 0.0, true)
		_cylinder(_frame, at + Vector3(0.0, 1.25, 0.6), 0.55, 1.5, PAINT, Vector3(PI * 0.5, 0.0, 0.0), 12)
		for i in 4:
			_cylinder(_detail, at + Vector3(0.0, 1.25, 0.15 + i * 0.3), 0.6, 0.07, Parts.DARK, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_cylinder(_frame, at + Vector3(0.0, 1.35, -0.9), 0.78, 0.55, PIPE_LIGHT, Vector3(PI * 0.5, 0.0, 0.0), 12)
		_rod(_frame, at + Vector3(0.0, 1.35, -1.2), at + Vector3(0.0, 1.35, -3.0), 0.32, PIPE, 10)
		_rod(_frame, at + Vector3(0.0, 1.35, -7.0), at + Vector3(0.0, 1.35, -3.0), 0.32, PIPE, 10)
		_box(_detail, at + Vector3(0.0, 0.62, -0.1), Vector3(0.5, 0.12, 0.5), Parts.STEEL)
		_solid(at + Vector3.UP * 0.95, Vector3(2.0, 1.9, 3.4))
		_spinners.append(_rotor(at + Vector3(0.0, 1.25, 1.45), 0.4))
	_sign(Vector3(11.0, 2.9, -19.6), 0.0, "BOMBAS 1 · 2 · 3", 0.0068, true)
	# Tanque de decantação onde a saída de água cai.
	for side: float in [-1.0, 1.0]:
		_box(_frame, BASIN + Vector3(side * 2.2, 0.35, 0.0), Vector3(0.35, 0.7, 3.2), CONCRETE, 0.0, 0.0, true)
		_box(_frame, BASIN + Vector3(0.0, 0.35, side * 1.45), Vector3(4.1, 0.7, 0.35), CONCRETE, 0.0, 0.0, true)
	_box(_detail, BASIN + Vector3.UP * 0.05, Vector3(4.1, 0.1, 2.6), Parts.DARK)
	_solid(BASIN + Vector3.UP * 0.4, Vector3(4.8, 0.8, 3.3), 0.0, true, 0.05)


# Tubulação grossa entre os equipamentos; em operação, marcas claras mostram a água correndo.
func _build_pipes() -> void:
	# Do conjunto à casa de bombas e aos filtros.
	_pipe_run([Vector3(-10.0, 0.75, -20.8), Vector3(-10.0, 0.75, -28.0), Vector3(-12.0, 0.75, -28.0)], 0.42)
	_pipe_run([Vector3(-6.0, 0.75, -20.8), Vector3(-6.0, 0.75, -27.0), Vector3(1.5, 0.75, -27.0), Vector3(1.5, 0.75, -31.0),
		Vector3(4.4, 0.75, -31.0)], 0.42)
	# Coletor das bombas e a descida até a tomada d'água (a água sobe por ela).
	_pipe_run([Vector3(16.0, 1.35, -25.0), Vector3(5.0, 1.35, -25.0)], 0.45)
	var down: Array = Site.INTAKE_PIPE.duplicate()
	down.reverse()
	down[down.size() - 1] = Vector3(16.0, 1.35, -25.0)
	_pipe_run(down, 0.55)
	_solid(Vector3(18.0, 1.0, -27.5), Vector3(1.4, 2.0, 6.4), -0.67, false, 0.05)
	_solid(Vector3(23.0, 0.6, -30.8), Vector3(6.4, 2.4, 1.4), 0.24, false, 0.05)
	# Linha do manômetro, rente ao chão.
	_rod(_detail, Vector3(-4.9, 0.35, -20.2), Vector3(0.8, 0.35, -18.75), 0.12, PIPE_LIGHT)
	_valve(Vector3(20.0, 1.55, -30.0))
	_valve(Vector3(1.5, 1.4, -29.0))
	_valve(Vector3(-10.0, 1.4, -24.5))


func _pipe_run(points: Array, radius: float) -> void:
	for i in points.size() - 1:
		var from: Vector3 = points[i]
		var to: Vector3 = points[i + 1]
		_rod(_frame, from, to, radius, PIPE, 10)
		_rod(_detail, from, from.lerp(to, 0.24 / maxf(from.distance_to(to), 0.3)), radius + 0.09, Parts.STEEL, 10)
		var middle: Vector3 = (from + to) * 0.5
		_box(_detail, middle + Vector3.DOWN * (radius + 0.55), Vector3(0.3, 1.0, 0.3), CONCRETE)
		var length: float = from.distance_to(to)
		for k in int(length / 2.2):
			var mark := Node3D.new()
			add_child(mark)
			Parts.box(mark, Vector3.UP * (radius + 0.05), Vector3(0.22, 0.12, 0.22), Parts.WATER_LIGHT, 1.3)
			mark.hide()
			_flows.append({"node": mark, "from": from, "to": to, "speed": 2.4 / length, "offset": k / float(int(length / 2.2))})


# Torre de tomada d'água dentro do reservatório, com a grade e a passarela até a margem.
func _build_water_intake() -> void:
	var at := Vector3(46.6, 0.0, -33.0)
	_box(_frame, at + Vector3(0.0, -7.6, 0.0), Vector3(4.2, 5.6, 4.6), CONCRETE, 0.0, 0.0, true)
	_box(_frame, at + Vector3(0.0, -4.65, 0.0), Vector3(4.8, 0.3, 5.2), ROOF, 0.0, 0.0, true)
	for i in 8:
		_box(_detail, at + Vector3(2.16, -6.9, -1.75 + i * 0.5), Vector3(0.08, 2.4, 0.1), Parts.DARK)
	for z: float in [-2.4, 2.4]:
		_box(_detail, at + Vector3(0.0, -3.5, z), Vector3(4.6, 0.1, 0.08), PAINT)
		for i in 4:
			_box(_detail, at + Vector3(-2.2 + i * 1.46, -4.0, z), Vector3(0.1, 1.1, 0.1), PAINT)
	_box(_frame, at + Vector3(-0.4, -3.4, 0.0), Vector3(1.8, 2.2, 1.9), PAINT, 0.0, 0.0, true)
	_box(_frame, at + Vector3(-0.4, -2.15, 0.0), Vector3(2.2, 0.3, 2.3), ROOF)
	_valve(at + Vector3(1.3, -3.9, 1.2))
	_catwalk(Vector3(36.5, -4.4, -35.6), Vector3(44.4, -4.4, -35.6))
	_solid(at + Vector3(0.0, -6.8, 0.0), Vector3(4.8, 4.6, 5.2))
	_sign(at + Vector3(-1.42, -3.2, 0.0), -PI * 0.5, "TOMADA D'ÁGUA", 0.0042, true)


# Dois reservatórios cilíndricos grandes a oeste, um de cada lado da estrada.
func _build_reservoirs() -> void:
	var specs: Array = [[Vector3(-40.0, 0.0, -14.0), 7.0, 9.0, "RESERVATÓRIO 1"], [Vector3(-38.0, 0.0, 22.0), 6.2, 7.2, "RESERVATÓRIO 2"]]
	for spec: Array in specs:
		var at: Vector3 = spec[0]
		var radius: float = spec[1]
		var height: float = spec[2]
		_cylinder(_frame, at + Vector3.UP * height * 0.5, radius, height, TANK, Vector3.ZERO, 20)
		_cylinder(_detail, at + Vector3.UP * 0.4, radius + 0.25, 0.8, CONCRETE, Vector3.ZERO, 20)
		_cylinder(_detail, at + Vector3.UP * (height * 0.62), radius + 0.06, 1.1, PIPE, Vector3.ZERO, 20)
		_cone(_frame, at + Vector3.UP * (height + 0.6), radius + 0.15, 0.5, 1.2, SHEET_DARK)
		# Passarela em volta do topo.
		for i in 20:
			var angle: float = TAU * i / 20.0
			var out := Vector3(sin(angle), 0.0, cos(angle))
			var chord: float = TAU * (radius + 0.55) / 20.0
			_box(_detail, at + out * (radius + 0.5) + Vector3.UP * (height - 0.2), Vector3(chord + 0.1, 0.12, 1.0), ROOF, 0.0, angle)
			_box(_detail, at + out * (radius + 0.95) + Vector3.UP * (height + 0.9), Vector3(chord + 0.1, 0.08, 0.08), PAINT, 0.0, angle)
			_box(_detail, at + out * (radius + 0.95) + Vector3.UP * (height + 0.35), Vector3(0.09, 1.1, 0.09), PAINT, 0.0, angle)
		_ladder(at + Vector3(radius + 0.2, 0.0, 0.0), height, PI * 0.5)
		_solid_round(at + Vector3.UP * height * 0.5, radius + 0.2, height)
		_sign(at + Vector3(radius + 0.35, 3.2, 1.6 if at.z < 0.0 else -1.6), PI * 0.5, spec[3], 0.0078, true)


# Os tubos que ligam os dois reservatórios passam por cima da estrada de oeste, num pórtico.
func _build_portal() -> void:
	for z: float in [-5.0, 13.0]:
		_box(_frame, Vector3(-30.0, 3.3, z), Vector3(0.5, 6.6, 0.5), ROOF, 0.0, 0.0, true)
		_stripes(Vector3(-30.0, 0.0, z), 0.64, 5)
		_solid(Vector3(-30.0, 2.0, z), Vector3(0.66, 4.0, 0.66), 0.0, true)
	_box(_frame, Vector3(-30.0, 6.1, 4.0), Vector3(0.4, 0.3, 18.4), ROOF)
	for x: float in [-30.45, -29.55]:
		_rod(_frame, Vector3(x, 6.65, -8.5), Vector3(x, 6.65, 16.5), 0.4, PIPE, 10)
		_rod(_frame, Vector3(x, 6.65, -8.5), Vector3(-35.5, 6.65, -11.5), 0.4, PIPE, 10)
		_rod(_frame, Vector3(x, 6.65, 16.5), Vector3(-34.5, 6.65, 18.8), 0.4, PIPE, 10)
	_sign(Vector3(-30.95, 7.8, 4.0), -PI * 0.5, "CAPTAÇÃO DA SERRA", 0.01, true)
	_sign(Vector3(-29.05, 7.8, 4.0), PI * 0.5, "SAÍDA", 0.01, true)


func _build_control_room() -> void:
	var center := Vector3(-16.0, 0.0, 26.0)
	var face: float = center.z - 2.5
	_shell(center, Vector3(8.0, 3.6, 5.0), WALL)
	_box(_frame, center + Vector3.UP * 3.8, Vector3(8.6, 0.4, 5.6), PIPE, 0.0, 0.0, true)
	_person_door(Vector3(-13.4, 0.0, face), PI)
	_window(Vector3(-17.4, 2.1, face), PI, Vector2(3.0, 1.2))
	_sign(Vector3(-16.0, 3.15, face - 0.14), PI, "SALA DE CONTROLE", 0.0055, true)
	_rod(_detail, center + Vector3(3.0, 4.0, 1.5), center + Vector3(3.0, 7.4, 1.5), 0.05, Parts.STEEL)
	# Galpãozinho técnico ao lado.
	var shed := Vector3(-27.0, 0.0, 29.0)
	_shell(shed, Vector3(5.0, 3.0, 4.0), PIPE_LIGHT.darkened(0.2))
	_box(_frame, shed + Vector3.UP * 3.15, Vector3(5.6, 0.3, 4.6), ROOF, 0.0, 0.0, true)
	_person_door(Vector3(-27.0, 0.0, 27.0), PI)


# Cercas, saídas, placas de chão e postes.
func _build_yard() -> void:
	_fence(Vector3(-50.0, 0.0, -38.0), Vector3(-37.0, 0.0, -38.0))
	_fence(Vector3(-50.5, 0.0, -37.5), Vector3(-50.5, 0.0, -3.0))
	_fence(Vector3(-50.5, 0.0, 16.0), Vector3(-45.0, 0.0, 30.0))
	_fence(Vector3(-44.0, 0.0, 34.5), Vector3(-8.0, 0.0, 34.5))
	_fence(Vector3(-36.0, 0.0, -38.5), Vector3(-7.0, 0.0, -38.5))
	_fence(Vector3(1.0, 0.0, -38.5), Vector3(13.0, 0.0, -38.5))
	_fence(Vector3(21.0, 0.0, -22.0), Vector3(21.0, 0.0, -6.0))
	_fence(Vector3(21.0, 0.0, 6.0), Vector3(21.0, 0.0, 15.0))
	# Pilares das saídas para o vau e para o contorno.
	for z: float in [-5.0, 5.0]:
		_stripes(Vector3(21.0, 0.0, z), 0.5, 5)
		_solid(Vector3(21.0, 1.1, z), Vector3(0.56, 2.2, 0.56), 0.0, true)
	_box(_detail, Vector3(21.0, 2.7, -5.0), Vector3(0.14, 1.1, 0.14), Parts.STEEL)
	_sign(Vector3(20.8, 3.4, -5.0), -PI * 0.5, "SAÍDA · VAU", 0.0065, true)
	_sign(Vector3(21.2, 3.4, -5.0), PI * 0.5, "CAPTAÇÃO", 0.0065, true)
	for at: Vector3 in [Vector3(-17.5, 0.0, -4.8), Vector3(-22.0, 0.0, 13.0), Vector3(-2.0, 0.0, 17.0),
			Vector3(17.5, 0.0, -11.0), Vector3(-46.0, 0.0, 12.0)]:
		_lamp_post(at)
	for at: Vector3 in [Vector3(-13.9, 0.0, -17.0), Vector3(-2.6, 0.0, -17.0)]:
		_bollard(at)


# ---- Peças que se mexem ou acendem ---------------------------------------------------------------

func _build_guide() -> void:
	_guide = _holder("GuiaDeManutencao")
	var half: Vector2 = Site.BAY_HALF
	for side: float in [-1.0, 1.0]:
		_box(_guide, Site.BAY + Vector3(0.0, 0.05, side * half.y), Vector3(half.x * 2.0 + 0.28, 0.02, 0.28), Parts.AMBER, 1.5)
		_box(_guide, Site.BAY + Vector3(side * half.x, 0.05, 0.0), Vector3(0.28, 0.02, half.y * 2.0), Parts.AMBER, 1.5)
	Parts.bake(_guide)
	_guide.visible = false


# Pórtico: quatro colunas, dois trilhos no sentido da van, a viga que corre neles e o carro do gancho.
func _build_gantry() -> void:
	var fixed: Node3D = _holder("Portico")
	for x: float in [Site.GANTRY_WEST, Site.GANTRY_EAST]:
		for z: float in [Site.GANTRY_SOUTH, Site.GANTRY_NORTH]:
			_box(fixed, Vector3(x, Site.RAIL_HEIGHT * 0.5, z), Vector3(0.4, Site.RAIL_HEIGHT, 0.4), PAINT, 0.0, 0.0, true)
			_box(fixed, Vector3(x, 0.2, z), Vector3(0.8, 0.4, 0.8), CONCRETE)
			_solid(Vector3(x, 2.0, z), Vector3(0.46, 4.0, 0.46), 0.0, true)
		_box(fixed, Vector3(x, Site.RAIL_HEIGHT + 0.12, (Site.GANTRY_SOUTH + Site.GANTRY_NORTH) * 0.5),
			Vector3(0.34, 0.26, Site.GANTRY_SOUTH - Site.GANTRY_NORTH + 0.8), ROOF, 0.0, 0.0, true)
	Parts.bake(fixed)
	var middle: float = (Site.GANTRY_WEST + Site.GANTRY_EAST) * 0.5
	var span: float = Site.GANTRY_EAST - Site.GANTRY_WEST
	_bridge = _holder("Ponte")
	_bridge.position = Vector3(middle, Site.RAIL_HEIGHT, 0.0)
	_box(_bridge, Vector3(0.0, 0.46, 0.0), Vector3(span + 0.7, 0.36, 0.4), PAINT, 0.0, 0.0, true)
	for i in 7:
		_box(_bridge, Vector3(-span * 0.45 + i * span * 0.15, 0.46, 0.0), Vector3(0.45, 0.38, 0.43), Parts.DARK)
	Parts.bake(_bridge)
	_trolley = Node3D.new()
	_bridge.add_child(_trolley)
	var cart := Node3D.new()
	_trolley.add_child(cart)
	_box(cart, Vector3(0.0, 0.14, 0.0), Vector3(0.8, 0.34, 0.8), PIPE, 0.0, 0.0, true)
	Parts.bake(cart)
	_cable = Parts.box(_trolley, Vector3.ZERO, Vector3(0.09, 1.0, 0.09), Parts.DARK)
	_hook = Node3D.new()
	_trolley.add_child(_hook)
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
	module.position = Site.SOCKET
	module.hide()
	# Losango sobre o berço vazio: é ali que o módulo vai.
	_beacon = _holder("Sinal")
	Parts.box(_beacon, Site.SOCKET + Vector3(0.0, 2.9, 0.0), Vector3(0.46, 0.46, 0.46), Parts.WATER_LIGHT, 1.6, Vector3(PI * 0.25, 0.0, PI * 0.25))
	for z: float in [-0.62, 0.62]:
		_box(_beacon, Site.SOCKET + Vector3(0.0, 0.05, z), Vector3(1.7, 0.05, 0.1), Parts.WATER_LIGHT, 1.4)
	Parts.bake(_beacon)


# Luzes de estado, telas dos painéis (falha e operação) e a água do tanque.
func _build_states() -> void:
	var spots: Array[Vector3] = [Vector3(Site.GANTRY_WEST, Site.RAIL_HEIGHT + 0.45, Site.GANTRY_SOUTH),
		Vector3(Site.GANTRY_EAST, Site.RAIL_HEIGHT + 0.45, Site.GANTRY_SOUTH), Vector3(Site.SOCKET.x + 2.55, 2.75, Site.SOCKET.z + 0.35),
		Vector3(-24.0, 7.4, -25.2), Vector3(-16.0, 4.25, 23.4), Vector3(46.2, -1.8, -33.0)]
	for at: Vector3 in PUMPS:
		spots.append(at + Vector3(0.0, 2.2, 0.6))
	var colors: Array[Color] = [Parts.FAULT, Parts.AMBER, Parts.READY]
	for i in 3:
		var holder: Node3D = _holder("Luz%d" % i)
		for spot: Vector3 in spots:
			_box(holder, spot, Vector3(0.36, 0.36, 0.36), colors[i], 1.3)
		Parts.bake(holder)
		_lamps.append(holder)
	_panels_off = _holder("PaineisEmFalha")
	_panels_on = _holder("PaineisEmOperacao")
	var screen := Vector3(Site.SOCKET.x + 2.55, 2.1, Site.SOCKET.z + 0.65)
	for i in 3:
		var row := Vector3(0.0, 0.14 - i * 0.14, 0.0)
		_box(_panels_off, screen + row + Vector3(-0.14, 0.0, 0.0), Vector3(0.18 + 0.05 * i, 0.07, 0.02), Parts.FAULT, 1.1)
		_box(_panels_on, screen + row, Vector3(0.46, 0.07, 0.02), Parts.READY, 1.2)
	Parts.bake(_panels_off)
	Parts.bake(_panels_on)
	_panels_on.hide()
	_confirm = _holder("ModuloConfirmado")
	_box(_confirm, Vector3(Site.SOCKET.x, 0.62, Site.SOCKET.z + Site.SKID_SIZE.z * 0.5 + 0.04), Vector3(1.6, 0.16, 0.04), Parts.READY, 1.5)
	_confirm.hide()
	_basin_water = _holder("Agua")
	var surface := Node3D.new()
	_basin_water.add_child(surface)
	_box(surface, BASIN + Vector3.UP * 0.5, Vector3(4.1, 0.06, 2.6), WATER, 0.12)
	for i in 5:
		_box(surface, BASIN + Vector3(-1.5 + i * 0.72, 0.54, sin(i * 2.1) * 0.7), Vector3(0.5, 0.02, 0.08), Parts.WATER_LIGHT, 0.8)
	Parts.bake(surface)
	_basin_water.hide()
	# Ventiladores no telhado da casa de bombas e o volante do coletor.
	for i in 3:
		_spinners.append(_rotor(Vector3(-31.0 + i * 7.0, 10.25, -32.0), 0.75, Vector3.ZERO))


# Eixo com pás, girando em torno do próprio Y.
func _rotor(at: Vector3, radius: float, turn: Vector3 = Vector3(PI * 0.5, 0.0, 0.0)) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.rotation = turn
	add_child(node)
	for i in 3:
		Parts.box(node, Vector3.ZERO, Vector3(radius * 2.0, 0.08, 0.16), PAINT, 0.0, Vector3(0.0, PI * i / 3.0, 0.0))
	Parts.box(node, Vector3.ZERO, Vector3(0.24, 0.18, 0.24), Parts.DARK)
	Parts.bake(node)
	return node


func _build_sound() -> void:
	_motor = _speaker(Sfx.motor(), -13.0)
	_clunk = _speaker(Sfx.plug(), 2.0)
	# Funcionamento das bombas: espacial e de curto alcance.
	_hum = _speaker(AudioKit.loop("ambience/intake_ok.wav"), -8.0, 45.0)
	_hum.position = Vector3(8.0, 1.5, -18.0)
	_start = _speaker(Sfx.energize(), -2.0, 90.0)
	_start.position = Vector3(0.0, 3.0, -18.0)
	_chime = _speaker(Sfx.screen(), -1.0, 60.0)
	_chime.position = Vector3(0.8, 2.5, -18.5)


func _build_props() -> void:
	for at: Vector3 in [Vector3(-34.5, 0.0, -23.6), Vector3(-33.4, 0.0, -23.2), Vector3(-22.0, 0.0, 22.4), Vector3(-21.0, 0.0, 23.2)]:
		_prop(BARREL, at + Vector3.UP * 0.63)
	for at: Vector3 in [Vector3(1.6, 0.0, -15.6), Vector3(-15.6, 0.0, -12.0), Vector3(4.6, 0.0, -14.0)]:
		_prop(CONE, at + Vector3.UP * 0.47)


func _prop(scene: PackedScene, at: Vector3) -> void:
	var body := scene.instantiate() as Node3D
	body.position = at
	add_child(body)


# ---- Peças próprias da captação ------------------------------------------------------------------

# Volante vermelho de válvula, de frente para +z.
func _valve(at: Vector3) -> void:
	_rod(_detail, at + Vector3(0.0, -0.45, 0.0), at, 0.07, Parts.STEEL)
	for i in 10:
		var angle: float = TAU * i / 10.0
		Parts.box(_detail, at + Vector3(cos(angle), sin(angle), 0.0) * 0.34, Vector3(0.09, 0.23, 0.09), RED, 0.0, Vector3(0.0, 0.0, angle))
	for i in 2:
		Parts.box(_detail, at, Vector3(0.66, 0.06, 0.05), RED, 0.0, Vector3(0.0, 0.0, PI * 0.25 + i * PI * 0.5))


# Passarela reta (no eixo x) com guarda-corpo dos dois lados.
func _catwalk(from: Vector3, to: Vector3) -> void:
	var middle: Vector3 = (from + to) * 0.5
	var length: float = from.distance_to(to)
	_box(_detail, middle, Vector3(length, 0.12, 1.1), ROOF)
	for z: float in [-0.52, 0.52]:
		_box(_detail, middle + Vector3(0.0, 1.05, z), Vector3(length, 0.08, 0.08), PAINT)
		for i in int(length / 1.8) + 1:
			_box(_detail, from + Vector3(i * 1.8, 0.55, z), Vector3(0.08, 1.1, 0.08), PAINT)
	for i in int(length / 3.6) + 1:
		_box(_detail, from + Vector3(0.4 + i * 3.6, -1.7, 0.0), Vector3(0.18, 3.4, 0.18), Parts.STEEL)


# Escada marinheiro com degraus na medida da van, de frente para "yaw".
func _ladder(foot: Vector3, height: float, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	for side: float in [-0.28, 0.28]:
		_box(_detail, foot + out * Vector3(side, height * 0.5, 0.0), Vector3(0.07, height, 0.07), PAINT, 0.0, yaw)
	for i in int(height / 0.35):
		_box(_detail, foot + out * Vector3(0.0, 0.3 + i * 0.35, 0.0), Vector3(0.56, 0.05, 0.05), PAINT, 0.0, yaw)
