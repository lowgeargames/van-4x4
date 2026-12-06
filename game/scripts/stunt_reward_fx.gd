extends Control
## Efeitos 2D da pontuação por nível de combo (WP-10, refeito nos WP-10.1 e WP-10.2): faíscas, chamas
## orgânicas, brasas, raios em camadas e explosões que saem do número para fora. Um único nó de desenho,
## sem texturas, sem shader, sem Viewport e sem nós criados por quadro: chamas, brasas, faíscas, raios e
## explosões são vagas fixas de dados reaproveitadas.
## Seis níveis, em escada: 1 faíscas; 2 chamas pequenas e brasas; 3 chamas maiores; 4 primeiros raios azuis;
## 5 chamas e raios encorpados e ramificados; 6 tudo, com descarga que alcança as bordas da tela (raro).
## Só apresentação. Nível 0 não desenha nada; o processamento só roda enquanto há efeito.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")

const MAX_LEVEL: int = 6
const SPARK_COUNT: int = 40
const EMBER_COUNT: int = 30
const FLAME_SLOTS: int = 16
const BOLT_SLOTS: int = 12
const EXPLOSION_SLOTS: int = 4
const EXPLOSION_TIME: float = 0.55
## O raio cresce depressa do centro para fora e some devagar: nada pisca.
const BOLT_GROW: float = 0.1
## Por nível (0 a 6): faíscas, chamas, brasas por segundo; altura das chamas (px).
const SPARK_RATE: Array[float] = [0.0, 5.0, 7.0, 10.0, 14.0, 18.0, 24.0]
const FLAME_RATE: Array[float] = [0.0, 0.0, 3.0, 5.0, 7.0, 9.0, 11.0]
const EMBER_RATE: Array[float] = [0.0, 0.0, 3.0, 6.0, 9.0, 12.0, 16.0]
const FLAME_HEIGHT: Array[float] = [0.0, 0.0, 74.0, 104.0, 130.0, 158.0, 190.0]
## Raios ativos ao mesmo tempo, alcance deles (px a partir do número) e espessura do contorno.
const BOLTS: Array[int] = [0, 0, 0, 0, 2, 3, 4]
const BOLT_REACH: Array[float] = [0.0, 0.0, 0.0, 0.0, 120.0, 170.0, 220.0]
const BOLT_WIDTH: Array[float] = [0.0, 0.0, 0.0, 0.0, 11.0, 14.0, 18.0]
## Descarga ao subir de nível: quantos raios e que fração do caminho até a borda da tela eles percorrem.
const DISCHARGE_COUNT: Array[int] = [0, 0, 0, 0, 3, 5, 8]
const DISCHARGE_SPAN: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.3, 0.55, 1.05]
const FLAME_STEPS: Array[float] = [0.0, 0.12, 0.28, 0.48, 0.68, 0.84, 1.0]
## Espessura relativa de cada metade do raio (a ponta afina) e camadas: contorno, corpo e núcleo.
const BOLT_TAPER: Array[float] = [1.0, 0.6]
const FLAME_RED := Color("d23a1c")
const ORANGE := Color("f0731f")
const YELLOW := Color("ffbf2e")
const HOT := Color("fff3c4")
const BOLT_EDGE := Color("1d3f94")
const BOLT_BODY := Color("3ea6ff")
const BOLT_CORE := Color("f0f8ff")

## Retângulo (coordenadas locais) onde o número da pontuação está: tudo nasce dele e sai para fora.
var focus := Rect2(0, 0, 360, 70)
## Nível de intensidade, de 0 (limpo) a 6.
var level: int = 0
## Progresso dentro do nível, de 0 a 1: chamas e faíscas crescem aos poucos até o próximo limite.
var intensity: float = 0.0

