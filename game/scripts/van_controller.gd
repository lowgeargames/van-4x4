extends RigidBody3D


@export_category("Drive")
## Aceleração e frenagem em m/s²; velocidades em m/s.
## Empurrão do motor na saída; cai conforme a velocidade sobe.
@export_range(1.0, 20.0) var acceleration: float = 10.5
## Onde o motor empata com a resistência na terra plana. Não é um teto: descidas e embalo passam.
@export_range(5.0, 40.0) var max_speed: float = 26.4
@export_range(1.0, 15.0) var reverse_speed: float = 8.0
@export_range(1.0, 25.0) var braking: float = 12.0
## Resistência ao rolamento na terra, em m/s².
@export_range(0.0, 3.0, 0.05) var rolling_resistance: float = 0.6
## Resistência do ar: desaceleração por velocidade ao quadrado.
@export_range(0.0, 0.01, 0.0001) var air_drag: float = 0.0022

@export_category("Turbo")
## Empurrão do turbo na saída, em múltiplos da aceleração normal.
@export_range(1.0, 4.0) var turbo_multiplier: float = 1.5
## Onde o motor com turbo empata com a resistência, somente à frente.
@export_range(5.0, 60.0) var turbo_max_speed: float = 38.0
## Empurrão do turbo no ar, em m/s², para onde o nariz aponta. Fica abaixo da gravidade: dá para
## esticar o salto e fazer graça, não para voar.
@export_range(0.0, 15.0) var air_turbo_acceleration: float = 8.0

@export_category("Turbo Energy")
## Desativado por padrão para preservar o turbo ilimitado das cenas antigas.
@export var turbo_energy_enabled: bool = false
@export_range(1.0, 1000.0) var turbo_energy_max: float = 100.0
@export_range(0.1, 1000.0) var turbo_consumption: float = 25.0
@export_range(0.0, 10.0) var turbo_recharge_delay: float = 2.0
@export_range(0.1, 1000.0) var turbo_recharge_rate: float = 10.0
@export_range(0.0, 1000.0) var turbo_reactivation_energy: float = 20.0

var turbo_energy: float = 100.0
var turbo_active: bool = false
var turbo_recharging: bool = false
var turbo_blocked: bool = false
## Turbo empurrando sem apoio nas rodas.
var turbo_airborne: bool = false
var _turbo_idle_time: float = 0.0
var _turbo_released_after_empty: bool = false
# Falso depois de um reposicionamento, até a van se apoiar: o R não vira lançamento.
var _air_boost_ready: bool = true

@export_category("Handling")
## Velocidade máxima de giro em rad/s, reduzida conforme a velocidade.
@export_range(0.2, 2.0) var steering_strength: float = 1.1
@export_range(1.0, 12.0) var steering_response: float = 6.0
## Rapidez com que a van recupera aderência lateral, em 1/s.
@export_range(0.1, 12.0) var grip: float = 7.0
@export_range(0.1, 5.0) var drift_grip: float = 1.4
@export_range(0.0, 20.0) var stability: float = 6.0
## Assistência plena até metade deste ângulo; desaparece neste limite, em graus.
@export_range(10.0, 60.0) var stability_max_angle: float = 35.0
## Distância virtual abaixo do centro de massa, em metros; maior = mais roll nas curvas.
@export_range(0.0, 3.0, 0.05) var roll_leverage: float = 0.7

@export_category("Parking")
## Atrito que segura a van parada sem comando: 0,55 segura rampas de até uns 28 graus.
@export_range(0.0, 1.5, 0.05) var park_friction: float = 0.55
## Atrito com o freio de mão: 0,75 segura até uns 36 graus. Lama e água reduzem os dois.
@export_range(0.0, 1.5, 0.05) var handbrake_friction: float = 0.75

@export_category("Manual Roll")
## Aceleração angular em rad/s²; torque calculado a partir da inércia do corpo.
@export_range(0.0, 20.0) var air_roll_strength: float = 8.0
## Limite do giro comandado com A/D, em rad/s, também usado na recuperação.
@export_range(0.5, 8.0) var air_max_angular_speed: float = 4.5
@export_range(0.0, 60.0) var recovery_strength: float = 24.0

@export_category("Fall Recovery")
## Altura global (m) abaixo da qual a van é reposicionada como no R. Fica bem abaixo do
## relevo mais baixo e não limita o mapa; reajuste ao ampliar o mundo.
@export var fall_recovery_height: float = -30.0

