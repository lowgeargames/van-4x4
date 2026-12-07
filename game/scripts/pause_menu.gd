extends CanvasLayer
## Pausa da sessão: Continuar, Reiniciar, Controles, Exibição, Áudio e Menu principal, com o
## cenário ao fundo.
## Usa a SessionController existente só para saber se a pausa é permitida. Na exploração livre
## (caminho do controlador vazio) vale assim que o preparo gráfico termina.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuItem = preload("res://scripts/ui/menu_item.gd")
const MenuPage = preload("res://scripts/ui/menu_page.gd")
const Livery = preload("res://scripts/ui/livery.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const SessionController = preload("res://scripts/session_controller.gd")
const AudioSettings = preload("res://scripts/audio_settings.gd")
const DisplaySettings = preload("res://scripts/display_settings.gd")

const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const MARGIN: float = 132.0
## Camadas do HUD, escondidas enquanto a pausa mostra só o cenário.
const HUD_LAYERS: Array[String] = ["DrivingHUD", "ObjectiveUI", "StuntRewards", "SessionUI"]

@export var session_controller_path: NodePath = NodePath("../SessionController")
## Só consultado sem controlador de sessão.
@export var warmup_path: NodePath = NodePath("../VisualWarmup")

var _open: bool = false
var _busy: bool = false
var _root: Control
var _main_view: VBoxContainer
var _resume_button: Button
var _pages: Dictionary = {}
var _page: Control
var _openers: Dictionary = {}
var _transition: Tween
var _hidden_hud: Array[CanvasLayer] = []

@onready var _controller: SessionController = get_node_or_null(session_controller_path) as SessionController


func _ready() -> void:
	# Precisa continuar processando entradas enquanto a árvore está pausada.
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 80
	# Também vale ao abrir a cena direto (F6), sem passar pelo menu principal.
	DisplaySettings.start(get_tree())
	AudioSettings.load_and_apply()
	if _controller == null and not session_controller_path.is_empty():
		push_error("PauseMenu: SessionController não encontrado em " + str(session_controller_path))
	_build_ui()
	_root.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	if _open:
		# Esc/Start alternam; B (ui_cancel) também fecha.
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			if _page != null:
				_close_page()
				var sounds: Node = ArcadeUi.UiAudio.get_instance()
				if sounds != null:
					sounds.cancel()
			else:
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


## A pausa só vale com a contagem, a sessão ou o encerramento encenado; não durante o preparo
## (aquecimento visual) nem com o relatório na tela.
func can_pause() -> bool:
	if _busy or LoadingScreen.is_active():
		return false
	if session_controller_path.is_empty():
		var warmup: Node = get_node_or_null(warmup_path)
		return warmup == null or warmup.is_prepared
	if _controller == null:
		return false
	if _controller.state == SessionController.State.FINISHED:
		# O encerramento encenado também pode ser pausado.
		return _controller.outro != null and _controller.outro.playing
	return _controller.state == SessionController.State.COUNTDOWN or _controller.state == SessionController.State.RUNNING


func open() -> bool:
	if _open or not can_pause():
		return false
	_open = true
	get_tree().paused = true
	_hide_hud()
	_show_main()
	_root.show()
	_fade(_root)
	_resume_button.grab_focus()
	return true


func resume() -> void:
	if not _open:
		return
	if _page != null:
		_close_page()
	_open = false
	_root.hide()
	# O HUD volta antes de a árvore andar, para nada se apagar por estar escondido.
	for layer_node: CanvasLayer in _hidden_hud:
		if is_instance_valid(layer_node):
			layer_node.visible = true
	_hidden_hud.clear()
	get_tree().paused = false


func _hide_hud() -> void:
	_hidden_hud.clear()
	for layer_name: String in HUD_LAYERS:
		var layer_node := get_node_or_null("../" + layer_name) as CanvasLayer
		if layer_node != null and layer_node.visible:
			layer_node.visible = false
			_hidden_hud.append(layer_node)


func restart_session() -> void:
	if _busy:
		return
	_busy = true
	_open = false
	# A recarga acontece com a árvore já liberada; a nova sessão nasce sem pausa.
	get_tree().paused = false
	_root.hide()
	LoadingScreen.restart(get_tree())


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


func _build_ui() -> void:
	_root = Control.new()
	_root.theme = ArcadeUi.build_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_to_group(InputDevice.CURSOR_GROUP)
	add_child(_root)
	var shade := ArcadeUi.make_shade(Vector2(0, 0), Vector2(1, 0),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.92), Color(ArcadeUi.GRAPHITE, 0.72), Color(ArcadeUi.GRAPHITE, 0.22)]),
		PackedFloat32Array([0.0, 0.45, 1.0]))
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# O sombreado também segura o clique para ele não chegar ao jogo.
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(shade)
	_main_view = VBoxContainer.new()
	_main_view.position = Vector2(MARGIN, 130.0)
	_main_view.add_theme_constant_override("separation", 6)
	_root.add_child(_main_view)
	_main_view.add_child(ArcadeUi.make_title("Pausa", 118))
	_main_view.add_child(Livery.create(360.0, 26.0))
	var gap := Control.new()
	gap.custom_minimum_size.y = 52.0
	_main_view.add_child(gap)
	_resume_button = _add_item("Continuar", 58)
	_resume_button.pressed.connect(resume)
	_add_item("Reiniciar").pressed.connect(restart_session)
	for kind: StringName in [MenuPage.CONTROLS, MenuPage.DISPLAY, MenuPage.AUDIO]:
		var item: Button = _add_item(MenuPage.TITLES[kind])
		item.pressed.connect(_open_page.bind(kind))
		_openers[kind] = item
		var page: VBoxContainer = MenuPage.create(kind)
		page.position = Vector2(MARGIN, 130.0)
		page.visible = false
		page.back_requested.connect(_close_page)
		_root.add_child(page)
		_pages[kind] = page
	_add_item("Menu principal").pressed.connect(return_to_menu)


func _add_item(label: String, font_size: int = 42) -> Button:
	var item: Button = MenuItem.create(label, font_size)
	_main_view.add_child(item)
	return item


func _show_main() -> void:
	for page: Control in _pages.values():
		page.hide()
	_page = null
	_main_view.show()
	_main_view.modulate.a = 1.0


func _open_page(kind: StringName) -> void:
	_page = _pages[kind]
	_main_view.hide()
	_page.show()
	_fade(_page)
	_page.focus_first()


## Volta à lista da pausa; os volumes são gravados ao sair da página de áudio.
func _close_page() -> void:
	var kind: StringName = _page.kind
	if kind == MenuPage.AUDIO:
		AudioSettings.save()
	_page.hide()
	_page = null
	_main_view.show()
	_fade(_main_view)
	if _open:
		_openers[kind].grab_focus()


func _fade(target: Control) -> void:
	if _transition != null and _transition.is_valid():
		_transition.custom_step(1.0)
	target.modulate.a = 0.0
	_transition = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_transition.tween_property(target, "modulate:a", 1.0, 0.14)
