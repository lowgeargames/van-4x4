extends Node3D
## Diversão pelo caminho (WP-08A): seis rampas ao lado das estradas e composições de caixas, barris e
## cones, montadas na carga sobre o mundo pronto (nada no terreno é alterado). Caixas quebram quando a
## van chega com velocidade; barris e cones são os corpos físicos que já existiam. Os objetos ficam
## parados até a van chegar perto, e voltam ao lugar a cada nova partida. Não pontua nada: só avisa.

## Uma caixa foi destruída (uma vez por caixa).
signal destroyed(instance_id: int, category: String, speed: float, airborne: bool)
## A van saiu pelo alto de uma rampa.
signal ramp_jumped(id: String, speed: float, turbo: bool)
## E voltou a se apoiar.
signal ramp_landed(id: String, air_time: float, distance: float, upright: bool)

const Parts = preload("res://scripts/mission_parts.gd")
const Kit = preload("res://scripts/fx_kit.gd")
const Limits = preload("res://scripts/serra_limits.gd")
const VanController = preload("res://scripts/van_controller.gd")
# Carregadas na montagem: como constantes pré-carregadas, deixariam objetos vivos ao fechar o jogo.
const SCENES := {
	"crate": "res://scenes/physics_crate.tscn",
	"barrel": "res://scenes/physics_barrel.tscn",
	"cone": "res://scenes/physics_cone.tscn",
}

## Rampas: "pos" é a beirada do salto (x, z do mundo) e "yaw" o rumo de quem sobe, em graus. Os
## lugares saíram de uma varredura de corredores livres ao lado das estradas (aproximação e pouso).
## "wood" e "metal" são estruturas com laterais; "dirt" é um monte de terra arredondado.
const RAMPS: Array[Dictionary] = [
	{"id": "oficina", "kind": "wood", "pos": Vector2(-214, 346), "yaw": -96.0, "length": 8.0, "height": 1.45, "width": 4.4},
	{"id": "serra", "kind": "dirt", "pos": Vector2(229, -262), "yaw": -108.0, "length": 9.0, "height": 1.35, "width": 6.4},
	{"id": "descida", "kind": "dirt", "pos": Vector2(334, -61), "yaw": -126.0, "length": 8.5, "height": 1.2, "width": 6.2},
	{"id": "represa", "kind": "wood", "pos": Vector2(231, 106), "yaw": 79.0, "length": 8.0, "height": 1.6, "width": 4.4},
	{"id": "patio", "kind": "metal", "pos": Vector2(335, 142), "yaw": -170.0, "length": 8.0, "height": 1.5, "width": 4.4},
	{"id": "contorno", "kind": "wood", "pos": Vector2(76, 195), "yaw": 49.0, "length": 7.5, "height": 1.3, "width": 4.4},
]
## Composições: junto de uma rampa ("ramp", "d" à frente da beirada, "w" à direita) ou de uma estrada
## ("route", "s" metros no traçado, "off" ao lado do eixo, positivo à direita de quem avança).
const SETS: Array[Dictionary] = [
	{"kind": "pyramid", "ramp": "oficina", "d": 19.0, "w": 0.0},
	{"kind": "barrels", "route": "Circuito", "s": 2578.0, "off": -7.5},
	{"kind": "cones", "route": "Circuito", "s": 38.0, "off": 5.2},
	{"kind": "pile", "route": "Circuito", "s": 190.0, "off": -6.0},
	{"kind": "wall", "ramp": "serra", "d": 24.0, "w": 0.0},
	{"kind": "cones", "route": "Circuito", "s": 1365.0, "off": 4.6},
	{"kind": "barrels", "ramp": "descida", "d": 21.0, "w": 1.0},
	{"kind": "pile", "route": "Circuito", "s": 1824.0, "off": 8.0},
	{"kind": "wall", "route": "Vau", "s": 284.0, "off": -6.0},
	{"kind": "barrels", "route": "Vau", "s": 256.0, "off": 5.5},
	{"kind": "pyramid", "ramp": "patio", "d": 20.0, "w": 0.0},
	{"kind": "wall", "ramp": "contorno", "d": 17.0, "w": 0.0},
	{"kind": "barrels", "route": "Contorno", "s": 70.0, "off": -6.0},
	{"kind": "pile", "route": "Circuito", "s": 2300.0, "off": 6.5},
]
## Peças de cada composição: [tipo, ao longo, de lado, altura (em peças)].
const LAYOUTS := {
	"pyramid": [["crate", 0, -1.14, 0], ["crate", 0, 0.0, 0], ["crate", 0, 1.14, 0], ["crate", 0, -0.57, 1],
		["crate", 0, 0.57, 1], ["crate", 0, 0.0, 2]],
	"wall": [["crate", 0, -1.15, 0], ["crate", 0, 0.0, 0], ["crate", 0, 1.15, 0], ["crate", 0, -1.15, 1],
		["crate", 0, 0.0, 1], ["crate", 0, 1.15, 1]],
	"pile": [["crate", 0.0, 0.0, 0], ["crate", 1.2, 0.1, 0], ["crate", 0.5, -1.2, 0], ["crate", 0.55, 0.05, 1],
		["barrel", -1.1, 0.9, 0]],
	"barrels": [["barrel", 0.0, 0.0, 0], ["barrel", 1.0, 0.3, 0], ["barrel", 0.3, 1.0, 0], ["barrel", -0.7, 0.6, 0]],
	"cones": [["cone", -6.0, 0.0, 0], ["cone", -3.0, 0.0, 0], ["cone", 0.0, 0.0, 0], ["cone", 3.0, 0.0, 0], ["cone", 6.0, 0.0, 0]],
}
## Meia altura e altura de empilhamento de cada peça, em metros.
const HALF := {"crate": 0.555, "barrel": 0.61, "cone": 0.45}
const STACK := {"crate": 1.115, "barrel": 1.22, "cone": 0.9}

