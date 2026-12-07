extends SceneTree
## Teste focal do Plantão da Serra (WP-03E, missão do WP-07), sem frameworks:
##   godot --headless --path game --script res://tests/plantao_test.gd
## Joga a missão inteira dirigindo a van de verdade: ordem, cabo e caçamba, coleta, instalação,
## pressurização, pausa, reinício, resgate, relatório e menu. Sem janela não há colisão confiável da
## mata nem preparo gráfico. Conferir também o log por ERROR e WARNING.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const MENU := "res://scenes/main_menu.tscn"
const State := preload("res://scripts/session_controller.gd").State
const FINAL_MESSAGE := preload("res://scripts/plantao_mission.gd").FINAL_MESSAGE
const Pump := preload("res://scripts/pump_challenge.gd")
const Hitch := preload("res://scripts/van_hitch.gd")
const Site := preload("res://scripts/serra_yard_site.gd")
# Partidas fora de cada volume, relativas ao ponto de serviço (x, z).
const STARTS := {"captacao": Vector2(0.0, 12.0)}
const ACTIONS: Array[String] = ["accelerate", "reverse", "steer_left", "steer_right", "interact", "reset_vehicle", "turbo"]

var _failures: Array[String] = []
var _messages: Array[String] = []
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
	mission.message_posted.connect(func(text: String, _seconds: float) -> void: _messages.append(text))
	var running: bool = await _until(func() -> bool: return controller.state == State.RUNNING, 8.0)
	await _frames(30)
	return running


func _point(id: String) -> Node3D:
	return mission.points[id]


func _release() -> void:
	for action: String in ACTIONS:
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


# Diante do olhal de fora da caçamba, no pátio de manobra (sem consultar o chão).
func _face_skip() -> void:
	var skip_at: Vector3 = mission.bay.global_position + Site.SKIP_START
	_release()
	van.freeze = true
	van.global_transform = Transform3D(Basis.looking_at(Vector3.RIGHT), Vector3(skip_at.x - 5.2, mission.bay.global_position.y + 0.65, skip_at.z))
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await physics_frame
	van.freeze = false
	await _frames(40)


# "Pular" pela entrada interna da Godot: a cena escuta eventos, não o estado das ações.
func _send_interact() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame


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
	await _tap("reset_vehicle")
	await _frames(38)


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _prompt() -> Node:
	return scene.get_node("ObjectiveUI/Action")


func _objective() -> String:
	return scene.get_node("ObjectiveUI")._objective.text


func _run() -> void:
	print("== Plantão da Serra (Godot %s) ==" % Engine.get_version_info().string)
	await _check_scene()
	await _check_rescue()
	await _check_delivery()
	await _check_yard()
	await _check_intake()
	await _check_results()
	await _check_restart_and_rescue()
	await _check_menu()
	_release()
	# Nada tocando na saída, para o motor não acusar recursos presos.
	preload("res://audio/ui_audio.gd").silence_all(self)
	for player: Node in root.find_children("*", "AudioStreamPlayer", true, false):
		(player as AudioStreamPlayer).stop()
	await create_timer(0.4).timeout
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _check_scene() -> void:
	_check(await _open(), "a cena abre direto e libera a van")
	for path in ["World", "ArtLayer/Instalacoes", "MapLimits/Walls", "PauseMenu", "DrivingHUD", "StuntRewards/StuntMonitor", "ObjectiveUI/Panel", "ObjectiveUI/ObjectiveMarker", "ObjectiveUI/Action", "SessionResults", "Plantao/Efeitos", "Plantao/Baia/Cacamba", "Plantao/Cabo", "Plantao/Bomba", "Telemetria"]:
		_check(scene.get_node_or_null(path) != null, "plantão contém " + path)
	var paths: Array = controller.repair_objective_paths
	_check(paths.size() == 4 and str(paths[0]).ends_with("Gerador") and str(paths[1]).ends_with("Energia") and str(paths[2]).ends_with("Patio") and str(paths[3]).ends_with("Captacao"), "sequência gerador, energia, pátio, captação")
	_check(_point("gerador").active and not _point("energia").active and not _point("patio").active and not _point("captacao").active, "só o primeiro ponto ativo")
	_check(_point("captacao").two_steps, "a captação pede um segundo passo")
	_check(van.player_input_enabled, "entrada liberada pelo controlador")
	var engines: Array = scene.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n.has_method("set_vehicle"))
	_check(engines.size() == 1 and engines[0].engine_enabled, "um único som de van, ligado")
	_check(scene.get_node("PauseMenu").session_controller_path == NodePath("../SessionController") and scene.get_node("PauseMenu").can_pause(), "pausa segue o controlador")
	_check(scene.get_node("ObjectiveUI/Panel").visible, "objetivo visível ao liberar")
	var hud: Node = scene.get_node("ObjectiveUI")
	_check(_objective() == "Busque o gerador no pântano" and hud._step.text == "01 / 04", "primeiro objetivo curto, 01 / 04")
	_check(hud._note.text == "Sem energia no repetidor. Busque o gerador no pântano.", "chamado curto, sem bloquear")
	_check(scene.get_node("ObjectiveUI/ObjectiveMarker").visible and not _prompt().is_shown(), "destino marcado e nenhuma ação ainda")
	_check(hud.find_children("*", "PanelContainer", true, false).is_empty(), "sem caixas de aviso no HUD")
	_check(not scene.get_node("Telemetria").recording, "teste automatizado não grava telemetria")
	_check(not mission.bay.clear and mission.bay.has_module(), "pátio começa com a baia travada e o módulo no fundo")