@export_category("Suspension")
## Rigidez por unidade de massa apoiada; amortecimento calculado automaticamente.
@export_range(60.0, 200.0) var suspension_strength: float = 120.0

# Geometria compartilhada pelas quatro rodas; não são ajustes de dirigibilidade.
const WHEEL_RADIUS: float = 0.45
const SUSPENSION_LENGTH: float = 0.38
# Apenas estende a consulta acima da roda; não aumenta o curso nem a força da suspensão.
const RAY_ORIGIN_OFFSET: float = 0.6
const MIN_GROUND_DOT: float = 0.35

const WATER_DRAG: float = 0.8
const WATER_ACCELERATION_MULTIPLIER: float = 0.6
const WATER_MAX_SPEED: float = 8.0
const WATER_TURBO_MAX_SPEED: float = 10.0
const WATER_STEERING_MULTIPLIER: float = 0.75
# Potência aprovada em lama e água, a mesma de antes da nova curva do motor.
const WET_ACCELERATION: float = 9.0
const WET_TURBO_MULTIPLIER: float = 2.0
const MUD_POWER: float = 0.78
const MUD_DRAG: float = 0.42
const WATER_SURFACE_DRAG: float = 0.12

# Acima da velocidade nominal o motor perde o empurrão ao longo desta fração.
const OVERRUN: float = 0.12
# Subida e descida do turbo, em 1/s: sem degraus ao ligar e ao acabar.
const TURBO_RISE: float = 4.0
const TURBO_FALL: float = 2.0
# Trava de segurança para situações extremas; a condução normal fica bem abaixo.
const SPEED_LIMIT: float = 55.0
# Turbo no ar: parcela da força que pode apontar para cima e faixa final em que ele perde fôlego.
const AIR_TURBO_LIFT: float = 0.7
const AIR_TURBO_FADE: float = 0.15
## Velocidade aparente das rodas (m/s) quando o motor está ligado à bomba.
const BENCH_WHEEL_SPEED: float = 14.0

# Derrapagem: entra depressa, devolve a aderência aos poucos e só vale em movimento.
const DRIFT_RISE: float = 10.0
const DRIFT_FALL: float = 2.2
const DRIFT_MIN_SPEED: float = 2.0
const DRIFT_FULL_SPEED: float = 7.0
# Freio de mão em movimento (WP-10.1): solta a traseira sem matar o embalo. Com o acelerador apertado o
# motor segue empurrando (HANDBRAKE_DRIVE) e o freio morde só uma fração (HANDBRAKE_DRIVE_BITE).
const HANDBRAKE_DRIVE: float = 1.0
const HANDBRAKE_DRIVE_BITE: float = 0.2
# Sem acelerar, em velocidade, o freio de mão morde um pouco menos que antes (era 0,3).
const HANDBRAKE_COAST_BITE: float = 0.22
# Depois de soltar o freio de mão a aderência volta devagar enquanto o jogador segue acelerando,
# esterçando e escorregando; sem uma dessas três coisas volta na taxa normal.
const DRIFT_HOLD_FALL: float = 0.2
const DRIFT_HOLD_STEER: float = 0.3
const DRIFT_HOLD_SLIDE: float = 2.5
const DRIFT_HOLD_SPEED: float = 9.0
# Esterçar para dentro da derrapagem perde força entre estes ângulos (graus): a van não roda sozinha.
const DRIFT_YAW_EASE_FROM: float = 38.0
const DRIFT_YAW_EASE_TO: float = 78.0
# Teto da força lateral e da parcela dela que inclina a carroceria, em m/s².
const MAX_LATERAL: float = 26.0
const ROLL_LATERAL: float = 13.0

# Abaixo da primeira velocidade a van estaciona; só volta a rolar acima da segunda.
const PARK_SPEEDS := Vector2(2.5, 4.0)
const HANDBRAKE_PARK_SPEEDS := Vector2(3.5, 5.0)

# Pisos secos fora da estrada (informados por surface_source). "PACE" escala a velocidade em que
# o motor empata: pasto segura um pouco e escorrega mais; rocha segura e agarra.
enum Surface { DIRT, GRASS, ROCK, ASPHALT }
# Asfalto do complexo de drift (WP-11B): rola solto, agarra um pouco mais rodando reto e um pouco menos
# de lado, e a derrapagem sustentada demora mais a voltar a agarrar. Fora dele nada muda.
const ASPHALT_PACE: float = 1.04
const ASPHALT_ROLLING: float = -0.2
const ASPHALT_GRIP: float = 1.08
const ASPHALT_DRIFT_GRIP: float = 0.88
const ASPHALT_HOLD: float = 0.7
const GRASS_PACE: float = 0.91
const GRASS_ROLLING: float = 0.45
const GRASS_GRIP: float = 0.78
const ROCK_PACE: float = 0.87
const ROCK_ROLLING: float = 0.25
const ROCK_GRIP: float = 1.15

