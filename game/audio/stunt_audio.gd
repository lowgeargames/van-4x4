extends Node
## Assinatura sonora das façanhas: uma nota por façanha nova, subindo a escala com o combo; no fim,
## um fecho do tamanho do resultado, as estrelas no ritmo do painel e o "ainda de pé".

const Kit = preload("res://audio/audio_kit.gd")

## Razões da escala pentatônica maior.
const STEPS: Array[float] = [1.0, 1.1225, 1.2599, 1.4983, 1.6818, 2.0, 2.2449, 2.5198]
## Instante da primeira estrela e intervalo entre elas, iguais à animação do painel.
const STAR_FIRST: float = 0.08
const STAR_GAP: float = 0.14
## Cada estrela tem o seu carimbo (leve, cheio, grande) e sobe um pouco de altura.
const STAR_PITCH: Array[float] = [1.0, 1.1225, 1.2599]
## Intervalo mínimo entre dois sinais de nível e duração mínima de um drift para ter som de fim.
const LEVEL_COOLDOWN: float = 0.35
const DRIFT_END_MIN: float = 1.0
const DRIFT_END_COOLDOWN: float = 0.6

@export var monitor_path: NodePath = ^"../StuntMonitor"
@export_range(-30.0, 6.0) var volume_db: float = -8.0
## Dois fechos em menos que isto: o segundo sai mais discreto.
@export_range(0.0, 10.0) var repeat_window: float = 2.5

## Últimos sons pedidos, para os testes.
var played: Array = []

var _voices: Dictionary = {}
var _serial: int = -1
var _queue: Array = []
var _since_result: float = 99.0
var _since_level: float = 99.0
var _since_drift_end: float = 99.0


func _ready() -> void:
	for key: String in ["feat", "finish_small", "finish_mid", "finish_big", "star_1", "star_2", "star_3",
			"level_up_1", "level_up_2", "level_up_3", "drift_end", "recovery"]:
		_voices[key] = Kit.player(self, Kit.sound("stunt/%s.wav" % key), &"SFX", 3)
	var monitor: Node = get_node_or_null(monitor_path)
	if monitor == null:
		set_process(false)
		return
	monitor.sequence_updated.connect(_on_sequence)
	monitor.stunt_landed.connect(_on_landed)
	monitor.flight_cancelled.connect(_on_cancelled)
	monitor.level_reached.connect(_on_level_reached)
	monitor.drift_ended.connect(_on_drift_ended)


func _process(delta: float) -> void:
	_since_result += delta
	_since_level += delta
	_since_drift_end += delta
	for i in range(_queue.size() - 1, -1, -1):
		_queue[i][0] -= delta
		if _queue[i][0] <= 0.0:
			var item: Array = _queue[i]
			_queue.remove_at(i)
			_play(item[1], item[2], item[3])


func _play(key: String, pitch: float = 1.0, offset_db: float = 0.0) -> void:
	played.append([key, snappedf(pitch, 0.001)])
	Kit.shot(_voices[key], volume_db + offset_db, pitch)


func _on_sequence(preview: Dictionary) -> void:
	if preview.feat_serial == _serial or preview.feat_serial <= 0:
		return
	_serial = preview.feat_serial
	var step: int = clampi(int(preview.feats) - 1, 0, STEPS.size() - 1)
	_play("feat", STEPS[step], -3.0 + minf(step * 0.7, 3.5))


func _on_landed(result: Dictionary) -> void:
	_serial = -1
	var softer: float = -5.0 if _since_result < repeat_window else 0.0
	_since_result = 0.0
	var stars: int = result.stars
	var key: String = "finish_small" if stars <= 1 else ("finish_mid" if stars == 2 or result.points < 1500 else "finish_big")
	_play(key, 1.0, softer)
	# Os carimbos ficam mais cheios quanto mais alto o nível do combo (sem passar do fecho).
	var fullness: float = -2.0 + 0.5 * int(result.get("level", 0))
	for i in stars:
		_queue.append([STAR_FIRST + i * STAR_GAP, "star_%d" % (i + 1), STAR_PITCH[i], softer + fullness])
	if result.recovery_bonus > 0:
		_queue.append([0.75, "recovery", 1.0, softer - 1.0])


func _on_cancelled() -> void:
	_serial = -1
	_queue.clear()


## O combo cruzou um nível de intensidade: um sinal por nível, com espera para não empilhar.
func _on_level_reached(level: int) -> void:
	if level < 1 or _since_level < LEVEL_COOLDOWN:
		return
	_since_level = 0.0
	# Seis níveis, três timbres: 1 e 2 usam o primeiro, 3 e 4 o segundo, 5 e 6 o terceiro (dois níveis por timbre,
	# arredondado para cima; a divisão é de propósito em ponto flutuante).
	_play("level_up_%d" % clampi(ceili(level / 2.0), 1, 3), 1.0, -1.0)


## Só drifts de verdade (não os curtos) têm som de fim, mais alto quanto mais longo o drift.
func _on_drift_ended(result: Dictionary) -> void:
	if float(result.duration) < DRIFT_END_MIN or _since_drift_end < DRIFT_END_COOLDOWN:
		return
	_since_drift_end = 0.0
	_play("drift_end", 1.0, -3.0 + 3.0 * minf(float(result.duration) / 6.0, 1.0))
