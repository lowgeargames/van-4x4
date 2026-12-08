extends SceneTree
## Interface do WP-10, sem frameworks (só mecanismos internos da Godot, nada do teclado do sistema):
##   godot --headless --path game --script res://tests/wp10_ui_test.gd
## Legenda de controles (posição em várias proporções, troca de dispositivo sem piscar, some com o HUD),
## efeitos de recompensa por nível (desligam ao fim, sem crescer nós), composição da recompensa no topo central
## (WP-10.2: posição, sem estatísticas, chamas, raios e descarga) e cartões de resultado de drift.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const State := preload("res://scripts/session_controller.gd").State
const InputDevice := preload("res://scripts/ui/input_device.gd")
const Results := preload("res://scripts/plantao_results.gd")

var _checks: int = 0
var _failures: int = 0
var scene: Node3D
var monitor: Node
var hud: Node
var legend: Control
var reward: Control


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	_failures += 0 if condition else 1
	print("[ok]    " if condition else "[FALHA] ", message)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _run() -> void:
	print("== WP-10: interface (Godot %s) ==" % Engine.get_version_info().string)
	change_scene_to_file(PLANTAO)
	await scene_changed
	scene = current_scene
	var controller: Node = scene.get_node("SessionController")
	for i in 600:
		if controller.state == State.RUNNING:
			break
		await physics_frame
	await _frames(30)
	monitor = scene.get_node("StuntRewards/StuntMonitor")
	hud = scene.find_child("DrivingHUD", true, false)
	legend = hud.get_node("Legend")
	reward = scene.get_node("StuntRewards/Reward")
	await _check_legend()
	await _check_device()
	await _check_fx()
	await _check_composition()
	await _check_results()
	InputDevice.gamepad = false
	preload("res://audio/ui_audio.gd").silence_all(self)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	await _frames(10)
	# A música do menu volta com a cena: calada antes de sair, para não sobrar no encerramento do motor.
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.3).timeout
	print("WP-10 interface: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


# ------------------------------------------------------------------ legenda
func _check_legend() -> void:
	_check(legend.visible and legend.get_child_count() == 1, "a legenda existe dentro do HUD")
	var cells: int = legend.get_child(0).get_child_count()
	_check(cells == 6, "seis comandos na legenda (%d)" % cells)
	var texts := PackedStringArray()
	for cell: Node in legend.get_child(0).get_children():
		for label: Node in cell.find_children("*", "Label", true, false):
			texts.append((label as Label).text)
	_check(texts.has("Turbo") and texts.has("Recuperar") and texts.has("Freio de mão"), "turbo, recuperação e freio de mão presentes (%s)" % ", ".join(texts))
	# Várias proporções: a legenda fica dentro da tela e longe do painel do velocímetro.
	var window: Window = root
	var sizes: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(2560, 1080), Vector2i(1024, 768), Vector2i(1600, 1200)]
	for size: Vector2i in sizes:
		window.size = size
		await _frames(3)
		var view: Rect2 = legend.get_viewport().get_visible_rect()
		var rect: Rect2 = legend.get_global_rect()
		var panel: Control = hud.get_node("Panel")
		var inside: bool = view.grow(1.0).encloses(rect)
		var clear: bool = not rect.intersects(panel.get_global_rect())
		_check(inside and clear and rect.size.x > 100.0, "%dx%d: legenda dentro da tela e sem tocar o velocímetro" % [size.x, size.y])
	window.size = Vector2i(1920, 1080)
	await _frames(3)
	# Some com o HUD.
	hud.visible = false
	_check(not legend.is_visible_in_tree(), "a legenda some junto com o HUD")
	hud.visible = true
	_check(legend.is_visible_in_tree(), "e volta com ele")


# ------------------------------------------------------------------ dispositivo
func _pad_motion(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = 0
	Input.parse_input_event(event)


func _pad_button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.device = 0
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)


