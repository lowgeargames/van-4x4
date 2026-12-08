extends Node3D
## Pântano da Serra em execução (WP-12A): põe o terreno gerado ao lado do mundo antigo, troca o horizonte
## e monta água barrenta, árvores mortas, tocos, troncos caídos, pedras enterradas, mato seco e placas.
## Também responde pelo piso e pela água de quem está lá. Determinístico (semente fixa).

const Swamp = preload("res://scripts/serra_swamp.gd")
const Surface = preload("res://scripts/van_controller.gd").Surface
const Parts = preload("res://scripts/mission_parts.gd")
const SPLASH := preload("res://scenes/water_impact_splash.tscn")
const SCENE := "res://assets/environment/serra/serra_swamp.scn"
const MASK := "res://assets/environment/serra/swamp_trails.res"
const SHADERS := "res://assets/environment/serra/shaders/"
const TEXTURES := "res://assets/environment/serra/textures/"
const SEED: int = 12071
const CELL: float = 120.0
const SMALL_CELL: float = 60.0
## Origem da van acima do piso em repouso: abaixo disto, as rodas estão dentro d'água.
const WET_BELOW: float = 0.4
const ROCKS := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const LIVE := ["Pine_2", "Pine_4", "CommonTree_1"]

## Para o preparo gráfico desenhar antes de liberar a van.
var warmup_nodes: Array[GeometryInstance3D] = []

# Por setor: [vértices, normais, cores] (101 x 101, 2 m).
var _sectors: Array = []
var _terrain: Node3D
var _splash_zone: Area3D
var _splash: Node3D
var _wet_pool: int = -1
var _rng := RandomNumberGenerator.new()
var _bark: StandardMaterial3D
var _environment: Environment
var _clear_fog := Color.BLACK
var _clear_density: float = 0.0
var _clear_ambient := Color.BLACK
var _murk: float = -1.0


## Chamar no _enter_tree da cena, antes do ArtLayer: terreno novo e horizonte novo no lugar do antigo.
func attach_terrain(world: Node3D) -> void:
	_terrain = (load(SCENE) as PackedScene).instantiate()
	add_child(_terrain)
	var ridge := _terrain.get_node("Horizon") as MeshInstance3D
	var old := world.get_node_or_null("Horizon")
	if old != null:
		world.remove_child(old)
		old.free()
	_terrain.remove_child(ridge)
	ridge.owner = null
	ridge.name = "Horizon"
	world.add_child(ridge)
	for sz in 3:
		for sx in 3:
			var ground := _terrain.get_node("Sector_P_%d_%d/Ground" % [sx, sz]) as MeshInstance3D
			var arrays: Array = ground.mesh.surface_get_arrays(0)
			_sectors.append([arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_COLOR]])


## Chamar depois do ArtLayer: materiais, água e vegetação. "trees" é o SerraTrees da cena.
func dress(art: Node, trees: Node, environment: WorldEnvironment, old_ground: Callable) -> void:
	_rng.seed = SEED
	_bark = StandardMaterial3D.new()
	_bark.vertex_color_use_as_albedo = true
	_bark.roughness = 1.0
	_bark.metallic_specular = 0.0
	_bark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var noise: Texture2D = art._noise_texture()
	_paint_ground(noise)
	_build_water(noise)
	_dead_forest(trees)
	_live_edge(art, trees)
	_stumps_and_logs()
	_buried_rocks(art)
	_dry_growth()
	_signs(old_ground)
	if environment != null:
		# Cópia: a névoa do brejo não pode ficar gravada no recurso da cena.
		_environment = environment.environment.duplicate() as Environment
		environment.environment = _environment
		_clear_fog = _environment.fog_light_color
		_clear_density = _environment.fog_density
		_clear_ambient = _environment.ambient_light_color


# --- Consultas de piso ---

func _vertex(gx: int, gz: int) -> Array:
	# Setor de 100 células: a parte inteira é o índice.
	var sx: int = mini(int(gx / 100.0), 2)
	var sz: int = mini(int(gz / 100.0), 2)
	return [_sectors[sz * 3 + sx], (gz - sz * 100) * 101 + gx - sx * 100]


