extends Node
## Motor V8 da LG-01 (WP-05). Um modelo simples de rotação, carga e marchas, só sonoro, cruza doze
## loops (seis rotações, com e sem carga) gerados por tools/audio/build_audio_library.gd. Todos os
## loops tocam juntos e na mesma fase: a altura de cada um é rotação / rotação do loop, então as
## explosões coincidem e a troca entre vizinhos não "bate". Nada é enviado à van.

const Kit = preload("res://audio/audio_kit.gd")
const VanState = preload("res://audio/van_state.gd")

## Rotação de cada loop, a mesma da ferramenta de geração.
const BANDS: Array[float] = [700.0, 1100.0, 1650.0, 2400.0, 3400.0, 4600.0]

## Emitido a cada troca de marcha: nova marcha (1 = primeira) e sentido.
signal gear_changed(gear: int, upshift: bool)

@export_category("Rotação")
@export_range(500.0, 1000.0) var idle_rpm: float = 700.0
@export_range(4000.0, 6000.0) var redline_rpm: float = 5000.0
## Rotação ao sair parado com o acelerador no fundo (patina o conversor).
@export_range(1000.0, 4000.0) var launch_rpm: float = 2500.0
## Rotação extra com força numa subida, na lama e na água.
@export_range(0.0, 2500.0) var climb_rpm: float = 1000.0
@export_range(0.0, 3000.0) var mud_rpm: float = 1500.0
@export_range(0.0, 2000.0) var water_rpm: float = 600.0
## Rotação livre com o acelerador no ar.
@export_range(2000.0, 5500.0) var air_rpm: float = 4300.0
@export_range(0.0, 1000.0) var turbo_rpm: float = 350.0
## Velocidade de subida e descida da rotação, em 1/s.
@export_range(1.0, 30.0) var rise_rate: float = 7.0
@export_range(0.5, 20.0) var fall_rate: float = 3.2

@export_category("Marchas")
## Velocidade (m/s) em que cada marcha chega à rotação máxima. O tamanho define quantas são.
@export var gear_speeds := PackedFloat32Array([10.5, 18.0, 27.0, 41.0])
## Rotação em que sobe de marcha, com pouco e com todo o acelerador.
@export var upshift_rpm := Vector2(2300.0, 4350.0)
## Rotação em que reduz, em condução leve e pisando fundo.
@export var downshift_rpm := Vector2(1250.0, 2100.0)
@export_range(0.2, 3.0) var shift_interval: float = 0.9
@export_range(0.1, 0.8) var shift_cut_time: float = 0.22

@export_category("Mixagem")
@export_range(-30.0, 0.0) var volume_db: float = -8.0
## Quanto o volume cai sem carga e na marcha lenta, em dB.
@export_range(0.0, 15.0) var unload_db: float = 5.0
@export_range(0.0, 10.0) var low_rpm_db: float = 3.0
@export_range(-30.0, 0.0) var pop_db: float = -12.0
## Chance de estalos no escapamento ao tirar o pé em alta rotação.
@export_range(0.0, 1.0) var pop_chance: float = 0.65
@export_range(-30.0, 0.0) var shift_db: float = -14.0

var rpm: float = 700.0
## Esforço do motor, 0 (solto) a 1 (força total).
var engine_load: float = 0.0
## Marcha atual a partir de 0; -1 é a ré.
var gear: int = 0

var _players: Array[AudioStreamPlayer] = []
var _pop: AudioStreamPlayer
var _shift: AudioStreamPlayer
var _pops: Array[AudioStream] = []
var _since_shift: float = 99.0
var _cut: float = 0.0
var _previous_drive: float = 0.0
var _pop_queue: Array[float] = []
var _clock: float = 0.0
var _playing: bool = false
# Logo após um vínculo ou reposicionamento a marcha é escolhida pela velocidade, sem cascata.
var _sync_gear: bool = true


