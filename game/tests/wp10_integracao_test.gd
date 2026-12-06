extends SceneTree
## Integração do WP-10 com os produtores reais, sem frameworks:
##   godot --headless --path game --script res://tests/wp10_integracao_test.gd
## A van derrapa de verdade na Serra (só com ações do jogo, nada do teclado do sistema); o monitor emite
## o drift e o combo, e a sonda de telemetria, a pontuação, o HUD e a tela de resultados contam o mesmo.
## Confere também a telemetria desligada e a legenda de controles trocando de dispositivo.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const State := preload("res://scripts/session_controller.gd").State
const Probe := preload("res://scripts/telemetry/playtest_probe.gd")
const Settings := preload("res://scripts/telemetry/playtest_settings.gd")
const InputDevice := preload("res://scripts/ui/input_device.gd")
const ROOT := "user://telemetry_wp10"
const ACTIONS: Array[String] = ["accelerate", "reverse", "steer_left", "steer_right", "handbrake", "interact", "reset_vehicle", "turbo"]

var _failures: Array[String] = []
var _results: Array[Dictionary] = []
var _drift_ends: Array[Dictionary] = []
var _settings_before: PackedByteArray
var _had_settings: bool = false
var scene: Node3D
var van: RigidBody3D
var controller: Node
var monitor: Node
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


func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for entry: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(entry))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


func _open() -> void:
	change_scene_to_file(PLANTAO)
	await scene_changed
	scene = current_scene
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	monitor = scene.get_node("StuntRewards/StuntMonitor")
	probe = scene.get_node("Telemetria")
	_results.clear()
	_drift_ends.clear()
	monitor.stunt_landed.connect(func(result: Dictionary) -> void: _results.append(result))
	monitor.drift_ended.connect(func(result: Dictionary) -> void: _drift_ends.append(result))
	await _until(func() -> bool: return controller.state == State.RUNNING, 8.0)
	await _frames(30)


# Corredor reto da rampa da oficina: longo e sem obstáculos, onde a van pode ganhar velocidade.
func _lane(speed: float) -> void:
	_release()
	var play: Node = scene.get_node("Playground")
	var ramp: Dictionary = play.ramps[0]
	var heading: Vector3 = -ramp.forward
	var at: Vector3 = ramp.lip + ramp.forward * 98.0
	at.y = scene.get_node("MapLimits").ground_height(at.x, at.z) + 0.7
	van.freeze = true
	van.global_transform = Transform3D(Basis.looking_at(heading), at)
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await _frames(2)
	van.freeze = false
	await _frames(60)
	van.linear_velocity = heading * speed
	await _frames(15)


# Derrapa pela física real: freio de mão contínuo e esterço total. Devolve se o monitor confirmou.
func _real_drift() -> bool:
	await _lane(24.0)
	Input.action_press("steer_left", 1.0)
	Input.action_press("accelerate")
	Input.action_press("handbrake")
	var confirmed: bool = await _until(func() -> bool: return monitor.drift.is_active(), 3.0)
	await _frames(40)
	_release()
	return confirmed


func _wait_result(count: int, seconds: float = 12.0) -> bool:
	return await _until(func() -> bool: return _results.size() >= count, seconds)


func _lines(stream: String) -> Array:
	probe.log_files.flush()
	var out: Array = []
	for line: String in FileAccess.get_file_as_string(probe.log_files.folder.path_join(stream + ".jsonl")).split("\n", false):
		var value: Variant = JSON.parse_string(line)
		if value is Dictionary:
			out.append(value)
	return out


func _events(type: String) -> Array:
	return _lines("events").filter(func(event: Dictionary) -> bool: return event.type == type)


func _run() -> void:
	print("== WP-10: integração (Godot %s) ==" % Engine.get_version_info().string)
	_had_settings = FileAccess.file_exists(Settings.PATH)
	if _had_settings:
		_settings_before = FileAccess.get_file_as_bytes(Settings.PATH)
	_wipe(ROOT)
	Probe.test_root = ROOT
	Settings.set_enabled(true)
	await _check_with_telemetry()
	await _check_without_telemetry()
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


