extends Node
## Sons do mundo na missão: a bomba voltando a girar e os sons de cada instalação (a manutenção da
## captação e o içamento do módulo têm os próprios sons, no pórtico).
## Chegada, troca de etapa e confirmações não têm som (WP-06). Observa; não muda regra nenhuma.
## Cabo, caçamba e pressão têm os próprios sons nos componentes deles.

const Kit = preload("res://audio/audio_kit.gd")
const SessionController = preload("res://scripts/session_controller.gd")

## Atraso até a bomba arrancar: o encerramento mostra primeiro o manômetro.
const PUMP_DELAY: float = 2.1
## Quanto a água, as bombas e o ambiente recuam atrás do relatório (uns 2,5% do nível) e em quanto tempo.
const HUSH_DB: float = -32.0
const HUSH_TIME: float = 1.2

@export_range(-30.0, 6.0) var volume_db: float = -4.0

var mission: Node
var controller: SessionController
var ambience: Node
## Últimos sons pedidos, para os testes.
var played: Array[String] = []

var _pump: AudioStreamPlayer
var _pump_left: float = -1.0
var _hush_db: float = 0.0


func _ready() -> void:
	_pump = Kit.player(self, Kit.sound("mission/pump_start.wav"), &"SFX")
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
	# Acabada a cena final, o relatório é do saxofone. Cena nova (outra partida ou menu) já nasce normal.
	if _hush_db > HUSH_DB and controller.state >= SessionController.State.FINISHED and not mission.finale.pending:
		_hush(move_toward(_hush_db, HUSH_DB, -HUSH_DB / HUSH_TIME * delta))


func _hush(db: float) -> void:
	_pump.volume_db += db - _hush_db
	_hush_db = db
	mission.pump.hush_db = db
	mission.intake.hush(db)
	if ambience != null:
		ambience.hush(db)
