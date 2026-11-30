extends Node
## Plantão da Serra — Água de volta (WP-03E). Resolve os três PontoServico montados pelo
## serra_art.gd, cria os pontos, entrega a ordem ao SessionController, anuncia as confirmações e
## comanda a resposta do mundo. Estado, entrada, motor e relatório continuam com o controlador.

## Confirmação passageira para o HUD.
signal message_posted(text: String, seconds: float)

const SessionController = preload("res://scripts/session_controller.gd")
const Point = preload("res://scripts/plantao_point.gd")
const Effects = preload("res://scripts/plantao_effects.gd")
const Audio = preload("res://audio/plantao_audio.gd")

## Ordem do atendimento; a ordem do grupo de marcadores não importa.
const ORDER: Array[String] = ["repetidor", "patio", "captacao"]
const BRIEFING := "A captação de água parou de responder."
## Objetivo mostrado com a van já na vaga da captação.
const INSTALL_OBJECTIVE := "Instale o módulo"
const FINAL_MESSAGE := "Abastecimento restabelecido"
const CONFIRMATION_TIME: float = 3.5

const STAGES := {
	"repetidor": {
		"equipment": "QuadroTransmissao", "marker_height": 5.0,
		"objective": "Vá até o repetidor",
		"done": "Diagnóstico concluído",
	},
	"patio": {
		"equipment": "GeradorPatio", "marker_height": 4.0,
		"objective": "Pegue o módulo reserva",
		"done": "Módulo coletado",
	},
	"captacao": {
		"equipment": "BombaPrincipal", "marker_height": 4.5,
		"objective": "Leve o módulo à captação",
		"done": FINAL_MESSAGE,
	},
}

@export var controller_path: NodePath = ^"../SessionController"
@export var van_path: NodePath = ^"../VanPrototype"
@export var warmup_path: NodePath = ^"../VisualWarmup"

## Pontos por serviço, na ordem de ORDER.
var points: Dictionary = {}
var effects: Node3D
var _current: String = ""

@onready var _controller: SessionController = get_node_or_null(controller_path) as SessionController
@onready var _van: RigidBody3D = get_node_or_null(van_path) as RigidBody3D


func _ready() -> void:
	set_process(false)
	var markers: Dictionary = _resolve_markers()
	if _controller == null or _van == null or markers.is_empty():
		push_error("PlantaoMission: cena incompleta; o plantão não pode começar.")
		return
	var paths: Array[NodePath] = []
	for id in ORDER:
		var point: Node3D = _create_point(id)
		add_child(point)
		point.global_position = (markers[id] as Node3D).global_position
		points[id] = point
		point.repair_completed.connect(_on_completed.bind(id))
		paths.append(NodePath("../%s/%s" % [name, point.name]))
	effects = Effects.new()
	effects.name = "Efeitos"
	add_child(effects)
	effects.build((markers.repetidor as Node3D).global_position,
		(markers.patio as Node3D).global_position, (markers.captacao as Node3D).global_position)
	var warmup: Node = get_node_or_null(warmup_path)
	if warmup != null:
		warmup.preview_paths.append(warmup.get_path_to(effects.get_warmup_node()))
	# O controlador ainda não passou pelo _ready: recebe a sequência antes de validá-la.
	_controller.repair_objective_paths = paths
	_controller.objective_changed.connect(_on_objective_changed)
	var audio := Audio.new()
	audio.name = "Sons"
	audio.mission = self
	audio.controller = _controller
	add_child(audio)


## Exatamente um marcador para cada serviço, com o equipamento esperado; senão, vazio.
func _resolve_markers() -> Dictionary:
	var found: Dictionary = {}
	var scene: Node = get_parent()
	for marker: Node in get_tree().get_nodes_in_group(&"serra_service_point"):
		if not scene.is_ancestor_of(marker):
			continue
		var id: String = marker.get_meta("servico", "")
		if not STAGES.has(id) or found.has(id) or marker.get_meta("equipamento", "") != STAGES[id].equipment:
			push_error("PlantaoMission: ponto de serviço inesperado ou repetido: %s (%s)" % [marker.get_path(), id])
			return {}
		found[id] = marker
	if found.size() != ORDER.size():
		push_error("PlantaoMission: esperados %d pontos de serviço, encontrados %d." % [ORDER.size(), found.size()])
		return {}
	return found


func _create_point(id: String) -> Node3D:
	var point: Node3D = Point.new()
	point.name = id.capitalize()
	point.van_path = NodePath("../../" + String(_van.name))
	match id:
		"repetidor":
			# Só o acesso pelo portão, alinhado à cerca: da beira da estrada até o quadro, de um
			# poste ao outro. Pelo lado de fora da cerca não há como entrar no volume.
			point.kind = Point.Kind.PASS
			point.half_extents = Vector2(4.6, 4.5)
			point.zone_yaw = deg_to_rad(-15.0)
			point.zone_offset = Vector3(0.8, 0.0, 0.6)
		"patio":
			point.kind = Point.Kind.STOP
			point.radius = 3.8
			point.stopped_speed = 1.2
			point.repair_duration = 0.6
		"captacao":
			point.kind = Point.Kind.HOLD
			point.radius = 3.8
			point.stopped_speed = 0.8
			point.repair_duration = 1.5
	return point


func get_current_service() -> String:
	return _current


func get_current_point() -> Node3D:
	return points.get(_current)


func get_stage() -> Dictionary:
	return STAGES.get(_current, {})


func _on_objective_changed(objective: Node3D, _number: int, _total: int) -> void:
	for id: String in points:
		if points[id] == objective:
			_current = id
	set_process(true)


func _process(_delta: float) -> void:
	if _current == "captacao":
		effects.set_install_progress(points.captacao.get_repair_progress() / 100.0)


func _on_completed(id: String) -> void:
	match id:
		"repetidor":
			effects.show_diagnosis()
		"patio":
			effects.load_module()
		"captacao":
			effects.restore_supply()
			set_process(false)
	message_posted.emit(STAGES[id].done, CONFIRMATION_TIME)
