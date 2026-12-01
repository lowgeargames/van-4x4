extends SceneTree
## Teste focal das preferências de exibição (WP-06.1), sem frameworks:
##   godot --headless --path game --script res://tests/display_test.gd
## Validação, gravação, escolha de monitor e resolução, limite de FPS e a confirmação com reversão.
## Sem janela nada muda de verdade na tela: modos e monitores se conferem com janela.
## As preferências de quem roda são guardadas e devolvidas. Olhar o log por ERROR e WARNING.

const Display := preload("res://scripts/display_settings.gd")
const InputDevice := preload("res://scripts/ui/input_device.gd")

const SETTINGS := "user://settings.cfg"
const SCRATCH := "user://teste_exibicao.cfg"
const MENU := "res://scenes/main_menu.tscn"

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	_failures += 0 if condition else 1
	print("[ok]    " if condition else "[FALHA] ", message)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		event.device = 0
		Input.parse_input_event(event)
		await _frames(3)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(3)


func _write(path: String, bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		DirAccess.remove_absolute(path)
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _run() -> void:
	print("== Exibição (Godot %s) ==" % Engine.get_version_info().string)
	var saved: PackedByteArray = FileAccess.get_file_as_bytes(SETTINGS)
	_check_values()
	_check_files()
	_check_screens()
	await _check_page()
	_write(SETTINGS, saved)
	DirAccess.remove_absolute(SCRATCH)
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.4).timeout
	print("Exibição: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check_values() -> void:
	var fresh: Dictionary = Display.defaults()
	_check(fresh.mode == Display.FULLSCREEN and fresh.vsync and fresh.fps == Display.FPS_UNLIMITED and fresh.resolution == Vector2i.ZERO, "padrão: tela cheia, nativa, V-Sync, sem limite")
	var bad: Dictionary = Display.sanitize({"mode": 7, "resolution": Vector2i(10, 10), "monitor": -5, "vsync": "sim", "fps": 77, "monitor_size": "x"})
	_check(bad == fresh, "valores inválidos caem no padrão")
	var partial: Dictionary = Display.sanitize({"mode": "windowed", "fps": 144, "desconhecido": 1})
	_check(partial.mode == Display.WINDOWED and partial.fps == 144 and partial.vsync and not partial.has("desconhecido"), "arquivo incompleto completa com o padrão")
	_check(Display.sanitize({"mode": null, "resolution": "1920x1080"}) == fresh, "tipos errados não passam")


func _check_files() -> void:
	DirAccess.remove_absolute(SCRATCH)
	_check(Display.load_saved(SCRATCH) == Display.defaults(), "sem arquivo, padrão")
	var other := ConfigFile.new()
	other.set_value("audio", "master", 0.4)
	other.save(SCRATCH)
	var wanted: Dictionary = Display.defaults()
	wanted.merge({"mode": Display.WINDOWED, "resolution": Vector2i(1600, 900), "monitor": 1, "monitor_size": Vector2i(1920, 1080), "monitor_position": Vector2i(2560, 0), "vsync": false, "fps": Display.FPS_MONITOR}, true)
	Display.save(wanted, SCRATCH)
	var read: Dictionary = Display.load_saved(SCRATCH)
	_check(read == wanted, "gravar e reler")
	var check := ConfigFile.new()
	check.load(SCRATCH)
	_check(is_equal_approx(check.get_value("audio", "master"), 0.4), "os volumes continuam no arquivo")
	check.set_value("display", "fps", 1000)
	check.set_value("display", "mode", "holograma")
	check.save(SCRATCH)
	read = Display.load_saved(SCRATCH)
	_check(read.fps == Display.FPS_UNLIMITED and read.mode == Display.FULLSCREEN and read.resolution == Vector2i(1600, 900), "só o que está errado volta ao padrão")


func _check_screens() -> void:
	var main := {"size": Vector2i(2560, 1440), "position": Vector2i(0, 0), "usable": Vector2i(2560, 1380), "refresh": 180.0}
	var side := {"size": Vector2i(1920, 1080), "position": Vector2i(2560, 0), "usable": Vector2i(1920, 1032), "refresh": 60.0}
	var two: Array[Dictionary] = [main, side]
	var one: Array[Dictionary] = [main]
	var chosen: Dictionary = Display.with_monitor(Display.defaults(), 1, two)
	_check(Display.find_monitor(chosen, two, 0) == 1, "monitor salvo é reconhecido")
	_check(Display.find_monitor(chosen, one, 0) == 0, "monitor desligado volta ao principal")
	var swapped: Array[Dictionary] = [side, main]
	_check(Display.find_monitor(chosen, swapped, 1) == 0, "reconhecido mesmo mudando de número")
	var other: Array[Dictionary] = [main, {"size": Vector2i(1280, 1024), "position": Vector2i(2560, 0), "usable": Vector2i(1280, 984), "refresh": 75.0}]
	_check(Display.find_monitor(chosen, other, 0) == 0, "outro aparelho no mesmo número não herda a escolha")
	var window: Array[Vector2i] = Display.resolutions(Display.WINDOWED, main.size, main.usable)
	_check(window == ([Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)] as Array[Vector2i]), "janela só com o que cabe em 1440p: %s" % str(window))
	var render: Array[Vector2i] = Display.resolutions(Display.FULLSCREEN, main.size, main.usable)
	_check(render[-1] == main.size and render[0] == Vector2i(1280, 720) and render.size() == 4, "3D até a nativa: %s" % str(render))
	var small: Array[Vector2i] = Display.resolutions(Display.WINDOWED, Vector2i(1366, 768), Vector2i(1366, 728))
	_check(not small.is_empty() and small.all(func(s: Vector2i) -> bool: return s.x <= 1348 and s.y <= 681), "tela pequena ainda tem uma janela que cabe: %s" % str(small))
	var tall: Array[Vector2i] = Display.resolutions(Display.WINDOWED, Vector2i(1920, 1200), Vector2i(1920, 1152))
	_check(Vector2i(1440, 900) in tall and Vector2i(2560, 1080) not in tall, "16:10 ganha janelas 16:10: %s" % str(tall))
	var wide: Array[Vector2i] = Display.resolutions(Display.BORDERLESS, Vector2i(3440, 1440), Vector2i(3440, 1392))
	_check(wide[0] == Vector2i(1720, 720) and wide[-1] == Vector2i(3440, 1440), "ultrawide mantém a proporção: %s" % str(wide))
	var portrait: Array[Vector2i] = Display.resolutions(Display.WINDOWED, Vector2i(1350, 2400), Vector2i(1350, 2340))
	_check(portrait == ([Vector2i(1280, 720)] as Array[Vector2i]), "monitor em pé: %s" % str(portrait))
	_check(Display.pick_resolution(Vector2i(3840, 2160), Display.FULLSCREEN, render, main.usable) == main.size, "resolução indisponível vira a nativa")
	_check(Display.pick_resolution(Vector2i.ZERO, Display.WINDOWED, window, main.usable) == Vector2i(1600, 900) or Display.pick_resolution(Vector2i.ZERO, Display.WINDOWED, window, main.usable) == Vector2i(1920, 1080), "janela padrão folgada")
	_check(is_equal_approx(Display.render_scale(Display.FULLSCREEN, Vector2i(1280, 720), main.size), 0.5) and Display.render_scale(Display.WINDOWED, Vector2i(1280, 720), main.size) == 1.0, "escala do 3D")
	var fps: Array[int] = Display.fps_options(180.0)
	_check(Display.FPS_MONITOR in fps and fps[-1] == Display.FPS_UNLIMITED and 240 in fps, "limites oferecidos")
	_check(Display.FPS_MONITOR not in Display.fps_options(-1.0), "sem taxa conhecida, sem a opção do monitor")
	_check(Display.fps_limit(Display.FPS_MONITOR, 179.95) == 180 and Display.fps_limit(90, 60.0) == 90 and Display.fps_limit(Display.FPS_UNLIMITED, 60.0) == 0, "valor aplicado")


