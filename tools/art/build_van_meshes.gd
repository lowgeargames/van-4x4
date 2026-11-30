extends SceneTree
## Gera a carroceria e a roda da van LG-01 (malhas low-poly próprias, cor por vértice) em
## game/assets/vehicles/lg_van/. Só desenho: colisão, rodas físicas e cena continuam como estão.
##
## Na raiz do repositório:
##   godot --headless --path game --script "$(pwd)/tools/art/build_van_meshes.gd"
##
## Espaço da van: -Z é a frente, o chão fica perto de y = -0,5 e os eixos em z = ±1,45.

const OUT := "res://assets/vehicles/lg_van/"
const FONT := "res://assets/ui/fonts/BarlowCondensed-Bold.ttf"

# Paleta: vinho e creme em duas cores, cromado gasto e o amarelo da oficina no emblema.
const WINE := Color(0.44, 0.095, 0.08)
const CREAM := Color(0.82, 0.73, 0.54)
const CHROME := Color(0.74, 0.73, 0.68)
const STEEL := Color(0.19, 0.19, 0.19)
const BLACK := Color(0.055, 0.058, 0.062)
# Emendas das portas: marrom escuro, menos gráfico que preto sobre a pintura.
const SEAM := Color(0.23, 0.13, 0.10)
const RUBBER := Color(0.095, 0.093, 0.095)
const RUBBER_SIDE := Color(0.185, 0.175, 0.16)
const GLASS_LOW := Color(0.055, 0.095, 0.12)
const GLASS_HIGH := Color(0.20, 0.31, 0.37)
const LENS := Color(1.0, 0.92, 0.70)
const AMBER := Color(0.98, 0.52, 0.07)
const RED := Color(0.78, 0.07, 0.04)
const GEAR := Color(0.98, 0.66, 0.14)
const EXHAUST := Color(0.37, 0.35, 0.32)
const EXHAUST_LIP := Color(0.58, 0.56, 0.51)
const WHEEL_PAINT := Color(0.82, 0.76, 0.60)

# Acabamentos: (quanto desgasta, brilho próprio).
const PAINT := Vector2(1.0, 0.0)
const TRIM := Vector2(0.4, 0.0)
const IRON := Vector2(0.5, 0.0)
const PLAIN := Vector2.ZERO
const LAMP := Vector2(0.0, 0.45)
const SIGNAL := Vector2(0.0, 0.22)
# Pouco desgaste: com poeira cheia o cano sumiria contra o chão.
const SOOT := Vector2(0.2, 0.0)

# Perfil da carroceria.
const ARCH_Z: float = 1.45
const ARCH_Y: float = -0.04
const ARCH_RADIUS: float = 0.545
const ARCH_ANGLES := [180.0, 153.0, 129.0, 108.0, 90.0, 72.0, 51.0, 27.0, 0.0]
const NOSE_Z: float = -2.02
const COWL_Z: float = -1.52
const ROOF_Z: float = -1.06
const TAIL_Z: float = 2.05
const FRONT_CAP_Z: float = -2.07
const REAR_CAP_Z: float = 2.13
# Centro da boca do escapamento: de onde sairão a fumaça e o fogo do turbo, para trás e um pouco
# para baixo.
const EXHAUST_MOUTH := Vector3(0.52, -0.088, 2.37)

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()


func _initialize() -> void:
	# O material (shader e ajustes de ferrugem e poeira) é editado à mão; as malhas só apontam a ele.
	var shared: Material = load(OUT + "van_paint.tres")
	_build_body()
	var failed: bool = not _save("van_body.res", shared)
	_build_wheel()
	failed = not _save("van_wheel.res", shared) or failed
	quit(1 if failed else 0)


func _save(file: String, material: Material) -> bool:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var error: Error = ResourceSaver.save(mesh, OUT + file, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triângulos, caixa %s (erro %d)" % [file, _vertices.size() / 3, mesh.get_aabb(), error])
	for list: Variant in [_vertices, _normals, _colors, _uv]:
		list.clear()
	return error == OK


# ---------------------------------------------------------------- primitivas

# Triângulo visível pelo lado de "outward"; a cor pode variar por vértice.
func _tri(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, finish: Vector2, color: Color, color_b := Color(-1, 0, 0), color_c := Color(-1, 0, 0)) -> void:
	var cross: Vector3 = (b - a).cross(c - a)
	if cross.length_squared() < 1e-12:
		return
	var cb: Color = color if color_b.r < 0.0 else color_b
	var cc: Color = color if color_c.r < 0.0 else color_c
	# A Godot desenha a face com vértices em sentido horário.
	if cross.dot(outward) > 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
		var swap_color: Color = cb
		cb = cc
		cc = swap_color
		cross = -cross
	var normal: Vector3 = -cross.normalized()
	for corner: Array in [[a, color], [b, cb], [c, cc]]:
		_vertices.append(corner[0])
		_normals.append(normal)
		_colors.append(corner[1])
		_uv.append(finish)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, finish: Vector2, color: Color) -> void:
	_tri(a, b, c, outward, finish, color)
	_tri(a, c, d, outward, finish, color)


