extends RefCounted
## Variedade de espécies, composição e detalhes de margem da Serra (WP-03C), calculados na carga a partir
## do mundo pronto. Usa as mesmas convenções do gerador: células de 100 m, MultiMeshes agrupados,
## materiais compartilhados, visibilidade por distância e colisão apenas nas rochas maiores
## (os troncos recebem colisão no serra_trees.gd). Determinístico (semente fixa).
## Futuro: assar este resultado no serra_world.scn pelo gerador e remover o cálculo em tempo de carga.

const Drift := preload("res://scripts/serra_drift.gd")
const Swamp := preload("res://scripts/serra_swamp.gd")
const RepeaterSite := preload("res://scripts/serra_repeater_site.gd")
const YardSite := preload("res://scripts/serra_yard_site.gd")
const IntakeSite := preload("res://scripts/serra_intake_site.gd")
const STEP := 2.0
const HALF := 500.0
const GRID := 501
const SECTOR_CELLS := 100
const SECTOR_SIDE := 101
const CELL := 100.0
# Blocos pequenos: a Godot escolhe o LOD por MultiMesh, e com 250 m a câmera ficava quase sempre dentro
# deles, desenhando as árvores variadas no detalhe máximo.
const TREE_CELL := 100.0
# O alcance conta a partir do centro do bloco; com blocos menores, 490 m cortava árvores distantes que
# antes apareciam (540 m é o que melhor repete o conjunto visível com os blocos de 250 m).
const TREE_RANGE := 540.0
const SEED := 90311
const LAKE := Vector2(130, 8)
const RADII := Vector2(94, 152)
const OFICINA := Vector2(-300, 312)
const REPETIDOR := Vector2(-112, -310)
# Meia-largura nominal de cada guia (largura do gerador / 2).
const HALF_WIDTH := {"Circuito": 3.5, "Vale": 3.0, "Vau": 2.4, "Contorno": 3.0, "CortaSerra": 2.1}

# Troca parcial de espécies das árvores decorativas (as de contato físico não são tocadas).
const SWAPS := {
	"Pine_1": ["Pine_3", "Pine_2", "Pine_4"],
	"CommonTree_3": ["CommonTree_1", "CommonTree_4", "CommonTree_5"],
}
const SWAP_SHARE := 0.2

