extends Node3D
## Limites jogáveis da Serra (WP-03C.2), em três camadas: uma linha de rochas e pinheiros na borda,
## uma parede invisível logo à frente dela e a recuperação de emergência para o último ponto seguro.
## Um segundo R sem sair do lugar, ou a van tombada junto à borda por alguns segundos, também volta
## a esse ponto, para ninguém ficar preso.

const VanController = preload("res://scripts/van_controller.gd")
const Swamp = preload("res://scripts/serra_swamp.gd")

# Face interna da parede, em metros a partir do centro do mapa antigo (o terreno dele vai até 500). A
# oeste, entre z = -500 e 100, o mapa continua no pântano (scripts/serra_swamp.gd).
const WALL: float = 491.0
const WALL_THICKNESS: float = 4.0
const WALL_HEIGHT: float = 600.0
# Além disso a van está fora da área jogável; abaixo disso, sob o vale (o piso mais baixo é 30).
const OUTSIDE: float = 495.0
const LOWEST_Y: float = 20.0
const UNDER_GROUND: float = 4.0
# Pontos seguros: longe da borda, de pé, apoiada e fora de água e lama.
const SAFE_LIMIT: float = 470.0
const SAFE_INTERVAL: float = 1.0
const SAFE_KEPT: int = 12
const RETRY_WINDOW: float = 6.0
const RETRY_RADIUS: float = 14.0
const ESCAPE_DISTANCE: float = 16.0
# Tombada e parada junto à borda, a van volta sozinha depois deste tempo.
const EDGE_BAND: float = 476.0
const EDGE_STUCK_TIME: float = 4.0
# Linha de rochas e pinheiros.
const SEGMENT: float = 100.0
const ROCKS := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]
const PINES := ["Pine_2", "Pine_4"]
const SEED: int = 5527

## Recuperações automáticas e de destravamento nesta partida.
var rescue_count: int = 0
## Cenário do pântano (WP-12A): cotas a oeste de x = -500.
var swamp: Node3D

var _world: Node3D
var _art: Node
var _van: VanController
var _heights: Dictionary = {}
var _safe: Array[Transform3D] = []
var _safe_time: float = 0.0
var _check_time: float = 0.0
var _last_reset_time: float = -100.0
var _last_reset_position := Vector3.ZERO
var _clock: float = 0.0
var _edge_stuck: float = 0.0


## Chamar antes de entrar na árvore.
func setup(world: Node3D, art: Node, van: VanController) -> void:
	_world = world
	_art = art
	_van = van


func _ready() -> void:
	if _world == null or _van == null:
		push_error("SerraLimits: setup() deve informar o mundo e a van.")
		set_physics_process(false)
		return
	_safe.append(_van.global_transform)
	# Depois do controlador da van, que lê o R no mesmo passo.
	process_physics_priority = 50
	_build_walls()
	if _art != null:
		_build_border()


func _physics_process(delta: float) -> void:
	_clock += delta
	if _van.freeze:
		return
	if _van.player_input_enabled and Input.is_action_just_pressed("reset_vehicle"):
		_on_manual_reset()
		return
	if _van.is_reset_pending():
		return
	var position_now: Vector3 = _van.global_position
	if not Swamp.playable(Vector2(position_now.x, position_now.z), 500.0 - OUTSIDE) or position_now.y < LOWEST_Y:
		_rescue()
		return
	_check_time += delta
	if _check_time >= 0.25:
		_check_time = 0.0
		if position_now.y < ground_height(position_now.x, position_now.z) - UNDER_GROUND:
			_rescue()
			return
	# Longe da borda, capotar faz parte do jogo e o R resolve.
	var at_edge: bool = not Swamp.playable(Vector2(position_now.x, position_now.z), 500.0 - EDGE_BAND)
	var helpless: bool = (_van.global_basis.y.y < 0.35 or _van.ground_contacts == 0) and _van.linear_velocity.length() < 1.5
	_edge_stuck = _edge_stuck + delta if at_edge and helpless else 0.0
	if _edge_stuck >= EDGE_STUCK_TIME:
		_edge_stuck = 0.0
		_rescue()
		return
	_safe_time += delta
	if _safe_time >= SAFE_INTERVAL and _is_safe(position_now):
		_safe_time = 0.0
		_remember(position_now)