## Opcional: objeto com surface_at(posição) -> Surface. Sem ele, tudo é terra.
var surface_source: RefCounted
var in_mud: bool = false
var in_water: bool = false
var ground_contacts: int = 0
var player_input_enabled: bool = true
## Motor ligado a outra máquina (a bomba da captação): a van fica presa pelo atrito de
## estacionamento, mas acelerador e turbo continuam vivos para som, escape e rodas girando.
var drive_locked: bool = false
var _ground_normal: Vector3 = Vector3.UP
var _steering: float = 0.0
var _mud_weight: float = 0.0
var _grass_weight: float = 0.0
var _rock_weight: float = 0.0
var _asphalt_weight: float = 0.0
var _turbo_weight: float = 0.0
var _drift_weight: float = 0.0
var _parked: bool = false
var _hold_weight: float = 0.0
# Soma das forças de suspensão do passo, para o estacionamento compensá-las.
var _support_force: Vector3 = Vector3.ZERO
var _wheel_spin: float = 0.0
var _reset_requested: bool = false
var _force_recovery: bool = false
var _recovering: bool = false
var _spawn_transform: Transform3D
# Destino do reposicionamento quando não há chão sob a van; começa no ponto de partida.
var _recovery_transform: Transform3D
var _wheel_visuals: Array[Node3D] = []

@onready var _rays: Array[RayCast3D] = [
	$WheelFrontLeft, $WheelFrontRight, $WheelRearLeft, $WheelRearRight
]


func _ready() -> void:
	turbo_energy = turbo_energy_max
	_spawn_transform = global_transform
	_recovery_transform = _spawn_transform
	# Contatos da carroceria distinguem um salto de uma van tombada no chão.
	max_contacts_reported = 4
	for ray in _rays:
		# Atualizados explicitamente na integração, sem uma segunda consulta automática.
		ray.enabled = false
		ray.target_position = Vector3.DOWN * (SUSPENSION_LENGTH + WHEEL_RADIUS + RAY_ORIGIN_OFFSET)
		ray.add_exception(self)
		_wheel_visuals.append(ray.get_node("WheelVisual"))


func _physics_process(_delta: float) -> void:
	if player_input_enabled and Input.is_action_just_pressed("reset_vehicle"):
		reset_vehicle()
	elif global_position.y < fall_recovery_height:
		# Caiu para fora do mundo: mesmo caminho do R (sem chão abaixo, volta ao ponto inicial).
		reset_vehicle()


