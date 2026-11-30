extends Node
## Contato com o chão: um loop por piso (não por roda), derrapagem, patinação, vento e os respingos
## de lama e água. O piso vem das partículas das rodas; no ar a rodagem some.

const Kit = preload("res://audio/audio_kit.gd")
const VanState = preload("res://audio/van_state.gd")

const NAMES: Array[String] = ["dirt", "grass", "rock", "mud", "water"]

@export_range(-30.0, 0.0) var roll_db: float = -9.0
## Ajuste por piso (terra, grama, rocha, lama, água), em dB.
@export var ground_trim_db := PackedFloat32Array([0.0, 1.0, -1.0, 1.5, 0.5])
@export_range(-30.0, 0.0) var skid_db: float = -9.0
@export_range(-30.0, 0.0) var spin_db: float = -11.0
@export_range(-30.0, 0.0) var wind_db: float = -9.0

## Ganhos atuais, para diagnóstico e testes.
var gains := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var skid_gain: float = 0.0
var spin_gain: float = 0.0
var wind_gain: float = 0.0

var _rolls: Array[AudioStreamPlayer] = []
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
		_rolls.append(Kit.player(self, Kit.loop("loops/roll_%s.wav" % name_text), &"Surfaces"))
	_skid = Kit.player(self, Kit.loop("loops/skid.wav"), &"Surfaces")
	_spin = Kit.player(self, Kit.loop("loops/spin.wav"), &"Surfaces")
	_wind = Kit.player(self, Kit.loop("loops/wind.wav"), &"Vehicle")


func reset() -> void:
	gains.fill(0.0)
	skid_gain = 0.0
	spin_gain = 0.0
	wind_gain = 0.0
	_was_mud = false
	_was_water = false


func stop() -> void:
	reset()
	for node: AudioStreamPlayer in _rolls + [_skid, _spin, _wind]:
		node.stop()


func step(state: VanState, van: Node3D, delta: float, presence: float) -> void:
	if state.jumped:
		reset()
	var drive: float = absf(state.throttle)
	var roll: float = smoothstep(0.4, 24.0, state.speed)
	var moving: float = smoothstep(0.3, 2.5, state.speed)
	var touching: float = 0.0
	for i in NAMES.size():
		var share: float = state.ground_share[i]
		touching += share
		var energy: float = moving * (0.3 + 0.7 * roll)
		var pitch: float = 0.82 + 0.45 * roll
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
	Kit.drive(_skid, skid_gain * presence, skid_db, surface_pitch * (0.9 + 0.2 * roll))
	var wheelspin: float = drive * (1.0 - smoothstep(1.5, 11.0, state.speed))
	spin_gain = Kit.approach(spin_gain, wheelspin * dry * (1.0 - state.ground_share[VanState.Ground.MUD] * 0.6), 9.0, delta)
	Kit.drive(_spin, spin_gain * presence, spin_db, 0.85 + 0.35 * wheelspin)
	var air_speed: float = state.velocity.length()
	var wind: float = pow(smoothstep(7.0, 38.0, air_speed), 1.3)
	if state.air_time > 0.2:
		wind = minf(1.0, wind + 0.3 * smoothstep(6.0, 20.0, air_speed))
	wind_gain = Kit.approach(wind_gain, wind, 3.5, delta)
	Kit.drive(_wind, wind_gain * presence, wind_db, 0.75 + air_speed / 60.0)
	_events(state, van, delta, drive, presence)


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