# Sólido de oito cantos: 0-3 numa face, 4-7 nos correspondentes da face oposta.
func _hexa(p: Array, finish: Vector2, color: Color) -> void:
	var middle := Vector3.ZERO
	for corner: Vector3 in p:
		middle += corner / 8.0
	for face: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var center: Vector3 = (p[face[0]] + p[face[1]] + p[face[2]] + p[face[3]]) / 4.0
		_quad(p[face[0]], p[face[1]], p[face[2]], p[face[3]], center - middle, finish, color)


func _box(center: Vector3, size: Vector3, finish: Vector2, color: Color, basis := Basis.IDENTITY) -> void:
	var half: Vector3 = size * 0.5
	var corners: Array = []
	for z in [-1.0, 1.0]:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(center + basis * Vector3(corner.x * half.x, corner.y * half.y, z * half.z))
	_hexa(corners, finish, color)


# Cilindro (ou tronco de cone) entre dois pontos, com as duas tampas.
func _rod(from: Vector3, to: Vector3, radius: float, finish: Vector2, color: Color, sides: int = 8, end_radius: float = -1.0) -> void:
	var axis: Vector3 = (to - from).normalized()
	var u: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v: Vector3 = axis.cross(u)
	var last: float = radius if end_radius < 0.0 else end_radius
	for i in sides:
		var a: Vector3 = u * cos(TAU * i / sides) + v * sin(TAU * i / sides)
		var b: Vector3 = u * cos(TAU * (i + 1) / sides) + v * sin(TAU * (i + 1) / sides)
		_quad(from + a * radius, from + b * radius, to + b * last, to + a * last, a + b, finish, color)
		_tri(from, from + a * radius, from + b * radius, -axis, finish, color)
		_tri(to, to + a * last, to + b * last, axis, finish, color)


# Polígono plano; "place" leva um ponto 2D ao espaço da van.
func _shape(points: PackedVector2Array, place: Callable, outward: Vector3, finish: Vector2, color: Color) -> void:
	var order: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	if order.is_empty():
		push_error("Polígono sem triangulação: " + str(points))
	for t in range(0, order.size(), 3):
		_tri(place.call(points[order[t]]), place.call(points[order[t + 1]]), place.call(points[order[t + 2]]), outward, finish, color)


func _rounded(low: Vector2, high: Vector2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(low.x + cut, low.y), Vector2(high.x - cut, low.y), Vector2(high.x, low.y + cut), Vector2(high.x, high.y - cut),
		Vector2(high.x - cut, high.y), Vector2(low.x + cut, high.y), Vector2(low.x, high.y - cut), Vector2(low.x, low.y + cut),
	])


# ---------------------------------------------------------------- casca

func _arch_floor(z: float) -> float:
	var floor_y: float = 0.0
	for center: float in [-ARCH_Z, ARCH_Z]:
		for i in ARCH_ANGLES.size() - 1:
			var a := Vector2(center + ARCH_RADIUS * cos(deg_to_rad(ARCH_ANGLES[i])), ARCH_Y + ARCH_RADIUS * sin(deg_to_rad(ARCH_ANGLES[i])))
			var b := Vector2(center + ARCH_RADIUS * cos(deg_to_rad(ARCH_ANGLES[i + 1])), ARCH_Y + ARCH_RADIUS * sin(deg_to_rad(ARCH_ANGLES[i + 1])))
			if z >= a.x and z <= b.x:
				floor_y = maxf(floor_y, lerpf(a.y, b.y, inverse_lerp(a.x, b.x, z)))
	return floor_y


# Capô (z antes do para-brisa).
func _hood_top(z: float, s: float) -> Array:
	var h: float = lerpf(0.70, 0.875, clampf(inverse_lerp(NOSE_Z, COWL_Z, z), 0.0, 1.0))
	# Junto ao para-brisa o vinco sobe até a linha das janelas: a divisão das cores fica reta.
	var belt: float = lerpf(h - 0.075, 0.84, smoothstep(NOSE_Z + 0.15, COWL_Z, z))
	return [Vector2(1.02 * s, belt), Vector2(0.975 * s, maxf(h - 0.025, belt + 0.012)), Vector2(0.86 * s, h), Vector2(0.52, h + 0.012), Vector2(0.0, h + 0.018)]


func _roof_top(z: float) -> Array:
	# Teto abaulado, um pouco mais baixo nas duas pontas.
	var front: float = 1.0 - smoothstep(ROOF_Z, -0.55, z)
	var drop: float = 0.035 * front
	return [Vector2(1.02, 0.84), Vector2(0.955, 1.27), Vector2(0.865, 1.37 - drop), Vector2(0.56, 1.422 - drop), Vector2(0.0, 1.44 - drop)]