var _time: float = 0.0
var _rng := RandomNumberGenerator.new()
var _calm: bool = false
var _fade: float = 0.0
var _spark_position := PackedVector2Array()
var _spark_velocity := PackedVector2Array()
var _spark_age := PackedFloat32Array()
var _spark_life := PackedFloat32Array()
var _spark_credit: float = 0.0
var _ember_position := PackedVector2Array()
var _ember_velocity := PackedVector2Array()
var _ember_age := PackedFloat32Array()
var _ember_life := PackedFloat32Array()
var _ember_radius := PackedFloat32Array()
var _ember_credit: float = 0.0
var _flame_base := PackedVector2Array()
var _flame_age := PackedFloat32Array()
var _flame_life := PackedFloat32Array()
var _flame_scale := PackedFloat32Array()
var _flame_lean := PackedFloat32Array()
var _flame_phase := PackedFloat32Array()
var _flame_skew := PackedFloat32Array()
var _flame_credit: float = 0.0
var _flame_shape := PackedVector2Array()
var _bolt_main: Array[PackedVector2Array] = []
var _bolt_branch_a: Array[PackedVector2Array] = []
var _bolt_branch_b: Array[PackedVector2Array] = []
var _bolt_age := PackedFloat32Array()
var _bolt_life := PackedFloat32Array()
var _bolt_width := PackedFloat32Array()
var _bolt_credit: float = 0.0
var _explosion_age := PackedFloat32Array()
var _explosion_center := PackedVector2Array()
var _explosion_power := PackedFloat32Array()
var _explosion_cooldown: float = 0.0
var _star := PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	for i in SPARK_COUNT:
		_spark_position.append(Vector2.ZERO)
		_spark_velocity.append(Vector2.ZERO)
		_spark_age.append(1.0)
		_spark_life.append(1.0)
	for i in EMBER_COUNT:
		_ember_position.append(Vector2.ZERO)
		_ember_velocity.append(Vector2.ZERO)
		_ember_age.append(1.0)
		_ember_life.append(1.0)
		_ember_radius.append(2.0)
	for i in FLAME_SLOTS:
		_flame_base.append(Vector2.ZERO)
		_flame_age.append(1.0)
		_flame_life.append(1.0)
		_flame_scale.append(1.0)
		_flame_lean.append(0.0)
		_flame_phase.append(0.0)
		_flame_skew.append(1.0)
	_flame_shape.resize(FLAME_STEPS.size() * 2)
	for i in BOLT_SLOTS:
		_bolt_main.append(PackedVector2Array())
		_bolt_branch_a.append(PackedVector2Array())
		_bolt_branch_b.append(PackedVector2Array())
		_bolt_age.append(1.0)
		_bolt_life.append(1.0)
		_bolt_width.append(8.0)
	for i in EXPLOSION_SLOTS:
		_explosion_age.append(EXPLOSION_TIME)
		_explosion_center.append(Vector2.ZERO)
		_explosion_power.append(1.0)
	_star.resize(28)
	set_process(false)


## Liga os efeitos do nível (sem recomeçar o que já corre); nível 0 desliga tudo.
func set_level(value: int) -> void:
	value = clampi(value, 0, MAX_LEVEL)
	if value == level and (is_processing() or value == 0):
		return
	level = value
	_calm = false
	if level <= 0:
		stop()
		return
	set_process(true)


## Explosão em estrela que sai do ponto para fora; sem `force`, no máximo uma a cada 0,35 s.
func explode(at: Vector2, power: float = 1.0, force: bool = false) -> void:
	if level <= 0 or (_explosion_cooldown > 0.0 and not force):
		return
	_explosion_cooldown = 0.35
	var slot: int = 0
	for i in EXPLOSION_SLOTS:
		if _explosion_age[i] > _explosion_age[slot]:
			slot = i
	_explosion_age[slot] = 0.0
	_explosion_center[slot] = at
	_explosion_power[slot] = power
	set_process(true)


## O "TCHAM" de um nível novo: a explosão e, dos níveis altos em diante, uma descarga de raios que
## sai do número em todas as direções por menos de um segundo.
func burst() -> void:
	explode(focus.get_center(), 1.0 + 0.3 * level, true)
	_discharge()


## Para de criar efeitos novos; o que já existe termina sozinho e o processamento desliga.
func calm() -> void:
	_calm = true