# n = instâncias esperadas por ponto de estrada (a cada 3 m) e por lado, com densidade 1;
# off = faixa lateral além da borda da estrada; h = altura final em metros; clear = folga mínima da estrada;
# fb = viés pela mata (positivo prefere mata, negativo evita); range = alcance visual;
# patchy = nasce em moitas separadas por vazios, em vez de espalhada por igual.
const SPECS := [
	{"models": ["Grass_Common_Tall"], "n": 1.5, "off": Vector2(0.2, 4.5), "h": Vector2(0.5, 1.0), "patchy": true, "clear": 0.2, "fb": -0.5, "range": 85.0},
	{"models": ["Grass_Wispy_Short"], "n": 1.2, "off": Vector2(0.2, 6.5), "h": Vector2(0.35, 0.7), "patchy": true, "clear": 0.2, "fb": -0.3, "range": 85.0},
	{"models": ["Grass_Wispy_Tall"], "n": 0.5, "off": Vector2(1.2, 7.5), "h": Vector2(0.6, 1.1), "patchy": true, "clear": 0.8, "fb": -0.3, "range": 85.0},
	{"models": ["Clover_1"], "n": 0.9, "off": Vector2(0.3, 3.5), "h": Vector2(0.12, 0.22), "patchy": true, "clear": 0.0, "range": 55.0},
	{"models": ["Fern_1"], "n": 0.55, "off": Vector2(1.5, 12.0), "h": Vector2(0.4, 0.8), "patchy": true, "clear": 1.0, "fb": 1.2, "range": 100.0},
	{"models": ["Plant_1"], "n": 0.35, "off": Vector2(1.2, 9.0), "h": Vector2(0.45, 0.85), "patchy": true, "clear": 1.0, "fb": 1.0, "range": 90.0},
	{"models": ["Bush_Common"], "n": 0.15, "off": Vector2(2.4, 12.0), "h": Vector2(0.9, 1.7), "patchy": true, "clear": 2.2, "range": 140.0, "shadow": true},
	{"models": ["Bush_Common_Flowers"], "n": 0.05, "off": Vector2(2.4, 10.0), "h": Vector2(0.8, 1.3), "clear": 2.2, "range": 140.0},
	{"models": ["Flower_3_Group", "Flower_4_Group"], "n": 0.07, "cluster": Vector2i(4, 8), "radius": 1.5, "off": Vector2(1.2, 6.0), "h": Vector2(0.45, 0.8), "clear": 0.8, "range": 70.0},
	{"models": ["Mushroom_Common", "Mushroom_Laetiporus"], "n": 0.06, "cluster": Vector2i(2, 4), "radius": 0.7, "off": Vector2(1.8, 9.0), "h": Vector2(0.16, 0.32), "clear": 1.4, "fb": 1.5, "range": 55.0},
	{"models": ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"], "n": 0.8, "off": Vector2(0.4, 5.5), "h": Vector2(0.15, 0.5), "clear": 0.3, "sink": 0.08, "range": 70.0},
]
# Grupos de rochas maiores com colisão simples (o casco convexo do modelo), longe do leito da estrada.
const ROCK_MODELS := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const ROCK_GROUP_CHANCE := 0.012
const ROCK_GROUP_CLEAR := 4.0

# Composição intencional do corredor oficina–mata–serra (WP-03C.1), em coordenadas X/Z do mundo.
# Clareiras (x, z, raio): árvores decorativas retiradas para abrir vistas; as de contato junto à
# estrada ficam.
const CLEARINGS := [Vector3(-345, 45, 19), Vector3(-303, -205, 16), Vector3(-262, 318, 17)]
# Marcos de referência: [ponto, copas douradas, pinheiros altos, rochas grandes].
const LANDMARKS := [
	[Vector2(-350, 224), 4, 0, 0], # entrada da mata oeste
	[Vector2(-322, 108), 6, 0, 2], # bifurcação do vale
	[Vector2(-336, -180), 0, 3, 5], # pedras no pé do atalho
	[Vector2(-250, -262), 0, 2, 5], # topo do atalho
	[Vector2(-290, -306), 4, 0, 2], # cotovelo da serra
]
# Sufixo reconhecido pelo serra_art.gd: a mesma árvore com a copa sempre outonal.
const GOLD := "_ouro"

# Composições nas áreas que estavam vazias (WP-03C.2): [centro, tipo, raio em metros]. São pontos
# escolhidos, com campo aberto entre eles; não é uma distribuição uniforme.
enum Grove { COPSE, SHRUBS, ROCKS, PINES }
const GROVES := [
	# margens da estrada sul, da oficina ao pátio industrial
	[Vector2(-190, 385), Grove.COPSE, 20.0], [Vector2(-115, 302), Grove.SHRUBS, 18.0], [Vector2(-18, 348), Grove.COPSE, 24.0],
	[Vector2(58, 214), Grove.ROCKS, 12.0], [Vector2(122, 292), Grove.COPSE, 20.0], [Vector2(208, 188), Grove.SHRUBS, 16.0],
	[Vector2(298, 270), Grove.COPSE, 22.0], [Vector2(372, 150), Grove.ROCKS, 14.0],
	# campo sul
	[Vector2(-300, 440), Grove.COPSE, 25.0], [Vector2(-62, 432), Grove.COPSE, 30.0], [Vector2(84, 392), Grove.ROCKS, 16.0],
	[Vector2(222, 398), Grove.COPSE, 28.0], [Vector2(346, 372), Grove.SHRUBS, 20.0], [Vector2(432, 436), Grove.COPSE, 22.0],
	[Vector2(-440, 362), Grove.COPSE, 25.0], [Vector2(-392, 448), Grove.SHRUBS, 20.0],
	# borda leste
	[Vector2(430, 38), Grove.COPSE, 24.0], [Vector2(424, -64), Grove.ROCKS, 14.0], [Vector2(402, 196), Grove.SHRUBS, 18.0],
	[Vector2(446, 282), Grove.COPSE, 20.0],
	# vale central, mantendo a vista para a represa
	[Vector2(-150, -42), Grove.COPSE, 18.0], [Vector2(-92, 62), Grove.ROCKS, 14.0], [Vector2(-62, -92), Grove.SHRUBS, 20.0],
	[Vector2(-22, 188), Grove.SHRUBS, 18.0], [Vector2(-118, 205), Grove.COPSE, 16.0],
	# serra norte
	[Vector2(-30, -424), Grove.PINES, 30.0], [Vector2(168, -392), Grove.PINES, 26.0], [Vector2(-382, -424), Grove.PINES, 25.0],
	[Vector2(332, -330), Grove.ROCKS, 18.0], [Vector2(422, -262), Grove.PINES, 22.0],
]

var art
var world: Node3D
## Áreas das instalações (X/Z do mundo). O filtro age só na hora de gravar cada peça, depois de
## consumir os sorteios: o resto da composição fica exatamente como antes.
var keep_out: Array[Rect2] = []
var rng := RandomNumberGenerator.new()
var heights := PackedFloat32Array()
var road_cells: Dictionary = {}
var routes: Dictionary = {}
var corridor_end: int = 0
var ready_ok: bool = false
var decor: Node3D
var batches: Dictionary = {}
var rock_batches: Dictionary = {}
var hulls: Dictionary = {}
var patches := FastNoiseLite.new()


func _setup(p_art, p_world: Node3D) -> void:
	if ready_ok:
		return
	art = p_art
	world = p_world
	rng.seed = SEED
	patches.seed = SEED
	patches.frequency = 0.055
	if not _load_heights():
		push_warning("SerraDressing: setores do terreno não encontrados; detalhamento desligado.")
		return
	_index_routes()
	decor = Node3D.new()
	decor.name = "Dressing"
	world.add_child(decor)
	ready_ok = true


func _load_heights() -> bool:
	heights.resize(GRID * GRID)
	for sz in 5:
		for sx in 5:
			var body := world.get_node_or_null("Sector_%d_%d" % [sx, sz])
			if body == null:
				return false
			var visual := body.get_node_or_null("Ground") as MeshInstance3D
			if visual == null:
				return false
			var mesh := visual.mesh as ArrayMesh
			if mesh == null:
				return false
			var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			if vertices.size() != SECTOR_SIDE * SECTOR_SIDE:
				return false
			for z in SECTOR_SIDE:
				for x in SECTOR_SIDE:
					heights[(sz * SECTOR_CELLS + z) * GRID + sx * SECTOR_CELLS + x] = vertices[z * SECTOR_SIDE + x].y
	return true


func _index_routes() -> void:
	for label: String in HALF_WIDTH:
		var path := world.get_node_or_null("Routes/" + label) as Path3D
		if path == null or path.curve == null:
			continue
		routes[label] = path
		for i in path.curve.point_count:
			var q: Vector3 = path.global_transform * path.curve.get_point_position(i)
			var key := Vector2i(floori(q.x / 8.0), floori(q.z / 8.0))
			if not road_cells.has(key):
				road_cells[key] = []
			road_cells[key].append(Vector3(q.x, q.z, HALF_WIDTH[label]))
	# O corredor oficina–mata–serra vai da oficina ao repetidor: ponto do circuito mais próximo dele.
	var circuit := routes.get("Circuito") as Path3D
	if circuit != null:
		var best: float = 1.0e9
		for i in circuit.curve.point_count:
			var q: Vector3 = circuit.curve.get_point_position(i)
			var d: float = Vector2(q.x, q.z).distance_to(REPETIDOR)
			if d < best:
				best = d
				corridor_end = i


# Altura do piso: mesma interpolação por triângulo do gerador.
func ground(p: Vector2) -> float:
	var g: Vector2 = ((p + Vector2.ONE * HALF) / STEP).clampf(0.0, GRID - 1.001)
	var cell := Vector2i(g.floor())
	var k: int = cell.y * GRID + cell.x
	var uv: Vector2 = g - Vector2(cell)
	if uv.x + uv.y <= 1.0:
		return heights[k] + uv.x * (heights[k + 1] - heights[k]) + uv.y * (heights[k + GRID] - heights[k])
	return heights[k + GRID + 1] + (1.0 - uv.x) * (heights[k + GRID] - heights[k + GRID + 1]) + (1.0 - uv.y) * (heights[k + 1] - heights[k + GRID + 1])


# Cota usada nas decisões (encosta demais para plantar?). No recorte do complexo de drift vale a de antes
# da obra: os sorteios consomem os mesmos números e o resto do mapa não muda.
func _before(p: Vector2) -> float:
	var base: float = Drift.base_height(p)
	return ground(p) if base == INF else base


func lake_radius(p: Vector2) -> float:
	var uv: Vector2 = (p - LAKE) / RADII
	return maxf(uv.length(), maxf(uv.dot(Vector2(-0.82, -0.57)) / 0.77, uv.dot(Vector2(0.82, -0.58)) / 0.85))


func forest(p: Vector2) -> float:
	var west: float = absf(p.x + 310.0 - 44.0 * sin(p.y / 74.0))
	var woods: float = (1.0 - smoothstep(55.0, 168.0, west)) * (1.0 - smoothstep(205.0, 355.0, absf(p.y - 23.0)))
	var north: float = (1.0 - smoothstep(35.0, 98.0, absf(p.y + 206.0 - 31.0 * sin(p.x / 77.0)))) * (1.0 - smoothstep(200.0, 390.0, absf(p.x)))
	var shore: float = (1.0 - smoothstep(27.0, 85.0, absf(p.x - 249.0 - 14.0 * sin(p.y / 46.0)))) * (1.0 - smoothstep(122.0, 224.0, absf(p.y)))
	return maxf(woods, maxf(north, shore)) * (0.65 + 0.35 * sin(p.x / 39.0 + p.y / 52.0) * cos(p.y / 61.0))


func clearance(p: Vector2) -> float:
	var best: float = 1000.0
	var kx: int = floori(p.x / 8.0)
	var kz: int = floori(p.y / 8.0)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var list: Array = road_cells.get(Vector2i(kx + dx, kz + dz), [])
			for item: Vector3 in list:
				best = minf(best, Vector2(item.x, item.y).distance_to(p) - item.z)
	return best


func _usable(p: Vector2, min_clear: float) -> bool:
	if absf(p.x) > 490.0 or absf(p.y) > 490.0:
		return false
	# Pátio da oficina: a composição própria ocupa essa área.
	var d: Vector2 = (p - OFICINA).abs()
	if d.x < 22.0 and d.y < 18.0:
		return false
	if lake_radius(p) < 1.08:
		return false
	if clearance(p) < min_clear:
		return false
	# Evita encostas íngremes para plantas pequenas.
	var rise: float = absf(_before(p + Vector2(1.5, 0.0)) - _before(p - Vector2(1.5, 0.0))) + absf(_before(p + Vector2(0.0, 1.5)) - _before(p - Vector2(0.0, 1.5)))
	return rise < 2.4


func _density(label: String, index: int, count: int) -> float:
	if label != "Circuito":
		return 0.3
	if index <= corridor_end or index >= count - 40:
		return 1.0
	return lerpf(1.0, 0.3, clampf(float(index - corridor_end) / 50.0, 0.0, 1.0))


func _cell_of(p: Vector2, size: float) -> Vector2i:
	return Vector2i(floori((p.x + HALF) / size), floori((p.y + HALF) / size))


# "margin" é o espaço que a própria planta ou rocha ocupa em volta do ponto.
func _blocked(p: Vector2, margin: float = 0.0) -> bool:
	for area: Rect2 in keep_out:
		if area.grow(margin).has_point(p):
			return true
	return Drift.reserved(p, margin) or Swamp.reserved(p, margin) or RepeaterSite.reserved(p, margin) or YardSite.reserved(p, margin) or IntakeSite.reserved(p, margin)


func _push(model: String, p: Vector2, height: float, sink: float, yaw: float) -> void:
	var mesh: Mesh = art.styled_mesh(model)
	if mesh == null or _blocked(p):
		return
	var box: AABB = mesh.get_aabb()
	var s: float = height / maxf(box.size.y, 0.001)
	var y: float = ground(p) - box.position.y * s - sink
	var transform := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(p.x, y, p.y))
	var cell: Vector2i = _cell_of(p, CELL)
	if not batches.has(cell):
		batches[cell] = {}
	if not batches[cell].has(model):
		batches[cell][model] = []
	batches[cell][model].append(transform)


