extends RefCounted
## Complexo de drift da Serra (WP-11B): fonte única do traçado, do pátio, das ligações, das cotas e dos
## limites. Coordenadas X/Z do mundo, em metros (o sul do mapa é Z positivo).
## O gerador (tools/build_serra_world.gd) molda o terreno por height() e area_distance(), pinta o
## acostamento e grava a máscara do asfalto (bake_mask) e as cotas de antes da obra. Em jogo, o shader
## do terreno desenha o asfalto por essa máscara e a van o reconhece por sdf(): imagem e piso são a mesma
## conta. Mudar o traçado exige regerar o mundo (ver docs/DEMO_STATUS.md).

## Vértices do circuito fechado: [x, z, raio da curva, meia largura, zebra (0 nada, 1 dentro, 2 fora)].
## Começa na reta principal, ao sul, andando para leste.
const CORNERS: Array = [
	[-240, 462, 45, 9.0, 0], [300, 462, 55, 9.5, 2], [312, 300, 32, 8.5, 1], [248, 300, 24, 9.0, 1],
	[248, 408, 24, 9.0, 1], [190, 408, 24, 9.0, 1], [190, 318, 30, 8.5, 1], [135, 322, 35, 8.0, 0],
	[92, 364, 30, 8.0, 1], [42, 364, 30, 8.0, 0], [6, 330, 30, 8.0, 1], [-38, 334, 30, 8.0, 0],
	[-92, 372, 35, 8.0, 0], [-128, 412, 28, 8.0, 1], [-180, 414, 28, 8.0, 0], [-212, 388, 26, 8.0, 1],
	[-258, 388, 34, 8.5, 0], [-298, 425, 30, 9.0, 1],
]
## Pátio de manobras: retângulo de cantos redondos (centro, meio tamanho, raio), colado na reta principal.
const YARD_CENTER := Vector2(20.0, 422.0)
const YARD_HALF := Vector2(100.0, 34.0)
const YARD_ROUND: float = 18.0
## Atalhos internos [de, até] e a meia largura deles.
const LINKS: Array = [
	[Vector2(66, 364), Vector2(52, 396)], [Vector2(108, 432), Vector2(190, 370)], [Vector2(-76, 424), Vector2(-130, 412)],
]
const LINK_HALF: float = 6.5
## Entradas a partir da estrada principal: da beira dela até o circuito.
const ACCESS: Array = [
	[Vector2(90, 247), Vector2(106, 284), Vector2(124, 321)],
	[Vector2(-262, 340), Vector2(-266, 364), Vector2(-258, 389)],
]
const ACCESS_HALF: float = 5.5

## Contorno da área terraplenada; fora dele o relevo volta ao natural numa faixa de transição.
const AREA: Array = [
	Vector2(-322, 368), Vector2(-268, 372), Vector2(-205, 372), Vector2(-130, 360), Vector2(-78, 346),
	Vector2(-40, 314), Vector2(8, 308), Vector2(48, 336), Vector2(95, 342), Vector2(135, 300), Vector2(190, 292),
	Vector2(250, 278), Vector2(325, 278), Vector2(348, 300), Vector2(348, 482), Vector2(-300, 482), Vector2(-330, 440),
]
## Cotas de projeto numa grade (colunas em X_NODES, linhas em Z_NODES), interpoladas sem quinas. O vale
## sobe para o sul (uns 8% ao norte, 5% no pátio e na reta principal, bem menos que o morro original):
## as pernas norte-sul têm subida e descida.
const X_NODES: Array = [-340.0, -240.0, -140.0, -40.0, 60.0, 160.0, 260.0, 360.0]
const Z_NODES: Array = [280.0, 340.0, 400.0, 460.0, 520.0]
const LEVELS: Array = [
	[54.0, 56.0, 60.0, 63.0, 68.0], [48.0, 49.5, 54.0, 57.0, 61.0], [45.0, 48.0, 53.0, 56.0, 60.0],
	[45.5, 48.5, 53.5, 56.5, 60.5], [48.5, 52.0, 57.0, 60.0, 64.0], [50.0, 54.0, 59.0, 62.0, 66.0],
	[48.0, 52.0, 57.0, 60.0, 64.0], [49.0, 54.0, 60.0, 63.0, 67.0],
]

