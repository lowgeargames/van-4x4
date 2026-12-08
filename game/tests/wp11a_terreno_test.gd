extends SceneTree
## Terreno da Serra no WP-11A e 11A.2: lama na margem da represa, rampas naturais e as quatro RAMPONAS,
## com a van de verdade:
##   godot --headless --path game --script res://tests/wp11a_terreno_test.gd
## Não simula teclado nem mouse do sistema: usa só Input.action_press dentro da Godot.

const SCENE := "res://scenes/serra_exploration.tscn"
const Ramps := preload("res://scripts/serra_ramps.gd")
const Surfaces := preload("res://scripts/serra_surfaces.gd")
const ACTIONS: Array[String] = ["accelerate", "reverse", "steer_left", "steer_right", "reset_vehicle", "turbo", "handbrake"]
const LAKE := Vector2(130.0, 8.0)
const WATER := 35.0
const RAMPONAS: Array[String] = ["rampona_cinza", "forquilha", "cume", "rampona_represa"]

var _failures: Array[String] = []
var scene: Node3D
var van: RigidBody3D
var limits: Node
var surfaces: Surfaces
var results: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	print("[ok]    " if condition else "[FALHA] ", message)
	if not condition:
		_failures.append(message)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _release() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _run() -> void:
	change_scene_to_file(SCENE)
	await scene_changed
	scene = current_scene
	van = scene.get_node("VanPrototype")
	limits = scene.get_node("MapLimits")
	surfaces = Surfaces.new(scene.get_node("World"))
	scene.get_node("StuntRewards/StuntMonitor").stunt_landed.connect(func(result: Dictionary) -> void: results.append(result))
	await _frames(60)
	_check_ramp_table()
	_check_ramp_terrain()
	_check_vegetation()
	_check_shore_map()
	await _check_mud_physics()
	for spec: Dictionary in Ramps.STRUCTURES:
		await _check_structure(spec)
	for spec: Dictionary in Ramps.SPECS + Ramps.STRUCTURES:
		if spec.id in RAMPONAS:
			await _check_jumps(spec)
	await _check_water_exit()
	await _check_recovery()
	_release()
	# O mixer solta os playbacks em outro ciclo: sair com som tocando deixava recursos "em uso".
	preload("res://audio/ui_audio.gd").silence_all(self)
	await create_timer(0.4).timeout
	print("WP-11A terreno: ", _failures.size(), " falha(s)")
	quit(1 if not _failures.is_empty() else 0)


# ---------------------------------------------------------------- tabela e terreno
func _check_ramp_table() -> void:
	var ids: Array = (Ramps.SPECS + Ramps.STRUCTURES).map(func(spec: Dictionary) -> String: return spec.id)
	_check(Ramps.SPECS.size() == 6 and Ramps.STRUCTURES.size() == 2 and RAMPONAS.all(func(id: String) -> bool: return id in ids),
		"6 rampas de terra (2 ramponas) e 2 estruturas: %s" % ", ".join(ids))
	var playground: Array = scene.get_node("Playground").ramps.map(func(ramp: Dictionary) -> String: return ramp.id)
	_check(not ids.has("descida") and not ids.has("encosta") and not ids.has("mirante") and playground == ["rampona_cinza", "rampona_represa"],
		"rampas retiradas não voltaram (natural e montadas: %s)" % ", ".join(playground))


# Nenhum degrau escondido: entre vértices vizinhos (2 m) a altura nunca salta como um muro.
func _check_ramp_terrain() -> void:
	for spec: Dictionary in Ramps.SPECS:
		var forward: Vector2 = Ramps.heading(spec)
		var worst: float = 0.0
		# Nos corredores nivelados só a subida conta: depois da beirada o penhasco é de propósito.
		var steps: int = int(spec.length + (0.0 if spec.has("base") else spec.drop))
		var width: float = spec.half * 1.5 if spec.has("base") else spec.width
		for across: float in [-0.6, 0.0, 0.6]:
			var right: Vector2 = Vector2(-forward.y, forward.x) * across * width * 0.5
			var previous: float = limits.ground_height(spec.pos.x - forward.x * spec.length + right.x, spec.pos.y - forward.y * spec.length + right.y)
			for i in range(1, steps + 1):
				var along: float = -spec.length + i
				var point: Vector2 = spec.pos + forward * along + right
				var h: float = limits.ground_height(point.x, point.y)
				worst = maxf(worst, rad_to_deg(atan(absf(h - previous))))
				previous = h
		_check(worst < (42.0 if spec.has("base") else 32.0), "%s: sem degraus (maior inclinação a cada metro %.1f°)" % [spec.id, worst])


