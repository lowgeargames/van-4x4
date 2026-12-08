extends SceneTree
## Teste focal da trilha, do encerramento e das dicas (WP-12E), sem frameworks:
##   godot --headless --path game --script res://tests/musica_test.gd
## Avança faixas e interações por estados controlados. Não ouve nada: volumes e trocas são conferidos
## pelos players. Devolve o arquivo de configurações como estava.

const MENU := "res://scenes/main_menu.tscn"
const State := preload("res://scripts/session_controller.gd").State
const Music := preload("res://audio/music_director.gd")
const AudioSettings := preload("res://scripts/audio_settings.gd")

var _failures: Array[String] = []
var scene: Node
var van: RigidBody3D
var controller: Node
var mission: Node
var music: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print("[ok]    " if condition else "[FALHA] ", message)
	if not condition:
		_failures.append(message)


func _until(predicate: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if predicate.call():
			return true
		await physics_frame
	return predicate.call()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _run() -> void:
	var saved: String = FileAccess.get_file_as_string(AudioSettings.SETTINGS_PATH)
	DirAccess.remove_absolute(AudioSettings.SETTINGS_PATH)
	await _check_menu_music()
	await _check_opening()
	await _check_playlist()
	await _check_ducking()
	await _check_volume()
	await _check_tips()
	await _check_ending()
	await _check_leaving()
	if saved.is_empty():
		DirAccess.remove_absolute(AudioSettings.SETTINGS_PATH)
	else:
		FileAccess.open(AudioSettings.SETTINGS_PATH, FileAccess.WRITE).store_string(saved)
	preload("res://audio/ui_audio.gd").silence_all(self)
	await _wait(0.4)
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _button(text: String) -> Button:
	var found: Array = current_scene.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.text == text and b.is_visible_in_tree())
	return found[0] if not found.is_empty() else null


func _check_menu_music() -> void:
	change_scene_to_file(MENU)
	await scene_changed
	await _wait(0.8)
	music = Music.get_instance()
	_check(music.track == "take_the_lead" and music._players[music._active].playing, "o menu toca Take the Lead")
	_check(music._players[music._active].stream.loop, "em laço")
	_check(is_equal_approx(AudioSettings.get_volume("music"), 0.5), "volume padrão da música: 50%")
	var before: float = music.get_position()
	_button("Áudio").pressed.emit()
	await _wait(0.4)
	_check(current_scene.find_children("*", "HSlider", true, false).size() == 5, "há um controle de música")
	_button("Voltar").pressed.emit()
	await _wait(0.4)
	_check(music.history == ["take_the_lead"] and music.get_position() > before, "abrir e fechar Áudio não reinicia a faixa")


func _bind() -> void:
	scene = current_scene
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	mission = scene.get_node("Plantao")


func _check_opening() -> void:
	_button("Jogar").pressed.emit()
	await scene_changed
	_bind()
	_check(await _until(func() -> bool: return music.track == "texas_techno", 20.0), "a partida começa com Texas Techno")
	var camera: Node = scene.get_node("CameraRig")
	await _wait(0.8)
	_check(camera.is_intro_active() and is_equal_approx(music.duck, 1.0), "a apresentação da van não abaixa a música")
	_check(not music.toast.visible, "sem aviso de faixa durante a apresentação")
	var before: float = music.get_position()
	camera.skip_intro()
	_check(await _until(func() -> bool: return controller.state == State.RUNNING, 8.0), "pulada a apresentação, a van é liberada")
	await _wait(0.5)
	_check(music.history == ["take_the_lead", "texas_techno"] and music.get_position() > before, "pular não reinicia a faixa")
	_check(music.toast.visible and music.toast.get_title() == "Texas Techno", "a rádio anuncia a faixa na condução")
	await _wait(1.0)
	var heard: Array = music._players.filter(func(p: AudioStreamPlayer) -> bool: return p.stream != null)
	_check(heard.size() == 1, "só uma faixa fica carregada")


func _check_playlist() -> void:
	var start: int = music.history.size() - 1
	for i in 15:
		music.skip_track()
		await process_frame
	var played: Array = music.history.slice(start)
	var first: Array = played.slice(0, 8)
	var second: Array = played.slice(8, 16)
	_check(first[0] == "texas_techno" and _all_radio(first), "a primeira rodada toca as oito, sem repetir")
	_check(_all_radio(second), "a segunda rodada reembaralha as oito")
	var repeated: bool = false
	for i in range(1, played.size()):
		repeated = repeated or played[i] == played[i - 1]
	_check(not repeated, "nunca a mesma faixa duas vezes seguidas")
	var current: String = music.track
	music._players[music._active].seek(float(Music.TRACKS[current].end) - Music.CROSSFADE - 0.3)
	_check(await _until(func() -> bool: return music.track != current, 4.0), "perto do fim, a próxima entra sozinha")


func _all_radio(played: Array) -> bool:
	return played.size() == 8 and Music.RADIO.all(func(id: String) -> bool: return played.count(id) == 1)


func _duck_is(value: float) -> bool:
	return await _until(func() -> bool: return is_equal_approx(music.duck, value), 2.0)


