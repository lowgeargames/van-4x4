extends Node
## Contato com o chão: um loop por piso (não por roda), derrapagem, patinação, vento e os respingos
## de lama e água. O piso vem das partículas das rodas; no ar a rodagem some.

const Kit = preload("res://audio/audio_kit.gd")
const VanState = preload("res://audio/van_state.gd")

const NAMES: Array[String] = ["dirt", "grass", "rock", "mud", "water", "asphalt"]
## Os três loops do asfalto (WP-11B.1) são sintetizados na carga: não há arquivo.
const SYNTH_RATE: int = 22050
## Derrapagem no asfalto: começa com esta velocidade lateral (m/s) e este ângulo (graus) e só termina
## abaixo dos de saída, para o canto não ligar e desligar no limite.
const SLIDE_ENTER := Vector2(2.4, 6.5)
const SLIDE_EXIT := Vector2(1.5, 4.0)

@export_range(-30.0, 0.0) var roll_db: float = -9.0
## Ajuste por piso (terra, grama, rocha, lama, água, asfalto), em dB.
@export var ground_trim_db := PackedFloat32Array([0.0, 1.0, -1.0, 1.5, 0.5, -6.0])
## Pneu no asfalto: o arrasto da borracha e o canto, no máximo.
@export_range(-30.0, 0.0) var scrub_db: float = -13.0
@export_range(-30.0, 0.0) var squeal_db: float = -14.0
@export_range(-30.0, 0.0) var skid_db: float = -9.0
@export_range(-30.0, 0.0) var spin_db: float = -11.0
@export_range(-30.0, 0.0) var wind_db: float = -9.0

## Ganhos atuais, para diagnóstico e testes.
var gains := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var skid_gain: float = 0.0
var spin_gain: float = 0.0
var wind_gain: float = 0.0
## Pneu cantando no asfalto (0 fora dele ou no ar).
var tire_gain: float = 0.0

var _sliding: bool = false
var _effort: float = 0.0
var _rolls: Array[AudioStreamPlayer] = []
var _scrub: AudioStreamPlayer
var _squeal: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _spin: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _splat_wait: float = 0.0
var _was_mud: bool = false
var _was_water: bool = false
## Efeitos 3D compartilhados (GameplaySfx), entregues pelo VanAudio.
var sfx: Node3D


func _ready() -> void:
	for name_text: String in NAMES:
		var stream: AudioStreamWAV = _synth("rolagem") if name_text == "asphalt" else Kit.loop("loops/roll_%s.wav" % name_text)
		_rolls.append(Kit.player(self, stream, &"Surfaces"))
	_scrub = Kit.player(self, _synth("arrasto"), &"Surfaces")
	_squeal = Kit.player(self, _synth("canto"), &"Surfaces")
	_skid = Kit.player(self, Kit.loop("loops/skid.wav"), &"Surfaces")
	_spin = Kit.player(self, Kit.loop("loops/spin.wav"), &"Surfaces")
	_wind = Kit.player(self, Kit.loop("loops/wind.wav"), &"Vehicle")


func reset() -> void:
	gains.fill(0.0)
	skid_gain = 0.0
	spin_gain = 0.0
	wind_gain = 0.0
	tire_gain = 0.0
	_sliding = false
	_effort = 0.0
	_was_mud = false
	_was_water = false


func stop() -> void:
	reset()
	for node: AudioStreamPlayer in _rolls + [_scrub, _squeal, _skid, _spin, _wind]:
		node.stop()


