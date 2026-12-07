extends Control
## Conexão de alimentação (WP-12B): girar o plugue até as chaves coincidirem e encaixar. Sem punição:
## errar só balança o plugue. Analógico/A, arrastar com o mouse ou A/D e setas com E.

signal solved
signal cancelled

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const Sfx = preload("res://audio/repeater_sfx.gd")
const AudioKit = preload("res://audio/audio_kit.gd")

## Folga para considerar alinhado, em radianos.
const TOLERANCE: float = 0.24
const TURN_SPEED: float = 2.6
## Perto do ponto, o giro fica mais fino.
const FINE_ZONE: float = 0.55
const FINE_SPEED: float = 1.4
const MAGNET: float = 9.0
## A tecla que abriu a tela não pode encaixar de imediato.
const GRACE: float = 0.35
const PLUG_TIME: float = 0.55
## A chave da tomada fica no alto.
const TARGET: float = -PI * 0.5
const PINS: Array[float] = [0.55, 2.2, 3.75]
const BOARD := Vector2(940.0, 660.0)
const DIAL := Vector2(470.0, 312.0)
const BUTTON := Rect2(345.0, 506.0, 250.0, 62.0)
const RED := Color(0.9, 0.24, 0.16)
const GREEN := Color(0.3, 0.9, 0.38)

var angle: float = TARGET + 2.4
var aligned: bool = false

var _board: Control
var _hint: Label
var _help: HBoxContainer
var _age: float = 0.0
var _plugging: float = -1.0
var _shake: float = 0.0
var _dragging: bool = false
var _drag_from: float = 0.0
var _gamepad_shown: int = -1
var _tick: AudioStreamPlayer
var _click: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ArcadeUi.build_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(InputDevice.CURSOR_GROUP)
	angle = TARGET + randf_range(1.7, 2.7) * (1.0 if randf() < 0.5 else -1.0)
	var dim := ColorRect.new()
	dim.color = Color(ArcadeUi.GRAPHITE, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_board = Control.new()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.size = BOARD
	_board.draw.connect(_draw_board)
	add_child(_board)
	_title("Conexão de alimentação", 24.0, 40, ArcadeUi.AMBER)
	_hint = _title("", 462.0, 28, ArcadeUi.CREAM)
	_help = HBoxContainer.new()
	_help.alignment = BoxContainer.ALIGNMENT_CENTER
	_help.add_theme_constant_override("separation", 10)
	_help.position = Vector2(0.0, 590.0)
	_help.size = Vector2(BOARD.x, 46.0)
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_help)
	_tick = AudioKit.player(self, Sfx.tick(), &"UI")
	_click = AudioKit.player(self, Sfx.plug(), &"UI")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


## Encaixa se estiver alinhado; senão, só avisa.
func try_plug() -> bool:
	if _plugging >= 0.0 or _age < GRACE:
		return false
	if not aligned:
		_shake = 0.35
		return false
	_plugging = 0.0
	_dragging = false
	angle = TARGET
	AudioKit.shot(_click, -3.0)
	return true


func _process(delta: float) -> void:
	_age += delta
	_shake = maxf(0.0, _shake - delta)
	var screen: Vector2 = get_viewport_rect().size
	var fit: float = minf(1.0, minf(screen.x / (BOARD.x + 80.0), screen.y / (BOARD.y + 60.0)))
	_board.scale = Vector2.ONE * fit
	_board.position = (screen - BOARD * fit) * 0.5
	if _plugging >= 0.0:
		_plugging += delta
		if _plugging >= PLUG_TIME + 0.45:
			set_process(false)
			solved.emit()
	else:
		_turn(delta)
	_refresh()
	_board.queue_redraw()


func _turn(delta: float) -> void:
	var axis: float = clampf(Input.get_axis("steer_left", "steer_right") + Input.get_axis("ui_left", "ui_right"), -1.0, 1.0)
	var off: float = angle_difference(TARGET, angle)
	if absf(axis) > 0.2:
		angle += axis * (FINE_SPEED if absf(off) < FINE_ZONE else TURN_SPEED) * delta
	elif not _dragging and absf(off) < TOLERANCE:
		angle = TARGET + off * exp(-MAGNET * delta)
	var now: bool = absf(angle_difference(TARGET, angle)) <= TOLERANCE
	if now and not aligned:
		AudioKit.shot(_tick, -4.0)
	aligned = now