## Árvores decorativas: parte das instâncias troca de espécie, mantendo posição e altura; as das
## clareiras saem e os marcos ganham árvores próprias.
func replace_trees(p_art, p_world: Node3D) -> void:
	_setup(p_art, p_world)
	if not ready_ok:
		return
	var forest_root := world.get_node_or_null("Forest")
	if forest_root == null:
		return
	var tree_batches: Dictionary = {}
	for cell: Node in forest_root.get_children():
		for child: Node in cell.get_children():
			var multi := child as MultiMeshInstance3D
			var model: String = String(child.name)
			if multi != null and multi.multimesh != null and not SWAPS.has(model):
				_clear_site(cell as Node3D, multi)
			if multi == null or multi.multimesh == null or not SWAPS.has(model):
				continue
			# Cópia própria: ocultar instâncias no recurso em cache encolheria a mata ao recarregar a cena.
			multi.multimesh = multi.multimesh.duplicate() as MultiMesh
			# O serra_trees.gd lê esta marca: no mesmo quadro, o MultiMesh ainda devolve a
			# transformação antiga das instâncias que acabaram de ser ocultas.
			var swapped_out: Dictionary = {}
			multi.set_meta("swapped_out", swapped_out)
			var old_box: AABB = multi.multimesh.mesh.get_aabb()
			var options: Array = SWAPS[model]
			for i in multi.multimesh.instance_count:
				var local_t: Transform3D = multi.multimesh.get_instance_transform(i)
				var world_t: Transform3D = multi.global_transform * local_t
				if _in_clearing(Vector2(world_t.origin.x, world_t.origin.z)):
					_hide(multi, i, swapped_out)
					continue
				var option: int = int(rng.randf() / SWAP_SHARE)
				if option >= options.size():
					# Árvore em área ocupada (drift, pântano, repetidor, pátio ou captação): some, depois do mesmo sorteio.
					var spot := Vector2(world_t.origin.x, world_t.origin.z)
					if Drift.reserved(spot, 1.0) or Swamp.reserved(spot, 1.0) or RepeaterSite.reserved(spot, 1.0) or YardSite.reserved(spot, 1.0) or IntakeSite.reserved(spot, 1.0):
						_hide(multi, i, swapped_out)
					continue
				var old_scale: float = world_t.basis.x.length()
				var ground_y: float = world_t.origin.y + old_box.position.y * old_scale + 0.20
				var new_model: String = options[option]
				var new_mesh: Mesh = art.styled_mesh(new_model)
				if new_mesh == null:
					continue
				var new_box: AABB = new_mesh.get_aabb()
				var s: float = old_box.size.y * old_scale * rng.randf_range(0.9, 1.15) / maxf(new_box.size.y, 0.001)
				var origin := Vector3(world_t.origin.x, ground_y - new_box.position.y * s - 0.20, world_t.origin.z)
				_add_tree(tree_batches, new_model, Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), origin))
				_hide(multi, i, swapped_out)
	_landmark_trees(tree_batches)
	_grove_trees(tree_batches)
	var trees := Node3D.new()
	trees.name = "TreeVariety"
	decor.add_child(trees)
	for key: Vector2i in tree_batches:
		var origin := Vector3(key.x * TREE_CELL - HALF + TREE_CELL * 0.5, 0.0, key.y * TREE_CELL - HALF + TREE_CELL * 0.5)
		var region := Node3D.new()
		region.position = origin
		region.name = "Cell_%d_%d" % [key.x, key.y]
		trees.add_child(region)
		for model: String in tree_batches[key]:
			_commit(region, model, origin, tree_batches[key][model], TREE_RANGE, true)


