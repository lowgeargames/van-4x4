extends SceneTree
## Teste focal do Plantão da Serra (WP-03E), sem frameworks:
##   godot --headless --path game --script res://tests/plantao_test.gd
## Dirige a van de verdade nos volumes. Sem janela não há colisão confiável da mata nem preparo
## gráfico: aqui valem ordem, ações, cancelamento, conclusão única, pausa, reinício, resgate,
## relatório e menu. Conferir também o log por ERROR e WARNING.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const MENU := "res://scenes/main_menu.tscn"
const State := preload("res://scripts/session_controller.gd").State
const FINAL_MESSAGE := preload("res://scripts/plantao_mission.gd").FINAL_MESSAGE
# Partidas fora de cada volume, relativas ao ponto de serviço (x, z).
const STARTS := {"repetidor": Vector2(-9.9, 5.1), "patio": Vector2(-3.5, -10.4), "captacao": Vector2(-10.6, 6.6)}

var _failures: Array[String] = []
var _messages: Array[String] = []
var _interruptions: Array[String] = []
var scene: Node3D
var van: RigidBody3D
var controller: Node
var mission: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print("[ok]    " if condition else "[FALHA] ", message)
	if not condition:
		_failures.append(message)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _until(predicate: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if predicate.call():
			return true
		await physics_frame
	return predicate.call()


func _open() -> bool:
	change_scene_to_file(PLANTAO)
	await scene_changed
	return await _bind()


func _bind() -> bool:
	scene = current_scene
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	mission = scene.get_node("Plantao")
	_messages.clear()
	_interruptions.clear()
	mission.message_posted.connect(func(text: String, _seconds: float) -> void: _messages.append(text))
	mission.points.captacao.interrupted.connect(func(reason: String) -> void: _interruptions.append(reason))
	var running: bool = await _until(func() -> bool: return controller.state == State.RUNNING, 8.0)
	await _frames(30)
	return running


func _point(id: String) -> Node3D:
	return mission.points[id]


func _release() -> void:
	for action in ["accelerate", "reverse", "steer_left", "steer_right", "interact", "reset_vehicle"]:
		Input.action_release(action)


func _place(at: Vector3, towards: Vector3) -> void:
	_release()
	van.freeze = true
	var flat := Vector3(towards.x - at.x, 0.0, towards.z - at.z).normalized()
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 60.0, at + Vector3.DOWN * 60.0)
	query.exclude = [van.get_rid()]
	var hit: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(query)
	var floor_y: float = hit.position.y if not hit.is_empty() else at.y
	van.global_transform = Transform3D(Basis.looking_at(flat), Vector3(at.x, floor_y + 0.9, at.z))
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await physics_frame
	van.freeze = false
	van.sleeping = false
	await _frames(40)


func _start_of(id: String) -> void:
	var target: Vector3 = _point(id).global_position
	var offset: Vector2 = STARTS[id]
	await _place(target + Vector3(offset.x, 0.0, offset.y), target)


# Dirige até o alvo; com "stop", freia até parar sobre ele.
func _drive(target: Vector3, speed_limit: float, stop: bool, seconds: float = 12.0, until: Callable = Callable()) -> void:
	for i in int(seconds * 60.0):
		var pos: Vector3 = van.global_position
		var distance: float = Vector2(target.x - pos.x, target.z - pos.z).length()
		var forward := Vector2(-van.global_basis.z.x, -van.global_basis.z.z)
		var angle: float = forward.angle_to(Vector2(target.x - pos.x, target.z - pos.z))
		var steer: float = clampf(angle * 2.4, -1.0, 1.0) if distance > 1.5 else 0.0
		Input.action_press("steer_right", maxf(steer, 0.0))
		Input.action_press("steer_left", maxf(-steer, 0.0))
		var speed: float = Vector2(van.linear_velocity.x, van.linear_velocity.z).length()
		var wanted: float = minf(speed_limit, maxf(distance * 0.8, 0.8)) if stop else speed_limit
		if stop and distance <= 1.2:
			wanted = 0.0
		if speed < wanted - 0.1:
			Input.action_press("accelerate")
			Input.action_release("reverse")
		elif speed > wanted + 0.6 or (wanted == 0.0 and speed > 0.4):
			Input.action_release("accelerate")
			Input.action_press("reverse")
		else:
			Input.action_release("accelerate")
			Input.action_release("reverse")
		await physics_frame
		if until.is_valid() and until.call():
			break
		if (stop and distance <= 1.3 and speed < 0.4) or (not stop and distance < 1.0):
			break
	_release()
	await _frames(20)