## Apaga tudo: fim da sequência ou da apresentação.
func stop() -> void:
	level = 0
	intensity = 0.0
	_fade = 0.0
	_calm = false
	for i in SPARK_COUNT:
		_spark_age[i] = _spark_life[i]
	for i in EMBER_COUNT:
		_ember_age[i] = _ember_life[i]
	for i in FLAME_SLOTS:
		_flame_age[i] = _flame_life[i]
	for i in BOLT_SLOTS:
		_bolt_age[i] = _bolt_life[i]
	for i in EXPLOSION_SLOTS:
		_explosion_age[i] = EXPLOSION_TIME
	set_process(false)
	queue_redraw()


## Há algo para desenhar agora (o teste confere que nada fica ligado depois do fim).
func is_running() -> bool:
	return is_processing()


func _process(delta: float) -> void:
	_time += delta
	_explosion_cooldown = maxf(0.0, _explosion_cooldown - delta)
	_fade = move_toward(_fade, 1.0 if level > 0 else 0.0, delta * 3.0)
	var spawning: bool = level > 0 and not _calm
	if spawning:
		_spawn(delta)
	var busy: bool = spawning
	busy = _age_sparks(delta) or busy
	busy = _age_embers(delta) or busy
	busy = _age_timed(_flame_age, _flame_life, delta) or busy
	busy = _age_timed(_bolt_age, _bolt_life, delta) or busy
	for i in EXPLOSION_SLOTS:
		if _explosion_age[i] < EXPLOSION_TIME:
			_explosion_age[i] += delta
			busy = true
	if not busy:
		set_process(false)
	queue_redraw()


func _spawn(delta: float) -> void:
	var boost: float = 0.85 + 0.4 * intensity
	var center: Vector2 = focus.get_center()
	_spark_credit += SPARK_RATE[level] * boost * delta
	while _spark_credit >= 1.0:
		_spark_credit -= 1.0
		_emit_spark(center)
	_flame_credit += FLAME_RATE[level] * boost * delta
	while _flame_credit >= 1.0:
		_flame_credit -= 1.0
		_emit_flame(center)
	_ember_credit += EMBER_RATE[level] * boost * delta
	while _ember_credit >= 1.0:
		_ember_credit -= 1.0
		_emit_ember(center)
	# Raios ambientes: mantém poucos acesos, cada um nasce, dura meio segundo e some sem piscar.
	if BOLTS[level] > 0:
		_bolt_credit += delta
		if _bolt_credit >= 0.14 and _live(_bolt_age, _bolt_life) < BOLTS[level]:
			_bolt_credit = 0.0
			# Ambientes saem para cima e para os lados (e pelas diagonais de baixo): a estrada à frente fica livre.
			var angle: float = _rng.randf_range(-PI * 1.12, PI * 0.12)
			_make_bolt(_slot(_bolt_age, _bolt_life), angle, BOLT_REACH[level] * _rng.randf_range(0.7, 1.15) + focus.size.x * 0.15,
				BOLT_WIDTH[level], _rng.randf_range(0.45, 0.75), level >= 5)


## Quantas vagas ainda estão vivas.
func _live(age: PackedFloat32Array, life: PackedFloat32Array) -> int:
	var total: int = 0
	for i in age.size():
		if age[i] < life[i]:
			total += 1
	return total


## Uma vaga livre; se não houver, a que está mais perto de acabar.
func _slot(age: PackedFloat32Array, life: PackedFloat32Array) -> int:
	var best: int = 0
	var best_ratio: float = -1.0
	for i in age.size():
		if age[i] >= life[i]:
			return i
		var ratio: float = age[i] / life[i]
		if ratio > best_ratio:
			best_ratio = ratio
			best = i
	return best


func _age_timed(age: PackedFloat32Array, life: PackedFloat32Array, delta: float) -> bool:
	var alive: bool = false
	for i in age.size():
		if age[i] < life[i]:
			age[i] += delta
			alive = true
	return alive