## Velocidade de aproximação a partir da qual a caixa quebra, em m/s. Devagar, só é empurrada.
const BREAK_SPEED: float = 5.5
## Cada caixa quebrada leva esta fração do embalo horizontal.
const BREAK_DRAG: float = 0.015
## Caixa da van em coordenadas dela, com folga para o centro de um objeto.
const REACH_MIN := Vector3(-1.75, -0.3, -2.8)
const REACH_MAX := Vector3(1.75, 2.6, 2.9)
## Objetos parados acordam quando a van chega a esta distância (mais um tanto pela velocidade).
const WAKE_DISTANCE: float = 14.0
const WAKE_PER_SPEED: float = 0.5
const BURSTS: int = 4
## Barril que perde ou ganha este tanto de velocidade num passo bate com som.
const CLANK_CHANGE: float = 3.0
const CLANK_GAP: float = 0.35
## Salto de rampa: precisa subir a rampa a esta velocidade e decolar logo depois da beirada.
const RAMP_SPEED: float = 6.0
const TAKEOFF_WINDOW: float = 0.7

@export var van_path: NodePath = ^"../VanPrototype"
@export var world_path: NodePath = ^"../World"

## Rampas prontas: {"id", "lip", "forward", "right", "length", "height", "width", "body"}.
var ramps: Array[Dictionary] = []
## Composições: {"center", "items": [RigidBody3D], "awake"}.
var sets: Array[Dictionary] = []
var destroyed_count: int = 0

var _crate_mesh: ArrayMesh
var _barrels: Array[Dictionary] = []
var _bursts: Array[Array] = []
var _next_burst: int = 0
var _reset_grace: float = 0.0
var _ground: Limits
var _colors: Dictionary = {}
## Rampa que a van está subindo (vazio = nenhuma).
var _on_ramp: String = ""
var _ramp_clock: float = 99.0
var _flight: Dictionary = {}

