extends SceneTree
## Teste focal do cabo de reboque e da caçamba (WP-07), sem frameworks:
##   godot --headless --path game --script res://tests/reboque_test.gd
## Confere o engate, o que o solta (jogador, R, van tombada, tranco, objeto perdido), que a caçamba
## só sai pela física e que dá para se recuperar de usos errados. Conferir o log por ERROR e WARNING.

const PLANTAO := "res://scenes/serra_plantao.tscn"
const State := preload("res://scripts/session_controller.gd").State
const Cable := preload("res://scripts/tow/tow_cable.gd")
const Site := preload("res://scripts/serra_yard_site.gd")
const ACTIONS: Array[String] = ["accelerate", "reverse", "steer_left", "steer_right", "interact", "reset_vehicle", "turbo"]

var _failures: Array[String] = []
var _releases: Array[String] = []
var scene: Node3D
var van: RigidBody3D
var controller: Node
var mission: Node
var bay: Node3D
var cable: Node3D
var skip: RigidBody3D
var pad := Vector3.ZERO
## Lugar inicial da caçamba, ao nível do chão do complexo.
var home_spot := Vector3.ZERO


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


# Põe a van parada em relação ao lugar da caçamba, com +x apontando para fora do pátio de carga
# (posições e direções viram meia volta para o mundo, onde a entrada olha para oeste).
func _park(local: Vector3, forward: Vector3, basis_override: Variant = null) -> void:
	_release()
	van.freeze = true
	var basis: Basis = Basis.looking_at(Vector3(-forward.x, forward.y, -forward.z)) if basis_override == null else basis_override
	van.global_transform = Transform3D(basis, home_spot + Vector3(-local.x, 0.55, -local.z))
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.reset_physics_interpolation()
	await physics_frame
	van.freeze = false
	await _frames(40)


func _fresh() -> void:
	_release()
	cable.release("fim")
	skip.send_home()
	await _frames(30)


# Engata diante da caçamba e puxa de ré (ou de frente, com turbo) até liberar. Devolve o tempo.
func _pull_out(forward_turbo: bool) -> float:
	await _fresh()
	if forward_turbo:
		await _park(Vector3(5.4, 0.0, 0.0), Vector3.RIGHT)
	else:
		await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	await _tap("interact")
	if not cable.is_attached():
		return -1.0
	Input.action_press("accelerate" if forward_turbo else "reverse")
	if forward_turbo:
		Input.action_press("turbo")
	var start: int = Engine.get_physics_frames()
	var cleared: bool = await _until(func() -> bool: return bay.clear, 10.0)
	var seconds: float = (Engine.get_physics_frames() - start) / 60.0
	_release()
	await _frames(60)
	return seconds if cleared else -1.0


