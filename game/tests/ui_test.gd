extends SceneTree
## Teste focal da interface (WP-06), sem frameworks:
##   godot --headless --path game --script res://tests/ui_test.gd
## Contadores de estatística, tela de resultados com dados controlados, marcador de destino e
## navegação por controle e teclado. Conferir também o log por ERROR e WARNING.

const SessionStats := preload("res://scripts/session_stats.gd")
const Marker := preload("res://scripts/ui/objective_marker.gd")
const Results := preload("res://scripts/plantao_results.gd")
const InputDevice := preload("res://scripts/ui/input_device.gd")
const LoadingScreen := preload("res://scripts/ui/loading_screen.gd")
const State := preload("res://scripts/session_controller.gd").State

const SETTINGS := "user://settings.cfg"
const MENU := "res://scenes/main_menu.tscn"
const PLANTAO := "res://scenes/serra_plantao.tscn"
const STEP: float = 1.0 / 60.0

## Van de mentira: só o que o coletor lê.
const VAN_STUB := """extends RigidBody3D
const WHEEL_RADIUS := 0.45
var in_water := false
var in_mud := false
var turbo_active := false
"""

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	_failures += 0 if condition else 1
	print("[ok]    " if condition else "[FALHA] ", message)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _frames(count: int) -> void:
	for i in count:
		await process_frame


