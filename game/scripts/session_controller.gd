extends Node
## Ciclo de vida da sessão, do preparo ao relatório dos serviços concluídos.
signal objective_changed(objective: Node3D, service_number: int, total_services: int)

const VanController = preload("res://scripts/van_controller.gd")
const RepairEquipment = preload("res://scripts/repair_antenna.gd")
const SessionStats = preload("res://scripts/session_stats.gd")
const VanAudio = preload("res://audio/van_audio.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")
const IntroOverlay = preload("res://scripts/ui/intro_overlay.gd")
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
enum State { PREPARATION, COUNTDOWN, RUNNING, FINISHED, RESULTS }

@export var repair_objective_path: NodePath = NodePath("../RepairAntenna")
@export var repair_objective_paths: Array[NodePath] = []
## Som da van opcional (vazio = sem som, como em session_trial). O controlador o vincula
## à van em _ready e o liga só na contagem e na corrida (ver _sync_engine_audio).
## O vínculo não é serializado na cena: a referência `vehicle` do componente não foi
## resolvida no teste real do WP-02.
@export var engine_audio_path: NodePath
## Reposicionamento no último serviço concluído (protótipo). Na Serra quem manda na recuperação é
## o MapLimits, e o plantão desliga isto.
@export var manage_recovery: bool = true
## Contagem regressiva em segundos; 0 libera a van sem contagem.
@export_range(0, 5) var countdown_seconds: int = 3
## Câmera que apresenta a van antes de liberar o controle (vazio = sem apresentação).
@export var intro_camera_path: NodePath
## Espera entre o último serviço e o relatório, para o efeito no mundo ser visto.
@export_range(0.0, 10.0) var results_delay: float = 0.0

var state: State = State.PREPARATION:
	set(value):
		state = value
		_sync_engine_audio()
## Instante monotônico; o tempo acumulado abaixo acompanha os passos de física.
var session_started_at_usec: int = 0
var elapsed_time: float = 0.0
var _repair_objectives: Array[RepairEquipment] = []
var _completed_services: int = 0
var _repair_was_active: bool = false
var _monitor_was_processing: bool = false
var _countdown_tween: Tween
var _stats: SessionStats = SessionStats.new()
## Cinematográfica da missão em andamento: o relógio e os contadores esperam.
var presenting: bool = false
## Encerramento encenado (WP-12D): quem tiver "pending", "playing" e o sinal "finished". Sem ele, vale
## results_delay.
var outro: Node

@onready var _prop_tracker: Node = get_node_or_null("../PropImpactTracker")
@onready var _playground: Node = get_node_or_null("../Playground")
@onready var _results_ui: CanvasLayer = get_node_or_null("../SessionResults") as CanvasLayer
@onready var _van: VanController = get_node_or_null("../VanPrototype") as VanController
@onready var _engine_audio: VanAudio = (
	get_node_or_null(engine_audio_path) as VanAudio if not engine_audio_path.is_empty() else null
)
@onready var _monitor: Node = get_node_or_null("../StuntRewards/StuntMonitor")
@onready var _countdown: CenterContainer = get_node_or_null("../SessionUI/Center") as CenterContainer
@onready var _panel: PanelContainer = get_node_or_null("../SessionUI/Center/Panel") as PanelContainer
@onready var _label: Label = get_node_or_null("../SessionUI/Center/Panel/Margin/Message") as Label


func _ready() -> void:
	var required_nodes: Dictionary = {
		"VanPrototype": _van,
		"SessionResults": _results_ui,
		"StuntRewards/StuntMonitor": _monitor,
	}
	if countdown_seconds > 0:
		required_nodes.merge({
			"SessionUI/Center": _countdown,
			"SessionUI/Center/Panel": _panel,
			"SessionUI/Center/Panel/Margin/Message": _label,
		})
	var valid: bool = true
	for path in required_nodes:
		if not is_instance_valid(required_nodes[path]):
			push_error("SessionController: nó obrigatório ausente ou de tipo incorreto: " + path)
			valid = false
	if not valid:
		set_physics_process(false)
		return
	var paths: Array[NodePath] = repair_objective_paths
	if paths.is_empty():
		paths = [repair_objective_path]
	for path in paths:
		var objective := get_node_or_null(path) as RepairEquipment
		if objective == null or _repair_objectives.has(objective):
			push_error("SessionController: objetivo de reparo inválido ou duplicado: %s" % path)
			set_physics_process(false)
			return
		_repair_objectives.append(objective)

	# Vínculo explícito do motor à van, como o laboratório de áudio faz com set_vehicle.
	if not engine_audio_path.is_empty():
		if _engine_audio == null:
			push_error("SessionController: VanAudio não encontrado em: %s" % engine_audio_path)
		else:
			_engine_audio.set_vehicle(_van)

	# Amostra após o monitor (prioridade 100), sem alterar a ordem da física.
	process_physics_priority = 200
	_monitor.stunt_landed.connect(_on_stunt_landed)
	if _prop_tracker != null:
		_prop_tracker.prop_hit.connect(_on_prop_hit)
	if _playground != null:
		_playground.destroyed.connect(_on_object_destroyed)
	_results_ui.restart_requested.connect(_restart_session)
	_results_ui.menu_requested.connect(_return_to_menu)
	_repair_was_active = _repair_objectives[0].active
	for objective in _repair_objectives:
		objective.set_active(false)
		objective.repair_completed.connect(_on_repair_completed.bind(objective))
	for source in get_parent().find_children("*", "Node3D", true, false):
		if source.has_signal("tree_broken"):
			source.tree_broken.connect(_on_tree_broken.bind(source.get_instance_id()))
	_van.set_player_input_enabled(false)
	_monitor_was_processing = _monitor.is_physics_processing()
	_monitor.set_physics_process(false)
	if _countdown != null:
		_countdown.hide()
	var warmup: Node = get_node_or_null("../VisualWarmup")
	if warmup != null and not warmup.is_prepared:
		await warmup.prepared
	state = State.COUNTDOWN
	# A apresentação faz parte da espera: van sem comando, relógio e contadores parados.
	var camera: Node = get_node_or_null(intro_camera_path) if not intro_camera_path.is_empty() else null
	if camera != null:
		await _present_van(camera)
	if countdown_seconds <= 0:
		_start_session()
		return
	_countdown.show()
	_countdown_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_show_countdown("Prepare-se", 64)
	_countdown_tween.tween_interval(1.0)
	for number in range(countdown_seconds, 0, -1):
		_countdown_tween.tween_callback(_show_countdown.bind(str(number), 132))
		_countdown_tween.tween_interval(1.0)
	_countdown_tween.tween_callback(_start_session)
	_countdown_tween.tween_callback(_countdown.hide)


