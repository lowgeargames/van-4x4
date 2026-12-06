extends Node
## Observador de façanhas (WP-04C): não aplica forças nem altera a van ou suas consultas de suspensão.
## Uma sequência começa quando a van sai do chão (ou capota em velocidade), junta voos, quiques e
## giros e só termina quando o controle volta, quando a van para em qualquer posição ou quando nada
## mais acontece. O resultado é concedido uma única vez.

## Sequência em andamento com ao menos uma façanha validada (ou voo já válido).
signal sequence_updated(preview: Dictionary)
## Descartada sem recompensa: tentativa pequena, reposicionamento ou corpo congelado.
signal flight_cancelled
signal stunt_landed(result: Dictionary)
## Um drift passou a valer (WP-10). A sequência já existe quando o sinal chega.
signal drift_started
## Um drift acabou: duração, pontos-base, distância, ângulo máximo e velocidade média.
signal drift_ended(result: Dictionary)
## A pontuação provisória da sequência chegou a um nível de intensidade maior (1 a 3), uma vez cada.
signal level_reached(level: int)

const VanController = preload("res://scripts/van_controller.gd")
const DriftTracker = preload("res://scripts/drift_tracker.gd")
enum Landing { CLEAN, BRUTAL, ROLLOVER }
enum LandingType { SOFT, FIRM, BRUTAL, ROLLOVER }

# Voo mais curto que isto é solavanco: não adia o fim da sequência.
const SHORT_HOP: float = 0.2

@export var van_path: NodePath
@export var debug_events: bool = false

@export_category("Voo")
## Tempo mínimo no ar para um voo valer junto de um giro completo.
@export_range(0.1, 2.0, 0.05) var minimum_air_time: float = 0.35
## Um pulo baixo em alta velocidade pode ter distância, mas pouco voo: sem giro, exige isto.
@export_range(0.35, 1.0, 0.05) var minimum_clear_air_time: float = 0.55
@export_range(1.0, 10.0, 0.5) var minimum_distance: float = 3.0
## Toque mais curto que isto não encerra o voo.
@export_range(0.05, 0.25, 0.01) var contact_confirmation_time: float = 0.12
@export_range(0.005, 0.05, 0.005) var minimum_suspension_compression: float = 0.015
## Apoio de pé antes de aceitar outra sequência (impede somar pontos oscilando no lugar).
@export_range(0.1, 1.0, 0.05) var ground_rearm_time: float = 0.25

@export_category("Fim da sequência")
## Tolerância após os contatos: tempo seguido com a van de pé, apoiada e sob controle.
@export_range(0.4, 3.0, 0.05) var control_window: float = 1.1
@export_range(10.0, 60.0) var control_angle: float = 35.0
@export_range(0.5, 4.0, 0.1) var control_angular_speed: float = 1.7
## Tempo seguido quase parada, em qualquer posição (de cabeça para baixo, de lado, presa).
@export_range(0.4, 3.0, 0.05) var rest_window: float = 1.0
@export_range(0.3, 4.0, 0.1) var rest_speed: float = 1.5
## Sem voo, giro, tombo ou pancada por este tempo, a sequência fecha mesmo escorregando.
@export_range(1.0, 8.0, 0.1) var idle_limit: float = 3.0
## Teto de segurança contra sequências sem fim.
@export_range(8.0, 120.0, 1.0) var maximum_duration: float = 40.0

@export_category("Giros")
## Folga para um giro contar como completo (o pouso costuma cortar os últimos graus).
@export_range(0.0, 60.0) var rotation_tolerance: float = 30.0
## No chão, giros só contam com a van capotando a pelo menos esta velocidade: desvirar parado não vale.
@export_range(1.0, 12.0, 0.5) var ground_roll_speed: float = 4.0

