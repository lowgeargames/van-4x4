extends RefCounted
## Rampas da Serra (WP-11A e 11A.2): fonte única de onde ficam e de que tamanho são.
## - SPECS: morros moldados no próprio chão. O gerador do mundo (tools/build_serra_world.gd) aplica
##   `lift()` e `grade()` à altura de cada vértice e tinge a subida com `dirt()`; malha, colisão e
##   normais saem dos mesmos números. Mexer aqui exige regerar o mundo (ver docs/DEMO_STATUS.md).
## - STRUCTURES: ramponas metálicas, montadas na carga por serra_megaramp.gd. O gerador só abre a mata e
##   pinta a terra da entrada.
##
## "pos" é a beirada (x, z), "yaw" o rumo de quem sobe em graus (direção = (sen, cos) em x/z), "length" a
## subida até a beirada, "height" o quanto ela ganha, "power" a curvatura (maior = mais chata no começo e
## mais íngreme na beirada), "drop" a descida logo depois, "approach" a mata aberta antes da subida,
## "landing" o corredor de pouso aberto além da descida e "run" o espaço de arrancada dos testes.
## "width" é a meia-largura total nos morros somados (topo plano até a metade) e a largura do tabuleiro
## nas estruturas.
## Morros com "base" nivelam um corredor: [s, cota] ao longo do eixo (s = metros antes da beirada,
## negativo), plano até "half" para cada lado e emendado no relevo ao longo de "blend".

const SPECS: Array[Dictionary] = [
	{"id": "lombada", "name": "Lombada da Oficina", "pos": Vector2(-354.0, 235.6), "yaw": -156.8,
		"length": 15.0, "height": 1.5, "width": 4.6, "power": 2.1, "drop": 6.0, "run": 40.0, "landing": 20.0},
	{"id": "reta", "name": "Reta do Vale", "pos": Vector2(-124.0, 153.2), "yaw": 90.9,
		"length": 30.0, "height": 2.3, "width": 5.0, "power": 2.1, "drop": 9.0, "run": 40.0, "landing": 30.0},
	{"id": "duplo_a", "name": "Duplo do Pátio (1)", "pos": Vector2(346.2, 55.3), "yaw": 162.3,
		"length": 14.0, "height": 1.0, "width": 4.8, "power": 1.8, "drop": 6.0, "run": 24.0, "landing": 10.0},
	{"id": "duplo_b", "name": "Duplo do Pátio (2)", "pos": Vector2(359.3, 9.1), "yaw": 168.3,
		"length": 16.0, "height": 1.7, "width": 5.0, "power": 2.0, "drop": 8.0, "run": 14.0, "landing": 30.0},
	{"id": "forquilha", "name": "Rampona da Forquilha", "pos": Vector2(-267.9, -206.4), "yaw": 112.0,
		"length": 30.0, "height": 11.0, "power": 2.0, "drop": 14.0, "run": 40.0, "approach": 16.0, "landing": 55.0,
		"base": [[-52.0, 64.6], [-32.0, 64.9], [0.0, 63.4], [14.0, 63.4]], "half": 5.5, "blend": 8.0},
	{"id": "cume", "name": "Rampona do Cume", "pos": Vector2(84.7, -250.2), "yaw": 43.0,
		"length": 30.0, "height": 10.0, "power": 2.0, "drop": 12.0, "run": 56.0, "approach": 0.0, "landing": 30.0,
		"base": [[-94.0, 127.1], [-80.0, 126.9], [-70.0, 127.6], [-58.0, 129.5], [-44.0, 132.4], [-28.0, 135.4], [-14.0, 137.0], [0.0, 138.0], [12.0, 135.0]],
		"half": 6.0, "blend": 12.0},
]

const STRUCTURES: Array[Dictionary] = [
	{"id": "rampona_cinza", "name": "Rampona de Aço", "style": "cinza", "pos": Vector2(-295.1, 59.2), "yaw": 146.3,
		"length": 24.0, "height": 7.5, "width": 9.0, "power": 2.1, "drop": 0.0, "run": 52.0,
		"approach": 20.0, "landing": 70.0},
	{"id": "rampona_represa", "name": "Rampona da Represa", "style": "amarela", "pos": Vector2(275.5, 40.8), "yaw": -110.7,
		"length": 30.0, "height": 10.8, "width": 10.0, "power": 2.0, "drop": 0.0, "run": 26.0,
		"approach": 30.0, "landing": 30.0},
]

## Folga extra, em metros, que a vegetação mantém ao redor do desenho da rampa.
const CLEARANCE: float = 2.5


## Altura somada ao terreno em (x, z) pelo morro mais alto que o cobre (os sem "base").
static func lift(p: Vector2) -> float:
	var best: float = 0.0
	for spec: Dictionary in SPECS:
		if not spec.has("base"):
			best = maxf(best, _lift(spec, p))
	return best


