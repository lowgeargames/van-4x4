extends Node
## Turbo da LG-01 em três momentos: pancada de ativação, sustentação (rugido e assobio que sobem
## de pressão) e a assinatura do desligamento. Segue turbo_active, o mesmo sinal do fogo.

const Kit = preload("res://audio/audio_kit.gd")
const VanState = preload("res://audio/van_state.gd")

## Falhas mais curtas que isto (solavanco, quique) não desligam o turbo.
const GAP: float = 0.16
## Reativar antes disto soa mais discreto, para o liga-desliga não virar metralhadora.
const REARM: float = 0.6

@export_range(-30.0, 0.0) var activate_db: float = -5.0
@export_range(-30.0, 0.0) var roar_db: float = -9.0
@export_range(-40.0, 0.0) var whine_db: float = -16.0
@export_range(-30.0, 0.0) var release_db: float = -8.0

## Verdadeiro enquanto o som de sustentação vale.
var active: bool = false
var _off_time: float = 99.0
var _on_time: float = 0.0
var _gap: float = 0.0
var _roar_gain: float = 0.0
var _spool: float = 0.0
var _activate: AudioStreamPlayer
var _release: AudioStreamPlayer
var _roar: AudioStreamPlayer
var _whine: AudioStreamPlayer
var _starts: Array[AudioStream] = []
var _ends: Array[AudioStream] = []


func _ready() -> void:
	for i in 2:
		_starts.append(Kit.sound("turbo/activate_%d.wav" % (i + 1)))
		_ends.append(Kit.sound("turbo/release_%d.wav" % (i + 1)))
	_activate = Kit.player(self, _starts[0], &"Vehicle", 2)
	_release = Kit.player(self, _ends[0], &"Vehicle", 2)
	_roar = Kit.player(self, Kit.loop("turbo/roar.wav"), &"Vehicle")
	_whine = Kit.player(self, Kit.loop("turbo/whine.wav"), &"Vehicle")


func reset() -> void:
	active = false
	_off_time = 99.0
	_gap = 0.0
	_roar_gain = 0.0
	_spool = 0.0


func stop() -> void:
	reset()
	for node: AudioStreamPlayer in [_activate, _release, _roar, _whine]:
		node.stop()


func step(state: VanState, delta: float, presence: float) -> void:
	if state.jumped:
		stop()
	if state.turbo and presence > 0.5:
		_gap = 0.0
		if not active:
			active = true
			_on_time = 0.0
			var fresh: float = clampf(_off_time / REARM, 0.0, 1.0)
			_activate.stream = _starts[randi() % _starts.size()]
			Kit.shot(_activate, activate_db - 9.0 * (1.0 - fresh), randf_range(0.96, 1.05) + 0.12 * (1.0 - fresh))
	elif active:
		_gap += delta
		if _gap >= GAP or presence <= 0.5:
			active = false
			_off_time = 0.0
			if _on_time > 0.25 and presence > 0.5:
				_release.stream = _ends[randi() % _ends.size()]
				Kit.shot(_release, release_db, randf_range(0.95, 1.06))
	if active:
		_on_time += delta
	else:
		_off_time += delta
	_roar_gain = Kit.approach(_roar_gain, 1.0 if active else 0.0, 7.0 if active else 6.0, delta)
	_spool = Kit.approach(_spool, 1.0 if active else 0.0, 1.6 if active else 4.0, delta)
	var speed: float = smoothstep(8.0, 38.0, state.speed)
	Kit.drive(_roar, _roar_gain * presence, roar_db, 0.82 + 0.2 * _spool + 0.18 * speed)
	Kit.drive(_whine, _spool * _roar_gain * presence, whine_db, 0.55 + 0.55 * _spool + 0.3 * speed)
