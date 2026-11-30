extends Control
## Velocidade e turbo, sem painel: número grande, uma faixa inclinada como a pintura da van e um
## sombreado suave por trás. Só apresentação: não consulta entradas nem escreve na van.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")

enum Turbo { READY, ACTIVE, RECHARGING, BLOCKED }

const SPEED_SIZE: int = 92
const SPEED_RIGHT: float = 296.0
const BASELINE: float = 112.0
const GAUGE := Rect2(70.0, 130.0, 292.0, 13.0)
const SLANT: float = 0.55

var _speed: int = 0
var _energy: float = 1.0
var _mode: Turbo = Turbo.READY
var _time: float = 0.0
## Instante do último acionamento, para o brilho de arranque.
var _kick: float = 0.0
var _hint: HBoxContainer
var _hint_gamepad: bool = false
var _shade: TextureRect


func _ready() -> void:
	_shade = ArcadeUi.make_shade(Vector2(0.5, 0.5), Vector2(1.0, 0.5),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.5), Color(ArcadeUi.GRAPHITE, 0.26), Color(ArcadeUi.GRAPHITE, 0.0)]),
		PackedFloat32Array([0.0, 0.55, 1.0]), true)
	_shade.show_behind_parent = true
	_shade.position = Vector2(-40.0, -40.0)
	_shade.size = Vector2(500.0, 280.0)
	add_child(_shade)


func set_speed(kmh: float) -> void:
	var value: int = roundi(kmh)
	if value != _speed:
		_speed = value
		queue_redraw()


func get_speed_text() -> String:
	return str(_speed)


func set_turbo(ratio: float, mode: Turbo) -> void:
	if is_equal_approx(ratio, _energy) and mode == _mode:
		return
	if mode == Turbo.ACTIVE and _mode != Turbo.ACTIVE:
		_kick = 1.0
	_energy = ratio
	_mode = mode
	queue_redraw()


## Lembrete contextual do botão do turbo, mostrado só no começo.
func set_hint(shown: bool, gamepad: bool) -> void:
	if _hint != null and (not shown or gamepad != _hint_gamepad):
		_hint.queue_free()
		_hint = null
	if shown and _hint == null:
		_hint_gamepad = gamepad
		_hint = KeyChip.for_action(&"turbo", gamepad, 32.0)
		_hint.add_child(ArcadeUi.make_label("turbo", 24, ArcadeUi.CREAM, ArcadeUi.STRONG))
		_hint.alignment = BoxContainer.ALIGNMENT_END
		_hint.position = Vector2(GAUGE.end.x - 220.0, GAUGE.end.y + 12.0)
		_hint.size = Vector2(220.0, 34.0)
		add_child(_hint)


func _process(delta: float) -> void:
	if _mode == Turbo.ACTIVE or _mode == Turbo.RECHARGING or _kick > 0.0:
		_time += delta
		_kick = maxf(0.0, _kick - delta * 3.0)
		queue_redraw()


func _draw() -> void:
	var number: String = str(_speed)
	var width: float = ArcadeUi.DISPLAY.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, SPEED_SIZE).x
	var at := Vector2(SPEED_RIGHT - width, BASELINE)
	draw_string(ArcadeUi.DISPLAY, at + Vector2(4, 4), number, HORIZONTAL_ALIGNMENT_LEFT, -1, SPEED_SIZE, ArcadeUi.INK)
	draw_string(ArcadeUi.DISPLAY, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, SPEED_SIZE, ArcadeUi.CREAM)
	var unit := Vector2(SPEED_RIGHT + 14.0, BASELINE - 4.0)
	draw_string(ArcadeUi.STRONG, unit + Vector2(0, 2), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ArcadeUi.INK)
	draw_string(ArcadeUi.STRONG, unit, "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ArcadeUi.CREAM_DIM)

	var bar: Rect2 = GAUGE.grow_individual(0.0, _kick * 4.0, 0.0, _kick * 4.0)
	draw_colored_polygon(_slanted(bar.grow(3.0), 1.0), Color(ArcadeUi.GRAPHITE, 0.6))
	var fill: Color = ArcadeUi.AMBER
	match _mode:
		Turbo.ACTIVE:
			fill = ArcadeUi.AMBER_LIGHT.lerp(Color.WHITE, (sin(_time * 14.0) + 1.0) * 0.12 + _kick * 0.4)
		Turbo.RECHARGING:
			fill = Color(ArcadeUi.CREAM_DIM, 0.55 + (sin(_time * 4.0) + 1.0) * 0.12)
		Turbo.BLOCKED:
			fill = Color(ArcadeUi.CREAM_DIM, 0.4)
	if _energy > 0.004:
		draw_colored_polygon(_slanted(bar, _energy), fill)
	for i in range(1, 4):
		var x: float = bar.position.x + bar.size.x * i / 4.0
		draw_line(Vector2(x + bar.size.y * SLANT, bar.position.y), Vector2(x, bar.end.y), Color(ArcadeUi.GRAPHITE, 0.7), 2.0, true)
	# Friso vinho por baixo, a assinatura da pintura.
	var trim := Rect2(bar.position.x + 40.0, GAUGE.end.y + 5.0, bar.size.x - 40.0, 4.0)
	draw_colored_polygon(_slanted(trim, 1.0), ArcadeUi.WINE)


# Paralelogramo inclinado, preenchido da esquerda até "fraction".
func _slanted(rect: Rect2, fraction: float) -> PackedVector2Array:
	var lean: float = rect.size.y * SLANT
	var length: float = rect.size.x * fraction
	return PackedVector2Array([
		Vector2(rect.position.x + lean, rect.position.y), Vector2(rect.position.x + length + lean, rect.position.y),
		Vector2(rect.position.x + length, rect.end.y), Vector2(rect.position.x, rect.end.y)])
