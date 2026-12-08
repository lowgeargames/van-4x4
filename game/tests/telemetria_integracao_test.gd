extends SceneTree
## Integração da telemetria com os produtores reais (hotfix do WP-07), sem frameworks:
##   godot --headless --path game --script res://tests/telemetria_integracao_test.gd
## A van salta, capota e gira de verdade na Serra; o monitor de façanhas emite o próprio resultado e
## a sonda o grava. Confere também HUD, pontos, R, telemetria desligada e que dado inválido ou disco
## com problema não atrapalham a partida. Qualquer erro de script conta como falha. No fim, três avisos
## e um erro "Could not create directory" são esperados: o teste os provoca.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const State := preload("res://scripts/session_controller.gd").State
const Monitor := preload("res://scripts/stunt_monitor.gd")
const Probe := preload("res://scripts/telemetry/playtest_probe.gd")
const Log := preload("res://scripts/telemetry/playtest_log.gd")
const Settings := preload("res://scripts/telemetry/playtest_settings.gd")
const ROOT := "user://telemetry_integracao"
const ACTIONS: Array[String] = ["accelerate", "reverse", "steer_left", "steer_right", "interact", "reset_vehicle", "turbo"]
## Nomes esperados para Monitor.LandingType, na ordem do enum.
const LANDINGS: Array[String] = ["soft", "firm", "brutal", "rollover"]


## Junta todo erro do motor ou de script: um teste que só confere condições não os veria.
class Errors extends Logger:
	var lines: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var text: String = rationale if not rationale.is_empty() else code
		# A engine registra a pasta que o próprio teste torna impossível de criar.
		if error_type != ERROR_TYPE_WARNING and not text.contains("telemetry_integracao_bloqueio"):
			lines.append("%s:%d %s" % [file, line, text])


var _failures: Array[String] = []
var _errors := Errors.new()
var _results: Array[Dictionary] = []
var _cancelled: int = 0
var _settings_before: PackedByteArray
var _had_settings: bool = false
var scene: Node3D
var van: RigidBody3D
var controller: Node
var mission: Node
var monitor: Node
var probe: Node
## Ponto plano do pátio industrial onde as manobras acontecem.
var field := Vector3.ZERO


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


func _open() -> void:
	change_scene_to_file(PLANTAO)
	await scene_changed
	scene = current_scene
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	mission = scene.get_node("Plantao")
	monitor = scene.get_node("StuntRewards/StuntMonitor")
	probe = scene.get_node("Telemetria")
	_results.clear()
	_cancelled = 0
	monitor.stunt_landed.connect(func(result: Dictionary) -> void:
		_results.append(result)
		print("        monitor: saltos %d (%.2f s), rolos %d, mortais %d, giros %d, pouso %s, fim '%s', %d pts" % [result.jumps,
			result.air_time, result.roll_rotations, result.pitch_rotations, result.spin_rotations, LANDINGS[result.landing_type], result.end_reason, result.points]))
	monitor.flight_cancelled.connect(func() -> void: _cancelled += 1)
	await _until(func() -> bool: return controller.state == State.RUNNING, 8.0)
	await _frames(30)
	field = mission.bay.global_position + Vector3(5.0, 0.55, 8.0)


# Põe a van de pé e parada no campo, tempo o bastante para o monitor aceitar uma nova sequência.
func _ready_van() -> void:
	_release()
	van.freeze = true
	van.global_transform = Transform3D(Basis.looking_at(Vector3.LEFT), field)
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await _frames(2)
	van.freeze = false
	await _frames(80)


# Impulso de rampa: daí em diante é física. "turns" são voltas durante o voo, no eixo pedido. O giro
# entra só com as rodas no ar, porque apoiada a van o anula com a própria estabilidade.
func _launch(up: float, forward: float, axis: Vector3, turns: float) -> void:
	await _ready_van()
	van.linear_velocity = Vector3(-forward, up, 0.0)
	await _until(func() -> bool: return van.ground_contacts == 0, 1.0)
	var air: float = 2.0 * van.linear_velocity.y / 9.8
	# O amortecimento angular da van come parte do giro ao longo do voo.
	van.angular_velocity = (van.global_basis * axis) * (turns * TAU / air * (1.0 + 0.11 * air))


func _wait_result(count: int, seconds: float = 20.0) -> bool:
	return await _until(func() -> bool: return _results.size() >= count, seconds)