func _ready() -> void:
	for band: float in BANDS:
		for suffix: String in ["off", "on"]:
			_players.append(Kit.player(self, Kit.loop("engine/v8_%d_%s.wav" % [int(band), suffix]), &"Vehicle"))
	for i in 4:
		_pops.append(Kit.sound("engine/pop_%d.wav" % (i + 1)))
	_pop = Kit.player(self, _pops[0], &"Vehicle", 4)
	_shift = Kit.player(self, Kit.sound("engine/shift.wav"), &"Vehicle", 2)


## Volta à marcha lenta sem som (reposicionamento, vínculo novo).
func reset() -> void:
	rpm = idle_rpm
	engine_load = 0.0
	gear = 0
	_since_shift = 99.0
	_cut = 0.0
	_previous_drive = 0.0
	_pop_queue.clear()
	_sync_gear = true


func stop() -> void:
	_playing = false
	for node: AudioStreamPlayer in _players:
		node.stop()
	_pop.stop()
	_shift.stop()


## Um passo do modelo. "presence" (0..1) é o fade de ligar e desligar o motor.
func step(state: VanState, delta: float, presence: float) -> void:
	_clock += delta
	if state.jumped:
		reset()
	_update_model(state, delta)
	_update_pops(delta, presence)
	_mix(presence)


func _update_model(state: VanState, delta: float) -> void:
	var braking: bool = state.throttle * state.forward_speed < -0.6
	var drive: float = 0.0 if braking else absf(state.throttle)
	var backwards: bool = state.forward_speed < -0.8 or (state.throttle < -0.1 and state.forward_speed < 0.8)
	var airborne: bool = state.free_time > 0.15
	var mud: float = state.ground_share[VanState.Ground.MUD]
	var water: float = state.ground_share[VanState.Ground.WATER]
	_since_shift += delta
	_cut = maxf(0.0, _cut - delta)

	if backwards:
		gear = -1
	elif gear < 0:
		gear = 0
	if _sync_gear and not state.jumped:
		_sync_gear = false
		while gear >= 0 and gear < gear_speeds.size() - 1 and state.speed / gear_speeds[gear] * redline_rpm > upshift_rpm.y * 0.85:
			gear += 1
	if gear >= 0 and not airborne:
		_decide_gear(state.speed, drive, mud > 0.2 or water > 0.3)

	var road: float = state.speed / (9.0 if gear < 0 else gear_speeds[gear]) * (3200.0 if gear < 0 else redline_rpm)
	var target: float
	var target_load: float
	if airborne:
		# Rodas livres: a rotação segue o pé, não a velocidade, e o motor soa solto.
		# Sem o pé, o motor solto cai para perto da lenta.
		target = lerpf(idle_rpm, air_rpm, drive) if drive > 0.05 else idle_rpm + 250.0
		target_load = drive * 0.3
	else:
		var slow: float = 1.0 - smoothstep(1.0, 13.0, state.speed)
		var climb: float = clampf(state.slope * 2.8, 0.0, 1.0) * drive
		target = maxf(road, idle_rpm + (launch_rpm - idle_rpm) * drive * slow)
		target += climb_rpm * climb * (1.0 - smoothstep(14.0, 26.0, state.speed))
		if mud > 0.0:
			# Patinando: gira muito para pouco avanço, com trancos.
			var flutter: float = 160.0 * sin(_clock * 23.0) + 110.0 * sin(_clock * 37.0)
			target = lerpf(target, maxf(target, idle_rpm + (mud_rpm + 900.0 * slow) * drive + flutter * drive), mud)
		target += water_rpm * water * drive
		target_load = drive * clampf(0.66 + 0.34 * maxf(maxf(climb, slow), maxf(mud, water)), 0.0, 1.0)
	if state.turbo:
		target += turbo_rpm
		target_load = 1.0
	if _cut > 0.0:
		target_load = minf(target_load, 0.15)
	target = clampf(target, idle_rpm, redline_rpm + turbo_rpm)

	var rate: float = rise_rate if target > rpm else fall_rate
	if airborne:
		rate = rise_rate * 0.8 if target > rpm else fall_rate * 1.3
	elif _since_shift < 0.35:
		rate = 12.0
	rpm = Kit.approach(rpm, target, rate, delta)
	engine_load = Kit.approach(engine_load, target_load, 14.0 if target_load > engine_load else 7.0, delta)

	# Tirou o pé em alta: o escapamento estala.
	if _previous_drive > 0.6 and drive < 0.1 and rpm > 2700.0 and _pop_queue.is_empty() and randf() < pop_chance:
		var at: float = 0.08
		for i in randi_range(2, 4):
			_pop_queue.append(at)
			at += randf_range(0.07, 0.22)
	_previous_drive = drive