@export_category("Pouso")
@export_range(10.0, 40.0) var clean_landing_angle: float = 25.0
@export_range(45.0, 80.0) var rollover_angle: float = 60.0
@export_range(1.0, 10.0, 0.1) var soft_impact_speed: float = 5.0
@export_range(3.0, 15.0, 0.1) var brutal_impact_speed: float = 8.0

@export_category("Pontuação")
@export_range(0.0, 100.0) var points_per_meter: float = 10.0
@export_range(0.0, 300.0) var points_per_second: float = 50.0
## Capotamento ou mortal completo.
@export_range(0, 2000) var points_per_rotation: int = 400
## Giro horizontal completo no ar.
@export_range(0, 2000) var points_per_spin: int = 300
## Cada façanha além da primeira soma isto ao multiplicador do combo.
@export_range(0.0, 1.0, 0.05) var combo_step: float = 0.5
@export_range(1.0, 10.0, 0.5) var maximum_multiplier: float = 4.0
@export_range(0, 1000) var clean_landing_bonus: int = 150
@export_range(0, 1000) var brutal_landing_bonus: int = 100
@export_range(0, 1000) var rollover_bonus: int = 100
## Terminar de pé um combo de duas ou mais façanhas.
@export_range(0, 2000) var recovery_bonus: int = 250
@export_range(1, 5000) var two_star_score: int = 350
@export_range(2, 20000) var three_star_score: int = 900

@export_category("Drift e intensidade")
## Inclinação máxima da carroceria em relação ao chão para a derrapagem valer (graus).
@export_range(20.0, 80.0) var drift_body_angle: float = 45.0
## Pontuação mínima de cada nível de intensidade da recompensa (níveis 1 a 6). Independe das estrelas: uma
## sequência simples fica limpa e só combos grandes chegam ao topo (WP-10.1).
@export var level_points: PackedInt32Array = PackedInt32Array([450, 900, 1600, 2600, 4000, 6500])
## Objetos destruídos com menos que isto entre si contam como uma só façanha (uma barricada, uma façanha).
@export_range(0.5, 5.0, 0.1) var destruction_gap: float = 1.5

var total_stars: int = 0
var total_points: int = 0
var last_result: Dictionary = {}
var last_discard_reason: String = ""
## Verdadeiro entre o início e o fim (com ou sem recompensa) de uma sequência.
var active: bool = false

# Estado geral entre amostras.
var _has_sample: bool = false
var _previous_position := Vector3.ZERO
var _previous_rotation := Quaternion.IDENTITY
var _previous_velocity := Vector3.ZERO
var _armed: bool = false
var _ground_time: float = 0.0
var _surface_normal := Vector3.UP
var _loaded_wheels: int = 0
var _chassis_normal := Vector3.ZERO

# Sequência.
var _duration: float = 0.0
var _control_time: float = 0.0
var _rest_time: float = 0.0
var _idle_time: float = 0.0
var _start_position := Vector3.ZERO
var _air_distance: float = 0.0
var _air_total: float = 0.0
var _longest_jump: float = 0.0
var _longest_air: float = 0.0
var _jumps: int = 0
var _pitch: float = 0.0
var _roll: float = 0.0
var _spin: float = 0.0
var _pitch_rotations: int = 0
var _roll_rotations: int = 0
var _spin_rotations: int = 0
var _worst_impact: LandingType = LandingType.SOFT
var _last_feat: StringName = &""
var _feat_serial: int = 0
var _preview_visible: bool = false
var _level: int = 0

# Drift dentro da sequência (os drifts já encerrados; o em curso vem do detector).
var _drifts: int = 0
var _drift_feats: int = 0
var _drift_time: float = 0.0
var _drift_distance: float = 0.0
var _drift_points: float = 0.0
var _longest_drift: float = 0.0
var _best_drift_points: int = 0
# Destruição durante a sequência: estica o combo, mas os pontos dos objetos seguem só em SessionStats.
var _destroyed: int = 0
var _destroy_feats: int = 0
var _last_destroy_at: float = -INF

