extends CanvasLayer
## HUD da missão: o objetivo em uma linha com o progresso, uma confirmação breve quando uma etapa
## termina, o losango do destino e a ação contextual perto da vaga. Não muda nenhuma regra.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const ObjectiveMarker = preload("res://scripts/ui/objective_marker.gd")
const InteractionPrompt = preload("res://scripts/ui/interaction_prompt.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const SessionController = preload("res://scripts/session_controller.gd")
const Mission = preload("res://scripts/plantao_mission.gd")
const Point = preload("res://scripts/plantao_point.gd")

const CORNER := Vector2(52.0, 40.0)
## O losango some entre estas distâncias do destino, em metros.
const MARKER_FAR: float = 16.0
const MARKER_NEAR: float = 7.0
## A instrução inicial fica este tempo na tela.
const BRIEFING_TIME: float = 7.0

## Etapas desenhadas como losangos ao lado do número.
class Progress extends Control:
	var done: int = 0
	var total: int = 4

	func _draw() -> void:
		for i in total:
			var center := Vector2(10.0 + i * 24.0, size.y * 0.5 + 1.0)
			ArcadeUi.draw_diamond(self, center + Vector2(0, 2), 9.0, ArcadeUi.INK)
			var color: Color = ArcadeUi.AMBER if i < done else (ArcadeUi.CREAM if i == done else Color(ArcadeUi.CREAM, 0.32))
			ArcadeUi.draw_diamond(self, center, 8.0 if i <= done else 6.0, color)


@export var mission_path: NodePath = ^"../Plantao"
@export var controller_path: NodePath = ^"../SessionController"
@export var van_path: NodePath = ^"../VanPrototype"
@export var warmup_path: NodePath = ^"../VisualWarmup"
@export var speedometer_path: NodePath = ^"../DrivingHUD/Panel"

var _panel: Control
var _step: Label
var _progress: Progress
var _objective: Label
var _note: Label
var _marker: ObjectiveMarker
var _prompt: InteractionPrompt
var _note_time: float = 0.0
var _note_tween: Tween
var _entry: Tween
var _tracked: String = ""
var _briefed: bool = false

@onready var _mission: Mission = get_node_or_null(mission_path) as Mission
@onready var _controller: SessionController = get_node_or_null(controller_path) as SessionController
@onready var _van: RigidBody3D = get_node_or_null(van_path) as RigidBody3D
@onready var _warmup: Node = get_node_or_null(warmup_path)
@onready var _speedometer: Control = get_node_or_null(speedometer_path) as Control


func _ready() -> void:
	layer = 2
	# Depois da câmera, para o losango não ficar um quadro atrasado.
	process_priority = 50
	if _mission == null or _controller == null or _van == null:
		push_error("PlantaoHud: missão, controlador ou van ausente.")
		set_process(false)
		return
	var theme: Theme = ArcadeUi.build_theme()
	_build_panel(theme)
	_marker = ObjectiveMarker.new()
	_marker.name = "ObjectiveMarker"
	_marker.hide()
	add_child(_marker)
	_prompt = InteractionPrompt.new()
	_prompt.name = "Action"
	_prompt.theme = theme
	add_child(_prompt)
	_mission.message_posted.connect(show_message)
	_process(0.0)


## Confirmação breve sob o objetivo.
func show_message(text: String, seconds: float) -> void:
	_note.text = text
	_note_time = seconds
	if _note_tween != null and _note_tween.is_valid():
		_note_tween.kill()
	_note.modulate.a = 0.0
	_note_tween = create_tween()
	_note_tween.tween_property(_note, "modulate:a", 1.0, 0.25)


func _process(delta: float) -> void:
	var prepared: bool = _warmup == null or _warmup.is_prepared
	var state: int = _controller.state
	var playing: bool = prepared and state == SessionController.State.RUNNING
	var finished: bool = state == SessionController.State.FINISHED
	_panel.visible = prepared and (playing or finished or state == SessionController.State.COUNTDOWN)
	if playing and not _briefed:
		_briefed = true
		show_message(Mission.BRIEFING, BRIEFING_TIME)
	_update_note(delta)
	var point: Point = _mission.get_current_point()
	if finished:
		_set_objective(Mission.ORDER.size(), Mission.FINAL_MESSAGE)
		_note.modulate.a = 0.0
	elif point != null:
		_set_objective(Mission.ORDER.find(_mission.get_current_service()), _mission.get_objective_text())
	if not playing or point == null:
		_marker.hide()
		_prompt.dismiss()
		return
	_update_marker(delta)
	_update_prompt()


func _set_objective(done: int, text: String) -> void:
	var shown: int = mini(done + 1, Mission.ORDER.size())
	_step.text = "%02d / %02d" % [shown, Mission.ORDER.size()]
	if _progress.done != done:
		_progress.done = done
		_progress.queue_redraw()
	if _objective.text == text:
		return
	_objective.text = text
	if _entry != null and _entry.is_valid():
		_entry.kill()
	_objective.modulate.a = 0.0
	_objective.position.x = -18.0
	_entry = create_tween().set_parallel(true)
	_entry.tween_property(_objective, "modulate:a", 1.0, 0.3)
	_entry.tween_property(_objective, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_note(delta: float) -> void:
	if _note_time <= 0.0:
		return
	_note_time -= delta
	if _note_time <= 0.0:
		_note_tween = create_tween()
		_note_tween.tween_property(_note, "modulate:a", 0.0, 0.4)


func _update_marker(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var target: Variant = _mission.get_marker_target()
	if camera == null or target == null:
		_marker.hide()
		return
	var spot: Vector3 = target
	var flat: Vector3 = spot - _van.global_position
	var distance: float = Vector2(flat.x, flat.z).length()
	var strength: float = clampf((distance - MARKER_NEAR) / (MARKER_FAR - MARKER_NEAR), 0.0, 1.0)
	if strength <= 0.0:
		_marker.hide()
		return
	var service: String = _mission.get_current_service()
	if service != _tracked or not _marker.visible:
		_tracked = service
		_marker.snap()
	_marker.show()
	_marker.modulate.a = strength
	var reserved: Array[Rect2] = [_panel.get_global_rect()]
	if _speedometer != null and _speedometer.is_visible_in_tree():
		reserved.append(_speedometer.get_global_rect())
		var legend := _speedometer.get_node_or_null("../Legend") as Control
		if legend != null:
			reserved.append(legend.get_global_rect())
	_marker.track(camera, spot, reserved, delta)


func _update_prompt() -> void:
	var action: Dictionary = _mission.get_prompt()
	if action.is_empty():
		_prompt.dismiss()
		return
	var key: StringName = action.key
	_prompt.present(action.text, key, key != &"" and InputDevice.gamepad, action.ratio)


func _build_panel(theme: Theme) -> void:
	_panel = Control.new()
	_panel.name = "Panel"
	_panel.theme = theme
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = CORNER
	_panel.size = Vector2(620.0, 140.0)
	add_child(_panel)
	var shade := ArcadeUi.make_shade(Vector2(0.5, 0.5), Vector2(1.0, 0.5),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.52), Color(ArcadeUi.GRAPHITE, 0.26), Color(ArcadeUi.GRAPHITE, 0.0)]),
		PackedFloat32Array([0.0, 0.55, 1.0]), true)
	shade.position = Vector2(-300.0, -150.0)
	shade.size = Vector2(1000.0, 400.0)
	_panel.add_child(shade)
	_step = ArcadeUi.make_label("", 26, ArcadeUi.AMBER, ArcadeUi.STRONG)
	_panel.add_child(_step)
	_progress = Progress.new()
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.position = Vector2(96.0, 0.0)
	_progress.size = Vector2(104.0, 32.0)
	_panel.add_child(_progress)
	var line := Control.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(0.0, 36.0)
	_panel.add_child(line)
	_objective = ArcadeUi.make_label("", 40, ArcadeUi.CREAM, ArcadeUi.STRONG)
	line.add_child(_objective)
	_note = ArcadeUi.make_label("", 28, ArcadeUi.CREAM_DIM)
	_note.position = Vector2(0.0, 90.0)
	_note.modulate.a = 0.0
	_panel.add_child(_note)