# Dez pontos de meia seção, de baixo (meio do assoalho) ao meio do teto.
func _profile(z: float) -> Array:
	var s: float = 1.0
	if z < -1.85:
		s = lerpf(0.965, 1.0, clampf(inverse_lerp(NOSE_Z, -1.85, z), 0.0, 1.0))
	elif z > 1.9:
		s = lerpf(1.0, 0.975, clampf(inverse_lerp(1.9, TAIL_Z, z), 0.0, 1.0))
	var floor_y: float = _arch_floor(z)
	var points: Array = [
		Vector2(0.0, floor_y), Vector2(0.93 * s, floor_y), Vector2(1.0 * s, floor_y + 0.07),
		Vector2(1.03 * s, maxf(0.30, floor_y + 0.075)), Vector2(1.045 * s, maxf(0.60, floor_y + 0.08)),
	]
	var top: Array
	if z <= COWL_Z:
		top = _hood_top(z, s)
	elif z < ROOF_Z:
		var low: Array = _hood_top(COWL_Z, 1.0)
		var high: Array = _roof_top(ROOF_Z)
		var t: float = inverse_lerp(COWL_Z, ROOF_Z, z)
		top = []
		for i in low.size():
			top.append((low[i] as Vector2).lerp(high[i], t))
	else:
		top = _roof_top(z)
		for i in top.size():
			top[i] = Vector2((top[i] as Vector2).x * s, (top[i] as Vector2).y)
	points.append_array(top)
	return points


# Tampas: a seção encolhe um pouco para as quinas da frente e de trás ficarem chanfradas.
func _cap_profile(z: float) -> Array:
	var points: Array = _profile(z)
	for i in points.size():
		var p: Vector2 = points[i]
		var y: float = p.y
		if i <= 2:
			y += 0.035
		elif i >= 5:
			y -= 0.045 if i >= 6 else 0.015
		points[i] = Vector2(p.x * 0.955, y)
	return points


func _band_color(band: int, z: float) -> Color:
	if band == 0:
		return BLACK
	if band <= 2:
		return WINE
	if band <= 4:
		return CREAM
	# Capô creme; do para-brisa para trás, colunas e teto vinho, com um filete creme no pé do vidro.
	if z < COWL_Z or (band > 5 and z < COWL_Z + 0.04):
		return CREAM
	return WINE


func _build_shell() -> void:
	var glass_from: float = COWL_Z + 0.045
	var glass_to: float = ROOF_Z - 0.06
	var stations: Array = [NOSE_Z, COWL_Z, glass_from, glass_to, ROOF_Z, -0.8, -0.55, 0.0, 1.9, TAIL_Z, TAIL_Z + 0.035]
	for center: float in [-ARCH_Z, ARCH_Z]:
		for angle: float in ARCH_ANGLES:
			stations.append(center + ARCH_RADIUS * cos(deg_to_rad(angle)))
	stations.sort()
	var rings: Array = [[FRONT_CAP_Z, _cap_profile(NOSE_Z)]]
	for z: float in stations:
		if z > rings[-1][0] + 0.004:
			rings.append([z, _profile(z)])
	rings.append([REAR_CAP_Z, _cap_profile(TAIL_Z + 0.035)])
	for i in rings.size() - 1:
		var za: float = rings[i][0]
		var zb: float = rings[i + 1][0]
		var middle: float = (za + zb) * 0.5
		for band in 9:
			var a: Vector2 = rings[i][1][band]
			var b: Vector2 = rings[i][1][band + 1]
			var c: Vector2 = rings[i + 1][1][band + 1]
			var d: Vector2 = rings[i + 1][1][band]
			var glass: bool = band >= 6 and middle > glass_from and middle < glass_to
			for side: float in [-1.0, 1.0]:
				var p0 := Vector3(a.x * side, a.y, za)
				var p1 := Vector3(b.x * side, b.y, za)
				var p2 := Vector3(c.x * side, c.y, zb)
				var p3 := Vector3(d.x * side, d.y, zb)
				var center: Vector3 = (p0 + p1 + p2 + p3) / 4.0
				var outward := Vector3(center.x, (center.y - 0.5) * 1.6, 0.0)
				if band == 0:
					outward = Vector3.DOWN
				if glass:
					var shade: Callable = func(p: Vector3) -> Color: return GLASS_LOW.lerp(GLASS_HIGH, smoothstep(0.85, 1.4, p.y))
					_tri(p0, p1, p2, outward, PLAIN, shade.call(p0), shade.call(p1), shade.call(p2))
					_tri(p0, p2, p3, outward, PLAIN, shade.call(p0), shade.call(p2), shade.call(p3))
				else:
					_quad(p0, p1, p2, p3, outward, PLAIN if band == 0 else PAINT, _band_color(band, middle))
	for end: Array in [[rings[0], -1.0], [rings[-1], 1.0]]:
		var ring: Array = end[0]
		for band in range(1, 9):
			var a: Vector2 = ring[1][band]
			var b: Vector2 = ring[1][band + 1]
			var color: Color = WINE if band <= 2 else (CREAM if band <= 4 or end[1] < 0.0 else WINE)
			_quad(Vector3(-a.x, a.y, ring[0]), Vector3(a.x, a.y, ring[0]), Vector3(b.x, b.y, ring[0]), Vector3(-b.x, b.y, ring[0]), Vector3(0, 0, end[1]), PAINT, color)


# ---------------------------------------------------------------- detalhes sobre a casca

# Largura da lateral numa altura e posição ao longo da van.
func _side_x(z: float, y: float) -> float:
	var points: Array = _profile(z)
	for i in range(2, 9):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		if y <= b.y:
			return lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, y), 0.0, 1.0))
	return points[-1].x