func _check_ducking() -> void:
	await _wait(Music.CROSSFADE + 0.3)
	var track: String = music.track
	var full: float = music.get_active_db()
	mission.sequence.open_puzzle(mission.generator)
	_check(await _duck_is(Music.DUCK_PUZZLE), "quebra-cabeça de energia: 30%")
	_check(music.get_active_db() < full - 9.0 and not music.toast.visible, "o volume desce de fato, sem aviso na tela")
	await _until(func() -> bool: return mission.sequence.puzzle != null, 3.0)
	mission.sequence.puzzle.cancelled.emit()
	_check(await _duck_is(1.0), "cancelado, volta a 100%")
	mission.loading.start()
	_check(await _duck_is(Music.DUCK_FILM), "cinematográfica: 20%")
	paused = true
	await _wait(0.5)
	_check(music._players[music._active].playing and is_equal_approx(music.duck, Music.DUCK_FILM), "na pausa a faixa segue, ainda baixa")
	paused = false
	await _wait(0.7)
	mission.loading.skip()
	_check(await _duck_is(1.0), "pulada, volta a 100%")
	mission.view.active = true
	_check(await _duck_is(Music.DUCK_PUZZLE), "pressurização: 30%")
	mission.view.active = false
	_check(await _duck_is(1.0) and music.track == track, "tudo isso sem trocar de faixa")
	await _press_reset()
	_check(music.track == track, "R não mexe na rádio")


func _press_reset() -> void:
	Input.action_press("reset_vehicle")
	await physics_frame
	await physics_frame
	Input.action_release("reset_vehicle")
	await _wait(0.6)


func _check_volume() -> void:
	var bus: int = AudioServer.get_bus_index("Music")
	var ambient: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambient"))
	AudioSettings.set_volume("music", 0.0)
	music.skip_track()
	await _wait(0.6)
	_check(AudioServer.is_bus_mute(bus) and not music.toast.visible, "música em 0%: muda e sem aviso")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambient")), ambient), "o ambiente não muda junto")
	var nature: Node = scene.get_node("SomDaSerra")
	var birds: AudioStreamPlayer = nature._beds.birds
	_check(birds.playing and birds.volume_db < nature.birds_db - 15.0, "pássaros ao fundo, a 15%% (%.1f dB)" % birds.volume_db)
	AudioSettings.set_volume("music", 0.35)
	AudioSettings.save()
	AudioSettings._loaded = false
	AudioSettings.load_and_apply()
	_check(is_equal_approx(AudioSettings.get_volume("music"), 0.35) and not AudioServer.is_bus_mute(bus), "o volume é gravado e volta")


func _check_tips() -> void:
	var tips: Node = mission.get_node("Dicas")
	mission._message_left = 0.0
	tips._wait = 0.0
	tips._driving = 30.0
	van.linear_velocity = -van.global_basis.z * 8.0
	_check(await _until(func() -> bool: return mission._hints.has("turbo"), 1.5), "dica do turbo depois de dirigir um pouco")
	mission._message_left = 0.0
	tips._wait = 0.0
	van.freeze = true
	van.linear_velocity = Vector3.ZERO
	var upright: Transform3D = van.global_transform
	van.global_transform = Transform3D(upright.basis.rotated(upright.basis.z, PI), upright.origin + Vector3.UP)
	_check(await _until(func() -> bool: return mission._hints.has("capotada"), 4.0), "capotada: dica de recuperação")
	_check(not mission.tip("capotada", "de novo"), "cada dica só uma vez")
	_check(not mission.tip("outra", "em cima"), "nada por cima de um recado na tela")
	van.global_transform = upright
	van.freeze = false


func _check_ending() -> void:
	for id: String in ["gerador", "energia", "patio"]:
		mission.points[id].finish()
		await physics_frame
	var point: Node = mission.points.captacao
	point.finish()
	point.finish()
	_check(await _until(func() -> bool: return mission.finale.playing, 3.0), "pressão feita, começa o encerramento")
	_check(await _duck_is(Music.DUCK_FINALE), "encerramento: 17%")
	var results: Node = scene.get_node("SessionResults")
	await _wait(0.8)
	mission.finale.skip()
	_check(await _until(func() -> bool: return results.visible, 4.0), "o relatório abre")
	_check(await _until(func() -> bool: return music.track == Music.ENDING_TRACK, 3.0), "e o saxofone entra")
	await _wait(0.4)
	_check(is_equal_approx(music.duck, 1.0) and music._players[music._active].stream.loop and not music.toast.visible, "a pleno volume, em laço, sem aviso de rádio")
	_check(await _until(func() -> bool: return mission.pump.hush_db < -30.0, 4.0), "atrás do relatório, a água e as bombas recuam")
	results.show_all()
	await _wait(0.5)
	var text: String = results.credits.get_all_text()
	_check(results.has_entry("elapsed_time") and results.credits.running, "estatísticas na tela e créditos subindo")
	_check("Luciano Ludwig Heling" in text and "Take the Lead" in text and "StockTune" in text and text.ends_with("Obrigado por jogar!"), "créditos com autor, músicas e agradecimento")
	var starts: int = music.history.size()
	results._credits_button.pressed.emit()
	await _wait(0.2)
	_check(not results.credits.running and results._credits_button.text == "Rever créditos", "os créditos podem ser pulados")
	results._credits_button.pressed.emit()
	await _wait(0.2)
	_check(results.credits.running and music.history.size() == starts, "e revistos, sem reiniciar a música")


func _check_leaving() -> void:
	var results: Node = scene.get_node("SessionResults")
	results._restart.pressed.emit()
	await scene_changed
	_bind()
	_check(await _until(func() -> bool: return music.track == "texas_techno", 20.0), "Jogar novamente: Texas Techno")
	_check(music.get_position() < 3.0, "do começo (%.1f s)" % music.get_position())
	_check(is_zero_approx(mission.pump.hush_db), "e a instalação volta ao volume normal")
	await _wait(0.5)
	scene.get_node("CameraRig").skip_intro()
	await _until(func() -> bool: return controller.state == State.RUNNING, 8.0)
	scene.get_node("PauseMenu").return_to_menu()
	await scene_changed
	await _wait(1.5)
	_check(music.track == "take_the_lead" and is_equal_approx(music.duck, 1.0), "menu principal: Take the Lead, volume normal")