# A mata do gerador não nasce em cima das rampas.
func _check_vegetation() -> void:
	# Sem janela os MultiMeshes não devolvem poses; a conferência fica para a execução com janela.
	if DisplayServer.get_name() == "headless":
		print("[pulado] mata nas rampas (precisa de janela)")
		return
	var inside: int = 0
	var total: int = 0
	for multi: MultiMeshInstance3D in scene.get_node("World/Forest").find_children("*", "MultiMeshInstance3D", true, false):
		for i in multi.multimesh.instance_count:
			var origin: Vector3 = multi.global_transform * multi.multimesh.get_instance_transform(i).origin
			total += 1
			if Ramps.reserved(Vector2(origin.x, origin.z)):
				inside += 1
	_check(total > 2000 and inside == 0, "nada da mata dentro das rampas (%d de %d instâncias)" % [inside, total])


# ---------------------------------------------------------------- lama
# Segue raios a partir do centro do lago até a margem e confere onde a lama está.
func _check_shore_map() -> void:
	var covered: int = 0
	var rays: int = 0
	var widths: Array[float] = []
	var steep: int = 0
	for degrees in range(0, 360, 5):
		var direction := Vector2.from_angle(deg_to_rad(degrees))
		var shore: Vector2 = Vector2.ZERO
		var found: bool = false
		for meters in range(40, 260):
			var point: Vector2 = LAKE + direction * meters
			if limits.ground_height(point.x, point.y) > WATER + 0.25:
				shore = point
				found = true
				break
		if not found:
			continue
		rays += 1
		var edge_slope: float = absf(limits.ground_height(shore.x + direction.x * 3.0, shore.y + direction.y * 3.0) - limits.ground_height(shore.x, shore.y)) / 3.0
		if edge_slope > 0.45:
			steep += 1
		# A lama começa na beira da água e vai até onde a faixa acaba.
		var reach: float = 0.0
		for meters in range(0, 40):
			var point: Vector2 = shore + direction * float(meters)
			if surfaces.mud_at(Vector3(point.x, limits.ground_height(point.x, point.y) + 0.6, point.y)):
				reach = float(meters)
		if reach > 0.0:
			covered += 1
		widths.append(reach)
	widths.sort()
	var median: float = widths[floori(widths.size() / 2.0)]
	_check(rays >= 60 and float(covered) / rays >= 0.85, "lama em quase toda a margem: %d de %d direções (as outras são encostas íngremes: %d)" % [covered, rays, steep])
	_check(median >= 3.0, "faixa com largura útil: mediana %.0f m" % median)
	_check(widths[widths.size() - 1] - widths[1] >= 6.0, "largura variável de %.0f a %.0f m, sem linha uniforme" % [widths[1], widths[widths.size() - 1]])
	# Longe da água não há lama.
	for far in [Vector2(-300, 312), Vector2(334, 93), Vector2(-112, -310), Vector2(16, 103), Vector2(0, -150)]:
		_check(not surfaces.mud_at(Vector3(far.x, limits.ground_height(far.x, far.y) + 0.6, far.y)), "sem lama em %s" % str(far))
	# O banco do vau continua sendo lama, agora pelo piso.
	_check(surfaces.mud_at(Vector3(211.0, limits.ground_height(211.0, 99.0) + 0.6, 99.0)), "banco do vau (211, 99) é lama")
	_check(not surfaces.mud_at(Vector3(211.0, limits.ground_height(211.0, 99.0) + 6.0, 99.0)), "no ar não conta como lama")


func _shore_point(degrees: float, inside: float) -> Vector3:
	var direction := Vector2.from_angle(deg_to_rad(degrees))
	for meters in range(40, 260):
		var point: Vector2 = LAKE + direction * meters
		if limits.ground_height(point.x, point.y) > WATER + 0.25:
			point += direction * inside
			return Vector3(point.x, limits.ground_height(point.x, point.y) + 0.8, point.y)
	return Vector3.ZERO


func _place(at: Vector3, forward: Vector3, velocity: Vector3 = Vector3.ZERO, settle: int = 40) -> void:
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