func _check_page() -> void:
	DirAccess.remove_absolute(SETTINGS)
	Display.current = {}
	Display._started = false
	change_scene_to_file(MENU)
	await scene_changed
	await _frames(10)
	var physics: int = Engine.physics_ticks_per_second
	var menu: Node = current_scene
	var opener: Button = menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Exibição")[0]
	opener.pressed.emit()
	await _frames(5)
	var panel: Node = menu.find_children("*", "VBoxContainer", true, false).filter(func(n: Node) -> bool: return n.has_method("first_row"))[0]
	_check(root.gui_get_focus_owner() == panel.mode_row, "abre na primeira opção")
	_check(panel.mode_row.choices.size() == 3 and not panel.monitor_row.visible and panel.resolution_row.caption == "Resolução do 3D", "três modos; um monitor só não mostra a escolha")
	# Navegação e troca de valor pelo controle e pelo teclado.
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(panel.mode_row.get_value_text() == "Janela sem bordas", "direcional troca o valor")
	await _key(KEY_LEFT)
	_check(panel.mode_row.get_value_text() == "Tela cheia", "setas também")
	for i in 3:
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(root.gui_get_focus_owner() == panel.fps_row, "direcional desce pelas linhas")
	panel.fps_row.set_choices(panel.fps_row.choices, 0)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(panel.pending.fps == 60 and Engine.max_fps == 0, "escolher não aplica")
	panel.vsync_row.step(1)
	panel.apply_button.pressed.emit()
	await _frames(3)
	_check(Engine.max_fps == 60 and panel.dialog == null and Display.load_saved().fps == 60 and not Display.load_saved().vsync, "V-Sync e FPS aplicam e gravam sem pergunta")
	_check(Engine.physics_ticks_per_second == physics, "a física não muda com o limite")
	# Mudança de modo: pergunta, com o caminho seguro em foco.
	panel.mode_row.step(-1)
	panel.apply_button.pressed.emit()
	await _frames(5)
	_check(panel.dialog != null and root.gui_get_focus_owner() == panel.dialog.revert_button, "modo pede confirmação, foco em Reverter")
	_check(Display.load_saved().mode == Display.FULLSCREEN, "nada gravado antes de confirmar")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	_check(root.gui_get_focus_owner() == panel.dialog.keep_button, "direcional vai a Manter")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check(root.gui_get_focus_owner() == panel.dialog.keep_button, "o foco não escapa para trás")
	panel.dialog.remaining = 0.2
	await create_timer(0.5).timeout
	_check(panel.dialog == null and Display.current.mode == Display.FULLSCREEN and Display.load_saved().mode == Display.FULLSCREEN, "sem resposta, volta sozinha")
	_check(panel.mode_row.get_value_text() == "Tela cheia", "a tela mostra o que voltou")
	for way: String in ["ESC", "B", "Reverter"]:
		panel.mode_row.step(-1)
		panel.apply_button.pressed.emit()
		await _frames(5)
		if way == "ESC":
			await _key(KEY_ESCAPE)
		elif way == "B":
			await _pad(JOY_BUTTON_B)
		else:
			await _pad(JOY_BUTTON_A)
		await _frames(3)
		_check(panel.dialog == null and Display.current.mode == Display.FULLSCREEN and panel.is_visible_in_tree(), "%s reverte e continua na página" % way)
	panel.mode_row.step(-1)
	panel.apply_button.pressed.emit()
	await _frames(5)
	panel.dialog.keep_button.pressed.emit()
	await _frames(3)
	_check(Display.load_saved().mode == Display.WINDOWED, "Manter grava")
	panel.restore_button.pressed.emit()
	await _frames(5)
	_check(panel.dialog != null, "restaurar padrões também confirma a mudança de modo")
	panel.dialog.keep_button.pressed.emit()
	await _frames(3)
	var restored: Dictionary = Display.load_saved()
	_check(restored == Display.defaults() and Engine.max_fps == 0, "padrões restaurados e gravados")
	# Resolução interna menor.
	panel.resolution_row.step(-1)
	panel.apply_button.pressed.emit()
	await _frames(3)
	if panel.dialog != null:
		panel.dialog.keep_button.pressed.emit()
		await _frames(3)
	_check(root.scaling_3d_scale <= 1.0 and Display.load_saved().resolution == Display.current.resolution, "resolução interna aplicada (%.2f)" % root.scaling_3d_scale)
	# Sair da página sem aplicar descarta.
	panel.mode_row.step(1)
	await _key(KEY_ESCAPE)
	await _frames(5)
	opener.pressed.emit()
	await _frames(5)
	_check(panel.pending == Display.current, "o que não foi aplicado é descartado")
	# Sair da cena com a pergunta aberta não grava.
	panel.mode_row.step(1)
	var before: Dictionary = Display.load_saved()
	panel.apply_button.pressed.emit()
	await _frames(5)
	change_scene_to_file(MENU)
	await scene_changed
	await _frames(5)
	_check(Display.load_saved() == before and Display.current.mode == before.mode, "pergunta abandonada: vale o anterior")
	root.scaling_3d_scale = 1.0
	Engine.max_fps = 0