# R duas vezes no mesmo lugar indica que reposicionar ali não resolveu.
func _on_manual_reset() -> void:
	var position_now: Vector3 = _van.global_position
	# Quem já está de pé e andando não está preso: aí o segundo R só reposiciona.
	var stuck: bool = _van.global_basis.y.y < 0.5 or _van.linear_velocity.length() < 4.0
	var again: bool = stuck and _clock - _last_reset_time < RETRY_WINDOW and position_now.distance_to(_last_reset_position) < RETRY_RADIUS
	_last_reset_time = _clock
	_last_reset_position = position_now
	if again:
		_last_reset_time = -100.0
		_rescue()


func _rescue() -> void:
	# Do ponto mais recente para o mais antigo, o primeiro que afaste a van do problema.
	var target: Transform3D = _safe[0]
	for i in range(_safe.size() - 1, -1, -1):
		if _safe[i].origin.distance_to(_van.global_position) >= ESCAPE_DISTANCE:
			target = _safe[i]
			break
	rescue_count += 1
	_van.set_recovery_point(target)
	# O controlador da van cancela a manobra em curso: teleporte não pontua.
	_van.recover_to_point()


func _is_safe(position_now: Vector3) -> bool:
	return (
		Swamp.playable(Vector2(position_now.x, position_now.z), 500.0 - SAFE_LIMIT)
		and _van.ground_contacts >= 3 and _van.global_basis.y.y > 0.85
		and not _van.in_water and not _van.in_mud
		and absf(position_now.y - ground_height(position_now.x, position_now.z)) < 3.0
	)


func _remember(position_now: Vector3) -> void:
	if not _safe.is_empty() and _safe.back().origin.distance_to(position_now) < ESCAPE_DISTANCE:
		return
	var forward: Vector3 = (-_van.global_basis.z).slide(Vector3.UP)
	var heading: float = atan2(-forward.x, -forward.z) if forward.length_squared() > 0.01 else 0.0
	_safe.append(Transform3D(Basis(Vector3.UP, heading), position_now + Vector3.UP * 0.4))
	# Qualquer outro reposicionamento sem chão (R no vazio) também volta para perto.
	_van.set_recovery_point(_safe.back())
	# O ponto de partida (índice 0) nunca é descartado.
	if _safe.size() > SAFE_KEPT:
		_safe.remove_at(1)


## Cota do piso pela malha dos setores (grade de 2 m), sem consultar a física.
func ground_height(x: float, z: float) -> float:
	if x < -500.0 and swamp != null:
		return swamp.ground_height(x, z)
	var gx: float = clampf((x + 500.0) / 2.0, 0.0, 499.999)
	var gz: float = clampf((z + 500.0) / 2.0, 0.0, 499.999)
	var sector := Vector2i(mini(int(gx / 100.0), 4), mini(int(gz / 100.0), 4))
	if not _heights.has(sector):
		var ground := _world.get_node("Sector_%d_%d/Ground" % [sector.x, sector.y]) as MeshInstance3D
		_heights[sector] = ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var vertices: PackedVector3Array = _heights[sector]
	var local := Vector2(gx - sector.x * 100, gz - sector.y * 100)
	var cell := Vector2i(mini(int(local.x), 99), mini(int(local.y), 99))
	var uv: Vector2 = local - Vector2(cell)
	var k: int = cell.y * 101 + cell.x
	if uv.x + uv.y <= 1.0:
		return vertices[k].y + uv.x * (vertices[k + 1].y - vertices[k].y) + uv.y * (vertices[k + 101].y - vertices[k].y)
	return vertices[k + 102].y + (1.0 - uv.x) * (vertices[k + 101].y - vertices[k + 102].y) + (1.0 - uv.y) * (vertices[k + 1].y - vertices[k + 102].y)