## Limite do mapa neste lado: cerca contínua, rente à parede invisível (491) e adiantada atrás da pista.
const FENCE: Array = [
	Vector2(-489, 330), Vector2(-489, 489), Vector2(-345, 489), Vector2(-315, 482), Vector2(358, 482),
	Vector2(388, 489), Vector2(489, 489), Vector2(489, 330),
]
## Muretas por fora das curvas rápidas: [vértice, folga além da borda do asfalto].
const GUARDS: Array = [[1, 7.5], [2, 9.0], [4, 8.0], [17, 8.0]]

## Máscara do asfalto: canto, tamanho em metros e metros por pixel.
const MASK_ORIGIN := Vector2(-336.0, 232.0)
const MASK_SIZE := Vector2(692.0, 256.0)
const MASK_TEXEL: float = 0.5
## Distância (m) que o canal vermelho representa de cada lado da borda.
const SDF_RANGE: float = 12.0
## Recorte do terreno (índices da grade de 2 m) cujas cotas de antes da obra são guardadas.
const BASE_FROM := Vector2i(50, 340)
const BASE_TO := Vector2i(460, 500)

const MASK_PATH := "res://assets/environment/serra/drift_mask.res"
const BASE_PATH := "res://assets/environment/serra/drift_base.res"

static var _mask: Image
static var _base: Image
static var _line: Array = []


# ---------------------------------------------------------------- traçado
## Eixo do circuito amostrado a cada metro: {"p", "dir", "half", "s", "corner" (-1 na reta), "turn"
## (+1 vira para a direita de quem avança)}.
static func centerline() -> Array:
	if not _line.is_empty():
		return _line
	var count: int = CORNERS.size()
	var arcs: Array = []
	for i in count:
		var corner: Array = CORNERS[i]
		var here := Vector2(corner[0], corner[1])
		var back: Vector2 = (_point(i - 1) - here).normalized()
		var ahead: Vector2 = (_point(i + 1) - here).normalized()
		var inside: float = acos(clampf(back.dot(ahead), -1.0, 1.0))
		var radius: float = corner[2]
		var reach: float = radius / tan(inside * 0.5)
		var center: Vector2 = here + (back + ahead).normalized() * radius / sin(inside * 0.5)
		var from: Vector2 = here + back * reach
		var to: Vector2 = here + ahead * reach
		var sweep: float = wrapf((to - center).angle() - (from - center).angle(), -PI, PI)
		arcs.append({"from": from, "to": to, "center": center, "sweep": sweep})
	var s: float = 0.0
	# Da saída do vértice 0 (começo da reta principal) até fechar a curva dele.
	for step in count:
		var i: int = (step + 1) % count
		var last: Dictionary = arcs[(i - 1 + count) % count]
		var arc: Dictionary = arcs[i]
		var straight: Vector2 = (arc.from as Vector2) - (last.to as Vector2)
		var length: float = straight.length()
		var pieces: int = maxi(ceili(length), 1)
		for k in pieces:
			var t: float = float(k) / pieces
			_line.append({"p": (last.to as Vector2) + straight * t, "dir": straight.normalized(),
				"half": lerpf(CORNERS[(i - 1 + count) % count][3], CORNERS[i][3], t), "s": s + length * t, "corner": -1, "turn": 0.0})
		s += length
		var radius: float = CORNERS[i][2]
		var arc_length: float = radius * absf(arc.sweep)
		pieces = maxi(ceili(arc_length), 1)
		var spoke: Vector2 = (arc.from as Vector2) - (arc.center as Vector2)
		for k in pieces:
			var t: float = float(k) / pieces
			var out: Vector2 = spoke.rotated(float(arc.sweep) * t)
			var turn: float = signf(arc.sweep)
			_line.append({"p": (arc.center as Vector2) + out, "dir": Vector2(-out.y, out.x).normalized() * turn,
				"half": CORNERS[i][3], "s": s + arc_length * t, "corner": i, "turn": turn})
		s += arc_length
	return _line


