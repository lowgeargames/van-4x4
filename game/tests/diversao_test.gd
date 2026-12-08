extends SceneTree
## Turbo no ar, rampas e objetos destrutíveis (WP-08A), com os produtores reais, sem frameworks:
##   godot --headless --path game --script res://tests/diversao_test.gd
## A van voa e quebra caixas de verdade na Serra; confere turbo, saltos, pontuação, tela de resultado
## e telemetria (ligada e desligada). Qualquer erro de script conta como falha.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const State := preload("res://scripts/session_controller.gd").State
const Probe := preload("res://scripts/telemetry/playtest_probe.gd")
const Settings := preload("res://scripts/telemetry/playtest_settings.gd")
const ROOT := "user://telemetry_diversao"
const ACTIONS: Array[String] = ["accelerate", "reverse", "steer_left", "steer_right", "reset_vehicle", "turbo", "handbrake"]


## Junta todo erro do motor ou de script: um teste que só confere condições não os veria.
class Errors extends Logger:
	var lines: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			lines.append("%s:%d %s" % [file, line, rationale if not rationale.is_empty() else code])


var _failures: Array[String] = []
var _errors := Errors.new()
var _broken: Array = []
var _hits: Array = []
var _jumps: Array = []
var _headings: Dictionary = {}
var _settings_before: PackedByteArray
var _had_settings: bool = false
var scene: Node3D
var van: RigidBody3D
var controller: Node
var play: Node
var probe: Node
var limits: Node
## Ponto aberto do pátio industrial para as manobras.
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


func _open() -> void:
	change_scene_to_file(PLANTAO)
	await scene_changed
	scene = current_scene
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	play = scene.get_node("Playground")
	probe = scene.get_node("Telemetria")
	limits = scene.get_node("MapLimits")
	_broken.clear()
	_hits.clear()
	_jumps.clear()
	play.destroyed.connect(func(id: int, _category: String, _speed: float, airborne: bool) -> void: _broken.append([id, airborne]))
	play.ramp_jumped.connect(func(id: String, _speed: float, turbo: bool) -> void: _jumps.append(["salto", id, turbo]))
	play.ramp_landed.connect(func(id: String, air: float, _distance: float, upright: bool) -> void: _jumps.append(["pouso", id, air, upright]))
	scene.get_node("PropImpactTracker").prop_hit.connect(func(id: int, category: String, _speed: float) -> void: _hits.append([id, category]))
	await _until(func() -> bool: return controller.state == State.RUNNING, 12.0)
	await _frames(30)
	field = scene.get_node("Plantao").bay.global_position + Vector3(5.0, 0.55, 8.0)


func _place(at: Vector3, forward: Vector3, velocity: Vector3 = Vector3.ZERO, settle: int = 50) -> void:
	_release()
	van.freeze = true
	van.global_transform = Transform3D(Basis.looking_at(forward), at)
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await _frames(2)
	van.freeze = false
	van.linear_velocity = velocity
	await _frames(settle)
	van.turbo_energy = van.turbo_energy_max


# Alto no ar, de nariz para o oeste (ou para onde "forward" mandar).
func _in_air(velocity: Vector3 = Vector3.ZERO, forward: Vector3 = Vector3.LEFT, up: Vector3 = Vector3.UP) -> void:
	_release()
	van.freeze = true
	van.global_transform = Transform3D(Basis.looking_at(forward, up), field + Vector3.UP * 80.0)
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await _frames(2)
	van.freeze = false
	van.linear_velocity = velocity
	# Passa a carência do reposicionamento na sonda e nas estatísticas.
	await _frames(70)
	van.turbo_energy = van.turbo_energy_max


# Dirige em linha para "aim" mantendo a velocidade; devolve o que aconteceu no caminho.
func _drive(aim: Vector3, forward: Vector3, back: float, speed: float, seconds: float, turbo: bool) -> Dictionary:
	var start: Vector3 = aim - forward * back
	start.y = limits.ground_height(start.x, start.z) + 0.75
	await _place(start, forward, forward * speed * 0.8, 20)
	var right: Vector3 = forward.cross(Vector3.UP)
	var starts: int = 0
	var was: bool = false
	var boosted_air: float = 0.0
	var low: float = 1.0
	var landed: bool = false
	for i in int(seconds * 60.0):
		var offset: Vector3 = van.global_position - aim
		var along: float = offset.dot(forward)
		var steer: float = clampf(-(offset.dot(right) * 0.35 + (-van.global_basis.z).dot(right) * 3.0), -1.0, 1.0) if along < 0.0 else 0.0
		Input.action_press("steer_right", maxf(steer, 0.0))
		Input.action_press("steer_left", maxf(-steer, 0.0))
		if turbo or van.linear_velocity.length() < speed:
			Input.action_press("accelerate")
		else:
			Input.action_release("accelerate")
		if turbo:
			Input.action_press("turbo")
			van.turbo_energy = van.turbo_energy_max
		await physics_frame
		# Acionamentos contam até o primeiro pouso: o salto da rampona é longo e o resto do trajeto não importa.
		if van.turbo_active and not was and not landed:
			starts += 1
		landed = landed or (boosted_air > 0.5 and van.ground_contacts >= 2)
		was = van.turbo_active
		if van.turbo_airborne:
			boosted_air += 1.0 / 60.0
		low = minf(low, van.global_basis.y.y)
	_release()
	return {"turbo_starts": starts, "air_s": boosted_air, "up": van.global_basis.y.y, "low": low}