@onready var _van: VanController = get_node_or_null(van_path) as VanController
@onready var _world: Node3D = get_node_or_null(world_path) as Node3D


## Áreas (x, z) onde a vegetação criada na carga não deve nascer.
static func keep_out_areas() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for spec: Dictionary in RAMPS:
		var forward: Vector2 = _heading(spec.yaw)
		var area := Rect2(spec.pos, Vector2.ZERO)
		for d: float in [-spec.length - 6.0, 6.0]:
			area = area.expand(spec.pos + forward * d)
		areas.append(area.grow(spec.width * 0.5 + 1.0))
	return areas


static func _heading(yaw: float) -> Vector2:
	var turn: float = deg_to_rad(yaw)
	return Vector2(-sin(turn), -cos(turn))


func _ready() -> void:
	set_physics_process(false)
	if _van == null or _world == null:
		push_error("SerraPlayground: van ou mundo ausente.")
		return
	_ground = Limits.new()
	_ground.setup(_world, null, null)
	for spec: Dictionary in RAMPS:
		_build_ramp(spec)
	_crate_mesh = _build_crate_mesh()
	for spec: Dictionary in SETS:
		_build_set(spec)
	_ground.free()
	_ground = null
	_colors.clear()
	_build_bursts()
	process_physics_priority = 40
	set_physics_process(true)
	var warmup: Node = get_node_or_null("../VisualWarmup")
	if warmup != null:
		# Uma peça de cada tipo e uma rampa de cada material: a primeira vez à vista não trava.
		var seen: Dictionary = {}
		for entry: Dictionary in sets:
			for body: RigidBody3D in entry.items:
				if seen.has(body.scene_file_path):
					continue
				seen[body.scene_file_path] = true
				for visual: Node in body.find_children("*", "GeometryInstance3D", true, false):
					warmup.preview_paths.append(warmup.get_path_to(visual))
		for ramp: Dictionary in ramps:
			if not seen.has(ramp.visual.material_override):
				seen[ramp.visual.material_override] = true
				warmup.preview_paths.append(warmup.get_path_to(ramp.visual))


# ---------------------------------------------------------------- rampas
# Altura da rampa sobre o terreno: sobe cada vez mais até a beirada. O monte de terra desce atrás e
# se arredonda para os lados; as estruturas terminam em paredão.
func _rise(spec: Dictionary, d: float, w: float) -> float:
	var along: float = 0.0
	if d <= 0.0:
		along = pow(clampf((d + spec.length) / spec.length, 0.0, 1.0), 1.5)
	elif spec.kind == "dirt":
		along = clampf(1.0 - d / 3.2, 0.0, 1.0)
	if spec.kind == "dirt":
		along *= 1.0 - smoothstep(0.35, 1.0, absf(w) / (spec.width * 0.5))
	return spec.height * along