func step(state: VanState, van: Node3D, delta: float, presence: float) -> void:
	if state.jumped:
		# O pneu não é cortado seco num reposicionamento: some num instante pela própria queda.
		var singing: float = tire_gain
		reset()
		tire_gain = singing
	var drive: float = absf(state.throttle)
	var roll: float = smoothstep(0.4, 24.0, state.speed)
	var moving: float = smoothstep(0.3, 2.5, state.speed)
	var touching: float = 0.0
	for i in NAMES.size():
		var share: float = state.ground_share[i]
		touching += share
		var energy: float = moving * (0.3 + 0.7 * roll)
		var pitch: float = 0.82 + 0.45 * roll
		if i == VanState.Ground.ASPHALT:
			# O piso mais quieto: nasce do zero e cresce com a velocidade.
			energy = smoothstep(0.5, 28.0, state.speed)
			pitch = 0.85 + 0.3 * roll
		if i == VanState.Ground.MUD or i == VanState.Ground.WATER:
			# Fazendo força quase parada, a lama e a água continuam trabalhando.
			energy = maxf(energy, drive * (0.75 if i == VanState.Ground.MUD else 0.45))
			if i == VanState.Ground.MUD:
				pitch += 0.3 * drive * (1.0 - roll)
		var goal: float = sqrt(share) * energy
		# Some depressa no ar e volta quase junto com o toque.
		gains[i] = Kit.approach(gains[i], goal, 16.0 if goal > gains[i] else 20.0, delta)
		Kit.drive(_rolls[i], gains[i] * presence, roll_db + ground_trim_db[i], pitch)
	var dry: float = clampf(touching - state.ground_share[VanState.Ground.WATER], 0.0, 1.0)
	var slide: float = smoothstep(2.2, 8.0, absf(state.side_speed))
	if state.handbrake:
		slide = maxf(slide, 0.8 * smoothstep(3.0, 12.0, state.speed))
	skid_gain = Kit.approach(skid_gain, slide * dry, 14.0, delta)
	var surface_pitch: float = 1.0 + 0.2 * state.ground_share[VanState.Ground.ROCK] - 0.15 * state.ground_share[VanState.Ground.GRASS]
	# Fração das rodas apoiadas que está no asfalto: nela não há grão de terra, nem arrastando nem patinando.
	var tar: float = state.ground_share[VanState.Ground.ASPHALT] / touching if touching > 0.0 else 0.0
	Kit.drive(_skid, skid_gain * (1.0 - tar) * presence, skid_db, surface_pitch * (0.9 + 0.2 * roll))
	_tires(state, tar, touching, delta, presence)
	var wheelspin: float = drive * (1.0 - smoothstep(1.5, 11.0, state.speed))
	spin_gain = Kit.approach(spin_gain, wheelspin * dry * (1.0 - state.ground_share[VanState.Ground.MUD] * 0.6) * (1.0 - tar), 9.0, delta)
	Kit.drive(_spin, spin_gain * presence, spin_db, 0.85 + 0.35 * wheelspin)
	var air_speed: float = state.velocity.length()
	var wind: float = pow(smoothstep(7.0, 38.0, air_speed), 1.3)
	if state.air_time > 0.2:
		wind = minf(1.0, wind + 0.3 * smoothstep(6.0, 20.0, air_speed))
	wind_gain = Kit.approach(wind_gain, wind, 3.5, delta)
	Kit.drive(_wind, wind_gain * presence, wind_db, 0.75 + air_speed / 60.0)
	_events(state, van, delta, drive, presence)


# Canto de pneu, só com roda apoiada no asfalto. Vem da derrapagem física (velocidade lateral e ângulo),
# não do detector de façanhas: uma escorregada curta já soa, mesmo sem pontuar.
func _tires(state: VanState, tar: float, touching: float, delta: float, presence: float) -> void:
	var side: float = absf(state.side_speed)
	var angle: float = rad_to_deg(atan2(side, maxf(absf(state.forward_speed), 0.5)))
	var limit: Vector2 = SLIDE_EXIT if _sliding else SLIDE_ENTER
	_sliding = not state.jumped and touching > 0.0 and state.speed > 4.0 and side >= limit.x and angle >= limit.y
	var effort: float = clampf((side - SLIDE_EXIT.x) / 6.0, 0.0, 1.0) * 0.75 + 0.25 * smoothstep(12.0, 28.0, state.speed)
	var goal: float = 0.0
	if _sliding:
		_effort = Kit.approach(_effort, effort, 7.0, delta)
		goal = lerpf(0.3, 1.0, _effort) * tar * smoothstep(0.0, 0.5, touching)
	else:
		_effort = Kit.approach(_effort, 0.0, 3.0, delta)
	# Entra rápido, sai macio; no ar, parada ou reposicionada, sai mais depressa.
	var cut: bool = touching <= 0.0 or state.speed < 1.0 or state.jumped
	var rate: float = 10.0 if goal > tire_gain else (16.0 if cut else 6.0)
	tire_gain = Kit.approach(tire_gain, goal, rate, delta)
	Kit.drive(_scrub, tire_gain * presence, scrub_db, 0.9 + 0.2 * _effort)
	# Pouco esforço é quase só arrasto; o canto cresce com ele.
	Kit.drive(_squeal, tire_gain * smoothstep(0.1, 0.75, _effort) * presence, squeal_db, 0.93 + 0.14 * _effort)


static var _synths: Dictionary = {}


