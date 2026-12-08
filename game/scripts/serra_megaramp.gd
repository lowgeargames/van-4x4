extends RefCounted
## Ramponas metálicas (WP-11A.2, tabela STRUCTURES em serra_ramps.gd). Cada uma é uma malha só
## (tabuleiro, longarinas, treliças e fundações, cor por vértice) e um colisor só: o próprio tabuleiro
## mais as paredes laterais e do fundo, no plano das treliças, que fecham o vão: a van não entra por baixo.

const Limits = preload("res://scripts/serra_limits.gd")
const Ramps = preload("res://scripts/serra_ramps.gd")

const STYLES := {
	"cinza": {"deck_a": Color(0.47, 0.49, 0.52), "deck_b": Color(0.39, 0.41, 0.45), "mark_a": Color(0.70, 0.73, 0.76),
		"mark_b": Color(0.30, 0.32, 0.36), "frame": Color(0.30, 0.33, 0.37), "brace": Color(0.55, 0.58, 0.62)},
	"amarela": {"deck_a": Color(0.45, 0.46, 0.48), "deck_b": Color(0.37, 0.38, 0.41), "mark_a": Color(0.97, 0.72, 0.05),
		"mark_b": Color(0.07, 0.07, 0.08), "frame": Color(0.95, 0.68, 0.04), "brace": Color(0.93, 0.66, 0.04)},
}
const UNDER := Color(0.16, 0.17, 0.19)
const FOOT := Color(0.55, 0.53, 0.49)
## Espessura do tabuleiro, passo das fileiras, vão entre pilares e altura de cada andar de treliça.
const THICK: float = 0.3
const ROW: float = 1.0
const BAY: float = 4.0
const STOREY: float = 3.6
## Trecho em que o tabuleiro sai do relevo da entrada e fica plano de lado a lado.
const APRON: float = 5.0


