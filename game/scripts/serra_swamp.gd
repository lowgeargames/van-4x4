extends RefCounted
## Pântano da Serra (WP-12A): fonte única do traçado, usada pelo gerador (tools/build_serra_swamp.gd),
## pelos limites, pelo piso da van e pelo cenário. Fica a oeste do mapa antigo, atrás da grande montanha.
## Coordenadas X/Z do mundo, em metros.

## Retângulo novo (600 x 600 m), colado na borda oeste (x = -500) do mapa antigo.
const AREA := Rect2(-1100.0, -500.0, 600.0, 600.0)
const STEP: int = 2
const GRID: int = 301
const SECTOR_CELLS: int = 100
const FLOOR: float = 44.0
## Nível comum das poças: o chão em volta de cada uma se acomoda a ele.
const WATER: float = 43.6

## Poças e alagados: [x, z, raio x, raio z, giro, profundidade].
const POOLS := [
	# grandes
	[-902.0, -146.0, 52.0, 32.0, 0.4, 0.75], [-728.0, -318.0, 48.0, 38.0, -0.3, 0.8],
	[-968.0, -348.0, 38.0, 56.0, 0.1, 0.9], [-764.0, -34.0, 34.0, 22.0, 0.9, 0.6],
	# médias
	[-648.0, -176.0, 18.0, 12.0, 0.5, 0.5], [-826.0, -288.0, 22.0, 15.0, -0.6, 0.55],
	[-884.0, -236.0, 15.0, 17.0, 0.2, 0.5], [-690.0, -92.0, 16.0, 11.0, -0.2, 0.45],
	[-992.0, -88.0, 24.0, 17.0, 0.7, 0.6], [-862.0, -418.0, 21.0, 15.0, 0.0, 0.55],
	[-640.0, -396.0, 18.0, 14.0, 1.1, 0.5], [-1022.0, -232.0, 17.0, 25.0, -0.2, 0.65],
	[-806.0, 42.0, 21.0, 13.0, 0.3, 0.5], [-604.0, -252.0, 14.0, 11.0, -0.8, 0.4],
	[-906.0, -52.0, 19.0, 14.0, -0.5, 0.5], [-690.0, -428.0, 15.0, 12.0, 0.4, 0.45],
	# pequenas
	[-828.0, -214.0, 7.0, 5.0, 0.6, 0.3], [-876.0, -178.0, 5.5, 7.0, -0.4, 0.3], [-846.0, -160.0, 5.0, 4.0, 0.0, 0.25],
	[-792.0, -162.0, 7.0, 5.0, 1.2, 0.3], [-742.0, -128.0, 6.0, 4.5, 0.2, 0.28], [-668.0, -122.0, 5.0, 4.0, -0.7, 0.25],
	[-626.0, -146.0, 7.0, 5.0, 0.9, 0.3], [-576.0, -178.0, 6.0, 4.5, 0.3, 0.25], [-700.0, -248.0, 8.0, 6.0, -0.9, 0.35],
	[-784.0, -250.0, 6.0, 8.0, 0.5, 0.3], [-908.0, -312.0, 9.0, 6.0, 0.8, 0.35], [-812.0, -354.0, 7.0, 9.0, -0.3, 0.35],
	[-880.0, -104.0, 8.0, 6.0, 0.4, 0.3], [-820.0, -64.0, 6.0, 5.0, -0.5, 0.28], [-956.0, -158.0, 7.0, 9.0, 0.0, 0.35],
	[-748.0, -192.0, 5.0, 4.0, 0.7, 0.22], [-666.0, -326.0, 7.0, 6.0, 0.1, 0.3], [-944.0, -226.0, 6.0, 5.0, -1.0, 0.3],
	[-722.0, 28.0, 6.0, 5.0, 0.9, 0.25], [-858.0, -8.0, 9.0, 6.0, -0.2, 0.35], [-618.0, -62.0, 5.0, 4.0, 0.3, 0.22],
	[-1008.0, -420.0, 10.0, 8.0, 0.6, 0.4], [-914.0, -458.0, 9.0, 6.0, -0.4, 0.35],
]

## Morros do interior: [x, z, raio, altura].
const HILLS := [
	[-812.0, -202.0, 46.0, 7.5], [-722.0, -214.0, 58.0, 11.0], [-930.0, -272.0, 48.0, 9.0],
	[-760.0, -424.0, 70.0, 14.0], [-1012.0, -464.0, 80.0, 18.0], [-658.0, -18.0, 46.0, 9.0],
	[-952.0, 22.0, 66.0, 13.0], [-778.0, -106.0, 34.0, 5.5], [-640.0, -318.0, 44.0, 8.0],
	[-868.0, -350.0, 36.0, 7.0], [-1040.0, -150.0, 52.0, 11.0],
]