## Capim, samambaias, flores, cogumelos, arbustos e pedriscos nas margens; rochas maiores com colisão.
func dress_roads(p_art, p_world: Node3D) -> void:
	_setup(p_art, p_world)
	if not ready_ok:
		return
	for label: String in routes:
		var path: Path3D = routes[label]
		var curve: Curve3D = path.curve
		var count: int = curve.point_count
		var half: float = HALF_WIDTH[label]
		for i in count:
			var q: Vector3 = path.global_transform * curve.get_point_position(i)
			var before: Vector3 = path.global_transform * curve.get_point_position(maxi(i - 1, 0))
			var after: Vector3 = path.global_transform * curve.get_point_position(mini(i + 1, count - 1))
			var tangent := Vector2(after.x - before.x, after.z - before.z)
			if tangent.length_squared() < 0.0001:
				continue
			tangent = tangent.normalized()
			var normal := Vector2(-tangent.y, tangent.x)
			var density: float = _density(label, i, count)
			for side: float in [-1.0, 1.0]:
				for spec_index in SPECS.size():
					_dress_spec(spec_index, Vector2(q.x, q.z), tangent, normal * side, half, density)
				_rock_group(Vector2(q.x, q.z), tangent, normal * side, half, density)
	_yard_border()
	_clearing_fill()
	_landmark_rocks()
	_grove_cover()
	var plants := Node3D.new()
	plants.name = "RoadsideDetail"
	decor.add_child(plants)
	var cells: Array = batches.keys()
	for cell: Vector2i in rock_batches:
		if not cells.has(cell):
			cells.append(cell)
	for cell: Vector2i in cells:
		var origin := Vector3(cell.x * CELL - HALF + CELL * 0.5, 0.0, cell.y * CELL - HALF + CELL * 0.5)
		var region := Node3D.new()
		region.position = origin
		region.name = "Cell_%d_%d" % [cell.x, cell.y]
		plants.add_child(region)
		var cell_batches: Dictionary = batches.get(cell, {})
		for model: String in cell_batches:
			var spec_range: float = _range_of(model)
			_commit(region, model, origin, cell_batches[model], spec_range, model.begins_with("Bush"))
		if rock_batches.has(cell):
			_commit_rocks(region, origin, rock_batches[cell])


