extends Control
## Ação contextual junto à parte de baixo da tela: a tecla (ou o botão) dentro de um anel que enche
## com o andamento real, e o nome da ação. Só aparece quando a ação está disponível.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")

const RING: float = 40.0
const HEIGHT: float = 96.0
const GAP: float = 22.0
## Distância da base da tela.
const BOTTOM: float = 150.0

var _label: Label
var _chip: HBoxContainer
var _key_state: String = ""
var _ratio: float = 0.0
var _shown: bool = false
var _fade: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = ArcadeUi.make_label("", 36, ArcadeUi.CREAM, ArcadeUi.STRONG)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector2(HEIGHT + GAP, 0.0)
	_label.size.y = HEIGHT
	add_child(_label)
	modulate.a = 0.0
	visible = false


func get_text() -> String:
	return _label.text


func get_ratio() -> float:
	return _ratio


func is_shown() -> bool:
	return _shown


## "key_action" vazio: a ação não pede botão (só parar).
func present(text: String, key_action: StringName, gamepad: bool, ratio: float) -> void:
	var state: String = "%s:%s" % [key_action, gamepad]
	if state != _key_state:
		_key_state = state
		if _chip != null:
			_chip.queue_free()
			_chip = null
		if key_action != &"":
			_chip = KeyChip.for_action(key_action, gamepad, 48.0)
			add_child(_chip)
	if _chip != null:
		_chip.reset_size()
		_chip.position = Vector2.ONE * HEIGHT * 0.5 - _chip.size * 0.5
	if _label.text != text:
		_label.text = text
		_label.reset_size()
		_label.size.y = HEIGHT
	if not is_equal_approx(_ratio, ratio):
		_ratio = ratio
		queue_redraw()
	var width: float = HEIGHT + GAP + _label.size.x
	var screen: Vector2 = get_viewport_rect().size
	position = Vector2((screen.x - width) * 0.5, screen.y - BOTTOM - HEIGHT)
	size = Vector2(width, HEIGHT)
	_set_shown(true)


func dismiss() -> void:
	_set_shown(false)


func _set_shown(value: bool) -> void:
	if value == _shown:
		return
	_shown = value
	if _fade != null and _fade.is_valid():
		_fade.kill()
	visible = true
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0 if value else 0.0, 0.16)
	if not value:
		_fade.tween_callback(hide)


func _draw() -> void:
	var center: Vector2 = Vector2.ONE * HEIGHT * 0.5
	draw_circle(center, RING + 6.0, Color(ArcadeUi.GRAPHITE, 0.6), true, -1.0, true)
	draw_arc(center, RING, 0.0, TAU, 64, Color(ArcadeUi.CREAM, 0.25), 6.0, true)
	if _ratio > 0.001:
		draw_arc(center, RING, -PI * 0.5, -PI * 0.5 + TAU * _ratio, 64, ArcadeUi.AMBER, 7.0, true)
	if _chip == null:
		ArcadeUi.draw_diamond(self, center, 13.0, ArcadeUi.AMBER)