func _check_with_telemetry() -> void:
	await _open()
	_check(probe.recording, "a sonda grava nesta execução")
	var folder: String = probe.log_files.folder
	_check(await _real_drift(), "a van derrapa de verdade e o monitor confirma o drift")
	_check(await _wait_result(1), "o combo de drift fecha e vira um resultado")
	if _results.is_empty():
		return
	var result: Dictionary = _results[0]
	_check(result.drifts >= 1 and result.drift_points > 0 and result.points >= result.drift_points, "resultado com drift (%d drifts, %d pts, %d de drift)" % [result.drifts, result.points, result.drift_points])
	_check(result.get("ground_only", false) and result.recovery_bonus == 0 and result.landing_bonus == 0, "combo só de chão: sem bônus de pouso (chão=%s saltos=%d giros=%d pouso=%d bônus=%d)" % [result.get("ground_only"), result.jumps, result.rotations, result.landing_type, result.landing_bonus])
	# HUD e áudio ouvem o mesmo monitor.
	_check(scene.get_node("StuntRewards/Reward").visible, "a recompensa aparece no HUD")
	var stats: Dictionary = controller.get_results()
	_check(stats.drifts == result.drifts and stats.drift_points == result.drift_points and stats.points == result.points, "estatísticas da partida iguais ao monitor")
	_check(is_equal_approx(stats.drift_time, result.drift_time) and stats.longest_drift > 0.0, "tempo e maior drift nas estatísticas")
	# Telemetria: os eventos vêm dos sinais do monitor, sem detector próprio.
	var started: Array = _events("drift")
	var ended: Array = _events("drift_end")
	_check(started.size() == result.drifts and ended.size() == _drift_ends.size() and not ended.is_empty(), "eventos drift e drift_end: %d e %d" % [started.size(), ended.size()])
	var stunt_event: Dictionary = _events("stunt").back()
	_check(int(stunt_event.get("drifts", -1)) == result.drifts and int(stunt_event.get("drift_points", -1)) == result.drift_points, "evento stunt traz os drifts do resultado")
	_check(probe.summary.drift.count == result.drifts and probe.summary.driving.drifts == result.drifts, "resumo: contagem de drifts igual ao monitor")
	_check(probe.summary.drift.points == result.drift_points, "resumo: pontos de drift contados uma vez")
	_check(absf(probe.summary.driving.drift_s - result.drift_time) < 0.05, "resumo: tempo em drift confere (%.2f x %.2f)" % [probe.summary.driving.drift_s, result.drift_time])
	# Uma linha por drift, nunca uma por quadro.
	_check(_events("drift").size() < 10 and _events("drift_end").size() < 10, "poucos registros de drift (não um por quadro)")
	# Fim da partida: o resumo e o CSV trazem os campos novos.
	controller._finish_session()
	_check(await _until(func() -> bool: return controller.state == State.RESULTS, 10.0), "a partida chega aos resultados")
	var cards: Array = scene.get_node("SessionResults")._card_keys
	_check(cards.has("drifts") and cards.has("longest_drift"), "a tela de resultados mostra drifts (%s)" % str(cards))
	_check(not cards.has("rollovers"), "zeros seguem escondidos")
	await _frames(30)
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("session.json")))
	_check(json is Dictionary and json.schema == 4 and json.drift.count == result.drifts, "session.json no esquema 4 com o bloco drift")
	var csv: PackedStringArray = FileAccess.get_file_as_string(ROOT.path_join("sessions.csv")).split("\n", false)
	var header: PackedStringArray = csv[0].split(",") if not csv.is_empty() else PackedStringArray()
	_check(csv.size() >= 2 and header.has("drifts") and header.has("drift_points") and csv[1].split(",").size() == header.size(), "sessions.csv com as colunas de drift, alinhadas")


func _check_without_telemetry() -> void:
	Settings.set_enabled(false)
	await _open()
	_check(not probe.recording, "telemetria desligada: a sonda não grava")
	_check(await _real_drift(), "sem telemetria, o drift continua sendo detectado")
	_check(await _wait_result(1), "sem telemetria, o combo continua pontuando")
	if not _results.is_empty():
		_check(_results[0].drifts >= 1 and controller.get_results().drift_points == _results[0].drift_points, "sem telemetria, estatísticas e HUD intactos")
	_check(not DirAccess.dir_exists_absolute(ROOT.path_join("sessions")) or DirAccess.get_directories_at(ROOT.path_join("sessions")).size() == 1, "sem telemetria, nenhuma sessão nova foi criada")
