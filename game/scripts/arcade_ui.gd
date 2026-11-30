extends RefCounted
## Paleta e tema Oficina Arcade do menu principal e da pausa.
## Valores iguais aos de session_results.tscn e arcade_speedometer.gd.

const GRAPHITE := Color("182126")
const GRAPHITE_DEEP := Color("0d1316")
const IVORY := Color("fff3d6")
const YELLOW := Color("ffc83d")
const ORANGE := Color("ff742e")
const MINT := Color("65d6be")
const MUTED := Color("a9b6b7")
const FONT: Font = preload("res://assets/ui/fonts/BarlowCondensed-Bold.ttf")
const UiAudio = preload("res://audio/ui_audio.gd")

const BUTTON_COLORS: Array[String] = [
	"font_color", "font_hover_color", "font_focus_color",
	"font_pressed_color", "font_hover_pressed_color",
]


## Os atalhos de interface da engine não trazem A e B do controle: sem isto o direcional move o
## foco, mas nada confirma nem volta.
static func ensure_gamepad_actions() -> void:
	for pair: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.button_index = pair[1]
		event.device = -1
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)


static func build_theme() -> Theme:
	ensure_gamepad_actions()
	# Quem monta uma interface garante os sons dela.
	UiAudio.install()
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 30
	theme.set_color("font_color", "Label", IVORY)
	theme.set_font_size("font_size", "Button", 34)
	for color_name in BUTTON_COLORS:
		theme.set_color(color_name, "Button", IVORY)
	theme.set_color("font_disabled_color", "Button", MUTED)
	theme.set_stylebox("normal", "Button", _button_box(Color(0.16, 0.21, 0.23), ORANGE))
	theme.set_stylebox("hover", "Button", _button_box(Color(0.26, 0.32, 0.34), YELLOW))
	theme.set_stylebox("pressed", "Button", _button_box(Color(0.26, 0.32, 0.34), YELLOW))
	theme.set_stylebox("disabled", "Button", _button_box(Color(0.12, 0.16, 0.18), Color(0.3, 0.34, 0.36)))
	theme.set_stylebox("focus", "Button", _focus_box(YELLOW))
	# Botão principal (Jogar, Continuar): herda de Button e muda só o que precisa.
	theme.set_type_variation("PrimaryButton", "Button")
	for color_name in BUTTON_COLORS:
		theme.set_color(color_name, "PrimaryButton", GRAPHITE)
	theme.set_stylebox("normal", "PrimaryButton", _button_box(YELLOW, ORANGE))
	theme.set_stylebox("hover", "PrimaryButton", _button_box(Color("ffe08a"), ORANGE))
	theme.set_stylebox("pressed", "PrimaryButton", _button_box(Color("ffe08a"), ORANGE))
	theme.set_stylebox("focus", "PrimaryButton", _focus_box(IVORY))
	theme.set_stylebox("panel", "PanelContainer", _panel_box())
	# Controles deslizantes de volume.
	theme.set_stylebox("slider", "HSlider", _track_box(Color(0.16, 0.21, 0.23)))
	theme.set_stylebox("grabber_area", "HSlider", _track_box(ORANGE))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _track_box(YELLOW))
	theme.set_stylebox("focus", "HSlider", _focus_box(YELLOW))
	var grabber := _grabber_texture()
	theme.set_icon("grabber", "HSlider", grabber)
	theme.set_icon("grabber_highlight", "HSlider", grabber)
	theme.set_icon("grabber_disabled", "HSlider", grabber)
	return theme


static func make_label(text: String, font_size: int, color: Color = IVORY) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func make_button(text: String, primary: bool = false, min_width: float = 440.0) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(min_width, 72.0)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	return button


static func _button_box(background: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.content_margin_left = 28.0
	box.content_margin_top = 12.0
	box.content_margin_right = 28.0
	box.content_margin_bottom = 12.0
	box.border_width_bottom = 4
	box.border_color = border
	return box


static func _track_box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box


static func _grabber_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, YELLOW)
	gradient.set_color(1, YELLOW)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 20
	texture.height = 44
	return texture


static func _focus_box(border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	box.set_border_width_all(3)
	box.border_color = border
	return box


static func _panel_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(GRAPHITE, 0.97)
	box.border_width_left = 6
	box.border_color = ORANGE
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	box.shadow_size = 12
	return box