## Trilhas dentro do pântano, com a cota projetada: x, z, y. As duas saem do mapa antigo e se
## encontram junto à carretinha.
const TRAILS := [
	[Vector3(-500, -122, 58.6), Vector3(-545, -134, 55.0), Vector3(-600, -120, 49.0), Vector3(-662, -142, 45.2),
		Vector3(-716, -160, 45.4), Vector3(-766, -142, 47.5), Vector3(-818, -166, 46.4), Vector3(-846, -188, 46.2)],
	[Vector3(-500, 2, 76.4), Vector3(-544, -10, 73.0), Vector3(-588, 20, 64.5), Vector3(-640, 36, 56.0),
		Vector3(-692, 6, 50.0), Vector3(-722, -52, 46.0), Vector3(-756, -90, 45.6), Vector3(-800, -128, 46.2), Vector3(-846, -188, 46.2)],
]
## Trechos que ligam as trilhas à estrada antiga: ali o relevo fica como está, só a terra aparece e a
## mata abre passagem.
const APPROACHES := [
	[Vector2(-381, -102), Vector2(-424, -113), Vector2(-466, -119), Vector2(-500, -122)],
	[Vector2(-325, 6), Vector2(-372, 17), Vector2(-436, 13), Vector2(-500, 2)],
]
const TRAIL_HALF: float = 4.0

## Onde a carretinha ficou atolada e para onde o engate dela aponta.
const TRAILER_SPOT := Vector2(-851.0, -196.0)
const TRAILER_FACING := Vector2(0.86, 0.5)


## Dentro do mapa jogável, a "margin" metros da borda: o quadrado antigo ou o retângulo do pântano.
static func playable(p: Vector2, margin: float) -> bool:
	if absf(p.x) <= 500.0 - margin and absf(p.y) <= 500.0 - margin:
		return true
	return p.x >= AREA.position.x + margin and p.x <= -500.0 + margin and p.y >= AREA.position.y + margin and p.y <= AREA.end.y - margin


## Raio relativo na poça (1 = beira d'água), com contorno irregular.
static func pool_radius(pool: Array, p: Vector2) -> float:
	var uv: Vector2 = (p - Vector2(pool[0], pool[1])).rotated(-float(pool[4])) / Vector2(pool[2], pool[3])
	var angle: float = uv.angle()
	var wobble: float = 1.0 + 0.2 * sin(3.0 * angle + float(pool[0])) + 0.12 * sin(5.0 * angle + float(pool[1]))
	return uv.length() / wobble


## Ponto da beira d'água na direção "angle" (para desenhar o espelho e o contorno).
static func pool_rim(pool: Array, angle: float, ratio: float) -> Vector2:
	var wobble: float = 1.0 + 0.2 * sin(3.0 * angle + float(pool[0])) + 0.12 * sin(5.0 * angle + float(pool[1]))
	var local := Vector2(cos(angle) * float(pool[2]), sin(angle) * float(pool[3])) * wobble * ratio
	return Vector2(pool[0], pool[1]) + local.rotated(float(pool[4]))


## Índice da poça que cobre o ponto, ou -1.
static func pool_at(p: Vector2) -> int:
	for i in POOLS.size():
		var pool: Array = POOLS[i]
		var reach: float = maxf(pool[2], pool[3]) * 1.35
		if absf(p.x - float(pool[0])) < reach and absf(p.y - float(pool[1])) < reach and pool_radius(pool, p) < 1.0:
			return i
	return -1


## Distância à trilha mais próxima dentro do pântano.
static func trail_distance(p: Vector2) -> float:
	var best: float = 1.0e9
	for trail: Array in TRAILS:
		for i in trail.size() - 1:
			var a := Vector2(trail[i].x, trail[i].y)
			var b := Vector2(trail[i + 1].x, trail[i + 1].y)
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best


## Distância ao trecho de ligação mais próximo, no mapa antigo.
static func approach_distance(p: Vector2) -> float:
	if p.x > -300.0 or p.y < -140.0 or p.y > 40.0:
		return 1.0e9
	var best: float = 1.0e9
	for road: Array in APPROACHES:
		for i in road.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, road[i], road[i + 1])))
	return best


## A vegetação do mapa antigo não nasce na passagem.
static func reserved(p: Vector2, margin: float = 0.0) -> bool:
	return approach_distance(p) < 6.5 + margin


# --- Relevo e pintura (só o gerador usa) ---