func ground_height(x: float, z: float) -> float:
	var gx: float = clampf((x - Swamp.AREA.position.x) / 2.0, 0.0, 299.999)
	var gz: float = clampf((z - Swamp.AREA.position.y) / 2.0, 0.0, 299.999)
	var sector := Vector2i(mini(int(gx / 100.0), 2), mini(int(gz / 100.0), 2))
	var vertices: PackedVector3Array = _sectors[sector.y * 3 + sector.x][0]
	var local := Vector2(gx - sector.x * 100, gz - sector.y * 100)
	var cell := Vector2i(mini(int(local.x), 99), mini(int(local.y), 99))
	var uv: Vector2 = local - Vector2(cell)
	var k: int = cell.y * 101 + cell.x
	if uv.x + uv.y <= 1.0:
		return vertices[k].y + uv.x * (vertices[k + 1].y - vertices[k].y) + uv.y * (vertices[k + 101].y - vertices[k].y)
	return vertices[k + 102].y + (1.0 - uv.x) * (vertices[k + 101].y - vertices[k + 102].y) + (1.0 - uv.y) * (vertices[k + 1].y - vertices[k + 102].y)


func _nearest(point: Vector3) -> Array:
	return _vertex(
		clampi(roundi((point.x - Swamp.AREA.position.x) / 2.0), 0, 300),
		clampi(roundi((point.z - Swamp.AREA.position.y) / 2.0), 0, 300))


## Piso seco sob o ponto; a lama e a água têm consultas próprias.
func surface_at(point: Vector3) -> int:
	var at: Array = _nearest(point)
	var sector: Array = at[0]
	var k: int = at[1]
	if point.y - sector[0][k].y > 2.5:
		return Surface.DIRT
	if 1.0 - sector[1][k].y >= 0.24:
		return Surface.ROCK
	return Surface.GRASS if sector[2][k].g >= 0.5 else Surface.DIRT


func mud_at(point: Vector3) -> bool:
	var at: Array = _nearest(point)
	var sector: Array = at[0]
	var k: int = at[1]
	if point.y - sector[0][k].y > 2.5:
		return false
	return sector[2][k].r >= 0.5 and 1.0 - sector[1][k].y < 0.24


## O ponto está dentro d'água.
func water_at(point: Vector3) -> bool:
	return point.y < Swamp.WATER + 0.05 and Swamp.pool_at(Vector2(point.x, point.z)) >= 0


## Liga e desliga a água para a van (física, partículas e respingo), com folga para não piscar.
func update_water(van: RigidBody3D) -> void:
	var p: Vector3 = van.global_position
	var pool: int = -1
	if p.x < -500.0 and p.y < Swamp.WATER + WET_BELOW + (0.15 if _wet_pool >= 0 else 0.0):
		pool = Swamp.pool_at(Vector2(p.x, p.z))
	if pool == _wet_pool:
		return
	if _wet_pool >= 0:
		_splash.disengage(van)
		if pool < 0:
			van.remove_meta("water_surface_height")
			van.remove_meta("murky_water")
			van.exit_water()
	if pool >= 0:
		var polygon := PackedVector2Array()
		for i in 28:
			polygon.append(Swamp.pool_rim(Swamp.POOLS[pool], TAU * i / 28.0, 1.0))
		van.set_meta("water_surface_height", Swamp.WATER)
		van.set_meta("murky_water", true)
		_splash.engage(van, polygon)
		if _wet_pool < 0:
			van.enter_water()
	_wet_pool = pool


## Névoa pesada e parda dentro do brejo, voltando ao céu limpo na saída.
func update_air(position_now: Vector3) -> void:
	if _environment == null:
		return
	var inside: float = smoothstep(-505.0, -660.0, position_now.x) * (1.0 - smoothstep(100.0, 190.0, position_now.z))
	# Do alto da montanha a névoa não fecha a vista.
	inside *= 1.0 - smoothstep(75.0, 120.0, position_now.y)
	if absf(inside - _murk) < 0.01:
		return
	_murk = inside
	_environment.fog_light_color = _clear_fog.lerp(Color(0.47, 0.49, 0.37), inside)
	_environment.fog_density = lerpf(_clear_density, 0.0042, inside)
	_environment.ambient_light_color = _clear_ambient.lerp(Color(0.66, 0.66, 0.52), inside)