## Órbita em volta da van, com o HUD guardado até a entrega do controle.
func _present_van(camera: Node) -> void:
	camera.prepare_intro(LoadingScreen.restarted)
	if not camera.is_intro_active():
		return
	var hidden: Array[CanvasLayer] = []
	for path: String in ["../DrivingHUD", "../ObjectiveUI", "../StuntRewards"]:
		var layer := get_node_or_null(path) as CanvasLayer
		if layer != null and layer.visible:
			layer.hide()
			hidden.append(layer)
	var overlay := IntroOverlay.new()
	overlay.name = "IntroOverlay"
	overlay.camera = camera
	overlay.short = LoadingScreen.restarted
	add_child(overlay)
	await overlay.done
	for layer: CanvasLayer in hidden:
		layer.show()
		var panel := layer.get_node_or_null("Panel") as Control
		if panel != null:
			panel.modulate.a = 0.0
			create_tween().tween_property(panel, "modulate:a", 1.0, 0.35)


## O motor só soa com a sessão em contagem ou corrida: não toca no aquecimento
## visual e se apaga (com fade do próprio componente) ao encerrar. A pausa não passa
## por aqui: os players pausam junto com a árvore.
func _sync_engine_audio() -> void:
	if _engine_audio != null:
		_engine_audio.engine_enabled = state == State.COUNTDOWN or state == State.RUNNING


func _physics_process(delta: float) -> void:
	if state == State.RUNNING and not presenting:
		elapsed_time += delta
		_stats.sample_motion(_van, delta, Input.is_action_just_pressed("reset_vehicle") or _van.is_reset_pending())


func _show_countdown(message: String, font_size: int) -> void:
	_label.text = message
	_label.add_theme_font_size_override("font_size", font_size)


func _start_session() -> void:
	if state != State.COUNTDOWN:
		return
	session_started_at_usec = Time.get_ticks_usec()
	elapsed_time = 0.0
	_stats.start(_van, _monitor.total_points, _monitor.total_stars)
	state = State.RUNNING
	if _prop_tracker != null:
		_prop_tracker.start()
	_van.set_player_input_enabled(true)
	_monitor.set_physics_process(_monitor_was_processing)
	_activate_current_objective(_repair_was_active)


func _activate_current_objective(enabled: bool = true) -> void:
	var objective: RepairEquipment = _repair_objectives[_completed_services]
	objective.set_active(enabled)
	objective_changed.emit(objective, _completed_services + 1, _repair_objectives.size())


func _on_repair_completed(objective: RepairEquipment) -> void:
	if state != State.RUNNING or not objective.repaired or objective != _repair_objectives[_completed_services]:
		return
	_completed_services += 1
	if _completed_services == _repair_objectives.size():
		_finish_session()
	else:
		if manage_recovery:
			_set_recovery_point_here()
		_activate_current_objective()


func _set_recovery_point_here() -> void:
	# Quedas fora do mapa voltam ao último serviço, onde a van já estava estacionada.
	var forward: Vector3 = (-_van.global_basis.z).slide(Vector3.UP)
	var heading: float = atan2(-forward.x, -forward.z) if forward.length_squared() > 0.01 else 0.0
	_van.set_recovery_point(Transform3D(Basis(Vector3.UP, heading), _van.global_position + Vector3.UP * 0.4))


func _on_stunt_landed(result: Dictionary) -> void:
	if state == State.RUNNING:
		_stats.record_stunt(result)