func _input(event: InputEvent) -> void:
	if _plugging >= 0.0:
		return
	if event.is_action_pressed("ui_cancel"):
		# Esc/B saem daqui sem abrir a pausa (o Start continua pausando).
		get_viewport().set_input_as_handled()
		set_process(false)
		cancelled.emit()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		try_plug()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = _board.get_global_transform().affine_inverse() * (event as InputEventMouseButton).position
		if not event.pressed:
			_dragging = false
		elif BUTTON.has_point(local):
			try_plug()
		else:
			_dragging = true
			_drag_from = (local - DIAL).angle()
	elif event is InputEventMouseMotion and _dragging:
		var spot: Vector2 = _board.get_global_transform().affine_inverse() * (event as InputEventMouseMotion).position
		var now: float = (spot - DIAL).angle()
		angle += angle_difference(_drag_from, now)
		_drag_from = now


func _refresh() -> void:
	if _plugging >= 0.0:
		_hint.text = "Conectado"
	elif _shake > 0.0:
		_hint.text = "Alinhe o encaixe primeiro"
	else:
		_hint.text = "Alinhado: encaixe o plugue" if aligned else "Gire o plugue até a chave amarela"
	var gamepad: bool = InputDevice.gamepad
	if _gamepad_shown == int(gamepad):
		return
	_gamepad_shown = int(gamepad)
	for child: Node in _help.get_children():
		child.queue_free()
	if gamepad:
		_help_group([KeyChip.create(KeyChip.Kind.STICK, "L")], "Girar")
		_help_group([KeyChip.create(KeyChip.Kind.FACE, "A")], "Encaixar")
		_help_group([KeyChip.create(KeyChip.Kind.FACE, "B")], "Voltar")
	else:
		_help_group([KeyChip.create(KeyChip.Kind.KEY, "A"), KeyChip.create(KeyChip.Kind.KEY, "D")], "ou arraste: girar")
		_help_group([KeyChip.create(KeyChip.Kind.KEY, "E")], "Encaixar")
		_help_group([KeyChip.create(KeyChip.Kind.KEY, "Esc")], "Voltar")


func _help_group(chips: Array, text: String) -> void:
	for chip: Control in chips:
		_help.add_child(chip)
	_help.add_child(ArcadeUi.make_label(text + "    ", 24, ArcadeUi.CREAM_DIM))


func _title(text: String, y: float, font_size: int, color: Color) -> Label:
	var label: Label = ArcadeUi.make_label(text, font_size, color, ArcadeUi.STRONG)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0.0, y)
	label.size.x = BOARD.x
	_board.add_child(label)
	return label


# ---- Desenho -------------------------------------------------------------------------------------

