extends Button
## Linha de opção: nome à esquerda e o valor entre setas à direita. Esquerda e direita trocam o
## valor (teclado, controle ou clique em cada metade); confirmar avança. Mesmo destaque do menu.

signal changed(index: int)

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const WIDTH: float = 960.0
const HEIGHT: float = 52.0
const LABEL_X: float = 44.0
const VALUE_X: float = 420.0
const FONT_SIZE: int = 32

var caption: String = ""
var choices: PackedStringArray = []
var index: int = 0

var _click_x: float = -1.0


static func create(label: String) -> Button:
	var row: Button = (load("res://scripts/ui/option_row.gd") as GDScript).new()
	row.caption = label
	return row


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, empty)
	# O som é o da troca de valor, não o de confirmar.
	set_meta(&"quiet_press", true)


func _ready() -> void:
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	pressed.connect(_on_pressed)


## Troca as opções sem avisar ninguém.
func set_choices(labels: PackedStringArray, selected: int) -> void:
	choices = labels
	index = clampi(selected, 0, maxi(0, labels.size() - 1))
	queue_redraw()


func get_value_text() -> String:
	return choices[index] if index < choices.size() else ""


func step(direction: int) -> void:
	if choices.size() < 2:
		return
	index = posmod(index + direction, choices.size())
	queue_redraw()
	var sounds: Node = ArcadeUi.UiAudio.get_instance()
	if sounds != null:
		sounds.play("slider")
	changed.emit(index)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_click_x = event.position.x
	for pair: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action_pressed(pair[0], true):
			step(pair[1])
			accept_event()


func _on_pressed() -> void:
	# Clique na metade esquerda do valor volta; o resto avança.
	var back: bool = _click_x >= VALUE_X - 40.0 and _click_x < (VALUE_X + size.x) * 0.5
	_click_x = -1.0
	step(-1 if back else 1)


func _draw() -> void:
	var lit: bool = has_focus()
	var color: Color = ArcadeUi.AMBER_LIGHT if lit else ArcadeUi.CREAM
	var middle: float = size.y * 0.5
	var baseline: float = middle + (ArcadeUi.STRONG.get_ascent(FONT_SIZE) - ArcadeUi.STRONG.get_descent(FONT_SIZE)) * 0.5
	if lit:
		ArcadeUi.draw_diamond(self, Vector2(18.0, middle), 9.0, ArcadeUi.AMBER)
	_text(caption, Vector2(LABEL_X if lit else 4.0, baseline), color, ArcadeUi.TEXT)
	var value: String = get_value_text()
	var width: float = ArcadeUi.STRONG.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var center: float = (VALUE_X + size.x) * 0.5
	_text(value, Vector2(center - width * 0.5, baseline), ArcadeUi.AMBER_LIGHT if lit else ArcadeUi.CREAM_DIM, ArcadeUi.STRONG)
	if choices.size() < 2:
		return
	var arrow: Color = ArcadeUi.AMBER if lit else Color(ArcadeUi.CREAM, 0.4)
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(center + side * (size.x - VALUE_X) * 0.5, middle)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(side * 8.0, 0), tip + Vector2(-side * 6.0, -11.0), tip + Vector2(-side * 6.0, 11.0)]), arrow)


func _text(value: String, at: Vector2, color: Color, font: Font) -> void:
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 6, Color(ArcadeUi.INK, 0.55))
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