func _range_of(model: String) -> float:
	for spec: Dictionary in SPECS:
		if (spec["models"] as Array).has(model):
			return spec["range"]
	return 90.0


func _dress_spec(spec_index: int, center: Vector2, tangent: Vector2, normal: Vector2, half: float, density: float) -> void:
	var spec: Dictionary = SPECS[spec_index]
	var off: Vector2 = spec["off"]
	var expected: float = float(spec["n"]) * density
	if spec.has("patchy"):
		# Cada espécie lê o ruído num deslocamento próprio: as moitas não se sobrepõem todas.
		var probe: Vector2 = center + normal * (half + (off.x + off.y) * 0.5) + Vector2.ONE * (spec_index * 37.0)
		expected *= clampf(1.0 + patches.get_noise_2dv(probe) * 2.6, 0.0, 2.3)
	var amount: int = int(expected)
	if rng.randf() < expected - float(amount):
		amount += 1
	var models: Array = spec["models"]
	var heights_range: Vector2 = spec["h"]
	var forest_bias: float = spec.get("fb", 0.0)
	for _k in amount:
		var p: Vector2 = center + normal * (half + rng.randf_range(off.x, off.y)) + tangent * rng.randf_range(-1.5, 1.5)
		if forest_bias != 0.0 and rng.randf() > clampf(1.0 + forest_bias * (forest(p) - 0.35), 0.0, 1.0):
			continue
		if not _usable(p, float(spec["clear"])):
			continue
		if spec.has("cluster"):
			var span: Vector2i = spec["cluster"]
			var radius: float = spec["radius"]
			var model: String = models[rng.randi() % models.size()]
			for _j in rng.randi_range(span.x, span.y):
				var q: Vector2 = p + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.0, radius)
				if clearance(q) >= float(spec["clear"]):
					_push(model, q, rng.randf_range(heights_range.x, heights_range.y), 0.03, rng.randf_range(-PI, PI))
		else:
			_push(models[rng.randi() % models.size()], p, rng.randf_range(heights_range.x, heights_range.y), spec.get("sink", 0.03), rng.randf_range(-PI, PI))


