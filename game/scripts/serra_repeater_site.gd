extends RefCounted
## Platô da central do repetidor (WP-12B): fonte única da área e das posições. O terreno do mundo pronto é
## nivelado na carga, só nos setores que a área toca; serra_world.scn e a vegetação do resto não mudam.

## Centro (o antigo gabarito) e cota do pátio.
const CENTER := Vector2(-112.0, -310.0)
const LEVEL: float = 115.8
## Contorno nivelado e a faixa em que ele se funde com o relevo.
const OUTLINE := [Vector2(-136, -337), Vector2(-79, -337), Vector2(-76, -297), Vector2(-92, -287),
	Vector2(-125, -287), Vector2(-137, -304)]
const MARGIN: float = 14.0
## Terra batida, a mesma cor de vértice das estradas (o shader pinta e a superfície reconhece).
const EARTH := Color(0.55, 0.39, 0.245)

## Posições em relação ao centro. A vaga fica atravessando a pista, no rumo dela: o jogador passa
## direto, rebocando, sem manobrar entre equipamentos.
const BAY := Vector3(-4.0, 0.0, -2.0)
const BAY_FORWARD := Vector2(0.92, 0.39)
const BAY_HALF := Vector2(2.9, 5.2)
## Quadro de entrada de força, ao norte da vaga.
const PANEL := Vector3(-2.0, 0.0, -7.2)

const SECTOR_SIDE: int = 101
const SECTOR_CELLS: int = 100


## Distância ao contorno (negativa dentro dele).
static func outline_distance(p: Vector2) -> float:
	var nearest: float = INF
	var inside: bool = false
	for i in OUTLINE.size():
		var a: Vector2 = OUTLINE[i]
		var b: Vector2 = OUTLINE[(i + 1) % OUTLINE.size()]
		nearest = minf(nearest, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		if (a.y > p.y) != (b.y > p.y) and p.x < a.x + (p.y - a.y) / (b.y - a.y) * (b.x - a.x):
			inside = not inside
	return -nearest if inside else nearest


## Sem árvores, pedras nem capim ali.
static func reserved(p: Vector2, margin: float = 0.0) -> bool:
	if p.distance_squared_to(CENTER) > 90.0 * 90.0:
		return false
	return outline_distance(p) < 4.0 + margin


static func place(local: Vector3) -> Vector3:
	return Vector3(CENTER.x + local.x, LEVEL + local.y, CENTER.y + local.z)


## Nivela os setores tocados, com malha, normais, LODs e colisão novos (os recursos em cache ficam).
static func flatten(world: Node3D) -> void:
	var low := Vector2i(((CENTER + Vector2(-26, -28) - Vector2.ONE * MARGIN + Vector2.ONE * 500.0) / 2.0).floor()) - Vector2i.ONE * 2
	var high := Vector2i(((CENTER + Vector2(36, 24) + Vector2.ONE * MARGIN + Vector2.ONE * 500.0) / 2.0).ceil()) + Vector2i.ONE * 2
	var sectors: Dictionary = {}
	for sz in range(floori(low.y / float(SECTOR_CELLS)), floori(high.y / float(SECTOR_CELLS)) + 1):
		for sx in range(floori(low.x / float(SECTOR_CELLS)), floori(high.x / float(SECTOR_CELLS)) + 1):
			var ground := world.get_node("Sector_%d_%d/Ground" % [sx, sz]) as MeshInstance3D
			sectors[Vector2i(sx, sz)] = ground.mesh.surface_get_arrays(0)
	# Primeiro as cotas e cores finais; depois as normais, que precisam dos vizinhos já prontos.
	var heights: Dictionary = {}
	var colors: Dictionary = {}
	for key: Vector2i in sectors:
		var vertices: PackedVector3Array = sectors[key][Mesh.ARRAY_VERTEX]
		var tones: PackedColorArray = sectors[key][Mesh.ARRAY_COLOR]
		for z in SECTOR_SIDE:
			for x in SECTOR_SIDE:
				var cell := Vector2i(key.x * SECTOR_CELLS + x, key.y * SECTOR_CELLS + z)
				var k: int = z * SECTOR_SIDE + x
				var p := Vector2(cell) * 2.0 - Vector2.ONE * 500.0
				var height: float = vertices[k].y
				var color: Color = tones[k]
				var far: float = outline_distance(p)
				if far < MARGIN:
					height = lerpf(height, LEVEL, 1.0 - smoothstep(0.0, MARGIN, far))
					color = color.lerp(EARTH, 1.0 - smoothstep(-0.5, 2.5, far))
				heights[cell] = height
				colors[cell] = color
	for key: Vector2i in sectors:
		var arrays: Array = sectors[key]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for z in SECTOR_SIDE:
			for x in SECTOR_SIDE:
				var cell := Vector2i(key.x * SECTOR_CELLS + x, key.y * SECTOR_CELLS + z)
				var k: int = z * SECTOR_SIDE + x
				vertices[k].y = heights[cell]
				tones[k] = colors[cell]
				if outline_distance(Vector2(cell) * 2.0 - Vector2.ONE * 500.0) < MARGIN + 3.0:
					var dx: float = float(heights.get(cell + Vector2i.LEFT, heights[cell])) - float(heights.get(cell + Vector2i.RIGHT, heights[cell]))
					var dz: float = float(heights.get(cell + Vector2i.UP, heights[cell])) - float(heights.get(cell + Vector2i.DOWN, heights[cell]))
					normals[k] = Vector3(dx, 4.0, dz).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = tones
		var body: Node = world.get_node("Sector_%d_%d" % [key.x, key.y])
		var ground := body.get_node("Ground") as MeshInstance3D
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.16: _lod(2), 0.5: _lod(4)})
		mesh.surface_set_material(0, ground.mesh.surface_get_material(0))
		ground.mesh = mesh
		(body.get_node("GroundCollision") as CollisionShape3D).shape = mesh.create_trimesh_shape()


# O mesmo desenho de LOD do gerador do mundo: o perímetro do setor fica sempre inteiro.
static func _lod(stride: int) -> PackedInt32Array:
	var cells: int = SECTOR_CELLS
	var indices := PackedInt32Array()
	for z in range(0, cells, stride):
		for x in range(0, cells, stride):
			var a: int = z * SECTOR_SIDE + x
			var b: int = a + stride
			var c: int = a + stride * SECTOR_SIDE
			var d: int = c + stride
			if x > 0 and x + stride < cells and z > 0 and z + stride < cells:
				indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
				continue
			var rim := PackedInt32Array()
			for i in range(0, stride, 1 if z == 0 else stride):
				rim.append(a + i)
			for i in range(0, stride, 1 if x + stride == cells else stride):
				rim.append(b + i * SECTOR_SIDE)
			for i in range(0, stride, 1 if z + stride == cells else stride):
				rim.append(d - i)
			for i in range(0, stride, 1 if x == 0 else stride):
				rim.append(c - i * SECTOR_SIDE)
			@warning_ignore("integer_division")
			var center: int = a + (stride / 2) * (SECTOR_SIDE + 1)
			for i in rim.size():
				indices.append_array(PackedInt32Array([center, rim[i], rim[(i + 1) % rim.size()]]))
	return indices