# Resgate: o cabo é o da missão; a etapa só fecha com o gerador engatado e fora do atoleiro.
func _check_rescue() -> void:
	# Fora de ordem: entrar na baia do pátio antes do gerador não avança.
	var bay_spot: Vector3 = _point("patio").global_position
	await _place(bay_spot, bay_spot + Vector3.RIGHT * 5.0)
	await _frames(90)
	_check(controller.get_results().services_completed == 0 and not _point("patio").repaired, "ponto fora de ordem não avança")
	var generator: RigidBody3D = mission.generator
	_check(generator != null and generator.is_in_group(&"tow_load") and generator.bog > 0.9, "gerador atolado no pântano, rebocável")
	_check(scene.find_children("Cabo", "Node3D", true, false).size() == 1, "um único cabo, o da missão")
	var way: Vector3 = generator.hook_facing(0).slide(Vector3.UP).normalized()
	var at: Vector3 = generator.hook_position(0) + way * 4.4
	await _place(at, at + way)
	await process_frame
	_check(mission.cable.can_attach() and _prompt().get_text() == "Engatar cabo" and _objective() == "Engate o gerador", "junto ao gerador: engatar (%s)" % _objective())
	await _tap("interact")
	await process_frame
	_check(mission.cable.load_body == generator and generator.towing and _objective() == "Tire o gerador do atoleiro", "engatado: arrancar do barro")
	_messages.clear()
	Input.action_press("accelerate")
	Input.action_press("turbo")
	var freed: bool = await _until(func() -> bool: return _point("gerador").repaired, 12.0)
	_release()
	await _frames(30)
	_check(freed and generator.bog == 0.0, "puxar com turbo solta o gerador e fecha a etapa 1")
	await process_frame
	var hud: Node = scene.get_node("ObjectiveUI")
	_check(mission.get_current_service() == "energia" and hud._step.text == "02 / 04" and "Gerador livre. Agora, ao repetidor." in _messages, "próximo: levar ao repetidor")