func _rock_group(center: Vector2, tangent: Vector2, normal: Vector2, half: float, density: float) -> void:
	if rng.randf() > ROCK_GROUP_CHANCE * density:
		return
	var anchor: Vector2 = center + normal * (half + rng.randf_range(4.5, 11.0)) + tangent * rng.randf_range(-1.5, 1.5)
	if not _usable(anchor, ROCK_GROUP_CLEAR):
		return
	for _j in rng.randi_range(2, 4):
		var p: Vector2 = anchor + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.0, 2.2)
		if clearance(p) < ROCK_GROUP_CLEAR:
			continue
		_push_rock(p, rng.randf_range(0.9, 2.6))


func _push_rock(p: Vector2, height: float) -> void:
	var model: String = ROCK_MODELS[rng.randi() % ROCK_MODELS.size()]
	var mesh: Mesh = art.styled_mesh(model)
	if mesh == null:
		return
	var box: AABB = mesh.get_aabb()
	var s: float = height / maxf(box.size.y, 0.001)
	var y: float = ground(p) - box.position.y * s - height * 0.38
	var transform := Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), Vector3(p.x, y, p.y))
	if _blocked(p, height * 0.8):
		return
	var cell: Vector2i = _cell_of(p, CELL)
	if not rock_batches.has(cell):
		rock_batches[cell] = {}
	if not rock_batches[cell].has(model):
		rock_batches[cell][model] = []
	rock_batches[cell][model].append(transform)


func _in_clearing(p: Vector2) -> bool:
	for clearing: Vector3 in CLEARINGS:
		if p.distance_to(Vector2(clearing.x, clearing.y)) < clearing.z:
			return true
	return false


# Capim, moitas e pedras da mata que cairiam nos platôs do repetidor, do pátio e da captação, com a colisão delas.
func _clear_site(region: Node3D, multi: MultiMeshInstance3D) -> void:
	var corner := Vector2(region.global_position.x, region.global_position.z)
	if String(multi.name).ends_with("_Contact") or minf(minf(corner.distance_to(RepeaterSite.CENTER), corner.distance_to(YardSite.CENTER)), corner.distance_to(IntakeSite.CENTER)) > 300.0:
		return
	var doomed: PackedInt32Array = []
	for i in multi.multimesh.instance_count:
		var at: Vector3 = multi.global_transform * multi.multimesh.get_instance_transform(i).origin
		var spot := Vector2(at.x, at.z)
		if RepeaterSite.reserved(spot, 3.0) or YardSite.reserved(spot, 3.0) or IntakeSite.reserved(spot, 3.0):
			doomed.append(i)
	if doomed.is_empty():
		return
	multi.multimesh = multi.multimesh.duplicate() as MultiMesh
	for i: int in doomed:
		_hide(multi, i, {})
		var stone := region.get_node_or_null("SolidRocks/Rock_%d" % i) as CollisionShape3D
		if stone != null and String(multi.name).begins_with("Rock"):
			stone.disabled = true


# A instância original some (escala nula), como no abate das árvores interativas.
func _hide(multi: MultiMeshInstance3D, index: int, swapped_out: Dictionary) -> void:
	var local_t: Transform3D = multi.multimesh.get_instance_transform(index)
	local_t.basis = local_t.basis.scaled(Vector3.ONE * 0.0001)
	multi.multimesh.set_instance_transform(index, local_t)
	swapped_out[index] = true


func _add_tree(tree_batches: Dictionary, model: String, transform: Transform3D) -> void:
	if _blocked(Vector2(transform.origin.x, transform.origin.z), 2.0):
		return
	var key: Vector2i = _cell_of(Vector2(transform.origin.x, transform.origin.z), TREE_CELL)
	if not tree_batches.has(key):
		tree_batches[key] = {}
	if not tree_batches[key].has(model):
		tree_batches[key][model] = []
	tree_batches[key][model].append(transform)


# Pontos ao redor de um marco, longe da estrada e afastados entre si.
func _spots(anchor: Vector2, count: int, min_clear: float, spacing: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	for _attempt in count * 40:
		if found.size() >= count:
			break
		var p: Vector2 = anchor + Vector2.from_angle(rng.randf_range(0.0, TAU)) * sqrt(rng.randf()) * 17.0
		if clearance(p) < min_clear or lake_radius(p) < 1.1:
			continue
		var apart: bool = true
		for q in found:
			apart = apart and p.distance_to(q) >= spacing
		if apart:
			found.append(p)
	return found


func _landmark_trees(tree_batches: Dictionary) -> void:
	for mark: Array in LANDMARKS:
		var golds: int = mark[1]
		var spots: PackedVector2Array = _spots(mark[0], golds + int(mark[2]), 4.8, 4.2)
		for i in spots.size():
			var gold: bool = i < golds
			var model: String = ["CommonTree_1", "CommonTree_4", "CommonTree_5"][i % 3] + GOLD if gold else ["Pine_2", "Pine_4"][i % 2]
			var mesh: Mesh = art.styled_mesh(model)
			if mesh == null:
				continue
			var box: AABB = mesh.get_aabb()
			var height: float = rng.randf_range(7.5, 10.5) if gold else rng.randf_range(13.0, 17.0)
			var s: float = height / maxf(box.size.y, 0.001)
			var origin := Vector3(spots[i].x, ground(spots[i]) - box.position.y * s - 0.2, spots[i].y)
			_add_tree(tree_batches, model, Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), origin))


