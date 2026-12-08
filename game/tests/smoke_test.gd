extends SceneTree
## Teste de fumaça da Demo v0.1, sem frameworks. Executar com:
##   godot --headless --path game --script res://tests/smoke_test.gd 2>&1 | Tee-Object smoke.log
## O código de saída não basta: depois, procurar no log por ERROR, SCRIPT ERROR
## e WARNING (ver AGENTS.md). Falha de verificação encerra com código 1.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const SESSION_SCENE := "res://scenes/game_session.tscn"
const EXPLORATION_SCENE := "res://scenes/serra_exploration.tscn"
const REQUIRED_ACTIONS: Array[String] = [
	"accelerate", "reverse", "steer_left", "steer_right", "handbrake",
	"reset_vehicle", "turbo", "interact", "pause",
]
const REQUIRED_BUSES: Array[String] = ["Vehicle", "SFX", "UI", "Ambient", "Surfaces"]
const AudioSettings = preload("res://scripts/audio_settings.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")
const LoadingView = preload("res://scripts/ui/loading_view.gd")
const PUBLIC_ITEMS: Array[String] = ["Jogar", "Controles", "Exibição", "Áudio", "Créditos", "Sair"]
## Prazo das esperas por condição. É em segundos porque, com janela, o preparo gráfico leva um
## tempo de relógio: contar quadros fazia o teste desistir antes de ele terminar.
const MAX_WAIT_SECONDS: float = 40.0
const SERVICE_NAMES: Array[String] = ["Antenna", "WaterPump", "Generator", "Station"]
const EXPECTED_PROPS: int = 39
const EXPECTED_TREES: int = 90

var _failures: Array[String] = []


func _initialize() -> void:
	# Corpo assíncrono: o SceneTree só roda frames depois de _initialize.
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[ok]    ", message)
	else:
		print("[FALHA] ", message)
		_failures.append(message)


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func _wait_for(predicate: Callable, description: String, seconds: float = MAX_WAIT_SECONDS) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await process_frame
	var warmup: Node = current_scene.get_node_or_null("VisualWarmup") if current_scene != null else null
	_check(false, "tempo esgotado em %.0f s: %s (cena %s, tela de preparo %s, preparo gráfico %s)" % [
		seconds, description, current_scene.name if current_scene != null else &"nenhuma",
		"ativa" if LoadingScreen.is_active() else "fora",
		"ausente" if warmup == null else ("pronto" if warmup.is_prepared else "em andamento")])
	return false


# Cena pronta de verdade: trocada, sem tela de preparo e com o preparo gráfico concluído.
func _wait_ready(scene_name: String, old_id: int = 0) -> bool:
	return await _wait_for(func() -> bool:
		if current_scene == null or current_scene.name != scene_name or current_scene.get_instance_id() == old_id or LoadingScreen.is_active():
			return false
		var warmup: Node = current_scene.get_node_or_null("VisualWarmup")
		return warmup == null or warmup.is_prepared, scene_name + " ficar pronta")


func _run() -> void:
	print("== Smoke test Van 4x4 (Godot %s) ==" % Engine.get_version_info().string)
	_check_project()
	await _check_menu()
	await _check_service_progression()
	await _check_session()
	await _check_return_to_menu()
	await _check_play_button()
	await _check_exploration()
	# O mixer libera os playbacks em outro ciclo, inclusive no driver Dummy.
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.3).timeout
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _check_project() -> void:
	_check(ProjectSettings.get_setting("application/run/main_scene") == MENU_SCENE, "run/main_scene aponta para o menu principal")
	_check(ProjectSettings.get_setting("physics/common/physics_interpolation", false) == true, "interpolação de física habilitada")
	for action in REQUIRED_ACTIONS:
		_check(InputMap.has_action(action), "ação do Input Map existe: " + action)
	for bus_name in REQUIRED_BUSES:
		_check(AudioServer.get_bus_index(bus_name) >= 0, "barramento de áudio existe: " + bus_name)
	AudioSettings.load_and_apply()
	for channel in AudioSettings.CHANNELS:
		var volume: float = AudioSettings.get_volume(channel.key)
		_check(volume >= 0.0 and volume <= 1.0, "volume válido: " + channel.key)
	for path in [MENU_SCENE, SESSION_SCENE, EXPLORATION_SCENE, "res://scenes/session_results.tscn", "res://audio/van_audio.tscn", "res://audio/van_engine_audio.tscn"]:
		_check(ResourceLoader.exists(path), "recurso existe: " + path)


func _check_menu() -> void:
	var error: Error = change_scene_to_file(MENU_SCENE)
	_check(error == OK, "menu principal carrega sem erro")
	await _wait_frames(3)
	_check(current_scene != null and current_scene.name == "MainMenu", "cena atual é o menu principal")
	_check(not paused, "árvore não pausada no menu")