func _press_reset() -> void:
	Input.action_press("reset_vehicle")
	await _frames(2)
	Input.action_release("reset_vehicle")
	await _frames(40)


func _run() -> void:
	print("== Plantão da Serra (Godot %s) ==" % Engine.get_version_info().string)
	await _check_scene()
	await _check_repeater()
	await _check_yard()
	await _check_intake_and_results()
	await _check_restart_and_rescue()
	await _check_menu()
	_release()
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.4).timeout
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _check_scene() -> void:
	_check(await _open(), "a cena abre direto e libera a van")
	for path in ["World", "ArtLayer/Instalacoes", "MapLimits/Walls", "PauseMenu", "DrivingHUD", "StuntRewards/StuntMonitor", "ObjectiveUI/Panel", "ObjectiveUI/ObjectiveMarker", "ObjectiveUI/Action", "SessionResults", "Plantao/Efeitos"]:
		_check(scene.get_node_or_null(path) != null, "plantão contém " + path)
	var paths: Array = controller.repair_objective_paths
	_check(paths.size() == 3 and str(paths[0]).ends_with("Repetidor") and str(paths[1]).ends_with("Patio") and str(paths[2]).ends_with("Captacao"), "sequência repetidor, pátio, captação")
	_check(_point("repetidor").active and not _point("patio").active and not _point("captacao").active, "só o primeiro ponto ativo")
	_check(_point("repetidor").kind != _point("patio").kind and _point("patio").kind != _point("captacao").kind and _point("repetidor").kind != _point("captacao").kind, "três ações distintas")
	_check(van.player_input_enabled, "entrada liberada pelo controlador")
	var engines: Array = scene.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n.has_method("set_vehicle"))
	_check(engines.size() == 1 and engines[0].engine_enabled, "um único som de van, ligado")
	_check(scene.get_node("PauseMenu").session_controller_path == NodePath("../SessionController") and scene.get_node("PauseMenu").can_pause(), "pausa segue o controlador")
	_check(scene.get_node("ObjectiveUI/Panel").visible, "objetivo visível ao liberar")
	var hud: Node = scene.get_node("ObjectiveUI")
	_check(hud._objective.text == "Vá até o repetidor" and hud._step.text == "01 / 03", "primeiro objetivo curto, 01 / 03")
	_check(hud._note.text == "A captação de água parou de responder.", "contexto inicial discreto, sem bloquear")
	_check(scene.get_node("ObjectiveUI/ObjectiveMarker").visible and not scene.get_node("ObjectiveUI/Action").is_shown(), "destino marcado e nenhuma ação ainda")
	_check(hud.find_children("*", "PanelContainer", true, false).is_empty(), "sem caixas de aviso no HUD")


func _check_repeater() -> void:
	# Fora de ordem: parar no pátio antes do repetidor não avança.
	await _start_of("patio")
	await _drive(_point("patio").global_position, 5.0, true)
	await _frames(90)
	_check(controller.get_results().services_completed == 0 and not _point("patio").repaired, "ponto fora de ordem não avança")
	# Teleporte para dentro do volume e R não concedem a passagem.
	var target: Vector3 = _point("repetidor").global_position
	await _place(target, target + Vector3(0.0, 0.0, -5.0))
	await _frames(60)
	_check(not _point("repetidor").repaired, "teleporte para dentro do volume não conta")
	await _press_reset()
	_check(not _point("repetidor").repaired, "R dentro do volume não conta")
	# Do outro lado da cerca (fora do compound) não dispara.
	await _place(target + Vector3(-12.0, 0.0, -2.0), target + Vector3(-12.0, 0.0, -10.0))
	await _drive(target + Vector3(-9.0, 0.0, -2.5), 4.0, true, 5.0)
	_check(not _point("repetidor").repaired, "fora do acesso, junto à cerca, não dispara")
	await _start_of("repetidor")
	await _drive(target, 8.0, false, 8.0, func() -> bool: return _point("repetidor").repaired)
	_check(_point("repetidor").repaired and controller.get_results().services_completed == 1, "passagem pelo acesso lê o diagnóstico")
	_check(_messages == ["Diagnóstico concluído"], "só a confirmação do diagnóstico: %s" % str(_messages))
	await process_frame
	var hud: Node = scene.get_node("ObjectiveUI")
	_check(hud._objective.text == "Pegue o módulo reserva" and hud._step.text == "02 / 03", "objetivo e progresso atualizam na hora")
	_check(mission.get_current_service() == "patio" and _point("patio").active, "próximo destino: pátio")
	_point("repetidor")._complete_repair()
	_check(controller.get_results().services_completed == 1, "conclusão repetida é ignorada")