func _run() -> void:
	print("== Cabo de reboque (Godot %s) ==" % Engine.get_version_info().string)
	change_scene_to_file(PLANTAO)
	await scene_changed
	scene = current_scene
	van = scene.get_node("VanPrototype")
	controller = scene.get_node("SessionController")
	mission = scene.get_node("Plantao")
	await _until(func() -> bool: return controller.state == State.RUNNING, 8.0)
	await _frames(30)
	bay = mission.bay
	cable = mission.cable
	skip = bay.skip
	pad = bay.global_position
	home_spot = pad + Vector3(Site.SKIP_START.x, 0.0, Site.SKIP_START.z)
	cable.released.connect(func(reason: String, _seconds: float, _moved: float) -> void: _releases.append(reason))
	await _check_attach()
	await _check_pull()
	await _check_releases()
	await _check_recoveries()
	_release()
	# Sai pelo menu, para o motor não acusar sons e recursos ainda em uso.
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	await _frames(10)
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.4).timeout
	print("== %d falha(s) ==" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _check_attach() -> void:
	_check(skip.mass > 500.0 and skip.hooks.size() == 2 and cable.get_node_or_null("Cinta") != null, "caçamba pesada com dois olhais e cabo montado")
	await _park(Vector3(12.0, 0.0, 10.0), Vector3.LEFT)
	await _tap("interact")
	_check(not cable.is_attached() and not cable.can_attach(), "longe do olhal não engata")
	# Passando depressa não engata.
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	van.linear_velocity = Vector3(8.0, 0.0, 0.0)
	await _frames(1)
	_check(not cable.can_attach(), "em velocidade não há engate")
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	_check(cable.can_attach(), "parada junto ao olhal, dá para engatar")
	await _tap("interact")
	_check(cable.is_attached() and cable.front and cable.get_node("Cinta").visible, "engata pelo engate mais próximo (frente)")
	_check(cable.length >= Cable.LENGTH_MIN and cable.length <= Cable.LENGTH_MAX, "comprimento dentro dos limites (%.1f m)" % cable.length)
	await _frames(60)
	_check(cable.tension == 0.0, "cabo frouxo não puxa")
	var home: Vector3 = skip.global_position
	await _tap("interact")
	_check(not cable.is_attached() and not cable.get_node("Cinta").visible and skip.global_position.distance_to(home) < 0.05, "E solta sem mexer no objeto")
	await _park(Vector3(5.4, 0.0, 0.0), Vector3.RIGHT)
	await _tap("interact")
	_check(cable.is_attached() and not cable.front, "de costas, engata na traseira")
	cable.release("fim")
	# Com o jogo pausado ou sem comando, o botão não faz nada.
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	van.set_player_input_enabled(false)
	await _tap("interact")
	_check(not cable.is_attached(), "sem comando do jogador não engata")
	van.set_player_input_enabled(true)


func _check_pull() -> void:
	# Só o motor, sem cabo, não empurra a caçamba para dentro.
	await _fresh()
	var home: Vector3 = skip.global_position
	await _park(Vector3(12.4, 0.0, 0.0), Vector3.LEFT)
	Input.action_press("accelerate")
	Input.action_press("turbo")
	await _frames(200)
	_release()
	await _frames(90)
	_check(skip.global_position.distance_to(home) < 0.5 and not bay.clear, "pancada com turbo não abre a passagem (%.2f m)" % skip.global_position.distance_to(home))
	var reverse: float = await _pull_out(false)
	_check(reverse > 0.0 and reverse < 6.0, "de ré, a caçamba sai em poucos segundos (%.1f s)" % reverse)
	_check(skip.global_basis.y.y > 0.98 and van.global_basis.y.y > 0.95, "nada tomba durante o reboque")
	var settled: bool = await _until(func() -> bool: return skip.linear_velocity.length() < 0.3, 6.0)
	_check(settled, "solta o acelerador, o atrito para a caçamba")
	cable.release("fim")
	var boosted: float = await _pull_out(true)
	_check(boosted > 0.0 and boosted < reverse, "de frente com turbo é mais rápido (%.1f s)" % boosted)
	cable.release("fim")
	await _check_side_pull()


# Puxar de lado também funciona, e o objeto gira conforme o olhal. A van abre um arco largo: no pátio
# ela raspa um prédio, e o teste passava a medir a batida. Aqui o ensaio é num piso próprio, plano e
# vazio, 40 m acima, com a caçamba e a van na mesma posição relativa.
func _check_side_pull() -> void:
	await _fresh()
	var lift := Vector3(0.0, 40.0, 0.0)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	shape.shape = box
	floor_body.add_child(shape)
	scene.add_child(floor_body)
	floor_body.global_position = home_spot + lift + Vector3.DOWN * 0.5
	var rest: Transform3D = skip.global_transform.translated(lift)
	PhysicsServer3D.body_set_state(skip.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, rest)
	skip.global_transform = rest
	skip.reset_physics_interpolation()
	home_spot += lift
	await _park(Vector3(3.85, 0.0, 0.0), Vector3.BACK)
	await _tap("interact")
	var home: Vector3 = skip.global_position
	var turned: float = skip.rotation.y
	van.contact_monitor = true
	van.max_contacts_reported = 16
	var others: Dictionary = {}
	Input.action_press("accelerate")
	for i in 200:
		await physics_frame
		for body: Node in van.get_colliding_bodies():
			if body != skip and body != floor_body:
				others[String(body.name)] = true
	_release()
	_check(others.is_empty(), "ensaio lateral livre de obstáculos: %s" % str(others.keys()))
	_check(skip.global_position.distance_to(home) > 1.0 and absf(angle_difference(turned, skip.rotation.y)) > 0.2, "puxada de lado arrasta e gira a caçamba (%.1f m)" % skip.global_position.distance_to(home))
	_check(van.global_basis.y.y > 0.9 and skip.global_position.y < home.y + 0.3 and skip.global_position.y > home.y - 0.3, "sem forças absurdas: ninguém voa nem afunda (van %.3f, caçamba %+.2f m)" % [van.global_basis.y.y, skip.global_position.y - home.y])
	van.contact_monitor = false
	cable.release("fim")
	home_spot -= lift
	await _park(Vector3(12.0, 0.0, 10.0), Vector3.LEFT)
	floor_body.queue_free()
	await _fresh()


func _check_releases() -> void:
	await _fresh()
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	await _tap("interact")
	_releases.clear()
	await _tap("reset_vehicle")
	await _frames(30)
	_check(_releases == ["reposicionada"] and not cable.is_attached(), "R solta o cabo: %s" % str(_releases))
	# Van tombada.
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	await _tap("interact")
	_releases.clear()
	van.global_transform = Transform3D(van.global_basis.rotated(van.global_basis.z.normalized(), PI * 0.75), van.global_position + Vector3.UP * 0.6)
	await _frames(90)
	_check(_releases.size() == 1 and _releases[0] in ["capotada", "reposicionada"] and not cable.is_attached(), "van tombada solta o cabo: %s" % str(_releases))
	await _tap("interact")
	_check(not cable.is_attached(), "tombada não engata")
	# Tranco absurdo: o gancho escapa em vez de explodir a física.
	await _fresh()
	await _park(Vector3(5.4, 0.0, 0.0), Vector3.RIGHT)
	await _tap("interact")
	_releases.clear()
	van.linear_velocity = Vector3(-52.0, 0.0, 0.0)
	await _frames(30)
	_check(_releases == ["rompeu"], "tranco extremo escapa o gancho: %s" % str(_releases))
	_check(skip.linear_velocity.length() < 25.0, "a caçamba não é arremessada (%.1f m/s)" % skip.linear_velocity.length())
	# Objeto perdido: volta ao lugar e o cabo solta.
	await _fresh()
	var home: Vector3 = skip.global_position
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	await _tap("interact")
	_releases.clear()
	skip.global_position = home + Vector3(0.0, -40.0, 0.0)
	await _frames(20)
	_check(skip.global_position.distance_to(home) < 0.6 and _releases == ["voltou"], "caçamba sumida volta para casa e o cabo solta: %s" % str(_releases))
	# Pausa congela o reboque.
	await _fresh()
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	await _tap("interact")
	Input.action_press("reverse")
	await _frames(80)
	var pause_menu: Node = scene.get_node("PauseMenu")
	pause_menu.open()
	var during: Vector3 = skip.global_position
	await create_timer(0.5).timeout
	_check(paused and skip.global_position == during and cable.is_attached(), "a pausa congela o reboque")
	pause_menu.resume()
	_release()
	cable.release("fim")


func _check_recoveries() -> void:
	# Puxar antes da hora é permitido e não adianta a missão.
	await _fresh()
	var seconds: float = await _pull_out(false)
	_check(seconds > 0.0 and mission.get_current_service() == "gerador" and controller.get_results().services_completed == 0, "abrir a passagem fora de ordem não avança a missão")
	cable.release("fim")
	# Arrastada de volta para a entrada, dá para puxar de novo.
	_check(bay.clear, "passagem segue aberta")
	skip.global_position = pad + Site.SKIP_START
	skip.linear_velocity = Vector3.ZERO
	await _frames(40)
	_check(not bay.clear, "voltando para a entrada, a passagem conta como travada")
	await _park(Vector3(5.2, 0.0, 0.0), Vector3.LEFT)
	await _tap("interact")
	_check(cable.is_attached(), "engata de novo onde ela estiver")
	Input.action_press("reverse")
	var again: bool = await _until(func() -> bool: return bay.clear, 10.0)
	_release()
	_check(again, "e puxa de novo")
	cable.release("fim")
	# Puxada torta, de ré, com a van bem para o lado.
	await _fresh()
	var stuck_home: Vector3 = skip.global_position
	await _park(Vector3(3.15, 0.0, 4.4), Vector3(-0.55, 0.0, -0.84).normalized())
	await _tap("interact")
	_check(cable.is_attached(), "engata de través")
	Input.action_press("reverse")
	var freed: bool = await _until(func() -> bool: return skip.global_position.distance_to(stuck_home) > 1.5, 18.0)
	_release()
	_check(freed, "mesmo puxando torto de ré, a caçamba acaba saindo (%.1f m)" % skip.global_position.distance_to(stuck_home))
	cable.release("fim")
	# Presa por dentro: o motor consegue empurrar a caçamba para fora.
	await _fresh()
	await _park(Vector3(-6.0, 0.0, 0.0), Vector3.RIGHT)
	var home: Vector3 = skip.global_position
	Input.action_press("accelerate")
	var pushed: bool = await _until(func() -> bool: return skip.global_position.x < home.x - 1.5, 8.0)
	_release()
	_check(pushed, "preso no pátio de carga, dá para empurrar a caçamba para fora")
	# Sair de ré atravessado não engancha em nada.
	await _fresh()
	skip.global_position = home + Vector3(-8.0, 0.0, -12.0)
	await _frames(20)
	for case: Array in [[20.0, -0.7], [-25.0, 0.7], [28.0, 0.0]]:
		await _park(Vector3(-4.6, 0.0, case[1]), Vector3.LEFT.rotated(Vector3.UP, deg_to_rad(case[0])))
		Input.action_press("reverse")
		var out: bool = await _until(func() -> bool: return van.global_position.x < home.x - 2.9, 8.0)
		_release()
		_check(out, "sai de ré do pátio de carga a %+.0f graus" % case[0])
	# De frente com turbo contra a doca: o batente segura a van no chão.
	await _park(Vector3(-2.0, 0.0, 0.0), Vector3.LEFT)
	Input.action_press("accelerate")
	Input.action_press("turbo")
	await _frames(200)
	_release()
	await _frames(60)
	var reached: float = van.global_position.x - pad.x
	_check(van.global_basis.y.y > 0.95 and van.global_position.y < pad.y + 1.0 and reached < Site.DOCK_X, "turbo contra a doca não sobe na plataforma (x %.1f)" % reached)
	# De frente na parede de contêineres, com turbo: nada de subir por ela; o jogo lembra do R e a ré resolve.
	var notes: Array[String] = []
	mission.message_posted.connect(func(text: String, _seconds: float) -> void: notes.append(text))
	# A dica vale uma vez por partida e pode já ter saído nos ensaios anteriores.
	mission._hints.erase("presa")
	await _park(Vector3(-8.0, 0.0, 0.0), Vector3.FORWARD)
	Input.action_press("accelerate")
	Input.action_press("turbo")
	await _frames(540)
	_release()
	_check(notes.any(func(text: String) -> bool: return text.begins_with("Presa?")), "encostada na parede, o jogo lembra de como reposicionar")
	var against: Vector3 = van.global_position
	Input.action_press("reverse")
	var back: bool = await _until(func() -> bool: return van.global_position.distance_to(against) > 4.0, 6.0)
	_release()
	_check(back and van.global_basis.y.y > 0.9, "e sai de ré sem R")
