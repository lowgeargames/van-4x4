extends Node
## Troncos sólidos e quebráveis para toda a mata adulta da Serra (WP-03C.1).
## O mundo pronto traz contato físico só nas árvores junto às estradas. Aqui as demais, inclusive as
## espécies trocadas pelo ArtLayer, entram no mesmo NatureInteractions, com um corpo estático e um
## sensor por célula. Os troncos são estáticos e baratos; os sensores custam a cada passo, então só
## os vizinhos da van ficam na física. Precisa ficar depois do ArtLayer na árvore de nós.

@export var world_path: NodePath = ^"../World"
@export var van_path: NodePath = ^"../VanPrototype"

# Células pequenas: derrubar uma árvore só reconstrói o composto da própria célula.
const CELL: float = 50.0
# Frações da altura do modelo onde o tronco é medido (altura do para-choque e um pouco acima).
const LOW_SLICE: float = 0.08
const HIGH_SLICE: float = 0.22
const CAPSULE_SHARE: float = 0.38
const CONTACT_MARGIN: float = 0.09
const MIN_RADIUS: float = 0.2
const MAX_RADIUS: float = 1.1

## Árvores acrescentadas nesta carga (as do mundo pronto não contam).
var added_count: int = 0

var _nature: Node3D
var _cells: Dictionary = {}
var _profiles: Dictionary = {}
var _capsules: Dictionary = {}
var _van: Node3D
var _van_cell := Vector2i(1 << 20, 1 << 20)
var _active: Array[Area3D] = []


func _ready() -> void:
	var world := get_node_or_null(world_path) as Node3D
	_nature = world.get_node_or_null("NatureInteractions") as Node3D if world != null else null
	if _nature == null:
		push_error("SerraTrees: NatureInteractions não encontrado em " + str(world_path))
		return
	_fit_existing()
	var holders: Array[Node] = world.get_node("Forest").find_children("*", "MultiMeshInstance3D", true, false)
	var variety := world.get_node_or_null("Dressing/TreeVariety")
	if variety != null:
		holders.append_array(variety.find_children("*", "MultiMeshInstance3D", true, false))
	for holder: Node in holders:
		var multi := holder as MultiMeshInstance3D
		var label: String = multi.name
		# Os grupos "_Contact" já pertencem ao NatureInteractions.
		if label.ends_with("_Contact") or not (label.begins_with("Pine") or label.begins_with("CommonTree")):
			continue
		_register(multi)
	_van = get_node_or_null(van_path) as Node3D
	if _van == null:
		push_error("SerraTrees: van não encontrada em " + str(van_path))
	else:
		_wake_neighbours()
	set_physics_process(_van != null)


# Custo fixo por passo: só compara a célula da van; troca os sensores quando ela muda.
func _physics_process(_delta: float) -> void:
	_wake_neighbours()


func _wake_neighbours() -> void:
	var here: Vector2i = _key_of(_van.global_position)
	if here == _van_cell:
		return
	_van_cell = here
	var wanted: Array[Area3D] = []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var cell: Dictionary = _cells.get(here + Vector2i(dx, dz), {})
			if not cell.is_empty():
				wanted.append(cell.area)
	for area in _active:
		if not wanted.has(area):
			area.process_mode = Node.PROCESS_MODE_DISABLED
	for area in wanted:
		area.process_mode = Node.PROCESS_MODE_INHERIT
	_active = wanted


func _key_of(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x / CELL), floori(position.z / CELL))


## Árvores criadas fora do mundo pronto (pântano), com a meta "instances" já preenchida.
func register(multi: MultiMeshInstance3D) -> void:
	if _nature != null:
		_register(multi)
		# O sensor das células vizinhas é reavaliado no próximo passo.
		_van_cell = Vector2i(1 << 20, 1 << 20)


func _register(multi: MultiMeshInstance3D) -> void:
	var swapped_out: Dictionary = multi.get_meta("swapped_out", {})
	# Poses das árvores criadas pelo ArtLayer; vazio nas que vêm do mundo pronto.
	var created: Array = multi.get_meta("instances", [])
	# O abate altera a instância: o recurso em cache do .scn não pode ser tocado. O ArtLayer já
	# entrega uma cópia quando troca espécies e um recurso novo para as que cria.
	if created.is_empty() and not multi.has_meta("swapped_out"):
		multi.multimesh = multi.multimesh.duplicate() as MultiMesh
	for i in multi.multimesh.instance_count:
		if swapped_out.has(i):
			continue
		var local: Transform3D = created[i] if not created.is_empty() else multi.multimesh.get_instance_transform(i)
		var fit: Dictionary = _trunk_fit(multi.multimesh.mesh, multi.global_transform * local)
		var cell: Dictionary = _cell_for(fit.transform.origin)
		var trunk: CollisionShape3D = _shape(cell.body, fit.radius, fit.height, fit.transform)
		var contact: CollisionShape3D = _shape(cell.area, fit.radius + CONTACT_MARGIN, fit.height + CONTACT_MARGIN * 2.0, fit.transform)
		_nature.add_tree(multi, i, local, trunk, contact)
		added_count += 1


