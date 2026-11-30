extends CanvasLayer
## Efeitos na tela (WP-04B), abaixo do HUD: linhas de velocidade nas bordas, barro e gotas na lente.
## Só desenho 2D, sem pós-processamento. O dono é o efeito das rodas da van.

const MAX_MUD: int = 9
const MAX_DROPS: int = 16
const MAX_LINES: int = 30
# Regiões do HUD, em fração da tela, onde nada é pintado: objetivo, velocímetro, avisos de baixo
# e a faixa do alto.
const KEEP_CLEAR: Array[Rect2] = [
	Rect2(0.0, 0.0, 0.37, 0.19), Rect2(0.79, 0.64, 0.21, 0.36), Rect2(0.28, 0.80, 0.44, 0.20), Rect2(0.28, 0.0, 0.44, 0.14),
]
const MUD_COLORS: Array[Color] = [Color(0.27, 0.15, 0.06), Color(0.34, 0.20, 0.09), Color(0.20, 0.11, 0.05)]

@export var speed_lines_enabled: bool = true
@export var lens_dirt_enabled: bool = true
## Velocidades (m/s) em que as linhas começam a aparecer e chegam ao máximo.
@export var speed_lines_range := Vector2(15.0, 34.0)
@export_range(0.0, 1.0) var speed_lines_opacity: float = 0.6

## Intensidade atual das linhas, de 0 a 1.
var line_strength: float = 0.0

var _van: RigidBody3D
var _canvas: Control
var _splats: Array[Dictionary] = []
var _lines: Array[Dictionary] = []
var _focus := Vector2(0.5, 0.45)
var _random := RandomNumberGenerator.new()
var _was_drawing: bool = false


func setup(van: RigidBody3D) -> void:
	_van = van


func _ready() -> void:
	# Camada 0: acima do mundo, abaixo do HUD (1), dos objetivos e da pausa.
	layer = 0
	_random.randomize()
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_effects)
	add_child(_canvas)
	for i in MAX_LINES:
		_lines.append({"angle": 0.0, "travel": _random.randf(), "pace": 1.0})
		_respawn_line(_lines[i])


func mud_count() -> int:
	return _splats.filter(func(s: Dictionary) -> bool: return s.mud).size()


func drop_count() -> int:
	return _splats.size() - mud_count()


func clear() -> void:
	_splats.clear()
	line_strength = 0.0
	_canvas.queue_redraw()


## Manchas de barro; "strength" de 0 a 1 muda o tamanho.
func add_mud(count: int, strength: float) -> void:
	if not lens_dirt_enabled:
		return
	for i in count:
		_make_room(true, MAX_MUD)
		var radius: float = _random.randf_range(22.0, 46.0) * lerpf(0.8, 1.35, strength)
		var at: Vector2 = _spot()
		var outward: Vector2 = (at - Vector2(0.5, 0.5)).normalized()
		var shapes: Array[PackedVector2Array] = [_blob(Vector2.ZERO, radius, 15, 0.45)]
		# Respingos soltos e dois escorridos para fora do centro.
		for k in _random.randi_range(3, 6):
			var away := outward.rotated(_random.randf_range(-1.4, 1.4)) * radius * _random.randf_range(1.2, 2.3)
			shapes.append(_blob(away, radius * _random.randf_range(0.1, 0.28), 7, 0.3))
		for k in 2:
			var direction := outward.rotated(_random.randf_range(-0.5, 0.5))
			var side := direction.orthogonal() * radius * _random.randf_range(0.14, 0.24)
			shapes.append(PackedVector2Array([side, direction * radius * _random.randf_range(1.5, 2.4), -side]))
		_splats.append({"mud": true, "at": at, "shapes": shapes, "radius": radius, "age": 0.0,
			"life": _random.randf_range(1.2, 2.6), "color": MUD_COLORS[_random.randi() % MUD_COLORS.size()]})


## Gotas de água, claras e rápidas.
func add_drops(count: int, strength: float) -> void:
	if not lens_dirt_enabled:
		return
	for i in count:
		_make_room(false, MAX_DROPS)
		var radius: float = _random.randf_range(10.0, 24.0) * lerpf(0.85, 1.3, strength)
		# Gota na lente: oval, com o rastro por onde escorreu.
		var body := _blob(Vector2.ZERO, radius, 14, 0.12)
		for k in body.size():
			body[k].y *= 1.28
		var trail := PackedVector2Array([Vector2(-radius * 0.3, -radius * 0.9), Vector2(0.0, -radius * _random.randf_range(2.2, 3.6)), Vector2(radius * 0.3, -radius * 0.9)])
		_splats.append({"mud": false, "at": _spot(), "shapes": [body, trail], "radius": radius,
			"age": 0.0, "life": _random.randf_range(0.5, 1.3), "fall": _random.randf_range(20.0, 90.0)})


func _make_room(mud: bool, limit: int) -> void:
	var count: int = mud_count() if mud else drop_count()
	if count < limit:
		return
	for i in _splats.size():
		if _splats[i].mud == mud:
			_splats.remove_at(i)
			return


# Um ponto na periferia, fora do HUD.
func _spot() -> Vector2:
	for attempt in 40:
		var at := Vector2(_random.randf_range(0.03, 0.97), _random.randf_range(0.04, 0.96))
		if ((at - Vector2(0.5, 0.52)) / Vector2(0.34, 0.34)).length() < 1.0:
			continue
		if not KEEP_CLEAR.any(func(zone: Rect2) -> bool: return zone.grow(0.025).has_point(at)):
			return at
	return Vector2(0.08, 0.5)


func _blob(center: Vector2, radius: float, points: int, rough: float) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in points:
		shape.append(center + Vector2.from_angle(TAU * i / points) * radius * _random.randf_range(1.0 - rough, 1.0 + rough * 0.5))
	return shape