# Voo atual dentro da sequência.
var _flying: bool = false
var _air_time: float = 0.0
var _clear_air: float = 0.0
var _longest_clear: float = 0.0
var _takeoff := Vector3.ZERO
var _contact_time: float = 0.0
var _touchdown := Vector3.ZERO
var _air_rotations: int = 0

## O detector de drift: o mesmo para o HUD, o áudio, os resultados e a telemetria.
var drift: DriftTracker = DriftTracker.new()

@onready var _van: VanController = get_node_or_null(van_path) as VanController


func _init() -> void:
	drift.name = "DriftTracker"
	add_child(drift)
	drift.confirmed.connect(_on_drift_confirmed)
	drift.milestone.connect(_on_drift_milestone)
	drift.ended.connect(_on_drift_ended)


func _ready() -> void:
	if _van == null:
		push_error("StuntMonitor: van_path deve apontar para a van existente.")
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	var reset_now: bool = Input.is_action_just_pressed("reset_vehicle") or _van.is_reset_pending()
	if _van.freeze or reset_now:
		interrupt("reset R" if reset_now else "corpo congelado")
		return
	var state: PhysicsDirectBodyState3D = PhysicsServer3D.body_get_direct_state(_van.get_rid())
	if state == null:
		return
	var position_now: Vector3 = _van.global_position
	# Recuperação manual ou teleporte não pode completar nem prolongar uma manobra.
	if _has_sample and position_now.distance_to(_previous_position) > maxf(3.0, maxf(_previous_velocity.length(), _van.linear_velocity.length()) * delta * 2.0):
		interrupt("descontinuidade de posição")
		return
	var normal: Vector3 = _read_ground_support(state)
	var grounded: bool = _loaded_wheels > 0 or not _chassis_normal.is_zero_approx()
	_observe_sample(delta, grounded, position_now, _van.global_basis.get_rotation_quaternion(), normal, _van.linear_velocity, _van.angular_velocity.length())


func _read_ground_support(state: PhysicsDirectBodyState3D) -> Vector3:
	# ground_contacts inclui raios no limite do curso, mesmo sem força de apoio.
	# Lê o resultado existente e verifica compressão/carga, sem atualizar raycasts.
	_loaded_wheels = 0
	var wheel_normal_sum := Vector3.ZERO
	var damping: float = 2.0 * sqrt(_van.suspension_strength) * 0.85
	for ray in _van._rays:
		if not ray.is_colliding():
			continue
		var normal: Vector3 = ray.get_collision_normal()
		if normal.dot(Vector3.UP) <= _van.MIN_GROUND_DOT or normal.dot(_van.global_basis.y) <= 0.25:
			continue
		var length: float = ray.global_position.distance_to(ray.get_collision_point()) - _van.WHEEL_RADIUS - _van.RAY_ORIGIN_OFFSET
		var compression: float = _van.SUSPENSION_LENGTH - clampf(length, 0.0, _van.SUSPENSION_LENGTH)
		var offset: Vector3 = ray.get_collision_point() - state.transform.origin - state.center_of_mass
		var point_velocity: Vector3 = state.linear_velocity + state.angular_velocity.cross(offset)
		var support: float = _van.suspension_strength * compression - damping * point_velocity.dot(normal)
		if compression >= minimum_suspension_compression and support > 0.0:
			_loaded_wheels += 1
			wheel_normal_sum += normal
	var chassis_normal_sum := Vector3.ZERO
	# A normal reportada por Jolt está em coordenadas globais. Paredes e troncos não são chão.
	for i in state.get_contact_count():
		var normal: Vector3 = state.get_contact_local_normal(i)
		if normal.dot(Vector3.UP) > _van.MIN_GROUND_DOT:
			chassis_normal_sum += normal
	_chassis_normal = chassis_normal_sum.normalized()
	if _loaded_wheels > 0:
		return wheel_normal_sum.normalized()
	return _chassis_normal if not _chassis_normal.is_zero_approx() else _surface_normal