# Alto e baixo de um polígono convexo em (z, y) na posição "z".
func _span(points: PackedVector2Array, z: float) -> Vector2:
	var low: float = INF
	var high: float = -INF
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		if absf(b.x - a.x) < 1e-6 or z < minf(a.x, b.x) or z > maxf(a.x, b.x):
			continue
		var y: float = lerpf(a.y, b.y, (z - a.x) / (b.x - a.x))
		low = minf(low, y)
		high = maxf(high, y)
	return Vector2(low, high)


# Polígono convexo em (z, y) colado na lateral, afastado "lift" da pintura. É fatiado em pedaços
# pequenos para acompanhar a curva da chapa; com "shade" a cor varia (reflexo dos vidros).
func _decal(points: PackedVector2Array, side: float, lift: float, finish: Vector2, color: Color, shade: bool = false) -> void:
	var cuts: Array = []
	var first: float = INF
	var last: float = -INF
	for p: Vector2 in points:
		cuts.append(p.x)
		first = minf(first, p.x)
		last = maxf(last, p.x)
	var z: float = first
	while z < last:
		cuts.append(z)
		z += 0.06
	cuts.sort()
	var outward := Vector3(side, 0, 0)
	for i in cuts.size() - 1:
		var za: float = cuts[i]
		var zb: float = cuts[i + 1]
		if zb - za < 0.002:
			continue
		var a: Vector2 = _span(points, za + 1e-4)
		var b: Vector2 = _span(points, zb - 1e-4)
		for k in 3:
			var corners: Array = []
			var colors: Array = []
			for corner: Array in [[za, a, k], [zb, b, k], [zb, b, k + 1], [za, a, k + 1]]:
				var span: Vector2 = corner[1]
				var y: float = lerpf(span.x, span.y, corner[2] / 3.0)
				corners.append(Vector3(side * (_side_x(corner[0], y) + lift), y, corner[0]))
				colors.append(GLASS_LOW.lerp(GLASS_HIGH, smoothstep(0.9, 1.34, y + (corner[0] - 0.4) * 0.06)) if shade else color)
			_tri(corners[0], corners[1], corners[2], outward, finish, colors[0], colors[1], colors[2])
			_tri(corners[0], corners[2], corners[3], outward, finish, colors[0], colors[2], colors[3])


# Linha em (z, y) sobre a lateral, em pedaços curtos para acompanhar as dobras.
func _side_line(path: Array, width: float, side: float, lift: float, finish: Vector2, color: Color) -> void:
	for i in path.size() - 1:
		var from: Vector2 = path[i]
		var to: Vector2 = path[i + 1]
		var steps: int = maxi(1, ceili(from.distance_to(to) / 0.07))
		var across: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
		for k in steps:
			var a: Vector2 = from.lerp(to, float(k) / steps)
			var b: Vector2 = from.lerp(to, float(k + 1) / steps)
			var corners: Array = []
			for p: Vector2 in [a - across, b - across, b + across, a + across]:
				corners.append(Vector3(side * (_side_x(p.x, p.y) + lift), p.y, p.x))
			_quad(corners[0], corners[1], corners[2], corners[3], Vector3(side, 0, 0), finish, color)


func _window(points: PackedVector2Array, side: float) -> void:
	var frame: PackedVector2Array = Geometry2D.offset_polygon(points, 0.03, Geometry2D.JOIN_MITER)[0]
	_decal(frame, side, 0.007, PLAIN, BLACK)
	_decal(points, side, 0.015, PLAIN, GLASS_LOW, true)


# Aba cromada do arco: uma faixa contínua entre a borda da chapa e um raio um pouco maior.
func _arch_trim(center: float, side: float) -> void:
	for i in ARCH_ANGLES.size() - 1:
		var rim: Array = []
		for angle: float in [ARCH_ANGLES[i], ARCH_ANGLES[i + 1]]:
			for radius: float in [ARCH_RADIUS - 0.004, ARCH_RADIUS + 0.05]:
				rim.append(Vector2(center, ARCH_Y) + Vector2.from_angle(deg_to_rad(angle)) * radius)
		for k in 4:
			var corners: Array = []
			for pair: Array in [[0, k], [1, k], [1, k + 1], [0, k + 1]]:
				var p: Vector2 = (rim[pair[0]] as Vector2).lerp(rim[pair[0] + 2], pair[1] / 4.0)
				p.y = maxf(p.y, 0.0)
				corners.append(Vector3(side * (_side_x(p.x, p.y) + 0.018), p.y, p.x))
			_quad(corners[0], corners[1], corners[2], corners[3], Vector3(side, 0, 0), TRIM, CHROME)