func set_player_input_enabled(enabled: bool) -> void:
	player_input_enabled = enabled
	if not enabled:
		# Neutraliza comandos armazenados, sem mudar velocidades ou apoio físico.
		drive_locked = false
		_steering = 0.0
		_recovering = false
		_reset_requested = false
		_force_recovery = false
		turbo_active = false
		turbo_airborne = false


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _reset_requested:
		turbo_active = false
		turbo_airborne = false
		turbo_recharging = false
		_apply_reset(state)
		return

	var delta: float = state.step
	if state.linear_velocity.length_squared() > SPEED_LIMIT * SPEED_LIMIT:
		state.linear_velocity = state.linear_velocity.limit_length(SPEED_LIMIT)
	_steering = move_toward(
		_steering, Input.get_axis("steer_right", "steer_left") if player_input_enabled else 0.0, steering_response * delta
	)
	_mud_weight = move_toward(_mud_weight, 1.0 if in_mud else 0.0, 3.0 * delta)
	var rolling_speed: float = state.linear_velocity.dot(-state.transform.basis.z)
	if drive_locked and player_input_enabled:
		rolling_speed = Input.get_action_strength("accelerate") * BENCH_WHEEL_SPEED
	_wheel_spin = wrapf(_wheel_spin + rolling_speed * delta / WHEEL_RADIUS, -PI, PI)

	var supported: bool = _update_suspension(state)
	var forward: Vector3 = (-state.transform.basis.z).slide(_ground_normal).normalized()
	var throttle: float = Input.get_axis("reverse", "accelerate") if player_input_enabled else 0.0
	var can_propulse: bool = (
		supported and throttle > 0.0 and not (player_input_enabled and Input.is_action_pressed("handbrake"))
		and state.linear_velocity.dot(forward) * throttle >= -0.15
	)
	# Sem apoio, o botão basta: um solavanco ou um salto não apagam o turbo, e dá para acendê-lo em
	# pleno voo. De lado ou de teto encostada em algo, não; nem logo após o R, nem presa à bomba.
	if supported:
		_air_boost_ready = true
	var can_fly: bool = (
		not supported and _air_boost_ready and not drive_locked
		and (state.get_contact_count() == 0 or state.transform.basis.y.y > 0.5)
	)
	_prepare_turbo(can_propulse or can_fly)
	turbo_airborne = turbo_active and not supported
	_turbo_weight = move_toward(
		_turbo_weight, 1.0 if turbo_active else 0.0, (TURBO_RISE if turbo_active else TURBO_FALL) * delta
	)
	var handbrake: bool = player_input_enabled and Input.is_action_pressed("handbrake")
	_drift_weight = move_toward(
		_drift_weight, 1.0 if handbrake else 0.0, (DRIFT_RISE if handbrake else _drift_fall_rate(state, supported, throttle)) * delta
	)
	if supported:
		_read_surface(delta)
		_apply_handling(state)
	else:
		# No ar, capotada ou sem apoio nada segura a van.
		_parked = false
		_hold_weight = 0.0
		if turbo_airborne:
			_apply_air_turbo(state)
	_update_turbo_energy(delta)
	_apply_manual_roll(state)
	if in_water:
		# Resistência somente horizontal, sem frear a queda ou o salto.
		var horizontal_velocity := Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
		state.apply_central_force(
			-horizontal_velocity * mass * (1.0 - exp(-WATER_DRAG * delta)) / delta
		)


# Taxa com que a aderência volta depois do freio de mão. Acelerando, esterçando e ainda escorregando em
# velocidade, o drift segue vivo; ao endireitar, aliviar o acelerador ou perder a derrapagem, volta ao normal.
func _drift_fall_rate(state: PhysicsDirectBodyState3D, supported: bool, throttle: float) -> float:
	if not supported or _drift_weight <= 0.0 or throttle <= 0.0 or absf(_steering) < DRIFT_HOLD_STEER:
		return DRIFT_FALL
	var forward: Vector3 = (-state.transform.basis.z).slide(_ground_normal).normalized()
	var right: Vector3 = forward.cross(_ground_normal).normalized()
	var ground_velocity: Vector3 = state.linear_velocity.slide(_ground_normal)
	if ground_velocity.length() < DRIFT_HOLD_SPEED or absf(ground_velocity.dot(right)) < DRIFT_HOLD_SLIDE:
		return DRIFT_FALL
	return DRIFT_HOLD_FALL * lerpf(1.0, ASPHALT_HOLD, _asphalt_weight)


# Empurrão no centro, sem torque, ao longo do nariz: giros e mortais continuam do jeito do jogador.
# Perde fôlego perto da velocidade máxima do turbo e nunca vence a gravidade.
func _apply_air_turbo(state: PhysicsDirectBodyState3D) -> void:
	var nose: Vector3 = -state.transform.basis.z
	var along: float = state.linear_velocity.dot(nose)
	var breath: float = clampf((turbo_max_speed - along) / (turbo_max_speed * AIR_TURBO_FADE), 0.0, 1.0)
	var thrust: Vector3 = nose * (air_turbo_acceleration * _turbo_weight * breath)
	if thrust.y > 0.0:
		thrust.y *= AIR_TURBO_LIFT
	state.apply_central_force(thrust * mass)


func _prepare_turbo(can_propulse: bool) -> void:
	var pressed: bool = player_input_enabled and Input.is_action_pressed("turbo")
	if turbo_energy_enabled and turbo_blocked:
		if not pressed:
			_turbo_released_after_empty = true
		if _turbo_released_after_empty and turbo_energy >= minf(turbo_reactivation_energy, turbo_energy_max):
			turbo_blocked = false
	turbo_active = can_propulse and pressed and (
		not turbo_energy_enabled or (not turbo_blocked and turbo_energy > 0.0)
	)