func _check_session() -> void:
	# Mesmo caminho do botão JOGAR.
	var error: Error = change_scene_to_file(SESSION_SCENE)
	_check(error == OK, "GameSession carrega sem erro")
	await _wait_frames(3)
	var session: Node = current_scene
	_check(session != null and session.name == "GameSession", "cena atual é a GameSession")
	if session == null:
		return
	var controller: Node = session.get_node_or_null("SessionController")
	var pause_menu: Node = session.get_node_or_null("PauseMenu")
	_check(controller != null, "SessionController presente")
	_check(pause_menu != null, "PauseMenu presente")
	if controller == null or pause_menu == null:
		return
	_check_world(session, controller)
	# Em headless o aquecimento visual é pulado; a contagem deve começar.
	var counting: bool = await _wait_for(func() -> bool: return controller.state >= 1, "sessão chegar à contagem")
	if not counting:
		return
	await _check_engine_audio(session, controller)
	_check(pause_menu.can_pause(), "pausa permitida na contagem/sessão")
	_check(pause_menu.open(), "pausa abre")
	_check(paused and pause_menu.is_open(), "árvore pausada com o menu aberto")
	var frozen_state: int = controller.state
	await _wait_frames(30)
	_check(controller.state == frozen_state, "estado da sessão não muda durante a pausa")
	pause_menu.resume()
	_check(not paused and not pause_menu.is_open(), "continuar libera a árvore")
	# Reinício pela pausa: a nova cena nasce sem pausa.
	var old_session_id: int = session.get_instance_id()
	pause_menu.open()
	pause_menu.restart_session()
	_check(not paused, "reiniciar libera a árvore antes de recarregar")
	_check(LoadingScreen.is_active(), "reiniciar passa pela tela de preparo")
	await _wait_ready("GameSession", old_session_id)
	await _wait_frames(3)
	var reloaded: Node = current_scene
	_check(reloaded != null and reloaded.name == "GameSession" and reloaded.get_instance_id() != old_session_id, "GameSession recarregada")
	_check(not paused and not LoadingScreen.is_active(), "sem pausa nem tela de preparo após reiniciar")


func _check_world(session: Node, controller: Node) -> void:
	# Mundo expandido: extensão, lago, lama, vegetação única e props, sem duplicatas.
	var world: Node = session.get_node_or_null("World")
	_check(world != null, "World presente")
	if world == null:
		return
	for path in ["ExtremeExtension/WaterZone", "ExtremeExtension/MudExit", "ExtremeExtension/ShoreVegetation", "ExtremeExtension/Terrain/TerrainCollision", "Terrain/TerrainCollision"]:
		_check(world.get_node_or_null(path) != null, "mundo contém " + path)
	var ridges: MeshInstance3D = world.get_node_or_null("DistantRidges") as MeshInstance3D
	_check(ridges != null and ridges.mesh != null and ridges.mesh.resource_path.ends_with("background_open_west.res"), "fundo aberto a oeste aplicado")
	var nature: Node = world.get_node_or_null("NatureInteractions")
	_check(nature != null, "NatureInteractions presente")
	if nature != null:
		var trunks: Node = nature.get_node("StandingTrunks")
		var contacts: Node = nature.get_node("TreeContacts")
		_check(nature.tree_bindings.size() == EXPECTED_TREES, "%d árvores interativas vinculadas" % EXPECTED_TREES)
		_check(trunks.get_child_count() == EXPECTED_TREES and contacts.get_child_count() == EXPECTED_TREES, "troncos e contatos correspondem às árvores")
		var seen: Dictionary = {}
		var duplicates: int = 0
		for trunk in trunks.get_children():
			var key: Vector3 = (trunk as Node3D).position.snapped(Vector3.ONE * 0.01)
			duplicates += 1 if seen.has(key) else 0
			seen[key] = true
		_check(duplicates == 0, "sem troncos duplicados na mesma posição")
		for binding in nature.tree_bindings:
			if not nature.has_node(binding.path):
				_check(false, "vinculo de árvore sem nó: " + str(binding.path))
				break
	var props: Node = world.get_node_or_null("PhysicsProps")
	_check(props != null and props.find_children("*", "RigidBody3D", true, false).size() == EXPECTED_PROPS, "%d props físicos no mundo" % EXPECTED_PROPS)
	var objectives: Node = session.get_node_or_null("Objectives")
	_check(objectives != null and objectives.get_child_count() == SERVICE_NAMES.size(), "%d serviços em Objectives" % SERVICE_NAMES.size())
	_check(controller.repair_objective_paths.size() == SERVICE_NAMES.size(), "SessionController lista %d serviços" % SERVICE_NAMES.size())
	for i in controller.repair_objective_paths.size():
		var objective: Node = controller.get_node_or_null(controller.repair_objective_paths[i])
		_check(objective != null and objective.name == SERVICE_NAMES[i] and objective.has_signal("repair_completed"), "serviço %d é %s e reparável" % [i + 1, SERVICE_NAMES[i]])