# Entrega controlada (o gerador é posto perto da vaga, sem o trajeto), conexão e cinematográfica.
func _check_delivery() -> void:
	var generator: RigidBody3D = mission.generator
	var site: Node3D = mission.site
	var panel: Vector3 = site.panel_position()
	await _tap("interact")
	var bay: Vector3 = _point("energia").global_position
	await _place(bay + Vector3(14.0, 0.0, 5.0), bay + Vector3(30.0, 0.0, 10.0))
	await _frames(60)
	await process_frame
	_check(not mission.installed and mission.get_current_service() == "energia" and _objective() == "Volte para buscar o gerador", "van no repetidor sem o gerador não avança (%s)" % _objective())
	generator.freeze = true
	var rough := Transform3D(Basis(Vector3.UP, atan2(-0.92, -0.39) + 0.4), bay + Vector3(0.8, 0.8, 1.2))
	generator.global_transform = rough
	generator.linear_velocity = Vector3.ZERO
	generator.angular_velocity = Vector3.ZERO
	generator.reset_physics_interpolation()
	await physics_frame
	generator.freeze = false
	var placed: bool = await _until(func() -> bool: return mission.installed, 5.0)
	await _frames(90)
	var pose: Transform3D = site.bay_pose(generator.global_transform)
	_check(placed and generator.freeze and not generator.is_in_group(&"tow_load"), "parado na vaga, é instalado e não sai mais")
	_check(Vector2(generator.global_position.x - pose.origin.x, generator.global_position.z - pose.origin.z).length() < 0.05 and generator.is_upright(), "o encaixe assenta o gerador na pose")
	await process_frame
	_check(_objective() == "Conecte a alimentação" and controller.get_results().services_completed == 1, "falta conectar")
	await _place(bay + Vector3(1.0, 0.0, 6.0), bay + Vector3(10.0, 0.0, 10.0))
	await process_frame
	_check(_prompt().is_shown() and _prompt().get_text() == "Conectar alimentação", "ação de conectar junto ao quadro")
	await _tap("interact")
	_check(mission.sequence.active and not van.player_input_enabled, "a conexão tira os comandos da van")
	var opened: bool = await _until(func() -> bool: return mission.sequence.puzzle != null, 3.0)
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await _until(func() -> bool: return not mission.sequence.active, 3.0)
	_check(opened and not mission.sequence.active and van.player_input_enabled and not paused, "cancelar devolve o controle sem pausar")
	await _frames(10)
	await _tap("interact")
	await _until(func() -> bool: return mission.sequence.puzzle != null, 3.0)
	var puzzle: Control = mission.sequence.puzzle
	await _frames(30)
	puzzle.angle = puzzle.TARGET + 1.5
	await process_frame
	await process_frame
	_check(not puzzle.try_plug(), "desalinhado não encaixa")
	puzzle.angle = puzzle.TARGET + 0.15
	await _frames(20)
	_check(puzzle.aligned and puzzle.try_plug() and not puzzle.try_plug(), "alinhado encaixa uma vez só")
	var filming: bool = await _until(func() -> bool: return mission.sequence.playing, 3.0)
	var clock: float = controller.elapsed_time
	var hud: CanvasLayer = scene.get_node("ObjectiveUI")
	var seen: Array[int] = []
	var started: int = Time.get_ticks_msec()
	while mission.sequence.playing and Time.get_ticks_msec() - started < 30000:
		if not mission.sequence.shot_index in seen:
			seen.append(mission.sequence.shot_index)
			if seen.size() == 2:
				_check(not hud.visible and not van.player_input_enabled and controller.elapsed_time == clock, "durante a cena: sem HUD, sem comandos, relógio parado")
		await process_frame
	var length: float = (Time.get_ticks_msec() - started) / 1000.0
	_check(filming and seen == [0, 1, 2, 3, 4] and length < 16.0, "cinco planos em %.1f s" % length)
	await _frames(40)
	await process_frame
	_check(controller.get_results().services_completed == 2 and mission.get_current_service() == "patio", "energia religada leva ao pátio")
	_check(site.powered and van.player_input_enabled and hud.visible and not mission.sequence.active and not controller.presenting, "controle, HUD e energia de volta")
	_check(root.get_camera_3d() != null and root.get_camera_3d().get_parent() != mission.sequence, "a câmera de condução volta")
	_check(hud._step.text == "03 / 04" and _objective() == "Busque o módulo no complexo industrial" and "Energia de volta. Há um módulo reserva no pátio." in _messages, "objetivo do pátio")
	_point("energia").finish()
	_check(controller.get_results().services_completed == 2 and controller.get_results().tow_distance == 0.0, "sem conclusão repetida; o gerador não conta como sucata")