# Espera por condição com prazo em segundos: com janela, o preparo e as telas levam tempo de relógio.
func _until(predicate: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await process_frame
	return predicate.call()


func _run() -> void:
	print("== Interface (Godot %s) ==" % Engine.get_version_info().string)
	# O teste mexe nos volumes: as preferências de quem roda voltam no fim.
	var saved: PackedByteArray = FileAccess.get_file_as_bytes(SETTINGS)
	await _check_stats()
	_check_marker()
	await _check_results()
	await _check_navigation()
	await _check_session_wiring()
	preload("res://audio/ui_audio.gd").silence_all(self)
	await _wait(0.4)
	if saved.is_empty():
		DirAccess.remove_absolute(SETTINGS)
	else:
		var file := FileAccess.open(SETTINGS, FileAccess.WRITE)
		file.store_buffer(saved)
		file.close()
	print("Interface: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


# ------------------------------------------------------------------ contadores
func _make_van() -> RigidBody3D:
	var script := GDScript.new()
	script.source_code = VAN_STUB
	script.reload()
	var van: RigidBody3D = script.new()
	van.freeze = true
	root.add_child(van)
	return van


# Anda em linha reta pelo tempo pedido, como a física faria.
func _drive(stats: RefCounted, van: RigidBody3D, seconds: float, speed: float, resetting: bool = false) -> void:
	for i in roundi(seconds / STEP):
		van.position.x += speed * STEP
		van.linear_velocity = Vector3(speed, 0.0, 0.0)
		stats.sample_motion(van, STEP, resetting)


func _check_stats() -> void:
	var van := _make_van()
	await _frames(2)
	var stats := SessionStats.new()
	stats.start(van, 0, 0)
	_drive(stats, van, 2.0, 20.0)
	var data: Dictionary = stats.get_snapshot()
	_check(absf(data.distance - 40.0) < 0.5 and absf(data.max_speed - 72.0) < 0.5, "distância e velocidade máxima (%.1f m, %.1f km/h)" % [data.distance, data.max_speed])
	# Teleporte: nada conta.
	van.position.x += 500.0
	van.linear_velocity = Vector3(90.0, 0.0, 0.0)
	van.in_water = true
	stats.sample_motion(van, STEP, false)
	data = stats.get_snapshot()
	_check(data.distance < 41.0 and data.max_speed < 73.0 and data.water_entries == 0, "teleporte não infla nada")
	van.in_water = false
	_drive(stats, van, 3.0, 10.0)
	van.in_water = true
	_drive(stats, van, 1.0, 5.0)
	van.in_water = false
	_drive(stats, van, 0.5, 5.0)
	van.in_water = true
	_drive(stats, van, 1.0, 5.0)
	data = stats.get_snapshot()
	_check(data.water_entries == 1, "beira da água oscilando vale uma entrada (%d)" % data.water_entries)
	van.in_water = false
	_drive(stats, van, 2.0, 8.0)
	van.in_water = true
	_drive(stats, van, 1.0, 8.0)
	data = stats.get_snapshot()
	_check(data.water_entries == 2 and absf(data.water_time - 3.0) < 0.1, "segunda entrada e tempo na água (%.2f s)" % data.water_time)
	van.in_water = false
	# Um pedido de reposicionamento que dura dois passos conta uma vez.
	_drive(stats, van, 2.0 * STEP, 0.0, true)
	van.in_water = true
	_drive(stats, van, 0.8, 0.0)
	data = stats.get_snapshot()
	_check(data.recoveries == 1 and data.water_entries == 2, "um resgate; reaparecer na água não é mergulho")
	van.in_water = false
	_drive(stats, van, 2.0, 6.0)
	_drive(stats, van, STEP, 0.0, true)
	_drive(stats, van, 1.5, 6.0)
	van.in_mud = true
	van.turbo_active = true
	_drive(stats, van, 2.0, 12.0)
	data = stats.get_snapshot()
	_check(data.recoveries == 2 and absf(data.mud_time - 2.0) < 0.1 and absf(data.turbo_time - 2.0) < 0.1, "segundo resgate, lama e turbo")
	stats.record_tree(1, 4)
	stats.record_tree(1, 4)
	stats.record_tree(1, 5)
	stats.record_tree(2, 4)
	_check(stats.get_snapshot().trees_broken == 3, "árvore repetida não conta de novo")
	var stunt := {"session_stars": 2, "session_points": 900, "points": 900, "feats": 3, "jumps": 1, "longest_jump": 20.0, "longest_air_time": 1.1,
		"air_time": 1.1, "pitch_rotations": 0, "roll_rotations": 2, "spin_rotations": 0, "rotations": 2, "landing": 0}
	stats.record_stunt(stunt)
	stats.record_stunt(stunt)
	var small: Dictionary = stunt.duplicate()
	small.merge({"session_stars": 3, "session_points": 1100, "points": 200, "feats": 1}, true)
	stats.record_stunt(small)
	data = stats.get_snapshot()
	_check(data.sequences == 2 and data.points == 1100 and data.roll_rotations == 4, "façanha repetida ignorada")
	_check(data.best_sequence_points == 900 and data.best_sequence_feats == 3 and data.best_combo == 3, "melhor sequência guardada")
	stats.finish(30.0)
	var final: Dictionary = stats.get_snapshot()
	_drive(stats, van, 1.0, 30.0, true)
	stats.record_tree(9, 9)
	_check(stats.get_snapshot() == final and final.is_read_only(), "depois do fim nada muda")
	var fresh: Dictionary = SessionStats.new().get_snapshot()
	_check(fresh.recoveries == 0 and fresh.trees_broken == 0 and fresh.max_speed == 0.0 and fresh.water_entries == 0, "nova sessão começa zerada")
	van.queue_free()


# ------------------------------------------------------------------ marcador
func _check_marker() -> void:
	var screen := Vector2(1920, 1080)
	var seen: Array = Marker.locate(Vector3(1, 0, -10), Vector2(1100, 500), screen)
	_check(seen[0] == Vector2(1100, 500) and seen[1] == Vector2.ZERO, "destino à vista fica no lugar real")
	var right: Array = Marker.locate(Vector3(30, 0, -2), Vector2(4000, 540), screen)
	_check(right[1].x > 0.95 and is_equal_approx(right[0].x, screen.x - Marker.MARGIN.x), "à direita encosta na borda direita")
	var left: Array = Marker.locate(Vector3(-30, 0, -2), Vector2(-4000, 540), screen)
	_check(left[1].x < -0.95 and is_equal_approx(left[0].x, Marker.MARGIN.x), "à esquerda encosta na borda esquerda")
	var behind: Array = Marker.locate(Vector3(0, 0, 40), Vector2.ZERO, screen)
	_check(behind[1].y > 0.99 and is_equal_approx(behind[0].y, screen.y - Marker.MARGIN.y), "atrás aparece embaixo")
	var back_right: Array = Marker.locate(Vector3(8, 2, 20), Vector2.ZERO, screen)
	var back_left: Array = Marker.locate(Vector3(-8, 2, 20), Vector2.ZERO, screen)
	_check(back_right[0].x > screen.x * 0.5 and back_left[0].x < screen.x * 0.5 and back_right[1].y > 0.0, "atrás não inverte os lados")
	# Passando de lado para trás, o losango anda sem saltos.
	var biggest: float = 0.0
	var last := Vector2.ZERO
	for degrees in range(60, 301):
		var angle: float = deg_to_rad(degrees)
		var local := Vector3(sin(angle), 0.0, -cos(angle)) * 50.0
		var projected := Vector2(960.0 + 935.0 * local.x / maxf(-local.z, 0.1), 540.0)
		var found: Array = Marker.locate(local, projected, screen)
		if degrees > 60:
			biggest = maxf(biggest, (found[0] as Vector2).distance_to(last))
		last = found[0]
	_check(biggest < 120.0, "volta por trás é contínua (maior passo %.0f px por grau)" % biggest)


# ------------------------------------------------------------------ resultados
func _sample(kind: String) -> Dictionary:
	var data := {"elapsed_time": 245.0, "distance": 2080.0, "jumps": 0, "longest_jump": 0.0, "longest_air_time": 0.0, "pitch_rotations": 0,
		"roll_rotations": 0, "spin_rotations": 0, "rotations": 0, "best_combo": 0, "brutal_landings": 0, "rollovers": 0, "trees_broken": 0,
		"points": 0, "props_hit": 0, "max_speed": 0.0, "water_entries": 0, "water_time": 0.0, "mud_time": 0.0, "turbo_time": 0.0,
		"recoveries": 0, "best_sequence_points": 0, "best_sequence_feats": 0}
	if kind == "algumas":
		data.merge({"jumps": 2, "longest_jump": 14.0, "points": 640, "trees_broken": 3, "max_speed": 88.0, "best_sequence_points": 420, "best_sequence_feats": 2, "best_combo": 2}, true)
	elif kind == "muitas":
		data.merge({"total_points": 128450, "jumps": 37, "longest_jump": 110.6, "longest_air_time": 6.8, "best_combo": 11, "points": 128450, "trees_broken": 143, "max_speed": 188.0,
			"roll_rotations": 14, "pitch_rotations": 6, "spin_rotations": 9, "rotations": 29, "water_entries": 7, "water_time": 94.0, "mud_time": 21.0,
			"turbo_time": 163.0, "recoveries": 5, "rollovers": 6, "brutal_landings": 12, "props_hit": 3, "best_sequence_points": 18420, "best_sequence_feats": 11}, true)
	return data


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _pad(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.device = 0
	Input.parse_input_event(event)


func _tap_key(code: Key) -> void:
	_key(code, true)
	await _frames(2)
	_key(code, false)
	await _frames(4)


func _tap_pad(button: JoyButton) -> void:
	_pad(button, true)
	await _frames(2)
	_pad(button, false)
	await _frames(4)


func _check_results() -> void:
	change_scene_to_file(MENU)
	await scene_changed
	var results := Results.new()
	root.add_child(results)
	var asked: Array[String] = []
	results.restart_requested.connect(func() -> void: asked.append("restart"))
	results.menu_requested.connect(func() -> void: asked.append("menu"))
	# Partida sem façanhas: nada zerado na tela.
	results.present(_sample("nenhuma"))
	results.show_all()
	await _frames(3)
	_check(results.get_card_keys().is_empty() and not results.has_entry("points") and not results.has_entry("best_sequence_points"), "sem façanhas: só tempo e distância")
	_check(results.get_value_text("elapsed_time") == "4 min 05 s" and results.get_value_text("distance") == "2,08 km", "formatos de tempo e distância")
	_check(results.get_remarks() == ["Nenhum arranhão. Quase suspeito."], "comentário da partida tranquila")
	results.present(_sample("algumas"))
	results.show_all()
	_check(results.get_card_keys() == ["max_speed", "jumps", "longest_jump", "best_combo", "points", "trees_broken"], "só o que aconteceu: %s" % str(results.get_card_keys()))
	_check(results.get_value_text("best_sequence_points") == "+420" and results.get_remarks().is_empty(), "destaque sem comentário forçado")
	var many: Dictionary = _sample("muitas")
	results.present(many)
	_check(not results.is_revealed() and results._restart.disabled and results.get_value_text("total_points") == "0", "contagem começa do zero, botões desligados")
	await _wait(2.8)
	var partial: String = results.get_value_text("total_points")
	_check(partial != "0" and partial != "128.450" and not results.is_revealed(), "número subindo (%s)" % partial)
	await _wait(7.0)
	_check(not results.is_revealed() and results.get_value_text("points") != "128.450", "aos 10 s as estatísticas ainda estão entrando")
	_check(results.credits.running, "e os créditos já sobem")
	await _wait(8.5)
	_check(results.is_revealed() and results.get_value_text("points") == "128.450" and results.get_value_text("best_sequence_points") == "+18.420", "valores finais com milhar")
	_check(results.get_card_keys().size() == 17 and results.get_remarks().size() == 2, "muitas façanhas: %d estatísticas, %d comentários" % [results.get_card_keys().size(), results.get_remarks().size()])
	_check(not results._restart.disabled and results._restart.has_focus() and asked.is_empty(), "fim natural: foco em Jogar novamente")
	# Pular com cada tipo de botão não aciona o menu.
	for skip: String in ["espaço", "enter", "A"]:
		results.present(many)
		await _wait(0.4)
		if skip == "A":
			_pad(JOY_BUTTON_A, true)
		else:
			_key(KEY_SPACE if skip == "espaço" else KEY_ENTER, true)
		await _frames(3)
		var quiet: bool = not results._tick.playing and not results._stamp.playing and not results._finale.playing
		_check(results.is_revealed() and results.get_value_text("points") == "128.450" and results._restart.disabled and quiet, "pular com %s mostra tudo e cala a contagem" % skip)
		if skip == "A":
			_pad(JOY_BUTTON_A, false)
		else:
			_key(KEY_SPACE if skip == "espaço" else KEY_ENTER, false)
		await _frames(4)
		_check(asked.is_empty() and not results._restart.disabled and results._restart.has_focus(), "soltar %s libera os botões sem acioná-los" % skip)
	await _wait(0.5)
	_check(not results._tick.playing and not results._finale.playing, "nenhum som atrasado depois de pular")
	await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
	_check(results._menu.has_focus(), "direcional alterna os botões")
	await _tap_pad(JOY_BUTTON_A)
	_check(asked == ["menu"] and not results.visible, "A confirma Menu principal uma vez")
	results.present(many)
	results.show_all()
	await _frames(3)
	await _tap_key(KEY_ENTER)
	_check(asked == ["menu", "restart"], "Enter confirma Jogar novamente uma vez")
	results.queue_free()


# ------------------------------------------------------------------ navegação
func _focused() -> String:
	var owner: Control = root.gui_get_focus_owner()
	return (owner as Button).text if owner is Button else (owner.get_class() if owner != null else "")


func _check_navigation() -> void:
	change_scene_to_file(MENU)
	await scene_changed
	await _frames(10)
	_check(_focused() == "Jogar", "menu abre em Jogar")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_check(_focused() == "Controles" and InputDevice.gamepad, "direcional desce e o controle é reconhecido")
	await _tap_pad(JOY_BUTTON_A)
	_check(_focused() == "Voltar", "A abre Controles")
	await _tap_pad(JOY_BUTTON_B)
	_check(_focused() == "Controles", "B volta para a opção de origem")
	await _tap_key(KEY_DOWN)
	_check(_focused() == "Exibição" and not InputDevice.gamepad, "seta desce e o teclado é reconhecido")
	await _tap_key(KEY_DOWN)
	_check(_focused() == "Áudio", "Áudio vem depois de Exibição")
	await _tap_key(KEY_ENTER)
	var slider := root.gui_get_focus_owner() as HSlider
	_check(slider != null, "Áudio abre no primeiro volume")
	if slider != null:
		var before: float = slider.value
		await _tap_pad(JOY_BUTTON_DPAD_LEFT)
		await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
		_check(is_equal_approx(slider.value, before), "direcional ajusta o volume")
		for i in 5:
			await _tap_pad(JOY_BUTTON_DPAD_DOWN)
		_check(_focused() == "Voltar", "direcional chega a Voltar")
	await _tap_key(KEY_ESCAPE)
	_check(_focused() == "Áudio", "ESC fecha a página")
	for i in 3:
		await _tap_pad(JOY_BUTTON_DPAD_UP)
	_check(_focused() == "Jogar", "sobe até Jogar")
	await _tap_pad(JOY_BUTTON_A)
	_check(LoadingScreen.is_active(), "A em Jogar começa a carregar")


# O menu leva à missão; aqui se confere se o resultado recebe os eventos reais, uma vez só.
func _check_session_wiring() -> void:
	# O preparo e a apresentação da van levam alguns segundos antes de liberar.
	var released := func() -> bool:
		if current_scene == null or current_scene.name != "SerraPlantao" or LoadingScreen.is_covering():
			return false
		return current_scene.get_node("SessionController").state == State.RUNNING
	var ready: bool = await _until(released, 60.0)
	_check(ready, "só com o controle: menu até a missão liberada")
	if not ready:
		return
	await _frames(20)
	var scene: Node = current_scene
	var controller: Node = scene.get_node("SessionController")
	await _tap_pad(JOY_BUTTON_START)
	var pause: Node = scene.get_node("PauseMenu")
	_check(pause.is_open() and paused and _focused() == "Continuar", "Start pausa com foco em Continuar")
	_check(not scene.get_node("DrivingHUD").visible and not scene.get_node("ObjectiveUI").visible, "HUD sai de cena na pausa")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_pad(JOY_BUTTON_A)
	_check(_focused() == "Voltar" and pause.is_open(), "Controles dentro da pausa")
	await _tap_pad(JOY_BUTTON_B)
	await _tap_pad(JOY_BUTTON_B)
	_check(not pause.is_open() and not paused and scene.get_node("DrivingHUD").visible and scene.get_node("ObjectiveUI").visible, "B volta ao jogo e o HUD reaparece")
	var nature: Node = null
	for node: Node in scene.find_children("*", "Node3D", true, false):
		if node.has_signal("tree_broken"):
			nature = node
	_check(nature != null, "há árvores quebráveis na missão")
	if nature != null:
		for index: int in [3, 3, 7]:
			nature.tree_broken.emit(index, 12.0)
		_check(controller.get_results().trees_broken == 2, "árvores derrubadas chegam ao resultado sem repetição")
	var monitor: Node = scene.get_node("StuntRewards/StuntMonitor")
	var stunt := {"session_stars": 3, "session_points": 1500, "points": 1500, "feats": 4, "jumps": 2, "longest_jump": 33.0, "longest_air_time": 2.0,
		"air_time": 3.0, "pitch_rotations": 1, "roll_rotations": 1, "spin_rotations": 0, "rotations": 2, "landing": 0, "landing_type": 0, "stars": 3,
		"recovery_bonus": 250, "distance": 40.0, "multiplier": 2.5}
	monitor.stunt_landed.emit(stunt)
	var data: Dictionary = controller.get_results()
	_check(data.points == 1500 and data.longest_jump == 33.0 and data.best_sequence_points == 1500, "façanha do monitor chega ao resultado")
	for id: String in ["gerador", "energia", "patio", "captacao"]:
		scene.get_node("Plantao").points[id]._complete_repair()
		await _frames(3)
	# A captação tem um segundo passo (pressurizar a linha).
	scene.get_node("Plantao").points.captacao.finish()
	var finale: Node = scene.get_node("Plantao").finale
	await _until(func() -> bool: return finale.playing, 20.0)
	await _wait(0.8)
	finale.skip()
	var results: Node = scene.get_node("SessionResults")
	await _until(func() -> bool: return results.visible, 30.0)
	_check(results.visible and results.has_entry("points") and results.get_card_keys().has("trees_broken"), "relatório com os dados da partida")
	await _tap_pad(JOY_BUTTON_A)
	await _frames(3)
	_check(results.is_revealed() and not results._restart.disabled, "A pula a apresentação")
	await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
	await _tap_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return current_scene != null and current_scene.name == "MainMenu", 20.0)
	await _frames(10)
	_check(current_scene != null and current_scene.name == "MainMenu" and _focused() == "Jogar", "volta ao menu só com o controle")