# --- Montagem ---

func _paint_ground(noise: Texture2D) -> void:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "serra_swamp.gdshader") as Shader
	for layer: String in ["mud", "grass", "road", "rock_face"]:
		material.set_shader_parameter("tex_" + layer, load(TEXTURES + layer + ".jpg"))
	material.set_shader_parameter("tex_noise", noise)
	material.set_shader_parameter("tex_trails", ImageTexture.create_from_image(load(MASK) as Image))
	for body: Node in _terrain.get_children():
		var ground := body.get_node_or_null("Ground") as MeshInstance3D
		if ground != null:
			ground.material_override = material


func _build_water(noise: Texture2D) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	const SIDES: int = 32
	const RINGS := [0.72, 1.14]
	for pool: Array in Swamp.POOLS:
		var base: int = v.size()
		v.append(Vector3(pool[0], Swamp.WATER, pool[1]))
		n.append(Vector3.UP)
		c.append(Color(0, 0, 0))
		for ring: float in RINGS:
			for i in SIDES:
				var p: Vector2 = Swamp.pool_rim(pool, TAU * i / SIDES, ring)
				v.append(Vector3(p.x, Swamp.WATER, p.y))
				n.append(Vector3.UP)
				c.append(Color(minf(ring, 1.0), 0, 0))
		for i in SIDES:
			var next: int = (i + 1) % SIDES
			var inner: int = base + 1
			var outer: int = base + 1 + SIDES
			idx.append_array(PackedInt32Array([base, inner + i, inner + next]))
			idx.append_array(PackedInt32Array([inner + i, outer + i, inner + next, inner + next, outer + i, outer + next]))
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_COLOR] = c
	data[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "serra_bog_water.gdshader") as Shader
	material.set_shader_parameter("tex_noise", noise)
	var surface := MeshInstance3D.new()
	surface.name = "Agua"
	surface.mesh = mesh
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	warmup_nodes.append(surface)
	# Um respingo só, levado à poça em que a van entrar.
	_splash_zone = Area3D.new()
	_splash_zone.name = "RespingoDoBrejo"
	_splash_zone.monitoring = false
	_splash_zone.position = Vector3(0.0, Swamp.WATER, 0.0)
	var dummy := ConvexPolygonShape3D.new()
	dummy.points = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)])
	var volume := CollisionShape3D.new()
	volume.name = "WaterVolume"
	volume.shape = dummy
	volume.disabled = true
	_splash_zone.add_child(volume)
	_splash = SPLASH.instantiate()
	_splash.tint = Color(0.62, 0.47, 0.28)
	_splash_zone.add_child(_splash)
	add_child(_splash_zone)


# Cota e quão íngreme é o ponto (desnível em 4 m).
func _rise(p: Vector2) -> float:
	return maxf(absf(ground_height(p.x + 2.0, p.y) - ground_height(p.x - 2.0, p.y)), absf(ground_height(p.x, p.y + 2.0) - ground_height(p.x, p.y - 2.0)))


func _open_spot(p: Vector2, trail_clear: float) -> bool:
	return Swamp.trail_distance(p) > trail_clear and p.distance_to(Swamp.TRAILER_SPOT) > 15.0 and Swamp.playable(p, 12.0) and p.x < -503.0


# Membro afunilado (tronco, galho, raiz): anéis de poucos lados ao longo dos pontos, com faces chapadas.
func _limb(tool: Dictionary, points: Array, radii: Array, sides: int, low: Color, high: Color, height: float) -> void:
	for s in points.size() - 1:
		var a: Vector3 = points[s]
		var b: Vector3 = points[s + 1]
		var axis: Vector3 = (b - a).normalized()
		var u: Vector3 = axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
		var w: Vector3 = axis.cross(u)
		for i in sides:
			var p: Vector3 = u * cos(TAU * i / sides) + w * sin(TAU * i / sides)
			var q: Vector3 = u * cos(TAU * (i + 1) / sides) + w * sin(TAU * (i + 1) / sides)
			var quad := [a + p * float(radii[s]), a + q * float(radii[s]), b + q * float(radii[s + 1]), b + p * float(radii[s + 1])]
			var normal: Vector3 = (p + q).normalized()
			for k: int in [0, 2, 1, 0, 3, 2]:
				var vertex: Vector3 = quad[k]
				tool.v.append(vertex)
				tool.n.append(normal)
				tool.c.append(low.lerp(high, clampf(vertex.y / height, 0.0, 1.0)))
				tool.i.append(tool.i.size())