func _check_mud_physics() -> void:
	var particles: Node = van.find_child("*SurfaceParticles*", true, false)
	for degrees in [20.0, 100.0, 180.0, 250.0, 320.0]:
		var at: Vector3 = _shore_point(degrees, 2.0)
		var outward := Vector3(cos(deg_to_rad(degrees)), 0.0, sin(deg_to_rad(degrees)))
		await _place(at, outward, Vector3.ZERO, 45)
		var ground: String = "?"
		if particles != null and particles.has_method("_ground_at"):
			ground = str(particles._ground_at(van.global_position))
		_check(van.in_mud and not van.in_water, "margem a %d°: a van está na lama (in_mud %s, in_water %s, piso das partículas %s)" % [degrees, van.in_mud, van.in_water, ground])
	# Dentro d'água vale a água e a lama sai.
	await _place(Vector3(LAKE.x, WATER + 2.5, LAKE.y + 30.0), Vector3.LEFT, Vector3.ZERO, 70)
	_check(van.in_water and not van.in_mud, "no lago: água, sem lama")
	# Fora da faixa, terra firme.
	await _place(_shore_point(100.0, 45.0), Vector3.LEFT, Vector3.ZERO, 45)
	_check(not van.in_mud and not van.in_water, "longe da margem: nem lama nem água")
	# Entra e sai da água normalmente: da terra firme, pela lama, para dentro e de volta.
	var start: Vector3 = _shore_point(100.0, 22.0)
	var toward := Vector3(LAKE.x, 0.0, LAKE.y) - start
	toward.y = 0.0
	toward = toward.normalized()
	await _place(start, toward, toward * 6.0, 10)
	var saw_mud: bool = false
	var saw_water: bool = false
	for i in 420:
		Input.action_press("accelerate")
		await physics_frame
		saw_mud = saw_mud or van.in_mud
		saw_water = saw_water or van.in_water
		if saw_water and van.global_position.distance_to(Vector3(LAKE.x, WATER, LAKE.y)) < 100.0:
			break
	_check(saw_mud and saw_water, "indo para a água a van passa pela lama e entra no lago (lama %s, água %s)" % [saw_mud, saw_water])
	_release()
	var turned: Vector3 = -toward
	van.freeze = true
	van.global_transform = Transform3D(Basis.looking_at(turned), van.global_position)
	await _frames(2)
	van.freeze = false
	van.linear_velocity = turned * 4.0
	var left_water: bool = false
	var back_on_mud: bool = false
	for i in 900:
		Input.action_press("accelerate")
		await physics_frame
		if van.in_water:
			left_water = false
		elif not left_water:
			left_water = true
		back_on_mud = back_on_mud or (left_water and van.in_mud)
		if van.global_position.distance_to(start) < 4.0:
			break
	_check(not van.in_water and back_on_mud, "volta do lago: sai da água, pega lama de novo e segue (%s)" % str(van.global_position.snapped(Vector3.ONE * 0.1)))
	_release()


# ---------------------------------------------------------------- saltos nas RAMPONAS
# Aproximação normal e com turbo, com a van de verdade. Pouso em pé não é exigido: capotar faz parte.
func _check_jumps(spec: Dictionary) -> void:
	for run: Array in [["normal", 14.0, false], ["turbo", 22.0, true]]:
		var data: Dictionary = await _jump(spec, run[1], run[2])
		print("        %s %s: beirada %.1f m/s, ar %.2f s, %.0f m, apogeu +%.1f m, %.0f m acima do chão, pontos %d%s" % [
			spec.id, run[0], data.lip_speed, data.air, data.reach, data.apex, data.height, data.scored, ", na água" if data.water else ""])
		_check(data.lip_speed > 15.0, "%s (%s): chega à beirada embalada (%.1f m/s)" % [spec.id, run[0], data.lip_speed])
		_check(data.air > 2.0 and data.reach > 35.0 and data.apex > 4.0, "%s (%s): salto grande (%.1f s, %.0f m)" % [spec.id, run[0], data.air, data.reach])
		_check(data.scored > 0, "%s (%s): o salto pontua (%d)" % [spec.id, run[0], data.scored])
		if run[2]:
			_check(data.turbo_air, "%s: turbo no ar ligado" % spec.id)
			if spec.id == "rampona_cinza":
				_check(data.roll > 1.5, "%s: a van rola no ar quando se pede (%.1f rad/s)" % [spec.id, data.roll])