func _build_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "Walls"
	# Sem atrito, para a van deslizar em vez de escalar; a câmera atravessa.
	var slippery := PhysicsMaterial.new()
	slippery.friction = 0.0
	body.physics_material_override = slippery
	body.add_to_group(&"camera_ignore")
	# Contorno em L: o quadrado antigo e o retângulo do pântano. [eixo, posição, de, até]: parede ao longo
	# do outro eixo.
	var outer: float = WALL + WALL_THICKNESS * 0.5
	var inset: float = 500.0 - outer
	var area: Rect2 = Swamp.AREA
	for wall: Array in [
		[Vector2.AXIS_Y, -outer, area.position.x + inset, outer],
		[Vector2.AXIS_X, outer, -outer, outer],
		[Vector2.AXIS_Y, outer, -outer, outer],
		[Vector2.AXIS_X, -outer, area.end.y - inset, outer],
		[Vector2.AXIS_Y, area.end.y - inset, area.position.x + inset, -outer],
		[Vector2.AXIS_X, area.position.x + inset, -outer, area.end.y - inset],
	]:
		var along: float = float(wall[3]) - float(wall[2]) + WALL_THICKNESS
		var middle: float = (float(wall[2]) + float(wall[3])) * 0.5
		var flat: bool = wall[0] == Vector2.AXIS_Y
		var box := BoxShape3D.new()
		box.size = Vector3(along, WALL_HEIGHT, WALL_THICKNESS) if flat else Vector3(WALL_THICKNESS, WALL_HEIGHT, along)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(middle, WALL_HEIGHT * 0.5 - 50.0, wall[1]) if flat else Vector3(wall[1], WALL_HEIGHT * 0.5 - 50.0, middle)
		body.add_child(shape)
	add_child(body)


# Rochas rente à parede e pinheiros atrás dela, agrupados por trecho de borda. Os quatro lados do mapa
# antigo saem primeiro (o trecho oeste que virou passagem fica sem nada), depois os três do pântano.
func _build_border() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for run: Array in [[0, -500.0, 500.0], [1, -500.0, 500.0], [2, -500.0, 500.0], [3, -500.0, 500.0], [4, -1100.0, -500.0], [5, -1100.0, -500.0], [6, -500.0, 100.0]]:
		var side: int = run[0]
		for segment in int((float(run[2]) - float(run[1])) / SEGMENT):
			var batches: Dictionary = {}
			var start: float = float(run[1]) + segment * SEGMENT
			var along: float = start
			while along < start + SEGMENT:
				_scatter(batches, ROCKS[rng.randi() % ROCKS.size()], side, along, rng.randf_range(493.0, 495.5), rng.randf_range(1.8, 4.2), 0.3, rng)
				if rng.randf() < 0.45:
					_scatter(batches, PINES[rng.randi() % PINES.size()], side, along + rng.randf_range(-1.5, 1.5), rng.randf_range(496.0, 499.0), rng.randf_range(6.0, 11.0), 0.03, rng)
				along += rng.randf_range(3.2, 4.8)
			var region := Node3D.new()
			region.name = "Border_%d_%d" % [side, segment]
			add_child(region)
			for model: String in batches:
				var multi := MultiMesh.new()
				multi.transform_format = MultiMesh.TRANSFORM_3D
				multi.mesh = _art.styled_mesh(model)
				var list: Array = batches[model]
				multi.instance_count = list.size()
				for i in list.size():
					multi.set_instance_transform(i, list[i])
				var visual := MultiMeshInstance3D.new()
				visual.multimesh = multi
				visual.visibility_range_end = 270.0
				visual.visibility_range_end_margin = 20.0
				visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				region.add_child(visual)


func _scatter(batches: Dictionary, model: String, side: int, along: float, depth: float, height: float, buried: float, rng: RandomNumberGenerator) -> void:
	var mesh: Mesh = _art.styled_mesh(model)
	if mesh == null:
		return
	# Lados 4 a 6: norte, sul e oeste do pântano, com o mesmo recuo da borda.
	var inset: float = 500.0 - depth
	var p: Vector2 = [Vector2(along, -depth), Vector2(along, depth), Vector2(-depth, along), Vector2(depth, along),
		Vector2(along, -depth), Vector2(along, Swamp.AREA.end.y - inset), Vector2(Swamp.AREA.position.x + inset, along)][side]
	# Onde o mapa continua no pântano não há borda.
	if side == 2 and along < Swamp.AREA.end.y:
		return
	var box: AABB = mesh.get_aabb()
	var size: float = height / maxf(box.size.y, 0.001)
	var y: float = ground_height(p.x, p.y) - box.position.y * size - height * buried
	if not batches.has(model):
		batches[model] = []
	batches[model].append(Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * size), Vector3(p.x, y, p.y)))