func _landmark_rocks() -> void:
	for mark: Array in LANDMARKS:
		var spots: PackedVector2Array = _spots(mark[0], mark[3], 4.8, 3.0)
		for i in spots.size():
			# A primeira é a maior: silhueta reconhecível de longe.
			_push_rock(spots[i], rng.randf_range(4.0, 5.0) if i == 0 else rng.randf_range(1.6, 3.0))


# Moita de uma espécie em volta de um ponto.
func _clump(model: String, center: Vector2, count: int, radius: float, height: Vector2) -> void:
	for _j in count:
		var p: Vector2 = center + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.0, radius)
		if clearance(p) >= 0.8:
			_push(model, p, rng.randf_range(height.x, height.y), 0.03, rng.randf_range(-PI, PI))


# Transição entre o pátio da oficina e o campo: moitas num anel irregular, fora do piso de manobra.
func _yard_border() -> void:
	for i in 70:
		var angle: float = TAU * i / 70.0 + rng.randf_range(-0.05, 0.05)
		var p: Vector2 = OFICINA + Vector2(cos(angle) * 23.0, sin(angle) * 19.0) * rng.randf_range(1.0, 1.4)
		var d: Vector2 = (p - OFICINA).abs()
		if (d.x < 20.5 and d.y < 16.5) or clearance(p) < 1.6:
			continue
		var kind: float = rng.randf()
		if kind < 0.45:
			_clump("Grass_Common_Tall", p, rng.randi_range(4, 8), 1.8, Vector2(0.5, 1.0))
		elif kind < 0.65:
			_clump("Bush_Common", p, rng.randi_range(1, 3), 1.6, Vector2(0.9, 1.7))
		elif kind < 0.8:
			_clump("Fern_1", p, rng.randi_range(3, 5), 1.4, Vector2(0.5, 0.9))
		elif kind < 0.9:
			_clump("Flower_4_Group", p, rng.randi_range(3, 6), 1.3, Vector2(0.45, 0.75))
		else:
			_clump("Rock_Medium_1", p, rng.randi_range(2, 4), 1.2, Vector2(0.25, 0.8))


func _clearing_fill() -> void:
	for clearing: Vector3 in CLEARINGS:
		for i in int(clearing.z * 2.6):
			var p: Vector2 = Vector2(clearing.x, clearing.y) + Vector2.from_angle(rng.randf_range(0.0, TAU)) * sqrt(rng.randf()) * clearing.z
			if not _usable(p, 1.0):
				continue
			var kind: float = rng.randf()
			if kind < 0.6:
				_clump("Grass_Wispy_Tall", p, rng.randi_range(4, 7), 1.7, Vector2(0.55, 1.0))
			elif kind < 0.85:
				_clump("Flower_3_Group" if i % 2 == 0 else "Flower_4_Group", p, rng.randi_range(3, 6), 1.4, Vector2(0.45, 0.75))
			else:
				_clump("Fern_1", p, rng.randi_range(2, 4), 1.2, Vector2(0.4, 0.8))


# Ponto aleatório de uma composição que respeita estrada, água, borda e encosta; INF se não houver.
func _grove_spot(center: Vector2, radius: float, min_clear: float, max_rise: float) -> Vector2:
	for _attempt in 8:
		var p: Vector2 = center + Vector2.from_angle(rng.randf_range(0.0, TAU)) * sqrt(rng.randf()) * radius
		if absf(p.x) > 476.0 or absf(p.y) > 476.0 or lake_radius(p) < 1.15 or clearance(p) < min_clear:
			continue
		var rise: float = absf(_before(p + Vector2(2.0, 0.0)) - _before(p - Vector2(2.0, 0.0))) + absf(_before(p + Vector2(0.0, 2.0)) - _before(p - Vector2(0.0, 2.0)))
		if rise <= max_rise:
			return p
	return Vector2.INF