func _set_heading(index: int) -> Vector3:
	var entry: Dictionary = play.sets[index]
	if not _headings.has(index):
		var forward: Vector3 = -(entry.items[0] as Node3D).global_basis.z
		forward.y = 0.0
		_headings[index] = forward.normalized()
	return _headings[index]


func _events(kind: String) -> Array:
	probe.log_files.flush()
	var found: Array = []
	for line: String in FileAccess.get_file_as_string(probe.log_files.folder.path_join("events.jsonl")).split("\n", false):
		var record: Variant = JSON.parse_string(line)
		if record is Dictionary and record.get("type") == kind:
			found.append(record)
	return found


func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	for folder: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(folder))
	DirAccess.remove_absolute(path)


func _sessions() -> int:
	return DirAccess.get_directories_at(ROOT.path_join("sessions")).size()


# ---------------------------------------------------------------- turbo
func _check_turbo() -> void:
	await _place(field, Vector3.LEFT)
	Input.action_press("turbo")
	await _frames(10)
	_check(not van.turbo_active, "no chão e sem acelerar, o turbo não liga (regra de antes)")
	Input.action_press("accelerate")
	await _frames(20)
	_check(van.turbo_active and not van.turbo_airborne, "no chão, acelerando, liga como antes")
	_release()

	await _in_air()
	var flat_before: float = van.linear_velocity.dot(Vector3.LEFT)
	var energy: float = van.turbo_energy
	Input.action_press("turbo")
	await _frames(30)
	var gained: float = van.linear_velocity.dot(Vector3.LEFT) - flat_before
	_check(van.turbo_active and van.turbo_airborne, "ativa no ar, só com o botão do turbo")
	_check(gained > 2.0 and gained < 6.0, "empurra de verdade no ar: %.1f m/s em meio segundo" % gained)
	_check(van.turbo_energy < energy - 0.2, "gasta carga no ar (%.2f -> %.2f)" % [energy, van.turbo_energy])
	var held := van.global_position
	var held_energy: float = van.turbo_energy
	paused = true
	await _frames(30)
	_check(van.global_position == held and van.turbo_energy == held_energy, "pausado, não empurra nem gasta")
	paused = false
	await _frames(5)
	Input.action_release("turbo")
	await _frames(5)
	_check(not van.turbo_active and not van.turbo_airborne, "soltar o botão desliga")

	await _in_air(Vector3.LEFT * (van.turbo_max_speed + 4.0))
	Input.action_press("turbo")
	var fast: float = van.linear_velocity.dot(Vector3.LEFT)
	await _frames(30)
	_check(van.linear_velocity.dot(Vector3.LEFT) <= fast + 0.1, "acima da velocidade do turbo, não acelera mais")
	await _in_air(Vector3.ZERO, Vector3.UP, Vector3.BACK)
	Input.action_press("turbo")
	var rising: float = van.linear_velocity.y
	await _frames(30)
	_check(van.linear_velocity.y < rising and van.angular_velocity.length() < 1.0, "de nariz para cima não escala o céu nem dispara a girar")

	await _in_air()
	van.turbo_energy = 0.15
	Input.action_press("turbo")
	await _frames(40)
	_check(not van.turbo_active and van.turbo_energy <= 0.01 + van.turbo_energy_max * 0.2, "carga vazia desliga no ar")

	await _in_air()
	van.drive_locked = true
	Input.action_press("turbo")
	await _frames(20)
	_check(not van.turbo_active, "travada na bomba, o turbo não liga")
	van.drive_locked = false
	van.set_player_input_enabled(false)
	await _frames(10)
	_check(not van.turbo_active, "sem comando (apresentação), o turbo não liga")
	van.set_player_input_enabled(true)

	await _in_air()
	Input.action_press("turbo")
	await _frames(20)
	Input.action_press("reset_vehicle")
	await _frames(3)
	Input.action_release("reset_vehicle")
	_check(not van.turbo_airborne, "R corta o turbo no ar")
	await _frames(90)

	# Salto de rampa com o turbo já ligado: uma única ativação do chão ao pouso.
	var ramp: Dictionary = play.ramps[0]
	_jumps.clear()
	var run: Dictionary = await _drive(ramp.lip, ramp.forward, ramp.length + 30.0, 24.0, 8.5, true)
	_check(run.turbo_starts == 1, "um só acionamento do chão ao ar e de volta (%d)" % run.turbo_starts)
	_check(run.air_s > 0.6, "turbo ligado %.2f s no ar" % run.air_s)
	_check(run.up > 0.8, "pousa de pé com o turbo ligado (%.2f)" % run.up)
	_check(_jumps.size() >= 2 and _jumps[0][0] == "salto" and _jumps[0][2] == true and _jumps[1][3] == true, "a rampa avisa o salto e o pouso: %s" % str(_jumps))