func _lines(stream: String) -> Array:
	probe.log_files.flush()
	var out: Array = []
	for line: String in FileAccess.get_file_as_string(probe.log_files.folder.path_join(stream + ".jsonl")).split("\n", false):
		var value: Variant = JSON.parse_string(line)
		if value is Dictionary:
			out.append(value)
		else:
			_check(false, "linha inválida em %s: %s" % [stream, line.left(80)])
	return out


func _events(type: String) -> Array:
	return _lines("events").filter(func(event: Dictionary) -> bool: return event.type == type)


func _summary(folder: String) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("session.json")))
	return value if value is Dictionary else {}


# O evento gravado precisa contar o mesmo que o resultado que o monitor emitiu.
func _compare(label: String) -> void:
	var result: Dictionary = _results.back()
	var recorded: Array = _events("stunt")
	_check(recorded.size() == _results.size(), "%s: um evento por sequência (%d para %d)" % [label, recorded.size(), _results.size()])
	if recorded.is_empty():
		return
	var event: Dictionary = recorded.back()
	var same: bool = (
		int(event.get("points", -1)) == int(result.points) and int(event.get("jumps", -1)) == int(result.jumps)
		and int(event.get("roll", -1)) == int(result.roll_rotations) and int(event.get("pitch", -1)) == int(result.pitch_rotations)
		and int(event.get("spin", -1)) == int(result.spin_rotations) and int(event.get("feats", -1)) == int(result.feats)
		and event.get("landing") == LANDINGS[result.landing_type] and event.get("end_reason") == result.end_reason
	)
	_check(same, "%s: gravado = monitor (%d pts, %d saltos, %d rolos, pouso %s, %s)" % [label, result.points, result.jumps, result.roll_rotations, LANDINGS[result.landing_type], result.end_reason])
	var stats: Dictionary = controller.get_results()
	var total: int = 0
	for item: Dictionary in _results:
		total += int(item.points)
	_check(stats.points == total and monitor.total_points == total, "%s: pontuação da partida intacta (%d)" % [label, total])
	await _frames(20)
	_check(scene.get_node("StuntRewards/Reward").visible, "%s: a façanha aparece no HUD" % label)