func _check_yard() -> void:
	var target: Vector3 = _point("patio").global_position
	# Teleporte para a vaga não embarca sozinho.
	await _place(target, target + Vector3(0.0, 0.0, 5.0))
	await _frames(120)
	_check(not _point("patio").repaired, "teleporte para a vaga não embarca o módulo")
	# Passar rápido não embarca.
	await _start_of("patio")
	await _drive(target + Vector3(3.5, 0.0, 10.0) , 9.0, false, 4.0, func() -> bool: return van.global_position.distance_to(target) < 2.0)
	_check(not _point("patio").repaired, "passar pela vaga em velocidade não embarca")
	await _start_of("patio")
	var module_visible: bool = mission.effects._module.visible
	await _drive(target, 7.0, true)
	await _frames(60)
	_check(module_visible and _point("patio").repaired, "parar na vaga embarca o módulo")
	_check(not mission.effects._module.visible and "Módulo coletado" in _messages, "módulo some e é confirmado")
	await _frames(300)
	_check(_messages == ["Diagnóstico concluído", "Módulo coletado"], "nenhuma dica de caminho: %s" % str(_messages))


func _check_intake_and_results() -> void:
	var point: Node3D = _point("captacao")
	var target: Vector3 = point.global_position
	await _start_of("captacao")
	await _drive(target, 6.0, true)
	await _frames(60)
	_check(not point.repaired and point.get_repair_progress() == 0.0, "parar não instala sem segurar E")
	var prompt: Node = scene.get_node("ObjectiveUI/Action")
	_check(prompt.is_shown() and prompt.get_text() == "Instalar módulo" and prompt.get_ratio() == 0.0, "ação contextual na vaga")
	_check(scene.get_node("ObjectiveUI")._objective.text == "Instale o módulo" and not scene.get_node("ObjectiveUI/ObjectiveMarker").visible, "chegada: objetivo muda e o losango some")
	Input.action_press("interact")
	await _frames(45)
	var partial: float = point.get_repair_progress()
	Input.action_release("interact")
	await _frames(10)
	_check(partial > 20.0 and point.get_repair_progress() == 0.0 and "o botão foi solto" in _interruptions, "soltar E interrompe")
	_check(prompt.get_ratio() == 0.0 and _messages.size() == 2, "anel zera sem mensagem: %s" % str(_messages))
	# Sair da vaga no meio.
	Input.action_press("interact")
	await _frames(30)
	Input.action_press("reverse")
	await _until(func() -> bool: return not point.is_van_nearby(), 6.0)
	_release()
	await _frames(20)
	_check(not point.repaired and point.get_repair_progress() == 0.0 and _interruptions.size() >= 2, "mover ou sair da vaga interrompe")
	_check(not scene.get_node("ObjectiveUI/Action").is_shown(), "fora da vaga a ação some")
	await _start_of("captacao")
	await _drive(target, 6.0, true)
	# Pausa congela o progresso e o relógio; R no meio o zera.
	Input.action_press("interact")
	await _frames(40)
	var pause_menu: Node = scene.get_node("PauseMenu")
	var before_pause: float = point.get_repair_progress()
	var elapsed_before: float = controller.elapsed_time
	pause_menu.open()
	await create_timer(1.5).timeout
	_check(paused and before_pause > 20.0 and point.get_repair_progress() == before_pause and controller.elapsed_time == elapsed_before, "pausa congela progresso e relógio")
	pause_menu.resume()
	Input.action_press("reset_vehicle")
	await _frames(2)
	Input.action_release("reset_vehicle")
	await _frames(3)
	_check(not point.repaired and point.get_repair_progress() < before_pause, "R no meio da instalação não a conclui")
	Input.action_release("interact")
	await _frames(40)
	# Instalação completa: exige um segundo e meio seguido.
	Input.action_press("interact")
	await _frames(75)
	_check(not point.repaired and point.get_repair_progress() > 60.0, "antes de 1,5 s ainda não concluiu")
	var ring: float = scene.get_node("ObjectiveUI/Action").get_ratio()
	_check(absf(ring - point.get_repair_progress() / 100.0) < 0.03, "anel segue a duração real (%.2f)" % ring)
	var done: bool = await _until(func() -> bool: return point.repaired, 2.0)
	_release()
	_check(done, "segurar E parado instala o módulo")
	_check(controller.state == State.FINISHED and not scene.get_node("SessionResults").visible, "efeito visível antes do relatório")
	_check(FINAL_MESSAGE in _messages, "confirmação do abastecimento")
	var results: Node = scene.get_node("SessionResults")
	var shown: bool = await _until(func() -> bool: return results.visible, 8.0)
	_check(shown and controller.state == State.RESULTS, "relatório apresentado")
	_check(mission.effects.is_restored() and mission.effects.get_lit_segments() == 8, "manômetro cheio e aceso")
	var data: Dictionary = controller.get_results()
	_check(data.services_completed == 3 and data.services_total == 3 and data.elapsed_time > 5.0 and data.distance > 3.0, "relatório com etapas, tempo e distância")
	_check(results._restart.text == "Jogar novamente" and results._menu.text == "Menu principal", "botões do resultado")
	_check(results.has_entry("elapsed_time") and results.has_entry("distance"), "tempo e distância no resultado")
	_check(results.get_card_keys().all(func(key: String) -> bool: return float(data.get(key, 0)) > 0.0), "nenhuma estatística zerada: %s" % str(results.get_card_keys()))
	_check(results.has_entry("points") == (data.points > 0), "pontos só quando houve façanha")
	_check(data.max_speed > 5.0 and data.recoveries >= 1, "velocidade máxima e resgates reais (%.0f km/h, %d)" % [data.max_speed, data.recoveries])
	results.show_all()
	_check(not van.player_input_enabled and not pause_menu.can_pause(), "fim: sem entrada e sem pausa")
	var old: int = scene.get_instance_id()
	results._restart.pressed.emit()
	await scene_changed
	_check(await _bind() and scene.get_instance_id() != old, "jogar novamente abre nova partida")
	_check(controller.get_results().services_completed == 0 and mission.get_current_service() == "repetidor" and mission.effects._module.visible and mission.effects.get_lit_segments() == 0 and not paused, "segunda partida limpa")
	var fresh: Dictionary = controller.get_results()
	_check(fresh.recoveries == 0 and fresh.trees_broken == 0 and fresh.points == 0 and fresh.max_speed < 5.0, "contadores reiniciados")