func _check_device() -> void:
	InputDevice.gamepad = false
	await _frames(2)
	var base: int = legend.build_count
	# Ruído de analógico não pode trocar o dispositivo nem reconstruir a legenda.
	for i in 30:
		_pad_motion(JOY_AXIS_LEFT_X, 0.2 if i % 2 == 0 else -0.2)
		await _frames(1)
	_check(not InputDevice.gamepad and legend.build_count == base, "ruído de analógico (0,2) não troca nem reconstrói")
	_key(KEY_W)
	await _frames(3)
	_check(legend.build_count == base, "teclado seguido de teclado não reconstrói")
	_pad_button(JOY_BUTTON_A, true)
	await _frames(3)
	_check(InputDevice.gamepad and legend.build_count == base + 1, "um botão do controle troca para o Xbox (uma montagem)")
	for i in 20:
		_pad_motion(JOY_AXIS_LEFT_X, 0.9 if i % 2 == 0 else -0.9)
		await _frames(1)
	_check(legend.build_count == base + 1, "mover o analógico depois não reconstrói de novo")
	_key(KEY_SPACE)
	await _frames(3)
	_check(not InputDevice.gamepad and legend.build_count == base + 2, "uma tecla volta ao teclado (uma montagem)")
	# Desconectar o último controle com o Xbox ativo volta ao teclado.
	_pad_button(JOY_BUTTON_B, true)
	await _frames(3)
	var before: int = legend.build_count
	var connected: Array[int] = Input.get_connected_joypads()
	if connected.is_empty():
		var device: Node = InputDevice.get_instance()
		device._on_joy_connection_changed(0, false)
		await _frames(2)
		_check(not InputDevice.gamepad and legend.build_count == before + 1, "a desconexão do último controle volta ao teclado")
	else:
		print("[info]  há controle físico conectado: o caso de desconexão fica para o teste manual")
	# Sem nós órfãos: a reconstrução libera os chips antigos.
	await _frames(3)
	var live: int = legend.get_child(0).get_child_count()
	_check(live == 6, "depois de várias trocas, ainda seis comandos (%d)" % live)


# ------------------------------------------------------------------ efeitos
func _preview(points: int, feats: int, level: int, serial: int) -> Dictionary:
	var data: Dictionary = monitor._summary(scene.get_node("VanPrototype").global_position)
	data.merge({"points": points, "feats": feats, "level": level, "feat_serial": serial, "last_feat": &"drift", "drifts": 1,
		"drift_time": 2.0, "drifting": true, "multiplier": 1.0 + 0.5 * (feats - 1), "airborne": false}, true)
	return data


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


func _check_fx() -> void:
	var fx: Control = reward.get_node("Fx")
	var sizes: Array[int] = []
	for level in 7:
		monitor.sequence_updated.emit(_preview(100 + level * 500, 2 + level, level, level + 1))
		await _frames(20)
		var running: bool = fx.is_running()
		_check(running == (level > 0) and fx.level == level, "nível %d: efeitos %s" % [level, "ligados" if level > 0 else "desligados"])
		sizes.append(_count_nodes(reward))
	_check(sizes[1] == sizes[3] and sizes[3] == sizes[6], "subir de nível não cria nós (%s)" % str(sizes))
	# Muitas atualizações seguidas, como num combo longo: a contagem de nós não cresce.
	var before: int = _count_nodes(reward)
	for i in 400:
		# O combo sobe um passo a cada 20 atualizações.
		monitor.sequence_updated.emit(_preview(8000 + i * 5, 6, 6, 10 + floori(i / 20.0)))
		if i % 40 == 0:
			monitor.level_reached.emit(6)
		await _frames(1)
	var after: int = _count_nodes(reward)
	_check(after <= before + 1, "400 atualizações no nível 6 não fazem os nós crescerem (%d → %d)" % [before, after])
	_check(reward.get_node("Fx").get_child_count() <= 1, "só o grito é filho do efeito")
	# Fim da sequência: tudo apagado.
	monitor.flight_cancelled.emit()
	await _frames(40)
	_check(not fx.is_running() and fx.level == 0, "ao fim da sequência os efeitos desligam (sem _process ativo)")
	var shouts: Array[Node] = fx.get_children().filter(func(n: Node) -> bool: return n is Label and n.visible)
	_check(shouts.is_empty(), "nenhum grito sobra na tela")
	# Resultado de nível 3 e retirada.
	var result: Dictionary = _result(3200, 3, 4)
	scene.get_node("StuntRewards")._show_result(result)
	await _frames(20)
	_check(reward.visible, "o resultado aparece")
	monitor.flight_cancelled.emit()
	await _frames(10)


