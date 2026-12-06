extends SceneTree
## Teste focal do drift e dos combos (WP-10): amostras sintéticas no monitor de façanhas, sem cena nem
## física, só com as ações do jogo (Input.action_press) e sem teclado do sistema.
## Uso: godot --headless --path game --script res://tests/wp10_drift_test.gd

const StuntMonitor = preload("res://scripts/stunt_monitor.gd")
const STEP := 1.0 / 60.0

var _monitor: Node
var _results: Array[Dictionary] = []
var _drifts: Array[Dictionary] = []
var _started: int = 0
var _levels: Array[int] = []
var _position := Vector3.ZERO
var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_curve_without_handbrake()
	_with_handbrake_only()
	_short_slip()
	_stopped_and_spin_in_place()
	_reverse()
	_tilted_body()
	_airborne()
	_bump_during_drift()
	_gap_ends_drift()
	_collision_lockout()
	_recovery_cancels()
	_repeated_drifts()
	_long_drift_scales()
	_drift_then_jump()
	_jump_then_drift()
	_drift_then_destruction()
	_destruction_chain_counts_once()
	_combo_ends_on_normal_driving()
	_levels_and_thresholds()
	_no_second_counting()
	_monitor.free()
	_release()
	print("Drift: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _release() -> void:
	for action: String in ["steer_left", "steer_right", "handbrake", "accelerate"]:
		Input.action_release(action)


func _fresh() -> void:
	if _monitor != null:
		_monitor.free()
	_release()
	_monitor = StuntMonitor.new()
	_results = []
	_drifts = []
	_levels = []
	_started = 0
	_position = Vector3.ZERO
	_monitor.stunt_landed.connect(func(result: Dictionary) -> void: _results.append(result))
	_monitor.drift_ended.connect(func(result: Dictionary) -> void: _drifts.append(result))
	_monitor.drift_started.connect(func() -> void: _started += 1)
	_monitor.level_reached.connect(func(level: int) -> void: _levels.append(level))
	# Um instante apoiada e de pé para o monitor aceitar a primeira sequência.
	_roll(0.5, 15.0, 0.0)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FALHOU: " + label)


# Van apoiada nas quatro rodas a "speed" m/s (para -Z), com o nariz girado "angle" graus do deslocamento.
func _roll(seconds: float, speed: float, angle: float, wheels: int = 4, tilt: float = 0.0, reverse: bool = false) -> void:
	var yaw := Basis(Vector3.UP, deg_to_rad(angle))
	var lean := Basis(Vector3.BACK, deg_to_rad(tilt))
	var basis: Basis = (yaw * lean).orthonormalized()
	var velocity := Vector3(0, 0, -speed)
	if reverse:
		basis = Basis(Vector3.UP, PI) * basis
	for i in roundi(seconds / STEP):
		_position += velocity * STEP
		_monitor._loaded_wheels = wheels
		_monitor._observe_sample(STEP, true, _position, basis.get_rotation_quaternion(), Vector3.UP, velocity, 0.2)


func _air(seconds: float, speed: float = 15.0) -> void:
	var velocity := Vector3(0, 0, -speed)
	for i in roundi(seconds / STEP):
		_position += velocity * STEP
		_monitor._loaded_wheels = 0
		_monitor._observe_sample(STEP, false, _position, Quaternion.IDENTITY, Vector3.UP, velocity, 0.2)


func _steer() -> void:
	Input.action_press("steer_left", 1.0)


func _slide(seconds: float, angle: float = 22.0, speed: float = 15.0) -> void:
	_steer()
	_roll(seconds, speed, angle)


func _finish() -> void:
	_release()
	# Condução normal: o combo fecha pela janela de controle.
	_roll(2.5, 15.0, 0.0)


func _curve_without_handbrake() -> void:
	_fresh()
	_slide(2.0)
	_expect(_started == 1, "curva com derrapagem sustentada vira drift sem freio de mão")
	_expect(_monitor.active and _monitor.drift.is_active(), "o drift abre uma sequência")
	_finish()
	_expect(_results.size() == 1 and _results[0].drifts == 1 and _results[0].jumps == 0, "um resultado, um drift, nenhum salto")
	_expect(_results[0].ground_only and _results[0].landing_bonus == 0 and _results[0].recovery_bonus == 0, "combo só de chão não ganha pouso nem recuperação")
	_expect(_results[0].points > 0 and _results[0].drift_points > 0, "o drift rende pontos (%d)" % _results[0].points)
	_expect(_drifts.size() == 1 and _drifts[0].duration > 1.0, "fim do drift emitido uma vez com a duração")


func _with_handbrake_only() -> void:
	_fresh()
	Input.action_press("handbrake")
	_roll(2.0, 15.0, 22.0)
	_expect(_started == 1, "freio de mão sozinho também inicia o drift")
	_finish()
	_expect(_results.size() == 1 and _results[0].drifts == 1, "drift com freio de mão pontua")


func _short_slip() -> void:
	_fresh()
	_slide(0.3)
	_finish()
	_expect(_started == 0 and _results.is_empty(), "derrapada de 0,3 s não vale")
	_fresh()
	_roll(2.0, 15.0, 22.0)
	_finish()
	_expect(_started == 0 and _results.is_empty(), "sem intenção do jogador (sem esterço nem freio) não vale")


func _stopped_and_spin_in_place() -> void:
	_fresh()
	_slide(2.0, 30.0, 2.0)
	_finish()
	_expect(_started == 0 and _results.is_empty(), "van quase parada não pontua")
	_fresh()
	_slide(2.0, 25.0, 4.0)
	_finish()
	_expect(_started == 0 and _results.is_empty(), "girar em torno de si em baixa velocidade não pontua (14 km/h)")
	_fresh()
	_slide(2.0, 88.0, 15.0)
	_finish()
	_expect(_started == 0 and _results.is_empty(), "de lado demais (88°) é rodopio, não drift")


func _reverse() -> void:
	_fresh()
	_steer()
	# Nariz oposto ao deslocamento: andando de ré.
	_roll(2.0, 15.0, 20.0, 4, 0.0, true)
	_finish()
	_expect(_started == 0 and _results.is_empty(), "de ré não pontua")


func _tilted_body() -> void:
	_fresh()
	_steer()
	_monitor._surface_normal = Vector3.UP
	_roll(2.0, 15.0, 22.0, 4, 60.0)
	_expect(_started == 0, "carroceria tombada ou deslizando de lado não pontua")
	_release()
	_fresh()
	_steer()
	_roll(2.0, 15.0, 22.0, 1)
	_expect(_started == 0, "com uma roda só apoiada não vale")


func _airborne() -> void:
	_fresh()
	_steer()
	_air(2.0)
	_expect(_started == 0 and not _monitor.drift.holding(), "no ar não há drift")
	_finish()


func _bump_during_drift() -> void:
	_fresh()
	_slide(1.0)
	var before: int = _started
	_steer()
	_air(0.12)
	_slide(1.0)
	_finish()
	_expect(before == 1 and _started == 1 and _drifts.size() == 1, "um solavanco curto não encerra o drift (%d drifts)" % _drifts.size())


func _gap_ends_drift() -> void:
	_fresh()
	_slide(1.0)
	_release()
	_roll(0.6, 15.0, 0.0)
	_expect(_drifts.size() == 1, "voltar reto por mais que a tolerância encerra o drift")


func _collision_lockout() -> void:
	_fresh()
	_steer()
	# Pancada: a velocidade muda de uma vez; logo depois a van desliza.
	_monitor._previous_velocity = Vector3(0, 0, -15.0)
	_monitor._observe_sample(STEP, true, _position, Basis(Vector3.UP, deg_to_rad(25)).get_rotation_quaternion(), Vector3.UP, Vector3(0, 0, -6.0), 0.2)
	_roll(0.6, 15.0, 25.0)
	_expect(_started == 0, "deslizar logo depois de uma pancada não vale")
	_finish()


func _recovery_cancels() -> void:
	_fresh()
	_slide(2.0)
	var before: int = _monitor.total_points
	_monitor.interrupt("reset R")
	_expect(not _monitor.drift.holding() and _drifts.is_empty(), "R descarta o drift em curso sem encerrá-lo como válido")
	_expect(_monitor.total_points == before and _results.is_empty(), "R não rende pontos do drift em curso")
	_release()
	# Teleporte (descontinuidade de posição) usa o mesmo caminho do monitor.
	_fresh()
	_slide(2.0)
	_monitor.interrupt("descontinuidade de posição")
	_expect(_results.is_empty() and _monitor.total_points == 0, "teleporte não rende drift")


func _repeated_drifts() -> void:
	_fresh()
	_slide(1.5)
	_release()
	_roll(0.7, 15.0, 0.0)
	_slide(1.5)
	_finish()
	_expect(_results.size() == 1 and _results[0].drifts == 2, "dois drifts seguidos formam um combo (%d resultados)" % _results.size())
	_expect(_results[0].multiplier > 1.0, "o combo de drifts aumenta o multiplicador")
	# Depois do fim, dá para derrapar outra vez.
	_slide(1.5)
	_finish()
	_expect(_results.size() == 2, "novo drift depois do combo abre outro combo")


func _long_drift_scales() -> void:
	_fresh()
	_slide(1.0)
	_finish()
	var short: int = _results[0].points
	_fresh()
	_slide(7.0)
	_finish()
	var long: int = _results[0].points
	_expect(long > short * 5, "drift longo rende muito mais que o curto (%d x %d)" % [short, long])
	_expect(_results[0].level >= 1 and _levels.has(1), "drift longo sobe de nível de intensidade")


func _drift_then_jump() -> void:
	_fresh()
	_slide(1.5)
	_release()
	_air(1.2)
	_roll(0.2, 15.0, 0.0)
	_finish()
	var r: Dictionary = _results[0]
	_expect(_results.size() == 1 and r.drifts == 1 and r.jumps == 1, "drift seguido de salto vira um combo só (%d)" % _results.size())
	_expect(r.feats >= 2 and r.multiplier >= 1.5, "o multiplicador existente vale para o combo misto")
	_expect(not r.ground_only and r.landing_bonus > 0, "com salto, o pouso volta a contar")


func _jump_then_drift() -> void:
	_fresh()
	_air(1.2)
	_slide(1.5)
	_finish()
	var r: Dictionary = _results[0]
	_expect(_results.size() == 1 and r.jumps == 1 and r.drifts == 1, "salto seguido de drift vira um combo só")
	_expect(r.points > r.drift_points, "o combo soma o salto e o drift")


func _drift_then_destruction() -> void:
	_fresh()
	_slide(1.2)
	_monitor.note_destruction()
	_slide(1.0)
	_finish()
	var r: Dictionary = _results[0]
	_expect(r.destroyed == 1 and r.feats >= 2, "destruição durante o drift entra no combo (%d feats)" % r.feats)
	_expect(r.multiplier > 1.0, "a destruição sobe o multiplicador pela regra existente")
	# Destruição fora de combo não cria sequência.
	_fresh()
	_monitor.note_destruction()
	_roll(1.0, 15.0, 0.0)
	_expect(not _monitor.active, "destruição sozinha não abre combo")


func _destruction_chain_counts_once() -> void:
	_fresh()
	_slide(0.8)
	var before: int = _monitor._summary(_position).feats
	for i in 4:
		_monitor.note_destruction()
		_slide(0.2)
	var after: int = _monitor._summary(_position).feats
	_expect(after - before == 1, "uma barricada inteira (várias caixas seguidas) conta uma façanha (%d)" % (after - before))
	_finish()


func _combo_ends_on_normal_driving() -> void:
	_fresh()
	_slide(1.5)
	_release()
	_roll(0.8, 15.0, 0.0)
	_expect(_monitor.active, "transição curta depois do drift mantém o combo")
	_roll(2.0, 15.0, 0.0)
	_expect(not _monitor.active and _results.size() == 1, "condução normal prolongada encerra o combo")


func _levels_and_thresholds() -> void:
	_fresh()
	var two: int = _monitor.two_star_score
	var three: int = _monitor.three_star_score
	# WP-10.1: seis níveis em escada, independentes das estrelas; um salto simples (~400) fica limpo.
	var steps: PackedInt32Array = _monitor.level_points
	_expect(steps.size() == 6 and _monitor.level_for(0) == 0 and _monitor.level_for(400) == 0, "salto simples (400 pts) fica no nível 0")
	for i in steps.size():
		_expect(_monitor.level_for(steps[i] - 1) == i and _monitor.level_for(steps[i]) == i + 1, "nível %d em %d pontos" % [i + 1, steps[i]])
	_expect(_monitor.level_for(100000) == 6, "o topo é o nível 6")
	_expect(two == 350 and three == 900 and steps[0] > two, "estrelas intactas e o primeiro nível vem depois delas")
	_slide(9.0)
	_finish()
	var seen: Array[int] = _levels.duplicate()
	var sorted: Array[int] = seen.duplicate()
	sorted.sort()
	_expect(seen == sorted and seen.size() == sorted.size() and seen.count(seen[0]) == 1 if not seen.is_empty() else true, "cada nível é anunciado uma vez, em ordem (%s)" % str(seen))


func _no_second_counting() -> void:
	_fresh()
	_slide(4.0)
	_finish()
	var r: Dictionary = _results[0]
	# Os pontos do combo são os do drift vezes o multiplicador, uma vez, mais bônus (nenhum, só chão).
	var base: float = 0.0
	for d in _drifts:
		base += float(d.points)
	_expect(absi(r.points - roundi(base * r.multiplier)) <= 1, "pontos = drift x multiplicador, contados uma vez (%d x %.1f = %d)" % [roundi(base), r.multiplier, r.points])
	_expect(r.drift_points == r.points, "pontos de drift do resultado batem com o total do combo só de drift")
	_expect(_monitor.total_points == r.points, "o acumulado da sessão soma o resultado uma única vez")