# As árvores do mundo pronto usam um raio único; as copadas têm tronco visivelmente maior.
func _fit_existing() -> void:
	var count: int = _nature.tree_bindings.size()
	for index in count:
		var binding: Dictionary = _nature.tree_bindings[index]
		var multi := _nature.get_node(binding.path) as MultiMeshInstance3D
		var fit: Dictionary = _trunk_fit(multi.multimesh.mesh, multi.global_transform * (binding.transform as Transform3D))
		var shapes: Array[CollisionShape3D] = _nature.get_tree_shapes(index)
		for k in 2:
			var margin: float = CONTACT_MARGIN * k
			shapes[k].shape = _capsule(fit.radius + margin, fit.height + margin * 2.0)
			shapes[k].global_transform = fit.transform


# Cápsula alinhada ao tronco desenhado: posição, inclinação e raio saem da malha do modelo.
func _trunk_fit(mesh: Mesh, world: Transform3D) -> Dictionary:
	var profile: Dictionary = _profile(mesh)
	var box: AABB = mesh.get_aabb()
	var size: float = world.basis.x.length()
	var tree_height: float = box.size.y * size
	var low: Vector3 = world * (profile.low as Vector3)
	var axis: Vector3 = (world * (profile.high as Vector3) - low).normalized()
	var radius: float = clampf(float(profile.ratio) * tree_height, MIN_RADIUS, MAX_RADIUS)
	var height: float = maxf(tree_height * CAPSULE_SHARE, radius * 2.5)
	var middle_y: float = world.origin.y + box.position.y * size + tree_height * CAPSULE_SHARE * 0.5
	var center: Vector3 = low + axis * ((middle_y - low.y) / maxf(axis.y, 0.5))
	return {"radius": radius, "height": height, "transform": Transform3D(Basis(Quaternion(Vector3.UP, axis)), center)}


func _profile(mesh: Mesh) -> Dictionary:
	if _profiles.has(mesh):
		return _profiles[mesh]
	# A superfície 0 dos modelos de árvore do kit é a casca.
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var box: AABB = mesh.get_aabb()
	# A base dá o raio de busca que descarta galhos baixos nas outras seções.
	var base: Vector3 = _section(vertices, indices, box.position.y + box.size.y * 0.03, Vector2.ZERO, INF)
	var reach: float = base.z * 1.8
	var low_y: float = box.position.y + box.size.y * LOW_SLICE
	var high_y: float = box.position.y + box.size.y * HIGH_SLICE
	var low: Vector3 = _section(vertices, indices, low_y, Vector2(base.x, base.y), reach)
	var high: Vector3 = _section(vertices, indices, high_y, Vector2(low.x, low.y), reach)
	var profile: Dictionary = {
		"low": Vector3(low.x, low_y, low.y),
		"high": Vector3(high.x, high_y, high.y),
		"ratio": low.z / box.size.y,
	}
	_profiles[mesh] = profile
	return profile


# Corte horizontal da casca: devolve (centro x, centro z, raio) usando só o que está perto de "near".
func _section(vertices: PackedVector3Array, indices: PackedInt32Array, y: float, near: Vector2, reach: float) -> Vector3:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for t in range(0, indices.size(), 3):
		for edge in 3:
			var a: Vector3 = vertices[indices[t + edge]]
			var b: Vector3 = vertices[indices[t + (edge + 1) % 3]]
			if (a.y - y) * (b.y - y) >= 0.0:
				continue
			var cut: Vector3 = a.lerp(b, (y - a.y) / (b.y - a.y))
			var point := Vector2(cut.x, cut.z)
			if point.distance_to(near) <= reach:
				low = low.min(point)
				high = high.max(point)
	if low.x > high.x:
		return Vector3(near.x, near.y, 0.0)
	var center: Vector2 = (low + high) * 0.5
	return Vector3(center.x, center.y, (high.x - low.x + high.y - low.y) * 0.25)


func _cell_for(position: Vector3) -> Dictionary:
	var key: Vector2i = _key_of(position)
	if _cells.has(key):
		return _cells[key]
	var origin := Vector3((key.x + 0.5) * CELL, 0.0, (key.y + 0.5) * CELL)
	var body := StaticBody3D.new()
	body.name = "Trunks_%d_%d" % [key.x, key.y]
	body.position = origin
	body.add_to_group(&"camera_ignore")
	add_child(body)
	var area := Area3D.new()
	area.name = "Contacts_%d_%d" % [key.x, key.y]
	area.position = origin
	area.collision_layer = 0
	area.monitorable = false
	# Fora da física até a van chegar perto.
	area.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(area)
	_nature.watch_contacts(area)
	_cells[key] = {"body": body, "area": area}
	return _cells[key]


func _shape(owner_node: CollisionObject3D, radius: float, height: float, world: Transform3D) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	node.shape = _capsule(radius, height)
	node.transform = Transform3D(world.basis, world.origin - owner_node.position)
	owner_node.add_child(node)
	return node


# Formas repetidas são compartilhadas: tamanhos arredondados a poucos centímetros.
func _capsule(radius: float, height: float) -> CapsuleShape3D:
	var key := Vector2(snappedf(radius, 0.02), snappedf(height, 0.25))
	if not _capsules.has(key):
		var capsule := CapsuleShape3D.new()
		capsule.radius = key.x
		capsule.height = key.y
		_capsules[key] = capsule
	return _capsules[key]
