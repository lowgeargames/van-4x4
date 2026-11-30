extends Control
## Desenho de uma tecla ou de um botão do controle Xbox. Só apresentação: os nomes acompanham o
## Input Map do projeto.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")

enum Kind { KEY, FACE, SHOULDER, STICK }

## Ação do Input Map: [teclas, tipo no controle, texto no controle].
const ACTIONS: Dictionary = {
	&"accelerate": [["W"], Kind.SHOULDER, "RT"],
	&"reverse": [["S"], Kind.SHOULDER, "LT"],
	&"steer": [["A", "D"], Kind.STICK, "L"],
	&"handbrake": [["Espaço"], Kind.FACE, "B"],
	&"turbo": [["Shift"], Kind.FACE, "A"],
	&"interact": [["E"], Kind.FACE, "X"],
	&"reset_vehicle": [["R"], Kind.FACE, "Y"],
	&"pause": [["Esc"], Kind.SHOULDER, "Start"],
	&"skip": [["Espaço"], Kind.FACE, "A"],
}
## Cores dos botões de ação do controle Xbox.
const FACE_COLORS: Dictionary = {"A": Color("5fae4e"), "B": Color("c8483c"), "X": Color("3f7fc4"), "Y": Color("e0b02e")}

var kind: Kind = Kind.KEY
var caption: String = ""
var height: float = 40.0


static func create(chip_kind: Kind, text: String, chip_height: float = 40.0) -> Control:
	var chip: Control = (load("res://scripts/ui/key_chip.gd") as GDScript).new()
	chip.height = chip_height
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.set_chip(chip_kind, text)
	return chip


## Fileira de teclas (ou o botão do controle) de uma ação.
static func for_action(action: StringName, gamepad: bool, chip_height: float = 40.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var entry: Array = ACTIONS[action]
	if gamepad:
		row.add_child(create(entry[1], entry[2], chip_height))
	else:
		for key: String in entry[0]:
			row.add_child(create(Kind.KEY, key, chip_height))
	return row


func set_chip(chip_kind: Kind, text: String) -> void:
	kind = chip_kind
	caption = text
	var width: float = height
	if kind == Kind.KEY or kind == Kind.SHOULDER:
		width = maxf(height, ArcadeUi.STRONG.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x + height * 0.6)
	custom_minimum_size = Vector2(width, height)
	size = custom_minimum_size
	queue_redraw()


func _font_size() -> int:
	return roundi(height * 0.55)


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var text_color: Color = ArcadeUi.GRAPHITE
	var radius: float = height * 0.5
	match kind:
		Kind.KEY:
			_plate(Rect2(Vector2(0, 3), size), Color(ArcadeUi.INK, 0.8), height * 0.2)
			_plate(Rect2(Vector2.ZERO, size), ArcadeUi.CREAM, height * 0.2)
		Kind.SHOULDER:
			_plate(Rect2(Vector2(0, 3), size), Color(ArcadeUi.INK, 0.8), radius)
			_plate(Rect2(Vector2.ZERO, size), ArcadeUi.CREAM_DIM, radius)
		Kind.FACE:
			draw_circle(center + Vector2(0, 3), radius, Color(ArcadeUi.INK, 0.8), true, -1.0, true)
			draw_circle(center, radius, FACE_COLORS.get(caption, ArcadeUi.CREAM), true, -1.0, true)
			text_color = ArcadeUi.CREAM
		Kind.STICK:
			draw_circle(center + Vector2(0, 3), radius, Color(ArcadeUi.INK, 0.8), true, -1.0, true)
			draw_circle(center, radius, ArcadeUi.CREAM_DIM, true, -1.0, true)
			draw_circle(center, radius * 0.68, ArcadeUi.GRAPHITE, false, 2.0, true)
	var font: Font = ArcadeUi.STRONG
	var font_size: int = _font_size()
	var width: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline: float = center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(center.x - width * 0.5, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)


func _plate(rect: Rect2, color: Color, corner: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(roundi(corner))
	box.anti_aliasing = true
	draw_style_box(box, rect)
