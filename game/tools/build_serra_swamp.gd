extends SceneTree
## Autoria offline do Pântano da Serra (WP-12A): nove setores de 200 m a oeste do mapa antigo, o horizonte
## refeito em volta do conjunto e a máscara das trilhas. Lê o serra_world.scn e não o altera.
## Rodar: godot --headless --path game --script res://tools/build_serra_swamp.gd

const Swamp = preload("res://scripts/serra_swamp.gd")
const OUT := "res://assets/environment/serra/serra_swamp.scn"
const MASK_OUT := "res://assets/environment/serra/swamp_trails.res"
const SOIL := preload("res://assets/environment/terrain_showcase/ground_surface.tres")
const STEP: int = Swamp.STEP
const GRID: int = Swamp.GRID
const CELLS: int = Swamp.SECTOR_CELLS

var _main: Node3D
var _main_sectors: Dictionary = {}
var _heights := PackedFloat32Array()
var _colors := PackedColorArray()
var _noise := FastNoiseLite.new()
var _root := Node3D.new()


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	_main = (load("res://assets/environment/serra/serra_world.scn") as PackedScene).instantiate()
	_noise.seed = 1207
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0 / 130.0
	_noise.fractal_octaves = 3
	_root.name = "Pantano"
	_bake_grid()
	var lods: Dictionary = {0.16: _sector_lod(2), 0.5: _sector_lod(4)}
	for sz in 3:
		for sx in 3:
			_sector(sx, sz, lods)
	_horizon()
	_bake_mask()
	var packed := PackedScene.new()
	var error: Error = packed.pack(_root)
	if error == OK:
		error = ResourceSaver.save(packed, OUT, ResourceSaver.FLAG_COMPRESS)
	print("Pântano: ", error_string(error), " | 600 x 600 m | 9 setores")
	_root.free()
	_main.free()
	quit(0 if error == OK else 1)


func _add(parent: Node, child: Node, label: String) -> void:
	child.name = label
	parent.add_child(child)
	child.owner = _root


# Cota do mapa antigo num vértice da grade de 2 m dele (0..500).
func _main_height(gx: int, gz: int) -> float:
	var sector := Vector2i(mini(int(float(gx) / CELLS), 4), mini(int(float(gz) / CELLS), 4))
	if not _main_sectors.has(sector):
		var ground := _main.get_node("Sector_%d_%d/Ground" % [sector.x, sector.y]) as MeshInstance3D
		_main_sectors[sector] = ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return _main_sectors[sector][(gz - sector.y * CELLS) * (CELLS + 1) + gx - sector.x * CELLS].y


func _bake_grid() -> void:
	_heights.resize(GRID * GRID)
	_colors.resize(GRID * GRID)
	var edge := PackedFloat32Array()
	for gz in GRID:
		edge.append(_main_height(0, gz))
	var smooth := PackedFloat32Array()
	for gz in GRID:
		var sum: float = 0.0
		var count: int = 0
		for k in range(maxi(0, gz - 18), mini(GRID, gz + 19)):
			sum += edge[k]
			count += 1
		smooth.append(sum / count)
	for gz in GRID:
		for gx in GRID:
			var p: Vector2 = Swamp.AREA.position + Vector2(gx, gz) * STEP
			_heights[gz * GRID + gx] = edge[gz] if gx == GRID - 1 else Swamp.height(p, edge[gz], smooth[gz], _noise)
	for gz in GRID:
		for gx in GRID:
			var k: int = gz * GRID + gx
			var p: Vector2 = Swamp.AREA.position + Vector2(gx, gz) * STEP
			var h: float = _heights[k]
			var green: float = Swamp.green(p, h, _noise)
			# Vermelho = lama; verde = mato; azul = umidade (perto e abaixo do nível das poças).
			var wet: float = 1.0 - smoothstep(0.05, 1.1, h - Swamp.WATER)
			# No alto da passagem a trilha é terra firme; a lama começa descendo.
			_colors[k] = Color((1.0 - green) * smoothstep(36.0, 88.0, -500.0 - p.x), green, wet)


func _normal(gx: int, gz: int) -> Vector3:
	var dx: float = _heights[gz * GRID + maxi(0, gx - 1)] - _heights[gz * GRID + mini(GRID - 1, gx + 1)]
	var dz: float = _heights[maxi(0, gz - 1) * GRID + gx] - _heights[mini(GRID - 1, gz + 1) * GRID + gx]
	return Vector3(dx, 2 * STEP, dz).normalized()