func _update_turbo_energy(delta: float) -> void:
	turbo_recharging = false
	if not turbo_energy_enabled:
		return
	if turbo_active:
		turbo_energy = maxf(0.0, turbo_energy - turbo_consumption * delta)
		_turbo_idle_time = 0.0
		if turbo_energy <= 0.0:
			turbo_active = false
			turbo_blocked = true
			_turbo_released_after_empty = false
		return
	# Só recarrega a fração do passo que ficou além da espera configurada.
	var remaining_delay: float = maxf(0.0, turbo_recharge_delay - _turbo_idle_time)
	_turbo_idle_time = minf(_turbo_idle_time + delta, turbo_recharge_delay)
	var recharge_time: float = maxf(0.0, delta - remaining_delay)
	if recharge_time > 0.0 and turbo_energy < turbo_energy_max:
		turbo_recharging = true
		turbo_energy = minf(turbo_energy_max, turbo_energy + turbo_recharge_rate * recharge_time)


func _update_suspension(state: PhysicsDirectBodyState3D) -> bool:
	ground_contacts = 0
	_support_force = Vector3.ZERO
	var normal_sum: Vector3 = Vector3.ZERO
	var wheel_mass: float = mass / 4.0
	var spring: float = wheel_mass * suspension_strength
	var damper: float = 2.0 * sqrt(spring * wheel_mass) * 0.85
	var max_force: float = wheel_mass * state.total_gravity.length() * 5.0
	var body_up: Vector3 = state.transform.basis.y

	for i in _rays.size():
		var ray: RayCast3D = _rays[i]
		ray.force_raycast_update()
		var length: float = SUSPENSION_LENGTH
		if ray.is_colliding():
			var normal: Vector3 = ray.get_collision_normal()
			# Paredes e teto não viram piso nem recebem assistência de direção.
			if normal.dot(Vector3.UP) > MIN_GROUND_DOT and normal.dot(body_up) > 0.25:
				var hit: Vector3 = ray.get_collision_point()
				length = clampf(
					ray.global_position.distance_to(hit) - WHEEL_RADIUS - RAY_ORIGIN_OFFSET,
					0.0, SUSPENSION_LENGTH
				)
				var offset: Vector3 = hit - state.transform.origin
				var point_velocity: Vector3 = state.linear_velocity + state.angular_velocity.cross(
					offset - state.center_of_mass
				)
				var force: float = spring * (SUSPENSION_LENGTH - length)
				force -= damper * point_velocity.dot(normal)
				var push: Vector3 = normal * clampf(force, 0.0, max_force)
				state.apply_force(push, offset)
				_support_force += push
				ground_contacts += 1
				normal_sum += normal

		var visual: Node3D = _wheel_visuals[i]
		visual.position = Vector3.DOWN * (length + RAY_ORIGIN_OFFSET)
		# O cilindro gira em torno do próprio centro, sem deslocamento excêntrico.
		var steer_angle: float = _steering * 0.38 if i < 2 else 0.0
		visual.basis = Basis(Vector3.UP, steer_angle) * Basis(Vector3.RIGHT, -_wheel_spin)
		visual.basis *= Basis(Vector3.FORWARD, PI / 2.0)

	# Duas rodas ainda sustentam a direção, mesmo quando são do mesmo lado.
	if ground_contacts < 2:
		return false
	var support_normal: Vector3 = normal_sum.normalized()
	_ground_normal = _ground_normal.lerp(
		support_normal, 1.0 - exp(-12.0 * state.step)
	).normalized()
	return body_up.dot(support_normal) > 0.5


