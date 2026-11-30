extends Control
## O destino na tela: um losango âmbar que pulsa de leve sobre o lugar real. Fora da tela (ao
## lado, acima ou atrás), encosta na borda certa com uma ponta indicando a direção.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")

const RADIUS: float = 15.0
const SIZE: float = 56.0
## Distância mínima das bordas quando o destino está fora da tela.
const MARGIN := Vector2(64.0, 64.0)
## Quanto a diferença entre estar dentro e fora da tela demora a se desfazer.
const SETTLE: float = 14.0

## Verdadeiro quando o losango está na borda, apontando para fora.
var off_screen: bool = false
## Direção na tela quando fora dela (y para baixo).
var direction := Vector2.ZERO

var _time: float = 0.0
var _blend := Vector2.ZERO
var _placed: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * SIZE


## O próximo posicionamento vai direto ao lugar (destino novo ou marcador que reaparece).
func snap() -> void:
	_placed = false


## Centro atual do losango, na tela.
func get_center() -> Vector2:
	return position + size * 0.5


## Ponto da tela para um destino, dado em coordenadas da câmera (x direita, y cima, z para trás).
## Devolve [posição, direção]; direção zero quando o destino aparece na tela. É contínuo quando o
## destino passa para trás: de lado fica na borda lateral e, às costas, embaixo.
static func locate(local: Vector3, projected: Vector2, screen: Vector2) -> Array:
	var safe := Rect2(MARGIN, screen - MARGIN * 2.0)
	var in_front: bool = local.z < -0.1
	if in_front and safe.has_point(projected):
		return [projected, Vector2.ZERO]
	var way := Vector2(local.x, -local.y + maxf(local.z, 0.0))
	way = way.normalized() if way.length() > 0.001 else Vector2.DOWN
	var half: Vector2 = safe.size * 0.5
	var reach: float = minf(half.x / maxf(absf(way.x), 0.0001), half.y / maxf(absf(way.y), 0.0001))
	return [screen * 0.5 + way * reach, way]


## Segue o destino. "reserved" são as áreas do HUD que o losango não pode cobrir.
func track(camera: Camera3D, target: Vector3, reserved: Array[Rect2], delta: float) -> void:
	var screen: Vector2 = get_viewport_rect().size
	var local: Vector3 = camera.global_transform.affine_inverse() * target
	var projected: Vector2 = camera.unproject_position(target) if local.z < -0.1 else Vector2.ZERO
	var found: Array = locate(local, projected, screen)
	var goal: Vector2 = found[0]
	direction = found[1]
	var outside: bool = direction != Vector2.ZERO
	for area: Rect2 in reserved:
		var keep_out: Rect2 = area.grow(SIZE * 0.5)
		if keep_out.has_point(goal):
			goal.y = keep_out.position.y if keep_out.get_center().y > screen.y * 0.5 else keep_out.end.y
	if _placed and outside != off_screen:
		_blend = get_center() - goal
	if not _placed:
		_blend = Vector2.ZERO
		_placed = true
	off_screen = outside
	_blend *= exp(-delta * SETTLE)
	position = goal + _blend - size * 0.5
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var beat: float = (sin(_time * 3.4) + 1.0) * 0.5
	var radius: float = RADIUS * (1.0 + beat * 0.1)
	# Um halo que se abre e some, devagar.
	var wave: float = fmod(_time, 1.8) / 1.8
	var halo := ArcadeUi.diamond_points(center, RADIUS * (1.2 + wave * 0.9))
	halo.append(halo[0])
	draw_polyline(halo, Color(ArcadeUi.AMBER_LIGHT, (1.0 - wave) * 0.45), 2.0, true)
	ArcadeUi.draw_diamond(self, center + Vector2(0, 3), radius + 4.0, Color(ArcadeUi.INK, 0.45))
	ArcadeUi.draw_diamond(self, center, radius + 3.5, Color(ArcadeUi.GRAPHITE, 0.9))
	ArcadeUi.draw_diamond(self, center, radius, ArcadeUi.AMBER)
	ArcadeUi.draw_diamond(self, center, radius * 0.34, ArcadeUi.CREAM)
	if off_screen:
		var side: Vector2 = direction.orthogonal()
		var base: Vector2 = center + direction * (radius + 9.0)
		var tip := PackedVector2Array([base + direction * 11.0, base + side * 9.0, base - side * 9.0])
		draw_colored_polygon(tip, ArcadeUi.AMBER)
		tip.append(tip[0])
		draw_polyline(tip, Color(ArcadeUi.GRAPHITE, 0.9), 2.0, true)