func _build_ramp(spec: Dictionary) -> void:
	var forward: Vector2 = _heading(spec.yaw)
	var right := Vector2(-forward.y, forward.x)
	var dirt: bool = spec.kind == "dirt"
	var back: float = 3.2 if dirt else 0.0
	var length: float = spec.length + back
	var rows: int = ceili(length / 0.5)
	var columns: int = ceili(spec.width / (0.45 if dirt else 1.1))
	var grid: Array = []
	for i in rows + 1:
		var d: float = -spec.length + length * i / rows
		var line: Array = []
		for k in columns + 1:
			var w: float = -spec.width * 0.5 + spec.width * k / columns
			var p: Vector2 = spec.pos + forward * d + right * w
			var floor_y: float = _ground.ground_height(p.x, p.y)
			var lift: float = _rise(spec, d, w)
			# A borda do monte mergulha um pouco no terreno, sem degrau.
			var sink: float = 0.03 if dirt and lift <= 0.001 else 0.0
			line.append({"top": Vector3(p.x, floor_y + lift - sink, p.y), "floor": floor_y, "lift": lift})
		grid.append(line)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in rows:
		for k in columns:
			var corners: Array = [grid[i][k], grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1]]
			var color: Color = _plank_color(spec, i, k, rows)
			for index: int in [0, 1, 2, 0, 2, 3]:
				var corner: Dictionary = corners[index]
				var normal: Vector3 = (corners[1].top - corners[0].top).cross(corners[3].top - corners[0].top).normalized()
				if normal.y < 0.0:
					normal = -normal
				if dirt:
					color = _dirt_color(corner.top, corner.lift / spec.height)
				_vertex(tool, faces, corner.top, normal, color, corner.lift)
	if not dirt:
		_skirt(tool, faces, spec, grid, forward, right)
	var mesh: ArrayMesh = tool.commit()
	var visual := MeshInstance3D.new()
	visual.name = "Rampa_" + String(spec.id)
	visual.mesh = mesh
	var terrain := _world.get_node_or_null("Sector_0_0/Ground") as MeshInstance3D
	visual.material_override = terrain.material_override if dirt and terrain != null else Parts.material()
	add_child(visual)
	var body := StaticBody3D.new()
	body.name = "Colisao_" + String(spec.id)
	body.add_to_group(&"camera_ignore")
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	var lip: Vector2 = spec.pos
	var middle: int = int(columns / 2.0)
	var lip_row: int = roundi(spec.length / length * rows)
	ramps.append({"id": spec.id, "lip": Vector3(lip.x, grid[lip_row][middle].top.y, lip.y),
		"forward": Vector3(forward.x, 0.0, forward.y), "right": Vector3(right.x, 0.0, right.y), "length": spec.length,
		"height": spec.height, "width": spec.width, "body": body, "visual": visual})


# Lados, fundo e beirada das estruturas, com pilares e a faixa amarela e preta no alto.
func _skirt(tool: SurfaceTool, faces: PackedVector3Array, spec: Dictionary, grid: Array, forward: Vector2, right: Vector2) -> void:
	var metal: bool = spec.kind == "metal"
	var dark: Color = Parts.STEEL if metal else Color(0.30, 0.19, 0.10)
	var rows: int = grid.size() - 1
	var columns: int = grid[0].size() - 1
	var unused := PackedVector3Array()
	for side: int in [0, columns]:
		var out := Vector3(right.x, 0.0, right.y) * (-1.0 if side == 0 else 1.0)
		for i in rows:
			var a: Dictionary = grid[i][side]
			var b: Dictionary = grid[i + 1][side]
			var low_a := Vector3(a.top.x, a.floor - 0.05, a.top.z)
			var low_b := Vector3(b.top.x, b.floor - 0.05, b.top.z)
			var shade: Color = dark * (1.0 if i % 3 != 0 else 1.35)
			for point: Vector3 in [a.top, b.top, low_b, a.top, low_b, low_a]:
				_vertex(tool, faces, point, out, shade, point.y - a.floor)
			# Longarina clara acompanhando o perfil: a rampa se lê de longe.
			var lift := Vector3.UP * 0.09
			for point: Vector3 in [a.top + lift + out * 0.06, b.top + lift + out * 0.06, b.top - lift + out * 0.06,
					a.top + lift + out * 0.06, b.top - lift + out * 0.06, a.top - lift + out * 0.06]:
				_vertex(tool, unused, point, out, Parts.YELLOW if i % 2 == 0 else Parts.DARK, 5.0)
	var end := Vector3(forward.x, 0.0, forward.y)
	for k in columns:
		var a: Dictionary = grid[rows][k]
		var b: Dictionary = grid[rows][k + 1]
		var low_a := Vector3(a.top.x, a.floor - 0.05, a.top.z)
		var low_b := Vector3(b.top.x, b.floor - 0.05, b.top.z)
		for point: Vector3 in [a.top, b.top, low_b, a.top, low_b, low_a]:
			_vertex(tool, faces, point, end, dark * (0.8 if k % 2 == 0 else 1.1), point.y - a.floor)
		# Faixa de aviso na beirada.
		var from_a: Vector3 = (grid[rows - 1][k].top as Vector3).lerp(a.top, 0.35)
		var from_b: Vector3 = (grid[rows - 1][k + 1].top as Vector3).lerp(b.top, 0.35)
		var up := Vector3.UP * 0.012
		for point: Vector3 in [from_a + up, a.top + up, b.top + up, from_a + up, b.top + up, from_b + up]:
			_vertex(tool, unused, point, Vector3.UP, Parts.YELLOW if k % 2 == 0 else Parts.DARK, 5.0)