func _check_yard() -> void:
	var bay: Node3D = mission.bay
	var pad: Vector3 = bay.global_position
	var spot: Vector3 = _point("patio").global_position
	var skip: RigidBody3D = bay.skip
	var home: Vector3 = skip.global_position
	var loading: Node = mission.loading
	_messages.clear()
	# Diante da caçamba: objetivo, dica única e a ação de engatar.
	await _face_skip()
	await process_frame
	_check(_objective() == "Retire a caçamba", "no complexo o objetivo fala da caçamba: " + _objective())
	_check(_messages == ["A van tem um cabo: encoste num olhal amarelo."], "uma dica sobre o cabo: %s" % str(_messages))
	# Empurrar não resolve.
	Input.action_press("accelerate")
	await _frames(150)
	_release()
	await _frames(40)
	_check(skip.global_position.distance_to(home) < 0.4 and not bay.clear and not _point("patio").repaired, "empurrar a caçamba não abre a passagem")
	# Engatar, puxar de ré e soltar.
	await _face_skip()
	await process_frame
	_check(mission.cable.can_attach() and _prompt().is_shown() and _prompt().get_text() == "Engatar cabo", "ação de engatar junto ao olhal")
	await _tap("interact")
	await process_frame
	_check(mission.cable.is_attached() and _prompt().get_text() == "Soltar cabo", "E engata e passa a soltar")
	Input.action_press("reverse")
	var cleared: bool = await _until(func() -> bool: return bay.clear, 12.0)
	_release()
	await _frames(40)
	_check(cleared and skip.global_position.distance_to(home) > 3.0, "puxar de ré tira a caçamba do caminho (%.1f m)" % skip.global_position.distance_to(home))
	_check(skip.global_basis.y.y > 0.98 and absf(skip.global_position.y - home.y) < 0.2, "a caçamba arrasta sem tombar nem voar")
	_check("Passagem liberada" in _messages, "a passagem liberada é anunciada")
	await _tap("interact")
	var after: Dictionary = controller.get_results()
	_check(not mission.cable.is_attached() and after.tow_connections == 2 and after.tow_distance > 3.0, "E solta; o arrasto entra no relatório (%.1f m)" % after.tow_distance)
	# A caçamba sai de lado, para o piloto automático ter a entrada livre.
	skip.global_position = pad + Vector3(26.0, 1.07, -6.0)
	skip.linear_velocity = Vector3.ZERO
	# Atravessada na vaga não carrega.
	await _place(spot, spot + Vector3.BACK * 5.0)
	await process_frame
	_check(_prompt().get_text() == "Alinhe a van com as faixas", "atravessada: pede para alinhar (%s)" % _prompt().get_text())
	await _tap("interact")
	_check(not loading.active and not _point("patio").repaired, "atravessada não inicia o carregamento")
	# Entrar dirigindo, como um jogador.
	await _place(pad + Vector3(24.0, 0.0, Site.LOAD_ZONE.z), spot)
	await process_frame
	_check(_objective() == "Posicione a van para carregamento", "passagem livre: o objetivo pede a vaga (%s)" % _objective())
	await _drive(spot, 5.0, true)
	await _frames(40)
	await process_frame
	_check(not _point("patio").repaired and van.global_basis.y.y > 0.9, "parar na vaga não carrega sozinho")
	_check(_objective() == "Carregue o módulo" and _prompt().get_text() == "Carregar módulo", "na vaga: ação de carregar (%s / %s)" % [_objective(), _prompt().get_text()])
	var stopped: Vector3 = van.global_position
	var driving: Camera3D = root.get_camera_3d()
	var started: int = Time.get_ticks_msec()
	await _tap("interact")
	_check(loading.playing and not van.player_input_enabled and van.freeze and controller.presenting, "E inicia a cena: sem comandos e van parada")
	var pause_menu: Node = scene.get_node("PauseMenu")
	await create_timer(1.0).timeout
	pause_menu.open()
	var held: float = loading._time
	await create_timer(0.5).timeout
	_check(paused and loading.playing and loading._time == held, "pausa congela o carregamento")
	pause_menu.resume()
	while loading.playing and Time.get_ticks_msec() - started < 20000:
		await process_frame
	var length: float = (Time.get_ticks_msec() - started) / 1000.0 - 0.5
	await _frames(40)
	_check(_point("patio").repaired and not bay.has_module() and mission.effects.carries_module(), "o módulo termina no teto (%.1f s)" % length)
	_check(root.get_camera_3d() == driving and van.player_input_enabled and not van.freeze and not controller.presenting and van.global_position.distance_to(stopped) < 0.3, "câmera e comandos de volta, van no lugar")
	_check("Carga pronta. Leve o módulo até a captação." in _messages and _objective() == "Leve o módulo até a captação" and controller.get_results().services_completed == 3, "etapa fechada: %s" % _objective())
	Input.action_press("reverse")
	var out: bool = await _until(func() -> bool: return van.global_position.x < pad.x + 30.0, 8.0)
	_release()
	_check(out and mission.effects.carries_module(), "dá para sair da área de carga com o módulo")
	await _frames(40)
	await _press_reset()
	_check(mission.effects.carries_module(), "R não perde o módulo")


