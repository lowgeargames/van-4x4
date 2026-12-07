extends SceneTree
## Teste focal do áudio (WP-05), sem frameworks:
##   godot --headless --path game --script res://tests/audio_test.gd
## Confere recursos, barramentos, o modelo do motor, turbo, pisos, façanhas, plantão, pausa,
## reinício e menu. Não ouve nada: reprodução e volumes são conferidos, qualidade não.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const MENU := "res://scenes/main_menu.tscn"
const Engine8 := preload("res://audio/v8_engine.gd")
const Turbo := preload("res://audio/van_turbo_audio.gd")
const Surface := preload("res://audio/van_surface_audio.gd")
const VanState := preload("res://audio/van_state.gd")
const UiAudio := preload("res://audio/ui_audio.gd")
const GameplaySfxScript := preload("res://audio/gameplay_sfx.gd")
const State := preload("res://scripts/session_controller.gd").State
const STEP := 1.0 / 60.0

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FALHOU: " + message)


func _run() -> void:
	_check_resources()
	_check_engine()
	_check_turbo_and_surfaces()
	await _check_game()
	UiAudio.silence_all(self)
	await create_timer(0.4).timeout
	print("Áudio: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check_resources() -> void:
	for bus: String in ["Vehicle", "SFX", "UI", "Ambient", "Surfaces"]:
		_check(AudioServer.get_bus_index(bus) >= 0, "barramento " + bus)
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index("Surfaces")) == &"Vehicle", "pisos passam pelo volume do veículo")
	_check(AudioServer.get_bus_effect_count(0) > 0 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "limitador no Master")
	var count: int = 0
	var pending: Array[String] = ["res://audio"]
	while not pending.is_empty():
		var folder: String = pending.pop_back()
		for entry: String in ResourceLoader.list_directory(folder):
			if entry.ends_with("/"):
				if entry != "demo/":
					pending.append(folder + "/" + entry.trim_suffix("/"))
			elif entry.ends_with(".wav"):
				var stream := load(folder + "/" + entry) as AudioStreamWAV
				count += 1
				_check(stream != null and stream.get_length() > 0.02, "som carrega: " + entry)
				var looping: bool = folder.ends_with("/loops") or folder.ends_with("/ambience") or entry.begins_with("v8_") and folder.ends_with("/engine") or entry in ["roar.wav", "whine.wav", "repair.wav"]
				if looping:
					_check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_end > 0, "loop marcado na importação: " + entry)
	_check(count >= 110, "biblioteca completa (%d)" % count)
	var sfx: Node3D = GameplaySfxScript.new()
	root.add_child(sfx)
	for event: String in GameplaySfxScript.EVENTS:
		_check(sfx.file_count(event) > 0, "evento com som: " + event)
	sfx.free()


func _drive(engine: Node, state: RefCounted, seconds: float, speed_to: float = -1.0) -> void:
	var from: float = state.speed
	var frames: int = roundi(seconds / STEP)
	for i in frames:
		if speed_to >= 0.0:
			state.speed = lerpf(from, speed_to, float(i + 1) / frames)
			state.forward_speed = state.speed
		engine.step(state, STEP, 1.0)