func _commit_tool(tool: Dictionary) -> ArrayMesh:
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = tool.v
	data[Mesh.ARRAY_NORMAL] = tool.n
	data[Mesh.ARRAY_COLOR] = tool.c
	data[Mesh.ARRAY_INDEX] = tool.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, _bark)
	return mesh


func _tool() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array()}


# Galho torto: três ou quatro trechos que mudam de rumo, com uma forquilha de vez em quando.
func _branch(tool: Dictionary, from: Vector3, heading: Vector3, length: float, radius: float, tree_height: float, depth: int) -> void:
	var points: Array = [from]
	var radii: Array = [radius]
	var direction: Vector3 = heading.normalized()
	for s in 3:
		direction = (direction + Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.1, 0.55), _rng.randf_range(-0.5, 0.5))).normalized()
		points.append((points[s] as Vector3) + direction * length / 3.0)
		radii.append(radius * (1.0 - (s + 1) * 0.28))
		if depth > 0 and s == 1:
			_branch(tool, points[s + 1], direction.rotated(Vector3.UP, _rng.randf_range(0.8, 2.2) * (1.0 if _rng.randf() < 0.5 else -1.0)), length * 0.5, radius * 0.45, tree_height, depth - 1)
	_limb(tool, points, radii, 4, Color(0.25, 0.2, 0.15), Color(0.52, 0.47, 0.38), tree_height)


# Árvore morta: tronco torto com raízes aparentes e galhos secos (sem copa).
func _dead_mesh(height: float, thickness: float, branches: int, lean: float) -> ArrayMesh:
	var tool: Dictionary = _tool()
	var points: Array = [Vector3(0, -0.4, 0)]
	var radii: Array = [thickness * 1.7]
	var drift := Vector3(lean, 1.0, 0.0)
	for s in 5:
		drift = (drift + Vector3(_rng.randf_range(-0.16, 0.16), 0.35, _rng.randf_range(-0.16, 0.16))).normalized()
		points.append((points[s] as Vector3) + drift * (height + 0.4) / 5.0)
		radii.append(thickness * (1.0 - (s + 1) * 0.15) if s > 0 else thickness)
	_limb(tool, points, radii, 7, Color(0.19, 0.145, 0.1), Color(0.5, 0.44, 0.35), height)
	for root in 4:
		var angle: float = TAU * root / 4.0 + _rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(angle), 0, sin(angle))
		_limb(tool, [Vector3(0, 0.55, 0), out * thickness * 2.4 + Vector3(0, 0.08, 0), out * thickness * 4.2 + Vector3(0, -0.35, 0)],
			[thickness * 0.55, thickness * 0.32, thickness * 0.1], 4, Color(0.17, 0.13, 0.09), Color(0.25, 0.2, 0.15), height)
	for b in branches:
		var s: int = 2 + b % 4
		var angle: float = TAU * b * 0.382 + _rng.randf_range(-0.4, 0.4)
		var from: Vector3 = (points[s - 1] as Vector3).lerp(points[s], _rng.randf_range(0.3, 0.95))
		_branch(tool, from, Vector3(cos(angle), _rng.randf_range(0.15, 0.9), sin(angle)), height * _rng.randf_range(0.2, 0.42), float(radii[s]) * 0.6, height, 1)
	return _commit_tool(tool)