func _check_service_progression() -> void:
	# Conclui os serviços em ordem, sem dirigir: valida contagem, sequência e fim da sessão.
	change_scene_to_file(SESSION_SCENE)
	await _wait_frames(3)
	var session: Node = current_scene
	var controller: Node = session.get_node_or_null("SessionController") if session != null else null
	_check(controller != null, "progressão: SessionController presente")
	if controller == null or not await _wait_for(func() -> bool: return controller.state >= 2, "sessão entrar em corrida"):
		return
	var objectives: Array[Node] = []
	for path in controller.repair_objective_paths:
		objectives.append(controller.get_node(path))
	_check(controller.get_results().services_total == objectives.size(), "relatório conhece o total de serviços")
	for i in objectives.size():
		_check(controller.get_results().services_completed == i, "serviço %d ainda não contado antes de concluir" % (i + 1))
		if i + 1 < objectives.size():
			# Concluir fora de ordem não pode avançar a sessão.
			objectives[i + 1]._complete_repair()
			_check(controller.get_results().services_completed == i, "serviço fora de ordem é ignorado")
			objectives[i + 1].repaired = false
		# Mesmo caminho do sinal emitido ao segurar o botão de interação.
		objectives[i]._complete_repair()
		await _wait_frames(2)
	_check(controller.state >= 3, "sessão encerra somente após o último serviço")
	_check(controller.get_results().services_completed == objectives.size(), "relatório registra todos os serviços")
	change_scene_to_file(MENU_SCENE)
	await _wait_frames(5)


func _check_engine_audio(session: Node, controller: Node) -> void:
	# O componente roda no passo de física: ativação efetiva = presença subindo e camada tocando.
	var engine: Node = session.get_node_or_null("VanPrototype/VanAudio")
	_check(engine != null, "VanAudio presente sob a van")
	if engine == null:
		return
	_check(engine.get_debug_state().has_vehicle, "som vinculado à van")
	var loops: Array = engine.get_node("Motor").get_children().slice(0, 12)
	_check(loops.all(func(p: AudioStreamPlayer) -> bool: return p.bus == &"Vehicle" and p.stream != null), "doze loops do motor carregados no barramento Vehicle")
	_check(engine.engine_enabled, "motor ligado na contagem/corrida")
	var present: bool = await _wait_for(func() -> bool: return engine.get_debug_state().presence > 0.1, "motor ganhar presença")
	if present:
		var idle: AudioStreamPlayer = loops[0]
		_check(loops.all(func(p: AudioStreamPlayer) -> bool: return p.playing), "loops do motor tocando")
		_check(idle.volume_db > -60.0, "marcha lenta com volume audível (> -60 dB)")
		var bus_index: int = AudioServer.get_bus_index("Vehicle")
		_check(bus_index >= 0 and not AudioServer.is_bus_mute(bus_index) and AudioServer.get_bus_volume_db(bus_index) > -20.0, "barramento Vehicle sem mudo e com volume")
		_check(not AudioServer.is_bus_mute(0) and AudioServer.get_bus_volume_db(0) > -20.0, "barramento Master sem mudo e com volume")
		_check(root.get_camera_3d() != null, "há câmera 3D ativa (ouvinte)")
	# Gancho do ciclo de vida: estados de encerramento silenciam o motor.
	var previous: int = controller.state
	controller.state = 3 # State.FINISHED
	_check(not engine.engine_enabled, "motor desligado ao encerrar a sessão")
	controller.state = previous
	_check(engine.engine_enabled, "motor religado ao restaurar o estado")


func _check_return_to_menu() -> void:
	var session: Node = current_scene
	var pause_menu: Node = session.get_node_or_null("PauseMenu") if session != null else null
	if pause_menu == null:
		_check(false, "PauseMenu presente após reinício")
		return
	var controller: Node = session.get_node("SessionController")
	await _wait_for(func() -> bool: return controller.state >= 1, "nova sessão chegar à contagem")
	pause_menu.open()
	pause_menu.return_to_menu()
	await _wait_frames(5)
	_check(current_scene != null and current_scene.name == "MainMenu", "voltou ao menu principal")
	_check(not paused, "sem pausa no menu após voltar")


func _menu_button(text: String) -> Button:
	for node in current_scene.find_children("*", "Button", true, false):
		if (node as Button).text == text:
			return node as Button
	return null