func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, idx: PackedInt32Array, lods: Dictionary = {}) -> ArrayMesh:
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_COLOR] = c
	data[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], lods)
	mesh.surface_set_material(0, SOIL)
	return mesh


# Mesmo esquema de LOD do mapa antigo: o perímetro mantém todos os vértices.
func _sector_lod(stride: int) -> PackedInt32Array:
	var side: int = CELLS + 1
	var indices := PackedInt32Array()
	for z in range(0, CELLS, stride):
		for x in range(0, CELLS, stride):
			var a: int = z * side + x
			var b: int = a + stride
			var c: int = a + stride * side
			var d: int = c + stride
			if x > 0 and x + stride < CELLS and z > 0 and z + stride < CELLS:
				indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
				continue
			var rim := PackedInt32Array()
			for i in range(0, stride, 1 if z == 0 else stride): rim.append(a + i)
			for i in range(0, stride, 1 if x + stride == CELLS else stride): rim.append(b + i * side)
			for i in range(0, stride, 1 if z + stride == CELLS else stride): rim.append(d - i)
			for i in range(0, stride, 1 if x == 0 else stride): rim.append(c - i * side)
			var center: int = a + (stride >> 1) * (side + 1)
			for i in rim.size():
				indices.append_array(PackedInt32Array([center, rim[i], rim[(i + 1) % rim.size()]]))
	return indices


