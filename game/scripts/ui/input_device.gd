extends Node
## Qual dispositivo o jogador está usando (para mostrar a tecla ou o botão certo) e quando o cursor
## do mouse aparece: só em telas com botões e enquanto se usa o mouse ou o teclado.
## Um único nó sob a raiz, instalado pelo tema, como o dos sons de interface.

signal changed(gamepad: bool)

## As telas com botões entram neste grupo.
const CURSOR_GROUP := &"ui_cursor"
const STICK_THRESHOLD: float = 0.5
const MOUSE_THRESHOLD: float = 3.0

static var _instance: Node
static var gamepad: bool = false


static func install() -> void:
	if is_instance_valid(_instance):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or Engine.is_editor_hint():
		return
	_instance = (load("res://scripts/ui/input_device.gd") as GDScript).new()
	_instance.name = "InputDevice"
	tree.root.add_child.call_deferred(_instance)


static func get_instance() -> Node:
	return _instance if is_instance_valid(_instance) else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


## Controle conectado não é controle em uso: só a desconexão do último muda o dispositivo (para o
## teclado), porque a legenda não pode seguir mostrando botões de um controle que sumiu.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and gamepad and Input.get_connected_joypads().is_empty():
		_set_gamepad(false)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_set_gamepad(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > STICK_THRESHOLD:
		# Ruído de analógico fica abaixo do limite; gatilhos e direcional só passam com movimento firme.
		_set_gamepad(true)
	elif event is InputEventKey and event.pressed:
		_set_gamepad(false)
	elif event is InputEventMouseButton and event.pressed:
		_set_gamepad(false)
	elif event is InputEventMouseMotion and event.relative.length() > MOUSE_THRESHOLD:
		_set_gamepad(false)


func _process(_delta: float) -> void:
	var wanted: Input.MouseMode = Input.MOUSE_MODE_HIDDEN
	if not gamepad:
		for node: Node in get_tree().get_nodes_in_group(CURSOR_GROUP):
			var control := node as Control
			if control != null and control.is_visible_in_tree():
				wanted = Input.MOUSE_MODE_VISIBLE
				break
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted


func _set_gamepad(value: bool) -> void:
	if gamepad == value:
		return
	gamepad = value
	changed.emit(value)
