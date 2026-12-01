extends CanvasLayer
## "Manter estas configurações?" Sem resposta no prazo, ou com ESC, B ou Start, volta ao anterior:
## uma escolha que deixe a tela inutilizável se desfaz sozinha.

signal answered(keep: bool)

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuItem = preload("res://scripts/ui/menu_item.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const SECONDS: float = 15.0

var remaining: float = SECONDS
var revert_button: Button
var keep_button: Button

var _countdown: Label
var _done: bool = false


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = ArcadeUi.build_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_to_group(InputDevice.CURSOR_GROUP)
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(ArcadeUi.GRAPHITE, 0.93)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)
	var title := ArcadeUi.make_title("Manter estas configurações?", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_countdown = ArcadeUi.make_label("", 32, ArcadeUi.CREAM_DIM)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_countdown)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 72)
	column.add_child(buttons)
	revert_button = MenuItem.create("Reverter", 46)
	keep_button = MenuItem.create("Manter", 46)
	for button: Button in [revert_button, keep_button]:
		buttons.add_child(button)
	revert_button.pressed.connect(answer.bind(false))
	keep_button.pressed.connect(answer.bind(true))
	# O foco não escapa para a tela de trás.
	for pair: Array in [[revert_button, keep_button], [keep_button, revert_button]]:
		var button: Button = pair[0]
		var other: NodePath = button.get_path_to(pair[1])
		button.focus_neighbor_left = other
		button.focus_neighbor_right = other
		button.focus_next = other
		button.focus_previous = other
		button.focus_neighbor_top = NodePath(".")
		button.focus_neighbor_bottom = NodePath(".")
	_update_text()
	# Começa no caminho seguro: confirmar às cegas desfaz.
	revert_button.grab_focus.call_deferred()


func _process(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0:
		answer(false)
		return
	_update_text()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		var sounds: Node = ArcadeUi.UiAudio.get_instance()
		if sounds != null:
			sounds.cancel()
		answer(false)


func answer(keep: bool) -> void:
	if _done:
		return
	_done = true
	set_process(false)
	answered.emit(keep)
	queue_free()


func _update_text() -> void:
	_countdown.text = "Voltando ao anterior em %d s" % ceili(remaining)