func _observe_sample(delta: float, grounded: bool, position_now: Vector3, rotation_now: Quaternion, surface_normal: Vector3, velocity: Vector3, angular_speed: float) -> void:
	if not _has_sample:
		_previous_position = position_now
		_previous_rotation = rotation_now
		_previous_velocity = velocity
		_has_sample = true
	var body_up: Vector3 = Basis(rotation_now).y
	if grounded:
		_surface_normal = surface_normal
	var alignment: float = body_up.dot(_surface_normal)
	var flat_speed: float = Vector2(velocity.x, velocity.z).length()
	var upright: bool = grounded and alignment >= cos(deg_to_rad(control_angle))
	_step_drift(delta, grounded, rotation_now, velocity, alignment)
	if not active:
		_ground_time = _ground_time + delta if upright and _loaded_wheels >= 2 else 0.0
		if _ground_time >= ground_rearm_time:
			_armed = true
		var tumbling: bool = grounded and alignment < cos(deg_to_rad(rollover_angle)) and flat_speed >= ground_roll_speed
		if _armed and (not grounded or tumbling):
			_begin_sequence(position_now)
			if not grounded:
				_begin_flight(position_now)
			else:
				_worst_impact = LandingType.BRUTAL
	if active:
		_sample_sequence(delta, grounded, position_now, rotation_now, body_up, velocity, angular_speed, flat_speed, upright)
	_previous_position = position_now
	_previous_rotation = rotation_now
	_previous_velocity = velocity


func _begin_sequence(position_now: Vector3) -> void:
	active = true
	_armed = false
	_ground_time = 0.0
	_duration = 0.0
	_control_time = 0.0
	_rest_time = 0.0
	_idle_time = 0.0
	_start_position = _previous_position if _has_sample else position_now
	_air_distance = 0.0
	_air_total = 0.0
	_longest_jump = 0.0
	_longest_air = 0.0
	_jumps = 0
	_pitch = 0.0
	_roll = 0.0
	_spin = 0.0
	_pitch_rotations = 0
	_roll_rotations = 0
	_spin_rotations = 0
	_worst_impact = LandingType.SOFT
	_last_feat = &""
	_feat_serial = 0
	_preview_visible = false
	_flying = false
	_level = 0
	_drifts = 0
	_drift_feats = 0
	_drift_time = 0.0
	_drift_distance = 0.0
	_drift_points = 0.0
	_longest_drift = 0.0
	_best_drift_points = 0
	_destroyed = 0
	_destroy_feats = 0
	_last_destroy_at = -INF
	last_discard_reason = ""
	_debug_event("sequência iniciada")


# ------------------------------------------------------------------ drift
# Entrega ao detector o que este passo mediu. Não há segundo detector: tudo o mais ouve os sinais.
func _step_drift(delta: float, grounded: bool, rotation_now: Quaternion, velocity: Vector3, alignment: float) -> void:
	var planted: bool = grounded and _loaded_wheels >= 2 and alignment >= cos(deg_to_rad(drift_body_angle))
	var nose: Vector3 = -Basis(rotation_now).z
	var steering: float = absf(Input.get_axis("steer_right", "steer_left"))
	# Intenção do jogador: esterço ou freio de mão. Com a entrada da van travada (cena, pausa) não há.
	# Sem van (amostras sintéticas dos testes) valem só as ações do jogo, que nenhum teste antigo aperta.
	var steered: bool = steering >= drift.steer_intent or Input.is_action_pressed("handbrake")
	var intent: bool = (_van == null or _van.player_input_enabled) and steered
	var wet: bool = _van != null and _van.in_water
	var impact: bool = velocity.distance_to(_previous_velocity) >= soft_impact_speed
	drift.step(delta, planted, Vector2(velocity.x, velocity.z), Vector2(nose.x, nose.z), intent, wet, impact)