func _jump(spec: Dictionary, speed: float, turbo: bool) -> Dictionary:
	var forward2: Vector2 = Ramps.heading(spec)
	var forward := Vector3(forward2.x, 0.0, forward2.y)
	var lip := Vector3(spec.pos.x, 0.0, spec.pos.y)
	var from: Vector2 = Ramps.approach(spec, float(spec.length) + float(spec.run))
	# Na altura de repouso (0,6 m): sem queda do teleporte, que quicaria e abriria uma façanha falsa.
	# Primeiro parada, para encerrar o que veio do salto anterior; depois já embalada.
	var start := Vector3(from.x, limits.ground_height(from.x, from.y) + 0.6, from.y)
	await _place(start, forward, Vector3.ZERO, 120)
	await _place(start, forward, forward * speed, 2)
	results.clear()
	var right: Vector3 = forward.cross(Vector3.UP)
	var data := {"lip_speed": 0.0, "air": 0.0, "reach": 0.0, "apex": 0.0, "height": 0.0, "turbo_air": false, "roll": 0.0, "water": false, "scored": 0}
	var takeoff := Vector3.INF
	var air: int = 0
	for i in 60 * 20:
		var offset: Vector3 = van.global_position - lip
		var along: float = offset.dot(forward)
		var steer: float = clampf(-(offset.dot(right) * 0.25 + (-van.global_basis.z).dot(right) * 2.5), -1.0, 1.0) if along < 0.0 and van.ground_contacts > 0 else 0.0
		# Só na rampona de aço (pouso em descida longa): pede uma rolagem curta para conferir o controle aéreo.
		# Nas outras a rolagem faz a van cair capotada e a façanha pode não valer pontos.
		if turbo and spec.id == "rampona_cinza" and air > 30 and air < 75:
			steer = -1.0
			data.roll = maxf(data.roll, absf(van.angular_velocity.dot(van.global_basis.z)))
		Input.action_press("steer_right", maxf(steer, 0.0))
		Input.action_press("steer_left", maxf(-steer, 0.0))
		Input.action_press("accelerate")
		if turbo:
			Input.action_press("turbo")
			van.turbo_energy = van.turbo_energy_max
		await physics_frame
		along = (van.global_position - lip).dot(forward)
		if takeoff == Vector3.INF and along >= -0.5:
			takeoff = van.global_position
			data.lip_speed = van.linear_velocity.length()
		if takeoff == Vector3.INF:
			continue
		data.water = data.water or van.in_water
		# Capotada não encosta roda nenhuma: a carroceria rente ao chão também é pouso.
		var above: float = van.global_position.y - limits.ground_height(van.global_position.x, van.global_position.z)
		if van.ground_contacts == 0 and not van.in_water and (air < 30 or above > 1.8):
			air += 1
			data.turbo_air = data.turbo_air or van.turbo_active
			data.apex = maxf(data.apex, van.global_position.y - takeoff.y)
			data.height = maxf(data.height, van.global_position.y - limits.ground_height(van.global_position.x, van.global_position.z))
		elif air > 30:
			break
		else:
			air = 0
	data.air = air / 60.0
	data.reach = Vector2(van.global_position.x - takeoff.x, van.global_position.z - takeoff.z).length() if takeoff != Vector3.INF else 0.0
	_release()
	# O resultado sai quando o controle volta: freia e espera, para um salto não vazar no seguinte.
	Input.action_press("handbrake")
	for i in 60 * 30:
		if not results.is_empty():
			break
		await physics_frame
	_release()
	for result: Dictionary in results:
		data.scored += int(result.get("points", 0))
	return data


