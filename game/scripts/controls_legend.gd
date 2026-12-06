extends PanelContainer
## Legenda fixa dos controles (WP-10), no canto inferior direito, junto do velocímetro. Mostra as teclas
## ou os botões do dispositivo em uso e só se reconstrói quando `InputDevice` avisa que ele mudou.
## Só apresentação: não lê entradas nem escreve na van.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")

## Ação do Input Map, texto, destaque (0 comum, 1 turbo, 2 recuperação).
const ITEMS: Array = [
	[&"accelerate", "Acelerar", 0], [&"reverse", "Frear / ré", 0], [&"steer", "Direção", 0],
	[&"turbo", "Turbo", 1], [&"handbrake", "Freio de mão", 0], [&"reset_vehicle", "Recuperar", 2],
]
const CHIP: float = 30.0
const TEXT_SIZE: int = 21

## Quantas vezes a legenda foi (re)montada: só muda quando o dispositivo muda.
var build_count: int = 0

var _grid: GridContainer
var _built_for: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = ArcadeUi.build_theme()
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -40.0
	offset_bottom = -24.0
	# Âncora no canto: a caixa cresce para dentro da tela conforme o conteúdo.
	offset_left = offset_right
	offset_top = offset_bottom
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(ArcadeUi.GRAPHITE, 0.46)
	plate.set_corner_radius_all(12)
	plate.set_content_margin_all(7)
	plate.anti_aliasing = true
	add_theme_stylebox_override("panel", plate)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 4)
	add_child(_grid)
	var device: Node = InputDevice.get_instance()
	if device != null:
		device.changed.connect(_on_device_changed)
	else:
		# O singleton entra no próximo quadro (add_child adiado): liga assim que existir.
		_connect_later.call_deferred()
	_build()


func _connect_later() -> void:
	var device: Node = InputDevice.get_instance()
	if device != null and not device.changed.is_connected(_on_device_changed):
		device.changed.connect(_on_device_changed)
	_build()


func _on_device_changed(_gamepad: bool) -> void:
	_build()


func _build() -> void:
	var wanted: int = 1 if InputDevice.gamepad else 0
	if wanted == _built_for:
		return
	_built_for = wanted
	build_count += 1
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for item: Array in ITEMS:
		_grid.add_child(_cell(item[0], item[1], item[2]))


func _cell(action: StringName, text: String, emphasis: int) -> Control:
	var cell := PanelContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(9)
	box.set_content_margin_all(3)
	box.content_margin_left = 6
	box.content_margin_right = 8
	box.anti_aliasing = true
	var color: Color = ArcadeUi.CREAM_DIM
	var chip_size: float = CHIP
	var text_size: int = TEXT_SIZE
	match emphasis:
		1:
			# Turbo: o que os jogadores não achavam. Placa âmbar, tecla e texto maiores.
			box.bg_color = Color(ArcadeUi.AMBER, 0.28)
			box.border_color = ArcadeUi.AMBER
			box.set_border_width_all(2)
			color = ArcadeUi.AMBER_LIGHT
			chip_size = CHIP + 4.0
			text_size = TEXT_SIZE + 2
		2:
			# Recuperação: moldura creme discreta, fácil de achar quando a van trava.
			box.bg_color = Color(ArcadeUi.WINE, 0.34)
			box.border_color = Color(ArcadeUi.CREAM, 0.7)
			box.set_border_width_all(2)
			color = ArcadeUi.CREAM
		_:
			box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	cell.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.add_child(KeyChip.for_action(action, InputDevice.gamepad, chip_size))
	var label: Label = ArcadeUi.make_label(text, text_size, color, ArcadeUi.STRONG)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	cell.add_child(row)
	return cell