# Os três sons do asfalto, feitos de ruído filtrado (originais, sem gravação):
# "rolagem" é um ronco grave sem agudos; "arrasto", borracha raspando; "canto", duas ressonâncias que
# passeiam de leve, com um fio de tom.
static func _synth(kind: String) -> AudioStreamWAV:
	if _synths.has(kind):
		return _synths[kind]
	var noise := RandomNumberGenerator.new()
	noise.seed = hash(kind)
	var seconds: float = 2.0 if kind == "arrasto" else 3.0
	var count: int = int(SYNTH_RATE * seconds)
	var samples := PackedFloat32Array()
	samples.resize(count)
	# Filtros de um polo em cascata e dois ressonantes (passa-faixa de estado).
	var low := Vector3.ZERO
	var rumble: float = 0.0
	var first := Vector2.ZERO
	var second := Vector2.ZERO
	var phase: float = 0.0
	var soften: float = 1.0 - exp(-TAU * 170.0 / SYNTH_RATE)
	var floor_cut: float = 1.0 - exp(-TAU * 38.0 / SYNTH_RATE)
	var tame: float = 1.0 - exp(-TAU * 2600.0 / SYNTH_RATE)
	var smooth: float = 0.0
	for i in count:
		# Voltas inteiras dentro do laço, para a variação emendar.
		var turn: float = TAU * i / count
		var white: float = noise.randf_range(-1.0, 1.0)
		var value: float = 0.0
		if kind == "rolagem":
			low.x += (white - low.x) * soften
			low.y += (low.x - low.y) * soften
			low.z += (low.y - low.z) * soften
			rumble += (low.z - rumble) * floor_cut
			value = (low.z - rumble) * (1.0 + 0.07 * sin(turn * 5.0) + 0.05 * sin(turn * 8.0))
		elif kind == "arrasto":
			first = _resonate(first, white, 540.0, 1.5)
			value = first.y * (0.8 + 0.12 * sin(turn * 17.0) + 0.08 * sin(turn * 29.0))
		else:
			var pitch: float = 760.0 * (1.0 + 0.03 * sin(turn * 4.0) + 0.018 * sin(turn * 11.0) + 0.008 * sin(turn * 31.0))
			first = _resonate(first, white, pitch, 18.0)
			second = _resonate(second, white, pitch * 1.52, 22.0)
			phase = fposmod(phase + TAU * pitch / SYNTH_RATE, TAU)
			var swell: float = 0.82 + 0.1 * sin(turn * 13.0) + 0.08 * sin(turn * 23.0)
			value = (first.y * 0.9 + second.y * 0.4 + 0.045 * (sin(phase) + 0.35 * sin(phase * 2.0))) * swell
		smooth += (value - smooth) * tame
		samples[i] = smooth
	_synths[kind] = _wav(samples, -22.0 if kind == "rolagem" else -20.0)
	return _synths[kind]


# x = passa-baixa, y = passa-faixa.
static func _resonate(state: Vector2, input: float, hz: float, q: float) -> Vector2:
	var f: float = 2.0 * sin(PI * hz / SYNTH_RATE)
	var low: float = state.x + f * state.y
	return Vector2(low, state.y + f * (input - low - state.y / q))


# Laço de 16 bits no volume médio pedido. O começo recebe o fim em desvanecimento: emenda sem estalo.
static func _wav(samples: PackedFloat32Array, rms_db: float) -> AudioStreamWAV:
	# Um oitavo de segundo, em amostras inteiras.
	var fade: int = int(SYNTH_RATE / 8.0)
	var length: int = samples.size() - fade
	var sum: float = 0.0
	for i in length:
		if i < fade:
			var t: float = float(i) / fade
			samples[i] = samples[length + i] * sqrt(1.0 - t) + samples[i] * sqrt(t)
		sum += samples[i] * samples[i]
	var gain: float = db_to_linear(rms_db) / maxf(sqrt(sum / length), 0.00001)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SYNTH_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = length
	return stream


# Respingos enquanto força a passagem e o som de se livrar da lama ou da água.
func _events(state: VanState, van: Node3D, delta: float, drive: float, presence: float) -> void:
	var mud: float = state.ground_share[VanState.Ground.MUD]
	var water: float = state.ground_share[VanState.Ground.WATER]
	_splat_wait -= delta
	if sfx != null and presence > 0.5:
		if mud > 0.0 and drive > 0.3 and _splat_wait <= 0.0:
			sfx.play_event("mud_splat", van.global_position, clampf(0.35 + drive * 0.4 + state.speed / 30.0, 0.0, 1.0))
			_splat_wait = randf_range(0.14, 0.42)
		elif water > 0.0 and drive > 0.3 and state.speed > 2.0 and _splat_wait <= 0.0:
			sfx.play_event("splash_small", van.global_position, clampf(state.speed / 14.0, 0.2, 0.8))
			_splat_wait = randf_range(0.35, 0.8)
		if _was_mud and not state.in_mud and state.speed > 2.0 and not state.jumped:
			sfx.play_event("mud_exit", van.global_position, clampf(state.speed / 12.0, 0.4, 1.0))
		if _was_water and not state.in_water and state.speed > 2.0 and not state.jumped:
			sfx.play_event("water_exit", van.global_position, clampf(state.speed / 12.0, 0.4, 1.0))
	_was_mud = state.in_mud
	_was_water = state.in_water