func _check_intake() -> void:
	var point: Node3D = _point("captacao")
	var target: Vector3 = point.global_position
	var pump: Node3D = mission.pump
	var intake: Node3D = mission.intake
	var driving: Camera3D = root.get_camera_3d()
	await _start_of("captacao")
	await _drive(target, 6.0, true)
	await _frames(60)
	var prompt: Node = _prompt()
	_check(prompt.is_shown() and prompt.get_text() == "Instalar módulo", "ação contextual na vaga")
	_check(_objective() == "Instale o módulo" and not scene.get_node("ObjectiveUI/ObjectiveMarker").visible, "chegada: objetivo muda e o losango some")
	_check(not point.waiting and not pump.running and not intake.has_module(), "parar não instala sozinho")
	# Instalação encenada: o módulo sai do teto, nunca há dois nem nenhum.
	var install: Node = mission.install
	await _tap("interact")
	_check(install.playing and van.freeze and not van.player_input_enabled and not mission.effects.carries_module() and intake.has_module(), "E inicia a instalação: o módulo passa do teto ao pórtico")
	var pause_menu: Node = scene.get_node("PauseMenu")
	await create_timer(1.0).timeout
	pause_menu.open()
	var held: float = install._time
	await create_timer(0.5).timeout
	_check(paused and install.playing and install._time == held, "pausa congela a instalação")
	pause_menu.resume()
	await _until(func() -> bool: return not install.playing, 10.0)
	await _frames(5)
	_check(point.waiting and not point.repaired and controller.state == State.RUNNING and intake.module.global_position.distance_to(intake.socket().origin) < 0.01, "módulo no berço, falta a pressão")
	var started: bool = await _until(func() -> bool: return pump.running, 3.0)
	await create_timer(0.8).timeout
	_check(started and van.drive_locked and _objective() == "Pressurize a linha", "a mangueira liga a van à bomba")
	_check(prompt.get_text() == "Acelere até o verde", "a ação diz o que fazer: " + prompt.get_text())
	_check(_gauge_framed(driving) and not scene.get_node("DrivingHUD").visible, "câmera dedicada com o manômetro em quadro")
	var nozzle: Vector3 = van.global_transform * Hitch.NOZZLE
	_check((pump._hose[0].get_child(0) as Node3D).global_position.distance_to(nozzle) < 0.5 and pump._hose[1].visible, "mangueira sai da conexão traseira e contorna a van de frente")
	# Pé embaixo: a válvula estoura, a van não sai do lugar e dá para tentar de novo.
	var place: Vector3 = van.global_position
	Input.action_press("accelerate")
	var burst: bool = await _until(func() -> bool: return pump.bursts > 0, 8.0)
	_release()
	_check(burst and pump.running and not pump.done and pump.pressure < Pump.BAND.x, "excesso estoura a válvula e a pressão cai")
	_check(van.global_position.distance_to(place) < 0.1, "a van fica presa enquanto bombeia")
	# S solta; voltar e apertar E religa.
	Input.action_press("reverse")
	await _frames(40)
	_release()
	await create_timer(0.7).timeout
	_check(not pump.running and not van.drive_locked and van.global_position.distance_to(place) > 1.0 and _objective() == "Ligue a van à bomba", "S solta a mangueira e devolve a van")
	_check(root.get_camera_3d() == driving and scene.get_node("DrivingHUD").visible, "cancelar devolve a câmera e o painel")
	# De ré na vaga: mesma câmera, mangueira direta.
	await _place(target, target + Vector3.BACK * 10.0)
	await _tap("interact")
	await create_timer(0.8).timeout
	_check(pump.running and _gauge_framed(driving) and not pump._hose[1].visible, "estacionada ao contrário: manômetro em quadro e mangueira direta")
	await _tap("reset_vehicle")
	await create_timer(0.7).timeout
	_check(not pump.running and not van.drive_locked and point.waiting and root.get_camera_3d() == driving and intake.has_module(), "R solta a mangueira sem perder a instalação nem prender a câmera")
	await _place(target, target + Vector3.FORWARD * 10.0)
	await _tap("interact")
	_check(pump.running, "religa depois do R")
	Input.action_press("accelerate")
	await _frames(70)
	var kept: float = pump.progress
	pause_menu.open()
	await create_timer(0.5).timeout
	_check(kept > 0.0 and pump.progress == kept, "pausa congela a bomba")
	pause_menu.resume()
	# Modulando o acelerador, a linha pressuriza.
	for i in 900:
		if pump.done:
			break
		if pump.pressure < 0.66:
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		await physics_frame
	_release()
	_check(pump.done and point.repaired, "manter na faixa verde restabelece o abastecimento")