# ------------------------------------------------------------------ faíscas e brasas
func _emit_spark(center: Vector2) -> void:
	var slot: int = _slot(_spark_age, _spark_life)
	_spark_position[slot] = center + Vector2(
		(_rng.randf() - 0.5) * focus.size.x * 0.8, (_rng.randf() - 0.5) * focus.size.y * 0.5)
	# Para cima e para os lados: nunca para baixo, onde está a van.
	_spark_velocity[slot] = Vector2.from_angle(-PI * 0.5 + _rng.randf_range(-1.45, 1.45)) * (100.0 + _rng.randf() * 160.0 + level * 32.0)
	_spark_age[slot] = 0.0
	_spark_life[slot] = 0.35 + _rng.randf() * 0.4


func _age_sparks(delta: float) -> bool:
	var alive: bool = false
	for i in SPARK_COUNT:
		if _spark_age[i] < _spark_life[i]:
			_spark_age[i] += delta
			# Sobem e perdem força: gravidade leve.
			_spark_velocity[i] += Vector2(0.0, 260.0 * delta)
			_spark_position[i] += _spark_velocity[i] * delta
			alive = true
	return alive


func _emit_ember(center: Vector2) -> void:
	var slot: int = _slot(_ember_age, _ember_life)
	_ember_position[slot] = center + Vector2((_rng.randf() - 0.5) * (focus.size.x + 60.0), focus.size.y * _rng.randf_range(0.0, 0.4))
	_ember_velocity[slot] = Vector2(_rng.randf_range(-26.0, 26.0), _rng.randf_range(-130.0, -50.0))
	_ember_age[slot] = 0.0
	_ember_life[slot] = _rng.randf_range(0.8, 1.6)
	_ember_radius[slot] = _rng.randf_range(2.0, 3.8)


func _age_embers(delta: float) -> bool:
	var alive: bool = false
	for i in EMBER_COUNT:
		if _ember_age[i] < _ember_life[i]:
			_ember_age[i] += delta
			# Sobem balançando, como brasa levada pelo ar quente.
			_ember_position[i] += _ember_velocity[i] * delta + Vector2(sin(_time * 5.0 + i * 1.7) * 18.0 * delta, 0.0)
			alive = true
	return alive


# ------------------------------------------------------------------ chamas
func _emit_flame(center: Vector2) -> void:
	var slot: int = _slot(_flame_age, _flame_life)
	# Nascem espalhadas atrás e dos lados do número, em alturas diferentes: nunca numa fileira.
	var across: float = _rng.randf_range(-1.0, 1.0)
	var reach: float = focus.size.x * 0.5 + 16.0 + level * 6.0
	_flame_base[slot] = Vector2(center.x + across * reach, focus.position.y + focus.size.y * _rng.randf_range(0.4, 0.95))
	_flame_scale[slot] = _rng.randf_range(0.5, 1.15)
	# As das pontas se inclinam para fora; as do meio balançam livres.
	_flame_lean[slot] = across * 0.22 + _rng.randf_range(-0.16, 0.16)
	_flame_phase[slot] = _rng.randf() * TAU
	_flame_skew[slot] = _rng.randf_range(0.78, 1.22)
	_flame_age[slot] = 0.0
	_flame_life[slot] = _rng.randf_range(0.7, 1.25)


## Preenche `_flame_shape` com uma gota de ponta curva: larga embaixo, afinando em onda até a ponta, com as
## bordas levemente irregulares (cada lado ondula por conta própria) para não parecer um desenho de molde.
func _shape_flame(base: Vector2, height: float, half: float, lean: float, phase: float, skew: float) -> void:
	var steps: int = FLAME_STEPS.size()
	for k in steps:
		var t: float = FLAME_STEPS[k]
		var width: float = half * (1.0 - pow(t, 1.5)) * (0.78 + 0.35 * sin(t * PI * 0.9))
		var wobble_left: float = 1.0 + 0.2 * sin(phase * 2.0 + t * 7.0 + _time * 3.0)
		var wobble_right: float = 1.0 + 0.2 * sin(phase * 1.7 + t * 6.0 + 1.3 - _time * 3.0)
		# A linha do meio faz um S: a ponta se enrola e balança com o tempo.
		var middle: float = base.x + lean * height * t * t + sin(phase + t * 3.4 + _time * 7.0) * height * 0.13 * t \
			+ sin(t * PI * 1.3 + phase) * height * 0.06 * t
		var y: float = base.y - height * t
		_flame_shape[k] = Vector2(middle - width * skew * wobble_left, y)
		_flame_shape[steps * 2 - 1 - k] = Vector2(middle + width * (2.0 - skew) * wobble_right, y)