func _check_engine() -> void:
	var engine: Node = Engine8.new()
	root.add_child(engine)
	var shifts: Array = []
	engine.gear_changed.connect(func(gear: int, up: bool) -> void: shifts.append([gear, up]))
	var s: RefCounted = VanState.new()
	_drive(engine, s, 2.0)
	_check(engine.rpm < 760.0 and engine.gear == 0 and engine.engine_load < 0.05, "marcha lenta parada")
	s.throttle = 1.0
	_drive(engine, s, 0.6)
	_check(engine.rpm > 1900.0 and engine.engine_load > 0.9, "arrancada sobe a rotação (%.0f)" % engine.rpm)
	_drive(engine, s, 7.0, 26.0)
	_drive(engine, s, 2.0)
	var ups: int = shifts.filter(func(x: Array) -> bool: return x[1]).size()
	_check(ups == 3 and shifts.size() == 3 and engine.gear == 3, "três subidas sem caça de marcha (%s)" % str(shifts))
	_check(engine.rpm > 2800.0 and engine.rpm < 3900.0, "cruzeiro em quarta (%.0f)" % engine.rpm)
	var cruising: float = engine.rpm
	s.throttle = 0.0
	_drive(engine, s, 0.5)
	_check(engine.engine_load < 0.1, "soltar o acelerador tira a carga")
	_drive(engine, s, 5.0, 4.0)
	_check(engine.rpm < cruising * 0.6 and engine.gear <= 1, "desaceleração reduz marcha e rotação")
	# Subida lenta contra plano na mesma velocidade.
	engine.reset()
	s.throttle = 1.0
	s.speed = 9.0
	s.forward_speed = 9.0
	_drive(engine, s, 3.0)
	var flat: float = engine.rpm
	s.slope = 0.4
	_drive(engine, s, 1.5)
	_check(engine.rpm > flat + 400.0 and engine.engine_load > 0.9, "subida força o motor (%.0f > %.0f)" % [engine.rpm, flat])
	s.slope = 0.0
	# No ar.
	var before: int = shifts.size()
	s.free_time = 1.0
	_drive(engine, s, 1.5)
	_check(engine.rpm > 3600.0 and engine.engine_load < 0.4, "no ar a rotação segue o pé (%.0f)" % engine.rpm)
	s.throttle = 0.0
	_drive(engine, s, 1.0)
	_check(engine.rpm < 2600.0 and shifts.size() == before, "no ar sem troca de marcha e rotação cai solta")
	s.free_time = 0.0
	# Reposicionada já em velocidade: a marcha certa vem de uma vez.
	s.jumped = true
	engine.step(s, STEP, 1.0)
	s.jumped = false
	s.speed = 24.0
	s.forward_speed = 24.0
	s.throttle = 1.0
	engine.step(s, STEP, 1.0)
	_check(engine.gear >= 2 and shifts.size() == before, "sem cascata de trocas após reposicionar (%d)" % (engine.gear + 1))
	# Lama, quase parada.
	engine.reset()
	s.speed = 1.5
	s.forward_speed = 1.5
	s.throttle = 1.0
	s.ground_share[VanState.Ground.MUD] = 1.0
	_drive(engine, s, 2.0)
	_check(engine.rpm > 2200.0 and engine.engine_load > 0.9 and engine.gear <= 1, "lama: gira alto em marcha baixa (%.0f)" % engine.rpm)
	s.ground_share[VanState.Ground.MUD] = 0.0
	# Ré, turbo e reposicionamento.
	s.throttle = -1.0
	s.speed = 5.0
	s.forward_speed = -5.0
	_drive(engine, s, 1.0)
	_check(engine.gear == -1, "marcha à ré")
	s.throttle = 1.0
	s.speed = 15.0
	s.forward_speed = 15.0
	_drive(engine, s, 2.0)
	var normal: float = engine.rpm
	s.turbo = true
	_drive(engine, s, 1.0)
	_check(engine.rpm > normal + 150.0, "turbo acrescenta rotação")
	s.turbo = false
	s.throttle = 0.0
	s.speed = 0.0
	s.forward_speed = 0.0
	s.jumped = true
	engine.step(s, STEP, 1.0)
	_check(engine.rpm < 1000.0, "reposicionamento volta à marcha lenta")
	engine.step(s, STEP, 0.0)
	_check(engine.get_children().all(func(p: AudioStreamPlayer) -> bool: return not p.playing or p.volume_db < -60.0 or p.stream.loop_mode == 0), "sem presença o motor para")
	engine.free()