func _on_tree_broken(index: int, _impact_speed: float, source_id: int) -> void:
	if state == State.RUNNING:
		_stats.record_tree(source_id, index)


func _on_prop_hit(instance_id: int, category: String, _approach_speed: float) -> void:
	if state == State.RUNNING:
		_stats.record_prop(instance_id, category)


func _on_object_destroyed(instance_id: int, category: String, _speed: float, airborne: bool) -> void:
	if state == State.RUNNING:
		_stats.record_destroyed(instance_id, category, airborne, elapsed_time)
		# Quebrar no meio de um combo o mantém vivo (os pontos do objeto continuam só nas estatísticas).
		_monitor.note_destruction()


## Estatísticas das mecânicas da missão (cabo, bomba), somadas só com a partida em andamento.
func record_extra(key: String, amount: float) -> void:
	if state == State.RUNNING:
		_stats.record_extra(key, amount)


func get_results() -> Dictionary:
	var result: Dictionary = _stats.get_snapshot()
	if _repair_objectives.size() > 1:
		result = result.duplicate()
		result["services_completed"] = _completed_services
		result["services_total"] = _repair_objectives.size()
		result.make_read_only()
	return result


func _finish_session() -> void:
	if state != State.RUNNING:
		return
	state = State.FINISHED
	if _prop_tracker != null:
		_prop_tracker.stop()
	# Só resultados já emitidos entram no fechamento. Um pouso ainda pendente
	# não concede recompensa tardia, nem exige alterar a detecção do monitor.
	_monitor.set_physics_process(false)
	_stats.finish(elapsed_time)
	_van.set_player_input_enabled(false)
	if _countdown_tween != null and _countdown_tween.is_valid():
		_countdown_tween.kill()
	if _countdown != null:
		_countdown.hide()
	if outro != null and outro.pending:
		# Relógio e estatísticas já fecharam: a cena não altera o relatório. Um quadro a mais, para o comando
		# que a pula não chegar aos botões.
		await outro.finished
		await get_tree().process_frame
		if not is_inside_tree():
			return
	elif results_delay > 0.0:
		# O relógio já parou e a van não recebe comandos: só se assiste ao efeito.
		await get_tree().create_timer(results_delay, false, true).timeout
		if not is_inside_tree():
			return
	# Encerra as apresentações de gameplay antes de abrir o relatório.
	get_node("../StuntRewards")._hide_panel()
	for path in ["../StuntRewards", "../DrivingHUD", "../ObjectiveUI"]:
		var layer := get_node_or_null(path) as CanvasLayer
		if layer != null:
			layer.hide()
	var repair_ui := _repair_objectives[0].get_node_or_null("MissionUI") as CanvasLayer
	if repair_ui != null:
		repair_ui.hide()
	var result: Dictionary = get_results()
	print("\n=======================================\nVAN 4X4 — SESSÃO ENCERRADA\n=======================================")
	if result.has("services_total"):
		print("Serviços concluídos: %d/%d" % [result.services_completed, result.services_total])
	print("Tempo total: %.2f s\nDistância percorrida: %.2f m" % [result.elapsed_time, result.distance])
	print("\nSaltos: %d\nMaior salto: %.2f m\nMaior tempo no ar: %.2f s\nTempo total no ar: %.2f s" % [result.jumps, result.longest_jump, result.longest_air_time, result.total_air_time])
	print("\nGiros frontais: %d\nGiros laterais: %d\nGiros totais: %d" % [result.pitch_rotations, result.roll_rotations, result.rotations])
	print("\nPousos limpos: %d\nPousos brutais: %d\nCapotamentos após salto: %d" % [result.clean_landings, result.brutal_landings, result.rollovers])
	print("\nÁrvores derrubadas: %d\nCaixas atingidas: %d\nBarris atingidos: %d\nCones atingidos: %d\nProps únicos: %d" % [result.trees_broken, result.crates_hit, result.barrels_hit, result.cones_hit, result.props_hit])
	print("Caixas destruídas: %d (maior sequência: %d)" % [result.crates_destroyed, result.best_destruction_chain])
	print("\nDrifts: %d\nTempo em drift: %.2f s\nMaior drift: %.2f s\nDistância em drift: %.1f m\nPontos de drift: %d" % [result.drifts, result.drift_time, result.longest_drift, result.drift_distance, result.drift_points])
	print("\nPontos de façanhas: %d\nPontos de árvores: %d\nPontos de props: %d\nPONTOS TOTAIS: %d\nEstrelas acumuladas: %d\n=======================================" % [result.points, result.tree_points, result.prop_points, result.total_points, result.stars])
	_results_ui.present(result)
	state = State.RESULTS


func _restart_session() -> void:
	if state != State.RESULTS:
		return
	get_tree().paused = false
	LoadingScreen.restart(get_tree())


func _return_to_menu() -> void:
	if state != State.RESULTS:
		return
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	if error != OK:
		push_error("SessionController: não foi possível abrir o menu principal: " + error_string(error))
		_results_ui.present(get_results())
		_results_ui.show_all()
