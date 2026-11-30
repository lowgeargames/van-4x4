extends CanvasLayer
## HUD do plantão (WP-03E): o chamado durante o preparo, um objetivo com uma referência, um destino
## na tela (com seta quando está de lado ou atrás), avisos curtos e, perto da vaga, a ação no lugar
## do marcador. O velocímetro e o painel de façanhas mantêm seu espaço.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const SessionController = preload("res://scripts/session_controller.gd")
const Mission = preload("res://scripts/plantao_mission.gd")
const Point = preload("res://scripts/plantao_point.gd")

# A partir desta distância a instrução da vaga substitui o marcador.
const NEAR_DISTANCE: float = 20.0
const EDGE: float = 24.0

@export var mission_path: NodePath = ^"../Plantao"
@export var controller_path: NodePath = ^"../SessionController"
@export var van_path: NodePath = ^"../VanPrototype"
@export var warmup_path: NodePath = ^"../VisualWarmup"
@export var speedometer_path: NodePath = ^"../DrivingHUD/Panel"

var _panel: PanelContainer
var _step: Label
var _objective: Label
var _reference: Label
var _marker: Label
var _banner: PanelContainer
var _banner_text: Label
var _action: PanelContainer
var _action_text: Label
var _progress: ProgressBar
var _briefing: CanvasLayer
var _banner_time: float = 0.0
var _gamepad: bool = false

@onready var _mission: Mission = get_node_or_null(mission_path) as Mission
@onready var _controller: SessionController = get_node_or_null(controller_path) as SessionController
@onready var _van: RigidBody3D = get_node_or_null(van_path) as RigidBody3D
@onready var _warmup: Node = get_node_or_null(warmup_path)
@onready var _speedometer: Control = get_node_or_null(speedometer_path) as Control


func _ready() -> void:
	layer = 2
	if _mission == null or _controller == null or _van == null:
		push_error("PlantaoHud: missão, controlador ou van ausente.")
		set_process(false)
		return
	var theme: Theme = ArcadeUi.build_theme()
	_build_panel(theme)
	_build_marker(theme)
	_build_banner(theme)
	_build_action(theme)
	_build_briefing(theme)
	_mission.message_posted.connect(show_message)
	_process(0.0)


func _input(event: InputEvent) -> void:
	# Só escolhe o nome do botão conforme o último dispositivo usado.
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_gamepad = true
	elif event is InputEventKey and event.pressed:
		_gamepad = false


func show_message(text: String, seconds: float) -> void:
	_banner_text.text = text
	_banner_time = seconds


func _process(delta: float) -> void:
	var prepared: bool = _warmup == null or _warmup.is_prepared
	_briefing.visible = not prepared
	var state: int = _controller.state
	var playing: bool = prepared and state == SessionController.State.RUNNING
	var finished: bool = state == SessionController.State.FINISHED
	_panel.visible = prepared and (playing or finished or state == SessionController.State.COUNTDOWN)
	_banner_time = maxf(_banner_time - delta, 0.0)
	_banner.visible = prepared and _banner_time > 0.0
	var stage: Dictionary = _mission.get_stage()
	var point: Point = _mission.get_current_point() as Point
	if finished:
		_step.text = "PLANTÃO DA SERRA"
		_objective.text = "Abastecimento restabelecido."
		_reference.text = "Veja o manômetro da bomba."
	elif stage.is_empty():
		_step.text = "PLANTÃO DA SERRA"
		_objective.text = Mission.BRIEFING
		_reference.text = ""
	else:
		_step.text = "PLANTÃO DA SERRA · %d/%d" % [Mission.ORDER.find(_mission.get_current_service()) + 1, Mission.ORDER.size()]
		_objective.text = stage.objective
		_reference.text = stage.reference
	if not playing or point == null:
		_marker.hide()
		_action.hide()
		return
	var flat: Vector3 = point.global_position - _van.global_position
	var distance: float = Vector2(flat.x, flat.z).length()
	if distance <= NEAR_DISTANCE:
		_marker.hide()
		_show_action(point)
	else:
		_action.hide()
		_update_marker(point.global_position + Vector3.UP * float(stage.marker_height), String(stage.marker), distance)


func _show_action(point: Point) -> void:
	var key: String = "X" if _gamepad else "E"
	var inside: bool = point.is_van_nearby()
	var slow: bool = point.get_horizontal_speed() <= point.stopped_speed
	var ratio: float = point.get_repair_progress()
	var bar: bool = false
	match point.kind:
		Point.Kind.PASS:
			_action_text.text = "Passe junto ao quadro para ler a falha"
		Point.Kind.STOP:
			bar = inside and slow
			_action_text.text = "Embarcando o módulo..." if bar else "Reduza e pare na faixa"
		Point.Kind.HOLD:
			bar = inside and slow
			if not bar:
				_action_text.text = "Pare na faixa e segure %s para instalar" % key
			elif ratio > 0.0:
				_action_text.text = "Instalando... continue segurando %s" % key
			else:
				_action_text.text = "Segure %s para instalar o módulo" % key
	_progress.visible = bar
	_progress.value = ratio
	_action.show()


