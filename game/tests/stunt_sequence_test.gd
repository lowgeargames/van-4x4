extends SceneTree
## Teste focal do monitor de façanhas (WP-04C): amostras sintéticas, sem cena nem física.
## Uso: godot --headless --path game --script res://tests/stunt_sequence_test.gd

const StuntMonitor = preload("res://scripts/stunt_monitor.gd")
const STEP := 1.0 / 60.0

var _monitor: Node
var _results: Array[Dictionary] = []
var _previews: int = 0
var _cancelled: int = 0
var _position := Vector3.ZERO
var _basis := Basis.IDENTITY
var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_normal_driving()
	_simple_jump()
	_bounces_and_second_jump()
	_tumble_to_rest()
	_roll_and_recover()
	_horizontal_spins()
	_slow_flip_back()
	_interruptions()
	_endless_tumble()
	_monitor.free()
	print("Façanhas: %d verificações, %d falhas." % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _fresh() -> void:
	if _monitor != null:
		_monitor.free()
	_monitor = StuntMonitor.new()
	_results = []
	_previews = 0
	_cancelled = 0
	_position = Vector3.ZERO
	_basis = Basis.IDENTITY
	_monitor.stunt_landed.connect(func(result: Dictionary) -> void: _results.append(result))
	_monitor.sequence_updated.connect(func(_preview: Dictionary) -> void: _previews += 1)
	_monitor.flight_cancelled.connect(func() -> void: _cancelled += 1)
	# Um instante apoiada e de pé para o monitor aceitar a primeira sequência.
	_ground(0.5, Vector3(0, 0, -10))


# Avança a van sintética; "spin" é a velocidade angular no mundo (rad/s).
func _feed(seconds: float, wheels: int, grounded: bool, velocity: Vector3, spin: Vector3 = Vector3.ZERO) -> void:
	for i in roundi(seconds / STEP):
		_position += velocity * STEP
		if spin != Vector3.ZERO:
			_basis = (Basis(spin.normalized(), spin.length() * STEP) * _basis).orthonormalized()
		_monitor._loaded_wheels = wheels
		_monitor._observe_sample(STEP, grounded, _position, _basis.get_rotation_quaternion(), Vector3.UP, velocity, spin.length())


func _ground(seconds: float, velocity: Vector3, spin: Vector3 = Vector3.ZERO) -> void:
	_feed(seconds, 4, true, velocity, spin)


func _air(seconds: float, velocity: Vector3, spin: Vector3 = Vector3.ZERO) -> void:
	_feed(seconds, 0, false, velocity, spin)


# Carroceria raspando o chão, sem apoio nas rodas.
func _chassis(seconds: float, velocity: Vector3, spin: Vector3 = Vector3.ZERO) -> void:
	_feed(seconds, 0, true, velocity, spin)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FALHOU: " + label)


func _normal_driving() -> void:
	_fresh()
	# Plano, curvas, balanço de suspensão, rampa e solavancos curtos.
	for i in 40:
		var yaw := Vector3(0, 0.9 if i % 2 == 0 else -0.9, 0)
		_ground(0.4, Vector3(0, 0, -22), yaw)
		_ground(0.2, Vector3(0, 2, -22), Vector3(0.5, 0, 0.4))
		_ground(0.2, Vector3(0, -2, -22), Vector3(-0.5, 0, -0.4))
		_air(0.15, Vector3(0, 0.5, -22))
	_ground(4.0, Vector3(0, 0, -22))
	_expect(_results.is_empty(), "condução normal não pontua")
	_expect(_previews == 0, "condução normal não mostra painel")
	_expect(not _monitor.active, "condução normal não deixa sequência aberta")


func _simple_jump() -> void:
	_fresh()
	_air(1.0, Vector3(0, 0, -18))
	_expect(_monitor.active and _previews > 0, "salto abre sequência e mostra prévia")
	_ground(0.8, Vector3(0, 0, -16))
	_expect(_results.is_empty(), "salto não fecha no primeiro toque")
	_ground(3.0, Vector3(0, 0, -16))
	_expect(_results.size() == 1, "salto simples premiado uma única vez")
	if _results.is_empty():
		return
	var result: Dictionary = _results[0]
	_expect(result.jumps == 1 and result.rotations == 0 and result.feats == 1, "salto simples conta um salto")
	_expect(absf(result.distance - 18.0) < 1.5, "distância do salto coerente (%.1f m)" % result.distance)
	_expect(absf(result.air_time - 1.0) < 0.1, "tempo no ar coerente (%.2f s)" % result.air_time)
	_expect(result.landing == StuntMonitor.Landing.CLEAN and result.recovery_bonus == 0, "pouso limpo sem bônus de recuperação")


func _bounces_and_second_jump() -> void:
	_fresh()
	_air(1.0, Vector3(0, 0, -18))
	# Quiques curtos: continuam o mesmo salto.
	for i in 3:
		_ground(0.07, Vector3(0, 0, -18))
		_air(0.18, Vector3(0, 0.5, -18))
	_ground(0.6, Vector3(0, 0, -18))
	_expect(_results.is_empty() and _monitor.active, "quiques não encerram a sequência")
	_air(0.9, Vector3(0, 0, -18))
	_ground(3.0, Vector3(0, 0, -14))
	_expect(_results.size() == 1, "dois saltos na mesma sequência dão um resultado")
	if _results.is_empty():
		return
	var result: Dictionary = _results[0]
	_expect(result.jumps == 2, "quiques não contam saltos repetidos (%d)" % result.jumps)
	_expect(result.multiplier == 1.5 and result.recovery_bonus > 0, "combo x1,5 com recuperação")
	_expect(result.distance < 18.0 * 2.9, "distância não é contada em duplicidade (%.1f m)" % result.distance)


func _tumble_to_rest() -> void:
	_fresh()
	# Salto com duas voltas de rolagem, tombo no chão com novo voo e parada de cabeça para baixo.
	var roll := Vector3(0, 0, TAU)
	_air(2.0, Vector3(0, 0, -20), roll)
	_chassis(0.5, Vector3(0, 0, -15), roll)
	_expect(_results.is_empty(), "não mostra resultado durante o capotamento")
	_air(1.0, Vector3(0, 0, -14), roll)
	_chassis(1.0, Vector3(0, 0, -9), roll)
	_expect(_results.is_empty(), "continua contando enquanto rola")
	# Rola mais uma volta e fica de rodas para cima.
	_chassis(1.0, Vector3(0, 0, -5), roll)
	_expect(_basis.y.y < -0.9, "preparação: van invertida")
	_chassis(0.8, Vector3.ZERO)
	_expect(_results.is_empty(), "aguarda a janela de repouso")
	_chassis(1.0, Vector3.ZERO)
	_expect(_results.size() == 1, "parada invertida encerra a sequência")
	if _results.is_empty():
		return
	var result: Dictionary = _results[0]
	_expect(result.roll_rotations >= 4 and result.roll_rotations <= 5, "voltas de rolagem (%d)" % result.roll_rotations)
	_expect(result.jumps == 2, "dois voos no tombo (%d)" % result.jumps)
	_expect(result.landing == StuntMonitor.Landing.ROLLOVER and result.recovery_bonus == 0, "termina como capotamento")
	_expect(result.multiplier <= 4.0, "multiplicador limitado")
	# Balançando presa de cabeça para baixo: nada de novo.
	for i in 30:
		_chassis(0.3, Vector3(2.5, 0, 0), Vector3(0, 0, 2.5))
		_chassis(0.3, Vector3(-2.5, 0, 0), Vector3(0, 0, -2.5))
	_expect(_results.size() == 1 and not _monitor.active, "presa e oscilando não gera pontos")


func _roll_and_recover() -> void:
	_fresh()
	_air(1.2, Vector3(0, 0, -20), Vector3(0, 0, TAU / 1.2))
	_ground(3.0, Vector3(0, 0, -12))
	_expect(_results.size() == 1, "capotamento com recuperação dá um resultado")
	if _results.is_empty():
		return
	var result: Dictionary = _results[0]
	_expect(result.roll_rotations == 1 and result.jumps == 1, "um giro e um salto")
	_expect(result.recovery_bonus == 250 and result.landing != StuntMonitor.Landing.ROLLOVER, "bônus por terminar de pé")
	_expect(result.points > result.base_points, "combo e bônus aumentam a recompensa")
	_fresh()
	_air(1.2, Vector3(0, 0, -20), Vector3(TAU / 1.2, 0, 0))
	_ground(3.0, Vector3(0, 0, -12))
	_expect(_results.size() == 1 and _results[0].pitch_rotations == 1, "mortal contado")


func _horizontal_spins() -> void:
	_fresh()
	_air(1.5, Vector3(0, 0, -18), Vector3(0, TAU / 1.5, 0))
	_ground(3.0, Vector3(0, 0, -14))
	_expect(_results.size() == 1 and _results[0].spin_rotations == 1 and _results[0].roll_rotations == 0, "giro horizontal no ar")
	_fresh()
	# Zerinho no chão e inclinação que vai e volta.
	_ground(8.0, Vector3(4, 0, -4), Vector3(0, 4.0, 0))
	for i in 10:
		_air(0.2, Vector3(0, 0, -15), Vector3(0, 0, 3.0))
		_ground(0.3, Vector3(0, 0, -15), Vector3(0, 0, -2.0))
	_ground(2.0, Vector3(0, 0, -15))
	_expect(_results.is_empty() and not _monitor.active, "zerinho e balanço não pontuam")


func _slow_flip_back() -> void:
	_fresh()
	_air(1.0, Vector3(0, 0, -15), Vector3(0, 0, PI))
	_chassis(3.0, Vector3.ZERO)
	_expect(_results.size() == 1 and _results[0].landing == StuntMonitor.Landing.ROLLOVER, "meia volta termina tombada")
	var total: int = _monitor.total_points
	# Desvirar devagar, parada, não vale nada.
	_chassis(2.0, Vector3(0.5, 0, 0), Vector3(0, 0, PI * 0.5))
	_ground(3.0, Vector3.ZERO)
	_expect(_results.size() == 1 and _monitor.total_points == total, "desvirar parada não pontua")


func _interruptions() -> void:
	_fresh()
	_air(1.0, Vector3(0, 0, -18))
	_monitor.interrupt("reset R")
	_expect(_results.is_empty() and _cancelled == 1 and _monitor.total_points == 0, "R em pleno voo descarta")
	_ground(3.0, Vector3.ZERO)
	_expect(_results.is_empty(), "nada aparece depois do R")
	_fresh()
	_air(1.0, Vector3(0, 0, -18))
	_chassis(0.5, Vector3(0, 0, -9), Vector3(0, 0, 3.0))
	_monitor.interrupt("reset R")
	_expect(_results.size() == 1 and _results[0].recovery_bonus == 0, "R depois do toque concede sem bônus de recuperação")
	_monitor.interrupt("reset R")
	_expect(_results.size() == 1, "interrupção repetida não duplica")
	# Teleporte: a próxima amostra não vira salto nem giro.
	_position += Vector3(200, 50, 0)
	_basis = Basis(Vector3.UP, 2.0)
	_ground(3.0, Vector3.ZERO)
	_expect(_results.size() == 1 and not _monitor.active, "reposicionamento não gera pontos")


func _endless_tumble() -> void:
	_fresh()
	_air(1.0, Vector3(0, 0, -20), Vector3(0, 0, TAU))
	_chassis(60.0, Vector3(0, 0, -12), Vector3(0, 0, TAU))
	_expect(_results.size() == 1, "tombo sem fim fecha no teto e não reabre tombada (%d)" % _results.size())
	_fresh()
	# Escorregando de lado, sem nenhuma ação nova.
	_air(1.0, Vector3(0, 0, -20), Vector3(0, 0, PI * 0.5))
	_chassis(5.0, Vector3(0, 0, -6))
	_expect(_results.size() == 1 and _results[0].end_reason == "sem ação", "escorregando sem ação encerra")