func _build_sides() -> void:
	for side: float in [-1.0, 1.0]:
		_window(PackedVector2Array([Vector2(-1.36, 0.91), Vector2(-0.52, 0.91), Vector2(-0.52, 1.19), Vector2(-0.57, 1.22), Vector2(-1.08, 1.22)]), side)
		_window(_rounded(Vector2(-0.30, 0.91), Vector2(0.72, 1.21), 0.07), side)
		_window(_rounded(Vector2(0.88, 0.91), Vector2(1.86, 1.21), 0.09), side)
		_side_line([Vector2(-1.03, 0.91), Vector2(-1.03, 1.17)], 0.024, side, 0.016, PLAIN, BLACK)
		# Porta da cabine contornando o arco da roda.
		_side_line([Vector2(-1.40, 0.87), Vector2(-1.22, 0.70), Vector2(-0.99, 0.57), Vector2(-0.86, 0.44), Vector2(-0.84, 0.10), Vector2(-0.42, 0.10), Vector2(-0.42, 1.26)], 0.012, side, 0.005, PLAIN, SEAM)
		# Estribo entre as rodas: baixa a linha da carroceria.
		_box(Vector3(side * 0.985, -0.012, 0.0), Vector3(0.17, 0.05, 1.74), TRIM, CHROME)
		_box(Vector3(side * 0.985, 0.017, 0.0), Vector3(0.11, 0.012, 1.60), PLAIN, BLACK)
		# Porta lateral só do lado direito; do esquerdo, a emenda da chapa.
		if side > 0.0:
			_side_line([Vector2(-0.36, 1.25), Vector2(-0.36, 0.10), Vector2(0.80, 0.10), Vector2(0.80, 1.25)], 0.012, side, 0.005, PLAIN, SEAM)
			_box(Vector3(side * 1.052, 0.70, -0.23), Vector3(0.028, 0.032, 0.15), TRIM, CHROME)
		else:
			_side_line([Vector2(0.80, 0.52), Vector2(0.80, 1.25)], 0.010, side, 0.005, PLAIN, SEAM)
			_rod(Vector3(side * 1.02, 0.72, 1.97), Vector3(side * 1.058, 0.72, 1.97), 0.05, TRIM, CHROME)
		_box(Vector3(side * 1.052, 0.70, -0.56), Vector3(0.028, 0.032, 0.15), TRIM, CHROME)
		# Friso, calha do teto e frisos cromados dos arcos.
		_side_line([Vector2(-0.84, 0.335), Vector2(0.84, 0.335)], 0.038, side, 0.012, TRIM, CHROME)
		_side_line([Vector2(-1.04, 1.272), Vector2(2.06, 1.272)], 0.026, side, 0.016, TRIM, CHROME)
		for center: float in [-ARCH_Z, ARCH_Z]:
			_arch_trim(center, side)
		_decal(_rounded(Vector2(-2.0, 0.54), Vector2(-1.86, 0.62), 0.015), side, 0.014, SIGNAL, AMBER)
		_decal(_rounded(Vector2(1.96, 0.50), Vector2(2.05, 0.57), 0.012), side, 0.014, SIGNAL, RED)
		# Retrovisor alto, de braço, como nas vans de serviço antigas.
		_rod(Vector3(side * 1.0, 0.84, -1.27), Vector3(side * 1.19, 0.90, -1.31), 0.018, IRON, STEEL, 6)
		_rod(Vector3(side * 0.98, 1.05, -1.19), Vector3(side * 1.19, 1.05, -1.31), 0.013, IRON, STEEL, 6)
		_box(Vector3(side * 1.20, 0.99, -1.32), Vector3(0.12, 0.26, 0.075), TRIM, CHROME)
		_box(Vector3(side * 1.20, 0.99, -1.278), Vector3(0.095, 0.22, 0.012), PLAIN, GLASS_HIGH)


# Engrenagem da Low Gear Games, sem texto, no meio da grade.
func _gear(center: Vector3) -> void:
	_rod(center + Vector3(0, 0, 0.03), center, 0.138, TRIM, CHROME, 16)
	_rod(center, center + Vector3(0, 0, -0.012), 0.118, PLAIN, BLACK, 16)
	var teeth := PackedVector2Array()
	for i in 8:
		var base: float = TAU * i / 8.0
		for step: Vector2 in [Vector2(-0.30, 0.074), Vector2(-0.17, 0.105), Vector2(0.17, 0.105), Vector2(0.30, 0.074)]:
			teeth.append(Vector2.from_angle(base + step.x) * step.y)
	var face: float = center.z - 0.022
	_shape(teeth, func(p: Vector2) -> Vector3: return Vector3(center.x + p.x, center.y + p.y, face), Vector3.FORWARD, SIGNAL, GEAR)
	for i in teeth.size():
		var a: Vector2 = teeth[i]
		var b: Vector2 = teeth[(i + 1) % teeth.size()]
		var mid: Vector2 = (a + b) * 0.5
		_quad(Vector3(center.x + a.x, center.y + a.y, face), Vector3(center.x + b.x, center.y + b.y, face), Vector3(center.x + b.x, center.y + b.y, face + 0.012), Vector3(center.x + a.x, center.y + a.y, face + 0.012), Vector3(mid.x, mid.y, 0), SIGNAL, GEAR)
	_rod(Vector3(center.x, center.y, face), Vector3(center.x, center.y, face - 0.006), 0.040, PLAIN, BLACK, 12)
	_rod(Vector3(center.x, center.y, face - 0.006), Vector3(center.x, center.y, face - 0.012), 0.015, SIGNAL, GEAR, 8)