func _plank_color(spec: Dictionary, row: int, column: int, rows: int) -> Color:
	if spec.kind == "metal":
		return Color(0.42, 0.44, 0.45) * (1.0 if row % 2 == 0 else 0.84) * (1.0 + 0.05 * (column % 2))
	var shade: float = 0.86 + 0.14 * float((row * 5 + column) % 4) / 3.0
	return Color(0.60, 0.40, 0.20) * shade * (0.72 if row % 2 == 1 else 1.0) if row < rows else Parts.YELLOW


# Cor do terreno no ponto, puxada para a terra batida no alto do monte: o shader do chão a lê como
# a das estradas.
func _dirt_color(at: Vector3, height: float) -> Color:
	var gx: int = clampi(roundi((at.x + 500.0) / 2.0), 0, 500)
	var gz: int = clampi(roundi((at.z + 500.0) / 2.0), 0, 500)
	var sector := Vector2i(mini(int(gx / 100.0), 4), mini(int(gz / 100.0), 4))
	if not _colors.has(sector):
		var ground := _world.get_node("Sector_%d_%d/Ground" % [sector.x, sector.y]) as MeshInstance3D
		_colors[sector] = ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var colors: PackedColorArray = _colors[sector]
	var under: Color = colors[(gz - sector.y * 100) * 101 + gx - sector.x * 100]
	return under.lerp(Color(0.55, 0.39, 0.245), smoothstep(0.02, 0.4, height))


func _vertex(tool: SurfaceTool, faces: PackedVector3Array, at: Vector3, normal: Vector3, color: Color, height: float) -> void:
	tool.set_color(color)
	tool.set_normal(normal)
	tool.set_uv2(Vector2(maxf(height, 0.0) + 0.4, 0.0))
	tool.add_vertex(at)
	faces.append(at)


# ---------------------------------------------------------------- objetos
func _build_set(spec: Dictionary) -> void:
	var center := Vector2.ZERO
	var forward := Vector2(0.0, -1.0)
	if spec.has("ramp"):
		for ramp: Dictionary in ramps:
			if ramp.id == spec.ramp:
				forward = Vector2(ramp.forward.x, ramp.forward.z)
				center = Vector2(ramp.lip.x, ramp.lip.z) + forward * spec.d + Vector2(-forward.y, forward.x) * spec.w
	else:
		var curve: Curve3D = (_world.get_node("Routes/" + String(spec.route)) as Path3D).curve
		var here: Vector3 = curve.sample_baked(spec.s)
		var ahead: Vector3 = curve.sample_baked(spec.s + 3.0)
		forward = Vector2(ahead.x - here.x, ahead.z - here.z).normalized()
		center = Vector2(here.x, here.z) + Vector2(-forward.y, forward.x) * spec.off
	var right := Vector2(-forward.y, forward.x)
	var items: Array[RigidBody3D] = []
	for piece: Array in LAYOUTS[spec.kind]:
		var kind: String = piece[0]
		var p: Vector2 = center + forward * float(piece[1]) + right * float(piece[2])
		var body := (load(SCENES[kind]) as PackedScene).instantiate() as RigidBody3D
		body.name = "%s_%d_%d" % [kind, sets.size(), items.size()]
		if kind == "crate":
			_dress_crate(body)
		body.add_to_group(&"camera_ignore")
		# Parado até a van chegar: pilhas não se acomodam sozinhas nem gastam física.
		body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		body.freeze = true
		var floor_y: float = _ground.ground_height(p.x, p.y)
		body.transform = Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.y)),
			Vector3(p.x, floor_y + HALF[kind] + STACK[kind] * int(piece[3]) + 0.01, p.y))
		add_child(body)
		items.append(body)
		if kind == "barrel":
			_barrels.append({"body": body, "velocity": Vector3.ZERO, "quiet": 0.0})
	var floor_center: float = _ground.ground_height(center.x, center.y)
	sets.append({"center": Vector3(center.x, floor_center, center.y), "items": items, "awake": false, "kind": spec.kind})