## Devolve {"mesh", "faces" (colisor), "lip" (meio da beirada)}.
static func build(spec: Dictionary, ground: Limits) -> Dictionary:
	var style: Dictionary = STYLES[spec.style]
	var forward2: Vector2 = Ramps.heading(spec)
	var forward := Vector3(forward2.x, 0.0, forward2.y)
	var right := Vector3(-forward2.y, 0.0, forward2.x)
	var lip := Vector3(spec.pos.x, 0.0, spec.pos.y)
	var length: float = spec.length
	var half: float = float(spec.width) * 0.5
	var entry: float = -INF
	for k in 9:
		var p: Vector3 = lip - forward * length + right * lerpf(-half, half, k / 8.0)
		entry = maxf(entry, ground.ground_height(p.x, p.z) + 0.04)
	# Ponto do tabuleiro a s metros da beirada (negativo) e t metros à direita do eixo.
	var deck := func(s: float, t: float) -> Vector3:
		var p: Vector3 = lip + forward * s + right * t
		var floor_y: float = ground.ground_height(p.x, p.z) + 0.06
		var u: float = clampf((s + length) / length, 0.0, 1.0)
		var line: float = maxf(entry + float(spec.height) * pow(u, float(spec.power)), floor_y)
		p.y = lerpf(floor_y, line, smoothstep(0.0, APRON, s + length))
		return p
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()

	# Tabuleiro: chapas alternadas, faixas nas bordas e aviso na beirada.
	var rows: int = ceili(length / ROW)
	var stations: Array[float] = [-length - 1.2]
	for i in rows + 1:
		stations.append(-length + length * i / rows)
	var lanes: Array[float] = [-half, -half + 0.55, -half / 3.0, 0.0, half / 3.0, half - 0.55, half]
	for i in stations.size() - 1:
		# Na entrada cada chapa é partida em pedaços, para acompanhar o relevo sem o chão furá-la.
		var split: int = 4 if stations[i] < -length + APRON else 1
		for k in lanes.size() - 1:
			var color: Color = style.deck_a if i % 2 == 0 else style.deck_b
			if i >= stations.size() - 2:
				color = style.mark_a if k % 2 == 0 else style.mark_b
			elif k == 0 or k == lanes.size() - 2:
				color = style.mark_a if floori(i / 2.0) % 2 == 0 else style.mark_b
			for part in split * split:
				var row: int = int(float(part) / split)
				var s0: float = lerpf(stations[i], stations[i + 1], float(row) / split)
				var s1: float = lerpf(stations[i], stations[i + 1], float(row + 1) / split)
				var t0: float = lerpf(lanes[k], lanes[k + 1], float(part % split) / split)
				var t1: float = lerpf(lanes[k], lanes[k + 1], float(part % split + 1) / split)
				var corners: Array[Vector3] = [deck.call(s0, t0), deck.call(s1, t0), deck.call(s1, t1), deck.call(s0, t1)]
				_quad(tool, corners, color, Vector3.UP)
				for index: int in [0, 1, 2, 0, 2, 3]:
					faces.append(corners[index])
				# Barriga: só onde há vão por baixo.
				if stations[i] > -length + APRON:
					var under: Array[Vector3] = []
					for corner: Vector3 in corners:
						under.append(corner + Vector3.DOWN * THICK)
					_quad(tool, under, UNDER, Vector3.DOWN)

	# Longarinas das bordas (a cara colorida da rampa) e paredes do colisor.
	for side: float in [-1.0, 1.0]:
		var out: Vector3 = right * side
		for i in range(1, stations.size() - 1):
			var a: Vector3 = deck.call(stations[i], half * side)
			var b: Vector3 = deck.call(stations[i + 1], half * side)
			var stripe: Color = style.mark_a if floori(i / 2.0) % 2 == 0 else style.mark_b
			_beam(tool, a - out * 0.14 + Vector3.DOWN * 0.27, b - out * 0.14 + Vector3.DOWN * 0.27, 0.28, 0.48, stripe)
			var low_a := Vector3(a.x, ground.ground_height(a.x, a.z) - 0.6, a.z)
			var low_b := Vector3(b.x, ground.ground_height(b.x, b.z) - 0.6, b.z)
			faces.append_array([a, b, low_b, a, low_b, low_a])
	var end_a: Vector3 = deck.call(0.0, -half)
	var end_b: Vector3 = deck.call(0.0, half)
	var end_low_a := Vector3(end_a.x, ground.ground_height(end_a.x, end_a.z) - 0.6, end_a.z)
	var end_low_b := Vector3(end_b.x, ground.ground_height(end_b.x, end_b.z) - 0.6, end_b.z)
	faces.append_array([end_a, end_b, end_low_b, end_a, end_low_b, end_low_a])
	_beam(tool, end_a + Vector3.DOWN * 0.34 - forward * 0.18, end_b + Vector3.DOWN * 0.34 - forward * 0.18, 0.36, 0.62, style.mark_b)

	# Pilares das laterais, travessas e treliças, da beirada para a entrada.
	var posts: Array[float] = []
	var post_at: float = -0.25
	while post_at > -length + APRON:
		posts.append(post_at)
		post_at -= BAY
	for side: float in [-1.0, 1.0]:
		var line: Array[Array] = []
		for at: float in posts:
			line.append(_post(tool, deck.call(at, (half - 0.2) * side), ground, style.frame))
		for i in line.size() - 1:
			_truss(tool, line[i], line[i + 1], style.brace)
	for at: float in posts:
		var a: Vector3 = deck.call(at, -half + 0.2)
		var b: Vector3 = deck.call(at, half - 0.2)
		_beam(tool, a + Vector3.DOWN * 0.55, b + Vector3.DOWN * 0.55, 0.24, 0.3, style.frame)
	# Fundo: quatro pilares na beirada, com a mesma treliça.
	var back: Array[Array] = []
	for t: float in [-half + 0.2, -half / 3.0, half / 3.0, half - 0.2]:
		back.append(_post(tool, deck.call(-0.25, t), ground, style.frame))
	for i in back.size() - 1:
		_truss(tool, back[i], back[i + 1], style.brace)
	return {"mesh": tool.commit(), "faces": faces, "lip": deck.call(0.0, 0.0)}