# ---------------------------------------------------------------- destruição, pontos e registro
func _check_play() -> void:
	var total: int = 0
	for entry: Dictionary in play.sets:
		total += entry.items.size()
	_check(play.ramps.size() == 2 and play.sets.size() == 62 and total == 378, "2 ramponas e 62 composições (%d peças)" % total)
	var before: Dictionary = controller.get_results()
	_broken.clear()
	await _drive(play.sets[8].center, _set_heading(8), 18.0, 15.0, 3.0, false)
	var after: Dictionary = controller.get_results()
	var broke: int = _broken.size()
	_check(broke >= 4 and after.crates_destroyed - before.crates_destroyed == broke, "caixas quebradas entram no resultado (%d)" % broke)
	_check(after.best_destruction_chain >= 3, "sequência de destruição contada (%d)" % after.best_destruction_chain)
	_check(after.prop_points - before.prop_points >= broke * 25 and after.total_points >= after.points + after.prop_points,
		"pontos de bagunça somados uma vez (%d)" % (after.prop_points - before.prop_points))
	var points: int = after.prop_points
	controller._on_object_destroyed(_broken[0][0], "crate", 12.0, false)
	_check(controller.get_results().prop_points == points, "o mesmo objeto não pontua de novo")

	_hits.clear()
	await _drive(play.sets[9].center, _set_heading(9), 18.0, 13.0, 3.0, false)
	var barrels: int = _hits.filter(func(h: Array) -> bool: return h[1] == "barrel").size()
	_check(barrels >= 1 and controller.get_results().barrels_hit >= barrels, "barris atingidos contados (%d)" % barrels)

	var wall: Dictionary = play.sets[4]
	var forward: Vector3 = _set_heading(4)
	await _place(wall.center - forward * 3.4 + Vector3.UP, forward, Vector3.ZERO, 2)
	_broken.clear()
	Input.action_press("reset_vehicle")
	await physics_frame
	van.linear_velocity = forward * 14.0
	await _frames(14)
	Input.action_release("reset_vehicle")
	_check(_broken.is_empty(), "R junto das caixas não destrói nem pontua")
	await _frames(90)