# Descarta o drift em curso (R, teleporte, congelamento) e desfaz a façanha que ele já tinha somado.
func _cancel_drift() -> void:
	if active and drift.is_active():
		_drifts = maxi(0, _drifts - 1)
		_drift_feats = maxi(0, _drift_feats - 1 - drift.milestones)
	drift.cancel()


func _on_drift_confirmed() -> void:
	if not active:
		_begin_sequence(_previous_position)
	_drifts += 1
	_drift_feats += 1
	_idle_time = 0.0
	_register_feat(&"drift")
	_debug_event("drift valendo")
	drift_started.emit()


func _on_drift_milestone(_count: int) -> void:
	if not active:
		return
	_drift_feats += 1
	_idle_time = 0.0
	_register_feat(&"drift_long")


func _on_drift_ended(result: Dictionary) -> void:
	if active:
		_drift_time += float(result.duration)
		_drift_distance += float(result.distance)
		_drift_points += float(result.points)
		_longest_drift = maxf(_longest_drift, float(result.duration))
		_best_drift_points = maxi(_best_drift_points, int(result.points))
	_debug_event("drift encerrado", "%.1f s · %d pts" % [result.duration, result.points])
	drift_ended.emit(result)


## Um objeto foi destruído (chamado por quem já ouve o mundo, hoje o controlador da sessão). Só vale
## dentro de uma sequência em curso: mantém o combo vivo e, a cada `destruction_gap` sem quebrar,
## conta uma façanha (uma barricada inteira é uma só). Os pontos do objeto não passam por aqui.
func note_destruction() -> void:
	if not active:
		return
	_destroyed += 1
	_idle_time = 0.0
	if _duration - _last_destroy_at >= destruction_gap:
		_destroy_feats += 1
		_register_feat(&"destroy")
	_last_destroy_at = _duration


func _begin_flight(position_now: Vector3) -> void:
	_flying = true
	_air_time = 0.0
	_clear_air = 0.0
	_longest_clear = 0.0
	_contact_time = 0.0
	_air_rotations = 0
	_takeoff = _previous_position if _has_sample else position_now


func _sample_sequence(delta: float, grounded: bool, position_now: Vector3, rotation_now: Quaternion, body_up: Vector3, velocity: Vector3, angular_speed: float, flat_speed: float, upright: bool) -> void:
	_duration += delta
	_idle_time += delta
	var airborne: bool = not grounded
	if airborne:
		if not _flying:
			_begin_flight(position_now)
		_contact_time = 0.0
		_air_time += delta
		_clear_air += delta
		_longest_clear = maxf(_longest_clear, _clear_air)
		# Um solavanco só pausa os relógios; um salto de verdade os zera.
		if _air_time >= SHORT_HOP:
			_control_time = 0.0
			_rest_time = 0.0
		if _air_time >= minimum_air_time:
			_idle_time = 0.0
	elif _flying:
		if _contact_time == 0.0:
			_touchdown = position_now
			_note_impact(body_up)
		_contact_time += delta
		_clear_air = 0.0
		if _contact_time >= contact_confirmation_time:
			_close_flight()
	elif velocity.distance_to(_previous_velocity) >= soft_impact_speed:
		# Pancada no meio de um tombo, sem voo entre elas.
		_note_impact(body_up)
		_idle_time = 0.0

	var tipped: bool = body_up.dot(_surface_normal) < cos(deg_to_rad(45.0))
	var tumbling: bool = grounded and tipped and angular_speed >= 2.0 and flat_speed >= ground_roll_speed * 0.75
	if tumbling:
		_idle_time = 0.0
	var planted: bool = upright and _loaded_wheels >= 3
	# Durante o voo (toques curtos incluídos) a soma é assinada nos dois sentidos.
	if airborne or _flying or (velocity.length() >= ground_roll_speed and not planted):
		_measure_rotation(rotation_now, airborne)
	# Assentada nas rodas, volta incompleta não se acumula com a próxima.
	if planted and not _flying:
		_pitch = 0.0
		_roll = 0.0
		_spin = 0.0

	if not airborne and not _flying:
		var controlled: bool = (
			upright and _loaded_wheels >= 2 and angular_speed <= control_angular_speed
			and absf(velocity.dot(_surface_normal)) <= 3.0
		)
		_control_time = _control_time + delta if controlled else 0.0
		var resting: bool = velocity.length() <= rest_speed and angular_speed <= 0.9
		_rest_time = _rest_time + delta if resting else 0.0
	# Derrapar (ou estar a ponto de valer) mantém a sequência aberta; depois do drift, as janelas de
	# controle voltam a contar e a condução normal fecha o combo.
	if drift.holding():
		_control_time = 0.0
		_rest_time = 0.0
		_idle_time = 0.0
	_update_preview(position_now)

	var settled: bool = _control_time >= control_window or _rest_time >= rest_window
	if settled or (_idle_time >= idle_limit and not airborne) or _duration >= maximum_duration:
		var reason: String = "controle" if _control_time >= control_window else ("parada" if settled else "sem ação")
		_finish_sequence(reason, position_now, body_up)