func _build_front() -> void:
	var z: float = FRONT_CAP_Z
	# Moldura cromada única, com os faróis retangulares empilhados e a grade entre eles.
	var place: Callable = func(p: Vector2, depth: float) -> Vector3: return Vector3(p.x, p.y, depth)
	_shape(_rounded(Vector2(-0.94, 0.265), Vector2(0.94, 0.665), 0.05), place.bind(z - 0.012), Vector3.FORWARD, TRIM, CHROME)
	_shape(_rounded(Vector2(-0.90, 0.292), Vector2(0.90, 0.638), 0.035), place.bind(z - 0.018), Vector3.FORWARD, PLAIN, BLACK)
	for side: float in [-1.0, 1.0]:
		for y: float in [0.552, 0.388]:
			_box(Vector3(side * 0.722, y, z - 0.026), Vector3(0.29, 0.152, 0.022), TRIM, CHROME)
			_box(Vector3(side * 0.722, y, z - 0.042), Vector3(0.235, 0.108, 0.018), LAMP, LENS)
		_box(Vector3(side * 0.545, 0.465, z - 0.03), Vector3(0.032, 0.34, 0.025), TRIM, CHROME)
		_box(Vector3(side * 0.30, 0.465, z - 0.028), Vector3(0.022, 0.33, 0.016), TRIM, CHROME)
	for y: float in [0.335, 0.40, 0.53, 0.595]:
		_box(Vector3(0.0, y, z - 0.026), Vector3(1.07, 0.018, 0.016), TRIM, CHROME)
	_box(Vector3(0.0, 0.465, z - 0.03), Vector3(1.07, 0.04, 0.024), PAINT, WINE)
	_gear(Vector3(0.0, 0.465, z - 0.052))
	# Para-choque cromado com borracha e as duas garras.
	_box(Vector3(0.0, 0.115, z - 0.065), Vector3(1.88, 0.16, 0.13), TRIM, CHROME)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.995, 0.115, z - 0.015), Vector3(0.17, 0.16, 0.12), TRIM, CHROME, Basis(Vector3.UP, side * -0.6))
		_box(Vector3(side * 0.47, 0.12, z - 0.145), Vector3(0.095, 0.20, 0.045), PLAIN, BLACK)
	_box(Vector3(0.0, 0.105, z - 0.135), Vector3(1.80, 0.036, 0.016), PLAIN, BLACK)
	# Saia sob o para-choque, para a frente não parecer suspensa.
	_hexa([
		Vector3(-0.80, 0.07, z + 0.01), Vector3(0.80, 0.07, z + 0.01), Vector3(0.66, -0.08, z + 0.03), Vector3(-0.66, -0.08, z + 0.03),
		Vector3(-0.80, 0.07, z + 0.14), Vector3(0.80, 0.07, z + 0.14), Vector3(0.66, -0.08, z + 0.12), Vector3(-0.66, -0.08, z + 0.12),
	], PAINT, WINE)
	_windshield_trim()
	# Entradas de ar na base do para-brisa e limpadores acompanhando a inclinação.
	_box(Vector3(0.0, 0.892, COWL_Z - 0.035), Vector3(1.35, 0.012, 0.07), PLAIN, BLACK)
	var slope := Vector3(0.0, 0.53, ROOF_Z - COWL_Z).normalized()
	var normal := Vector3(0.0, slope.z, -slope.y)
	for side: float in [-1.0, 1.0]:
		var pivot := Vector3(side * 0.30 + 0.12, 0.935, COWL_Z + 0.05) + normal * 0.022
		var tip: Vector3 = pivot + Vector3(-0.44, 0.0, 0.0) + slope * 0.10
		_rod(pivot, tip, 0.009, PLAIN, BLACK, 5)


# Borracha preta em volta do para-brisa, acompanhando a casca.
func _windshield_trim() -> void:
	var from: float = COWL_Z + 0.045
	var to: float = ROOF_Z - 0.06
	var lift := Vector3(0.0, 0.0065, -0.0055)
	# Bordas de baixo e de cima.
	for edge: Array in [[from, from + 0.025], [to - 0.025, to]]:
		var a: Array = _profile(edge[0])
		var b: Array = _profile(edge[1])
		for band in range(6, 9):
			for side: float in [-1.0, 1.0]:
				_quad(
					Vector3(a[band].x * side, a[band].y, edge[0]) + lift, Vector3(a[band + 1].x * side, a[band + 1].y, edge[0]) + lift,
					Vector3(b[band + 1].x * side, b[band + 1].y, edge[1]) + lift, Vector3(b[band].x * side, b[band].y, edge[1]) + lift,
					Vector3(0, 0.55, -0.83), PLAIN, BLACK)
	# Colunas.
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var za: float = lerpf(from, to, i / 6.0)
			var zb: float = lerpf(from, to, (i + 1) / 6.0)
			var a: Array = _profile(za)
			var b: Array = _profile(zb)
			var inner_a: Vector2 = (a[6] as Vector2).lerp(a[7], 0.35)
			var inner_b: Vector2 = (b[6] as Vector2).lerp(b[7], 0.35)
			_quad(
				Vector3(a[6].x * side, a[6].y, za) + lift, Vector3(inner_a.x * side, inner_a.y, za) + lift,
				Vector3(inner_b.x * side, inner_b.y, zb) + lift, Vector3(b[6].x * side, b[6].y, zb) + lift,
				Vector3(side * 0.3, 0.55, -0.8), PLAIN, BLACK)