func _update_marker(target: Vector3, caption: String, distance: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_marker.hide()
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var local: Vector3 = camera.global_transform.affine_inverse() * target
	var behind: bool = camera.is_position_behind(target)
	var projected: Vector2 = Vector2.ZERO if behind else camera.unproject_position(target)
	var side: int = 0
	if behind:
		side = 1 if local.x >= 0.0 else -1
		projected = Vector2(screen.x if side > 0 else 0.0, screen.y * 0.45)
	elif projected.x < 0.0 or projected.x > screen.x:
		side = 1 if projected.x > screen.x else -1
	var text: String = "%s · %d m" % [caption, roundi(distance)]
	if side > 0:
		text += "  ›"
	elif side < 0:
		text = "‹  " + text
	if _marker.text != text:
		_marker.text = text
		_marker.reset_size()
	_marker.show()
	var size: Vector2 = _marker.size
	var place := Vector2(
		clampf(projected.x - size.x * 0.5, EDGE, maxf(EDGE, screen.x - size.x - EDGE)),
		clampf(projected.y - size.y * 0.5, 110.0, maxf(110.0, screen.y - size.y - EDGE)))
	# O destino nunca cobre o painel do objetivo, o aviso nem o velocímetro.
	for reserved: Control in [_panel, _banner]:
		if reserved.visible and Rect2(place, size).intersects(reserved.get_global_rect().grow(12.0)):
			place.y = reserved.get_global_rect().end.y + 16.0
	if _speedometer != null and _speedometer.is_visible_in_tree():
		var dial: Rect2 = _speedometer.get_global_rect().grow(18.0)
		if Rect2(place, size).intersects(dial):
			place.y = dial.position.y - size.y
	_marker.position = place


func _build_panel(theme: Theme) -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.theme = theme
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = Vector2(EDGE, EDGE)
	add_child(_panel)
	var column: VBoxContainer = _column(_panel, 22, 12, 2)
	_step = ArcadeUi.make_label("", 24, ArcadeUi.ORANGE)
	_objective = _wrapped("", 36, ArcadeUi.IVORY, 580.0)
	_reference = _wrapped("", 24, ArcadeUi.MUTED, 580.0)
	column.add_child(_step)
	column.add_child(_objective)
	column.add_child(_reference)


func _build_marker(theme: Theme) -> void:
	_marker = ArcadeUi.make_label("", 30, ArcadeUi.YELLOW)
	_marker.name = "ObjectiveMarker"
	_marker.theme = theme
	var box := StyleBoxFlat.new()
	box.bg_color = Color(ArcadeUi.GRAPHITE, 0.86)
	box.border_width_bottom = 3
	box.border_color = ArcadeUi.ORANGE
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 4.0
	_marker.add_theme_stylebox_override("normal", box)
	_marker.hide()
	add_child(_marker)


func _build_banner(theme: Theme) -> void:
	var holder: CenterContainer = _centered(Control.PRESET_TOP_WIDE, 200.0, 330.0)
	_banner = PanelContainer.new()
	_banner.name = "Banner"
	_banner.theme = theme
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_banner)
	_banner_text = _wrapped("", 38, ArcadeUi.YELLOW, 760.0)
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column(_banner, 26, 12, 0).add_child(_banner_text)
	_banner.hide()


func _build_action(theme: Theme) -> void:
	var holder: CenterContainer = _centered(Control.PRESET_BOTTOM_WIDE, -230.0, -60.0)
	_action = PanelContainer.new()
	_action.name = "Action"
	_action.theme = theme
	_action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_action)
	var column: VBoxContainer = _column(_action, 26, 12, 8)
	_action_text = ArcadeUi.make_label("", 36, ArcadeUi.IVORY)
	_action_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action_text.custom_minimum_size.x = 620.0
	column.add_child(_action_text)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(620.0, 16.0)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.16, 0.21, 0.23)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ArcadeUi.MINT
	_progress.add_theme_stylebox_override("background", back)
	_progress.add_theme_stylebox_override("fill", fill)
	column.add_child(_progress)
	_action.hide()


# O chamado aparece sobre a tela de preparo, para ser lido enquanto o mundo carrega.
func _build_briefing(theme: Theme) -> void:
	_briefing = CanvasLayer.new()
	_briefing.layer = 101
	add_child(_briefing)
	var column := VBoxContainer.new()
	column.theme = theme
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 640.0
	column.add_theme_constant_override("separation", 6)
	_briefing.add_child(column)
	var title: Label = ArcadeUi.make_label("PLANTÃO DA SERRA", 34, ArcadeUi.ORANGE)
	var text: Label = ArcadeUi.make_label(Mission.BRIEFING, 44, ArcadeUi.IVORY)
	for label: Label in [title, text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)


func _centered(preset: Control.LayoutPreset, top: float, bottom: float) -> CenterContainer:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(preset)
	holder.offset_top = top
	holder.offset_bottom = bottom
	add_child(holder)
	return holder


func _column(parent: Control, side: int, vertical: int, separation: int) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + edge, side)
	for edge: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, vertical)
	parent.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", separation)
	margin.add_child(column)
	return column


func _wrapped(text: String, font_size: int, color: Color, width: float) -> Label:
	var label: Label = ArcadeUi.make_label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	return label