static func length() -> float:
	var line: Array = centerline()
	return float(line.back().s) + (line.back().p as Vector2).distance_to(line[0].p)


## Amostra a "s" metros do começo da reta principal (dá a volta).
static func at(s: float) -> Dictionary:
	var line: Array = centerline()
	var target: float = fposmod(s, length())
	var low: int = 0
	var high: int = line.size() - 1
	while low < high:
		var middle: int = (low + high + 1) >> 1
		if float(line[middle].s) <= target:
			low = middle
		else:
			high = middle - 1
	return line[low]


static func _point(index: int) -> Vector2:
	var corner: Array = CORNERS[posmod(index, CORNERS.size())]
	return Vector2(corner[0], corner[1])


# Distância até a borda do pátio (negativa dentro).
static func yard_distance(p: Vector2) -> float:
	var q: Vector2 = (p - YARD_CENTER).abs() - YARD_HALF + Vector2.ONE * YARD_ROUND
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - YARD_ROUND


static func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


static func polyline_distance(p: Vector2, points: Array) -> float:
	var best: float = 1.0e9
	for i in points.size() - 1:
		best = minf(best, _segment_distance(p, points[i], points[i + 1]))
	return best


# ---------------------------------------------------------------- terreno
## Distância para fora do contorno terraplenado (0 dentro dele).
static func area_distance(p: Vector2) -> float:
	var polygon := PackedVector2Array(AREA)
	if Geometry2D.is_point_in_polygon(p, polygon):
		return 0.0
	var best: float = polyline_distance(p, AREA)
	return minf(best, _segment_distance(p, AREA[-1], AREA[0]))


## Cota de projeto (Catmull-Rom nas duas direções).
static func height(p: Vector2) -> float:
	var column: Array = []
	var u: Vector2i = _span(X_NODES, p.x)
	var tx: float = clampf(inverse_lerp(X_NODES[u.x], X_NODES[u.y], p.x), 0.0, 1.0)
	var v: Vector2i = _span(Z_NODES, p.y)
	var tz: float = clampf(inverse_lerp(Z_NODES[v.x], Z_NODES[v.y], p.y), 0.0, 1.0)
	for offset in range(-1, 3):
		var row: Array = LEVELS[clampi(u.x + offset, 0, X_NODES.size() - 1)]
		column.append(cubic_interpolate(row[v.x], row[v.y], row[maxi(v.x - 1, 0)], row[mini(v.y + 1, row.size() - 1)], tz))
	return cubic_interpolate(column[1], column[2], column[0], column[3], tx)


static func _span(nodes: Array, value: float) -> Vector2i:
	var i: int = 0
	while i < nodes.size() - 2 and value > float(nodes[i + 1]):
		i += 1
	return Vector2i(i, i + 1)


# ---------------------------------------------------------------- consultas em jogo
## Distância até a borda do asfalto, negativa em cima dele; SDF_RANGE longe.
static func sdf(p: Vector2) -> float:
	var uv: Vector2 = (p - MASK_ORIGIN) / MASK_TEXEL - Vector2(0.5, 0.5)
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= MASK_SIZE.x / MASK_TEXEL - 1.0 or uv.y >= MASK_SIZE.y / MASK_TEXEL - 1.0:
		return SDF_RANGE
	var image: Image = mask()
	var cell := Vector2i(uv)
	var f: Vector2 = uv - Vector2(cell)
	var value: float = lerpf(
		lerpf(image.get_pixel(cell.x, cell.y).r, image.get_pixel(cell.x + 1, cell.y).r, f.x),
		lerpf(image.get_pixel(cell.x, cell.y + 1).r, image.get_pixel(cell.x + 1, cell.y + 1).r, f.x), f.y)
	return (value - 0.5) * 2.0 * SDF_RANGE


static func mask() -> Image:
	if _mask == null:
		_mask = load(MASK_PATH) as Image
	return _mask