func _alive(age: PackedFloat32Array, life: PackedFloat32Array) -> int:
	var total: int = 0
	for i in age.size():
		if age[i] < life[i]:
			total += 1
	return total


# ------------------------------------------------------------------ composição (WP-10.2)
func _clear_of_hud(rect: Rect2) -> bool:
	for path in ["DrivingHUD/Legend", "DrivingHUD/Panel", "ObjectiveUI/Panel"]:
		var node := scene.get_node_or_null(path) as Control
		if node != null and node.is_visible_in_tree() and rect.intersects(node.get_global_rect()):
			return false
	return true


func _check_composition() -> void:
	var ui: Node = scene.get_node("StuntRewards")
	var fx: Control = reward.get_node("Fx")
	var number: Label = reward.get_node("Margin/Content/Score/Points")
	var window: Window = root
	# Posição: centro do número entre 8% e 12% da altura, centrado, sem tocar o HUD, em 1080p e 720p.
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1366, 768)]:
		window.size = size
		await _frames(3)
		monitor.flight_cancelled.emit()
		await _frames(2)
		monitor.sequence_updated.emit(_preview(120, 2, 0, 900 + size.x))
		await _frames(8)
		var area: Rect2 = reward.get_viewport().get_visible_rect()
		var ratio: float = number.get_global_rect().get_center().y / area.size.y
		_check(reward.visible and ratio >= 0.08 and ratio <= 0.12, "%dx%d: o centro do número fica a %.1f%% da altura (8 a 12%%)" % [size.x, size.y, ratio * 100.0])
		_check(absf(reward.get_global_rect().get_center().x - area.size.x * 0.5) < 2.0 and reward.size.y < area.size.y * 0.22,
			"%dx%d: centrada e compacta (%.0f px de altura)" % [size.x, size.y, reward.size.y])
		_check(_clear_of_hud(ui._content_rect()) and reward.get_global_rect().end.y < area.size.y * 0.3, "%dx%d: sem tocar o HUD nem a estrada à frente" % [size.x, size.y])
	window.size = Vector2i(1920, 1080)
	await _frames(3)
	# Durante a condução, nada de estatística, pouso nem frase: só número, multiplicador e (nos níveis altos) a palavra.
	var hidden: bool = true
	for path in ["Margin/Content/Stats", "Margin/Content/Landing", "Margin/Content/Total", "Margin/Content/Title", "Margin/Content/Stars"]:
		hidden = hidden and not (reward.get_node(path) as Control).is_visible_in_tree()
	_check(hidden, "na condução: sem estatísticas, pouso, total, frase nem estrelas")
	_check(reward.get_node("Margin/Content/Score/Combo").is_visible_in_tree() and number.text.begins_with("+"), "o número e o multiplicador seguem na tela")
	# Progressão: chamas só do nível 2, raios só do 4, e cada nível tem mais que o anterior.
	var flames: Array[int] = []
	var bolts: Array[int] = []
	for level in 7:
		monitor.sequence_updated.emit(_preview(100 + level * 900, 2 + level, level, 2000 + level))
		await create_timer(1.3).timeout
		flames.append(_alive(fx._flame_age, fx._flame_life))
		bolts.append(_alive(fx._bolt_age, fx._bolt_life))
	_check(flames[0] == 0 and flames[1] == 0 and flames[2] > 0 and flames[6] > flames[2], "chamas: nenhuma até o nível 1, crescendo do 2 ao 6 (%s)" % str(flames))
	_check(bolts[0] + bolts[1] + bolts[2] + bolts[3] == 0 and bolts[4] > 0 and bolts[6] > bolts[4], "raios: só do nível 4, mais no 6 (%s)" % str(bolts))
	_check(flames.max() <= fx.FLAME_SLOTS and bolts.max() <= fx.BOLT_SLOTS, "quantidade limitada de chamas e raios")
	# Descarga do nível 6: raios em todas as direções chegam longe, sem passar muito da tela.
	# Apaga os raios ambientes antes: a vida deles é sorteada e às vezes igualava a da descarga, e um
	# ambiente curto apontado para cima passa da margem (era a falha intermitente).
	for i in fx.BOLT_SLOTS:
		fx._bolt_age[i] = fx._bolt_life[i]
	fx.burst()
	await _frames(3)
	var view: Rect2 = reward.get_viewport().get_visible_rect()
	var origin: Vector2 = fx.get_global_transform() * fx.focus.get_center()
	var far: float = 0.0
	var turned := {"up": false, "down": false, "left": false, "right": false}
	var inside: bool = true
	var long_bolts: int = 0
	for i in fx.BOLT_SLOTS:
		if fx._bolt_age[i] < fx._bolt_life[i]:
			long_bolts += 1
			var path: PackedVector2Array = fx._bolt_main[i]
			var tip: Vector2 = fx.get_global_transform() * path[path.size() - 1]
			far = maxf(far, tip.distance_to(origin))
			inside = inside and view.grow(160.0).has_point(tip)
			var direction: Vector2 = (tip - origin).normalized()
			turned.up = turned.up or direction.y < -0.4
			turned.down = turned.down or direction.y > 0.4
			turned.left = turned.left or direction.x < -0.4
			turned.right = turned.right or direction.x > 0.4
	_check(long_bolts == fx.DISCHARGE_COUNT[6] and far > 700.0 and inside, "nível 6: descarga com %d raios, o maior a %.0f px do número, dentro da tela" % [long_bolts, far])
	_check(turned.up and turned.down and turned.left and turned.right, "a descarga sai para cima, para baixo, esquerda e direita (%s)" % str(turned))
	# Nível 4: descarga curta.
	monitor.sequence_updated.emit(_preview(4200, 6, 4, 2100))
	await _frames(4)
	await create_timer(1.0).timeout
	fx.burst()
	await _frames(3)
	var near: float = 0.0
	for i in fx.BOLT_SLOTS:
		if fx._bolt_age[i] < fx._bolt_life[i]:
			var path: PackedVector2Array = fx._bolt_main[i]
			near = maxf(near, (fx.get_global_transform() * path[path.size() - 1]).distance_to(origin))
	_check(near < 450.0, "nível 4: a descarga é curta (%.0f px)" % near)
	# Fim: sem novos efeitos, o que existe termina sozinho e o processamento desliga.
	fx.calm()
	await create_timer(2.0).timeout
	_check(not fx.is_running(), "ao acalmar, chamas e raios terminam sozinhos e o processamento desliga")
	monitor.flight_cancelled.emit()
	await _frames(3)
	# Palavra: sem frase no nível 1; nos altos a onomatopeia aparece dentro da tela e longe do HUD.
	monitor.level_reached.emit(1)
	monitor.sequence_updated.emit(_preview(500, 2, 1, 3000))
	await _frames(5)
	_check(not ui._shout.visible, "nível 1: pulso e faíscas, sem palavra")
	monitor.level_reached.emit(5)
	monitor.sequence_updated.emit(_preview(4500, 4, 5, 3001))
	await create_timer(0.4).timeout
	var shout: Label = ui._shout
	var rect: Rect2 = shout.get_global_rect()
	_check(shout.visible and shout.text != "" and rect.position.y >= 0.0 and reward.get_viewport().get_visible_rect().encloses(rect), "nível 5: a onomatopeia aparece inteira na tela (%s)" % shout.text)
	_check(_clear_of_hud(rect), "e longe do HUD e do objetivo da missão (%s, tela %s, escala %s)" % [str(rect), str(shout.position), str(shout.scale)])
	monitor.flight_cancelled.emit()
	await _frames(3)
	# Resultados: a frase só em três estrelas; nunca estatística. Os dados do resultado seguem intactos.
	var title: Control = reward.get_node("Margin/Content/Title")
	var data: Dictionary = _result(1200, 3, 3)
	ui._show_result(data)
	await _frames(8)
	_check(title.is_visible_in_tree() and not reward.get_node("Margin/Content/Stats").is_visible_in_tree(), "três estrelas: a frase aparece e nenhuma estatística")
	_check(data.points == 1200 and data.longest_drift == 3.2 and data.best_drift_points == 400, "o dicionário do resultado não foi alterado")
	ui._hide_panel()
	ui._show_result(_result(400, 1, 0))
	await _frames(8)
	_check(not title.is_visible_in_tree() and not reward.get_node("Margin/Content/Landing").is_visible_in_tree() and reward.get_node("Margin/Content/Stars").is_visible_in_tree(), "uma estrela: só número e estrela")
	var number_ratio: float = number.get_global_rect().get_center().y / reward.get_viewport().get_visible_rect().size.y
	_check(number_ratio >= 0.08 and number_ratio <= 0.12, "no resultado o número fica na mesma altura (%.1f%%)" % (number_ratio * 100.0))
	ui._hide_panel()
	await _frames(3)
	_check(not fx.is_running() and not reward.visible, "ao fim da apresentação tudo apagado")


