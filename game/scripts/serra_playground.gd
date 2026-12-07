extends Node3D
## Diversão pelo caminho (WP-08A): rampas ao lado das estradas e composições de caixas, barris e cones,
## montadas na carga sobre o mundo pronto (nada no terreno é alterado). As ramponas metálicas do
## WP-11A.2 (serra_ramps.gd e serra_megaramp.gd) entram aqui, com o mesmo aviso de salto. Caixas quebram quando a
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
const RampTable = preload("res://scripts/serra_ramps.gd")
const Mega = preload("res://scripts/serra_megaramp.gd")
const Drift = preload("res://scripts/serra_drift.gd")
# Carregadas na montagem: como constantes pré-carregadas, deixariam objetos vivos ao fechar o jogo.
const SCENES := {
	"crate": "res://scenes/physics_crate.tscn",
	"barrel": "res://scenes/physics_barrel.tscn",
	"cone": "res://scenes/physics_cone.tscn",
}

## Composições: de uma estrada ("route", "s" metros no traçado, "off" ao lado do eixo, positivo à direita
## de quem avança), da pista de drift ("track" = "s" da volta, com o mesmo "off") ou de um ponto fixo
## ("pos" e "forward"). As do complexo (WP-11B) vêm depois: os testes citam as primeiras pelo índice.
const SETS: Array[Dictionary] = [
	{"kind": "pyramid", "pos": Vector2(-195.10, 347.99), "forward": Vector2(0.9945, 0.1045)},
	{"kind": "barrels", "route": "Circuito", "s": 2578.0, "off": -7.5},
	{"kind": "cones", "route": "Circuito", "s": 38.0, "off": 5.2},
	{"kind": "pile", "route": "Circuito", "s": 190.0, "off": -6.0},
	{"kind": "wall", "pos": Vector2(251.83, -254.58), "forward": Vector2(0.9511, 0.309)},
	{"kind": "cones", "route": "Circuito", "s": 1365.0, "off": 4.6},
	{"kind": "barrels", "pos": Vector2(350.40, -47.85), "forward": Vector2(0.809, 0.5878)},
	{"kind": "pile", "route": "Circuito", "s": 1824.0, "off": 8.0},
	{"kind": "wall", "route": "Vau", "s": 284.0, "off": -6.0},
	{"kind": "barrels", "route": "Vau", "s": 256.0, "off": 5.5},
	{"kind": "pyramid", "pos": Vector2(338.47, 161.70), "forward": Vector2(0.1736, 0.9848)},
	{"kind": "wall", "pos": Vector2(63.17, 183.85), "forward": Vector2(-0.7547, -0.6561)},
	{"kind": "barrels", "route": "Contorno", "s": 70.0, "off": -6.0},
	{"kind": "pile", "route": "Circuito", "s": 2300.0, "off": 6.5},
	# Reta principal e curva leste.
	{"kind": "cone_run", "track": 40.0, "off": 9.0},
	{"kind": "barrels", "track": 70.0, "off": -12.0},
	{"kind": "drums", "track": 110.0, "off": 11.5},
	{"kind": "long_wall", "track": 190.0, "off": 12.0},
	{"kind": "tower", "track": 262.0, "off": 12.0},
	{"kind": "pile", "track": 330.0, "off": 11.5},
	{"kind": "pyramid", "track": 420.0, "off": -12.0},
	{"kind": "cone_run", "track": 452.0, "off": 9.0},
	{"kind": "barrels", "track": 495.0, "off": 11.5},
	{"kind": "apex", "track": 515.0, "off": -9.0},
	{"kind": "pile", "track": 522.0, "off": 12.5},
	{"kind": "drums", "track": 548.0, "off": 11.5},
	{"kind": "cone_run", "track": 590.0, "off": -9.0},
	{"kind": "tower", "track": 598.0, "off": 12.0},
	# Grampos e esses do leste.
	{"kind": "long_wall", "track": 650.0, "off": 12.0},
	{"kind": "barrel_row", "track": 678.0, "off": 12.0},
	{"kind": "pile", "track": 712.0, "off": 12.0},
	{"kind": "drums", "track": 765.0, "off": 13.0},
	{"kind": "long_wall", "track": 812.0, "off": -12.5},
	{"kind": "barrels", "track": 857.0, "off": -12.0},
	{"kind": "cone_run", "track": 902.0, "off": 8.4},
	{"kind": "tower", "track": 928.0, "off": 12.0},
	{"kind": "pile", "track": 952.0, "off": 11.5},
	{"kind": "barrels", "track": 982.0, "off": 11.0},
	{"kind": "cone_run", "track": 1012.0, "off": -7.8},
	# Trecho sinuoso do oeste e curva da ponta.
	{"kind": "long_wall", "track": 1040.0, "off": -11.5},
	{"kind": "drums", "track": 1090.0, "off": -11.0},
	{"kind": "pile", "track": 1138.0, "off": 11.0},
	{"kind": "barrels", "track": 1181.0, "off": 11.0},
	{"kind": "cone_run", "track": 1218.0, "off": 7.6},
	{"kind": "long_wall", "track": 1266.0, "off": -11.5},
	{"kind": "drums", "track": 1352.0, "off": -11.0},
	{"kind": "pile", "track": 1391.0, "off": 11.0},
	{"kind": "tower", "track": 1466.0, "off": 12.0},
	{"kind": "barrel_row", "track": 1492.0, "off": 12.0},
	{"kind": "barrels", "track": 1536.0, "off": 12.0},
	# Entradas.
	{"kind": "gate", "pos": Vector2(112.0, 296.0), "forward": Vector2(0.44, 0.898)},
	{"kind": "gate", "pos": Vector2(-264.5, 358.0), "forward": Vector2(-0.164, 0.986)},
	# Pátio de manobras.
	{"kind": "pyramid", "pos": Vector2(14.0, 420.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "barrels", "pos": Vector2(-44.0, 424.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "ring", "pos": Vector2(66.0, 418.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "slalom", "pos": Vector2(70.0, 443.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "tower", "pos": Vector2(-68.0, 396.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "tower", "pos": Vector2(102.0, 396.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "mix", "pos": Vector2(-34.0, 395.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "mix", "pos": Vector2(22.0, 395.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "drums", "pos": Vector2(-70.0, 444.0), "forward": Vector2(1.0, 0.0)},
	{"kind": "long_wall", "pos": Vector2(106.0, 416.0), "forward": Vector2(0.0, 1.0)},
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
	"cone_run": [["cone", -8.75, 0.0, 0], ["cone", -6.25, 0.0, 0], ["cone", -3.75, 0.0, 0], ["cone", -1.25, 0.0, 0],
		["cone", 1.25, 0.0, 0], ["cone", 3.75, 0.0, 0], ["cone", 6.25, 0.0, 0], ["cone", 8.75, 0.0, 0]],
	"apex": [["cone", -3.0, 0.0, 0], ["cone", 0.0, 0.0, 0], ["cone", 3.0, 0.0, 0]],
	"tower": [["crate", -0.57, -0.57, 0], ["crate", 0.57, -0.57, 0], ["crate", -0.57, 0.57, 0], ["crate", 0.57, 0.57, 0],
		["crate", -0.57, -0.57, 1], ["crate", 0.57, -0.57, 1], ["crate", -0.57, 0.57, 1], ["crate", 0.57, 0.57, 1],
		["crate", 0.0, 0.0, 2]],
	"long_wall": [["crate", -2.3, 0.0, 0], ["crate", -1.15, 0.0, 0], ["crate", 0.0, 0.0, 0], ["crate", 1.15, 0.0, 0],
		["crate", 2.3, 0.0, 0], ["crate", -1.72, 0.0, 1], ["crate", -0.57, 0.0, 1], ["crate", 0.57, 0.0, 1], ["crate", 1.72, 0.0, 1]],
	"drums": [["barrel", -1.25, 0.0, 0], ["barrel", 0.0, 0.0, 0], ["barrel", 1.25, 0.0, 0], ["barrel", -0.62, 0.0, 1],
		["barrel", 0.62, 0.0, 1]],
	"barrel_row": [["barrel", -5.5, 0.0, 0], ["barrel", -3.3, 0.0, 0], ["barrel", -1.1, 0.0, 0], ["barrel", 1.1, 0.0, 0],
		["barrel", 3.3, 0.0, 0], ["barrel", 5.5, 0.0, 0]],
	"gate": [["cone", 0.0, -6.4, 0], ["cone", 0.0, 6.4, 0], ["cone", 4.0, -6.4, 0], ["cone", 4.0, 6.4, 0]],
	"ring": [["cone", 6.0, 0.0, 0], ["cone", 4.24, 4.24, 0], ["cone", 0.0, 6.0, 0], ["cone", -4.24, 4.24, 0],
		["cone", -6.0, 0.0, 0], ["cone", -4.24, -4.24, 0], ["cone", 0.0, -6.0, 0], ["cone", 4.24, -4.24, 0]],
	"slalom": [["cone", -20.0, 0.0, 0], ["cone", -12.0, 0.0, 0], ["cone", -4.0, 0.0, 0], ["cone", 4.0, 0.0, 0],
		["cone", 12.0, 0.0, 0], ["cone", 20.0, 0.0, 0]],
	"mix": [["crate", 0.0, 0.0, 0], ["crate", 0.0, 0.0, 1], ["crate", 1.2, 0.0, 0], ["barrel", -1.2, 0.0, 0],
		["barrel", -2.2, 0.3, 0], ["cone", 2.6, 0.4, 0], ["cone", -3.4, 0.0, 0]],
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
## As peças do complexo, muitas e miúdas, deixam de ser desenhadas além desta distância.
const DRAW_RANGE: float = 260.0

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
## Rampa que a van está subindo (vazio = nenhuma).
var _on_ramp: String = ""
var _ramp_clock: float = 99.0
var _flight: Dictionary = {}

@onready var _van: VanController = get_node_or_null(van_path) as VanController
@onready var _world: Node3D = get_node_or_null(world_path) as Node3D


func _ready() -> void:
	set_physics_process(false)
	if _van == null or _world == null:
		push_error("SerraPlayground: van ou mundo ausente.")
		return
	_ground = Limits.new()
	_ground.setup(_world, null, null)
	var steel: StandardMaterial3D = Mega.material()
	for spec: Dictionary in RampTable.STRUCTURES:
		_build_structure(spec, steel)
	_crate_mesh = _build_crate_mesh()
	for spec: Dictionary in SETS:
		_build_set(spec)
	_ground.free()
	_ground = null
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
# Rampona metálica: a malha e o colisor vêm prontos do construtor.
func _build_structure(spec: Dictionary, steel: StandardMaterial3D) -> void:
	var built: Dictionary = Mega.build(spec, _ground)
	var visual := MeshInstance3D.new()
	visual.name = "Rampa_" + String(spec.id)
	visual.mesh = built.mesh
	visual.material_override = steel
	add_child(visual)
	var forward: Vector2 = RampTable.heading(spec)
	ramps.append({"id": spec.id, "lip": built.lip, "forward": Vector3(forward.x, 0.0, forward.y),
		"right": Vector3(-forward.y, 0.0, forward.x), "length": spec.length, "height": spec.height, "width": spec.width,
		"body": _solid(spec.id, built.faces), "visual": visual})


func _solid(id: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Colisao_" + id
	body.add_to_group(&"camera_ignore")
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	return body


# ---------------------------------------------------------------- objetos
func _build_set(spec: Dictionary) -> void:
	var center := Vector2.ZERO
	var forward := Vector2(0.0, -1.0)
	if spec.has("pos"):
		center = spec.pos
		forward = spec.forward
	elif spec.has("track"):
		var sample: Dictionary = Drift.at(spec.track)
		forward = sample.dir
		center = (sample.p as Vector2) + Vector2(-forward.y, forward.x) * spec.off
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
		if center.y > 280.0:
			for visual: Node in body.find_children("*", "GeometryInstance3D", true, false):
				(visual as GeometryInstance3D).visibility_range_end = DRAW_RANGE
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
