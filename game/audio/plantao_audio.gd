extends Node
## Sons do mundo na missão: a catraca enquanto o módulo é instalado e a bomba voltando a girar.
## Chegada, troca de etapa e confirmações não têm som (WP-06). Observa; não muda regra nenhuma.
## Cabo, caçamba e pressão têm os próprios sons nos componentes deles.

const Kit = preload("res://audio/audio_kit.gd")
const SessionController = preload("res://scripts/session_controller.gd")
const Point = preload("res://scripts/plantao_point.gd")

## Atraso entre a pressão restabelecida e a bomba arrancar.
const PUMP_DELAY: float = 0.5

@export_range(-30.0, 6.0) var volume_db: float = -4.0

var mission: Node
var controller: SessionController
var ambience: Node
## Últimos sons pedidos, para os testes.
var played: Array[String] = []

var _pump: AudioStreamPlayer
var _loop: AudioStreamPlayer
var _pump_left: float = -1.0


func _ready() -> void:
	_pump = Kit.player(self, Kit.sound("mission/pump_start.wav"), &"SFX")
	_loop = Kit.player(self, Kit.loop("mission/repair.wav"), &"SFX")
	if mission == null or controller == null:
		set_process(false)
		return
	if mission.points.has("captacao"):
		mission.points.captacao.repair_completed.connect(func() -> void: _pump_left = PUMP_DELAY)
	_find_ambience.call_deferred()


func _find_ambience() -> void:
	ambience = get_tree().current_scene.get_node_or_null("SomDaSerra") if ambience == null else ambience
	if ambience != null:
		ambience.set_place_sound("Captacao", "ambience/pump_broken.wav")
		# O repetidor está sem energia: mudo até a conexão.
		ambience.set_place_enabled("Repetidor", false)


## Energia de volta: o repetidor volta a soar.
func restore_repeater() -> void:
	if ambience != null:
		ambience.set_place_enabled("Repetidor", true)


func _process(delta: float) -> void:
	if _pump_left >= 0.0:
		_pump_left -= delta
		if _pump_left < 0.0:
			played.append("pump_start")
			Kit.shot(_pump, volume_db + 1.0)
			if ambience != null:
				ambience.set_place_sound("Captacao", "ambience/intake_ok.wav")
	_repair_loop()


# Enquanto o jogador segura a instalação, a catraca sobe de tom. Parar para pegar o módulo é mudo.
func _repair_loop() -> void:
	var progress: float = 0.0
	if controller.state == SessionController.State.RUNNING and not get_tree().paused:
		for point: Point in mission.points.values():
			if point.kind == Point.Kind.HOLD and point.active and not point.repaired and not point.waiting:
				progress = maxf(progress, point.get_repair_progress() / 100.0)
	Kit.drive(_loop, 1.0 if progress > 0.0 and progress < 1.0 else 0.0, volume_db - 3.0, 0.85 + 0.55 * progress)
