extends Control
## Cenário 2D animado do menu: serra ao fundo, estrada e a van de serviço.
## Só apresentação; nada aqui participa do gameplay.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")

const SKY_TOP := Color("0f1d24")
const SKY_MID := Color("27434d")
const SKY_HORIZON := Color("e08a4b")
const RIDGE_FAR := Color("1c3a44")
const RIDGE_NEAR := Color("10252c")
const GROUND_TOP := Color("3a2a1c")
const GROUND_BOTTOM := Color("171009")
const ROAD := Color("4d3a27")
const ROAD_EDGE := Color("2a1d12")
const CREAM := Color("efe2c0")
const BLUE := Color("2f5f8f")
const GLASS := Color("1a2d38")
const TIRE := Color("0f1315")
const RIM := Color("8a9396")
const ARCH := Color("0b0f11")

## Velocidade aparente da estrada (px/s); as rodas giram de acordo com ela.
const ROAD_SPEED: float = 300.0
const WHEEL_RADIUS: float = 58.0

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var ground_y: float = h * 0.70
	_draw_sky(w, ground_y)
	_draw_ridge(w, ground_y - 30.0, 240.0, 0.0031, 1.7, 22.0, RIDGE_FAR)
	_draw_ridge(w, ground_y + 10.0, 150.0, 0.0047, 5.2, 55.0, RIDGE_NEAR)
	_draw_ground(w, h, ground_y)
	_draw_van(Vector2(w * 0.69, ground_y + 150.0 + sin(_time * 7.0) * 2.0))
	_draw_hazard_band(w, h)
	# Escurece a esquerda para o título e os botões continuarem legíveis.
	draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(w * 0.62, 0.0), Vector2(w * 0.62, h), Vector2(0.0, h)]),
		PackedColorArray([Color(0.03, 0.05, 0.06, 0.8), Color(0.03, 0.05, 0.06, 0.0), Color(0.03, 0.05, 0.06, 0.0), Color(0.03, 0.05, 0.06, 0.8)])
	)


func _draw_sky(w: float, ground_y: float) -> void:
	var mid_y: float = ground_y * 0.62
	draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, mid_y), Vector2(0.0, mid_y)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_MID, SKY_MID])
	)
	draw_polygon(
		PackedVector2Array([Vector2(0.0, mid_y), Vector2(w, mid_y), Vector2(w, ground_y + 40.0), Vector2(0.0, ground_y + 40.0)]),
		PackedColorArray([SKY_MID, SKY_MID, SKY_HORIZON, SKY_HORIZON])
	)
	draw_circle(Vector2(w * 0.62, ground_y * 0.8), 150.0, Color(1.0, 0.78, 0.35, 0.16))
	draw_circle(Vector2(w * 0.62, ground_y * 0.8), 96.0, Color(1.0, 0.82, 0.45, 0.28))


func _draw_ridge(w: float, base_y: float, amplitude: float, frequency: float, phase: float, speed: float, color: Color) -> void:
	# Vértices presos a uma grade absoluta: a serra desliza sem deformar.
	var step: float = 80.0
	var scroll: float = _time * speed
	var first_index: int = int(floor(scroll / step))
	var shift: float = fmod(scroll, step)
	var points := PackedVector2Array()
	for k in range(-1, int(w / step) + 3):
		var u: float = float(first_index + k) * step * frequency + phase
		var peak: float = 0.55 + 0.30 * sin(u) + 0.15 * sin(u * 2.7 + 1.3)
		points.append(Vector2(float(k) * step - shift, base_y - amplitude * peak))
	points.append(Vector2(w + 2.0 * step, base_y + 60.0))
	points.append(Vector2(-step, base_y + 60.0))
	draw_colored_polygon(points, color)


func _draw_ground(w: float, h: float, ground_y: float) -> void:
	draw_polygon(
		PackedVector2Array([Vector2(0.0, ground_y), Vector2(w, ground_y), Vector2(w, h), Vector2(0.0, h)]),
		PackedColorArray([GROUND_TOP, GROUND_TOP, GROUND_BOTTOM, GROUND_BOTTOM])
	)
	draw_rect(Rect2(0.0, ground_y + 20.0, w, 200.0), ROAD)
	draw_rect(Rect2(0.0, ground_y + 20.0, w, 6.0), ROAD_EDGE)
	draw_rect(Rect2(0.0, ground_y + 214.0, w, 6.0), ROAD_EDGE)
	var spacing: float = 180.0
	var x: float = -fmod(_time * ROAD_SPEED, spacing) - spacing
	while x < w:
		draw_rect(Rect2(x, ground_y + 180.0, 90.0, 8.0), Color(ArcadeUi.IVORY, 0.45))
		x += spacing