func _draw_flames(alpha: float) -> void:
	for i in FLAME_SLOTS:
		if _flame_age[i] >= _flame_life[i]:
			continue
		var u: float = _flame_age[i] / _flame_life[i]
		# Cresce rápido, balança e se dissipa subindo; a intensidade do nível ainda a incha um pouco.
		var grow: float = smoothstep(0.0, 0.3, u)
		var fade: float = alpha * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.55, 1.0, u))
		var flicker: float = 1.0 + 0.1 * sin(_time * 13.0 + _flame_phase[i])
		var height: float = FLAME_HEIGHT[level] * (0.85 + 0.35 * intensity) * _flame_scale[i] * (0.3 + 0.7 * grow) * flicker * (1.0 - 0.3 * smoothstep(0.6, 1.0, u))
		var half: float = height * 0.34
		var base: Vector2 = _flame_base[i] + Vector2(0.0, -height * 0.18 * u)
		var lean: float = _flame_lean[i]
		var phase: float = _flame_phase[i]
		var skew: float = _flame_skew[i]
		# Uma língua menor ao lado da principal, inclinada para o outro lado: a chama vira um tufo.
		var side: float = 1.0 if sin(phase * 3.0) > 0.0 else -1.0
		var licking: Vector2 = base + Vector2(side * half * 1.1, height * 0.06)
		_flame_layer(licking, height * 0.58, half * 0.62, -side * 0.3, phase + 2.0, skew, Color(ORANGE, 0.95 * fade))
		_flame_layer(base, height, half, lean, phase + 1.0, skew, Color(FLAME_RED, 0.92 * fade))
		_flame_layer(base, height * 0.86, half * 0.74, lean, phase + 0.74, skew, Color(ORANGE, 0.95 * fade))
		_flame_layer(base, height * 0.68, half * 0.5, lean, phase + 0.5, skew, Color(YELLOW, 0.97 * fade))
		if level >= 5:
			_flame_layer(base, height * 0.46, half * 0.26, lean, phase + 0.26, skew, Color(HOT, fade))


func _flame_layer(base: Vector2, height: float, half: float, lean: float, phase: float, skew: float, color: Color) -> void:
	_shape_flame(base, height, half, lean, phase, skew)
	draw_colored_polygon(_flame_shape, color)


# ------------------------------------------------------------------ raios
## Uma descarga de raios em leque completo (cima, baixo, lados e diagonais), por menos de um segundo.
func _discharge() -> void:
	var count: int = DISCHARGE_COUNT[level]
	if count == 0:
		return
	var origin: Vector2 = get_global_transform() * focus.get_center()
	var screen: Rect2 = get_viewport_rect()
	var turn: float = _rng.randf() * TAU
	for i in count:
		var angle: float = turn + TAU * (float(i) + _rng.randf_range(-0.25, 0.25)) / count
		var direction := Vector2.from_angle(angle)
		var edge: float = _distance_to_edge(origin, direction, screen)
		# Para baixo fica no meio do caminho: a van e a estrada não ficam cobertas.
		var span: float = DISCHARGE_SPAN[level] * (0.65 if direction.y > 0.5 else 1.0)
		var reach: float = maxf(BOLT_REACH[level], edge * span)
		_make_bolt(_slot(_bolt_age, _bolt_life), angle, reach, BOLT_WIDTH[level] * 1.2, 0.7, true)
	set_process(true)


