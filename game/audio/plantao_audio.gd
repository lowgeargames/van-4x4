extends Node
## Sons do Plantão da Serra: contagem, diagnóstico, embarque do módulo, instalação da bomba,
## retomada e encerramento. O começo do plantão não tem som próprio. Observa; não muda regra nenhuma.

const Kit = preload("res://audio/audio_kit.gd")
const SessionController = preload("res://scripts/session_controller.gd")

@export_range(-30.0, 6.0) var volume_db: float = -4.0

var mission: Node
var controller: SessionController
var ambience: Node
## Últimos sons pedidos, para os testes.
var played: Array[String] = []

var _voices: AudioStreamPlayer
var _loop: AudioStreamPlayer
var _sounds: Dictionary = {}
var _state: int = -1
var _count_text: String = ""
var _quiet: float = 0.0
var _queue: Array = []
var _label: Label


func _ready() -> void:
	for key: String in ["radio", "count", "scan", "confirm", "load", "interrupt", "pump_start", "complete", "shift_end"]:
		_sounds[key] = Kit.sound("mission/%s.wav" % key)
	_voices = Kit.player(self, _sounds.radio, &"SFX", 4)
	_loop = Kit.player(self, Kit.loop("mission/repair.wav"), &"SFX")
	if mission == null or controller == null:
		set_process(false)
		return
	_label = controller.get_node_or_null("../SessionUI/Center/Panel/Margin/Message") as Label
	for id: String in mission.points:
		var point: Node = mission.points[id]
		point.repair_completed.connect(_on_completed.bind(id))
		if point.has_signal("interrupted"):
			point.interrupted.connect(func(_reason: String) -> void: play("interrupt"))
	mission.message_posted.connect(_on_message)
	_find_ambience.call_deferred()


func _find_ambience() -> void:
	ambience = get_tree().current_scene.get_node_or_null("SomDaSerra") if ambience == null else ambience
	if ambience != null:
		ambience.set_place_sound("Captacao", "ambience/pump_broken.wav")


## Toca um som da missão agora ou depois de "delay" segundos.
func play(key: String, delay: float = 0.0, offset_db: float = 0.0) -> void:
	if delay > 0.0:
		_queue.append([delay, key, offset_db])
		return
	played.append(key)
	_voices.stream = _sounds[key]
	Kit.shot(_voices, volume_db + offset_db)


func _process(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)
	for i in range(_queue.size() - 1, -1, -1):
		_queue[i][0] -= delta
		if _queue[i][0] <= 0.0:
			var item: Array = _queue[i]
			_queue.remove_at(i)
			play(item[1], 0.0, item[2])
			if item[1] == "pump_start" and ambience != null:
				ambience.set_place_sound("Captacao", "ambience/intake_ok.wav")
	var state: int = controller.state
	if state != _state:
		if state == SessionController.State.FINISHED:
			play("shift_end", 1.6, 1.0)
		_state = state
	# Um bipe por número da contagem.
	if state == SessionController.State.COUNTDOWN and _label != null and _label.text != _count_text:
		_count_text = _label.text
		if _count_text.is_valid_int():
			play("count", 0.0, -2.0)
	_repair_loop()


# Enquanto a barra anda (parada no pátio ou segurando na captação), a catraca sobe de tom.
func _repair_loop() -> void:
	var progress: float = 0.0
	if controller.state == SessionController.State.RUNNING and not get_tree().paused:
		for point: Node in mission.points.values():
			if point.active and not point.repaired:
				progress = maxf(progress, point.get_repair_progress() / 100.0)
	Kit.drive(_loop, 1.0 if progress > 0.0 and progress < 1.0 else 0.0, volume_db - 3.0, 0.85 + 0.55 * progress)


func _on_completed(id: String) -> void:
	_quiet = 3.5
	match id:
		"repetidor":
			play("scan")
			play("confirm", 1.9)
		"patio":
			play("load")
		"captacao":
			play("complete")
			play("pump_start", 0.5, 1.0)


func _on_message(_text: String, _seconds: float) -> void:
	if _quiet <= 0.0:
		play("radio", 0.0, -3.0)
