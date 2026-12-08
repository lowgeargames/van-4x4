extends Control
## "LG FM · Rádio da Serra" (WP-12E.1): o nome da faixa que começou, rabiscado no canto de cima à
## direita: uma pincelada rasgada, barras de som, o título em destaque e um traço âmbar. Só
## apresentação: quem decide quando aparece é o gerenciador de música.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")

const SECONDS: float = 3.6
const ENTER: float = 0.34
const LEAVE: float = 0.4
const TOP: float = 34.0
## Borda direita do texto (o fundo sangra até o fim da tela).
const RIGHT: float = -36.0
## Título mais largo que isto encolhe: a composição não cresce com nomes longos.
const TITLE_WIDTH: float = 252.0
const TITLE_SIZE: int = 32
const BRAND := "LG FM"
const SLOGAN := "RÁDIO DA SERRA"
const OUTLINE := Color(0.09, 0.045, 0.025, 0.92)

## Tempo de tela que falta (0 = guardada).
var left: float = 0.0

var _title: String = ""
var _artist: String = ""
var _title_size: int = TITLE_SIZE
var _title_width: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O tween é a própria conta do tempo, quadro a quadro: sem interpolar com a física.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func present(title: String, artist: String) -> void:
	_title = title
	_artist = artist
	_title_size = TITLE_SIZE
	_title_width = _width(ArcadeUi.DISPLAY, title, _title_size)
	while _title_width > TITLE_WIDTH and _title_size > 22:
		_title_size -= 1
		_title_width = _width(ArcadeUi.DISPLAY, title, _title_size)
	left = SECONDS
	visible = true
	_place()


func advance(delta: float) -> void:
	if left <= 0.0:
		return
	left -= delta
	if left <= 0.0:
		dismiss()
		return
	_place()


func dismiss() -> void:
	left = 0.0
	visible = false


func get_title() -> String:
	return _title


func _place() -> void:
	# Entra pela borda e sai por ela, sumindo.
	var away: float = 1.0 - clampf(left / LEAVE, 0.0, 1.0)
	modulate.a = 1.0 - away
	position = Vector2(get_viewport_rect().size.x + away * away * 90.0, TOP)
	queue_redraw()


func _width(font: Font, text: String, font_size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


# Quanto de um elemento já entrou (0 a 1), com um leve passar do ponto.
func _arrived(delay: float) -> float:
	var t: float = clampf((SECONDS - left - delay) / ENTER, 0.0, 1.0)
	return 1.0 + 2.4 * pow(t - 1.0, 3.0) + 1.4 * pow(t - 1.0, 2.0)


# A origem fica na borda direita da tela: tudo é medido para a esquerda dela.
func _draw() -> void:
	var slogan_width: float = _width(ArcadeUi.STRONG, SLOGAN, 16)
	var head_width: float = _width(ArcadeUi.DISPLAY, BRAND, 23) + 9.0 + slogan_width
	var block: float = maxf(_title_width, head_width)
	var edge: float = RIGHT - block - 78.0
	_draw_smear(edge, (1.0 - _arrived(0.0)) * -edge)
	_draw_bars(Vector2(RIGHT - block - 44.0 + (1.0 - _arrived(0.05)) * 200.0, 62.0))

	var head := Vector2(RIGHT - slogan_width + (1.0 - _arrived(0.08)) * 220.0, 26.0)
	_text(ArcadeUi.STRONG, head, SLOGAN, 16, ArcadeUi.CREAM, 5)
	_text(ArcadeUi.DISPLAY, head - Vector2(_width(ArcadeUi.DISPLAY, BRAND, 23) + 9.0, 0.0), BRAND, 23, ArcadeUi.AMBER, 6)

	# O título chega por último e um pouco maior, assentando levemente inclinado.
	var pop: float = _arrived(0.12)
	var base := Vector2(RIGHT, 62.0)
	draw_set_transform(base + Vector2((1.0 - pop) * 260.0, 0.0), -0.028, Vector2.ONE * (1.0 + maxf(0.0, 1.0 - pop) * 0.18))
	_text(ArcadeUi.DISPLAY, Vector2(-_title_width, 0.0), _title, _title_size, ArcadeUi.CREAM, 9)
	draw_set_transform(Vector2.ZERO)

	# Traço de pincel: cresce da direita, grosso no começo e some na ponta.
	var stroke: float = (_title_width + 8.0) * clampf(_arrived(0.2), 0.0, 1.0)
	if stroke > 24.0:
		draw_colored_polygon(PackedVector2Array([
			Vector2(RIGHT + 6.0, 67.0), Vector2(RIGHT - stroke * 0.4, 70.5), Vector2(RIGHT - stroke, 76.0),
			Vector2(RIGHT - stroke * 0.55, 75.5), Vector2(RIGHT - stroke * 0.5, 77.5), Vector2(RIGHT - 2.0, 73.5)]), ArcadeUi.AMBER)

	var artist := Vector2(RIGHT - _width(ArcadeUi.STRONG, _artist, 19) + (1.0 - _arrived(0.18)) * 220.0, 96.0)
	_text(ArcadeUi.STRONG, artist, _artist, 19, ArcadeUi.CREAM, 5)


# Mancha rasgada atrás do texto, que se desfaz para a esquerda, com um risco vinho da pintura da van.
func _draw_smear(edge: float, shift: float) -> void:
	var points := PackedVector2Array([
		Vector2(edge, 8.0), Vector2(edge + 64.0, -2.0), Vector2(2.0, -12.0), Vector2(2.0, 104.0),
		Vector2(edge + 98.0, 109.0), Vector2(edge + 44.0, 90.0), Vector2(edge + 90.0, 80.0),
		Vector2(edge + 22.0, 62.0), Vector2(edge + 62.0, 46.0), Vector2(edge + 8.0, 30.0)])
	var alphas: PackedFloat32Array = [0.0, 0.7, 0.9, 0.9, 0.7, 0.0, 0.6, 0.0, 0.5, 0.0]
	var colors := PackedColorArray()
	for i in points.size():
		points[i].x += shift
		colors.append(Color(ArcadeUi.GRAPHITE, alphas[i]))
	draw_polygon(points, colors)
	draw_colored_polygon(PackedVector2Array([
		Vector2(edge + 108.0 + shift, 109.0), Vector2(shift + 2.0, 99.0), Vector2(shift + 2.0, 106.0), Vector2(edge + 132.0 + shift, 113.0)]),
		Color(ArcadeUi.WINE, 0.95))


# Quatro barras inclinadas que dançam enquanto o aviso está na tela.
func _draw_bars(foot: Vector2) -> void:
	var age: float = SECONDS - left
	for i in 4:
		var height: float = 12.0 + 26.0 * absf(sin(age * (7.0 + i * 1.7) + i * 1.9))
		var x: float = foot.x + i * 9.0
		var lean: float = height * 0.28
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, foot.y), Vector2(x + 5.5, foot.y), Vector2(x + 5.5 + lean, foot.y - height), Vector2(x + lean, foot.y - height)]),
			ArcadeUi.AMBER_LIGHT if i % 2 == 0 else ArcadeUi.AMBER)


func _text(font: Font, at: Vector2, text: String, font_size: int, color: Color, outline: int) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, OUTLINE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
