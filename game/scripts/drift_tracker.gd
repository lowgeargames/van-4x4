extends Node
## Detector de drift (WP-10). Não lê a física nem a entrada por conta própria: o StuntMonitor, que já
## observa a van a cada passo, entrega o que mediu e recebe de volta o estado e os pontos. Só um
## detector existe; HUD, áudio, resultados e telemetria usam os sinais do monitor.
##
## Um drift é a van apoiada nas rodas, para a frente e rápida, com o nariz fora da direção do
## deslocamento por um ângulo e uma velocidade lateral mínimos. Entra mais exigente do que sai
## (histerese), precisa se sustentar por um tempo antes de valer e perdoa um solavanco curto.
## O freio de mão ajuda a começar, mas não é exigido: o que vale é a derrapagem medida.

## A derrapagem se sustentou por `confirm_time`: o drift passou a valer.
signal confirmed
## Marcos de duração (a cada `milestone_time` de drift contínuo).
signal milestone(count: int)
## O drift acabou. `result` traz duração, pontos-base, distância, ângulo máximo e velocidade média.
signal ended(result: Dictionary)

enum State { IDLE, CANDIDATE, ACTIVE }

@export_category("Detecção")
## Abaixo disto a van "patina", não derrapa.
@export_range(10.0, 60.0, 1.0) var minimum_speed_kmh: float = 25.0
## Ângulo entre o nariz e o deslocamento para começar e para continuar, em graus.
@export_range(4.0, 30.0, 0.5) var enter_angle: float = 10.0
@export_range(2.0, 20.0, 0.5) var exit_angle: float = 5.0
## Acima disto a van está de lado demais para valer: rodopio, não drift.
@export_range(40.0, 90.0, 1.0) var maximum_angle: float = 80.0
## Velocidade lateral mínima para começar e para continuar, em m/s.
@export_range(0.5, 6.0, 0.1) var enter_lateral_speed: float = 2.0
@export_range(0.3, 4.0, 0.1) var exit_lateral_speed: float = 1.2
## Tempo seguido derrapando antes de o drift valer.
@export_range(0.2, 1.0, 0.05) var confirm_time: float = 0.45
## Interrupção momentânea (solavanco, volta ao chão) que não encerra o drift.
@export_range(0.05, 0.6, 0.05) var gap_tolerance: float = 0.4
## Depois de uma pancada, o drift não começa por este tempo: derrapar por colisão não vale.
@export_range(0.0, 2.0, 0.1) var impact_lockout: float = 0.8
## Para começar, o jogador precisa estar esterçando mais que isto ou com o freio de mão.
@export_range(0.05, 1.0, 0.05) var steer_intent: float = 0.25

@export_category("Pontuação")
## Pontos-base por segundo no ângulo e na velocidade de referência.
@export_range(0.0, 300.0, 5.0) var base_rate: float = 70.0
@export_range(5.0, 60.0, 1.0) var reference_angle: float = 30.0
@export_range(20.0, 120.0, 5.0) var reference_speed_kmh: float = 60.0
## Quanto o drift contínuo "esquenta": a taxa dobra depois deste tempo.
@export_range(1.0, 15.0, 0.5) var warm_time: float = 6.0
@export_range(0, 500) var start_bonus: int = 40
## A cada tanto de drift contínuo: um marco, com bônus e uma façanha a mais no combo.
@export_range(1.0, 10.0, 0.5) var milestone_time: float = 3.0
@export_range(0, 500) var milestone_bonus: int = 60

var state: State = State.IDLE
## Segundos de drift válido em curso e pontos-base acumulados nele.
var time: float = 0.0
var points: float = 0.0
var distance: float = 0.0
var peak_angle: float = 0.0
## Ângulo atual (graus), para a apresentação.
var angle: float = 0.0
var speed_kmh: float = 0.0
var milestones: int = 0

var _candidate: float = 0.0
var _pending: float = 0.0
var _gap: float = 0.0
var _lockout: float = 0.0
var _speed_sum: float = 0.0


## A van está num drift (ou prestes a valer): o combo não deve fechar agora.
func holding() -> bool:
	return state != State.IDLE


