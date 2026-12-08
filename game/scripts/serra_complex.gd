extends Node3D
## Estruturas do complexo de drift (WP-11B), montadas na carga sobre o mundo pronto: a cerca do limite
## sul do mapa, as muretas das curvas rápidas e as placas das entradas. Tudo estático, fundido por trecho,
## no material das instalações. O traçado está em serra_drift.gd.

const Drift = preload("res://scripts/serra_drift.gd")
const Parts = preload("res://scripts/mission_parts.gd")
const Limits = preload("res://scripts/serra_limits.gd")
const FONT := "res://assets/ui/fonts/BarlowCondensed-Bold.ttf"

## Comprimento máximo de uma peça (para acompanhar o relevo) e do trecho fundido numa malha.
const PIECE: float = 4.0
const CHUNK: float = 80.0
## Atrito das barreiras: quase nulo, para a van raspar e seguir em vez de enroscar e capotar.
const SLIDE: float = 0.05
## Inclinação da face do colisor para o lado da pista, em graus: a batida empurra a van para baixo em
## vez de deixá-la subir pela barreira e tombar. O desenho continua a prumo.
const LEAN: float = 28.0

## Letreiros, para o preparo gráfico desenhar o texto antes de liberar a van.
var signs: Array[Label3D] = []

var _ground: Limits


## Chamar antes de entrar na árvore.
func setup(world: Node3D) -> void:
	_ground = Limits.new()
	_ground.setup(world, null, null)


func _ready() -> void:
	_build_fence()
	for guard: Array in Drift.GUARDS:
		_build_guard(Drift.guard_points(guard))
	for road: Array in Drift.ACCESS:
		_build_sign(road)
	_ground.free()
	_ground = null


func _floor(p: Vector2) -> Vector3:
	return Vector3(p.x, _ground.ground_height(p.x, p.y), p.y)


# Cerca: base de concreto, mourões e duas réguas de aço; colisor liso e alto o bastante para não pular.
func _build_fence() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var walked: float = 0.0
	var count: int = 0
	for i in Drift.FENCE.size() - 1:
		var from: Vector2 = Drift.FENCE[i]
		var to: Vector2 = Drift.FENCE[i + 1]
		var pieces: int = ceili(from.distance_to(to) / PIECE)
		for k in pieces:
			if walked >= CHUNK:
				_finish(holder)
				holder = Node3D.new()
				add_child(holder)
				walked = 0.0
			var a: Vector3 = _floor(from.lerp(to, float(k) / pieces))
			var b: Vector3 = _floor(from.lerp(to, float(k + 1) / pieces))
			var run: Vector3 = b - a
			var length: float = run.length()
			walked += length
			count += 1
			var turn := Vector3(-atan2(run.y, Vector2(run.x, run.z).length()), atan2(run.x, run.z), 0.0)
			var middle: Vector3 = (a + b) * 0.5
			Parts.box(holder, middle + Vector3.UP * 0.35, Vector3(0.45, 0.9, length + 0.05), Parts.CONCRETE, 0.0, turn, true)
			Parts.box(holder, middle + Vector3.UP * 0.9, Vector3(0.52, 0.2, length), Parts.YELLOW if count % 2 == 0 else Parts.DARK, 0.0, turn)
			Parts.box(holder, a + Vector3.UP * 1.65, Vector3(0.14, 1.4, 0.14), Parts.STEEL)
			for level: float in [1.55, 2.2]:
				Parts.box(holder, middle + Vector3.UP * level, Vector3(0.08, 0.16, length), Parts.STEEL, 0.0, turn)
			# A ordem dos pontos da cerca deixa o mapa sempre do lado +X da peça.
			_wall(middle + Vector3.UP * 1.1, Vector3(0.6, 3.2, length + 0.3), turn, 1.0)
	_finish(holder)