func _decide_gear(speed: float, drive: float, heavy: bool) -> void:
	if speed < 1.2:
		gear = 0
		return
	var last: int = gear_speeds.size() - 1
	if heavy:
		last = mini(last, 1)
		gear = mini(gear, last)
	if _since_shift < shift_interval * (1.8 if heavy else 1.0):
		return
	var here: float = speed / gear_speeds[gear] * redline_rpm
	if gear < last and drive > 0.1 and here > lerpf(upshift_rpm.x, upshift_rpm.y, drive):
		_change(gear + 1, true)
	elif gear > 0:
		var floor_rpm: float = downshift_rpm.y if drive > 0.85 else downshift_rpm.x
		var lower: float = speed / gear_speeds[gear - 1] * redline_rpm
		# Só reduz se a marcha de baixo não for pedir subida logo em seguida.
		if here < floor_rpm and lower < lerpf(upshift_rpm.x, upshift_rpm.y, drive) - 350.0:
			_change(gear - 1, false)


func _change(to: int, upshift: bool) -> void:
	gear = to
	_since_shift = 0.0
	if upshift:
		_cut = shift_cut_time
		if engine_load > 0.4:
			Kit.shot(_shift, shift_db, randf_range(0.94, 1.06))
	gear_changed.emit(to + 1, upshift)


func _update_pops(delta: float, presence: float) -> void:
	for i in range(_pop_queue.size() - 1, -1, -1):
		_pop_queue[i] -= delta
		if _pop_queue[i] <= 0.0:
			_pop_queue.remove_at(i)
			if presence > 0.5:
				_pop.stream = _pops[randi() % _pops.size()]
				Kit.shot(_pop, pop_db + randf_range(-4.0, 1.0), randf_range(0.85, 1.2))


func _mix(presence: float) -> void:
	if presence <= 0.001:
		if _playing:
			stop()
		return
	if not _playing:
		_playing = true
		# Todos no mesmo instante: a fase entre os loops se mantém.
		for node: AudioStreamPlayer in _players:
			node.volume_db = Kit.SILENT_DB
			node.play()
	var low: int = 0
	while low < BANDS.size() - 2 and rpm > BANDS[low + 1]:
		low += 1
	var t: float = smoothstep(0.12, 0.88, clampf(log(rpm / BANDS[low]) / log(BANDS[low + 1] / BANDS[low]), 0.0, 1.0))
	var level: float = volume_db - unload_db * (1.0 - engine_load) - low_rpm_db * (1.0 - smoothstep(idle_rpm, 3000.0, rpm))
	var master: float = db_to_linear(level) * presence
	for band in BANDS.size():
		var weight: float = cos(t * PI * 0.5) if band == low else (sin(t * PI * 0.5) if band == low + 1 else 0.0)
		for loaded in 2:
			var node: AudioStreamPlayer = _players[band * 2 + loaded]
			var gain: float = weight * (engine_load if loaded == 1 else 1.0 - engine_load) * master
			node.volume_db = Kit.SILENT_DB if gain <= 0.0001 else linear_to_db(gain)
			node.pitch_scale = clampf(rpm / BANDS[band], 0.4, 2.2)
