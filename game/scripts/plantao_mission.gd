extends Node
## Plantão da Serra — Água de volta (WP-03E, ampliado no WP-07). Três etapas sobre os PontoServico
## das instalações: diagnóstico no repetidor; no pátio, tirar com o cabo a caçamba que trava a baia e
## pegar o módulo; na captação, instalar e pressurizar a linha com o motor da van. Entrega a ordem ao
## SessionController, comanda a resposta do mundo e informa ao HUD o objetivo, o destino e a ação.
## Estado, entrada, motor e relatório continuam com o controlador.

## Confirmação ou dica passageira para o HUD.
signal message_posted(text: String, seconds: float)
## Registro do que aconteceu na missão, para quem quiser observar (telemetria e testes).
signal logged(kind: String, data: Dictionary)

const SessionController = preload("res://scripts/session_controller.gd")
const Point = preload("res://scripts/plantao_point.gd")
const Effects = preload("res://scripts/plantao_effects.gd")
const Audio = preload("res://audio/plantao_audio.gd")
const Bay = preload("res://scripts/patio_bay.gd")
const Cable = preload("res://scripts/tow/tow_cable.gd")
const Load = preload("res://scripts/tow/tow_load.gd")
const Pump = preload("res://scripts/pump_challenge.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const VanController = preload("res://scripts/van_controller.gd")

## Ordem do atendimento; a ordem do grupo de marcadores não importa.
const ORDER: Array[String] = ["repetidor", "patio", "captacao"]
const BRIEFING := "Chamado: o abastecimento de água parou."
const FINAL_MESSAGE := "Abastecimento restabelecido"
const CONFIRMATION_TIME: float = 3.5
const HINT_TIME: float = 6.0
## Perto disto da baia, o objetivo passa a falar da caçamba (com folga para não piscar).
const BAY_NEAR: float = 32.0
const BAY_FAR: float = 38.0
## Cabo frouxo por este tempo, sem a passagem livre: lembrar de afastar a van.
const SLACK_HINT_TIME: float = 3.0
## Entre o módulo instalado e a mangueira ligar sozinha.
const ENGAGE_DELAY: float = 1.1
## Comandando sem sair do lugar por este tempo: lembrar de como se soltar.
const STUCK_HINT_TIME: float = 4.0

const STAGES := {
	"repetidor": {
		"equipment": "QuadroTransmissao", "marker_height": 5.0,
		"objective": "Vá até o repetidor",
		"done": "Falta um módulo na captação. Há um reserva no pátio.",
	},
	"patio": {
		"equipment": "GeradorPatio", "marker_height": 4.2,
		"objective": "Busque o módulo no pátio",
		"done": "Módulo amarrado no teto",
	},
	"captacao": {
		"equipment": "BombaPrincipal", "marker_height": 4.8,
		"objective": "Leve o módulo à captação",
		"done": FINAL_MESSAGE,
	},
}

@export var controller_path: NodePath = ^"../SessionController"
@export var van_path: NodePath = ^"../VanPrototype"
@export var warmup_path: NodePath = ^"../VisualWarmup"

## Pontos por serviço, na ordem de ORDER.
var points: Dictionary = {}
var effects: Effects
var bay: Bay
var cable: Cable
var pump: Pump

var _current: String = ""
var _stage_started: float = 0.0
var _near_bay: bool = false
var _hints: Dictionary = {}
var _inside: Dictionary = {}
var _installing: bool = false
var _engage_left: float = -1.0
var _tow_attaches: int = 0
var _path_reported: bool = false
var _stuck: float = 0.0
var _stuck_from := Vector3.ZERO

@onready var _controller: SessionController = get_node_or_null(controller_path) as SessionController
@onready var _van: VanController = get_node_or_null(van_path) as VanController


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	# Depois do cabo (60), que decide o engate no mesmo passo.
	process_physics_priority = 70
	var markers: Dictionary = _resolve_markers()
	if _controller == null or _van == null or markers.is_empty():
		push_error("PlantaoMission: cena incompleta; o plantão não pode começar.")
		return
	_build_world(markers)
	var paths: Array[NodePath] = []
	for id in ORDER:
		var point: Point = _create_point(id)
		add_child(point)
		point.global_position = bay.service_position() if id == "patio" else (markers[id] as Node3D).global_position
		points[id] = point
		point.repair_completed.connect(_on_completed.bind(id))
		paths.append(NodePath("../%s/%s" % [name, point.name]))
	points.captacao.installed.connect(_on_installed)
	points.captacao.interrupted.connect(_on_interrupted)
	# O controlador ainda não passou pelo _ready: recebe a sequência antes de validá-la.
	_controller.repair_objective_paths = paths
	_controller.objective_changed.connect(_on_objective_changed)
	var audio := Audio.new()
	audio.name = "Sons"
	audio.mission = self
	audio.controller = _controller
	add_child(audio)
	set_physics_process(true)


# Peças do mundo: lâmpada e carga (efeitos), a baia do pátio, o cabo e a bomba da captação.
func _build_world(markers: Dictionary) -> void:
	effects = Effects.new()
	effects.name = "Efeitos"
	add_child(effects)
	effects.build((markers.repetidor as Node3D).global_position, _van)
	bay = Bay.new()
	bay.name = "Baia"
	bay.setup(_van)
	# Cada marcador é filho da instalação, posta no centro do seu pátio.
	bay.position = ((markers.patio as Node3D).get_parent() as Node3D).global_position
	add_child(bay)
	bay.path_changed.connect(_on_path_changed)
	bay.skip.returned_home.connect(func() -> void: _log("load_returned"))
	cable = Cable.new()
	cable.name = "Cabo"
	cable.van_path = NodePath("../../" + String(_van.name))
	add_child(cable)
	cable.attached.connect(_on_cable_attached)
	cable.released.connect(_on_cable_released)
	cable.yanked.connect(func(force: float) -> void: _log("tow_yank", {"force_n": roundi(force)}))
	cable.jammed.connect(_on_cable_jammed)
	pump = Pump.new()
	pump.name = "Bomba"
	pump.setup(_van)
	pump.position = ((markers.captacao as Node3D).get_parent() as Node3D).global_position
	add_child(pump)
	pump.engaged.connect(func() -> void: _log("pump_engage", {"progress": snappedf(pump.progress, 0.01)}))
	pump.disengaged.connect(func(reason: String) -> void:
		_log("pump_release", {"reason": reason, "progress": snappedf(pump.progress, 0.01)}))
	pump.burst.connect(_on_burst)
	pump.completed.connect(_on_pump_completed)
	var warmup: Node = get_node_or_null(warmup_path)
	if warmup != null:
		var shown: Array[GeometryInstance3D] = [effects.get_warmup_node(), cable.get_warmup_node()]
		shown.append_array(bay.get_warmup_nodes())
		shown.append_array(pump.get_warmup_nodes())
		for node: GeometryInstance3D in shown:
			warmup.preview_paths.append(warmup.get_path_to(node))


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


func _create_point(id: String) -> Point:
	var point := Point.new()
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
			# Só o interior da baia: de fora dos muros não há como entrar no volume.
			point.kind = Point.Kind.STOP
			point.half_extents = Bay.SERVICE_HALF
			point.stopped_speed = 2.8
			point.repair_duration = 0.35
		"captacao":
			point.kind = Point.Kind.HOLD
			point.radius = 3.8
			point.stopped_speed = 0.8
			point.repair_duration = 1.5
			point.two_steps = true
	return point


func get_current_service() -> String:
	return _current


func get_current_point() -> Point:
	return points.get(_current) as Point


func get_stage() -> Dictionary:
	return STAGES.get(_current, {})


## Linha de objetivo conforme o que falta fazer agora.
func get_objective_text() -> String:
	var point: Point = get_current_point()
	if point == null:
		return ""
	match _current:
		"patio":
			if not _near_bay:
				return STAGES.patio.objective
			if bay.clear:
				return "Pare junto ao módulo"
			return "Puxe a caçamba para fora" if cable.is_attached() else "Tire a caçamba da frente"
		"captacao":
			if point.waiting:
				return "Pressurize a linha" if pump.running else "Ligue a van à bomba"
			return "Instale o módulo" if point.is_van_nearby() else String(STAGES.captacao.objective)
	return get_stage().objective


## Destino do losango na tela, ou null quando não há para onde apontar.
func get_marker_target() -> Variant:
	var point: Point = get_current_point()
	if point == null or pump.running or point.is_van_nearby():
		return null
	if _current == "patio" and _near_bay and not bay.clear:
		if cable.is_attached():
			return null
		return bay.skip.global_position + Vector3.UP * 2.6
	return point.global_position + Vector3.UP * float(get_stage().marker_height)


## Ação contextual: {"text", "key" (ação do Input Map ou vazio), "ratio"}; vazio sem ação.
func get_prompt() -> Dictionary:
	var point: Point = get_current_point()
	if point == null:
		return {}
	if pump.running:
		var text: String = "Segure no verde"
		if pump.blowing > 0.0:
			text = "Pressão demais! Alivie"
		elif pump.pressure < Pump.BAND.x:
			text = "Acelere até o verde"
		elif pump.pressure > Pump.BAND.y:
			text = "Alivie até o verde"
		return _action(text, &"" if pump.blowing > 0.0 else &"accelerate", pump.progress)
	if point.kind != Point.Kind.PASS and point.is_van_nearby():
		var slow: bool = point.get_horizontal_speed() <= point.stopped_speed
		var ratio: float = point.get_repair_progress() / 100.0
		if point.kind == Point.Kind.STOP:
			return _action("Pegando o módulo" if slow else "Pare para pegar o módulo", &"", ratio if slow else 0.0)
		if point.waiting:
			return _action("Ligar a van à bomba", &"interact", 0.0) if slow else _action("Pare para ligar a bomba", &"", 0.0)
		return _action("Instalar módulo", &"interact", ratio) if slow else _action("Pare para instalar", &"", 0.0)
	if cable.is_attached():
		return _action("Soltar cabo", &"interact", 0.0)
	if cable.can_attach():
		return _action("Engatar cabo", &"interact", 0.0)
	return {}


func _action(text: String, key: StringName, ratio: float) -> Dictionary:
	return {"text": text, "key": key, "ratio": ratio}


func _on_objective_changed(objective: Node3D, _number: int, _total: int) -> void:
	for id: String in points:
		if points[id] == objective:
			_current = id
	_stage_started = _controller.elapsed_time
	_log("stage_start", {"stage": _current})


func _physics_process(delta: float) -> void:
	var playing: bool = _controller.state == SessionController.State.RUNNING
	cable.enabled = playing
	if not playing or _current.is_empty():
		return
	_watch_zones()
	_watch_stuck(delta)
	var flat: Vector3 = _van.global_position - bay.service_position()
	var distance: float = Vector2(flat.x, flat.z).length()
	_near_bay = distance < (BAY_FAR if _near_bay else BAY_NEAR)
	if _current == "patio":
		_patio_hints(distance)
	elif _current == "captacao":
		_run_intake(delta)


# Acelerando ou dando ré sem sair do lugar (enganchada, atravessada ou tombada). Na bomba isso é o
# jogo, e com o cabo esticado é o reboque pedindo mais força.
func _watch_stuck(delta: float) -> void:
	var pushing: bool = (_van.player_input_enabled and not _van.drive_locked and not cable.is_attached()
		and absf(Input.get_axis("reverse", "accelerate")) > 0.5)
	if not pushing or _van.global_position.distance_to(_stuck_from) > 1.5:
		_stuck = 0.0
		_stuck_from = _van.global_position
		return
	_stuck += delta
	if _stuck >= STUCK_HINT_TIME:
		_stuck = 0.0
		_hint("presa", "Presa? %s reposiciona; aperte de novo para voltar a um ponto seguro." % ("Y" if InputDevice.gamepad else "R"))


func _patio_hints(distance: float) -> void:
	if bay.clear:
		return
	if distance < 24.0 and not cable.is_attached():
		_hint("olhal", "A van tem um cabo: encoste num olhal amarelo.")
	if cable.is_attached() and cable.slack_time > SLACK_HINT_TIME:
		_hint("folga", "Cabo frouxo: afaste a van para puxar.")


func _run_intake(delta: float) -> void:
	var point: Point = points.captacao
	var progress: float = point.get_repair_progress() / 100.0
	if not point.waiting and not point.repaired:
		if progress > 0.0 and not _installing:
			_installing = true
			_log("interaction_start", {"stage": "captacao"})
		elif progress <= 0.0:
			_installing = false
		return
	if _engage_left >= 0.0:
		_engage_left -= delta
		if _engage_left < 0.0 and point.is_van_nearby() and _van.linear_velocity.length() < 2.0:
			_engage_pump()
	elif (point.waiting and not pump.running and _van.player_input_enabled and point.is_van_nearby()
			and point.get_horizontal_speed() <= point.stopped_speed and Input.is_action_just_pressed("interact")):
		_engage_pump()


func _engage_pump() -> void:
	_engage_left = -1.0
	if pump.engage():
		_post("Motor na bomba: segure a pressão no verde. %s solta." % ("LT" if InputDevice.gamepad else "S"), HINT_TIME)


# Entradas e saídas de cada área de serviço, em qualquer ordem.
func _watch_zones() -> void:
	for id: String in points:
		var inside: bool = (points[id] as Point).contains(_van.global_position)
		if inside != _inside.get(id, false):
			_inside[id] = inside
			_log("zone_enter" if inside else "zone_exit", {"zone": id})


func _on_path_changed(clear: bool) -> void:
	if _controller.state != SessionController.State.RUNNING:
		return
	_log("path_clear" if clear else "path_blocked", {
		"since_stage_s": snappedf(_controller.elapsed_time - _stage_started, 0.01), "attaches": _tow_attaches,
	})
	if clear and _current == "patio" and not _path_reported:
		_path_reported = true
		_post("Passagem liberada", CONFIRMATION_TIME)


func _on_cable_attached(_load: Load, front: bool) -> void:
	_tow_attaches += 1
	_controller.record_extra("tow_connections", 1.0)
	_log("tow_attach", {"hitch": "frente" if front else "traseira", "length_m": snappedf(cable.length, 0.1)})


func _on_cable_released(reason: String, seconds: float, moved: float) -> void:
	_controller.record_extra("tow_distance", moved)
	_log("tow_release", {"reason": reason, "seconds": snappedf(seconds, 0.01), "moved_m": snappedf(moved, 0.01)})
	if reason == "rompeu":
		_post("O gancho escapou: engate de novo.", CONFIRMATION_TIME)


func _on_cable_jammed() -> void:
	_log("tow_jam")
	if _current == "patio" and not bay.clear:
		_hint("emperrada", "Emperrou: puxe mais reto, para fora da baia.")


func _on_installed() -> void:
	effects.unload_module()
	_engage_left = ENGAGE_DELAY
	_log("module_installed", {"since_stage_s": snappedf(_controller.elapsed_time - _stage_started, 0.01)})
	_post("Módulo instalado. Falta pressão na linha.", CONFIRMATION_TIME)


func _on_interrupted(reason: String) -> void:
	_installing = false
	_log("interaction_interrupted", {"stage": "captacao", "reason": reason})


func _on_burst() -> void:
	_controller.record_extra("relief_bursts", 1.0)
	_log("pump_burst", {"count": pump.bursts, "progress": snappedf(pump.progress, 0.01)})
	_post("A válvula de alívio estourou. Mais leve no pé.", CONFIRMATION_TIME)


func _on_pump_completed() -> void:
	_log("pump_done", {"seconds": snappedf(pump.engaged_time, 0.01), "bursts": pump.bursts})
	points.captacao.finish()


func _on_completed(id: String) -> void:
	_log("stage_done", {"stage": id, "seconds": snappedf(_controller.elapsed_time - _stage_started, 0.01)})
	match id:
		"repetidor":
			effects.show_diagnosis()
		"patio":
			bay.take_module()
			effects.load_module()
			_log("module_collected")
		"captacao":
			# Antes do fechamento do controlador, para o arrasto entrar no relatório.
			cable.release("fim")
			cable.enabled = false
	_post(STAGES[id].done, HINT_TIME if id == "repetidor" else CONFIRMATION_TIME)


# Cada dica aparece uma vez por partida.
func _hint(id: String, text: String) -> void:
	if _hints.has(id):
		return
	_hints[id] = true
	_log("hint", {"id": id})
	_post(text, HINT_TIME)


func _post(text: String, seconds: float) -> void:
	message_posted.emit(text, seconds)


func _log(kind: String, data: Dictionary = {}) -> void:
	logged.emit(kind, data)