# ---------------------------------------------------------------- estruturas metálicas
func _check_structure(spec: Dictionary) -> void:
	var forward2: Vector2 = Ramps.heading(spec)
	var right2 := Vector2(-forward2.y, forward2.x)
	var body: PhysicsBody3D = scene.get_node("Playground/Colisao_" + String(spec.id))
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	# Tabuleiro contínuo: um raio de cima para baixo a cada meio metro, sem vão nem degrau.
	var worst: float = 0.0
	var gaps: int = 0
	var lip_height: float = 0.0
	for lane: float in [-0.8, 0.0, 0.8]:
		var previous: float = INF
		var s: float = -float(spec.length) + 0.5
		while s <= -0.1:
			var p: Vector2 = spec.pos + forward2 * s + right2 * lane * float(spec.width) * 0.5
			var query := PhysicsRayQueryParameters3D.create(Vector3(p.x, 300.0, p.y), Vector3(p.x, 0.0, p.y))
			query.exclude = [van.get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			if hit.is_empty() or (hit.collider != body and s > -float(spec.length) + 3.0):
				gaps += 1
			else:
				if previous != INF:
					worst = maxf(worst, rad_to_deg(atan(absf(hit.position.y - previous) / 0.5)))
				previous = hit.position.y
				if s > -0.7 and lane == 0.0:
					lip_height = hit.position.y - limits.ground_height(p.x, p.y)
			s += 0.5
	_check(gaps == 0 and worst < 42.0, "%s: tabuleiro contínuo (vãos %d, maior inclinação %.1f°)" % [spec.id, gaps, worst])
	_check(lip_height >= 9.5, "%s: beirada a %.1f m do chão (%.1f vans de 2,1 m)" % [spec.id, lip_height, lip_height / 2.1])
	# Entrar por baixo: a van é lançada contra a lateral e contra o fundo e não passa.
	for attempt: Array in [["pela lateral", -6.0, 1.0], ["pelo outro lado", -6.0, -1.0], ["por trás", 8.0, 0.0]]:
		var s: float = attempt[1]
		var side: float = attempt[2]
		var half: float = float(spec.width) * 0.5
		var start: Vector2 = spec.pos + forward2 * s + right2 * side * (half + 8.0)
		var heading: Vector2 = -right2 * side if side != 0.0 else -forward2
		await _place(Vector3(start.x, limits.ground_height(start.x, start.y) + 0.8, start.y), Vector3(heading.x, 0.0, heading.y),
			Vector3(heading.x, 0.0, heading.y) * 14.0, 4)
		var inside: bool = false
		for i in 150:
			Input.action_press("accelerate")
			await physics_frame
			var local: Vector2 = Ramps._local(spec, Vector2(van.global_position.x, van.global_position.z))
			inside = inside or (local.x < -0.8 and local.x > -float(spec.length) * 0.5 and absf(local.y) < half - 0.6 \
				and van.global_position.y < limits.ground_height(van.global_position.x, van.global_position.z) + 2.5)
		_release()
		_check(not inside, "%s: não se entra por baixo %s" % [spec.id, attempt[0]])


# ---------------------------------------------------------------- água e recuperação
func _check_water_exit() -> void:
	var spec: Dictionary = Ramps.STRUCTURES[1]
	var forward2: Vector2 = Ramps.heading(spec)
	# Onde o salto com turbo costuma cair: no meio da represa.
	var drop: Vector2 = spec.pos + forward2 * 110.0
	await _place(Vector3(drop.x, WATER + 1.0, drop.y), Vector3(forward2.x, 0.0, forward2.y), Vector3.ZERO, 5)
	await _frames(240)
	_check(van.in_water, "no ponto de queda da rampona da represa há água")
	Input.action_press("reset_vehicle")
	await _frames(3)
	Input.action_release("reset_vehicle")
	await _frames(90)
	_check(not van.is_reset_pending() and van.global_basis.y.y > 0.8, "recuperação (R) na água: de pé")
	# Dirigindo de volta para a margem de onde saltou.
	var goal: Vector2 = spec.pos + forward2 * 30.0
	for i in 60 * 40:
		var to := Vector3(goal.x - van.global_position.x, 0.0, goal.y - van.global_position.z).normalized()
		var steer: float = clampf(to.dot(van.global_basis.x) * 3.0, -1.0, 1.0)
		Input.action_press("steer_right", maxf(steer, 0.0))
		Input.action_press("steer_left", maxf(-steer, 0.0))
		Input.action_press("accelerate")
		await physics_frame
		if not van.in_water and van.global_position.y > WATER + 1.0:
			break
	_release()
	_check(not van.in_water and van.global_position.y > WATER + 1.0, "sai da água dirigindo (%s)" % str(van.global_position.snapped(Vector3.ONE * 0.1)))


# R depois de um salto devolve a van ao chão, de pé, com os pisos limpos.
func _check_recovery() -> void:
	var spec: Dictionary = Ramps.SPECS[-1]
	var forward2: Vector2 = Ramps.heading(spec)
	await _place(Vector3(spec.pos.x, limits.ground_height(spec.pos.x, spec.pos.y) + 6.0, spec.pos.y), Vector3(forward2.x, 0.0, forward2.y), Vector3(forward2.x, 3.0, forward2.y) * 8.0, 10)
	Input.action_press("reset_vehicle")
	await _frames(3)
	Input.action_release("reset_vehicle")
	await _frames(90)
	_check(van.ground_contacts >= 3 and van.global_basis.y.y > 0.6 and not van.is_reset_pending(), "recuperação (R) no cume: de volta ao chão e de pé")