# O manômetro (base e topo da escala) está na imagem e a câmera não é a de condução.
func _gauge_framed(driving: Camera3D) -> bool:
	var camera: Camera3D = root.get_camera_3d()
	var column: Vector3 = mission.pump.global_position + Pump.GAUGE
	return (camera != driving and camera.is_position_in_frustum(column + Vector3.UP * 1.0)
		and camera.is_position_in_frustum(column + Vector3.UP * 4.0))


func _check_results() -> void:
	var pump: Node3D = mission.pump
	var finale: Node = mission.finale
	var results: Node = scene.get_node("SessionResults")
	var frozen: Dictionary = controller.get_results()
	_check(controller.state == State.FINISHED and not results.visible and FINAL_MESSAGE in _messages, "partida fechada antes do relatório")
	await _frames(2)
	_check(finale.playing and van.freeze and not van.drive_locked and not mission.view.active, "começa a cinematográfica final")
	var started: int = Time.get_ticks_msec()
	var pause_menu: Node = scene.get_node("PauseMenu")
	await create_timer(1.0).timeout
	_check(pause_menu.open() and paused, "a cena final pode ser pausada")
	var held: float = finale._time
	await create_timer(0.5).timeout
	_check(finale._time == held, "pausa congela a cena final")
	pause_menu.resume()
	await _until(func() -> bool: return not finale.playing, 20.0)
	var length: float = (Time.get_ticks_msec() - started) / 1000.0 - 0.5
	_check(await _until(func() -> bool: return results.visible, 3.0) and controller.state == State.RESULTS, "relatório depois da cena (%.1f s)" % length)
	_check(mission.intake.operating and mission.site._water_ok and mission.intake.has_module(), "captação funcionando e monitor sem a falha")
	_check(pump._lamp_ready.visible and pump._water.emitting, "lâmpada verde e água correndo")
	var data: Dictionary = controller.get_results()
	_check(data.elapsed_time == frozen.elapsed_time and data.distance == frozen.distance and data.points == frozen.points, "a cena não altera tempo, distância nem pontos")
	_check(data.services_completed == 4 and data.services_total == 4 and data.elapsed_time > 5.0 and data.distance > 3.0, "relatório com etapas, tempo e distância")
	_check(data.relief_bursts == pump.bursts and data.tow_distance > 3.0, "estouros e arrasto no relatório")
	_check("tow_distance" in results.get_card_keys() and "relief_bursts" in results.get_card_keys(), "o resultado mostra as mecânicas usadas: %s" % str(results.get_card_keys()))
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
	_check(controller.get_results().services_completed == 0 and mission.get_current_service() == "gerador" and not mission.installed and not mission.site.powered and mission.generator != null and mission.generator.bog > 0.9 and mission.bay.has_module() and not mission.pump.done and mission.pump.bursts == 0 and not mission.cable.is_attached() and not van.drive_locked and not paused, "segunda partida limpa")
	_check(not mission.intake.operating and not mission.intake.has_module() and not mission.site._water_ok and not mission.finale.pending and not mission.view.active, "captação, monitor e cenas zerados")
	var fresh: Dictionary = controller.get_results()
	_check(fresh.recoveries == 0 and fresh.trees_broken == 0 and fresh.points == 0 and fresh.max_speed < 5.0 and fresh.tow_connections == 0 and fresh.relief_bursts == 0, "contadores reiniciados")


