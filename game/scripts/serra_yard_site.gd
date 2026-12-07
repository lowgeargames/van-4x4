extends RefCounted
## Complexo industrial (WP-12C): fonte única da área, das medidas do pátio de carga e do nivelamento.
## O terreno do mundo pronto é nivelado na carga, só em volta do pátio; as estradas, o corredor da
## Rampona da Represa e os saltos do duplo ficam como estavam.

const RepeaterSite = preload("res://scripts/serra_repeater_site.gd")
const Ramps = preload("res://scripts/serra_ramps.gd")

## Centro (o marcador do mundo) e cota do platô. Tudo abaixo é relativo a ele.
const CENTER := Vector2(334.0, 93.0)
const LEVEL: float = 50.12
const OUTLINE := [Vector2(-24, -21), Vector2(6, -21), Vector2(24, -42), Vector2(66, -42), Vector2(66, 46),
	Vector2(8, 46), Vector2(8, 0), Vector2(-24, 0)]
## Faixa em que o platô se funde com o relevo (a leste ele corta o morro).
const MARGIN: float = 18.0

## Pátio de carga: aberto por cima, fechado por contêineres dos lados e pelo armazém ao fundo, com uma
## só entrada, a oeste.
const COURT_FRONT: float = 36.0
const COURT_BACK: float = 52.0
const COURT_NORTH: float = -2.0
const COURT_SOUTH: float = 16.0
const GATE_Z: float = 7.0
const GATE_HALF: float = 3.5
const DOCK_X: float = 49.0
const DOCK_HEIGHT: float = 1.0
## Vaga de carregamento (centro e meias medidas em x e z): a van entra de frente ou de ré.
const LOAD_ZONE := Vector3(43.6, 0.0, 7.0)
const LOAD_HALF := Vector2(3.2, 2.6)
## Onde o módulo espera, sobre a doca.
const MODULE_REST := Vector3(50.4, DOCK_HEIGHT, 7.0)
## Trilhos da ponte rolante.
const CRANE_HEIGHT: float = 6.6
## Caçamba atravessada na frente da entrada, sem encostar nas muretas.
const SKIP_START := Vector3(34.6, 1.07, GATE_Z)


static func place(local: Vector3) -> Vector3:
	return Vector3(CENTER.x + local.x, LEVEL + local.y, CENTER.y + local.z)