func _draw_van(origin: Vector2) -> void:
	var rear_wheel: Vector2 = origin + Vector2(-190.0, -WHEEL_RADIUS)
	var front_wheel: Vector2 = origin + Vector2(190.0, -WHEEL_RADIUS)
	# Sombra, feixe do farol e poeira.
	draw_colored_polygon(_ellipse(origin + Vector2(0.0, 6.0), Vector2(340.0, 16.0)), Color(0.0, 0.0, 0.0, 0.38))
	draw_colored_polygon(
		_at(origin, [Vector2(298.0, -175.0), Vector2(800.0, -235.0), Vector2(800.0, -105.0)]),
		Color(1.0, 0.85, 0.45, 0.10)
	)
	for i in 5:
		var t: float = fmod(_time * 1.6 + float(i) * 0.2, 1.0)
		var dust: Vector2 = origin + Vector2(-250.0 - t * 160.0, -10.0 - t * 40.0)
		draw_circle(dust, 10.0 + t * 26.0, Color(0.78, 0.6, 0.4, 0.28 * (1.0 - t)))
	# Carroceria: parte creme, faixa azul e faixa utilitária laranja.
	draw_colored_polygon(
		_at(origin, [Vector2(-300.0, -150.0), Vector2(-300.0, -272.0), Vector2(135.0, -272.0), Vector2(205.0, -212.0), Vector2(300.0, -192.0), Vector2(300.0, -150.0)]),
		CREAM
	)
	draw_colored_polygon(_at(origin, [Vector2(-300.0, -60.0), Vector2(300.0, -60.0), Vector2(300.0, -150.0), Vector2(-300.0, -150.0)]), BLUE)
	draw_colored_polygon(_at(origin, [Vector2(-300.0, -128.0), Vector2(300.0, -128.0), Vector2(300.0, -104.0), Vector2(-300.0, -104.0)]), ArcadeUi.ORANGE)
	draw_colored_polygon(_at(origin, [Vector2(40.0, -250.0), Vector2(128.0, -250.0), Vector2(182.0, -208.0), Vector2(40.0, -208.0)]), GLASS)
	draw_string(ArcadeUi.FONT, origin + Vector2(-262.0, -172.0), "24/7 REPAIRS", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 40, ArcadeUi.GRAPHITE)
	draw_string(ArcadeUi.FONT, origin + Vector2(-262.0, -222.0), "LG-01", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 30, BLUE)
	# Rack de teto, faróis e para-choques.
	draw_line(origin + Vector2(-240.0, -292.0), origin + Vector2(90.0, -292.0), ARCH, 5.0)
	for post_x in [-240.0, -75.0, 90.0]:
		draw_line(origin + Vector2(post_x, -272.0), origin + Vector2(post_x, -292.0), ARCH, 5.0)
	draw_rect(Rect2(origin + Vector2(286.0, -182.0), Vector2(14.0, 16.0)), ArcadeUi.YELLOW)
	draw_rect(Rect2(origin + Vector2(-300.0, -190.0), Vector2(8.0, 26.0)), Color("d63a2a"))
	draw_rect(Rect2(origin + Vector2(288.0, -84.0), Vector2(24.0, 22.0)), ARCH)
	draw_rect(Rect2(origin + Vector2(-312.0, -84.0), Vector2(24.0, 22.0)), ARCH)
	_draw_wheel(rear_wheel)
	_draw_wheel(front_wheel)


func _draw_wheel(center: Vector2) -> void:
	# Arco da roda: meio disco acima do eixo, por cima da carroceria.
	var arch := PackedVector2Array()
	for i in 17:
		var angle: float = PI + PI * float(i) / 16.0
		arch.append(center + Vector2(cos(angle), sin(angle)) * (WHEEL_RADIUS + 16.0))
	draw_colored_polygon(arch, ARCH)
	draw_circle(center, WHEEL_RADIUS, TIRE)
	draw_circle(center, WHEEL_RADIUS * 0.62, RIM)
	draw_circle(center, 10.0, TIRE)
	var spin: float = _time * ROAD_SPEED / WHEEL_RADIUS
	for i in 5:
		var angle: float = spin + TAU * float(i) / 5.0
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(center + direction * 12.0, center + direction * 34.0, TIRE, 5.0)


func _draw_hazard_band(w: float, h: float) -> void:
	var band: float = 26.0
	draw_rect(Rect2(0.0, h - band, w, band), ArcadeUi.GRAPHITE_DEEP)
	var x: float = -72.0 - fmod(_time * ROAD_SPEED, 72.0)
	while x < w:
		draw_colored_polygon(
			PackedVector2Array([Vector2(x, h), Vector2(x + 36.0, h), Vector2(x + 36.0 + band, h - band), Vector2(x + band, h - band)]),
			ArcadeUi.YELLOW
		)
		x += 72.0


func _at(origin: Vector2, points: Array) -> PackedVector2Array:
	var shifted := PackedVector2Array()
	for point in points:
		shifted.append(origin + point)
	return shifted


func _ellipse(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		var angle: float = TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points
