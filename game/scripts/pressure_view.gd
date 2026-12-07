extends Node
## Enquadramento da pressurização (WP-12D): enquanto a mangueira está ligada, uma câmera fixa mostra o
## manômetro, o conjunto com o módulo, a mangueira e a van, não importa como ela parou. Entra e sai
## suave a partir da câmera de condução; o painel de condução dá lugar ao medidor de pressão.

const Meter = preload("res://scripts/ui/pressure_meter.gd")
const Pump = preload("res://scripts/pump_challenge.gd")

## Em relação ao centro da captação.
const EYE := Vector3(6.0, 5.0, -7.0)
const TARGET := Vector3(-3.6, 1.9, -17.6)
const FOV: float = 55.0
const ENTER: float = 0.55
const LEAVE: float = 0.4

## A câmera da cena está em uso.
var active: bool = false

var _pump: Pump
var _camera: Camera3D
var _previous: Camera3D
var _layer: CanvasLayer
var _hud: CanvasLayer
var _blend: float = 0.0
var _tween: Tween


func setup(pump: Pump) -> void:
	_pump = pump


func _ready() -> void:
	set_process(false)


func open() -> void:
	if _camera == null:
		_previous = get_viewport().get_camera_3d()
		_camera = Camera3D.new()
		_camera.near = _previous.near
		_camera.far = _previous.far
		_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_camera)
		_blend = 0.0
		_place()
		_camera.make_current()
		_hud = get_node_or_null("../../DrivingHUD") as CanvasLayer
		if _hud != null:
			_hud.hide()
		set_process(true)
	active = true
	_close_meter()
	_layer = CanvasLayer.new()
	add_child(_layer)
	var meter := Meter.new()
	meter.pump = _pump
	_layer.add_child(meter)
	_move(1.0, ENTER)


## Volta suave para a câmera de condução (mangueira solta, van reposicionada).
func close() -> void:
	if not active:
		return
	active = false
	_close_meter()
	_move(0.0, LEAVE)
	_tween.tween_callback(cut)


## Devolve a câmera na hora (a cinematográfica final assume em seguida).
func cut() -> void:
	if _camera == null:
		return
	active = false
	_close_meter()
	if _tween != null:
		_tween.kill()
	_previous.make_current()
	_camera.queue_free()
	_camera = null
	if _hud != null:
		_hud.show()
	set_process(false)


func _process(_delta: float) -> void:
	_place()


# Entre a câmera de condução, que continua se movendo, e o enquadramento fixo.
func _place() -> void:
	var origin: Vector3 = _pump.global_position
	var framed := Transform3D(Basis.looking_at(TARGET - EYE), origin + EYE)
	_camera.global_transform = _previous.global_transform.interpolate_with(framed, _blend)
	_camera.fov = lerpf(_previous.fov, FOV, _blend)


func _move(to: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_blend", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _close_meter() -> void:
	if _layer != null:
		_layer.queue_free()
		_layer = null
