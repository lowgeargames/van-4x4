extends RefCounted
## Identidade visual do Van 4x4: cores da LG-01 (vinho, creme, grafite e âmbar), fontes, tema e as
## peças que todas as telas repetem. Menu, pausa, HUD, preparo e resultados partem daqui.

const CREAM := Color("f6ead2")
const CREAM_DIM := Color("d9c9a8")
const AMBER := Color("f4a62a")
const AMBER_LIGHT := Color("ffd27c")
const WINE := Color("8e262c")
const WINE_DEEP := Color("43141a")
const GRAPHITE := Color("17120f")
## Sombra quente das letras sobre o cenário.
const INK := Color(0.07, 0.035, 0.02, 0.72)

## Títulos e números grandes: letreiro gordo dos anos 70, como o das vans da época.
const DISPLAY: Font = preload("res://assets/ui/fonts/Shrikhand-Regular.ttf")
## Texto corrido e destaques: grotesca inspirada em placas de estrada.
const TEXT: Font = preload("res://assets/ui/fonts/Barlow-Medium.ttf")
const STRONG: Font = preload("res://assets/ui/fonts/Barlow-SemiBold.ttf")

const UiAudio = preload("res://audio/ui_audio.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")

static var _theme: Theme


## Os atalhos de interface da engine não trazem A e B do controle: sem isto o direcional move o
## foco, mas nada confirma nem volta.
static func ensure_gamepad_actions() -> void:
	for pair: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.button_index = pair[1]
		event.device = -1
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)


## Tema compartilhado. Quem monta uma interface garante também os sons e a leitura do dispositivo.
static func build_theme() -> Theme:
	ensure_gamepad_actions()
	UiAudio.install()
	InputDevice.install()
	if _theme != null:
		return _theme
	var theme := Theme.new()
	theme.default_font = TEXT
	theme.default_font_size = 28
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("font_shadow_color", "Label", INK)
	theme.set_constant("shadow_offset_x", "Label", 0)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_constant("shadow_outline_size", "Label", 4)
	theme.set_stylebox("slider", "HSlider", _bar(Color(CREAM, 0.2)))
	theme.set_stylebox("grabber_area", "HSlider", _bar(CREAM_DIM))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _bar(AMBER))
	theme.set_stylebox("focus", "HSlider", StyleBoxEmpty.new())
	theme.set_icon("grabber", "HSlider", _diamond_texture(30, CREAM))
	theme.set_icon("grabber_highlight", "HSlider", _diamond_texture(38, AMBER_LIGHT))
	theme.set_icon("grabber_disabled", "HSlider", _diamond_texture(30, CREAM_DIM))
	theme.set_stylebox("scroll", "VScrollBar", _bar(Color(CREAM, 0.12), 3))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", _bar(Color(AMBER, 0.8), 3))
	_theme = theme
	return theme


static func make_label(text: String, font_size: int, color: Color = CREAM, font: Font = null) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font != null:
		label.add_theme_font_override("font", font)
	return label


## Letreiro: fonte de destaque com uma sombra deslocada, como pintura em lataria.
static func make_title(text: String, font_size: int, color: Color = CREAM, depth: Color = WINE_DEEP) -> Label:
	var label := make_label(text, font_size, color, DISPLAY)
	var offset: int = maxi(3, roundi(font_size * 0.045))
	label.add_theme_color_override("font_shadow_color", depth)
	label.add_theme_constant_override("shadow_offset_x", offset)
	label.add_theme_constant_override("shadow_offset_y", offset)
	label.add_theme_constant_override("shadow_outline_size", 0)
	return label


## Sombreado em degradê, para o texto continuar legível sobre qualquer cenário.
static func make_shade(from: Vector2, to: Vector2, colors: PackedColorArray, offsets: PackedFloat32Array, radial: bool = false) -> TextureRect:
	var gradient := Gradient.new()
	gradient.colors = colors
	gradient.offsets = offsets
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL if radial else GradientTexture2D.FILL_LINEAR
	texture.fill_from = from
	texture.fill_to = to
	texture.width = 256
	texture.height = 144
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Losango de cantos arredondados: o mesmo do marcador de destino, do foco e das estrelas.
static func diamond_points(center: Vector2, radius: float, rounding: float = 0.3) -> PackedVector2Array:
	var tips: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	var points := PackedVector2Array()
	for i in 4:
		var tip: Vector2 = tips[i] * radius
		var before: Vector2 = tip.lerp(tips[(i + 3) % 4] * radius, rounding)
		var after: Vector2 = tip.lerp(tips[(i + 1) % 4] * radius, rounding)
		for k in 5:
			var t: float = k / 4.0
			points.append(center + before.lerp(tip, t).lerp(tip.lerp(after, t), t))
	return points


static func draw_diamond(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points := diamond_points(center, radius)
	canvas.draw_colored_polygon(points, color)
	points.append(points[0])
	canvas.draw_polyline(points, color, 1.0, true)


static func format_thousands(value: int) -> String:
	var text: String = str(absi(value))
	var index: int = text.length() - 3
	while index > 0:
		text = text.insert(index, ".")
		index -= 3
	return ("-" if value < 0 else "") + text


static func format_decimal(value: float, digits: int = 1) -> String:
	return ("%.*f" % [digits, value]).replace(".", ",")


## "4 min 05 s" ou "38 s".
static func format_time(seconds: float) -> String:
	var whole: int = int(seconds)
	var minutes: int = floori(whole / 60.0)
	return "%d min %02d s" % [minutes, whole % 60] if minutes > 0 else "%d s" % whole


static func _bar(color: Color, half: int = 3) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(half)
	box.content_margin_top = half
	box.content_margin_bottom = half
	box.content_margin_left = half
	box.content_margin_right = half
	return box


# Pegador dos controles deslizantes, desenhado uma vez numa textura pequena.
static func _diamond_texture(size: int, color: Color) -> ImageTexture:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half: float = size * 0.5
	for y in size:
		for x in size:
			var d: float = (absf(x + 0.5 - half) + absf(y + 0.5 - half)) / half
			var pixel := color
			pixel.a = clampf((1.0 - d) * half * 0.8, 0.0, 1.0)
			image.set_pixel(x, y, pixel)
	return ImageTexture.create_from_image(image)