# MultiMeshes por célula; devolve os nós criados.
func _scatter(label: String, mesh: Mesh, places: Array, cell: float, reach: float, shadows: bool) -> Array[MultiMeshInstance3D]:
	var cells: Dictionary = {}
	for place: Transform3D in places:
		var key := Vector2i(floori(place.origin.x / cell), floori(place.origin.z / cell))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(place)
	var made: Array[MultiMeshInstance3D] = []
	for key: Vector2i in cells:
		var origin := Vector3((key.x + 0.5) * cell, 0.0, (key.y + 0.5) * cell)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = cells[key].size()
		var local: Array[Transform3D] = []
		for i in cells[key].size():
			var place: Transform3D = cells[key][i]
			place.origin -= origin
			multi.set_instance_transform(i, place)
			local.append(place)
		var visual := MultiMeshInstance3D.new()
		visual.name = "%s_%d_%d" % [label, key.x, key.y]
		visual.position = origin
		visual.multimesh = multi
		# O serra_trees.gd lê as poses daqui.
		visual.set_meta("instances", local)
		visual.visibility_range_end = reach
		visual.visibility_range_end_margin = 10.0
		visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if not shadows:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(visual)
		made.append(visual)
	return made


# Árvores mortas em maciços e clareiras, algumas dentro das poças rasas; todas sólidas e quebráveis.
func _dead_forest(trees: Node) -> void:
	var kinds: Array = [
		_dead_mesh(8.5, 0.3, 7, 0.0), _dead_mesh(11.0, 0.38, 8, 0.08), _dead_mesh(6.5, 0.24, 5, 0.34),
		_dead_mesh(5.0, 0.34, 3, -0.12), _dead_mesh(9.5, 0.26, 6, -0.28),
	]
	var places: Array = [[], [], [], [], []]
	var clumps := FastNoiseLite.new()
	clumps.seed = SEED
	clumps.frequency = 1.0 / 70.0
	var step: float = 15.0
	for cx in int(Swamp.AREA.size.x / step):
		for cz in int(Swamp.AREA.size.y / step):
			var p: Vector2 = Swamp.AREA.position + Vector2(cx, cz) * step + Vector2(_rng.randf(), _rng.randf()) * step
			var crowd: float = 0.46 + clumps.get_noise_2dv(p) * 1.3
			if _rng.randf() > crowd or not _open_spot(p, 7.5) or p.x > -548.0 or _rise(p) > 2.6:
				continue
			var pool: int = Swamp.pool_at(p)
			if pool >= 0 and (Swamp.pool_radius(Swamp.POOLS[pool], p) < 0.6 or _rng.randf() > 0.4):
				continue
			var kind: int = _rng.randi() % kinds.size()
			var size: float = _rng.randf_range(0.75, 1.25)
			var tilt := Basis(Vector3(cos(p.x), 0, sin(p.x)), _rng.randf_range(0.0, 0.13))
			places[kind].append(Transform3D((tilt * Basis(Vector3.UP, _rng.randf_range(-PI, PI))).scaled(Vector3.ONE * size), Vector3(p.x, ground_height(p.x, p.y), p.y)))
	for kind in kinds.size():
		for visual: MultiMeshInstance3D in _scatter("Dead%d" % kind, kinds[kind], places[kind], CELL, 380.0, kind != 3):
			if trees != null:
				trees.register(visual)


# Algumas árvores vivas só nas extremidades: bordas e a descida da montanha.
func _live_edge(art: Node, trees: Node) -> void:
	var places: Dictionary = {}
	for model: String in LIVE:
		places[model] = []
	for attempt in 900:
		var p := Vector2(_rng.randf_range(Swamp.AREA.position.x + 12.0, -505.0), _rng.randf_range(Swamp.AREA.position.y + 12.0, Swamp.AREA.end.y - 12.0))
		var rim: float = minf(p.x - Swamp.AREA.position.x, minf(p.y - Swamp.AREA.position.y, Swamp.AREA.end.y - p.y))
		if (rim > 55.0 and p.x < -556.0) or not _open_spot(p, 8.0) or _rise(p) > 2.8 or Swamp.pool_at(p) >= 0:
			continue
		var model: String = LIVE[_rng.randi() % LIVE.size()]
		var mesh: Mesh = art.styled_mesh(model)
		if mesh == null:
			continue
		var box: AABB = mesh.get_aabb()
		var size: float = _rng.randf_range(7.0, 12.0) / maxf(box.size.y, 0.001)
		var origin := Vector3(p.x, ground_height(p.x, p.y) - box.position.y * size - 0.2, p.y)
		places[model].append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-PI, PI)).scaled(Vector3.ONE * size), origin))
	for model: String in LIVE:
		for visual: MultiMeshInstance3D in _scatter(model, art.styled_mesh(model), places[model], CELL, 420.0, true):
			if trees != null:
				trees.register(visual)