## O gerador entrega a máscara recém-calculada antes de gravá-la.
static func use_mask(image: Image) -> void:
	_mask = image


## Há algo do complexo a menos de "margin" metros? Vegetação e pedras não nascem aí.
static func reserved(p: Vector2, margin: float = 0.0) -> bool:
	if p.y < 225.0:
		return false
	if sdf(p) < 5.0 + margin:
		return true
	return polyline_distance(p, FENCE) < 3.0 + margin


## Cota de antes da obra no ponto, ou INF fora do recorte guardado. A decoração da carga decide por ela,
## para os sorteios do resto do mapa não mudarem.
static func base_height(p: Vector2) -> float:
	var g: Vector2 = (p + Vector2.ONE * 500.0) / 2.0 - Vector2(BASE_FROM)
	if g.x < 0.0 or g.y < 0.0 or g.x >= BASE_TO.x - BASE_FROM.x or g.y >= BASE_TO.y - BASE_FROM.y:
		return INF
	if _base == null:
		_base = load(BASE_PATH) as Image
	var cell := Vector2i(g)
	var f: Vector2 = g - Vector2(cell)
	return lerpf(
		lerpf(_base.get_pixel(cell.x, cell.y).r, _base.get_pixel(cell.x + 1, cell.y).r, f.x),
		lerpf(_base.get_pixel(cell.x, cell.y + 1).r, _base.get_pixel(cell.x + 1, cell.y + 1).r, f.x), f.y)


## Mureta por fora de uma curva (GUARDS): os pontos dela, de 4 em 4 metros.
static func guard_points(guard: Array) -> Array:
	var points: Array = []
	var since: float = 4.0
	for sample: Dictionary in centerline():
		if sample.corner != guard[0]:
			continue
		since += 1.0
		if since < 4.0:
			continue
		since = 0.0
		var dir: Vector2 = sample.dir
		var outward: Vector2 = Vector2(-dir.y, dir.x) * -float(sample.turn)
		points.append((sample.p as Vector2) + outward * (float(sample.half) + float(guard[1])))
	return points


# ---------------------------------------------------------------- máscara (autoria)
## R = distância à borda, G = zebra (0,5 branca, 1 vermelha), B = pintura (0,5 branca, 1 amarela),
## A = borracha dos pneus.
static func bake_mask() -> Image:
	var size := Vector2i(MASK_SIZE / MASK_TEXEL)
	var distance := PackedFloat32Array()
	distance.resize(size.x * size.y)
	distance.fill(SDF_RANGE)
	var curb := PackedByteArray()
	curb.resize(size.x * size.y)
	var paint := PackedByteArray()
	paint.resize(size.x * size.y)
	var rubber := PackedByteArray()
	rubber.resize(size.x * size.y)
	var line: Array = centerline()
	for i in line.size():
		var a: Dictionary = line[i]
		var b: Dictionary = line[(i + 1) % line.size()]
		_stamp(distance, size, a.p, b.p, a.half)
	for link: Array in LINKS:
		_stamp(distance, size, link[0], link[1], LINK_HALF)
	for road: Array in ACCESS:
		for i in road.size() - 1:
			_stamp(distance, size, road[i], road[i + 1], ACCESS_HALF)
	var reach := Vector2.ONE * SDF_RANGE
	var low := Vector2i((YARD_CENTER - YARD_HALF - reach - MASK_ORIGIN) / MASK_TEXEL)
	var high := Vector2i((YARD_CENTER + YARD_HALF + reach - MASK_ORIGIN) / MASK_TEXEL)
	for y in range(maxi(low.y, 0), mini(high.y, size.y)):
		for x in range(maxi(low.x, 0), mini(high.x, size.x)):
			var p: Vector2 = MASK_ORIGIN + (Vector2(x, y) + Vector2(0.5, 0.5)) * MASK_TEXEL
			distance[y * size.x + x] = minf(distance[y * size.x + x], yard_distance(p))
	_paint_curbs(curb, size, line)
	_paint_lines(paint, size)
	_paint_rubber(rubber, size, line)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var data := PackedByteArray()
	data.resize(size.x * size.y * 4)
	for k in size.x * size.y:
		data[k * 4] = roundi(clampf(distance[k] / (2.0 * SDF_RANGE) + 0.5, 0.0, 1.0) * 255.0)
		data[k * 4 + 1] = curb[k]
		data[k * 4 + 2] = paint[k]
		data[k * 4 + 3] = rubber[k]
	image.set_data(size.x, size.y, false, Image.FORMAT_RGBA8, data)
	return image