func _result(points: int, stars: int, level: int) -> Dictionary:
	var data: Dictionary = _preview(points, 5, level, 99)
	data.merge({"stars": stars, "landing_type": 0, "landing_bonus": 0, "recovery_bonus": 0, "ground_only": true, "drifting": false,
		"duration": 8.0, "longest_drift": 3.2, "best_drift_points": 400, "session_points": 5000, "session_stars": 6}, true)
	return data


# ------------------------------------------------------------------ resultados
func _sample(drift: bool) -> Dictionary:
	var data := {"elapsed_time": 245.0, "distance": 2080.0, "jumps": 0, "longest_jump": 0.0, "longest_air_time": 0.0, "pitch_rotations": 0,
		"roll_rotations": 0, "spin_rotations": 0, "rotations": 0, "best_combo": 0, "brutal_landings": 0, "rollovers": 0, "trees_broken": 0,
		"points": 0, "props_hit": 0, "max_speed": 0.0, "water_entries": 0, "water_time": 0.0, "mud_time": 0.0, "turbo_time": 0.0,
		"recoveries": 0, "best_sequence_points": 0, "best_sequence_feats": 0,
		"drifts": 0, "drift_time": 0.0, "longest_drift": 0.0, "drift_distance": 0.0, "drift_points": 0}
	if drift:
		data.merge({"drifts": 7, "drift_time": 21.4, "longest_drift": 4.6, "drift_distance": 310.0, "drift_points": 1850, "points": 2400, "max_speed": 92.0,
			"best_combo": 4, "best_sequence_points": 900, "best_sequence_feats": 4}, true)
	return data


func _check_results() -> void:
	var results := Results.new()
	root.add_child(results)
	results.present(_sample(false))
	results.show_all()
	await _frames(3)
	var keys: Array[String] = results.get_card_keys()
	_check(not keys.has("drifts") and not keys.has("longest_drift") and not keys.has("drift_points"), "sem drift: nenhum cartão de drift (%s)" % str(keys))
	results.present(_sample(true))
	results.show_all()
	await _frames(3)
	keys = results.get_card_keys()
	_check(keys.has("drifts") and keys.has("longest_drift"), "com drift: cartões de drift (%s)" % str(keys))
	_check(keys.size() == keys.filter(func(key: String) -> bool: return float(_sample(true).get(key, 0)) > 0.0).size(), "só estatísticas que aconteceram (%d)" % keys.size())
	if keys.has("drifts"):
		_check(results.get_value_text("drifts") == "7", "contagem de drifts correta (%s)" % results.get_value_text("drifts"))
	if keys.has("longest_drift"):
		var text: String = results.get_value_text("longest_drift")
		_check(text.begins_with("4,6"), "maior drift em segundos com vírgula (%s)" % text)
	results.queue_free()
	await _frames(2)