func _check_restart_and_rescue() -> void:
	# Estado controlado até a etapa do pátio.
	_point("gerador").finish()
	_point("energia").finish()
	_check(mission.get_current_service() == "patio", "segunda partida chega ao pátio")
	# Resgate dos limites: sem progresso, cabo solto e de volta ao mapa.
	await _face_skip()
	await _tap("interact")
	_check(mission.cable.is_attached(), "cabo preso antes do resgate")
	var limits: Node = scene.get_node("MapLimits")
	var rescues: int = limits.rescue_count
	van.global_position = Vector3(600.0, 80.0, 0.0)
	await _frames(40)
	_check(limits.rescue_count == rescues + 1 and absf(van.global_position.x) < 495.0, "o resgate devolve a van ao mapa")
	_check(not mission.cable.is_attached(), "o resgate solta o cabo")
	_check(controller.get_results().services_completed == 2, "o resgate não concede progresso")
	var pause_menu: Node = scene.get_node("PauseMenu")
	await _face_skip()
	await _tap("interact")
	var old: int = scene.get_instance_id()
	pause_menu.open()
	pause_menu.restart_session()
	await scene_changed
	_check(await _bind() and scene.get_instance_id() != old and not paused, "reiniciar pela pausa no pátio, com o cabo preso")
	_check(controller.get_results().services_completed == 0 and mission.get_current_service() == "gerador" and not mission.cable.is_attached(), "o reinício volta à etapa 1")
	# Pular a cena do carregamento aplica o mesmo estado final, uma vez só.
	_point("gerador").finish()
	_point("energia").finish()
	mission.bay.skip.global_position = mission.bay.global_position + Vector3(26.0, 1.07, -6.0)
	var spot: Vector3 = _point("patio").global_position
	await _place(spot, spot + Vector3.RIGHT * 5.0)
	await _tap("interact")
	_check(mission.loading.playing, "van na vaga inicia o carregamento na nova partida")
	await create_timer(0.8).timeout
	await _send_interact()
	await _frames(40)
	_check(not mission.loading.active and _point("patio").repaired and mission.effects.carries_module() and not mission.bay.has_module() and van.player_input_enabled and not van.freeze and controller.get_results().services_completed == 3, "pular conclui o carregamento")
	_check(mission.get_current_service() == "captacao" and _point("captacao").active, "a captação fica liberada")
	# Pular a instalação e o encerramento chega ao mesmo estado final, e o relatório abre uma vez só.
	var bay_at: Vector3 = _point("captacao").global_position
	await _place(bay_at, bay_at + Vector3.FORWARD * 10.0)
	await _tap("interact")
	_check(mission.install.playing, "van na vaga inicia a instalação")
	await create_timer(0.8).timeout
	await _send_interact()
	await _frames(10)
	_check(not mission.install.active and _point("captacao").waiting and mission.intake.has_module() and not mission.effects.carries_module() and mission.intake.module.global_position.distance_to(mission.intake.socket().origin) < 0.01 and not van.freeze, "pular conclui a instalação")
	await _until(func() -> bool: return mission.pump.running, 3.0)
	var results: Node = scene.get_node("SessionResults")
	var openings: Array = []
	results.visibility_changed.connect(func() -> void:
		if results.visible:
			openings.append(true))
	mission.pump._complete()
	await create_timer(1.0).timeout
	await _send_interact()
	await _until(func() -> bool: return controller.state == State.RESULTS, 3.0)
	await _frames(60)
	_check(not mission.finale.playing and mission.intake.operating and mission.site._water_ok and openings.size() == 1 and controller.get_results().services_completed == 4, "pular o encerramento abre o relatório uma vez, com tudo funcionando")
	results.show_all()
	results._restart.pressed.emit()
	await scene_changed
	_check(await _bind() and not mission.intake.operating, "reiniciar depois do encerramento pulado")


func _check_menu() -> void:
	var pause_menu: Node = scene.get_node("PauseMenu")
	pause_menu.open()
	pause_menu.return_to_menu()
	await scene_changed
	await _frames(10)
	_check(current_scene.name == "MainMenu" and not paused, "volta ao menu pela pausa")