# Todas as caixas dividem uma malha fundida no material das instalações (uma chamada de desenho cada).
func _dress_crate(body: RigidBody3D) -> void:
	for child: Node in body.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			body.remove_child(child)
			child.free()
	var visual: MeshInstance3D = Parts.visual(_crate_mesh, Vector3.ZERO)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(visual)


func _build_crate_mesh() -> ArrayMesh:
	var holder := Node3D.new()
	var wood := Color(0.66, 0.45, 0.22)
	var frame := Color(0.42, 0.27, 0.13)
	Parts.box(holder, Vector3.ZERO, Vector3(1.0, 1.0, 1.0), wood)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			Parts.box(holder, Vector3(x, 0.0, z), Vector3(0.14, 1.1, 0.14), frame)
	for y: float in [-0.48, 0.48]:
		for side: float in [-0.5, 0.5]:
			Parts.box(holder, Vector3(0.0, y, side), Vector3(0.9, 0.14, 0.12), frame)
			Parts.box(holder, Vector3(side, y, 0.0), Vector3(0.12, 0.14, 0.9), frame)
	for side: float in [-0.515, 0.515]:
		Parts.box(holder, Vector3(0.0, 0.0, side), Vector3(1.18, 0.11, 0.04), frame * 1.2, 0.0, Vector3(0.0, 0.0, PI * 0.25))
		Parts.box(holder, Vector3(side, 0.0, 0.0), Vector3(0.04, 0.11, 1.18), frame * 1.2, 0.0, Vector3(PI * 0.25, 0.0, 0.0))
	Parts.bake(holder)
	var mesh: ArrayMesh = (holder.get_child(0) as MeshInstance3D).mesh
	holder.free()
	return mesh


# ---------------------------------------------------------------- partida
func _physics_process(delta: float) -> void:
	_reset_grace = maxf(0.0, _reset_grace - delta)
	if _van.is_reset_pending() or Input.is_action_pressed("reset_vehicle"):
		_reset_grace = 0.6
		_flight.clear()
		_on_ramp = ""
	var velocity: Vector3 = _van.linear_velocity
	_wake_and_break(delta, velocity)
	_clank(delta)
	_watch_ramps(delta, velocity)


func _wake_and_break(delta: float, velocity: Vector3) -> void:
	var from: Vector3 = _van.global_position
	var speed: float = velocity.length()
	var near: float = WAKE_DISTANCE + speed * WAKE_PER_SPEED
	var inverse: Transform3D = _van.global_transform.affine_inverse()
	# Para onde a van estará daqui a dois passos: a caixa quebra antes do contato sólido.
	var lead: Vector3 = inverse.basis * velocity * delta * 2.0
	var low: Vector3 = REACH_MIN + Vector3(minf(lead.x, 0.0), minf(lead.y, 0.0), minf(lead.z, 0.0))
	var high: Vector3 = REACH_MAX + Vector3(maxf(lead.x, 0.0), maxf(lead.y, 0.0), maxf(lead.z, 0.0))
	for entry: Dictionary in sets:
		if not entry.awake:
			if from.distance_squared_to(entry.center) > near * near:
				continue
			entry.awake = true
			for body: RigidBody3D in entry.items:
				if is_instance_valid(body):
					body.freeze = false
					body.sleeping = true
		if _reset_grace > 0.0 or _van.freeze or speed < BREAK_SPEED:
			continue
		for i in range(entry.items.size() - 1, -1, -1):
			var body: RigidBody3D = entry.items[i]
			if not is_instance_valid(body):
				entry.items.remove_at(i)
				continue
			if body.scene_file_path != SCENES.crate:
				continue
			var toward: Vector3 = body.global_position - from
			if toward.length_squared() > 40.0:
				continue
			var local: Vector3 = inverse * body.global_position
			if local.x < low.x or local.y < low.y or local.z < low.z or local.x > high.x or local.y > high.y or local.z > high.z:
				continue
			var closing: float = (velocity - body.linear_velocity).dot(toward.normalized())
			if maxf(closing, speed * 0.75) < BREAK_SPEED or closing < 0.5:
				continue
			entry.items.remove_at(i)
			_break(body, velocity, entry)