func is_active() -> bool:
	return state == State.ACTIVE


## Pontos-base do drift em curso, já valendo; zero enquanto é só candidato.
func current_points() -> float:
	return points if state == State.ACTIVE else 0.0


## Descarta tudo sem premiar (R, teleporte, corpo congelado, aquecimento gráfico).
func cancel() -> void:
	state = State.IDLE
	_reset()
	_lockout = 0.0


## Encerra o drift em curso, premiando o que já valia (fim da sequência).
func finish() -> void:
	if state == State.ACTIVE:
		_end()
	else:
		state = State.IDLE
		_reset()


func step(delta: float, planted: bool, flat_velocity: Vector2, forward: Vector2, intent: bool, in_water: bool, impact: bool) -> void:
	_lockout = maxf(0.0, _lockout - delta)
	if impact:
		_lockout = impact_lockout
	var speed: float = flat_velocity.length()
	var slip: float = 0.0
	var side: float = 0.0
	var ahead: bool = false
	if speed > 0.5 and forward.length_squared() > 0.0001:
		var heading: Vector2 = forward.normalized()
		ahead = heading.dot(flat_velocity) > 0.0
		slip = rad_to_deg(absf(heading.angle_to(flat_velocity)))
		side = absf(heading.cross(flat_velocity))
	angle = slip
	speed_kmh = speed * 3.6
	var keeping: bool = state != State.IDLE
	var slipping: bool = (
		planted and not in_water and ahead and speed_kmh >= minimum_speed_kmh
		and slip >= (exit_angle if keeping else enter_angle) and slip <= maximum_angle
		and side >= (exit_lateral_speed if keeping else enter_lateral_speed)
	)
	match state:
		State.IDLE:
			if slipping and intent and _lockout <= 0.0:
				state = State.CANDIDATE
				_reset()
				_accumulate(delta, slip, speed, true)
		State.CANDIDATE:
			if slipping:
				_gap = 0.0
				_accumulate(delta, slip, speed, true)
				if _candidate >= confirm_time:
					_confirm()
			else:
				_gap += delta
				if _gap > gap_tolerance:
					state = State.IDLE
					_reset()
		State.ACTIVE:
			if slipping:
				_gap = 0.0
				_accumulate(delta, slip, speed, false)
			else:
				_gap += delta
				if _gap > gap_tolerance:
					_end()


func _accumulate(delta: float, slip: float, speed: float, pending: bool) -> void:
	peak_angle = maxf(peak_angle, slip)
	distance += speed * delta
	_speed_sum += speed * 3.6 * delta
	var earned: float = rate(slip, speed * 3.6, time if not pending else _candidate) * delta
	if pending:
		_candidate += delta
		_pending += earned
		return
	time += delta
	points += earned
	var reached: int = floori(time / milestone_time)
	if reached > milestones:
		milestones = reached
		points += milestone_bonus
		milestone.emit(milestones)


## Pontos-base por segundo: cresce com o ângulo e a velocidade e "esquenta" com a duração.
func rate(slip: float, kmh: float, held: float) -> float:
	var by_angle: float = clampf(slip / reference_angle, 0.3, 1.5)
	var by_speed: float = clampf(kmh / reference_speed_kmh, 0.5, 1.6)
	var by_time: float = 1.0 + minf(held / warm_time, 1.0)
	return base_rate * by_angle * by_speed * by_time


func _confirm() -> void:
	state = State.ACTIVE
	time = _candidate
	points = _pending + start_bonus
	_gap = 0.0
	confirmed.emit()


func _end() -> void:
	var result: Dictionary = {
		"duration": time, "points": roundi(points), "distance": distance, "peak_angle": peak_angle,
		"average_speed": _speed_sum / maxf(time, 0.001), "milestones": milestones,
	}
	state = State.IDLE
	_reset()
	ended.emit(result)


func _reset() -> void:
	time = 0.0
	points = 0.0
	distance = 0.0
	peak_angle = 0.0
	milestones = 0
	_candidate = 0.0
	_pending = 0.0
	_gap = 0.0
	_speed_sum = 0.0