func _build_rear() -> void:
	var z: float = REAR_CAP_Z
	var place: Callable = func(p: Vector2, depth: float) -> Vector3: return Vector3(p.x, p.y, depth)
	for side: float in [-1.0, 1.0]:
		var window := _rounded(Vector2(0.09 if side > 0.0 else -0.70, 0.91), Vector2(0.70 if side > 0.0 else -0.09, 1.20), 0.06)
		_shape(Geometry2D.offset_polygon(window, 0.03, Geometry2D.JOIN_MITER)[0], place.bind(z + 0.006), Vector3.BACK, PLAIN, BLACK)
		_shape(window, place.bind(z + 0.012), Vector3.BACK, PLAIN, GLASS_LOW.lerp(GLASS_HIGH, 0.45))
		# Portas duplas: contorno e dobradiças.
		_box(Vector3(side * 0.775, 0.72, z + 0.002), Vector3(0.011, 1.10, 0.006), PLAIN, SEAM)
		for y: float in [0.42, 0.82]:
			_box(Vector3(side * 0.775, y, z + 0.01), Vector3(0.04, 0.09, 0.02), TRIM, CHROME)
		# Lanternas em pé: vermelho em cima, âmbar embaixo.
		_box(Vector3(side * 0.875, 0.60, z + 0.008), Vector3(0.135, 0.40, 0.022), TRIM, CHROME)
		_box(Vector3(side * 0.875, 0.655, z + 0.022), Vector3(0.095, 0.25, 0.022), SIGNAL, RED)
		_box(Vector3(side * 0.875, 0.465, z + 0.022), Vector3(0.095, 0.09, 0.022), SIGNAL, AMBER)
		_box(Vector3(side * 0.985, 0.07, z + 0.02), Vector3(0.12, 0.14, 0.12), TRIM, CHROME, Basis(Vector3.UP, side * 0.6))
	_box(Vector3(0.0, 0.72, z + 0.002), Vector3(0.012, 1.14, 0.006), PLAIN, SEAM)
	_box(Vector3(0.0, 0.17, z + 0.002), Vector3(1.55, 0.011, 0.006), PLAIN, SEAM)
	_box(Vector3(-0.11, 0.70, z + 0.016), Vector3(0.14, 0.034, 0.03), TRIM, CHROME)
	_badge(Vector3(0.43, 0.285, z))
	_box(Vector3(0.0, 0.055, z + 0.075), Vector3(1.90, 0.13, 0.13), TRIM, CHROME)
	_box(Vector3(0.0, 0.125, z + 0.085), Vector3(0.80, 0.014, 0.11), PLAIN, BLACK)
	_exhaust()


# Escapamento simples de van antiga: sai de baixo do assoalho, desce um pouco e passa do
# para-choque, com a boca reforçada e o interior escuro.
func _exhaust() -> void:
	var start := Vector3(EXHAUST_MOUTH.x + 0.06, 0.0, 1.78)
	var bend := Vector3(EXHAUST_MOUTH.x, EXHAUST_MOUTH.y + 0.012, 2.12)
	var along: Vector3 = (EXHAUST_MOUTH - bend).normalized()
	_rod(start, bend, 0.046, SOOT, EXHAUST, 10)
	_rod(bend, EXHAUST_MOUTH - along * 0.05, 0.046, SOOT, EXHAUST, 10)
	_rod(EXHAUST_MOUTH - along * 0.075, EXHAUST_MOUTH, 0.063, SOOT, EXHAUST_LIP, 10)
	_rod(EXHAUST_MOUTH, EXHAUST_MOUTH + along * 0.004, 0.045, PLAIN, BLACK, 10)


# Plaqueta metálica "Van LG-01" no canto inferior direito, com o texto em relevo.
func _badge(center: Vector3) -> void:
	_box(center + Vector3(0, 0, 0.006), Vector3(0.50, 0.135, 0.012), PLAIN, BLACK)
	_box(center + Vector3(0, 0, 0.014), Vector3(0.475, 0.11, 0.012), TRIM, CHROME)
	var text := TextMesh.new()
	text.font = load(FONT)
	text.text = "Van LG-01"
	text.font_size = 96
	text.pixel_size = 0.00112
	text.depth = 0.006
	text.curve_step = 6.0
	var arrays: Array = text.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for t in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[t]]
		# Só a frente e as bordas das letras; o verso fica dentro da plaqueta.
		if normals[indices[t]].z < -0.5:
			continue
		var shift: Vector3 = center + Vector3(0, 0, 0.0225)
		_tri(a + shift, vertices[indices[t + 1]] + shift, vertices[indices[t + 2]] + shift, normals[indices[t]], PLAIN, BLACK)


func _build_under_and_rack() -> void:
	for center: float in [-ARCH_Z, ARCH_Z]:
		# Fundo escuro dos arcos: não se enxerga através da van.
		_box(Vector3(0.0, 0.27, center), Vector3(1.22, 0.56, 1.06), PLAIN, BLACK)
		_rod(Vector3(-0.80, ARCH_Y, center), Vector3(0.80, ARCH_Y, center), 0.055, IRON, STEEL, 6)
	_box(Vector3(0.0, -0.01, 0.0), Vector3(0.5, 0.09, 1.9), PLAIN, BLACK)
	# Rack baixo: dois trilhos rentes ao teto, três pés de cada lado e quatro travessas finas.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.66, 1.495, 0.62), Vector3(0.045, 0.032, 2.16), IRON, STEEL)
		for z: float in [-0.36, 0.62, 1.60]:
			_box(Vector3(side * 0.66, 1.445, z), Vector3(0.05, 0.08, 0.07), IRON, STEEL)
	for z: float in [-0.40, 0.28, 0.96, 1.66]:
		_box(Vector3(0.0, 1.50, z), Vector3(1.32, 0.022, 0.06), IRON, STEEL)