func _check_restart_and_rescue() -> void:
	var target: Vector3 = _point("repetidor").global_position
	await _start_of("repetidor")
	await _drive(target, 8.0, false, 8.0, func() -> bool: return _point("repetidor").repaired)
	_check(mission.get_current_service() == "patio", "segunda partida chega à etapa 2")
	# Resgate dos limites: sem progresso e de volta ao mapa.
	var limits: Node = scene.get_node("MapLimits")
	var rescues: int = limits.rescue_count
	van.global_position = Vector3(600.0, 80.0, 0.0)
	await _frames(40)
	_check(limits.rescue_count == rescues + 1 and absf(van.global_position.x) < 495.0, "resgate devolve a van ao mapa")
	_check(controller.get_results().services_completed == 1, "resgate não concede progresso")
	var pause_menu: Node = scene.get_node("PauseMenu")
	var old: int = scene.get_instance_id()
	pause_menu.open()
	pause_menu.restart_session()
	await scene_changed
	_check(await _bind() and scene.get_instance_id() != old and not paused, "reiniciar pela pausa na etapa 2")
	_check(controller.get_results().services_completed == 0 and mission.get_current_service() == "repetidor", "reinício volta à etapa 1")


func _check_menu() -> void:
	var pause_menu: Node = scene.get_node("PauseMenu")
	pause_menu.open()
	pause_menu.return_to_menu()
	await scene_changed
	await _frames(10)
	_check(current_scene.name == "MainMenu" and not paused, "volta ao menu pela pausa")