func _sector(sx: int, sz: int, lods: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(Swamp.AREA.position.x + sx * CELLS * STEP, 0, Swamp.AREA.position.y + sz * CELLS * STEP)
	_add(_root, body, "Sector_P_%d_%d" % [sx, sz])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var side: int = CELLS + 1
	for z in side:
		for x in side:
			var gx: int = sx * CELLS + x
			var gz: int = sz * CELLS + z
			v.append(Vector3(x * STEP, _heights[gz * GRID + gx], z * STEP))
			n.append(_normal(gx, gz))
			c.append(_colors[gz * GRID + gx])
			if x < CELLS and z < CELLS:
				var a: int = z * side + x
				idx.append_array(PackedInt32Array([a, a + 1, a + side, a + 1, a + side + 1, a + side]))
	var visual := MeshInstance3D.new()
	visual.mesh = _mesh(v, n, c, idx, lods)
	_add(body, visual, "Ground")
	var collision := CollisionShape3D.new()
	collision.shape = visual.mesh.create_trimesh_shape()
	_add(body, collision, "GroundCollision")


# Cota de qualquer ponto da borda do retângulo que envolve o mapa antigo, o pântano e o canto vazio.
func _border_height(p: Vector2) -> float:
	if p.x >= -500.0:
		return _main_height(clampi(roundi((p.x + 500.0) / 2.0), 0, 500), clampi(roundi((p.y + 500.0) / 2.0), 0, 500))
	if p.y <= Swamp.AREA.end.y:
		var gx: int = clampi(roundi((p.x - Swamp.AREA.position.x) / 2.0), 0, GRID - 1)
		var gz: int = clampi(roundi((p.y - Swamp.AREA.position.y) / 2.0), 0, GRID - 1)
		return _heights[gz * GRID + gx]
	return _notch_height(p)


# Canto sudoeste, fora do mapa: morros que ligam a borda sul do pântano à borda oeste do mapa antigo.
func _notch_height(p: Vector2) -> float:
	var south: float = p.y - Swamp.AREA.end.y
	var east: float = -500.0 - p.x
	var swamp_edge: float = _heights[(GRID - 1) * GRID + clampi(roundi((p.x - Swamp.AREA.position.x) / 2.0), 0, GRID - 1)]
	var main_edge: float = _main_height(0, clampi(roundi((p.y + 500.0) / 2.0), 0, 500))
	var share: float = (east + 0.001) / (east + south + 0.002)
	var joined: float = lerpf(main_edge, swamp_edge, 1.0 - share)
	var hills: float = 104.0 + _noise.get_noise_2d(p.x * 0.8, p.y * 0.8) * 52.0
	return lerpf(joined, hills, smoothstep(0.0, 110.0, minf(south, east)))


func _horizon() -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var green := Color(0.28, 0.34, 0.22)
	var stone := Color(0.30, 0.36, 0.33)
	var peak_stone := Color(0.43, 0.46, 0.44)
	# Remendo do canto vazio.
	var step: float = 4.0
	var cols: int = int(600.0 / step) + 1
	var rows: int = int(400.0 / step) + 1
	for z in rows:
		for x in cols:
			var p := Vector2(-1100.0 + x * step, 100.0 + z * step)
			var h: float = _notch_height(p)
			v.append(Vector3(p.x, h, p.y))
			c.append(green.lerp(stone, smoothstep(80.0, 150.0, h)))
			if x < cols - 1 and z < rows - 1:
				var a: int = z * cols + x
				idx.append_array(PackedInt32Array([a, a + 1, a + cols, a + 1, a + cols + 1, a + cols]))
	# Anéis em volta do retângulo envolvente, como o horizonte antigo.
	var low := Vector2(-1100, -500)
	var high := Vector2(500, 500)
	var spacing: float = 2.0
	var base: int = v.size()
	var counts: Array[int] = [int((high.x - low.x) / spacing), int((high.y - low.y) / spacing)]
	var perimeter: int = (counts[0] + counts[1]) * 2
	var offsets: Array[float] = [0.0, 70.0, 210.0, 380.0, 600.0]
	for offset: float in offsets:
		var corners := [low + Vector2(-offset, -offset), Vector2(high.x + offset, low.y - offset), high + Vector2(offset, offset), Vector2(low.x - offset, high.y + offset)]
		var inner := [low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)]
		for side in 4:
			var count: int = counts[side % 2]
			for i in count:
				var t: float = float(i) / count
				var p: Vector2 = (corners[side] as Vector2).lerp(corners[(side + 1) % 4], t)
				# Longe da borda a cota é a média de um trecho: sem as estrias de cada metro dela.
				var edge: float = 0.0
				var spread: int = 0 if offset == 0.0 else 8
				for k in range(-spread, spread + 1):
					edge += _border_height((inner[side] as Vector2).lerp(inner[(side + 1) % 4], clampf(t + k * 5.0 / count, 0.0, 1.0)))
				edge /= spread * 2 + 1
				var peak: float = 125.0 + 48.0 * sin(p.x / 84.0 + p.y / 157.0) + 34.0 * cos(p.y / 69.0 - p.x / 103.0)
				peak += 96.0 * smoothstep(0.1, 1.0, -p.y / 500.0)
				var h: float = lerpf(edge, peak, smoothstep(0.0, 290.0, offset))
				v.append(Vector3(p.x, h, p.y))
				c.append(green.lerp(stone.lerp(peak_stone, smoothstep(90.0, 235.0, h)), smoothstep(0.0, 300.0, offset)))
	for row in offsets.size() - 1:
		for i in perimeter:
			var a: int = base + row * perimeter + i
			var b: int = base + row * perimeter + (i + 1) % perimeter
			idx.append_array(PackedInt32Array([a, a + perimeter, b, b, a + perimeter, b + perimeter]))
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, idx.size(), 3):
		var normal: Vector3 = (v[idx[i + 2]] - v[idx[i]]).cross(v[idx[i + 1]] - v[idx[i]])
		for k in 3:
			n[idx[i + k]] += normal
	for i in n.size():
		n[i] = n[i].normalized() if n[i].y > 0.0 else -n[i].normalized()
	var visual := MeshInstance3D.new()
	visual.mesh = _mesh(v, n, c, idx)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(_root, visual, "Horizon")


# Distância às trilhas, 1 m por pixel, em R8 (0 a 12 m).
func _bake_mask() -> void:
	var size := Vector2i(Swamp.AREA.size)
	var data := PackedByteArray()
	data.resize(size.x * size.y)
	data.fill(255)
	for trail: Array in Swamp.TRAILS:
		for i in trail.size() - 1:
			var a := Vector2(trail[i].x, trail[i].y)
			var b := Vector2(trail[i + 1].x, trail[i + 1].y)
			var low := Vector2i(a.min(b) - Swamp.AREA.position - Vector2.ONE * 13.0).clamp(Vector2i.ZERO, size - Vector2i.ONE)
			var high := Vector2i(a.max(b) - Swamp.AREA.position + Vector2.ONE * 13.0).clamp(Vector2i.ZERO, size - Vector2i.ONE)
			for z in range(low.y, high.y + 1):
				for x in range(low.x, high.x + 1):
					var p: Vector2 = Swamp.AREA.position + Vector2(x + 0.5, z + 0.5)
					var d: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
					data[z * size.x + x] = mini(data[z * size.x + x], int(clampf(d / 12.0, 0.0, 1.0) * 255.0))
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, data)
	ResourceSaver.save(image, MASK_OUT, ResourceSaver.FLAG_COMPRESS)