func _distance_to_edge(origin: Vector2, direction: Vector2, rect: Rect2) -> float:
	var nearest: float = INF
	if direction.x > 0.001:
		nearest = minf(nearest, (rect.end.x - origin.x) / direction.x)
	elif direction.x < -0.001:
		nearest = minf(nearest, (rect.position.x - origin.x) / direction.x)
	if direction.y > 0.001:
		nearest = minf(nearest, (rect.end.y - origin.y) / direction.y)
	elif direction.y < -0.001:
		nearest = minf(nearest, (rect.position.y - origin.y) / direction.y)
	return maxf(nearest, 0.0) if nearest != INF else 0.0


func _make_bolt(slot: int, angle: float, reach: float, width: float, life: float, branches: bool) -> void:
	var direction := Vector2.from_angle(angle)
	# A origem fica dentro do número: o raio sai de trás dele, como energia que escapa da pontuação.
	var from: Vector2 = focus.get_center() + Vector2(direction.x * focus.size.x * 0.18, direction.y * focus.size.y * 0.18)
	var main: PackedVector2Array = _zigzag(from, from + direction * reach, 1.0)
	_bolt_main[slot] = main
	_bolt_branch_a[slot] = PackedVector2Array()
	_bolt_branch_b[slot] = PackedVector2Array()
	if branches and main.size() > 5:
		var first: int = _rng.randi_range(2, main.size() - 3)
		_bolt_branch_a[slot] = _branch(main[first], direction, reach)
		if level >= 6 and main.size() > 7:
			var second: int = clampi(first + _rng.randi_range(2, 3), 2, main.size() - 3)
			_bolt_branch_b[slot] = _branch(main[second], direction, reach)
	_bolt_age[slot] = 0.0
	_bolt_life[slot] = life
	_bolt_width[slot] = width
	set_process(true)


func _branch(from: Vector2, direction: Vector2, reach: float) -> PackedVector2Array:
	var turned: Vector2 = direction.rotated(_rng.randf_range(0.5, 0.95) * (1.0 if _rng.randf() < 0.5 else -1.0))
	return _zigzag(from, from + turned * reach * _rng.randf_range(0.2, 0.32), 0.7)


## Caminho em zigue-zague de um ponto a outro: os desvios alternam de lado, como nos desenhos animados.
func _zigzag(from: Vector2, to: Vector2, amount: float) -> PackedVector2Array:
	var length: float = from.distance_to(to)
	var steps: int = clampi(int(length / 34.0), 4, 13)
	var jag: float = clampf(length * 0.07, 9.0, 26.0) * amount
	var side: Vector2 = (to - from).orthogonal().normalized()
	var points := PackedVector2Array([from])
	var sign_now: float = 1.0 if _rng.randf() < 0.5 else -1.0
	for i in range(1, steps):
		points.append(from.lerp(to, float(i) / steps) + side * sign_now * jag * _rng.randf_range(0.5, 1.0))
		sign_now = -sign_now
	points.append(to)
	return points


func _draw_bolts(alpha: float) -> void:
	for i in BOLT_SLOTS:
		if _bolt_age[i] >= _bolt_life[i]:
			continue
		var age: float = _bolt_age[i]
		var fade: float = alpha * (1.0 - smoothstep(0.45, 1.0, age / _bolt_life[i]))
		var grow: float = clampf(age / BOLT_GROW, 0.0, 1.0)
		_draw_path(_bolt_main[i], _bolt_width[i], fade, 1.0 - (1.0 - grow) * (1.0 - grow), true)
		var late: float = clampf((age - 0.05) / BOLT_GROW, 0.0, 1.0)
		_draw_path(_bolt_branch_a[i], _bolt_width[i] * 0.5, fade, late, false)
		_draw_path(_bolt_branch_b[i], _bolt_width[i] * 0.5, fade, late, false)


