extends SceneTree
## Teste de fumaça da Demo v0.1, sem frameworks. Executar com:
##   godot --headless --path game --script res://tests/smoke_test.gd 2>&1 | Tee-Object smoke.log
## O código de saída não basta: depois, procurar no log por ERROR, SCRIPT ERROR
## e WARNING (ver AGENTS.md). Falha de verificação encerra com código 1.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const SESSION_SCENE := "res://scenes/game_session.tscn"
const REQUIRED_ACTIONS: Array[String] = [
	"accelerate", "reverse", "steer_left", "steer_right", "handbrake",
	"reset_vehicle", "turbo", "interact", "pause",
]
const REQUIRED_BUSES: Array[String] = ["Vehicle", "SFX", "UI"]
const AudioSettings = preload("res://scripts/audio_settings.gd")
const MAX_WAIT_FRAMES: int = 1200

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


func _wait_for(predicate: Callable, description: String) -> bool:
	for i in MAX_WAIT_FRAMES:
		if predicate.call():
			return true
		await process_frame
	_check(false, "tempo esgotado: " + description)
	return false


func _run() -> void:
	print("== Smoke test Van 4x4 (Godot %s) ==" % Engine.get_version_info().string)
	_check_project()
	await _check_menu()
	await _check_session()
	await _check_return_to_menu()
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
	for path in [MENU_SCENE, SESSION_SCENE, "res://scenes/session_results.tscn", "res://audio/van_engine_audio.tscn"]:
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
	await _wait_frames(5)
	var reloaded: Node = current_scene
	_check(reloaded != null and reloaded.name == "GameSession" and reloaded.get_instance_id() != old_session_id, "GameSession recarregada")
	_check(not paused, "sem pausa após reiniciar")


func _check_engine_audio(session: Node, controller: Node) -> void:
	# O componente roda no _process: ativação efetiva = presença subindo e camada tocando.
	var engine: Node = session.get_node_or_null("VanPrototype/VanEngineAudio")
	_check(engine != null, "VanEngineAudio presente sob a van")
	if engine == null:
		return
	_check(engine.get_debug_state().has_vehicle, "motor vinculado à van")
	_check(engine.get_node("EngineIdle").bus == &"Vehicle", "motor usa o barramento Vehicle")
	_check(engine.engine_enabled, "motor ligado na contagem/corrida")
	var present: bool = await _wait_for(func() -> bool: return engine.get_debug_state().presence > 0.1, "motor ganhar presença")
	if present:
		var idle: AudioStreamPlayer3D = engine.get_node("EngineIdle")
		_check(idle.stream != null, "EngineIdle com stream carregado")
		_check(idle.playing, "EngineIdle tocando")
		_check(idle.volume_db > -60.0, "EngineIdle com volume audível (> -60 dB)")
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
