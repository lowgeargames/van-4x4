extends SceneTree
## Teste focal da telemetria de playtest (WP-07), sem frameworks:
##   godot --headless --path game --script res://tests/telemetria_test.gd
## Joga trechos reais e confere se os arquivos contam o que aconteceu: reinício, partida completa,
## menu, fechamento, desligamento e privacidade. Grava só em user://telemetry_test, que é apagada.
## Conferir o log por ERROR e WARNING.

const Site := preload("res://scripts/serra_yard_site.gd")
const PLANTAO := "res://scenes/serra_plantao.tscn"
const State := preload("res://scripts/session_controller.gd").State
const Probe := preload("res://scripts/telemetry/playtest_probe.gd")
const Log := preload("res://scripts/telemetry/playtest_log.gd")
const EngineLog := preload("res://scripts/telemetry/engine_log.gd")
const Settings := preload("res://scripts/telemetry/playtest_settings.gd")
const ROOT := "user://telemetry_test"
const ACTIONS: Array[String] = ["accelerate", "reverse", "steer_left", "steer_right", "interact", "reset_vehicle", "turbo"]

var _failures: Array[String] = []
var _settings_before: PackedByteArray
var _had_settings: bool = false
var scene: Node3D
var van: RigidBody3D
var controller: Node
var mission: Node
var probe: Node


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


func _release() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _bind() -> void:
	scene = current_scene
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	mission = scene.get_node("Plantao")
	probe = scene.get_node("Telemetria")
	await _until(func() -> bool: return controller.state == State.RUNNING, 8.0)
	await _frames(30)


func _open() -> void:
	change_scene_to_file(PLANTAO)
	await scene_changed
	await _bind()


func _park(at: Vector3, forward: Vector3) -> void:
	_release()
	van.freeze = true
	van.global_transform = Transform3D(Basis.looking_at(forward), at)
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await physics_frame
	van.freeze = false
	await _frames(40)


func _lines(folder: String, stream: String) -> Array:
	var out: Array = []
	var text: String = FileAccess.get_file_as_string(folder.path_join(stream + ".jsonl"))
	for line: String in text.split("\n", false):
		var value: Variant = JSON.parse_string(line)
		if not value is Dictionary:
			_check(false, "linha inválida em %s: %s" % [stream, line.left(80)])
			continue
		out.append(value)
	return out


func _summary(folder: String) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("session.json")))
	return value if value is Dictionary else {}


func _types(events: Array) -> Dictionary:
	var count: Dictionary = {}
	for event: Dictionary in events:
		count[event.type] = int(count.get(event.type, 0)) + 1
	return count


func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for entry: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(entry))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


func _sessions() -> PackedStringArray:
	var path: String = ROOT.path_join("sessions")
	return DirAccess.get_directories_at(path) if DirAccess.dir_exists_absolute(path) else PackedStringArray()


