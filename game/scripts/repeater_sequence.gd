extends Node
## Cenas do repetidor (WP-12B): aproxima do quadro para a conexão e, resolvida, mostra no próprio mundo
## o gerador pegando, a torre acendendo, o monitor acusando a falta de água, o pátio e a captação.
## Câmera própria; a de condução volta como estava. Pulável, e pular aplica o mesmo estado final.

## Conexão abandonada: dá para tentar de novo.
signal cancelled
## Plugue encaixado (antes da cinematográfica).
signal connected
## Controle devolvido, com o repetidor energizado.
signal finished

const SessionController = preload("res://scripts/session_controller.gd")
const VanController = preload("res://scripts/van_controller.gd")
const Puzzle = preload("res://scripts/ui/power_puzzle.gd")
const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")

## Planos fora do repetidor, em metros a partir do centro de cada instalação: [de, alvo, até, abertura].
## É aqui que o pátio e a captação reformados devem ser reenquadrados.
const YARD_SHOT := [Vector3(3.5, 7.5, 2.5), Vector3(-10.0, 1.0, -6.0), Vector3(0.5, 5.8, 0.0), 55.0]
const INTAKE_SHOT := [Vector3(11.0, 7.0, 4.0), Vector3(1.0, 1.8, -9.0), Vector3(7.5, 5.0, 0.5), 55.0]
const FADE: float = 0.18
## Tempo antes de aceitar o pulo, para a tecla do encaixe não pular a cena.
const SKIP_GRACE: float = 0.6
const HUD_LAYERS: Array[String] = ["DrivingHUD", "ObjectiveUI", "StuntRewards"]

## Em uso (conexão ou cinematográfica).
var active: bool = false
var playing: bool = false
var puzzle: Puzzle
var shot_index: int = -1

var _site: Node3D
var _van: VanController
var _controller: SessionController
var _generator: Node3D
var _yard := Vector3.ZERO
var _intake := Vector3.ZERO
var _camera: Camera3D
var _previous: Camera3D
var _hidden: Array[CanvasLayer] = []
var _monitor_processing: bool = false
var _layer: CanvasLayer
var _black: ColorRect
var _bars: Control
var _caption: Label
var _skip_hint: HBoxContainer
var _skip_device: int = -1
var _shots: Array[Dictionary] = []
var _time: float = 0.0
var _total: float = 0.0
var _fired: int = 0
var _tween: Tween


func setup(site: Node3D, van: VanController, controller: SessionController, yard: Vector3, intake: Vector3) -> void:
	_site = site
	_van = van
	_controller = controller
	_yard = yard
	_intake = intake


func _ready() -> void:
	set_process(false)
	set_process_input(false)


## Aproxima do quadro e abre a conexão.
func open_puzzle(generator: Node3D) -> void:
	if active:
		return
	_generator = generator
	_take_over()
	var panel: Vector3 = _site.panel_position()
	var out: Vector3 = (generator.global_position - panel).slide(Vector3.UP).normalized()
	# Pelo lado do quadro em que a van não está.
	var side: Vector3 = out.cross(Vector3.UP)
	if side.dot(_van.global_position - panel) > 0.0:
		side = -side
	var eye: Vector3 = panel + out * 3.4 + side * 2.4 + Vector3.UP * 1.2
	var close := Transform3D(Basis.looking_at(panel + Vector3.UP * 0.1 - eye), eye)
	_move_camera(close, 55.0, 0.6)
	_tween.tween_callback(_show_puzzle)


func _show_puzzle() -> void:
	puzzle = Puzzle.new()
	puzzle.name = "Conexao"
	_layer.add_child(puzzle)
	puzzle.cancelled.connect(_on_cancelled)
	puzzle.solved.connect(_on_solved)


func _on_cancelled() -> void:
	puzzle.queue_free()
	puzzle = null
	_move_camera(_previous.global_transform, _previous.fov, 0.4)
	_tween.tween_callback(func() -> void:
		_release()
		_layer.queue_free()
		cancelled.emit())


func _on_solved() -> void:
	puzzle.queue_free()
	puzzle = null
	_site.show_cable(_site.generator_outlet(_generator))
	_site.play_plug()
	connected.emit()
	_play_film()


## Para tudo e aplica o estado final.
func skip() -> void:
	if not playing:
		return
	_site.power_up_now(_generator)
	_end_film()


func _play_film() -> void:
	playing = true
	_controller.presenting = true
	_bars.show()
	var yard: Array = [_yard + YARD_SHOT[0], _yard + YARD_SHOT[1], _yard + YARD_SHOT[2], _yard + YARD_SHOT[1], YARD_SHOT[3]]
	var intake: Array = [_intake + INTAKE_SHOT[0], _intake + INTAKE_SHOT[1], _intake + INTAKE_SHOT[2], _intake + INTAKE_SHOT[1], INTAKE_SHOT[3]]
	_shots = [
		_shot(_site.shot("gerador", _van.global_position), 2.4, false, "", [[0.2, _site.start_engine.bind(_generator)], [1.35, _site.energize.bind(0)]]),
		_shot(_site.shot("torre"), 3.0, false, "", [[0.35, _site.energize.bind(1)], [0.95, _site.energize.bind(2)],
			[1.55, _site.energize.bind(3)], [2.2, _site.energize.bind(4)]]),
		_shot(_site.shot("monitor"), 3.3, false, "", [[0.35, _site.show_line.bind(0)], [0.85, _site.show_line.bind(1)],
			[1.3, _site.show_line.bind(2)], [1.9, _site.show_line.bind(3)]]),
		_shot(yard, 2.4, true, "Pátio industrial: há um módulo reserva", []),
		_shot(intake, 2.4, true, "Captação: é onde o módulo vai", []),
	]
	_total = 0.0
	shot_index = -1
	_next_shot()
	set_process(true)
	set_process_input(true)