func _drives_on() -> bool:
	await _ready_van()
	var from: Vector3 = van.global_position
	Input.action_press("accelerate")
	await _frames(60)
	_release()
	return van.global_position.distance_to(from) > 2.0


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


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _run() -> void:
	print("== Telemetria integrada (Godot %s) ==" % Engine.get_version_info().string)
	OS.add_logger(_errors)
	_had_settings = FileAccess.file_exists(Settings.PATH)
	if _had_settings:
		_settings_before = FileAccess.get_file_as_bytes(Settings.PATH)
	Settings.set_enabled(true)
	_wipe(ROOT)
	Probe.test_root = ROOT
	await _check_stunts()
	await _check_disabled()
	await _check_bad_data()
	await _check_storage()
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
	_check(_errors.lines.is_empty(), "nenhum erro de execução: %s" % str(_errors.lines.slice(0, 4)))
	OS.remove_logger(_errors)
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _check_stunts() -> void:
	await _open()
	_check(probe.recording, "a sonda grava nesta execução")
	var folder: String = probe.log_files.folder

	await _launch(6.5, 6.0, Vector3.ZERO, 0.0)
	_check(await _wait_result(1), "salto simples vira um resultado")
	if _results.size() >= 1:
		var jump: Dictionary = _results.back()
		_check(jump.jumps == 1 and jump.rotations == 0 and jump.landing_type != Monitor.LandingType.ROLLOVER, "um salto, sem giro, pouso de pé")
		await _compare("salto simples")

	await _launch(8.0, 3.0, Vector3.UP, 1.0)
	_check(await _wait_result(2), "façanha sem capotamento (giro horizontal)")
	if _results.size() >= 2:
		_check(_results.back().spin_rotations >= 1 and _results.back().roll_rotations == 0, "giro contado, nenhum rolo")
		await _compare("giro horizontal")

	await _launch(8.0, 3.0, Vector3.BACK, 1.0)
	_check(await _wait_result(3), "capotamento completo no ar")
	if _results.size() >= 3:
		_check(_results.back().roll_rotations == 1 and _results.back().landing_type != Monitor.LandingType.ROLLOVER, "uma volta e pouso de pé")
		await _compare("capotamento completo")

	# O caso do playtest: de cabeça para baixo até a sequência fechar sozinha.
	await _launch(7.0, 4.0, Vector3.BACK, 0.5)
	_check(await _wait_result(4), "parada de cabeça para baixo fecha a sequência")
	if _results.size() >= 4:
		_check(van.global_basis.y.y < -0.5 and _results.back().landing_type == Monitor.LandingType.ROLLOVER, "terminou invertida, como pouso capotado")
		await _compare("de cabeça para baixo")
	await _frames(150)
	_check(not paused and controller.state == State.RUNNING, "a partida segue depois da van parada invertida")

	await _launch(11.0, 2.0, Vector3.BACK, 2.0)
	_check(await _wait_result(5), "vários capotamentos na mesma sequência")
	if _results.size() >= 5:
		_check(_results.back().roll_rotations >= 2, "duas voltas ou mais (%d)" % _results.back().roll_rotations)
		await _compare("múltiplos capotamentos")

	# R depois do toque concede o que foi feito; em pleno voo, descarta.
	await _launch(7.0, 4.0, Vector3.BACK, 0.5)
	await _until(func() -> bool: return monitor.active and van.global_position.y > field.y + 1.0, 3.0)
	await _until(func() -> bool: return van.get_contact_count() > 0, 4.0)
	await _frames(20)
	await _tap("reset_vehicle")
	_check(await _wait_result(6, 5.0), "R depois do toque encerra a sequência")
	if _results.size() >= 6:
		_check(_results.back().end_reason == "reset R", "motivo do encerramento: R")
		await _compare("recuperação com R")
	var before: int = _results.size()
	var cancelled: int = _cancelled
	await _launch(10.0, 2.0, Vector3.BACK, 1.0)
	await _frames(45)
	await _tap("reset_vehicle")
	await _frames(180)
	_check(_results.size() == before and _cancelled > cancelled and _events("stunt").size() == before, "R em pleno voo: nada premiado nem gravado")
	_check(await _drives_on(), "a van continua dirigindo")

	var rolls: int = 0
	var rolling: int = 0
	var points: int = 0
	var endings := {"soft": 0, "firm": 0, "brutal": 0, "rollover": 0}
	for item: Dictionary in _results:
		rolls += int(item.roll_rotations)
		rolling += int(item.roll_rotations > 0)
		points += int(item.points)
		endings[LANDINGS[item.landing_type]] += 1
	var pause_menu: Node = scene.get_node("PauseMenu")
	pause_menu.open()
	await _frames(5)
	pause_menu.return_to_menu()
	await scene_changed
	await _frames(10)
	var data: Dictionary = _summary(folder)
	var stunts: Dictionary = data.get("stunts", {})
	_check(data.get("status") == "menu" and int(stunts.get("sequences", -1)) == _results.size() and int(stunts.get("points", -1)) == points, "resumo válido: sequências e pontos conferem")
	_check(int(stunts.get("roll_rotations", -1)) == rolls and int(stunts.get("rollover_sequences", -1)) == rolling, "rolos (%d) e sequências com rolo (%d) separados" % [rolls, rolling])
	var recorded: Dictionary = stunts.get("landings", {})
	_check(endings.keys().all(func(key: String) -> bool: return int(recorded.get(key, -1)) == endings[key]), "tipos de pouso conferem: %s" % str(endings))
	_check(data.get("data_issues") == {}, "nenhum dado dos produtores foi recusado: %s" % str(data.get("data_issues")))


func _check_disabled() -> void:
	Settings.set_enabled(false)
	var count: int = _sessions().size()
	await _open()
	await _launch(7.0, 4.0, Vector3.BACK, 0.5)
	_check(await _wait_result(1) and _results.back().landing_type == Monitor.LandingType.ROLLOVER, "desligada: a façanha acontece igual")
	await _frames(20)
	_check(not probe.recording and _sessions().size() == count and scene.get_node("StuntRewards/Reward").visible, "desligada: nada gravado e o HUD mostra")
	_check(await _drives_on(), "desligada: a van continua dirigindo")
	Settings.set_enabled(true)