func _check_turbo_and_surfaces() -> void:
	var turbo: Node = Turbo.new()
	root.add_child(turbo)
	var s: RefCounted = VanState.new()
	s.turbo = true
	s.speed = 20.0
	for i in 60:
		turbo.step(s, STEP, 1.0)
	_check(turbo.active and turbo._activate.playing and turbo._roar.playing and turbo._whine.playing, "turbo: ativação e sustentação")
	s.turbo = false
	for i in 4:
		turbo.step(s, STEP, 1.0)
	_check(turbo.active and not turbo._release.playing, "turbo: falha curta não desliga")
	for i in 20:
		turbo.step(s, STEP, 1.0)
	_check(not turbo.active and turbo._release.playing, "turbo: assinatura no desligamento")
	for i in 90:
		turbo.step(s, STEP, 1.0)
	_check(not turbo._roar.playing and not turbo._whine.playing, "turbo: sustentação encerra")
	turbo.free()

	var surfaces: Node = Surface.new()
	root.add_child(surfaces)
	var van := Node3D.new()
	root.add_child(van)
	s = VanState.new()
	s.speed = 16.0
	s.velocity = Vector3(0, 0, -16)
	for kind in 5:
		s.ground_share.fill(0.0)
		s.ground_share[kind] = 1.0
		for i in 45:
			surfaces.step(s, van, STEP, 1.0)
		var others: float = 0.0
		for other in 5:
			if other != kind:
				others = maxf(others, surfaces.gains[other])
		_check(surfaces.gains[kind] > 0.6 and others < 0.05 and surfaces._rolls[kind].playing, "rodagem troca para o piso %d" % kind)
	s.ground_share.fill(0.0)
	s.air_time = 0.5
	for i in 20:
		surfaces.step(s, van, STEP, 1.0)
	_check(surfaces.gains[4] < 0.01 and surfaces.wind_gain > 0.2, "no ar a rodagem some e o vento fica")
	s.air_time = 0.0
	s.ground_share[0] = 1.0
	for i in 6:
		surfaces.step(s, van, STEP, 1.0)
	_check(surfaces.gains[0] > 0.5, "a rodagem volta logo no pouso")
	s.side_speed = 9.0
	s.speed = 3.0
	s.throttle = 1.0
	for i in 30:
		surfaces.step(s, van, STEP, 1.0)
	_check(surfaces.skid_gain > 0.8 and surfaces.spin_gain > 0.5, "derrapagem e patinação")
	_check(surfaces.tire_gain < 0.01 and not surfaces._squeal.playing, "na terra não há canto de pneu")
	_check_asphalt(surfaces, van, s)
	surfaces.stop()
	_check(surfaces._rolls.all(func(p: AudioStreamPlayer) -> bool: return not p.playing), "parar silencia a rodagem")
	surfaces.free()
	van.free()


func _ride(surfaces: Node, van: Node3D, s: RefCounted, speed: float, side: float, shares: Dictionary, frames: int = 45) -> void:
	s.speed = speed
	s.forward_speed = sqrt(maxf(speed * speed - side * side, 0.0))
	s.side_speed = side
	s.ground_share.fill(0.0)
	for kind: int in shares:
		s.ground_share[kind] = shares[kind]
	for i in frames:
		surfaces.step(s, van, STEP, 1.0)