func _solid(body: StaticBody3D, shape: Shape3D, place: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = place
	body.add_child(node)


# Tocos e troncos caídos. Os atravessados nas trilhas são baixos: a van e a carretinha passam por cima.
func _stumps_and_logs() -> void:
	var body := StaticBody3D.new()
	body.name = "TocosETroncos"
	body.add_to_group(&"camera_ignore")
	add_child(body)
	var tool: Dictionary = _tool()
	_limb(tool, [Vector3(0, -0.3, 0), Vector3(0, 0.12, 0), Vector3(0.03, 0.6, 0.02)], [0.62, 0.4, 0.33], 8, Color(0.18, 0.14, 0.1), Color(0.36, 0.29, 0.2), 0.6)
	_limb(tool, [Vector3(0.03, 0.6, 0.02), Vector3(0.03, 0.62, 0.02)], [0.33, 0.01], 8, Color(0.55, 0.43, 0.27), Color(0.55, 0.43, 0.27), 0.6)
	_limb(tool, [Vector3(0.18, 0.55, 0.05), Vector3(0.26, 1.0, 0.08)], [0.12, 0.01], 4, Color(0.4, 0.32, 0.22), Color(0.5, 0.42, 0.3), 1.0)
	var stump: ArrayMesh = _commit_tool(tool)
	var stumps: Array = []
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.36
	cylinder.height = 0.9
	while stumps.size() < 190:
		var p: Vector2 = Swamp.AREA.position + Vector2(_rng.randf() * Swamp.AREA.size.x, _rng.randf() * Swamp.AREA.size.y)
		if not _open_spot(p, 6.0) or _rise(p) > 2.6:
			continue
		var size: float = _rng.randf_range(0.55, 1.35)
		var origin := Vector3(p.x, ground_height(p.x, p.y), p.y)
		stumps.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-PI, PI)).scaled(Vector3.ONE * size), origin))
		# Os miúdos são só desenho.
		if size > 0.9:
			_solid(body, cylinder, Transform3D(Basis.IDENTITY, origin + Vector3.UP * (0.15 * size)))
	_scatter("Tocos", stump, stumps, SMALL_CELL, 180.0, false)
	var log_tool: Dictionary = _tool()
	_limb(log_tool, [Vector3(-3.0, 0, 0), Vector3(-1.0, 0.03, 0.06), Vector3(1.2, -0.02, -0.07), Vector3(3.0, 0.02, 0)], [0.34, 0.32, 0.3, 0.25], 8, Color(0.24, 0.18, 0.12), Color(0.24, 0.18, 0.12), 1.0)
	for end: Array in [[-3.0, -3.02, 0.34], [3.0, 3.02, 0.25]]:
		_limb(log_tool, [Vector3(end[0], 0, 0), Vector3(end[1], 0, 0)], [end[2], 0.01], 8, Color(0.52, 0.4, 0.25), Color(0.52, 0.4, 0.25), 1.0)
	_limb(log_tool, [Vector3(0.6, 0.1, 0.0), Vector3(1.1, 0.75, 0.35), Vector3(1.2, 1.0, 0.7)], [0.1, 0.06, 0.01], 4, Color(0.3, 0.23, 0.15), Color(0.45, 0.37, 0.26), 1.0)
	var trunk_mesh: ArrayMesh = _commit_tool(log_tool)
	var logs: Array = []
	# Atravessados: [trilha, trecho].
	for across: Array in [[0, 2], [0, 4], [1, 3], [1, 5]]:
		var a: Vector3 = Swamp.TRAILS[across[0]][across[1]]
		var b: Vector3 = Swamp.TRAILS[across[0]][int(across[1]) + 1]
		var middle: Vector2 = Vector2(a.x, a.y).lerp(Vector2(b.x, b.y), 0.5)
		var along: Vector2 = Vector2(b.x - a.x, b.y - a.y).normalized()
		logs.append(_lay_log(body, middle, Vector2(-along.y, along.x), 0.72, 0.06))
	var loose: int = 0
	while loose < 55:
		var p: Vector2 = Swamp.AREA.position + Vector2(_rng.randf() * Swamp.AREA.size.x, _rng.randf() * Swamp.AREA.size.y)
		if not _open_spot(p, 8.0) or _rise(p) > 1.8:
			continue
		logs.append(_lay_log(body, p, Vector2.from_angle(_rng.randf() * TAU), _rng.randf_range(0.8, 1.4), 0.14))
		loose += 1
	_scatter("Troncos", trunk_mesh, logs, CELL, 260.0, false)


