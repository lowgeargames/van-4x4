extends SceneTree
## Teste focal da apresentação da van (WP-06.1), sem frameworks:
##   godot --headless --path game --script res://tests/intro_test.gd
## Sem janela valem a ordem, a trajetória, o que fica parado e contado, pular, pausar, reiniciar e
## voltar ao menu. Composição e obstruções se conferem com janela. Olhar o log por ERROR e WARNING.

const LoadingScreen := preload("res://scripts/ui/loading_screen.gd")
const CameraIntro := preload("res://scripts/camera_intro.gd")
const State := preload("res://scripts/session_controller.gd").State

const MENU := "res://scenes/main_menu.tscn"
const PLANTAO := "res://scenes/serra_plantao.tscn"

var _checks: int = 0
var _failures: int = 0
var scene: Node
var rig: Node
var van: RigidBody3D
var controller: Node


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


func _until(predicate: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await process_frame
	return predicate.call()


func _pad(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.device = 0
	Input.parse_input_event(event)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


# Abre a missão como o menu (ou como um reinício) e espera a apresentação começar.
func _open(again: bool = false) -> bool:
	var old: int = current_scene.get_instance_id() if current_scene != null else 0
	if again:
		LoadingScreen.restart(self)
	else:
		LoadingScreen.change_scene(self, PLANTAO)
	if not await _until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old and current_scene.name == "SerraPlantao", 20.0):
		return false
	scene = current_scene
	rig = scene.get_node("CameraRig")
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	return await _until(func() -> bool: return rig.is_intro_active() and not LoadingScreen.is_covering(), 10.0)


func _hud_hidden() -> bool:
	return ["DrivingHUD", "ObjectiveUI", "StuntRewards"].all(func(n: String) -> bool: return not scene.get_node(n).visible)


func _run() -> void:
	print("== Apresentação da van (Godot %s) ==" % Engine.get_version_info().string)
	_check_path()
	change_scene_to_file(MENU)
	await scene_changed
	await _frames(5)
	await _check_full()
	await _check_skip()
	await _check_restart_and_menu()
	preload("res://audio/ui_audio.gd").silence_all(self)
	await _wait(0.4)
	print("Apresentação: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


# A trajetória em campo aberto: esquerda, frente, direita e traseira, na orientação da van.
func _check_path() -> void:
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	for yaw: float in [0.0, 2.1]:
		var van_pose := Transform3D(Basis(Vector3.UP, yaw), Vector3(10.0, 2.0, -4.0))
		var rig_pose := Transform3D(Basis(Vector3.UP, yaw), van_pose * Vector3(0.0, 4.0, 8.0))
		var intro := CameraIntro.new()
		intro.setup(space, van_pose, [] as Array[RID], false)
		var sides: Dictionary = {}
		var closest: float = 99.0
		var biggest: float = 0.0
		var last := Vector3.INF
		var result: Array = []
		while not intro.is_done():
			result = intro.advance(1.0 / 60.0, rig_pose, 75.0)
			var local: Vector3 = van_pose.affine_inverse() * (result[0] as Transform3D).origin
			closest = minf(closest, Vector2(local.x, local.z).length())
			if last != Vector3.INF:
				biggest = maxf(biggest, last.distance_to((result[0] as Transform3D).origin))
			last = (result[0] as Transform3D).origin
			var progress: float = intro.get_progress()
			if progress <= 0.02:
				sides.start = local
			if local.z < 0.0 and absf(local.x) < 0.6:
				sides.front = local
			if local.x > 5.0 and absf(local.z) < 0.6:
				sides.right = local
		_check(sides.has("start") and sides.start.x < -5.0 and absf(sides.start.z) < 1.0 and sides.has("front") and sides.has("right"), "esquerda, frente e direita da van (rumo %.1f)" % yaw)
		_check((result[0] as Transform3D).is_equal_approx(rig_pose) and is_equal_approx(result[1], 75.0), "termina exatamente na pose e abertura de condução")
		_check(closest > 4.1 and biggest < 0.3, "nunca perto da van (%.1f m) e sem saltos (%.2f m por quadro)" % [closest, biggest])
	var short := CameraIntro.new()
	short.setup(space, Transform3D.IDENTITY, [] as Array[RID], true)
	_check(short.get_duration() < 3.0 and CameraIntro.DURATION >= 4.0 and CameraIntro.DURATION <= 6.0, "volta completa de %.1f s; reinício de %.1f s" % [CameraIntro.DURATION, short.get_duration()])


func _check_full() -> void:
	_check(await _open(), "a missão abre na apresentação")
	var camera: Camera3D = rig.get_node("FollowCamera")
	var start: Vector3 = van.global_position
	_check(controller.state == State.COUNTDOWN and not van.player_input_enabled and _hud_hidden(), "sem comando e sem HUD")
	_check(scene.get_node_or_null("SessionUI") == null and scene.find_children("*", "Label", true, false).all(func(l: Label) -> bool: return not l.text.to_upper().begins_with("VAI")), "nenhum \"Vai\" na tela")
	var local: Vector3 = van.global_transform.affine_inverse() * camera.global_position
	_check(local.x < -4.0, "começa à esquerda da van (%.1f)" % local.x)
	_check(scene.get_node("VanPrototype/VanAudio").engine_enabled, "motor em marcha lenta")
	await _wait(1.0)
	var pause: Node = scene.get_node("PauseMenu")
	var progress: float = rig.get_intro().get_progress()
	_check(pause.can_pause() and pause.open(), "dá para pausar durante a apresentação")
	await _wait(0.6)
	_check(is_equal_approx(rig.get_intro().get_progress(), progress), "pausada, a câmera espera")
	pause.resume()
	await _frames(3)
	_check(_hud_hidden() and not van.player_input_enabled, "continuar não entrega o controle antes")
	var started: int = Time.get_ticks_msec()
	_check(await _until(func() -> bool: return controller.state == State.RUNNING, 8.0), "termina sozinha")
	var took: float = (Time.get_ticks_msec() - started) / 1000.0 + 1.0
	_check(took > 4.0 and took < 7.0, "duração total de %.1f s" % took)
	var data: Dictionary = controller.get_results()
	_check(controller.elapsed_time < 0.2 and data.distance < 0.1 and data.points == 0 and data.services_completed == 0 and data.recoveries == 0, "contadores começam só agora")
	_check(van.global_position.distance_to(start) < 0.15 and scene.get_node("VanPrototype/VanAudio").impacts.counts.landing == 0 and scene.get_node("VanPrototype/VanAudio").impacts.counts.hit == 0, "van parada, sem impactos")
	await _frames(5)
	_check(van.player_input_enabled and not rig.is_intro_active() and scene.get_node("DrivingHUD").visible and scene.get_node("ObjectiveUI").visible and scene.get_node_or_null("SessionController/IntroOverlay") == null, "controle e HUD entregues")


func _check_skip() -> void:
	for skip: String in ["A", "Enter"]:
		change_scene_to_file(MENU)
		await scene_changed
		await _frames(5)
		await _open()
		await _wait(0.5)
		if skip == "A":
			_pad(JOY_BUTTON_A, true)
		else:
			_key(KEY_ENTER, true)
		await _wait(1.2)
		_check(not rig.is_intro_active() and controller.state == State.COUNTDOWN and not van.player_input_enabled, "pular com %s: câmera na traseira, comando só ao soltar" % skip)
		if skip == "A":
			_pad(JOY_BUTTON_A, false)
		else:
			_key(KEY_ENTER, false)
		_check(await _until(func() -> bool: return controller.state == State.RUNNING, 1.0), "soltar %s libera a van" % skip)
		await _frames(10)
		_check(van.player_input_enabled and not van.turbo_active and controller.elapsed_time < 0.5, "sem turbo acidental nem tempo contado antes")


func _check_restart_and_menu() -> void:
	# Reinício no meio da apresentação: a nova é curta e limpa.
	change_scene_to_file(MENU)
	await scene_changed
	await _frames(5)
	await _open()
	await _wait(0.8)
	var old: int = scene.get_instance_id()
	var pause: Node = scene.get_node("PauseMenu")
	pause.open()
	pause.restart_session()
	_check(not paused, "reiniciar durante a apresentação")
	await _until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old, 20.0)
	scene = current_scene
	rig = scene.get_node("CameraRig")
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	await _until(func() -> bool: return rig.is_intro_active() and not LoadingScreen.is_covering(), 10.0)
	_check(rig.get_intro().get_duration() < 3.0, "reinício usa a volta curta")
	_check(await _until(func() -> bool: return controller.state == State.RUNNING, 5.0) and van.player_input_enabled, "libera depois da volta curta")
	# Voltar ao menu no meio.
	await _open(false)
	await _wait(0.5)
	pause = scene.get_node("PauseMenu")
	pause.open()
	pause.return_to_menu()
	await scene_changed
	await _frames(20)
	_check(current_scene.name == "MainMenu" and not paused and not LoadingScreen.is_covering(), "menu no meio da apresentação")
	_check(root.find_children("IntroOverlay", "", true, false).is_empty(), "nada da apresentação sobra")
	await _open()
	_check(rig.get_intro().get_duration() > 4.0 and not van.player_input_enabled, "jogar de novo volta à apresentação completa")
	_check(await _until(func() -> bool: return controller.state == State.RUNNING, 9.0) and van.player_input_enabled and controller.elapsed_time < 0.5, "e a partida começa normalmente")
	change_scene_to_file(MENU)
	await scene_changed