## Três camadas (contorno azul-escuro, corpo azul elétrico, núcleo quase branco); o principal afina em dois
## trechos até a ponta. `reveal` de 0 a 1 mostra só o começo do caminho, para o raio "crescer".
func _draw_path(points: PackedVector2Array, width: float, alpha: float, reveal: float, taper: bool) -> void:
	var segments: int = points.size() - 1
	if segments < 1 or reveal <= 0.0 or alpha <= 0.0:
		return
	var shown: float = reveal * segments
	var last: int = mini(ceili(shown), segments)
	var path: PackedVector2Array = points.slice(0, last + 1)
	if last >= 1 and shown < last:
		path[last] = points[last - 1].lerp(points[last], shown - (last - 1))
	if path.size() < 2:
		return
	var parts: Array[PackedVector2Array] = []
	if taper:
		var cuts: Array[int] = [0, ceili(segments / 2.0), segments]
		for part in 2:
			var end: int = mini(cuts[part + 1], path.size() - 1)
			if end > cuts[part]:
				parts.append(path.slice(cuts[part], end + 1))
	else:
		parts.append(path)
	var colors: Array[Color] = [Color(BOLT_EDGE, 0.95 * alpha), Color(BOLT_BODY, alpha), Color(BOLT_CORE, alpha)]
	var widths: Array[float] = [width, width * 0.58, maxf(width * 0.2, 1.8)]
	for layer in 3:
		for part in parts.size():
			var thickness: float = widths[layer] * (BOLT_TAPER[mini(part, 1)] if taper else 1.0)
			draw_polyline(parts[part], colors[layer], maxf(thickness, 1.4), true)


# ------------------------------------------------------------------ brasas, faíscas e explosões
func _draw_embers(alpha: float) -> void:
	for i in EMBER_COUNT:
		if _ember_age[i] >= _ember_life[i]:
			continue
		var u: float = _ember_age[i] / _ember_life[i]
		draw_circle(_ember_position[i], _ember_radius[i] * (1.0 - 0.5 * u), Color(HOT.lerp(ORANGE, u), (1.0 - u) * alpha))


func _draw_sparks(alpha: float) -> void:
	for i in SPARK_COUNT:
		if _spark_age[i] >= _spark_life[i]:
			continue
		var life: float = 1.0 - _spark_age[i] / _spark_life[i]
		var tail: Vector2 = _spark_velocity[i].normalized() * (4.0 + 8.0 * life)
		var color: Color = HOT.lerp(ArcadeUi.AMBER, 1.0 - life)
		color.a = life * alpha
		draw_line(_spark_position[i], _spark_position[i] - tail, color, 2.0 + life * 1.5, true)


func _draw_explosions() -> void:
	for i in EXPLOSION_SLOTS:
		if _explosion_age[i] >= EXPLOSION_TIME:
			continue
		var t: float = _explosion_age[i] / EXPLOSION_TIME
		var center: Vector2 = _explosion_center[i]
		var radius: float = (20.0 + 74.0 * (1.0 - (1.0 - t) * (1.0 - t))) * _explosion_power[i]
		# Estrela irregular que se abre e some, com uma estrela menor e quente por dentro e um anel.
		_shape_star(center, radius, i)
		draw_colored_polygon(_star, Color(ORANGE, 0.8 * (1.0 - t)))
		_shape_star(center, radius * 0.6, i + 3)
		draw_colored_polygon(_star, Color(HOT, pow(1.0 - t, 1.5)))
		draw_arc(center, radius * 1.12, 0.0, TAU, 36, Color(ArcadeUi.AMBER_LIGHT, 0.8 * (1.0 - t)), 5.0 * (1.0 - t) + 1.0, true)


func _shape_star(center: Vector2, radius: float, seed_value: int) -> void:
	for k in _star.size():
		var spike: float = radius * (1.0 + 0.28 * sin(k * 1.9 + seed_value)) if k % 2 == 0 else radius * 0.46
		_star[k] = center + Vector2.from_angle(k * TAU / _star.size() + seed_value * 0.37) * spike


func _draw() -> void:
	if not is_processing():
		return
	var alpha: float = _fade
	_draw_flames(alpha)
	_draw_embers(alpha)
	_draw_bolts(alpha)
	_draw_sparks(alpha)
	_draw_explosions()