func _note_impact(body_up: Vector3) -> void:
	# A amostra anterior precede o apoio; velocidade tangente à superfície não aumenta a pancada.
	var normal_speed: float = maxf(0.0, -_previous_velocity.dot(_surface_normal))
	var chassis: bool = _loaded_wheels == 0
	var tilted: bool = chassis and body_up.dot(_surface_normal) < cos(deg_to_rad(clean_landing_angle))
	var soft_limit: float = minf(soft_impact_speed, brutal_impact_speed)
	var impact: LandingType = LandingType.SOFT
	if normal_speed >= brutal_impact_speed or (tilted and normal_speed >= soft_limit):
		impact = LandingType.BRUTAL
	elif normal_speed >= soft_limit or chassis:
		impact = LandingType.FIRM
	if impact > _worst_impact:
		_worst_impact = impact


# O voo atual vale como salto?
func _flight_counts(distance: float) -> bool:
	if _air_time < minimum_air_time:
		return false
	if _air_rotations > 0:
		return true
	return distance >= minimum_distance and _longest_clear >= minimum_clear_air_time


func _close_flight() -> void:
	_flying = false
	var distance: float = _flat_distance(_takeoff, _touchdown)
	if _flight_counts(distance):
		_jumps += 1
		_air_distance += distance
		_air_total += _air_time
		_longest_jump = maxf(_longest_jump, distance)
		_longest_air = maxf(_longest_air, _air_time)
		_register_feat(&"jump")
		_debug_event("voo válido", "%.1f m · %.2f s" % [distance, _air_time])
	else:
		_debug_event("contato após voo curto", "%.2f s" % _air_time)


func _register_feat(kind: StringName) -> void:
	_last_feat = kind
	_feat_serial += 1


func _measure_rotation(rotation_now: Quaternion, airborne: bool) -> void:
	# Delta no espaço global, no hemisfério curto; não usa ângulos de Euler.
	var change: Quaternion = (rotation_now * _previous_rotation.inverse()).normalized()
	if change.w < 0.0:
		change = Quaternion(-change.x, -change.y, -change.z, -change.w)
	var axis_vector := Vector3(change.x, change.y, change.z)
	var axis_length: float = axis_vector.length()
	var angle: float = 2.0 * atan2(axis_length, change.w)
	# Descarta descontinuidades em vez de premiar um reposicionamento.
	if angle < 0.00001 or angle > PI * 0.5:
		return
	var axis: Vector3 = axis_vector / axis_length
	var previous := Basis(_previous_rotation)
	# Giro horizontal: eixo quase vertical com a van de pé. Fora disso, o movimento é lido nos eixos
	# da própria van, sem encurtar um capotamento cujo eixo está inclinado na encosta.
	if absf(axis.y) > 0.9 and previous.y.y > 0.7:
		if airborne:
			_spin += axis.y * angle
			_spin_rotations += _take_turns(&"spin")
		return
	var turn: Vector3 = axis * angle
	_pitch += turn.dot(previous.x)
	_roll += turn.dot(previous.z)
	_pitch_rotations += _take_turns(&"pitch")
	_roll_rotations += _take_turns(&"roll")