# Asfalto (WP-11B.1): nada de terra, rolagem a partir do zero e pneu cantando só ali.
func _check_asphalt(surfaces: Node, van: Node3D, s: RefCounted) -> void:
	var tar := {VanState.Ground.ASPHALT: 1.0}
	surfaces.stop()
	s.throttle = 1.0
	_ride(surfaces, van, s, 0.0, 0.0, tar)
	_check(not surfaces._spin.playing and not surfaces._skid.playing and not surfaces._rolls[5].playing
		and not surfaces._squeal.playing and not surfaces._scrub.playing, "asfalto: parada, acelerando, sem terra nem chiado")
	_ride(surfaces, van, s, 3.0, 0.0, tar)
	_check(surfaces.gains[5] < 0.05 and not surfaces._spin.playing, "asfalto: arrancada começa quase muda (%.3f)" % surfaces.gains[5])
	_ride(surfaces, van, s, 22.0, 1.8, tar)
	_check(surfaces.gains[5] > 0.7 and surfaces.tire_gain < 0.01 and not surfaces._skid.playing, "asfalto: curva normal só com a rolagem")
	_ride(surfaces, van, s, 14.0, 2.7, tar)
	var small: float = surfaces.tire_gain
	_check(small > 0.1 and small < 0.6 and surfaces._scrub.playing, "pequena derrapagem: pneu baixo (%.2f)" % small)
	_ride(surfaces, van, s, 24.0, 8.0, tar)
	_check(surfaces.tire_gain > small + 0.3 and surfaces._squeal.playing and not surfaces._skid.playing, "drift: pneu canta forte (%.2f), sem som de terra" % surfaces.tire_gain)
	_ride(surfaces, van, s, 24.0, 8.0, {VanState.Ground.ASPHALT: 0.25, VanState.Ground.DIRT: 0.25})
	_check(surfaces.tire_gain > 0.25 and surfaces.tire_gain < 0.65 and surfaces._skid.playing, "metade fora da pista: pneu e terra misturados (%.2f)" % surfaces.tire_gain)
	_ride(surfaces, van, s, 24.0, 8.0, {VanState.Ground.DIRT: 1.0}, 90)
	_check(not surfaces._squeal.playing and not surfaces._scrub.playing and surfaces._skid.playing, "na terra, só o arrasto de terra")
	_ride(surfaces, van, s, 24.0, 8.0, tar)
	_ride(surfaces, van, s, 24.0, 8.0, {}, 30)
	_check(not surfaces._squeal.playing and not surfaces._scrub.playing, "no ar o pneu cala")
	_ride(surfaces, van, s, 24.0, 8.0, tar)
	s.jumped = true
	_ride(surfaces, van, s, 0.0, 0.0, tar, 1)
	_check(surfaces.tire_gain > 0.2, "reposicionamento não corta o pneu seco")
	s.jumped = false
	_ride(surfaces, van, s, 0.0, 0.0, tar, 30)
	_check(not surfaces._squeal.playing and not surfaces._scrub.playing, "depois de reposicionar o pneu some")
	s.throttle = 0.0


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _check_game() -> void:
	change_scene_to_file(MENU)
	await scene_changed
	await _wait(0.5)
	var ui: Node = UiAudio.get_instance()
	_check(ui != null and ui.get_parent() == root, "sons de interface instalados")
	var beds: Array = current_scene.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer and n.playing)
	_check(beds.size() == 2, "ambiente do menu tocando")
	var buttons: Array = current_scene.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
	# O primeiro quadro depois da troca de cena é longo: espera a janela de silêncio passar.
	await _wait(0.5)
	ui.played.clear()
	(buttons[1] as Button).grab_focus()
	await _wait(0.1)
	_check(ui.played == ["focus"], "som ao mover o foco")
	# Mouse varrendo os botões num instante: um som só; depois do intervalo, volta a soar.
	await _wait(0.2)
	ui.played.clear()
	for i in [2, 3, 4, 2, 3, 4, 2]:
		(buttons[i] as Button).mouse_entered.emit()
	_check(ui.played.size() == 1, "varredura rápida do mouse não repete (%d)" % ui.played.size())
	await _wait(0.2)
	(buttons[3] as Button).mouse_entered.emit()
	await _wait(0.2)
	(buttons[3] as Button).mouse_entered.emit()
	_check(ui.played.size() == 2, "mesmo botão não soa duas vezes seguidas (%d)" % ui.played.size())
	(buttons[3] as Button).mouse_entered.emit()
	_check(ui.played.size() == 2, "mouse sobre o botão já focado fica mudo")
	await _wait(0.2)
	(buttons[4] as Button).grab_focus()
	_check(ui.played.size() == 3, "teclado e controle seguem o mesmo caminho")
	_check((buttons[4] as Button).has_focus() and not (buttons[3] as Button).has_focus(), "um só destaque para mouse e teclado")
	_check(ui.get_child(0).max_polyphony == 1, "navegação não se empilha")
	# Foco dado por um clique do mouse não soa: quem fala é a confirmação.
	await _wait(0.2)
	ui.played.clear()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(-50, -50)
	Input.parse_input_event(click)
	await _wait(0.1)
	(buttons[3] as Button).grab_focus()
	await _wait(0.1)
	_check(ui.played.is_empty(), "clique não soma foco e confirmação (%s)" % str(ui.played))
	click = click.duplicate()
	click.pressed = false
	Input.parse_input_event(click)
	await _wait(0.1)
	var audio_button: Button = buttons.filter(func(b: Button) -> bool: return b.text == "Áudio")[0]
	audio_button.pressed.emit()
	await _wait(0.3)
	_check("confirm" in ui.played, "som de confirmação")
	_check(current_scene.find_children("*", "HSlider", true, false).size() == 4, "quatro volumes no painel")
	var back: Array = current_scene.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Voltar" and b.is_visible_in_tree())
	(back[0] as Button).pressed.emit()
	_check(ui.played[-1] == "back", "som de voltar")
	await _wait(0.2)
	# ESC / B fechando um painel soa como voltar.
	audio_button.pressed.emit()
	await _wait(0.3)
	ui.played.clear()
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	Input.parse_input_event(escape)
	await _wait(0.3)
	_check(ui.played == ["back"], "cancelar pelo teclado ou controle (%s)" % str(ui.played))

	change_scene_to_file(PLANTAO)
	await scene_changed
	var scene: Node = current_scene
	var controller: Node = scene.get_node("SessionController")
	for i in 600:
		if controller.state == State.RUNNING:
			break
		await physics_frame
	await _wait(1.2)
	var audio: Node = scene.get_node("VanPrototype/VanAudio")
	var mission: Node = scene.get_node("Plantao/Sons")
	var ambience: Node = scene.get_node("SomDaSerra")
	_check(audio.engine_enabled and audio.presence > 0.9, "som da van ligado no plantão")
	_check(mission.played.is_empty(), "o começo do plantão não tem som próprio (%s)" % str(mission.played))
	_check(not ResourceLoader.exists("res://audio/mission/call.wav") and not ResourceLoader.exists("res://audio/mission/go.wav"), "sons de início removidos")
	_check(ambience.get_place_sound("Captacao") == "pump_broken.wav", "bomba começa com defeito")
	var voices: int = _playing()
	_check(voices >= 14 and voices <= 40, "vozes ativas parado: %d" % voices)

	var pause: Node = scene.get_node("PauseMenu")
	ui.played.clear()
	pause.open()
	await _wait(0.3)
	_check("pause" in ui.played, "som de pausa")
	var engine_player: AudioStreamPlayer = audio.get_node("Motor").get_child(0)
	var at: float = engine_player.get_playback_position()
	await _wait(0.3)
	_check(is_equal_approx(engine_player.get_playback_position(), at), "motor parado durante a pausa")
	pause.resume()
	await _wait(0.2)
	_check("resume" in ui.played, "som de retomada")

	# Façanha simulada pelos sinais do monitor.
	var monitor: Node = scene.get_node("StuntRewards/StuntMonitor")
	var stunt: Node = scene.get_node("StuntRewards/StuntAudio")
	for feat in [1, 2, 3]:
		monitor.sequence_updated.emit({"feat_serial": feat, "feats": feat, "points": 100 * feat, "airborne": false, "current_distance": 0.0,
			"longest_jump": 5.0, "distance": 5.0, "air_time": 1.0, "jumps": 1, "rotations": feat - 1, "multiplier": 1.0, "last_feat": &"jump"})
		monitor.sequence_updated.emit({"feat_serial": feat, "feats": feat, "points": 100 * feat, "airborne": false, "current_distance": 0.0,
			"longest_jump": 5.0, "distance": 5.0, "air_time": 1.0, "jumps": 1, "rotations": feat - 1, "multiplier": 1.0, "last_feat": &"jump"})
	var notes: Array = stunt.played.filter(func(x: Array) -> bool: return x[0] == "feat")
	_check(notes.size() == 3 and notes[2][1] > notes[0][1], "uma nota por façanha, subindo com o combo")
	monitor.stunt_landed.emit({"feats": 3, "points": 2400, "stars": 3, "landing": 0, "landing_type": 0, "recovery_bonus": 250, "distance": 5.0,
		"air_time": 1.0, "jumps": 1, "rotations": 2, "multiplier": 2.0, "longest_jump": 5.0, "longest_air_time": 1.0, "pitch_rotations": 0, "roll_rotations": 2,
		"spin_rotations": 0, "end_reason": "controle", "landing_bonus": 150, "session_points": 2400, "session_stars": 3, "base_points": 1000})
	await _wait(1.4)
	var keys: Array = stunt.played.map(func(x: Array) -> String: return x[0])
	_check("finish_big" in keys and keys.has("star_1") and keys.has("star_2") and keys.has("star_3") and "recovery" in keys, "fecho grande, três estrelas e recuperação")
	var stars_played: Array = stunt.played.filter(func(x: Array) -> bool: return String(x[0]).begins_with("star_"))
	_check(stars_played.size() == 3 and stars_played[2][1] > stars_played[0][1], "estrelas sobem de altura (WP-10)")
	# Sinais de nível: um por nível, com espera; fim de drift só para drifts de verdade.
	stunt.played.clear()
	monitor.level_reached.emit(1)
	monitor.level_reached.emit(2)
	_check(stunt.played.map(func(x: Array) -> String: return x[0]) == ["level_up_1"], "espera entre sinais de nível (%s)" % str(stunt.played))
	await _wait(0.4)
	monitor.level_reached.emit(5)
	monitor.drift_ended.emit({"duration": 0.6, "points": 40})
	monitor.drift_ended.emit({"duration": 3.2, "points": 300})
	monitor.drift_ended.emit({"duration": 3.2, "points": 300})
	var after: Array = stunt.played.map(func(x: Array) -> String: return x[0])
	_check(after == ["level_up_1", "level_up_3", "drift_end"], "drift curto e repetido sem som (%s)" % str(after))

	# Ordem do plantão, concluindo os pontos diretamente.
	var plantao: Node = scene.get_node("Plantao")
	for id: String in ["gerador", "energia", "patio", "captacao"]:
		plantao.points[id]._complete_repair()
		await _wait(0.4)
	# A captação tem um segundo passo (pressurizar a linha).
	plantao.points.captacao.finish()
	await _wait(2.4)
	_check(mission.played == ["pump_start"], "chegada e troca de etapa mudas; só a bomba soa (%s)" % str(mission.played))
	_check(ambience.get_place_sound("Captacao") == "intake_ok.wav", "bomba volta a funcionar")
	_check(not audio.engine_enabled, "som da van desliga no encerramento")
	# O encerramento encenado é pulado para chegar ao relatório.
	plantao.finale.skip()
	await _wait(2.5)
	_check(ui.played.has("results"), "som do relatório")
	_check(audio.presence < 0.05 and not audio.get_node("Motor").get_child(0).playing, "motor mudo no relatório")

	change_scene_to_file(PLANTAO)
	await scene_changed
	await _wait(1.0)
	var again: Node = current_scene.get_node("VanPrototype/VanAudio")
	_check(root.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n.has_method("set_vehicle")).size() == 1, "reinício sem som duplicado")
	_check(root.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("UiAudio") or n.name.begins_with("@")).size() <= 1, "um único nó de interface")
	var before: Dictionary = again.impacts.counts.duplicate()
	again.vehicle.reset_vehicle()
	await _wait(1.0)
	# A van desce do ponto de reposicionamento: no máximo um toque leve de pouso.
	_check(again.impacts.counts.hit == before.hit and again.impacts.counts.landing - before.landing <= 1, "R não gera pancadas (%s -> %s)" % [before, again.impacts.counts])
	change_scene_to_file(MENU)
	await scene_changed
	await _wait(0.5)
	_check(_playing() <= 6, "menu sem sons de jogo presos (%d)" % _playing())


func _playing() -> int:
	var total: int = 0
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for node: Node in root.find_children("*", kind, true, false):
			if node.get("playing"):
				total += 1
	return total
