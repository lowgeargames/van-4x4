extends Button
## Opção de menu só com tipografia: sem caixa. O foco desliza o texto para a direita, muda a cor e
## acende o losango. Mouse, teclado e controle destacam sempre a mesma opção.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const SHIFT: float = 44.0

var _box := StyleBoxEmpty.new()
var _tween: Tween
## Quanto o foco já entrou, de 0 a 1.
var _focus: float = 0.0:
	set(value):
		_focus = value
		_box.content_margin_left = SHIFT * value
		queue_redraw()


static func create(label: String, font_size: int = 44) -> Button:
	var item: Button = (load("res://scripts/ui/menu_item.gd") as GDScript).new()
	item.text = label
	item.add_theme_font_size_override("font_size", font_size)
	return item


func _init() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box.content_margin_right = 24.0
	_box.content_margin_top = 4.0
	_box.content_margin_bottom = 4.0
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, _box)
	add_theme_font_override("font", ArcadeUi.STRONG)
	add_theme_color_override("font_color", ArcadeUi.CREAM)
	for state: String in ["font_focus_color", "font_hover_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, ArcadeUi.AMBER_LIGHT)
	add_theme_color_override("font_pressed_color", ArcadeUi.AMBER)
	add_theme_color_override("font_disabled_color", Color(ArcadeUi.CREAM_DIM, 0.45))
	add_theme_color_override("font_outline_color", Color(ArcadeUi.INK, 0.55))
	add_theme_constant_override("outline_size", 6)


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	focus_entered.connect(_animate.bind(1.0))
	focus_exited.connect(_animate.bind(0.0))
	if has_focus():
		_focus = 1.0


func _draw() -> void:
	if _focus <= 0.01:
		return
	var radius: float = get_theme_font_size("font_size") * 0.22 * (0.4 + 0.6 * _focus)
	ArcadeUi.draw_diamond(self, Vector2(SHIFT * _focus * 0.42, size.y * 0.5), radius, Color(ArcadeUi.AMBER, _focus))


func _on_mouse_entered() -> void:
	if not disabled and focus_mode != Control.FOCUS_NONE:
		grab_focus()


func _animate(target: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not is_inside_tree():
		_focus = target
		return
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, "_focus", target, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