func _build_body() -> void:
	_build_shell()
	_build_sides()
	_build_front()
	_build_rear()
	_build_under_and_rack()


# ---------------------------------------------------------------- roda

# Eixo da roda em Y (a van gira o nó para deitá-lo); simétrica, serve dos dois lados.
func _build_wheel() -> void:
	const SIDES := 18
	# (raio, posição no eixo): flancos cheios, ombro redondo e banda de rodagem.
	# Raio externo das garras perto do raio físico (0,45): o pneu assenta no chão.
	const TYRE_PROFILE := [
		Vector2(0.232, -0.165), Vector2(0.300, -0.215), Vector2(0.376, -0.228), Vector2(0.418, -0.196), Vector2(0.433, -0.14),
		Vector2(0.433, 0.14), Vector2(0.418, 0.196), Vector2(0.376, 0.228), Vector2(0.300, 0.215), Vector2(0.232, 0.165),
	]
	for i in SIDES:
		var a0: float = TAU * i / SIDES
		var a1: float = TAU * (i + 1) / SIDES
		var radial := Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
		for k in TYRE_PROFILE.size() - 1:
			var p: Vector2 = TYRE_PROFILE[k]
			var q: Vector2 = TYRE_PROFILE[k + 1]
			var corners: Array = [_ring(p, a0), _ring(p, a1), _ring(q, a1), _ring(q, a0)]
			var center: Vector3 = (corners[0] + corners[1] + corners[2] + corners[3]) / 4.0
			# Sem brilho especular, o volume do pneu vem dos tons: flanco claro, banda escura.
			var bulge: float = [0.4, 1.0, 0.55, 0.15, 0.0, 0.15, 0.55, 1.0, 0.4][k]
			_quad(corners[0], corners[1], corners[2], corners[3], center - radial * 0.31, PLAIN, RUBBER.lerp(RUBBER_SIDE, bulge))
	# Garras em duas fileiras desencontradas, descendo um pouco pelo ombro.
	for row: float in [-1.0, 1.0]:
		for i in SIDES * 2 / 3:
			var angle: float = TAU * (i + (0.25 if row > 0.0 else -0.25)) / (SIDES * 2 / 3)
			var base: Array = [
				_ring(Vector2(0.426, row * 0.022), angle - 0.17), _ring(Vector2(0.426, row * 0.022), angle + 0.17),
				_ring(Vector2(0.408, row * 0.205), angle + 0.17), _ring(Vector2(0.408, row * 0.205), angle - 0.17),
			]
			var top: Array = [
				_ring(Vector2(0.455, row * 0.036), angle - 0.12), _ring(Vector2(0.455, row * 0.036), angle + 0.12),
				_ring(Vector2(0.441, row * 0.186), angle + 0.12), _ring(Vector2(0.441, row * 0.186), angle - 0.12),
			]
			_hexa(base + top, PLAIN, RUBBER.lerp(RUBBER_SIDE, 0.3))
	# Roda de aço pintada, aro cromado, furos e calota.
	for face: float in [-1.0, 1.0]:
		for i in SIDES:
			var a0: float = TAU * i / SIDES
			var a1: float = TAU * (i + 1) / SIDES
			var axis := Vector3(0, face, 0)
			for band: Array in [[Vector2(0.238, 0.166), Vector2(0.21, 0.19), PLAIN, CHROME], [Vector2(0.21, 0.19), Vector2(0.19, 0.146), PLAIN, WHEEL_PAINT]]:
				var p := Vector2(band[0].x, band[0].y * face)
				var q := Vector2(band[1].x, band[1].y * face)
				_quad(_ring(p, a0), _ring(p, a1), _ring(q, a1), _ring(q, a0), axis, band[2], band[3])
			_tri(Vector3(0, 0.146 * face, 0), _ring(Vector2(0.19, 0.146 * face), a0), _ring(Vector2(0.19, 0.146 * face), a1), axis, PLAIN, WHEEL_PAINT)
		for i in 6:
			var spot: Vector3 = _ring(Vector2(0.135, 0.147 * face), TAU * i / 6.0)
			_rod(spot, spot + Vector3(0, 0.004 * face, 0), 0.032, PLAIN, BLACK, 7)
		_rod(Vector3(0, 0.146 * face, 0), Vector3(0, 0.19 * face, 0), 0.082, PLAIN, CHROME, 12, 0.068)
		_rod(Vector3(0, 0.19 * face, 0), Vector3(0, 0.215 * face, 0), 0.068, PLAIN, CHROME, 12, 0.025)


func _ring(point: Vector2, angle: float) -> Vector3:
	return Vector3(cos(angle) * point.x, point.y, sin(angle) * point.x)