func _break(body: RigidBody3D, velocity: Vector3, entry: Dictionary) -> void:
	destroyed_count += 1
	var at: Vector3 = body.global_position
	var speed: float = velocity.length()
	var airborne: bool = _van.ground_contacts < 2
	var id: int = body.get_instance_id()
	# Some já neste passo: sem colisor, a van atravessa sem tranco.
	body.collision_layer = 0
	body.collision_mask = 0
	body.hide()
	body.queue_free()
	# Quem estava em cima ou encostado acorda e cai.
	for other: RigidBody3D in entry.items:
		if is_instance_valid(other) and other.global_position.distance_squared_to(at) < 2.6:
			other.sleeping = false
			other.apply_central_impulse((velocity * 0.18 + Vector3.UP * 1.5) * other.mass)
	var flat := Vector3(velocity.x, 0.0, velocity.z) * (1.0 - BREAK_DRAG)
	_van.linear_velocity = Vector3(flat.x, velocity.y, flat.z)
	_burst(at, velocity)
	var sfx: Node = _van.get_node_or_null("VanAudio")
	if sfx != null and sfx.sfx != null:
		var strength: float = smoothstep(BREAK_SPEED, 25.0, speed)
		# A própria biblioteca limita vozes e repetições: dez caixas juntas não viram dez sons.
		sfx.sfx.play_event("crate", at, 0.6 + 0.4 * strength)
		sfx.sfx.play_event("wood_leaves", at, 0.35 + 0.45 * strength)
	destroyed.emit(id, "crate", speed, airborne)


# Barris que quicam ou batem uns nos outros fazem barulho, com pausa por barril.
func _clank(delta: float) -> void:
	var sfx: Node = _van.get_node_or_null("VanAudio")
	for entry: Dictionary in _barrels:
		if not is_instance_valid(entry.body):
			continue
		var body: RigidBody3D = entry.body
		entry.quiet = maxf(0.0, entry.quiet - delta)
		if body.freeze or body.sleeping:
			entry.velocity = Vector3.ZERO
			continue
		var change: float = (body.linear_velocity - entry.velocity).length()
		entry.velocity = body.linear_velocity
		# O primeiro tranco, da van, já tem o som próprio dos objetos atingidos.
		if change >= CLANK_CHANGE and entry.quiet <= 0.0 and body.global_position.distance_squared_to(_van.global_position) > 20.0:
			entry.quiet = CLANK_GAP
			if sfx != null and sfx.sfx != null:
				sfx.sfx.play_event("barrel", body.global_position, smoothstep(CLANK_CHANGE, 12.0, change) * 0.6)