## Corredor nivelado em (x, z): x = quanto a cota manda ali (0 a 1), y = a cota.
static func grade(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	for spec: Dictionary in SPECS:
		if not spec.has("base"):
			continue
		var local: Vector2 = _local(spec, p)
		var weight: float = _grade_weight(spec, local)
		if weight > best.x:
			best = Vector2(weight, grade_height(spec, local.x))
	return best


## Cota do corredor a s metros da beirada: a linha de base (arredondada nas emendas) mais o arrebite.
static func grade_height(spec: Dictionary, s: float) -> float:
	var base: float = 0.0
	for offset: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		base += _base(spec.base, s + offset) / 5.0
	return base + _kick(spec, s)


## Quanto o ponto é chão de terra (0 a 1): o caminho da subida fica à mostra, de terra batida.
static func dirt(p: Vector2) -> float:
	var best: float = 0.0
	for spec: Dictionary in SPECS:
		var local: Vector2 = _local(spec, p)
		var length: float = spec.length
		var drop: float = spec.drop
		if spec.has("base"):
			var first: float = spec.base[0][0]
			var across: float = 1.0 - smoothstep(0.7 * float(spec.half), float(spec.half) + 1.5, absf(local.y))
			var along: float = smoothstep(first, first + 10.0, local.x) * (1.0 - smoothstep(0.3 * drop, drop, local.x))
			best = maxf(best, across * along * 0.95)
			continue
		var width: float = spec.width
		if local.x < -length or local.x > drop or absf(local.y) > width:
			continue
		# A língua de terra é mais estreita no começo da subida e alarga até a beirada.
		var taper: float = lerpf(0.55, 1.0, smoothstep(-length, -0.3 * length, local.x))
		var side: float = 1.0 - smoothstep(0.45 * width * taper, 0.9 * width * taper, absf(local.y))
		var run: float = smoothstep(-length, -0.75 * length, local.x) * (1.0 - smoothstep(0.3 * drop, drop, local.x))
		best = maxf(best, side * run * 0.95)
	# Entrada das estruturas: terra batida na chegada, que também tira o arrasto do pasto.
	for spec: Dictionary in STRUCTURES:
		var local: Vector2 = _local(spec, p)
		var foot: float = -float(spec.length)
		var across: float = 1.0 - smoothstep(0.4 * float(spec.width), 0.65 * float(spec.width), absf(local.y))
		var along: float = smoothstep(foot - 18.0, foot - 8.0, local.x) * (1.0 - smoothstep(foot + 6.0, foot + 10.0, local.x))
		best = maxf(best, across * along * 0.95)
	return best


## O ponto cai no desenho de alguma rampa, na folga ou nos corredores? A vegetação não nasce aí.
static func reserved(p: Vector2) -> bool:
	for spec: Dictionary in SPECS + STRUCTURES:
		var local: Vector2 = _local(spec, p)
		var area: Vector3 = _area(spec)
		if local.x > area.x - CLEARANCE and local.x < area.y + CLEARANCE and absf(local.y) < area.z + CLEARANCE:
			return true
	return false


## Retângulos (x, z) cobrindo cada rampa, para a decoração de beira de estrada.
static func keep_out_areas() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for spec: Dictionary in SPECS + STRUCTURES:
		var frame: Array[Vector2] = _frame(spec)
		var extent: Vector3 = _area(spec)
		var area := Rect2(spec.pos, Vector2.ZERO)
		for along: float in [extent.x, extent.y]:
			for across: float in [-extent.z, extent.z]:
				area = area.expand(spec.pos + frame[0] * along + frame[1] * across)
		areas.append(area.grow(CLEARANCE))
	return areas


## Ponto a "back" metros antes da beirada, no eixo da rampa.
static func approach(spec: Dictionary, back: float) -> Vector2:
	return spec.pos - _frame(spec)[0] * back


static func heading(spec: Dictionary) -> Vector2:
	return _frame(spec)[0]


# Área livre no referencial da rampa: x = começo, y = fim (ao longo), z = meia-largura.
static func _area(spec: Dictionary) -> Vector3:
	var start: float = float(spec.base[0][0]) if spec.has("base") else -float(spec.length)
	var half: float
	if spec.has("base"):
		half = float(spec.half) + float(spec.blend) * 0.6
	elif spec.has("style"):
		half = float(spec.width) * 0.5 + 2.5
	else:
		half = spec.width
	return Vector3(start - float(spec.get("approach", 0.0)), float(spec.drop) + float(spec.landing), half)


# Eixos da rampa em x/z: [frente, direita de quem avança].
static func _frame(spec: Dictionary) -> Array[Vector2]:
	var turn: float = deg_to_rad(spec.yaw)
	var forward := Vector2(sin(turn), cos(turn))
	return [forward, Vector2(-forward.y, forward.x)]


# Posição do ponto no referencial da rampa: x = metros além da beirada, y = metros à direita do eixo.
static func _local(spec: Dictionary, p: Vector2) -> Vector2:
	var frame: Array[Vector2] = _frame(spec)
	var offset: Vector2 = p - spec.pos
	return Vector2(offset.dot(frame[0]), offset.dot(frame[1]))


# Perfil do salto a s metros da beirada: começa rente e encurva para cima; atrás, cai depressa.
static func _kick(spec: Dictionary, s: float) -> float:
	var length: float = spec.length
	var drop: float = spec.drop
	if s <= -length or s >= drop:
		return 0.0
	if s <= 0.0:
		return float(spec.height) * pow((s + length) / length, float(spec.power))
	return float(spec.height) * pow(1.0 - s / drop, 1.6)


static func _lift(spec: Dictionary, p: Vector2) -> float:
	var local: Vector2 = _local(spec, p)
	var width: float = spec.width
	if absf(local.y) > width:
		return 0.0
	return _kick(spec, local.x) * (1.0 - smoothstep(0.5 * width, width, absf(local.y)))


static func _base(points: Array, s: float) -> float:
	if s <= float(points[0][0]):
		return points[0][1]
	for i in range(1, points.size()):
		if s <= float(points[i][0]):
			return lerpf(points[i - 1][1], points[i][1], inverse_lerp(points[i - 1][0], points[i][0], s))
	return points[-1][1]


static func _grade_weight(spec: Dictionary, local: Vector2) -> float:
	var first: float = spec.base[0][0]
	var drop: float = spec.drop
	var half: float = spec.half
	var along: float = smoothstep(first, first + 10.0, local.x) * (1.0 - smoothstep(drop * 0.6, drop + 6.0, local.x))
	return along * (1.0 - smoothstep(half, half + float(spec.blend), absf(local.y)))