func _apply_handling(state: PhysicsDirectBodyState3D) -> void:
	var forward: Vector3 = (-state.transform.basis.z).slide(_ground_normal).normalized()
	var right: Vector3 = forward.cross(_ground_normal).normalized()
	var speed: float = state.linear_velocity.dot(forward)
	var side_speed: float = state.linear_velocity.dot(right)
	var throttle: float = Input.get_axis("reverse", "accelerate") if player_input_enabled and not drive_locked else 0.0
	var handbrake: bool = player_input_enabled and Input.is_action_pressed("handbrake")
	var ground_speed: float = state.linear_velocity.slide(_ground_normal).length()
	var next_speed: float = speed

	if handbrake:
		# Freia mais em baixa, para segurar; em movimento sobra embalo para derrapar.
		var bite: float = lerpf(0.6, HANDBRAKE_COAST_BITE, smoothstep(4.0, 10.0, ground_speed))
		# Acelerando para a frente, o freio só solta a traseira: o motor segue empurrando e o freio morde
		# pouco. Em baixa velocidade nada muda (a van continua segura na rampa).
		var power: float = smoothstep(4.0, 9.0, ground_speed) if throttle > 0.0 and speed > 0.0 else 0.0
		next_speed = move_toward(speed, 0.0, braking * bite * lerpf(1.0, HANDBRAKE_DRIVE_BITE, power) * state.step)
		if power > 0.0:
			next_speed += throttle * _drive_thrust(speed, true) * HANDBRAKE_DRIVE * power * state.step
			next_speed = move_toward(next_speed, 0.0, _surface_resistance(absf(speed)) * power * state.step)
	elif not is_zero_approx(throttle) and speed * throttle < -0.15:
		# W/S primeiro param o movimento contrário, sem ultrapassar o zero.
		next_speed = move_toward(speed, 0.0, braking * state.step)
	else:
		if not is_zero_approx(throttle):
			next_speed += throttle * _drive_thrust(speed * signf(throttle), throttle > 0.0) * state.step
		# A resistência da superfície atua no plano de apoio, nunca no salto.
		next_speed = move_toward(next_speed, 0.0, _surface_resistance(absf(speed)) * state.step)

	var drift: float = _drift_weight * smoothstep(DRIFT_MIN_SPEED, DRIFT_FULL_SPEED, ground_speed)
	var lateral_grip: float = lerpf(grip, drift_grip, drift)
	lateral_grip *= lerpf(1.0, lerpf(0.35, 0.5, drift), _mud_weight)
	lateral_grip *= lerpf(1.0, GRASS_GRIP, _grass_weight) * lerpf(1.0, ROCK_GRIP, _rock_weight)
	lateral_grip *= lerpf(1.0, lerpf(ASPHALT_GRIP, ASPHALT_DRIFT_GRIP, drift), _asphalt_weight)
	if in_water:
		lateral_grip = maxf(lateral_grip, grip)
	var side_acceleration: float = clampf(
		-side_speed * (1.0 - exp(-lateral_grip * state.step)) / state.step, -MAX_LATERAL, MAX_LATERAL
	)
	var forward_acceleration: float = (next_speed - speed) / state.step

	_update_parking(handbrake or is_zero_approx(throttle), handbrake, ground_speed, state.step)
	if _hold_weight > 0.0:
		# Atrito estático: anula neste passo a velocidade no plano, a gravidade e o que sobra da
		# suspensão, até onde a aderência alcança. Além disso (rampa extrema, batida) a van desliza.
		var needed: Vector3 = -(
			state.linear_velocity.slide(_ground_normal) / state.step
			+ (state.total_gravity + _support_force / mass).slide(_ground_normal)
		)
		var friction: float = (handbrake_friction if handbrake else park_friction) * _adhesion()
		needed = needed.limit_length(friction * absf(state.total_gravity.dot(_ground_normal)))
		forward_acceleration = lerpf(forward_acceleration, needed.dot(forward), _hold_weight)
		side_acceleration = lerpf(side_acceleration, needed.dot(right), _hold_weight)

	state.apply_central_force(forward * forward_acceleration * mass)
	# A mesma aderência lateral inclina a carroceria; o excesso fica central para um
	# tranco de aderência não capotar a van. Aceleração e turbo também são centrais.
	var rolling: float = clampf(side_acceleration, -ROLL_LATERAL, ROLL_LATERAL)
	state.apply_force(right * rolling * mass, state.center_of_mass - _ground_normal * roll_leverage)
	state.apply_central_force(right * (side_acceleration - rolling) * mass)

	var turn_limit: float = steering_strength / (1.0 + absf(speed) * 0.035)
	turn_limit *= lerpf(1.0, lerpf(1.25, 1.55, _mud_weight), _drift_weight)
	if in_water:
		turn_limit *= WATER_STEERING_MULTIPLIER
	var target_yaw: float = _steering * minf(absf(speed) * 0.2, turn_limit) * signf(speed)
	# Esterçar para dentro de uma derrapagem já aberta perde força: o drift fica controlável, não vira peão.
	if _steering * side_speed > 0.0 and _drift_weight > 0.0:
		var slip: float = rad_to_deg(atan2(absf(side_speed), maxf(absf(speed), 0.5)))
		target_yaw *= 1.0 - 0.85 * smoothstep(DRIFT_YAW_EASE_FROM, DRIFT_YAW_EASE_TO, slip) * _drift_weight
	var yaw: float = state.angular_velocity.dot(_ground_normal)
	var yaw_acceleration: float = clampf((target_yaw - yaw) * steering_response, -4.0, 4.0)
	var angular_acceleration: Vector3 = _ground_normal * yaw_acceleration

	# A assistência diminui pelo ângulo, sem cortes ao alternar entre duas e quatro rodas.
	var body_up: Vector3 = state.transform.basis.y
	var max_tilt: float = deg_to_rad(stability_max_angle)
	var assistance: float = smoothstep(cos(max_tilt), cos(max_tilt * 0.5), body_up.dot(_ground_normal))
	var tilt_velocity: Vector3 = state.angular_velocity.slide(_ground_normal)
	angular_acceleration += (
		body_up.cross(_ground_normal) * stability
		- tilt_velocity * 2.0 * sqrt(stability)
	) * assistance
	state.apply_torque(state.inverse_inertia_tensor.inverse() * angular_acceleration.limit_length(12.0))