func _check_recorded() -> void:
	var folder: String = probe.log_files.folder
	# Acionamento no ar, salto de rampa e R logo depois.
	await _in_air()
	Input.action_press("turbo")
	await _frames(40)
	_release()
	var starts: Array = _events("turbo_start")
	_check(not starts.is_empty() and starts.back().get("air") == true, "acionamento no ar gravado como tal")
	var ramp: Dictionary = play.ramps[0]
	await _drive(ramp.lip, ramp.forward, ramp.length + 30.0, 22.0, 8.0, false)
	Input.action_press("reset_vehicle")
	await _frames(3)
	Input.action_release("reset_vehicle")
	await _frames(30)
	var data: Dictionary = probe.summary
	_check(data.driving.turbo_air_s > 0.4 and data.driving.turbo_air_uses >= 1, "tempo de turbo no ar somado (%.2f s)" % data.driving.turbo_air_s)
	var ramp_data: Dictionary = data.playground.ramps.get(ramp.id, {})
	_check(int(ramp_data.get("jumps", 0)) >= 1 and int(ramp_data.get("approaches", 0)) >= 1 and float(ramp_data.get("longest_m", 0.0)) > 3.0,
		"rampa no resumo: %s" % str(ramp_data))
	_check(not _events("ramp_near").is_empty() and not _events("ramp_jump").is_empty() and not _events("ramp_land").is_empty(), "eventos da rampa gravados")
	var resets: Array = _events("reset")
	_check(not resets.is_empty() and resets.back().get("after_ramp") == ramp.id and data.playground.recoveries_after_jump >= 1, "R depois do salto ligado à rampa")
	var results: Dictionary = controller.get_results()
	_check(int(data.playground.destroyed.get("crate", 0)) == results.crates_destroyed, "caixas do registro e do resultado conferem (%d)" % results.crates_destroyed)
	_check(int(data.playground.hits.get("barrel", 0)) == results.barrels_hit, "barris do registro e do resultado conferem (%d)" % results.barrels_hit)
	_check(_events("destroyed").size() == results.crates_destroyed, "um evento por caixa, sem os estilhaços")
	_check(data.data_issues == {}, "nenhum dado dos produtores recusado: %s" % str(data.data_issues))

	probe._on_destroyed("x", 5, "depressa", "sim")
	probe._on_prop_hit(1, null, INF)
	probe._on_ramp_jumped(3, "a", 1)
	probe._on_ramp_landed(null, null, null, null)
	_check(probe.recording and probe.summary.data_issues.size() >= 6, "dado inválido é ignorado e anotado (%d campos)" % probe.summary.data_issues.size())

	controller._finish_session()
	await _until(func() -> bool: return controller.state == State.RESULTS, 10.0)
	await _frames(10)
	var cards: Array = controller._results_ui.get_card_keys()
	_check("crates_destroyed" in cards and "barrels_hit" in cards and "prop_points" in cards and not "props_hit" in cards, "tela de resultado: %s" % str(cards))
	await _frames(20)
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("session.json")))
	_check(stored is Dictionary and stored.get("status") == "completed" and int(stored.get("schema", 0)) == 4
		and int(stored.results.crates_destroyed) == results.crates_destroyed, "resumo gravado com o esquema 4")
	var lines: PackedStringArray = FileAccess.get_file_as_string(ROOT.path_join("sessions.csv")).split("\n", false)
	_check(lines.size() == 2 and lines[0].contains("crates_destroyed") and lines[0].split(",").size() == lines[1].split(",").size(), "CSV com as colunas novas")


func _check_disabled() -> void:
	Settings.set_enabled(false)
	var count: int = _sessions()
	await _open()
	var restored: int = 0
	for entry: Dictionary in play.sets:
		restored += entry.items.size()
	_check(play.destroyed_count == 0 and restored == 378, "nova partida restaura os objetos (%d peças)" % restored)
	_headings.clear()
	await _drive(play.sets[8].center, _set_heading(8), 18.0, 15.0, 3.0, false)
	_check(_broken.size() >= 4 and controller.get_results().crates_destroyed == _broken.size(), "registro desligado: quebra e pontua igual")
	var ramp: Dictionary = play.ramps[0]
	var run: Dictionary = await _drive(ramp.lip, ramp.forward, ramp.length + 30.0, 24.0, 4.0, true)
	_check(run.air_s > 0.4 and not probe.recording and _sessions() == count, "registro desligado: turbo no ar funciona e nada é gravado")
	await _open()
	controller._finish_session()
	await _until(func() -> bool: return controller.state == State.RESULTS, 10.0)
	await _frames(10)
	var cards: Array = controller._results_ui.get_card_keys()
	_check(not "crates_destroyed" in cards and not "barrels_hit" in cards and not "prop_points" in cards, "sem destruição, nenhum cartão zerado: %s" % str(cards))


func _run() -> void:
	print("== Diversão pelo caminho (Godot %s) ==" % Engine.get_version_info().string)
	OS.add_logger(_errors)
	_had_settings = FileAccess.file_exists(Settings.PATH)
	if _had_settings:
		_settings_before = FileAccess.get_file_as_bytes(Settings.PATH)
	Settings.set_enabled(true)
	_wipe(ROOT)
	Probe.test_root = ROOT
	await _open()
	_check(probe.recording, "a sonda grava nesta execução")
	await _check_play()
	await _check_recorded()
	await _open()
	await _check_turbo()
	await _check_disabled()
	Probe.test_root = ""
	paused = false
	_release()
	preload("res://audio/ui_audio.gd").silence_all(self)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	await _frames(10)
	_wipe(ROOT)
	if _had_settings:
		var back := FileAccess.open(Settings.PATH, FileAccess.WRITE)
		back.store_buffer(_settings_before)
		back.close()
	else:
		DirAccess.remove_absolute(Settings.PATH)
	# A música e o ambiente do menu voltam com a cena: calados antes de sair.
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.4).timeout
	_check(_errors.lines.is_empty(), "nenhum erro de execução: %s" % str(_errors.lines.slice(0, 4)))
	OS.remove_logger(_errors)
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)