func _draw_board() -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.1, 0.11, 0.12, 0.97)
	plate.border_color = ArcadeUi.AMBER
	plate.set_border_width_all(4)
	plate.set_corner_radius_all(14)
	_board.draw_style_box(plate, Rect2(Vector2.ZERO, BOARD))
	# Parafusos do painel.
	for corner: Vector2 in [Vector2(26, 26), Vector2(BOARD.x - 26, 26), Vector2(26, BOARD.y - 26), BOARD - Vector2(26, 26)]:
		_board.draw_circle(corner, 8.0, Color(0.45, 0.46, 0.46))
		_board.draw_line(corner - Vector2(5, 5), corner + Vector2(5, 5), Color(0.15, 0.15, 0.15), 2.5)
	var tone: Color = GREEN if aligned or _plugging >= 0.0 else RED
	var seated: float = clampf(_plugging / PLUG_TIME, 0.0, 1.0) if _plugging >= 0.0 else 0.0
	# Tomada (fixa): flange, aro e o rasgo da chave no alto.
	_board.draw_circle(DIAL, 138.0, Color(0.82, 0.6, 0.12))
	_board.draw_circle(DIAL, 120.0, Color(0.06, 0.065, 0.07))
	_notch(DIAL, TARGET, 138.0, 160.0, ArcadeUi.AMBER_LIGHT)
	for pin: float in PINS:
		var hole: Vector2 = DIAL + Vector2.from_angle(TARGET + pin) * 52.0
		_board.draw_circle(hole, 19.0, Color(0.0, 0.0, 0.0))
		_board.draw_arc(hole, 19.0, 0.0, TAU, 24, Color(0.35, 0.36, 0.37), 3.0)
	# Plugue: aproximado quando encaixado, com a mesma disposição de pinos.
	var jolt := Vector2(sin(_age * 70.0) * 14.0 * _shake, 0.0)
	var center: Vector2 = DIAL + jolt
	var size_factor: float = lerpf(1.16, 1.0, ease(seated, 0.4))
	var cable_end: Vector2 = Vector2(BOARD.x - 40.0, BOARD.y - 190.0)
	_board.draw_polyline(PackedVector2Array([center + Vector2(104.0, 44.0) * size_factor, center + Vector2(230.0, 120.0), cable_end]), Color(0.02, 0.02, 0.025), 34.0, true)
	_board.draw_arc(center, 104.0 * size_factor, 0.0, TAU, 48, tone, 12.0, true)
	_board.draw_circle(center, 97.0 * size_factor, Color(0.17, 0.18, 0.2, 0.82))
	var turned: float = angle
	_notch(center, turned, 98.0 * size_factor, 134.0 * size_factor, ArcadeUi.AMBER)
	for pin: float in PINS:
		var at: Vector2 = center + Vector2.from_angle(turned + pin) * 52.0 * size_factor
		_board.draw_circle(at, 13.0 * size_factor, Color(0.85, 0.72, 0.35))
		_board.draw_circle(at, 6.0 * size_factor, Color(0.45, 0.36, 0.14))
	_board.draw_circle(center, 14.0 * size_factor, tone)
	if seated >= 1.0:
		var flash: float = clampf((_plugging - PLUG_TIME) / 0.45, 0.0, 1.0)
		_board.draw_arc(DIAL, 140.0 + flash * 60.0, 0.0, TAU, 48, Color(GREEN, 1.0 - flash), 8.0, true)
	_lamp(Vector2(130.0, 160.0), "GERADOR", GREEN)
	_lamp(Vector2(130.0, 290.0), "ENCAIXE", tone)
	_lamp(Vector2(130.0, 420.0), "CENTRAL", GREEN if seated >= 1.0 else Color(0.24, 0.26, 0.27))
	var button := StyleBoxFlat.new()
	button.bg_color = Color(0.2, 0.55, 0.25) if aligned else Color(0.22, 0.23, 0.25)
	button.set_corner_radius_all(10)
	_board.draw_style_box(button, BUTTON)
	_board.draw_string(ArcadeUi.STRONG, BUTTON.position + Vector2(0.0, 41.0), "ENCAIXAR", HORIZONTAL_ALIGNMENT_CENTER, BUTTON.size.x, 30, ArcadeUi.CREAM)


func _notch(center: Vector2, direction: float, from: float, to: float, color: Color) -> void:
	var out := Vector2.from_angle(direction)
	var side := out.orthogonal() * 17.0
	_board.draw_colored_polygon(PackedVector2Array([center + out * from - side, center + out * to - side * 0.7,
		center + out * to + side * 0.7, center + out * from + side]), color)


func _lamp(at: Vector2, text: String, color: Color) -> void:
	_board.draw_circle(at, 25.0, Color(0.03, 0.03, 0.035))
	_board.draw_circle(at, 18.0, color)
	_board.draw_circle(at - Vector2(6, 6), 5.0, Color(1, 1, 1, 0.35))
	_board.draw_string(ArcadeUi.STRONG, at + Vector2(-90.0, 58.0), text, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 22, ArcadeUi.CREAM_DIM)