## Material único das ramponas: a cor vem dos vértices.
static func material() -> StandardMaterial3D:
	var steel := StandardMaterial3D.new()
	steel.vertex_color_use_as_albedo = true
	steel.roughness = 0.6
	steel.metallic = 0.2
	return steel


# Pilar do chão até o tabuleiro, com sapata. Devolve [pé, topo].
static func _post(tool: SurfaceTool, top: Vector3, ground: Limits, color: Color) -> Array:
	var foot := Vector3(top.x, ground.ground_height(top.x, top.z), top.z)
	var head: Vector3 = top + Vector3.DOWN * 0.4
	head.y = maxf(head.y, foot.y + 0.1)
	_beam(tool, foot + Vector3.DOWN * 0.3, head, 0.34, 0.34, color)
	_beam(tool, foot + Vector3.DOWN * 0.4, foot + Vector3.UP * 0.18, 0.95, 0.95, FOOT)
	return [foot, head]


# Vão entre dois pilares: um X por andar e uma travessa em cima de cada andar.
static func _truss(tool: SurfaceTool, left: Array, right: Array, color: Color) -> void:
	var low: float = minf(left[1].y - left[0].y, right[1].y - right[0].y)
	var tall: float = maxf(left[1].y - left[0].y, right[1].y - right[0].y)
	if tall < 0.8:
		return
	var storeys: int = maxi(1, roundi(low / STOREY))
	for i in storeys:
		var a0: Vector3 = (left[0] as Vector3).lerp(left[1], float(i) / storeys)
		var a1: Vector3 = (left[0] as Vector3).lerp(left[1], float(i + 1) / storeys)
		var b0: Vector3 = (right[0] as Vector3).lerp(right[1], float(i) / storeys)
		var b1: Vector3 = (right[0] as Vector3).lerp(right[1], float(i + 1) / storeys)
		_beam(tool, a0, b1, 0.14, 0.14, color)
		_beam(tool, a1, b0, 0.14, 0.14, color)
		if i < storeys - 1:
			_beam(tool, a1, b1, 0.18, 0.18, color)


# Viga de seção retangular entre dois pontos.
static func _beam(tool: SurfaceTool, a: Vector3, b: Vector3, width: float, height: float, color: Color) -> void:
	var axis: Vector3 = (b - a).normalized()
	var side: Vector3 = axis.cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
	var up: Vector3 = side.cross(axis).normalized()
	var x: Vector3 = side * width * 0.5
	var y: Vector3 = up * height * 0.5
	var near: Array[Vector3] = [a - x - y, a + x - y, a + x + y, a - x + y]
	var far: Array[Vector3] = [b - x - y, b + x - y, b + x + y, b - x + y]
	var outs: Array[Vector3] = [-up, side, up, -side]
	for i in 4:
		var j: int = (i + 1) % 4
		_quad(tool, [near[i], near[j], far[j], far[i]], color, outs[i])
	_quad(tool, near, color, -axis)
	_quad(tool, far, color, axis)


# Dois triângulos com a face voltada para "out" (na Godot a frente é o sentido horário).
static func _quad(tool: SurfaceTool, corners: Array[Vector3], color: Color, out: Vector3) -> void:
	for triple: Array in [[0, 1, 2], [0, 2, 3]]:
		var a: Vector3 = corners[triple[0]]
		var b: Vector3 = corners[triple[1]]
		var c: Vector3 = corners[triple[2]]
		var normal: Vector3 = (c - a).cross(b - a)
		if normal.dot(out) < 0.0:
			var swap: Vector3 = b
			b = c
			c = swap
			normal = -normal
		tool.set_color(color)
		tool.set_normal(normal.normalized())
		tool.add_vertex(a)
		tool.add_vertex(b)
		tool.add_vertex(c)