# Empurrão disponível no sentido do comando, em m/s² ("along" = velocidade nesse sentido).
func _drive_thrust(along: float, ahead: bool) -> float:
	var pace: float = lerpf(1.0, GRASS_PACE, _grass_weight) * lerpf(1.0, ROCK_PACE, _rock_weight) * lerpf(1.0, ASPHALT_PACE, _asphalt_weight)
	var push: float = (
		_engine_curve(along, acceleration, max_speed * pace) if ahead
		else _engine_curve(along, acceleration * 0.7, reverse_speed)
	)
	if ahead and _turbo_weight > 0.0:
		var top: float = maxf(max_speed, turbo_max_speed) * pace
		push = lerpf(push, _engine_curve(along, acceleration * turbo_multiplier, top), _turbo_weight)
	# Lama e água usam o empurrão constante aprovado; quem limita ali é o arrasto delas.
	var wet: float = WET_ACCELERATION * lerpf(1.0, WET_TURBO_MULTIPLIER, _turbo_weight) * (1.0 if ahead else 0.7)
	push = lerpf(push, wet * MUD_POWER, _mud_weight)
	if in_water:
		var limit: float = (
			lerpf(WATER_MAX_SPEED, WATER_TURBO_MAX_SPEED, _turbo_weight) if ahead else reverse_speed * 0.5
		)
		push = wet * WATER_ACCELERATION_MULTIPLIER * clampf((limit - along) * 2.0, 0.0, 1.0)
	return push


# Forte parado, decrescente com a velocidade, igual à resistência em "top" e nulo pouco depois.
func _engine_curve(along: float, launch: float, top: float) -> float:
	var balance: float = rolling_resistance + air_drag * top * top
	if along >= top:
		return balance * clampf(1.0 - (along - top) / (top * OVERRUN), 0.0, 1.0)
	var ratio: float = maxf(along, 0.0) / top
	return balance + (maxf(launch, balance) - balance) * (1.0 - ratio * ratio * ratio)


# Resistência oposta ao movimento, em m/s². Lama e água mantêm o arrasto proporcional aprovado.
func _surface_resistance(speed: float) -> float:
	if in_water:
		return WATER_SURFACE_DRAG * speed
	var dry: float = (
		rolling_resistance + GRASS_ROLLING * _grass_weight + ROCK_ROLLING * _rock_weight
		+ ASPHALT_ROLLING * _asphalt_weight + air_drag * speed * speed
	)
	return lerpf(dry, MUD_DRAG * speed, _mud_weight)


# Quanto do atrito de estacionamento o piso sustenta.
func _adhesion() -> float:
	if in_water:
		return 0.75
	return (
		lerpf(1.0, 0.45, _mud_weight) * lerpf(1.0, 0.92, _grass_weight)
		* lerpf(1.0, ROCK_GRIP, _rock_weight)
	)


func _update_parking(resting: bool, handbrake: bool, ground_speed: float, delta: float) -> void:
	if not resting:
		# Acelerar solta na hora, para a partida não esperar.
		_parked = false
		_hold_weight = 0.0
		return
	var speeds: Vector2 = HANDBRAKE_PARK_SPEEDS if handbrake else PARK_SPEEDS
	_parked = ground_speed < (speeds.y if _parked else speeds.x)
	_hold_weight = move_toward(_hold_weight, 1.0 if _parked else 0.0, (6.0 if _parked else 12.0) * delta)