# ---------------------------------------------------------------- saltos nas rampas
func _watch_ramps(delta: float, velocity: Vector3) -> void:
	var supported: bool = _van.ground_contacts >= 2
	if not _flight.is_empty():
		_flight.time += delta
		if supported and _flight.time > 0.2:
			var travel: Vector3 = _van.global_position - _flight.from
			ramp_landed.emit(_flight.id, _flight.time, Vector2(travel.x, travel.z).length(), _van.global_basis.y.y > 0.6)
			_flight.clear()
		elif _flight.time > 12.0:
			_flight.clear()
		return
	_ramp_clock += delta
	if _reset_grace > 0.0:
		return
	var at: Vector3 = _van.global_position
	for ramp: Dictionary in ramps:
		var offset: Vector3 = at - ramp.lip
		if absf(offset.x) > 16.0 or absf(offset.z) > 16.0:
			continue
		var along: float = offset.dot(ramp.forward)
		if (supported and along > -ramp.length and along < 1.5 and absf(offset.dot(ramp.right)) < ramp.width * 0.5
				and offset.y > -ramp.height - 0.5 and velocity.dot(ramp.forward) >= RAMP_SPEED):
			_on_ramp = ramp.id
			_ramp_clock = 0.0
	if not supported and not _on_ramp.is_empty() and _ramp_clock <= TAKEOFF_WINDOW:
		_flight = {"id": _on_ramp, "time": 0.0, "from": at}
		ramp_jumped.emit(_on_ramp, velocity.length(), _van.turbo_active)
		_on_ramp = ""


# ---------------------------------------------------------------- estilhaços
func _build_bursts() -> void:
	for i in BURSTS:
		var chips: ParticleProcessMaterial = Kit.process(Kit.Motion.TUMBLE)
		chips.emission_box_extents = Vector3(0.45, 0.45, 0.45)
		chips.direction = Vector3(0.0, 0.55, -0.85)
		chips.spread = 55.0
		chips.initial_velocity_min = 4.0
		chips.initial_velocity_max = 11.0
		chips.gravity = Vector3(0.0, -14.0, 0.0)
		chips.scale_min = 0.6
		chips.scale_max = 1.35
		chips.color = Color(0.72, 0.48, 0.24)
		# A malha não gira sozinha: apontada para o próprio voo, cada lasca sai num ângulo.
		chips.particle_flag_align_y = true
		var splinters: GPUParticles3D = Kit.emitter("Lascas%d" % i, 20, 1.0, Kit.splinter_mesh(), chips)
		var planks: ParticleProcessMaterial = chips.duplicate()
		planks.initial_velocity_min = 3.0
		planks.initial_velocity_max = 8.0
		planks.scale_min = 0.45
		planks.scale_max = 0.8
		planks.color = Color(0.62, 0.40, 0.19)
		var pieces: GPUParticles3D = Kit.emitter("Pedacos%d" % i, 8, 1.1, Kit.chunk_mesh(), planks)
		var cloud: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
		cloud.emission_box_extents = Vector3(0.4, 0.35, 0.4)
		cloud.direction = Vector3(0.0, 0.6, -0.8)
		cloud.spread = 70.0
		cloud.initial_velocity_min = 1.0
		cloud.initial_velocity_max = 3.5
		cloud.gravity = Vector3(0.0, -0.8, 0.0)
		cloud.scale_min = 0.6
		cloud.scale_max = 1.5
		cloud.color = Color(0.72, 0.58, 0.40, 0.7)
		var dust: GPUParticles3D = Kit.emitter("Serragem%d" % i, 10, 0.9, Kit.puff_mesh(), cloud)
		var burst: Array[GPUParticles3D] = [splinters, pieces, dust]
		for node: GPUParticles3D in burst:
			node.one_shot = true
			node.explosiveness = 0.92
			add_child(node)
		_bursts.append(burst)


# Conjuntos em rodízio: uma pilha atravessada usa no máximo quatro de cada vez.
func _burst(at: Vector3, velocity: Vector3) -> void:
	var burst: Array = _bursts[_next_burst]
	_next_burst = (_next_burst + 1) % _bursts.size()
	var heading := Vector3(velocity.x, 0.0, velocity.z)
	var turn := Basis.looking_at(heading.normalized(), Vector3.UP) if heading.length_squared() > 1.0 else Basis.IDENTITY
	for node: GPUParticles3D in burst:
		node.global_transform = Transform3D(turn, at)
		node.restart()