func _run() -> void:
	print("== Telemetria de playtest (Godot %s) ==" % Engine.get_version_info().string)
	_had_settings = FileAccess.file_exists(Settings.PATH)
	if _had_settings:
		_settings_before = FileAccess.get_file_as_bytes(Settings.PATH)
	_wipe(ROOT)
	# Instalação nova, sem preferências: desligada, e nada é criado nem com a raiz de teste.
	if _had_settings:
		DirAccess.remove_absolute(Settings.PATH)
	Probe.test_root = ROOT
	await _open()
	await _frames(60)
	_check(not Settings.is_enabled() and not probe.recording and not DirAccess.dir_exists_absolute(ROOT), "instalação nova: desligada por padrão, nada gravado")
	Probe.test_root = ""
	Settings.set_enabled(true)
	# Uma sessão que "morreu": ficou incompleta.
	var dead: String = ROOT.path_join("sessions/20000101-000000_morta")
	DirAccess.make_dir_recursive_absolute(dead)
	var file := FileAccess.open(dead.path_join("session.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "incomplete"}))
	file.close()
	_check(Probe.is_automated(), "execução por script é reconhecida como automática")
	await _open()
	_check(not probe.recording and _sessions().size() == 1, "sem pedido explícito, teste não grava")
	Probe.test_root = ROOT
	await _check_restart()
	await _check_complete()
	await _check_close_and_disable()
	_check_privacy()
	Probe.test_root = ""
	_wipe(ROOT)
	if _had_settings:
		var back := FileAccess.open(Settings.PATH, FileAccess.WRITE)
		back.store_buffer(_settings_before)
		back.close()
	else:
		DirAccess.remove_absolute(Settings.PATH)
	_release()
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	await _frames(10)
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.4).timeout
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


# Uma partida curta e movimentada, encerrada por "Reiniciar" na pausa.
func _check_restart() -> void:
	await _open()
	_check(probe.recording, "com a raiz de teste, a sonda grava")
	var folder: String = probe.log_files.folder
	_check(FileAccess.file_exists(folder.path_join("session.json")) and _summary(folder).status == "incomplete", "o resumo nasce marcado como incompleto")
	_check(Array(probe.summary.previous_unfinished) == ["20000101-000000_morta"], "a sessão anterior sem encerramento é apontada")
	# Dirige um pouco, usa turbo, aperta E sem ação, R, e reboca a caçamba.
	var start: Vector3 = van.global_position
	Input.action_press("accelerate")
	Input.action_press("turbo")
	await _frames(150)
	_release()
	Input.action_press("reverse")
	await _frames(120)
	_release()
	await _frames(60)
	var driven: float = Vector2(van.global_position.x - start.x, van.global_position.z - start.z).length()
	await _tap("interact")
	await _tap("reset_vehicle")
	await _frames(90)
	var pad: Vector3 = mission.bay.global_position
	await _park(pad + Vector3(Site.SKIP_START.x - 5.2, 0.55, Site.SKIP_START.z), Vector3.RIGHT)
	await _frames(70)
	await _tap("interact")
	Input.action_press("reverse")
	await _until(func() -> bool: return mission.bay.clear, 9.0)
	_release()
	await _frames(60)
	await _tap("interact")
	var pause_menu: Node = scene.get_node("PauseMenu")
	pause_menu.open()
	await create_timer(0.6).timeout
	pause_menu.resume()
	await _frames(60)
	var elapsed: float = controller.elapsed_time
	pause_menu.open()
	await create_timer(0.2).timeout
	pause_menu.restart_session()
	await scene_changed
	await _bind()
	var data: Dictionary = _summary(folder)
	_check(data.get("status") == "restarted", "reinício encerra a sessão como restarted (%s)" % data.get("status"))
	_check(data.schema == 4 and data.session_id.length() == 16 and folder.ends_with(data.session_id), "esquema e identificador aleatório")
	_check(absf(data.time.effective_s - elapsed) < 0.1 and data.time.pauses == 2 and data.time.paused_s > 0.4, "tempo efetivo e pausas (%.1f s, %d)" % [data.time.effective_s, data.time.pauses])
	_check(data.mission.current_stage == "gerador" and data.mission.stages_done == 0, "etapa em curso registrada")
	_check(data.mission.tow.attaches == 1 and data.mission.tow.releases.get("jogador") == 1.0 and data.mission.tow.moved_m > 3.0, "reboque: engate, soltura e arrasto (%.1f m)" % data.mission.tow.moved_m)
	_check(data.mission.interactions.idle_presses >= 1, "botão sem ação disponível é contado")
	_check(data.driving.distance_m > driven and data.driving.max_speed_kmh > 20.0 and data.driving.turbo_uses >= 1 and data.driving.turbo_s > 1.0, "distância, velocidade e turbo (%.0f m, %.0f km/h)" % [data.driving.distance_m, data.driving.max_speed_kmh])
	_check(data.driving.resets == 1 and data.driving.reverse_s > 0.5 and data.driving.stopped_s > 0.5 and data.driving.brake_s > 0.0, "R, ré, parada e freio")
	var surface_total: float = 0.0
	for key: String in data.driving.surface_s:
		surface_total += data.driving.surface_s[key]
	_check(surface_total > 5.0 and surface_total <= data.time.effective_s + 0.5, "tempo por piso soma dentro da partida (%.1f s)" % surface_total)
	_check(data.exploration.region_s.has("oficina") and data.exploration.region_s.has("patio") and data.exploration.route.size() >= 2, "regiões visitadas em ordem")
	var events: Array = _lines(folder, "events")
	var types: Dictionary = _types(events)
	for wanted: String in ["session_open", "run_start", "stage_start", "turbo_start", "reset", "tow_reach_enter", "tow_attach", "path_clear", "tow_release", "pause_open", "pause_close", "interact_idle", "region_enter", "session_end"]:
		_check(types.has(wanted), "evento registrado: " + wanted)
	_check(types.get("reset") == 1 and types.get("tow_attach") == 1 and types.get("pause_open") == 2, "contagem de eventos bate com o que foi feito")
	var samples: Array = _lines(folder, "samples")
	var expected: float = data.time.effective_s / Probe.SAMPLE_INTERVAL
	_check(absf(samples.size() - expected) <= 3.0, "quatro amostras por segundo de partida (%d para %.1f s)" % [samples.size(), data.time.effective_s])
	var spaced: bool = true
	for i in range(1, samples.size()):
		spaced = spaced and samples[i].g > samples[i - 1].g and samples[i].g - samples[i - 1].g < 0.3
	_check(spaced, "amostras em ordem, sem contar a pausa")
	_check(samples.any(func(s: Dictionary) -> bool: return s.moved_by_game == 1.0) and samples.any(func(s: Dictionary) -> bool: return s.tow == 1.0), "reposicionamento e reboque marcados no caminho")
	_check(FileAccess.file_exists(ROOT.path_join("LEIAME.txt")), "pasta explicada por um LEIAME")


# Partida inteira (etapas concluídas pelo próprio jogo) até o resultado e o menu.
func _check_complete() -> void:
	_check(probe.recording and _sessions().size() == 3, "a partida reiniciada é uma sessão nova")
	var folder: String = probe.log_files.folder
	_check(probe.summary.restarted_from_previous, "marcada como vinda de um reinício")
	mission.points.gerador._complete_repair()
	await _frames(5)
	mission.points.energia._complete_repair()
	await _frames(30)
	mission.points.patio._complete_repair()
	await _frames(30)
	var point: Node3D = mission.points.captacao
	await _park(point.global_position + Vector3(0.0, 0.55, 0.4), Vector3.FORWARD)
	await _tap("interact")
	await _until(func() -> bool: return point.waiting, 8.0)
	_release()
	await _until(func() -> bool: return mission.pump.running, 3.0)
	for i in 1200:
		if mission.pump.done:
			break
		# Primeiro estoura uma vez, depois modula.
		if mission.pump.bursts == 0 or mission.pump.pressure < 0.66:
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		await physics_frame
	_release()
	# O encerramento encenado é pulado aqui.
	await _frames(10)
	mission.finale.skip()
	await _until(func() -> bool: return controller.state == State.RESULTS, 8.0)
	await _frames(10)
	var data: Dictionary = _summary(folder)
	_check(data.get("status") == "completed" and data.results is Dictionary, "o resultado encerra como completed")
	_check(data.mission.stages_done == 4 and data.mission.stages.captacao.done and data.mission.stages.patio.seconds != null, "quatro etapas com tempo")
	_check(data.mission.pump.solved and data.mission.pump.bursts == 1 and data.mission.pump.engaged_s > 2.0, "bomba: estouro, tempo e solução")
	_check(data.mission.interactions.started == 1 and data.results.relief_bursts == 1.0, "instalação e relatório coerentes")
	scene.get_node("SessionResults").show_all()
	scene.get_node("SessionResults")._menu.pressed.emit()
	await scene_changed
	await _frames(10)
	data = _summary(folder)
	_check(data.status == "completed" and data.after_results == "menu", "sair pelo resultado registra o destino")
	var csv: PackedStringArray = FileAccess.get_file_as_string(ROOT.path_join(Log.CSV)).strip_edges().split("\n")
	_check(csv.size() == 3 and csv[0].begins_with("schema,build,session_id") and csv[1].contains(",restarted,") and csv[2].contains(",completed,"), "CSV com uma linha por sessão (%d)" % csv.size())
	_check(csv[2].split(",").size() == csv[0].split(",").size(), "colunas do CSV alinhadas")


func _check_close_and_disable() -> void:
	# Fechar a janela no meio da partida.
	await _open()
	var folder: String = probe.log_files.folder
	await _frames(60)
	probe.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(_summary(folder).status == "quit" and not probe.recording, "fechar a janela grava como quit")
	# Fechar na tela de resultado mantém a partida concluída e anota o destino.
	await _open()
	folder = probe.log_files.folder
	mission.points.gerador._complete_repair()
	await _frames(5)
	mission.points.energia._complete_repair()
	await _frames(5)
	mission.points.patio._complete_repair()
	await _frames(5)
	mission.points.captacao._complete_repair()
	await _frames(5)
	mission.points.captacao.finish()
	await _frames(5)
	mission.finale.skip()
	await _until(func() -> bool: return controller.state == State.RESULTS, 8.0)
	await _frames(5)
	probe.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var closed: Dictionary = _summary(folder)
	_check(closed.status == "completed" and closed.after_results == "quit", "fechar no resultado: completed, com destino quit")
	# Menu pela pausa.
	await _open()
	folder = probe.log_files.folder
	var pause_menu: Node = scene.get_node("PauseMenu")
	pause_menu.open()
	pause_menu.return_to_menu()
	await scene_changed
	await _frames(10)
	_check(_summary(folder).status == "menu", "abandonar pela pausa grava como menu (%s)" % _summary(folder).status)
	# Desligado pelo jogador: nenhuma pasta nova.
	Settings.set_enabled(false)
	var count: int = _sessions().size()
	await _open()
	await _frames(60)
	_check(not probe.recording and _sessions().size() == count, "desligado não grava nada")
	Settings.set_enabled(true)
	# Desligar no meio encerra a sessão.
	await _open()
	folder = probe.log_files.folder
	Settings.set_enabled(false)
	await create_timer(2.6).timeout
	_check(_summary(folder).status == "disabled" and not probe.recording, "desligar durante a partida encerra o registro")
	Settings.set_enabled(true)


func _check_privacy() -> void:
	var forbidden := PackedStringArray([OS.get_user_data_dir(), OS.get_environment("USERNAME"), OS.get_environment("USERPROFILE"),
		OS.get_environment("COMPUTERNAME"), OS.get_unique_id(), "Users/", "Users\\"])
	var found: Array = []
	var checked: int = 0
	var paths := PackedStringArray([ROOT.path_join(Log.CSV)])
	for session: String in _sessions():
		for name: String in DirAccess.get_files_at(ROOT.path_join("sessions").path_join(session)):
			paths.append(ROOT.path_join("sessions").path_join(session).path_join(name))
	for path: String in paths:
		var text: String = FileAccess.get_file_as_string(path)
		checked += 1
		for secret: String in forbidden:
			if secret.length() > 2 and text.containsn(secret):
				found.append(path.get_file())
	_check(checked > 5 and found.is_empty(), "nenhum caminho, nome de usuário, máquina ou identificador nos arquivos (%d arquivos): %s" % [checked, str(found)])
	var cleaner := EngineLog.new()
	var dirty: String = "falha em C:\\Users\\fulano\\jogo\\a.gd e /home/fulano/b"
	_check(not cleaner.clean(dirty).containsn("fulano") and cleaner.clean("res://scripts/a.gd") == "res://scripts/a.gd", "caminhos pessoais são apagados das mensagens de erro")