# Deita um tronco acompanhando o chão; "above" é o quanto o eixo fica acima do piso.
func _lay_log(body: StaticBody3D, p: Vector2, way: Vector2, size: float, above: float) -> Transform3D:
	var half: float = 3.0 * size
	var a := Vector3(p.x - way.x * half, 0, p.y - way.y * half)
	var b := Vector3(p.x + way.x * half, 0, p.y + way.y * half)
	a.y = ground_height(a.x, a.z)
	b.y = ground_height(b.x, b.z)
	var x: Vector3 = (b - a).normalized()
	var z: Vector3 = x.cross(Vector3.UP).normalized()
	var lay := Basis(x, z.cross(x), z)
	var center := Vector3(p.x, maxf((a.y + b.y) * 0.5, ground_height(p.x, p.y)) + above * size, p.y)
	var shape := CylinderShape3D.new()
	shape.radius = 0.3 * size
	shape.height = half * 2.0
	_solid(body, shape, Transform3D(lay * Basis(Vector3.BACK, PI * 0.5), center))
	return Transform3D(lay.scaled(Vector3.ONE * size), center)


# Pedras meio enterradas, com o casco convexo do modelo.
func _buried_rocks(art: Node) -> void:
	var body := StaticBody3D.new()
	body.name = "Pedras"
	add_child(body)
	for model: String in ROCKS:
		var mesh: Mesh = art.styled_mesh(model)
		if mesh == null:
			continue
		var hull: Shape3D = (art.raw_mesh(model) as Mesh).create_convex_shape(true, true)
		var box: AABB = mesh.get_aabb()
		var places: Array = []
		while places.size() < 40:
			var p: Vector2 = Swamp.AREA.position + Vector2(_rng.randf() * Swamp.AREA.size.x, _rng.randf() * Swamp.AREA.size.y)
			if not _open_spot(p, 7.0):
				continue
			var height: float = _rng.randf_range(0.8, 2.6)
			var size: float = height / maxf(box.size.y, 0.001)
			var origin := Vector3(p.x, ground_height(p.x, p.y) - box.position.y * size - height * 0.46, p.y)
			var place := Transform3D(Basis(Vector3.UP, _rng.randf_range(-PI, PI)).scaled(Vector3.ONE * size), origin)
			places.append(place)
			_solid(body, hull, place)
		_scatter(model, mesh, places, CELL, 320.0, true)