# Mistura os pisos secos aos poucos, para a troca não dar tranco.
func _read_surface(delta: float) -> void:
	var surface: int = Surface.DIRT
	if surface_source != null:
		surface = surface_source.surface_at(global_position)
	_grass_weight = move_toward(_grass_weight, 1.0 if surface == Surface.GRASS else 0.0, 4.0 * delta)
	_rock_weight = move_toward(_rock_weight, 1.0 if surface == Surface.ROCK else 0.0, 4.0 * delta)
	_asphalt_weight = move_toward(_asphalt_weight, 1.0 if surface == Surface.ASPHALT else 0.0, 4.0 * delta)


func _apply_manual_roll(state: PhysicsDirectBodyState3D) -> void:
	if ground_contacts >= 3:
		_recovering = false
	var roll_input: float = Input.get_axis("steer_right", "steer_left") if player_input_enabled else 0.0
	if is_zero_approx(roll_input):
		return
	var body_contact: bool = state.get_contact_count() > 0
	if (
		ground_contacts < 3 and body_contact and state.transform.basis.y.dot(Vector3.UP) < 0.5
		and state.linear_velocity.length() < 2.0
	):
		_recovering = true
	# Permite pausar e retomar a tentativa; sem A/D nunca aplica torque de recuperação.
	var recovering: bool = (
		_recovering and (body_contact or ground_contacts > 0)
		and state.linear_velocity.length() < 2.0
	)
	# Curva sobre duas rodas não é voo: não mistura roll aéreo com a força lateral.
	var airborne: bool = ground_contacts < 2 and not body_contact
	if not recovering and not airborne:
		return
	var axis: Vector3 = state.transform.basis.z
	var strength: float = recovery_strength if recovering else air_roll_strength
	var roll_speed: float = state.angular_velocity.dot(axis)
	var roll_acceleration: float = clampf(
		(roll_input * air_max_angular_speed - roll_speed) / state.step, -strength, strength
	)
	state.apply_torque(state.inverse_inertia_tensor.inverse() * axis * roll_acceleration)


func reset_vehicle() -> void:
	# A alteração do estado físico acontece somente na próxima integração.
	_reset_requested = true


## Define onde a van reaparece quando cai fora do mapa (por exemplo, o último serviço concluído).
func set_recovery_point(point: Transform3D) -> void:
	_recovery_transform = point


## Reposiciona direto no ponto de recuperação, mesmo com chão sob a van (limites do mapa e
## destravamento). Usa o mesmo caminho do R.
func recover_to_point() -> void:
	_force_recovery = true
	reset_vehicle()


## Verdadeiro entre o pedido de reposicionamento e sua aplicação na integração seguinte.
func is_reset_pending() -> bool:
	return _reset_requested


func _apply_reset(state: PhysicsDirectBodyState3D) -> void:
	var position_now: Vector3 = state.transform.origin
	var query := PhysicsRayQueryParameters3D.create(
		position_now + Vector3.UP * 3.0, position_now + Vector3.DOWN * 10.0,
		collision_mask, [get_rid()]
	)
	query.collide_with_areas = false
	var hit: Dictionary = state.get_space_state().intersect_ray(query)
	var reset_transform: Transform3D = _recovery_transform
	if not _force_recovery and not hit.is_empty() and hit.normal.dot(Vector3.UP) > MIN_GROUND_DOT:
		var forward: Vector3 = (-state.transform.basis.z).slide(Vector3.UP)
		var heading: float = _recovery_transform.basis.get_euler().y
		if forward.length_squared() > 0.01:
			heading = atan2(-forward.x, -forward.z)
		reset_transform = Transform3D(Basis(Vector3.UP, heading), hit.position + Vector3.UP * 1.25)
	else:
		in_mud = false
		in_water = false
	state.transform = reset_transform
	state.linear_velocity = Vector3.ZERO
	state.angular_velocity = Vector3.ZERO
	state.sleeping = false
	_steering = 0.0
	_wheel_spin = 0.0
	_turbo_weight = 0.0
	_drift_weight = 0.0
	_parked = false
	_hold_weight = 0.0
	_ground_normal = Vector3.UP
	ground_contacts = 0
	_reset_requested = false
	_force_recovery = false
	_recovering = false
	_air_boost_ready = false
	reset_physics_interpolation()


func enter_mud() -> void:
	in_mud = true


func exit_mud() -> void:
	in_mud = false


func enter_water() -> void:
	in_water = true


func exit_water() -> void:
	in_water = false