func _shot(view: Array, seconds: float, fade: bool, caption: String, events: Array) -> Dictionary:
	return {"view": view, "seconds": seconds, "fade": fade, "caption": caption, "events": events}


func _next_shot() -> void:
	shot_index += 1
	_time = 0.0
	_fired = 0
	if shot_index >= _shots.size():
		_end_film()
		return
	_caption.text = _shots[shot_index].caption
	_frame(0.0)


func _process(delta: float) -> void:
	_time += delta
	_total += delta
	var current: Dictionary = _shots[shot_index]
	var events: Array = current.events
	while _fired < events.size() and _time >= events[_fired][0]:
		(events[_fired][1] as Callable).call()
		_fired += 1
	_frame(clampf(_time / current.seconds, 0.0, 1.0))
	var dark: float = 0.0
	if current.fade:
		dark = maxf(1.0 - _time / FADE, 1.0 - (current.seconds - _time) / FADE)
	_black.color.a = clampf(dark, 0.0, 1.0)
	_refresh_skip()
	if _time >= current.seconds:
		_next_shot()


func _frame(ratio: float) -> void:
	var view: Array = _shots[shot_index].view
	var eased: float = smoothstep(0.0, 1.0, ratio)
	_camera.fov = view[4]
	_camera.look_at_from_position((view[0] as Vector3).lerp(view[2], eased), (view[1] as Vector3).lerp(view[3], eased), Vector3.UP)


func _input(event: InputEvent) -> void:
	if _total < SKIP_GRACE:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		skip()


func _end_film() -> void:
	set_process(false)
	set_process_input(false)
	playing = false
	shot_index = -1
	_controller.presenting = false
	_bars.hide()
	_black.color.a = 1.0
	_release()
	var layer: CanvasLayer = _layer
	var back: Tween = create_tween()
	back.tween_property(_black, "color:a", 0.0, 0.4)
	back.tween_callback(layer.queue_free)
	finished.emit()


# Guarda o HUD, tira os comandos da van e as façanhas, e passa a imagem para a câmera própria.
func _take_over() -> void:
	active = true
	_van.set_player_input_enabled(false)
	var monitor: Node = get_node_or_null("../../StuntRewards/StuntMonitor")
	if monitor != null:
		_monitor_processing = monitor.is_physics_processing()
		monitor.set_physics_process(false)
	_hidden.clear()
	for layer_name: String in HUD_LAYERS:
		var layer := get_node_or_null("../../" + layer_name) as CanvasLayer
		if layer != null and layer.visible:
			layer.hide()
			_hidden.append(layer)
	_previous = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.far = _previous.far
	_camera.near = _previous.near
	_camera.fov = _previous.fov
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.global_transform = _previous.global_transform
	_camera.make_current()
	_build_overlay()


func _release() -> void:
	_previous.make_current()
	_camera.queue_free()
	_camera = null
	for layer: CanvasLayer in _hidden:
		layer.show()
	_hidden.clear()
	var monitor: Node = get_node_or_null("../../StuntRewards/StuntMonitor")
	if monitor != null:
		monitor.set_physics_process(_monitor_processing)
	_van.set_player_input_enabled(_controller.state == SessionController.State.RUNNING)
	active = false


func _move_camera(to: Transform3D, fov: float, seconds: float) -> void:
	var from: Transform3D = _camera.global_transform
	var from_fov: float = _camera.fov
	_tween = create_tween()
	_tween.tween_method(func(ratio: float) -> void:
		_camera.global_transform = from.interpolate_with(to, ratio)
		_camera.fov = lerpf(from_fov, fov, ratio), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# Tarjas, legenda, "pular" e o véu preto das passagens entre lugares distantes.
func _build_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_bars = Control.new()
	_bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.theme = ArcadeUi.build_theme()
	_layer.add_child(_bars)
	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_black)
	_layer.move_child(_black, 0)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = 0.0 if top else -74.0
		bar.offset_bottom = 74.0 if top else 0.0
		_bars.add_child(bar)
	_caption = ArcadeUi.make_label("", 32, ArcadeUi.CREAM, ArcadeUi.STRONG)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -58.0
	_caption.offset_bottom = -12.0
	_bars.add_child(_caption)
	_skip_hint = HBoxContainer.new()
	_skip_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_hint.offset_left = -190.0
	_skip_hint.offset_top = -62.0
	_skip_hint.add_theme_constant_override("separation", 10)
	_bars.add_child(_skip_hint)
	_skip_device = -1
	_bars.hide()


func _refresh_skip() -> void:
	if _skip_device == int(InputDevice.gamepad):
		return
	_skip_device = int(InputDevice.gamepad)
	for child: Node in _skip_hint.get_children():
		child.queue_free()
	_skip_hint.add_child(KeyChip.create(KeyChip.Kind.FACE, "A") if InputDevice.gamepad else KeyChip.create(KeyChip.Kind.KEY, "E"))
	_skip_hint.add_child(ArcadeUi.make_label("Pular", 26, ArcadeUi.CREAM_DIM))
