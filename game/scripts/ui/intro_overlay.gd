extends CanvasLayer
## Acompanha a apresentação da van: começa quando a tela de preparo sai, mostra um lembrete discreto
## e deixa pular com uma confirmação. Só avisa que acabou depois de o botão ser solto, para ele
## não virar comando da van.

signal done

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")

const HINT_DELAY: float = 0.9
## Se a soltura se perder (janela sem foco, pausa), a partida segue mesmo assim.
const RELEASE_LIMIT: float = 1.5

## A câmera de condução com prepare_intro() já chamado.
var camera: Node
## Reinício: o lembrete aparece de imediato.
var short: bool = false

var _hint: HBoxContainer
var _hint_gamepad: bool = false
var _time: float = 0.0
var _held: InputEvent
var _finished: bool = false
var _since_finish: float = 0.0


func _ready() -> void:
	layer = 5
	camera.intro_finished.connect(func() -> void: _finished = true)
	_build_hint()


func _process(delta: float) -> void:
	if not LoadingScreen.is_covering() and not _finished:
		camera.start_intro()
		_time += delta
	var shown: float = clampf((_time - (0.0 if short else HINT_DELAY)) * 2.5, 0.0, 0.85)
	_hint.modulate.a = 0.0 if _finished or _held != null else shown
	if _hint_gamepad != InputDevice.gamepad:
		_build_hint()
	if _finished:
		_since_finish += delta
		if _held == null or _since_finish >= RELEASE_LIMIT:
			set_process(false)
			done.emit()
			queue_free()


func _input(event: InputEvent) -> void:
	if _held != null:
		if not event.is_pressed() and _same_control(event, _held):
			_held = null
			get_viewport().set_input_as_handled()
		return
	if _finished or LoadingScreen.is_covering() or not event.is_pressed() or event.is_echo():
		return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if click or event.is_action(&"ui_accept"):
		_held = event
		camera.skip_intro()
		get_viewport().set_input_as_handled()


func _same_control(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return a.keycode == b.keycode and a.physical_keycode == b.physical_keycode
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return a.button_index == b.button_index
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index
	return false


func _build_hint() -> void:
	if _hint != null:
		_hint.queue_free()
	_hint_gamepad = InputDevice.gamepad
	_hint = KeyChip.for_action(&"skip", _hint_gamepad, 34.0)
	_hint.add_child(ArcadeUi.make_label("pular", 26, ArcadeUi.CREAM, ArcadeUi.STRONG))
	_hint.theme = ArcadeUi.build_theme()
	_hint.modulate.a = 0.0
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -56.0
	_hint.offset_bottom = -44.0
	_hint.offset_left = _hint.offset_right
	_hint.offset_top = _hint.offset_bottom
	add_child(_hint)