func _grove_trees(tree_batches: Dictionary) -> void:
	for index in GROVES.size():
		var grove: Array = GROVES[index]
		var kind: Grove = grove[1]
		var radius: float = grove[2]
		# Duas espécies por composição, alternadas entre elas: cada espécie a mais numa célula é
		# mais uma chamada de desenho.
		var broad: String = "CommonTree_1" if index % 2 == 0 else "CommonTree_4"
		var pine: String = "Pine_2" if index % 3 == 0 else "Pine_4"
		var wanted: int = [roundi(radius * 0.5), 2, 2, roundi(radius * 0.45)][kind]
		var placed := PackedVector2Array()
		for _i in wanted * 2:
			if placed.size() >= wanted:
				break
			var p: Vector2 = _grove_spot(grove[0], radius, 8.0, 3.2)
			if p == Vector2.INF:
				continue
			var apart: bool = true
			for q in placed:
				apart = apart and p.distance_to(q) >= 5.0
			if not apart:
				continue
			placed.append(p)
			# Maciços misturam espécies; os do norte são só pinheiros menores.
			var model: String = pine
			if kind != Grove.PINES and rng.randf() < 0.62:
				model = broad
				# Algumas composições têm copas douradas.
				if index % 5 == 2 and placed.size() % 2 == 0:
					model += GOLD
			var mesh: Mesh = art.styled_mesh(model)
			if mesh == null:
				continue
			var box: AABB = mesh.get_aabb()
			var height: float = rng.randf_range(7.0, 11.0) if kind == Grove.PINES else rng.randf_range(7.5, 14.0)
			var s: float = height / maxf(box.size.y, 0.001)
			var origin := Vector3(p.x, ground(p) - box.position.y * s - 0.2, p.y)
			_add_tree(tree_batches, model, Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), origin))


# Sub-bosque, moitas, flores e rochas de cada composição.
func _grove_cover() -> void:
	for grove: Array in GROVES:
		var center: Vector2 = grove[0]
		var kind: Grove = grove[1]
		var radius: float = grove[2]
		var rocks: int = [2, 1, 6, 3][kind]
		var anchor: Vector2 = center
		for i in rocks:
			# Afloramentos se juntam em volta da primeira pedra, que é a maior.
			var p: Vector2 = _grove_spot(center if i == 0 else anchor, radius * (0.8 if i == 0 else 0.35), 5.5, 3.5)
			if p == Vector2.INF:
				continue
			if i == 0:
				anchor = p
			var height: float = rng.randf_range(0.9, 2.0)
			if kind == Grove.ROCKS:
				height = rng.randf_range(3.0, 4.6) if i == 0 else rng.randf_range(1.2, 2.6)
			_push_rock(p, height)
		var clumps: Array = [
			# [modelo, moitas, plantas por moita, altura]
			[["Bush_Common", 5, 2, Vector2(0.9, 1.7)], ["Fern_1", 6, 4, Vector2(0.5, 0.9)], ["Grass_Common_Tall", 8, 6, Vector2(0.5, 1.0)]],
			[["Bush_Common", 9, 3, Vector2(0.8, 1.9)], ["Bush_Common_Flowers", 3, 2, Vector2(0.8, 1.4)], ["Grass_Wispy_Tall", 12, 6, Vector2(0.6, 1.1)], ["Flower_4_Group", 4, 5, Vector2(0.45, 0.75)]],
			[["Grass_Wispy_Tall", 8, 5, Vector2(0.5, 1.0)], ["Bush_Common", 3, 2, Vector2(0.8, 1.4)]],
			[["Fern_1", 6, 4, Vector2(0.4, 0.8)], ["Grass_Common_Tall", 6, 5, Vector2(0.4, 0.8)]],
		][kind]
		for entry: Array in clumps:
			for _i in int(entry[1]):
				var p: Vector2 = _grove_spot(center, radius * 1.15, 1.5, 3.0)
				if p != Vector2.INF:
					_clump(entry[0], p, int(entry[2]), 2.0, entry[3])


func _commit(region: Node3D, model: String, origin: Vector3, transforms: Array, range_end: float, shadows: bool, label: String = "") -> void:
	var mesh: Mesh = art.styled_mesh(model)
	if mesh == null or transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	var local: Array[Transform3D] = []
	for i in transforms.size():
		var t: Transform3D = transforms[i]
		t.origin -= origin
		multi.set_instance_transform(i, t)
		local.append(t)
	var visual := MultiMeshInstance3D.new()
	# O serra_trees.gd lê as poses daqui: o recurso é novo (não precisa de cópia) e, sem janela,
	# o MultiMesh criado em execução não as devolve.
	visual.set_meta("instances", local)
	visual.name = label if not label.is_empty() else model
	visual.multimesh = multi
	visual.visibility_range_end = range_end
	visual.visibility_range_end_margin = 10.0
	if not shadows:
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	region.add_child(visual)


# Rochas maiores: visual em MultiMesh e um corpo estático com o casco convexo de cada rocha.
func _commit_rocks(region: Node3D, origin: Vector3, by_model: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "SolidRocks"
	region.add_child(body)
	for model: String in by_model:
		# Rochas de até 5 m somem na bruma muito antes de 380 m.
		_commit(region, model, origin, by_model[model], 380.0, true, "Solid_" + model)
		if not hulls.has(model):
			hulls[model] = (art.raw_mesh(model) as Mesh).create_convex_shape(true, true)
		for transform: Transform3D in by_model[model]:
			var shape := CollisionShape3D.new()
			shape.shape = hulls[model]
			var local: Transform3D = transform
			local.origin -= origin
			shape.transform = local
			body.add_child(shape)