# Muretas de concreto com uma régua de proteção, por fora das curvas rápidas. Ficam de fora os pontos em cima de outro asfalto ou
# tão perto da cerca que a van poderia entalar entre as duas.
func _build_guard(points: Array) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var count: int = 0
	for i in points.size() - 1:
		var from: Vector2 = points[i]
		var to: Vector2 = points[i + 1]
		if minf(Drift.sdf(from), Drift.sdf(to)) < 3.0 or minf(Drift.polyline_distance(from, Drift.FENCE), Drift.polyline_distance(to, Drift.FENCE)) < 7.0:
			continue
		var a: Vector3 = _floor(from)
		var b: Vector3 = _floor(to)
		var run: Vector3 = b - a
		var length: float = run.length()
		count += 1
		var turn := Vector3(-atan2(run.y, Vector2(run.x, run.z).length()), atan2(run.x, run.z), 0.0)
		var middle: Vector3 = (a + b) * 0.5
		Parts.box(holder, middle + Vector3.UP * 0.4, Vector3(0.65, 0.9, length - 0.12), Parts.CONCRETE, 0.0, turn, true)
		Parts.box(holder, middle + Vector3.UP * 0.94, Vector3(0.44, 0.22, length - 0.12), Parts.YELLOW if count % 2 == 0 else Parts.DARK, 0.0, turn)
		var across: Vector3 = Basis(Vector3.UP, turn.y).x * 3.0
		var nearer: float = Drift.sdf(Vector2(middle.x + across.x, middle.z + across.z)) - Drift.sdf(Vector2(middle.x - across.x, middle.z - across.z))
		Parts.box(holder, a + Vector3.UP * 1.5, Vector3(0.14, 1.2, 0.14), Parts.STEEL)
		Parts.box(holder, middle + Vector3.UP * 1.95, Vector3(0.1, 0.22, length), Parts.STEEL, 0.0, turn)
		_wall(middle + Vector3.UP * 1.1, Vector3(0.6, 3.2, length + 0.3), turn, 1.0 if nearer < 0.0 else -1.0)
	_finish(holder)


# "side": +1 se a pista fica no +X da peça, -1 no -X.
func _wall(center: Vector3, size: Vector3, turn: Vector3, side: float) -> void:
	var shift: Vector3 = Basis(Vector3.UP, turn.y).x * side * -0.15
	Parts.collider(self, center + shift, size, true, SLIDE).rotation = Vector3(turn.x, turn.y, -deg_to_rad(LEAN) * side)


func _finish(holder: Node3D) -> void:
	Parts.bake(holder)
	for child: Node in holder.get_children():
		(child as MeshInstance3D).visibility_range_end = 450.0


# Placa à direita de quem sai da estrada, virada para ela.
func _build_sign(road: Array) -> void:
	var ahead: Vector2 = ((road[1] as Vector2) - (road[0] as Vector2)).normalized()
	var at: Vector2 = (road[0] as Vector2) + ahead * 17.0 + Vector2(-ahead.y, ahead.x) * (Drift.ACCESS_HALF + 3.5)
	var base: Vector3 = _floor(at)
	var yaw: float = atan2(-ahead.x, -ahead.y)
	var facing := Basis(Vector3.UP, yaw)
	var holder := Node3D.new()
	add_child(holder)
	var center: Vector3 = base + Vector3.UP * 3.1
	for edge: float in [-2.9, 2.9]:
		var post: Vector3 = base + facing.x * edge
		Parts.box(holder, post + Vector3.UP * 1.8, Vector3(0.22, 4.2, 0.22), Parts.STEEL, 0.0, Vector3(0.0, yaw, 0.0), true)
		Parts.collider(self, post + Vector3.UP * 1.5, Vector3(0.28, 3.4, 0.28))
	Parts.box(holder, center, Vector3(5.8, 1.9, 0.12), Color(0.13, 0.15, 0.17), 0.0, Vector3(0.0, yaw, 0.0), true)
	for k in 12:
		Parts.box(holder, center + facing * Vector3(-2.65 + k * 0.482, -1.08, 0.0), Vector3(0.482, 0.24, 0.16),
			Parts.YELLOW if k % 2 == 0 else Parts.DARK, 0.0, Vector3(0.0, yaw, 0.0))
	_finish(holder)
	var font: Font = load(FONT)
	for line: Array in [["PISTA DE TESTES LG", 0.28, 0.0080, Color(0.96, 0.93, 0.82)], ["DRIFT LIVRE", -0.46, 0.0058, Parts.AMBER]]:
		for face: float in [0.0, PI]:
			var label := Label3D.new()
			label.text = line[0]
			label.font = font
			label.font_size = 96
			label.outline_size = 0
			label.double_sided = false
			label.pixel_size = line[2]
			label.modulate = line[3]
			label.visibility_range_end = 160.0
			var turned: Basis = facing * Basis(Vector3.UP, face)
			label.transform = Transform3D(turned, center + Vector3.UP * float(line[1]) + turned.z * 0.07)
			add_child(label)
			signs.append(label)