# Capim seco, juncos na beira d'água e arbustos de graveto: só desenho.
func _dry_growth() -> void:
	var tuft_tool: Dictionary = _tool()
	for blade in 9:
		var angle: float = TAU * blade / 9.0 + _rng.randf_range(-0.3, 0.3)
		var base := Vector3(cos(angle), 0, sin(angle)) * _rng.randf_range(0.03, 0.2)
		var tip: Vector3 = base * 3.2 + Vector3(0, _rng.randf_range(0.55, 1.0), 0)
		_limb(tuft_tool, [base, tip], [0.035, 0.004], 3, Color(0.3, 0.23, 0.1), Color(0.66, 0.53, 0.27), 1.0)
	var tuft: ArrayMesh = _commit_tool(tuft_tool)
	var reed_tool: Dictionary = _tool()
	for stalk in 7:
		var base := Vector3(_rng.randf_range(-0.3, 0.3), -0.2, _rng.randf_range(-0.3, 0.3))
		var tip: Vector3 = base + Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf_range(1.1, 1.7), _rng.randf_range(-0.12, 0.12))
		_limb(reed_tool, [base, tip], [0.022, 0.012], 3, Color(0.24, 0.24, 0.1), Color(0.55, 0.5, 0.22), 1.5)
		if stalk % 2 == 0:
			_limb(reed_tool, [tip, tip + Vector3(0, 0.24, 0)], [0.055, 0.045], 5, Color(0.28, 0.14, 0.06), Color(0.28, 0.14, 0.06), 1.0)
	var reed: ArrayMesh = _commit_tool(reed_tool)
	var bush_tool: Dictionary = _tool()
	for twig in 6:
		var angle: float = TAU * twig / 6.0
		_branch(bush_tool, Vector3(0, -0.1, 0), Vector3(cos(angle), 0.9, sin(angle)), _rng.randf_range(0.9, 1.5), 0.05, 1.4, 1)
	var bush: ArrayMesh = _commit_tool(bush_tool)
	var tufts: Array = []
	var reeds: Array = []
	var bushes: Array = []
	for i in 5200:
		var p: Vector2 = Swamp.AREA.position + Vector2(_rng.randf() * Swamp.AREA.size.x, _rng.randf() * Swamp.AREA.size.y)
		if not _open_spot(p, 4.5) or Swamp.pool_at(p) >= 0 or _rise(p) > 2.8:
			continue
		var place := Transform3D(Basis(Vector3.UP, _rng.randf_range(-PI, PI)).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.3)), Vector3(p.x, ground_height(p.x, p.y), p.y))
		if i % 12 == 0:
			bushes.append(place)
		else:
			tufts.append(place)
	for pool: Array in Swamp.POOLS:
		for i in int(maxf(pool[2], pool[3]) * 0.8):
			var p: Vector2 = Swamp.pool_rim(pool, _rng.randf() * TAU, _rng.randf_range(0.86, 1.18))
			if _open_spot(p, 5.0):
				reeds.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-PI, PI)).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.2)), Vector3(p.x, ground_height(p.x, p.y), p.y)))
	_scatter("CapimSeco", tuft, tufts, SMALL_CELL, 85.0, false)
	_scatter("Juncos", reed, reeds, SMALL_CELL, 150.0, false)
	_scatter("Gravetos", bush, bushes, SMALL_CELL, 130.0, false)


# Placas nas duas bocas, junto à estrada antiga, viradas para quem passa.
func _signs(old_ground: Callable) -> void:
	var holder := Node3D.new()
	holder.name = "Placas"
	add_child(holder)
	for p: Vector2 in [Vector2(-398, -96), Vector2(-340, 22)]:
		var y: float = old_ground.call(p.x, p.y)
		var board := Node3D.new()
		board.position = Vector3(p.x, y, p.y)
		# Frente voltada para leste (quem vem da estrada).
		board.rotation.y = PI * 0.5
		holder.add_child(board)
		var parts := Node3D.new()
		board.add_child(parts)
		for side: float in [-1.0, 1.0]:
			Parts.box(parts, Vector3(side * 1.9, 1.1, -0.06), Vector3(0.16, 2.8, 0.16), Color(0.28, 0.2, 0.12))
		Parts.box(parts, Vector3(0, 2.05, 0), Vector3(4.5, 1.15, 0.1), Color(0.36, 0.26, 0.14))
		Parts.box(parts, Vector3(0, 2.05, 0.02), Vector3(4.25, 0.92, 0.1), Color(0.17, 0.2, 0.1))
		Parts.bake(parts)
		var text := Label3D.new()
		text.text = "PÂNTANO DA SERRA"
		text.font_size = 96
		text.pixel_size = 0.0042
		text.modulate = Color(0.96, 0.86, 0.5)
		text.outline_modulate = Color(0.08, 0.07, 0.03)
		text.position = Vector3(0, 2.05, 0.09)
		text.visibility_range_end = 140.0
		board.add_child(text)
		warmup_nodes.append(text)