static func _stamp(distance: PackedFloat32Array, size: Vector2i, a: Vector2, b: Vector2, half: float) -> void:
	var reach := Vector2.ONE * (half + SDF_RANGE)
	var low := Vector2i((a.min(b) - reach - MASK_ORIGIN) / MASK_TEXEL)
	var high := Vector2i((a.max(b) + reach - MASK_ORIGIN) / MASK_TEXEL)
	for y in range(maxi(low.y, 0), mini(high.y + 1, size.y)):
		for x in range(maxi(low.x, 0), mini(high.x + 1, size.x)):
			var p: Vector2 = MASK_ORIGIN + (Vector2(x, y) + Vector2(0.5, 0.5)) * MASK_TEXEL
			var d: float = _segment_distance(p, a, b) - half
			if d < distance[y * size.x + x]:
				distance[y * size.x + x] = d


static func _dot(map: PackedByteArray, size: Vector2i, p: Vector2, radius: float, value: int) -> void:
	var low := Vector2i((p - Vector2.ONE * radius - MASK_ORIGIN) / MASK_TEXEL)
	var high := Vector2i((p + Vector2.ONE * radius - MASK_ORIGIN) / MASK_TEXEL)
	for y in range(maxi(low.y, 0), mini(high.y + 1, size.y)):
		for x in range(maxi(low.x, 0), mini(high.x + 1, size.x)):
			var q: Vector2 = MASK_ORIGIN + (Vector2(x, y) + Vector2(0.5, 0.5)) * MASK_TEXEL
			if q.distance_to(p) <= radius:
				map[y * size.x + x] = maxi(map[y * size.x + x], value)


static func _stroke(map: PackedByteArray, size: Vector2i, a: Vector2, b: Vector2, radius: float, value: int) -> void:
	var steps: int = maxi(ceili(a.distance_to(b) / (MASK_TEXEL * 0.5)), 1)
	for i in steps + 1:
		_dot(map, size, a.lerp(b, float(i) / steps), radius, value)


# Zebras: faixa de 1,4 m rente à borda, em blocos de 2 m, dentro (1) ou fora (2) das curvas marcadas.
# Pixel a pixel pelo arco, para os blocos saírem inteiros também no raio de fora.
static func _paint_curbs(map: PackedByteArray, size: Vector2i, line: Array) -> void:
	for corner in CORNERS.size():
		var where: int = CORNERS[corner][4]
		if where == 0:
			continue
		var samples: Array = line.filter(func(sample: Dictionary) -> bool: return sample.corner == corner)
		var first: Dictionary = samples[0]
		var radius: float = CORNERS[corner][2]
		var half: float = CORNERS[corner][3]
		var dir: Vector2 = first.dir
		var center: Vector2 = (first.p as Vector2) + Vector2(-dir.y, dir.x) * float(first.turn) * radius
		var start: float = ((first.p as Vector2) - center).angle()
		var sweep: float = wrapf(((samples.back().p as Vector2) - center).angle() - start, -PI, PI)
		var near: float = radius - half if where == 1 else radius + half - 1.4
		var reach := Vector2.ONE * (near + 1.4)
		var low := Vector2i((center - reach - MASK_ORIGIN) / MASK_TEXEL)
		var high := Vector2i((center + reach - MASK_ORIGIN) / MASK_TEXEL)
		for y in range(maxi(low.y, 0), mini(high.y + 1, size.y)):
			for x in range(maxi(low.x, 0), mini(high.x + 1, size.x)):
				var offset: Vector2 = MASK_ORIGIN + (Vector2(x, y) + Vector2(0.5, 0.5)) * MASK_TEXEL - center
				var distance: float = offset.length()
				if distance < near or distance > near + 1.4:
					continue
				var t: float = wrapf(offset.angle() - start, -PI, PI) / sweep
				if t >= 0.0 and t <= 1.0:
					map[y * size.x + x] = 128 if int(t * absf(sweep) * radius / 2.0) % 2 == 0 else 255