# Cota e peso da trilha no ponto: [peso 0..1, cota].
static func _trail_grade(p: Vector2) -> Vector2:
	var weight: float = 0.0
	var level: float = 0.0
	var total: float = 0.0
	for trail: Array in TRAILS:
		for i in trail.size() - 1:
			var a := Vector2(trail[i].x, trail[i].y)
			var b := Vector2(trail[i + 1].x, trail[i + 1].y)
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
			var d: float = p.distance_to(q)
			if d >= TRAIL_HALF + 16.0:
				continue
			var near: float = 1.0 - smoothstep(TRAIL_HALF, TRAIL_HALF + 16.0, d)
			var share: float = near / pow(maxf(d, 1.0), 2.0)
			weight = maxf(weight, near)
			level += share * lerpf(trail[i].z, trail[i + 1].z, a.distance_to(q) / a.distance_to(b))
			total += share
	return Vector2(weight, level / total) if total > 0.0 else Vector2.ZERO


## Altura do pântano. "edge" é a cota da borda oeste do mapa antigo neste z (e a média dela em volta).
static func height(p: Vector2, edge: float, edge_smooth: float, noise: FastNoiseLite) -> float:
	var west: float = -500.0 - p.x
	var h: float = FLOOR + noise.get_noise_2d(p.x, p.y) * 1.7 + noise.get_noise_2d(p.x * 4.6, p.y * 4.6) * 0.55
	for hill: Array in HILLS:
		var d: float = p.distance_to(Vector2(hill[0], hill[1])) / float(hill[2])
		if d < 1.0:
			h += float(hill[3]) * 0.5 * (1.0 + cos(PI * d))
	# Encostas nas três bordas externas: o pântano é uma bacia.
	var rim: float = minf(p.x - AREA.position.x, minf(p.y - AREA.position.y, AREA.end.y - p.y))
	h += (1.0 - smoothstep(8.0, 96.0, rim)) * (27.0 + noise.get_noise_2d(p.x * 1.7, p.y * 1.7) * 12.0)
	for pool: Array in POOLS:
		var reach: float = maxf(pool[2], pool[3]) * 2.2
		if absf(p.x - float(pool[0])) > reach or absf(p.y - float(pool[1])) > reach:
			continue
		var r: float = pool_radius(pool, p)
		# Primeiro a margem se acomoda ao nível, depois a bacia é escavada.
		h = lerpf(h, WATER + 0.22, 1.0 - smoothstep(1.12, 1.75, r))
		if r < 1.12:
			var bed: float = WATER - float(pool[5]) * (1.0 - pow(minf(r, 1.0), 4.0)) if r < 1.0 else WATER + (r - 1.0) * 1.9
			h = minf(h, bed)
	var graded: Vector2 = _trail_grade(p)
	if graded.x > 0.0:
		h = lerpf(h, graded.y, graded.x)
	# Berço onde a carretinha atolou.
	h -= 0.16 * (1.0 - smoothstep(1.0, 4.5, p.distance_to(TRAILER_SPOT)))
	# Emenda com o mapa antigo: a montanha desce até o fundo; quanto mais alta, mais longa a descida.
	var width: float = clampf((edge_smooth - FLOOR) * 2.3, 100.0, 290.0)
	var joined: float = lerpf(edge, edge_smooth, smoothstep(0.0, 70.0, west))
	var t: float = smoothstep(0.0, width, west)
	var gully: float = noise.get_noise_2d(p.x * 3.1, p.y * 3.1) * 9.0 * smoothstep(0.0, 50.0, west) * (1.0 - t) * smoothstep(70.0, 130.0, edge_smooth)
	var slope: float = lerpf(joined, h, t) + gully
	if graded.x > 0.0:
		slope = lerpf(slope, graded.y, graded.x * smoothstep(0.0, 26.0, west))
	return slope


## Quanto do ponto é mato e capim (0 = lama): só nas transições, no alto e nas bordas.
static func green(p: Vector2, h: float, noise: FastNoiseLite) -> float:
	var wobble: float = noise.get_noise_2d(p.x * 2.4, p.y * 2.4)
	var seam: float = 1.0 - smoothstep(34.0, 96.0, -500.0 - p.x + wobble * 40.0)
	var rim: float = minf(p.x - AREA.position.x, minf(p.y - AREA.position.y, AREA.end.y - p.y))
	var edge: float = 1.0 - smoothstep(26.0, 62.0, rim + wobble * 30.0)
	var high: float = smoothstep(56.0, 66.0, h + wobble * 6.0)
	var value: float = maxf(seam, maxf(edge, high))
	return value * smoothstep(TRAIL_HALF - 0.5, TRAIL_HALF + 2.5, trail_distance(p))