# Soma assinada: inclinar e voltar não equivale a uma volta.
func _take_turns(kind: StringName) -> int:
	var value: float = _spin if kind == &"spin" else (_pitch if kind == &"pitch" else _roll)
	if absf(value) < TAU - deg_to_rad(rotation_tolerance):
		return 0
	value -= signf(value) * TAU
	if kind == &"spin":
		_spin = value
	elif kind == &"pitch":
		_pitch = value
	else:
		_roll = value
	_idle_time = 0.0
	if _flying:
		_air_rotations += 1
	_register_feat(kind)
	return 1


func _flat_distance(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length()


## Resumo da sequência: o que já está garantido mais o voo em andamento, se ele já vale.
func _summary(position_now: Vector3) -> Dictionary:
	var distance: float = _air_distance
	var air: float = _air_total
	var longest_jump: float = _longest_jump
	var longest_air: float = _longest_air
	var jumps: int = _jumps
	var current: float = 0.0
	if _flying:
		current = _flat_distance(_takeoff, position_now if _contact_time == 0.0 else _touchdown)
		if _flight_counts(current):
			jumps += 1
			distance += current
			air += _air_time
			longest_jump = maxf(longest_jump, current)
			longest_air = maxf(longest_air, _air_time)
	var rotations: int = _pitch_rotations + _roll_rotations + _spin_rotations
	var feats: int = jumps + rotations + _drift_feats + _destroy_feats
	var multiplier: float = minf(1.0 + combo_step * maxi(0, feats - 1), maximum_multiplier)
	# Os drifts entram na mesma conta dos saltos e giros: pontos-base × o multiplicador do combo.
	var running: bool = drift.is_active()
	var drift_base: float = _drift_points + drift.current_points()
	var base: float = (
		distance * points_per_meter + air * points_per_second
		+ (_pitch_rotations + _roll_rotations) * points_per_rotation + _spin_rotations * points_per_spin
		+ drift_base
	)
	var points: int = roundi(base * multiplier)
	return {
		"distance": distance, "air_time": air, "longest_jump": longest_jump, "longest_air_time": longest_air,
		"jumps": jumps, "pitch_rotations": _pitch_rotations, "roll_rotations": _roll_rotations,
		"spin_rotations": _spin_rotations, "rotations": rotations, "feats": feats, "multiplier": multiplier,
		"base_points": roundi(base), "points": points, "airborne": _flying and _contact_time == 0.0,
		"current_distance": current, "travel": _flat_distance(_start_position, position_now),
		"duration": _duration, "last_feat": _last_feat, "feat_serial": _feat_serial,
		"drifts": _drifts, "drift_time": _drift_time + (drift.time if running else 0.0),
		"drift_distance": _drift_distance + (drift.distance if running else 0.0),
		"drift_points": roundi(drift_base * multiplier), "longest_drift": maxf(_longest_drift, drift.time if running else 0.0),
		"best_drift_points": maxi(_best_drift_points, roundi(drift.current_points())),
		"drifting": running, "drift_angle": drift.angle if running else 0.0,
		"level": level_for(points), "destroyed": _destroyed,
	}


## Nível de intensidade de uma pontuação de combo: 0 limpo; 1 a 6 conforme `level_points`.
func level_for(points: int) -> int:
	var level: int = 0
	for threshold: int in level_points:
		if points < threshold:
			break
		level += 1
	return level


func _update_preview(position_now: Vector3) -> void:
	var preview: Dictionary = _summary(position_now)
	if preview.feats <= 0:
		return
	_preview_visible = true
	if preview.level > _level:
		_level = preview.level
		level_reached.emit(_level)
	sequence_updated.emit(preview)


func _classify_end(body_up: Vector3) -> LandingType:
	if body_up.dot(_surface_normal) < cos(deg_to_rad(rollover_angle)):
		return LandingType.ROLLOVER
	return _worst_impact


func _finish_sequence(reason: String, position_now: Vector3, body_up: Vector3) -> void:
	if _flying and _contact_time > 0.0:
		_close_flight()
	# Um drift ainda valendo entra na conta antes do resumo.
	drift.finish()
	var result: Dictionary = _summary(position_now)
	active = false
	_flying = false
	# Quem terminou de pé já pode começar outra; tombada, só depois de voltar às rodas.
	_armed = false
	_ground_time = 0.0
	if result.feats <= 0:
		last_discard_reason = "nenhuma façanha válida"
		_debug_event("sequência descartada", last_discard_reason)
		if _preview_visible:
			flight_cancelled.emit()
		return
	_award(result, _classify_end(body_up.normalized()), reason, true)


func _award(result: Dictionary, landing_type: LandingType, reason: String, may_recover: bool) -> void:
	# O pouso firme compartilha o bônus e o contador de pouso limpo.
	var landing: Landing = Landing.CLEAN
	if landing_type == LandingType.BRUTAL:
		landing = Landing.BRUTAL
	elif landing_type == LandingType.ROLLOVER:
		landing = Landing.ROLLOVER
	var bonus: int = clean_landing_bonus
	if landing == Landing.BRUTAL:
		bonus = brutal_landing_bonus
	elif landing == Landing.ROLLOVER:
		bonus = rollover_bonus
	var recovered: bool = may_recover and landing != Landing.ROLLOVER and result.feats >= 2
	var extra: int = recovery_bonus if recovered else 0
	# Combo só de drift nunca saiu do chão: não há pouso a premiar nem recuperação.
	var ground_only: bool = result.jumps == 0 and result.rotations == 0
	if ground_only and landing != Landing.ROLLOVER:
		bonus = 0
		extra = 0
	result.points += bonus + extra
	result["ground_only"] = ground_only
	result["landing"] = landing
	result["landing_type"] = landing_type
	result["landing_bonus"] = bonus
	result["recovery_bonus"] = extra
	result["end_reason"] = reason
	var stars: int = 1
	if result.points >= two_star_score:
		stars = 2
	if result.points >= maxi(three_star_score, two_star_score + 1):
		stars = 3
	result["stars"] = stars
	result["level"] = level_for(result.points)
	total_points += result.points
	total_stars += stars
	result["session_points"] = total_points
	result["session_stars"] = total_stars
	last_result = result
	_debug_event("sequência concluída (%s)" % reason, "façanhas=%d · pontos=%d" % [result.feats, result.points])
	stunt_landed.emit(result)


## Reposicionamento, R ou congelamento. Depois de já ter tocado o chão, o que foi feito vale (sem
## bônus de recuperação); em pleno voo, a sequência é descartada.
func interrupt(reason: String = "cancelamento explícito") -> void:
	_has_sample = false
	_armed = false
	_ground_time = 0.0
	# R/Y, teleporte e corpo congelado não rendem drift: o que estava em curso é descartado.
	_cancel_drift()
	if not active:
		return
	var landed: bool = not _flying or _contact_time > 0.0
	if _flying and _contact_time > 0.0:
		_close_flight()
	_flying = false
	active = false
	var result: Dictionary = _summary(_previous_position)
	last_discard_reason = reason
	if landed and result.feats > 0:
		# Quem pediu R não "se recuperou" sozinho.
		_award(result, _classify_end(Basis(_previous_rotation).y), reason, false)
	else:
		_debug_event("sequência descartada", reason)
		flight_cancelled.emit()


func _debug_event(event: String, reason: String = "") -> void:
	if debug_events:
		print("[Façanhas] %.2f s | %s | %s" % [_duration, event, reason])