func _respawn_line(line: Dictionary) -> void:
	line.angle = _random.randf() * TAU
	line.pace = _random.randf_range(0.8, 1.45)
	line.travel = fmod(line.travel, 1.0) * 0.25


func _process(delta: float) -> void:
	if not is_instance_valid(_van):
		return
	var driving: bool = _van.player_input_enabled and not _van.freeze
	for i in range(_splats.size() - 1, -1, -1):
		var splat: Dictionary = _splats[i]
		# Fora da corrida a lente limpa depressa, para não cobrir o relatório.
		splat.age += delta * (1.0 if driving else 4.0)
		if not splat.mud:
			splat.at.y += splat.fall * delta / 1080.0
		if splat.age >= splat.life:
			_splats.remove_at(i)
	_update_lines(delta, driving)
	var drawing: bool = not _splats.is_empty() or line_strength > 0.01
	if drawing or _was_drawing:
		_canvas.queue_redraw()
	_was_drawing = drawing


# A velocidade real manda; o turbo só reforça o que já existe, então parado contra um obstáculo
# nada aparece.
func _update_lines(delta: float, driving: bool) -> void:
	var target: float = 0.0
	var camera: Camera3D = get_viewport().get_camera_3d()
	if speed_lines_enabled and driving and camera != null:
		var flat := Vector3(_van.linear_velocity.x, _van.linear_velocity.y * 0.4, _van.linear_velocity.z)
		var speed: float = flat.length()
		target = smoothstep(speed_lines_range.x, speed_lines_range.y, speed)
		if _van.turbo_active:
			target = minf(1.0, target * 1.35)
		if target > 0.0:
			# O ponto de fuga segue para onde a van vai de verdade; indo contra a câmera, nada.
			var heading: Vector3 = flat / speed
			var facing: float = heading.dot(-camera.global_basis.z)
			target *= smoothstep(0.35, 0.75, facing)
			if facing > 0.35:
				var screen: Vector2 = camera.unproject_position(camera.global_position + heading * 60.0)
				var size: Vector2 = _canvas.size.max(Vector2.ONE)
				_focus = _focus.lerp((screen / size).clamp(Vector2(0.3, 0.25), Vector2(0.7, 0.65)), 1.0 - exp(-6.0 * delta))
	line_strength = lerpf(line_strength, target, 1.0 - exp(-(5.0 if target > line_strength else 8.0) * delta))
	if line_strength <= 0.01:
		return
	for line: Dictionary in _lines:
		line.travel += delta * line.pace * (1.6 + 1.9 * line_strength)
		if line.travel >= 1.0:
			_respawn_line(line)


func _draw_effects() -> void:
	var size: Vector2 = _canvas.size
	var unit: float = size.y / 1080.0
	if line_strength > 0.01:
		var center: Vector2 = _focus * size
		var reach: float = size.length() * 0.5
		var shown: int = int(ceil(MAX_LINES * clampf(0.35 + line_strength * 0.65, 0.0, 1.0)))
		for i in shown:
			var line: Dictionary = _lines[i]
			var direction := Vector2.from_angle(line.angle)
			# Começam longe do centro e aceleram para fora, como o mundo passando.
			var travel: float = line.travel * line.travel
			var near: float = reach * lerpf(0.60, 1.05, travel)
			var far: float = near + reach * (0.04 + 0.13 * line_strength) * (0.4 + line.travel)
			var side: Vector2 = direction.orthogonal() * (1.6 + 3.6 * line.travel) * unit
			var alpha: float = speed_lines_opacity * line_strength * sin(PI * clampf(line.travel, 0.02, 0.98))
			_canvas.draw_polygon(
				PackedVector2Array([center + direction * near, center + direction * far + side, center + direction * far - side]),
				PackedColorArray([Color(1, 1, 1, 0), Color(0.95, 0.97, 1.0, alpha), Color(0.95, 0.97, 1.0, alpha)]))
	for splat: Dictionary in _splats:
		var fade: float = 1.0 - smoothstep(0.55, 1.0, splat.age / splat.life)
		# Estoura ao bater na lente: cresce rápido no primeiro décimo de segundo.
		var pop: float = lerpf(0.55, 1.0, clampf(splat.age / 0.09, 0.0, 1.0))
		_canvas.draw_set_transform(splat.at * size, 0.0, Vector2.ONE * unit * pop)
		if splat.mud:
			var color: Color = splat.color
			for shape: PackedVector2Array in splat.shapes:
				_canvas.draw_colored_polygon(shape, Color(color, 0.86 * fade))
			# Miolo mais grosso, deslocado, para a mancha não ficar chapada.
			var core := PackedVector2Array()
			for point: Vector2 in splat.shapes[0]:
				core.append(point * 0.55 + Vector2(0.12, 0.16) * splat.radius)
			_canvas.draw_colored_polygon(core, Color(color.darkened(0.3), 0.8 * fade))
		else:
			var radius: float = splat.radius
			_canvas.draw_colored_polygon(splat.shapes[1], Color(0.75, 0.90, 0.97, 0.16 * fade))
			_canvas.draw_colored_polygon(splat.shapes[0], Color(0.70, 0.87, 0.95, 0.34 * fade))
			_canvas.draw_arc(Vector2.ZERO, radius * 0.92, 0.2, PI - 0.2, 12, Color(0.12, 0.28, 0.38, 0.40 * fade), radius * 0.16)
			_canvas.draw_circle(Vector2(-0.30, -0.34) * radius, radius * 0.22, Color(1, 1, 1, 0.78 * fade))
	_canvas.draw_set_transform(Vector2.ZERO)