## Distância a um contorno (negativa dentro dele), em coordenadas locais dele.
static func outline_distance(p: Vector2, outline: Array = OUTLINE) -> float:
	var nearest: float = INF
	var inside: bool = false
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		nearest = minf(nearest, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		if (a.y > p.y) != (b.y > p.y) and p.x < a.x + (p.y - a.y) / (b.y - a.y) * (b.x - a.x):
			inside = not inside
	return -nearest if inside else nearest


## Sem árvores, pedras nem capim ali (mais folga do lado em que o morro é cortado).
static func reserved(p: Vector2, margin: float = 0.0) -> bool:
	if p.distance_squared_to(CENTER) > 100.0 * 100.0:
		return false
	var local: Vector2 = p - CENTER
	return outline_distance(local) < (13.0 if local.x > 30.0 else 6.0) + margin


## Nivela o platô do pátio.
static func flatten(world: Node3D) -> void:
	level_ground(world, CENTER, LEVEL, OUTLINE, MARGIN, _protected(world))


## Nivela os setores tocados por um contorno, com malha, normais, LODs e colisão novos (os recursos
## em cache ficam). "keep" são os trechos que não mudam. Usado também pela captação.
static func level_ground(world: Node3D, center: Vector2, level: float, outline: Array, margin: float, keep: Array) -> void:
	var area := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		area = area.expand(point)
	var low := Vector2i(((center + area.position - Vector2.ONE * margin + Vector2.ONE * 500.0) / 2.0).floor()) - Vector2i.ONE * 2
	var high := Vector2i(((center + area.end + Vector2.ONE * margin + Vector2.ONE * 500.0) / 2.0).ceil()) + Vector2i.ONE * 2
	var cells: int = RepeaterSite.SECTOR_CELLS
	var side: int = RepeaterSite.SECTOR_SIDE
	var sectors: Dictionary = {}
	for sz in range(floori(low.y / float(cells)), floori(high.y / float(cells)) + 1):
		for sx in range(floori(low.x / float(cells)), mini(floori(high.x / float(cells)), 4) + 1):
			var ground := world.get_node("Sector_%d_%d/Ground" % [sx, sz]) as MeshInstance3D
			sectors[Vector2i(sx, sz)] = ground.mesh.surface_get_arrays(0)
	# Primeiro as cotas e cores finais; depois as normais, que precisam dos vizinhos já prontos.
	var heights: Dictionary = {}
	var colors: Dictionary = {}
	var touched: Dictionary = {}
	for key: Vector2i in sectors:
		var vertices: PackedVector3Array = sectors[key][Mesh.ARRAY_VERTEX]
		var tones: PackedColorArray = sectors[key][Mesh.ARRAY_COLOR]
		for z in side:
			for x in side:
				var cell := Vector2i(key.x * cells + x, key.y * cells + z)
				var k: int = z * side + x
				var p := Vector2(cell) * 2.0 - Vector2.ONE * 500.0
				var height: float = vertices[k].y
				var color: Color = tones[k]
				var far: float = outline_distance(p - center, outline)
				if far < margin:
					var weight: float = (1.0 - smoothstep(0.0, margin, far)) * _freedom(p, keep)
					height = lerpf(height, level, weight)
					color = color.lerp(RepeaterSite.EARTH, (1.0 - smoothstep(-0.5, 2.5, far)) * _freedom(p, keep))
					touched[cell] = true
				heights[cell] = height
				colors[cell] = color
	for key: Vector2i in sectors:
		var arrays: Array = sectors[key]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for z in side:
			for x in side:
				var cell := Vector2i(key.x * cells + x, key.y * cells + z)
				var k: int = z * side + x
				vertices[k].y = heights[cell]
				tones[k] = colors[cell]
				if touched.has(cell) or touched.has(cell + Vector2i.LEFT) or touched.has(cell + Vector2i.RIGHT) or touched.has(cell + Vector2i.UP) or touched.has(cell + Vector2i.DOWN):
					var dx: float = float(heights.get(cell + Vector2i.LEFT, heights[cell])) - float(heights.get(cell + Vector2i.RIGHT, heights[cell]))
					var dz: float = float(heights.get(cell + Vector2i.UP, heights[cell])) - float(heights.get(cell + Vector2i.DOWN, heights[cell]))
					normals[k] = Vector3(dx, 4.0, dz).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = tones
		var body: Node = world.get_node("Sector_%d_%d" % [key.x, key.y])
		var ground := body.get_node("Ground") as MeshInstance3D
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.16: RepeaterSite._lod(2), 0.5: RepeaterSite._lod(4)})
		mesh.surface_set_material(0, ground.mesh.surface_get_material(0))
		ground.mesh = mesh
		(body.get_node("GroundCollision") as CollisionShape3D).shape = mesh.create_trimesh_shape()


## Trechos de estrada perto de "center", no formato do "keep": [de, até, meia largura, transição].
static func route_segments(world: Node3D, center: Vector2, routes: Array[String]) -> Array:
	var keep: Array = []
	for route: String in routes:
		var curve: Curve3D = (world.get_node("Routes/" + route) as Path3D).curve
		var last := Vector2.INF
		for i in int(curve.get_baked_length() / 4.0) + 1:
			var at: Vector3 = curve.sample_baked(i * 4.0)
			var p := Vector2(at.x, at.z)
			if p.distance_to(center) > 110.0:
				last = Vector2.INF
				continue
			if last != Vector2.INF:
				keep.append([last, p, 3.5, 5.5])
			last = p
	return keep


# Trechos que o nivelamento do pátio não toca.
static func _protected(world: Node3D) -> Array:
	var keep: Array = route_segments(world, CENTER, ["Circuito", "Vau"])
	for spec: Dictionary in Ramps.SPECS + Ramps.STRUCTURES:
		if spec.id in ["rampona_represa", "duplo_a", "duplo_b"]:
			var heading: Vector2 = Ramps.heading(spec)
			var back: float = spec.length + spec.run + float(spec.get("approach", 0.0))
			keep.append([spec.pos - heading * back, spec.pos + heading * (float(spec.drop) + float(spec.landing)),
				float(spec.get("width", 9.0)) * 0.5 + 1.0, 5.0])
	return keep


static func _freedom(p: Vector2, keep: Array) -> float:
	var weight: float = 1.0
	for part: Array in keep:
		var off: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, part[0], part[1]))
		weight = minf(weight, smoothstep(part[2], part[2] + part[3], off))
	return weight
