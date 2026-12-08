extends Node
## Plantão da Serra — Água de volta (WP-03E, ampliado nos WP-07, 12B e 12C). Quatro etapas: tirar o
## gerador do pântano; levá-lo ao repetidor, instalar e religar a energia; no complexo industrial, tirar
## com o cabo a caçamba da entrada e carregar o módulo na van; na captação, instalar e pressurizar a linha
## com o motor. Entrega a ordem ao SessionController, comanda a resposta do mundo e informa ao HUD o
## objetivo, o destino e a ação. Estado, entrada, motor e relatório continuam com o controlador.

## Confirmação ou dica passageira para o HUD.
signal message_posted(text: String, seconds: float)
## Registro do que aconteceu na missão, para quem quiser observar (telemetria e testes).
signal logged(kind: String, data: Dictionary)

const SessionController = preload("res://scripts/session_controller.gd")
const Point = preload("res://scripts/plantao_point.gd")
const Effects = preload("res://scripts/plantao_effects.gd")
const Audio = preload("res://audio/plantao_audio.gd")
const Bay = preload("res://scripts/patio_bay.gd")
const Loading = preload("res://scripts/loading_sequence.gd")
const Install = preload("res://scripts/install_sequence.gd")
const IntakeSite = preload("res://scripts/serra_intake_site.gd")
const YardSite = preload("res://scripts/serra_yard_site.gd")
const Cable = preload("res://scripts/tow/tow_cable.gd")
const Load = preload("res://scripts/tow/tow_load.gd")
const Pump = preload("res://scripts/pump_challenge.gd")
const PressureView = preload("res://scripts/pressure_view.gd")
const Finale = preload("res://scripts/finale_sequence.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const VanController = preload("res://scripts/van_controller.gd")
const Trailer = preload("res://scripts/tow/trailer.gd")
const Sequence = preload("res://scripts/repeater_sequence.gd")
const RepeaterSite = preload("res://scripts/serra_repeater_site.gd")
const Swamp = preload("res://scripts/serra_swamp.gd")
const Music = preload("res://audio/music_director.gd")
const Tips = preload("res://scripts/driving_tips.gd")

## Ordem do atendimento; a ordem do grupo de marcadores não importa.
const ORDER: Array[String] = ["gerador", "energia", "patio", "captacao"]
## Marcadores das instalações e o equipamento que cada um deve ter.
const MARKERS := {"repetidor": "QuadroTransmissao", "patio": "GeradorPatio", "captacao": "BombaPrincipal"}
const BRIEFING := "Sem energia no repetidor. Busque o gerador no pântano."
const FINAL_MESSAGE := "Abastecimento restabelecido"
const CONFIRMATION_TIME: float = 3.5
const HINT_TIME: float = 6.0
## Perto disto da vaga de carga, o objetivo passa a falar da caçamba (com folga para não piscar).
const BAY_NEAR: float = 40.0
const BAY_FAR: float = 46.0
## Cabo frouxo por este tempo, sem a passagem livre: lembrar de afastar a van.
const SLACK_HINT_TIME: float = 3.0
## Entre o módulo instalado e a mangueira ligar sozinha.
const ENGAGE_DELAY: float = 1.1
## Comandando sem sair do lugar por este tempo: lembrar de como se soltar.
const STUCK_HINT_TIME: float = 4.0
## Entrega do gerador: basta o centro dele na vaga pintada (com esta folga), de pé e devagar, em
## qualquer rumo; o encaixe o leva ao lugar e o endireita.
const INSTALL_MARGIN: float = 0.7
const INSTALL_SPEED: float = 3.5
const INSTALL_HOLD: float = 0.25
const SEAT_TIME: float = 0.9
## Distância do quadro (ou do gerador) em que dá para conectar a alimentação.
const CONNECT_REACH: float = 9.0
const CONNECT_SPEED: float = 2.0
## Carregamento: van quase parada, em pé e mais ou menos no rumo das faixas (cosseno), de frente ou de ré.
const LOAD_SPEED: float = 1.5
const LOAD_FACING: float = 0.64

const STAGES := {
	"gerador": {
		"marker_height": 3.2,
		"objective": "Busque o gerador no pântano",
		"done": "Gerador livre. Agora, ao repetidor.",
	},
	"energia": {
		"marker_height": 4.0,
		"objective": "Leve o gerador ao repetidor",
		"done": "Energia de volta. Há um módulo reserva no pátio.",
	},
	"patio": {
		"equipment": "GeradorPatio", "marker_height": 4.2,
		"objective": "Busque o módulo no complexo industrial",
		"done": "Carga pronta. Leve o módulo até a captação.",
	},
	"captacao": {
		"equipment": "BombaPrincipal", "marker_height": 4.8,
		"objective": "Leve o módulo até a captação",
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
var view: PressureView
var site: Node3D
var generator: Trailer
var sequence: Sequence
var loading: Loading
var intake: Node3D
var install: Install
var finale: Finale
## O gerador já está na vaga (permanente até o fim da partida).
var installed: bool = false

var _current: String = ""
var _stage_started: float = 0.0
var _near_bay: bool = false
var _hints: Dictionary = {}
var _inside: Dictionary = {}
var _engage_left: float = -1.0
var _tow_attaches: int = 0
var _path_reported: bool = false
var _stuck: float = 0.0
var _stuck_from := Vector3.ZERO
var _towed: Load
var _settle: float = 0.0
var _seat: Tween
## Camada e máscara do gerador, guardadas enquanto o encaixe o deixa atravessável.
var _contact := Vector2i.ZERO
var _boggy: float = 0.0
var _audio: Audio
## Quanto ainda dura o recado na tela.
var _message_left: float = 0.0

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
		match id:
			"gerador":
				point.global_position = Vector3(Swamp.TRAILER_SPOT.x, 0.0, Swamp.TRAILER_SPOT.y)
			"patio":
				point.global_position = bay.service_position()
			_:
				point.global_position = (markers["repetidor" if id == "energia" else id] as Node3D).global_position
		points[id] = point
		point.repair_completed.connect(_on_completed.bind(id))
		paths.append(NodePath("../%s/%s" % [name, point.name]))
	points.captacao.installed.connect(_on_installed)
	# O controlador ainda não passou pelo _ready: recebe a sequência antes de validá-la.
	_controller.repair_objective_paths = paths
	_controller.objective_changed.connect(_on_objective_changed)
	_audio = Audio.new()
	_audio.name = "Sons"
	_audio.mission = self
	_audio.controller = _controller
	add_child(_audio)
	var tips := Tips.new()
	tips.name = "Dicas"
	tips.mission = self
	tips.van = _van
	add_child(tips)
	# A rádio recomeça pela abertura a cada partida.
	Music.session(self)
	set_physics_process(true)


# Peças do mundo: carga do teto, as cenas do repetidor e do carregamento, a caçamba, o cabo e a bomba.
func _build_world(markers: Dictionary) -> void:
	effects = Effects.new()
	effects.name = "Efeitos"
	add_child(effects)
	effects.build(_van)
	site = (markers.repetidor as Node3D).get_parent() as Node3D
	sequence = Sequence.new()
	sequence.name = "Cenas"
	sequence.setup(site, _van, _controller, ((markers.patio as Node3D).get_parent() as Node3D).global_position,
		((markers.captacao as Node3D).get_parent() as Node3D).global_position)
	add_child(sequence)
	sequence.connected.connect(func() -> void: _log("power_connected"))
	sequence.finished.connect(_on_powered)
	bay = Bay.new()
	bay.name = "Baia"
	var yard := (markers.patio as Node3D).get_parent() as Node3D
	bay.setup(yard, _van)
	# Cada marcador é filho da instalação, posta no centro do seu pátio.
	bay.position = yard.global_position
	add_child(bay)
	bay.path_changed.connect(_on_path_changed)
	bay.skip.returned_home.connect(func() -> void: _log("load_returned"))
	loading = Loading.new()
	loading.name = "Carregamento"
	loading.setup(yard, _van, _controller)
	add_child(loading)
	loading.finished.connect(_on_loaded)
	intake = (markers.captacao as Node3D).get_parent() as Node3D
	intake.van = _van
	install = Install.new()
	install.name = "Instalacao"
	install.setup_install(intake, effects, _van, _controller)
	add_child(install)
	install.finished.connect(_on_module_seated)
	finale = Finale.new()
	finale.name = "Encerramento"
	finale.setup(intake, site, _van, _controller)
	add_child(finale)
	_controller.outro = finale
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
	pump.position = intake.global_position
	add_child(pump)
	pump.engaged.connect(func() -> void: _log("pump_engage", {"progress": snappedf(pump.progress, 0.01)}))
	pump.disengaged.connect(func(reason: String) -> void:
		_log("pump_release", {"reason": reason, "progress": snappedf(pump.progress, 0.01)}))
	view = PressureView.new()
	view.name = "VistaDaPressao"
	view.setup(pump)
	add_child(view)
	pump.engaged.connect(view.open)
	# Concluída, a câmera volta na hora: a cinematográfica final entra no mesmo quadro.
	pump.disengaged.connect(func(reason: String) -> void:
		if reason == "pronto":
			view.cut()
		else:
			view.close())
	pump.burst.connect(_on_burst)
	pump.completed.connect(_on_pump_completed)
	var warmup: Node = get_node_or_null(warmup_path)
	if warmup != null:
		var shown: Array[GeometryInstance3D] = [cable.get_warmup_node()]
		shown.append_array(bay.get_warmup_nodes())
		shown.append_array(pump.get_warmup_nodes())
		for node: GeometryInstance3D in shown:
			warmup.preview_paths.append(warmup.get_path_to(node))


## Exatamente um marcador para cada instalação, com o equipamento esperado; senão, vazio.
func _resolve_markers() -> Dictionary:
	var found: Dictionary = {}
	var scene: Node = get_parent()
	for marker: Node in get_tree().get_nodes_in_group(&"serra_service_point"):
		if not scene.is_ancestor_of(marker):
			continue
		var id: String = marker.get_meta("servico", "")
		if not MARKERS.has(id) or found.has(id) or marker.get_meta("equipamento", "") != MARKERS[id]:
			push_error("PlantaoMission: ponto de serviço inesperado ou repetido: %s (%s)" % [marker.get_path(), id])
			return {}
		found[id] = marker
	if found.size() != MARKERS.size():
		push_error("PlantaoMission: esperados %d pontos de serviço, encontrados %d." % [MARKERS.size(), found.size()])
		return {}
	return found


func _create_point(id: String) -> Point:
	var point := Point.new()
	point.name = id.capitalize()
	point.van_path = NodePath("../../" + String(_van.name))
	match id:
		"gerador":
			# Concluída pela própria missão, quando o gerador sai do atoleiro.
			point.kind = Point.Kind.EVENT
			point.radius = 8.0
		"energia":
			# Concluída ao fim da cena do repetidor; o volume é a vaga (só para registro).
			point.kind = Point.Kind.EVENT
			point.half_extents = Vector2(RepeaterSite.BAY_HALF.y, RepeaterSite.BAY_HALF.x)
			point.zone_yaw = -RepeaterSite.BAY_FORWARD.angle()
		"patio":
			# Concluída ao fim do carregamento; o volume é a vaga de carga.
			point.kind = Point.Kind.EVENT
			point.half_extents = YardSite.LOAD_HALF
		"captacao":
			# Instalação ao fim da cena do pórtico; conclusão pela pressão na linha.
			point.kind = Point.Kind.EVENT
			point.radius = IntakeSite.BAY_RADIUS
			point.stopped_speed = 0.8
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
	if _current == "gerador" or _current == "energia":
		return _generator_objective()
	match _current:
		"patio":
			if not _near_bay:
				return STAGES.patio.objective
			if point.is_van_nearby():
				return "Carregue o módulo"
			if bay.clear:
				return "Posicione a van para carregamento"
			return "Puxe a caçamba para fora" if cable.is_attached() else "Retire a caçamba"
		"captacao":
			if point.waiting:
				return "Pressurize a linha" if pump.running else "Ligue a van à bomba"
			return "Instale o módulo" if point.is_van_nearby() else String(STAGES.captacao.objective)
	return get_stage().objective


## Destino do losango na tela, ou null quando não há para onde apontar.
func get_marker_target() -> Variant:
	var point: Point = get_current_point()
	if point != null and (_current == "gerador" or _current == "energia"):
		return _generator_marker()
	if point == null or pump.running or point.is_van_nearby():
		return null
	if (_current == "patio" and loading.active) or (_current == "captacao" and install.active):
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
	if _current == "energia" and installed:
		if sequence.active or not _near_panel():
			return {}
		var still: bool = _van.linear_velocity.length() <= CONNECT_SPEED
		return _action("Conectar alimentação", &"interact", 0.0) if still else _action("Pare para conectar", &"", 0.0)
	if _current == "patio":
		if loading.active:
			return {}
		# Cabo preso ou ao alcance tem a vez; senão, a vaga oferece o carregamento.
		if point.is_van_nearby() and not cable.is_attached() and not cable.can_attach():
			if not _van_aligned():
				return _action("Alinhe a van com as faixas", &"", 0.0)
			if _van.linear_velocity.length() > LOAD_SPEED:
				return _action("Pare para carregar", &"", 0.0)
			return _action("Carregar módulo", &"interact", 0.0)
	if _current == "captacao":
		if install.active or not point.is_van_nearby():
			return {}
		var slow: bool = point.get_horizontal_speed() <= (point.stopped_speed if point.waiting else LOAD_SPEED)
		if point.waiting:
			return _action("Ligar a van à bomba", &"interact", 0.0) if slow else _action("Pare para ligar a bomba", &"", 0.0)
		return _action("Instalar módulo", &"interact", 0.0) if slow else _action("Pare para instalar", &"", 0.0)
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


## Quanto a música deve baixar agora. Calculado do estado, nunca guardado: cancelar, pular ou sair
## de uma cena não deixa o volume preso.
func music_duck() -> float:
	if _controller.state >= SessionController.State.FINISHED:
		return Music.DUCK_FINALE
	if sequence.playing or loading.active or install.active:
		return Music.DUCK_FILM
	# O intervalo antes de a mangueira ligar já conta, para o volume não subir e descer entre os passos.
	if sequence.active or pump.running or view.active or _engage_left >= 0.0:
		return Music.DUCK_PUZZLE
	return 1.0


## Dirigindo, sem cena, quebra-cabeça nem recompensa na tela.
func music_driving() -> bool:
	var rewards: Node = get_node_or_null("../StuntRewards")
	return (_controller.state == SessionController.State.RUNNING and not _controller.presenting
		and music_duck() >= 1.0 and (rewards == null or not rewards.is_showing()))


## Dica de condução: uma vez por partida e sem atropelar o recado ou a ação que estão na tela.
func tip(id: String, text: String) -> bool:
	if _hints.has(id) or _message_left > 0.0 or not get_prompt().is_empty():
		return false
	_hint(id, text)
	return true


func _physics_process(delta: float) -> void:
	_message_left = maxf(0.0, _message_left - delta)
	var playing: bool = _controller.state == SessionController.State.RUNNING
	cable.enabled = playing
	if generator == null:
		_bind_generator()
	_restore_contact()
	if not playing or _current.is_empty():
		return
	_watch_zones()
	_watch_stuck(delta)
	var flat: Vector3 = _van.global_position - bay.service_position()
	var distance: float = Vector2(flat.x, flat.z).length()
	_near_bay = distance < (BAY_FAR if _near_bay else BAY_NEAR)
	match _current:
		"gerador":
			_run_rescue(delta)
		"energia":
			_run_delivery(delta)
		"patio":
			_run_loading(distance)
		"captacao":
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


# Parada na vaga, a interação chama a ponte rolante.
func _run_loading(distance: float) -> void:
	if loading.active:
		return
	if (_van.player_input_enabled and points.patio.is_van_nearby() and _van_ready_to_load()
			and Input.is_action_just_pressed("interact")):
		loading.start()
		_log("module_loading", {"since_stage_s": snappedf(_controller.elapsed_time - _stage_started, 0.01)})
		return
	bay.set_guide(bay.clear)
	_patio_hints(distance)


func _van_aligned() -> bool:
	var forward := Vector2(-_van.global_basis.z.x, -_van.global_basis.z.z).normalized()
	return absf(forward.x) >= LOAD_FACING


func _van_ready_to_load() -> bool:
	return (not cable.is_attached() and not cable.can_attach() and not _van.is_reset_pending()
		and _van.global_basis.y.y > 0.8 and _van.linear_velocity.length() <= LOAD_SPEED and _van_aligned())


func _on_loaded() -> void:
	points.patio.finish()


func _patio_hints(distance: float) -> void:
	if bay.clear:
		return
	if distance < 24.0 and not cable.is_attached():
		_hint("olhal", "A van tem um cabo: encoste num olhal amarelo.")
	if cable.is_attached() and cable.slack_time > SLACK_HINT_TIME:
		_hint("folga", "Cabo frouxo: afaste a van para puxar.")


func _run_intake(delta: float) -> void:
	var point: Point = points.captacao
	if install.active:
		return
	if not point.waiting:
		if point.repaired:
			return
		intake.set_guide(true)
		if (_van.player_input_enabled and point.is_van_nearby() and _van_ready_to_install()
				and Input.is_action_just_pressed("interact")):
			install.start()
			_log("interaction_start", {"stage": "captacao"})
		return
	if _engage_left >= 0.0:
		_engage_left -= delta
		if _engage_left < 0.0 and point.is_van_nearby() and _van.linear_velocity.length() < 2.0:
			_engage_pump()
	elif (point.waiting and not pump.running and _van.player_input_enabled and point.is_van_nearby()
			and point.get_horizontal_speed() <= point.stopped_speed and Input.is_action_just_pressed("interact")):
		_engage_pump()


# Só com o módulo a bordo (é o carregado no pátio), a van de pé e quase parada.
func _van_ready_to_install() -> bool:
	return (effects.carries_module() and not _van.is_reset_pending() and _van.global_basis.y.y > 0.8
		and _van.linear_velocity.length() <= LOAD_SPEED)


func _on_module_seated() -> void:
	points.captacao.finish()


func _engage_pump() -> void:
	_engage_left = -1.0
	if pump.engage():
		_post("Mantenha a pressão na faixa verde. %s solta." % ("LT" if InputDevice.gamepad else "S"), HINT_TIME)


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


func _on_cable_attached(load_body: Load, front: bool) -> void:
	_towed = load_body
	if load_body == generator:
		generator.towing = true
	_tow_attaches += 1
	_controller.record_extra("tow_connections", 1.0)
	_log("tow_attach", {"hitch": "frente" if front else "traseira", "length_m": snappedf(cable.length, 0.1)})


func _on_cable_released(reason: String, seconds: float, moved: float) -> void:
	# O arrasto contado nos resultados é o da caçamba; levar o gerador é o próprio serviço.
	if _towed == generator and generator != null:
		generator.towing = false
	else:
		_controller.record_extra("tow_distance", moved)
	_log("tow_release", {"reason": reason, "seconds": snappedf(seconds, 0.01), "moved_m": snappedf(moved, 0.01)})
	if reason == "rompeu":
		_post("O gancho escapou: engate de novo.", CONFIRMATION_TIME)


func _on_cable_jammed() -> void:
	_log("tow_jam")
	if _towed == generator and generator != null and generator.bog > 0.0:
		_turbo_hint()
	if _current == "patio" and not bay.clear:
		_hint("emperrada", "Emperrou: puxe mais reto, para longe da entrada.")


func _on_installed() -> void:
	_engage_left = ENGAGE_DELAY
	_log("module_installed", {"since_stage_s": snappedf(_controller.elapsed_time - _stage_started, 0.01)})
	_post("Módulo instalado. Falta pressão na linha.", CONFIRMATION_TIME)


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
		"energia":
			_audio.restore_repeater()
		"patio":
			bay.set_guide(false)
			bay.take_module()
			effects.load_module()
			_log("module_collected")
		"captacao":
			# Antes do fechamento do controlador, para o arrasto entrar no relatório.
			cable.release("fim")
			cable.enabled = false
			intake.set_guide(false)
			finale.queue()
	_post(STAGES[id].done, HINT_TIME if id == "gerador" or id == "energia" else CONFIRMATION_TIME)


# ---- Gerador: resgate, entrega e conexão --------------------------------------------------------

# A carretinha nasce no _ready da Serra, depois deste.
func _bind_generator() -> void:
	var rig: Node = get_parent().get_node_or_null("Carretinha")
	if rig == null:
		return
	generator = rig.trailer
	points.gerador.global_position = generator.global_position


func _run_rescue(delta: float) -> void:
	if generator == null:
		return
	var hooked: bool = cable.load_body == generator
	# Solto do barro e engatado (ou já arrancado dali): resgate feito.
	if generator.bog <= 0.0 and (hooked or generator.global_position.distance_to(points.gerador.global_position) > 6.0):
		points.gerador.finish()
		return
	# Acelerando sem turbo e sem sair do lugar: a dica do turbo, uma vez.
	var straining: bool = (hooked and generator.bog > 0.0 and not _van.turbo_active
		and Input.get_action_strength("accelerate") > 0.5 and _van.linear_velocity.length() < 2.5)
	_boggy = _boggy + delta if straining else 0.0
	if _boggy >= 2.0:
		_turbo_hint()


func _turbo_hint() -> void:
	_hint("turbo_lama", "Segure %s: o turbo ajuda a arrancar o gerador." % ("A" if InputDevice.gamepad else "Shift"))


func _run_delivery(delta: float) -> void:
	if generator == null or sequence.active:
		return
	if not installed:
		site.set_guide(true)
		_watch_bay(delta)
	elif (_van.player_input_enabled and _near_panel() and _van.linear_velocity.length() <= CONNECT_SPEED
			and Input.is_action_just_pressed("interact")):
		sequence.open_puzzle(generator)
		_log("power_puzzle")


func _generator_in_bay() -> bool:
	var offset: Vector2 = site.bay_offset(generator.global_position)
	return (absf(offset.x) <= RepeaterSite.BAY_HALF.x + INSTALL_MARGIN
		and absf(offset.y) <= RepeaterSite.BAY_HALF.y + INSTALL_MARGIN)


# Basta o gerador chegar de pé e devagar à vaga, em qualquer rumo, engatado ou não.
func _watch_bay(delta: float) -> void:
	var parked: bool = _generator_in_bay()
	if parked and not generator.is_upright():
		parked = false
		_hint("tombado", "O gerador está tombado: puxe até ele ficar de pé.")
	parked = parked and generator.linear_velocity.length() <= INSTALL_SPEED
	if parked and _van_in_the_way():
		parked = false
		_hint("na_vaga", "Afaste um pouco a van da vaga.")
	_settle = _settle + delta if parked else 0.0
	if _settle >= INSTALL_HOLD:
		_install_generator()


func _van_in_the_way() -> bool:
	var room := BoxShape3D.new()
	room.size = Vector3(2.0, 1.4, 4.2)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.transform = site.bay_pose(generator.global_transform).translated_local(Vector3(0.0, 0.4, -0.5))
	query.exclude = [generator.get_rid()]
	for hit: Dictionary in _van.get_world_3d().direct_space_state.intersect_shape(query, 8):
		if hit.collider == _van:
			return true
	return false


# Solta o cabo, assenta o gerador na vaga e o torna parte da instalação: não dá mais para levá-lo.
func _install_generator() -> void:
	installed = true
	cable.release("entregue")
	generator.remove_from_group(Load.GROUP)
	generator.highlight(-1)
	generator.freeze = true
	site.set_guide(false)
	# Deslizando até o lugar ele não esbarra em nada: a van nunca fica presa nem é empurrada.
	_contact = Vector2i(generator.collision_layer, generator.collision_mask)
	generator.collision_layer = 0
	generator.collision_mask = 0
	var from: Transform3D = generator.global_transform
	var to: Transform3D = site.bay_pose(from)
	_seat = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_seat.tween_method(func(ratio: float) -> void: generator.global_transform = from.interpolate_with(to, ratio),
		0.0, 1.0, SEAT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_seat.tween_callback(site.play_plug)
	_log("generator_installed", {"since_stage_s": snappedf(_controller.elapsed_time - _stage_started, 0.01)})
	_post("Gerador posicionado. Conecte a alimentação.", HINT_TIME)


# Já no lugar, volta a ser sólido assim que a van não estiver em cima.
func _restore_contact() -> void:
	if _contact == Vector2i.ZERO or _seat.is_running() or _van_in_the_way():
		return
	generator.collision_layer = _contact.x
	generator.collision_mask = _contact.y
	_contact = Vector2i.ZERO


func _near_panel() -> bool:
	var from: Vector3 = _van.global_position
	return from.distance_to(site.panel_position()) <= CONNECT_REACH or from.distance_to(generator.global_position) <= CONNECT_REACH - 2.0


func _on_powered() -> void:
	_log("repeater_powered")
	points.energia.finish()


func _generator_objective() -> String:
	if generator == null:
		return STAGES[_current].objective
	var hooked: bool = cable.load_body == generator
	var away: float = _van.global_position.distance_to(generator.global_position)
	if _current == "gerador":
		if hooked:
			return "Tire o gerador do atoleiro"
		return "Engate o gerador" if away < 14.0 else String(STAGES.gerador.objective)
	if installed:
		return "Conecte a alimentação"
	# Já na vaga (parando, ou com a van no caminho), não se pede para engatar de novo.
	if _generator_in_bay() and generator.is_upright():
		return "Pare o gerador na área marcada"
	if not hooked:
		return "Engate o gerador de novo" if away < 20.0 else "Volte para buscar o gerador"
	if _van.global_position.distance_to(site.panel_position()) < 35.0:
		return "Pare o gerador na área marcada"
	return STAGES.energia.objective


# Aponta para o que falta: o gerador solto, a vaga ou o quadro.
func _generator_marker() -> Variant:
	if generator == null:
		return get_current_point().global_position + Vector3.UP * 3.2
	if installed:
		return null if sequence.active else site.panel_position() + Vector3.UP * 2.6
	if _current == "energia" and cable.load_body == generator:
		return get_current_point().global_position + Vector3.UP * float(STAGES.energia.marker_height)
	return generator.global_position + Vector3.UP * float(STAGES.gerador.marker_height)


# Cada dica aparece uma vez por partida.
func _hint(id: String, text: String) -> void:
	if _hints.has(id):
		return
	_hints[id] = true
	_log("hint", {"id": id})
	_post(text, HINT_TIME)


func _post(text: String, seconds: float) -> void:
	_message_left = seconds
	message_posted.emit(text, seconds)


func _log(kind: String, data: Dictionary = {}) -> void:
	logged.emit(kind, data)