static func _paint_lines(map: PackedByteArray, size: Vector2i) -> void:
	# Eixo tracejado e linha de largada quadriculada na reta principal.
	for i in 43:
		var x: float = -190.0 + i * 10.0
		if absf(x + 20.0) > 8.0:
			_stroke(map, size, Vector2(x, 462), Vector2(x + 4.0, 462), 0.3, 128)
	for column in 2:
		for row in 12:
			if (row + column) % 2 == 0:
				var corner := Vector2(-22.0 + column * 1.5, 453.0 + row * 1.5)
				for k in 3:
					_stroke(map, size, corner + Vector2(0.25, 0.25 + k * 0.5), corner + Vector2(1.25, 0.25 + k * 0.5), 0.4, 128)
	# Pátio: círculo amarelo de manobra e boxes pintados na beira de cima.
	for i in 128:
		var angle: float = TAU * i / 128.0
		_dot(map, size, Vector2(14, 420) + Vector2.from_angle(angle) * 17.0, 0.35, 255)
	for i in 9:
		var x: float = -56.0 + i * 11.0
		_stroke(map, size, Vector2(x, 391), Vector2(x, 399), 0.3, 128)
	_stroke(map, size, Vector2(-56, 391), Vector2(32, 391), 0.3, 128)


# Marcas de pneu: um par de trilhos que abre por fora, corta por dentro e volta a abrir em cada curva
# fechada, e roscas no pátio.
static func _paint_rubber(map: PackedByteArray, size: Vector2i, line: Array) -> void:
	var arcs: Dictionary = {}
	for sample: Dictionary in line:
		if sample.corner >= 0:
			if not arcs.has(sample.corner):
				arcs[sample.corner] = []
			arcs[sample.corner].append(sample)
	for corner: int in arcs:
		var samples: Array = arcs[corner]
		for i in samples.size():
			var sample: Dictionary = samples[i]
			var t: float = float(i) / maxf(samples.size() - 1, 1.0)
			var dir: Vector2 = sample.dir
			var inward: Vector2 = Vector2(-dir.y, dir.x) * float(sample.turn)
			var offset: float = float(sample.half) * lerpf(-0.35, 0.4, sin(PI * t))
			var value: int = int(60.0 + 150.0 * sin(PI * clampf(t * 0.9 + 0.05, 0.0, 1.0)))
			var next: Dictionary = samples[mini(i + 1, samples.size() - 1)]
			var next_dir: Vector2 = next.dir
			var next_inward: Vector2 = Vector2(-next_dir.y, next_dir.x) * float(next.turn)
			var next_offset: float = float(next.half) * lerpf(-0.35, 0.4, sin(PI * minf(float(i + 1) / maxf(samples.size() - 1, 1.0), 1.0)))
			for track: float in [-0.9, 0.9]:
				_stroke(map, size, (sample.p as Vector2) + inward * (offset + track), (next.p as Vector2) + next_inward * (next_offset + track), 0.35, value)
	for ring: Array in [[Vector2(-44, 424), 9.0, 0.0, TAU], [Vector2(-44, 424), 7.2, 0.0, TAU], [Vector2(64, 414), 8.0, 0.6, 5.6],
			[Vector2(74, 438), 12.0, 3.0, 5.9], [Vector2(6, 436), 11.0, 4.0, 7.4], [Vector2(24, 408), 6.5, 1.0, 4.4]]:
		var steps: int = int(float(ring[1]) * 14.0)
		for i in steps:
			var angle: float = lerpf(ring[2], ring[3], float(i) / steps)
			_dot(map, size, (ring[0] as Vector2) + Vector2.from_angle(angle) * float(ring[1]), 0.35, 120 + int(70.0 * sin(angle * 2.0)))
