extends CanvasLayer
## Pausa da sessão: Continuar, Reiniciar, Menu principal e Sair.
## Usa a SessionController existente só para saber se a pausa é permitida.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const SessionController = preload("res://scripts/session_controller.gd")

const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"

@export var session_controller_path: NodePath = NodePath("../SessionController")

var _open: bool = false
var _busy: bool = false
var _resume_button: Button
var _root: Control

@onready var _controller: SessionController = get_node_or_null(session_controller_path) as SessionController


func _ready() -> void:
	# Precisa continuar processando entradas enquanto a árvore está pausada.
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 80
	if _controller == null:
		push_error("PauseMenu: SessionController não encontrado em " + str(session_controller_path))
	_build_ui()
	_root.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	if _open:
		# Esc/Start alternam; B (ui_cancel) também fecha.
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			resume()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if open():
			get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	# Rede de segurança: a árvore nunca deve continuar pausada sem o menu.
	if _open and is_inside_tree():
		get_tree().paused = false
	_open = false


func is_open() -> bool:
	return _open


## A pausa só vale com a contagem ou a sessão em andamento; não durante o preparo
## (aquecimento visual) nem depois do fim, quando o relatório assume.
func can_pause() -> bool:
	if _controller == null or _busy:
		return false
	return _controller.state == SessionController.State.COUNTDOWN or _controller.state == SessionController.State.RUNNING


func open() -> bool:
	if _open or not can_pause():
		return false
	_open = true
	get_tree().paused = true
	_root.show()
	_resume_button.grab_focus()
	return true


func resume() -> void:
	if not _open:
		return
	_open = false
	_root.hide()
	get_tree().paused = false


func restart_session() -> void:
	if _busy:
		return
	_busy = true
	_open = false
	# A recarga acontece com a árvore já liberada; a nova sessão nasce sem pausa.
	get_tree().paused = false
	var error: Error = get_tree().reload_current_scene()
	if error != OK:
		push_error("PauseMenu: não foi possível reiniciar a sessão: " + error_string(error))
		_busy = false
		_open = true
		get_tree().paused = true


func return_to_menu() -> void:
	if _busy:
		return
	_busy = true
	_open = false
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	if error != OK:
		push_error("PauseMenu: não foi possível abrir o menu principal: " + error_string(error))
		_busy = false
		_open = true
		get_tree().paused = true


func quit_game() -> void:
	get_tree().quit()


func _build_ui() -> void:
	_root = Control.new()
	_root.theme = ArcadeUi.build_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.06, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 44)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	column.add_child(ArcadeUi.make_label("PAUSA", 96, ArcadeUi.YELLOW))
	column.add_child(ArcadeUi.make_label("SERVIÇO EM ESPERA", 28, ArcadeUi.MUTED))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 18.0)
	column.add_child(spacer)
	_resume_button = _add_button(column, "CONTINUAR", resume, true)
	_add_button(column, "REINICIAR", restart_session)
	_add_button(column, "MENU PRINCIPAL", return_to_menu)
	_add_button(column, "SAIR", quit_game)


func _add_button(parent: Control, text: String, action: Callable, primary: bool = false) -> Button:
	var button := ArcadeUi.make_button(text, primary, 480.0)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