# O menu público: só cinco opções, e Jogar abre a missão passando pela tela de preparo.
func _check_play_button() -> void:
	var visible: Array = current_scene.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()).map(func(b: Button) -> String: return b.text)
	_check(visible == PUBLIC_ITEMS, "menu público: %s" % str(visible))
	var play: Button = _menu_button("Jogar")
	if play == null:
		return
	_check(play.has_focus(), "foco inicial em Jogar")
	play.pressed.emit()
	_check(LoadingScreen.is_active(), "Jogar abre a tela de preparo")
	var view: Node = root.get_node("LoadingScreen").get_child(0)
	var phrases: Array = view.phrases
	_check(phrases.size() == 3 and phrases[0] != phrases[1] and phrases[1] != phrases[2] and phrases[0] != phrases[2], "três frases distintas")
	_check(LoadingView.PHRASES.size() >= 24, "repertório de %d frases" % LoadingView.PHRASES.size())
	if not await _wait_for(func() -> bool: return current_scene != null and current_scene.name == "SerraPlantao", "Jogar abrir a missão"):
		return
	var controller: Node = current_scene.get_node("SessionController")
	var van: Node = current_scene.get_node("VanPrototype")
	await _wait_for(func() -> bool: return controller.state >= 2 and not LoadingScreen.is_active() and van.player_input_enabled, "missão liberar a van")
	_check(not LoadingScreen.is_active() and current_scene.get_node("VanPrototype").player_input_enabled, "van liberada ao fim do preparo")
	var pause_menu: Node = current_scene.get_node("PauseMenu")
	_check(pause_menu.open(), "pausa abre na missão")
	var items: Array = pause_menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()).map(func(b: Button) -> String: return b.text)
	_check(items == ["Continuar", "Reiniciar", "Controles", "Exibição", "Áudio", "Menu principal"], "opções da pausa: %s" % str(items))
	pause_menu.return_to_menu()
	await _wait_frames(8)
	_check(current_scene.name == "MainMenu" and not paused, "missão volta ao menu principal")


# Exploração, fora do menu público. Sem janela não há colisão confiável da mata nem preparo gráfico:
# aqui valem navegação, pausa e montagem dos nós.
func _check_exploration() -> void:
	change_scene_to_file(EXPLORATION_SCENE)
	if not await _wait_ready("SerraExploration"):
		return
	await _wait_frames(5)
	var scene: Node = current_scene
	for path in ["World", "ArtLayer", "TreeCollisions", "MapLimits/Walls", "PauseMenu", "DrivingHUD", "StuntRewards/StuntMonitor"]:
		_check(scene.get_node_or_null(path) != null, "Serra contém " + path)
	_check(scene.get_node("VanPrototype/VanAudio").engine_enabled, "motor ligado na exploração")
	for board in scene.get_node("World/Sites").find_children("Gabarito", "Label3D", true, false):
		_check(not (board as Node3D).visible, "gabarito oculto: " + str(board.get_parent().name))
	for site in ["Captacao", "Repetidor", "PatioIndustrial"]:
		var place: Node = scene.get_node_or_null("ArtLayer/Instalacoes/" + site)
		_check(place != null and place.get_node_or_null("Colisoes") != null, "instalação presente: " + site)
		var spot: Node = place.get_node_or_null("PontoServico") if place != null else null
		var marked: bool = spot != null and spot.is_in_group(&"serra_service_point")
		_check(marked and place.get_node_or_null("Colisoes/Col_" + str(spot.get_meta("equipamento", ""))) != null, "ponto de serviço com equipamento: " + site)
	_check(get_nodes_in_group(&"serra_service_point").size() == 3, "três pontos de serviço")
	var pause_menu: Node = scene.get_node("PauseMenu")
	_check(pause_menu.can_pause() and pause_menu.open(), "pausa abre na exploração")
	_check(paused, "árvore pausada na exploração")
	pause_menu.resume()
	_check(not paused, "continuar libera a exploração")
	var old_id: int = scene.get_instance_id()
	pause_menu.open()
	pause_menu.restart_session()
	await _wait_ready("SerraExploration", old_id)
	await _wait_frames(5)
	_check(current_scene != null and current_scene.name == "SerraExploration" and current_scene.get_instance_id() != old_id and not paused, "Serra reinicia pela pausa")
	if current_scene == null or current_scene.name != "SerraExploration":
		return
	var reloaded: Node = current_scene.get_node("PauseMenu")
	reloaded.open()
	reloaded.return_to_menu()
	await _wait_frames(8)
	_check(current_scene != null and current_scene.name == "MainMenu" and not paused, "Serra volta ao menu principal")