func _check_bad_data() -> void:
	# Preferência com tipo errado, resumo antigo corrompido e um com tipo estranho.
	var config := ConfigFile.new()
	config.load(Settings.PATH)
	config.set_value(Settings.SECTION, Settings.KEY, "sim")
	config.save(Settings.PATH)
	_check(not Settings.is_enabled(), "preferência de tipo errado vale como desligada, sem erro")
	Settings.set_enabled(true)
	_write(ROOT.path_join("sessions/20000101-000001_cortado/session.json"), "{\"status\": \"incompl")
	_write(ROOT.path_join("sessions/20000101-000002_numero/session.json"), "{\"status\": 3}")
	_write(ROOT.path_join(Log.CSV), "coluna_antiga\nvalor\n")
	await _open()
	_check(probe.recording, "resumos antigos estragados não impedem a gravação")
	var folder: String = probe.log_files.folder
	# Produtores com dados fora do contrato.
	probe._on_stunt({"points": "muitos", "landing_type": "rollover", "roll_rotations": null})
	probe._on_stunt("nem um dicionário")
	probe._on_tree("x", null)
	probe._on_mission("stage_done", {"stage": 7})
	probe._on_mission("tow_release", {})
	probe._on_mission("pump_done", {"seconds": "dois"})
	probe._on_mission("path_clear", {})
	probe._on_mission("hint", {"id": 3.5})
	probe._on_mission("zone_exit", {})
	probe._on_mission("interaction_interrupted", {"reason": 1})
	await _frames(30)
	_check(probe.recording and _events("data_issue").size() >= 5, "dado inválido é ignorado e anotado (%d campos)" % _events("data_issue").size())
	# Objeto solto que some da cena enquanto é vigiado.
	var entries: Array = probe._props
	if not entries.is_empty():
		(entries[0].body as Node).free()
		await _frames(60)
		_check(probe.recording, "objeto removido da cena não derruba a sonda")
	# Eventos reais de árvore e missão, com os sinais dos próprios produtores.
	var heard: int = 0
	var trees: int = probe.summary.stunts.trees_broken
	var logged: int = _events("tree_broken").size()
	for source: Node in scene.find_children("*", "Node3D", true, false):
		if source.has_signal("tree_broken") and source.tree_broken.is_connected(probe._on_tree):
			source.tree_broken.emit(0, 9.0)
			heard += 1
			break
	await _frames(5)
	_check(heard == 1 and _events("tree_broken").size() == logged + 1 and probe.summary.stunts.trees_broken == trees + 1,
		"árvore derrubada pelo sinal real é gravada")
	scene.get_node("PauseMenu").open()
	await _frames(5)
	scene.get_node("PauseMenu").restart_session()
	await scene_changed
	await _frames(30)
	var data: Dictionary = _summary(folder)
	_check(data.get("status") == "restarted" and not (data.get("data_issues", {}) as Dictionary).is_empty(), "o resumo fecha válido e lista os campos recusados")
	var csv: PackedStringArray = FileAccess.get_file_as_string(ROOT.path_join(Log.CSV)).strip_edges().split("\n")
	_check(csv[0].begins_with("schema,") and csv[1].split(",").size() == csv[0].split(",").size(), "CSV de formato antigo é guardado à parte, sem desalinhar")


func _check_storage() -> void:
	print("        (os três avisos e o erro de pasta a seguir são provocados de propósito)")
	await _open()
	_check(probe.recording, "nova sessão para os ensaios de disco")
	# Gravação que passa a falhar no meio da partida.
	probe.log_files.folder = "user://telemetry_integracao_sumiu/pasta"
	for i in 4:
		probe._summary_left = 0.0
		await process_frame
		await process_frame
	_check(not probe.recording, "sem conseguir gravar, o registro para sozinho")
	_check(await _drives_on() and controller.state == State.RUNNING, "e a partida continua")
	# Erro interno na própria sonda: desliga em vez de repetir a cada quadro.
	await _open()
	var folder: String = probe.log_files.folder
	probe._errors._log_error("_sample", "res://scripts/telemetry/playtest_probe.gd", 1, "falha simulada", "", false, Logger.ERROR_TYPE_SCRIPT, [] as Array[ScriptBacktrace])
	await process_frame
	await process_frame
	_check(not probe.recording and _summary(folder).get("status") == "telemetry_error", "um erro interno desliga o registro e marca a sessão")
	_check(await _drives_on(), "a partida continua depois do erro interno")
	# Pasta impossível de criar desde o começo.
	var blocked: String = "user://telemetry_integracao_bloqueio"
	_write(blocked, "isto é um arquivo")
	Probe.test_root = blocked
	await _open()
	_check(not probe.recording and await _drives_on(), "sem onde gravar, a partida roda sem registro")
	await _launch(6.5, 6.0, Vector3.ZERO, 0.0)
	_check(await _wait_result(1), "e as façanhas seguem contando")
	Probe.test_root = ROOT
	DirAccess.remove_absolute(blocked)
