extends CanvasLayer

const VanController = preload("res://scripts/van_controller.gd")
const ArcadeSpeedometer = preload("res://scripts/arcade_speedometer.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")

## O lembrete do turbo some no primeiro uso ou depois deste tempo com a van liberada.
const HINT_TIME: float = 12.0

@export var van_path: NodePath = NodePath("../VanPrototype")

var _text_elapsed: float = 0.0
var _hint_left: float = HINT_TIME
@onready var _van: VanController = get_node_or_null(van_path) as VanController
@onready var _instrument: ArcadeSpeedometer = $Panel


func _ready() -> void:
	InputDevice.install()
	if _van == null:
		push_error("DrivingHUD: van_path deve apontar para a van com van_controller.gd.")
		set_process(false)
		return
	_update_text()
	_update_reserve()


func _process(delta: float) -> void:
	_update_reserve()
	_update_hint(delta)
	_text_elapsed += delta
	if _text_elapsed >= 0.05:
		_text_elapsed = fmod(_text_elapsed, 0.05)
		_update_text()


func _update_text() -> void:
	# Mesma medição horizontal de sempre, sem teto: descidas e turbo passam dos 100 km/h.
	var velocity: Vector3 = _van.linear_velocity
	_instrument.set_speed(Vector2(velocity.x, velocity.z).length() * 3.6)


func _update_reserve() -> void:
	var unlimited: bool = not _van.turbo_energy_enabled
	var ratio: float = 1.0 if unlimited else clampf(_van.turbo_energy / _van.turbo_energy_max, 0.0, 1.0)
	var mode := ArcadeSpeedometer.Turbo.READY
	if _van.turbo_active:
		mode = ArcadeSpeedometer.Turbo.ACTIVE
	elif _van.turbo_recharging:
		mode = ArcadeSpeedometer.Turbo.RECHARGING
	elif _van.turbo_blocked:
		# O bloqueio também pode aguardar a soltura de Shift após recuperar energia.
		mode = ArcadeSpeedometer.Turbo.BLOCKED
	_instrument.set_turbo(ratio, mode)


func _update_hint(delta: float) -> void:
	if _hint_left <= 0.0:
		return
	if _van.turbo_active:
		_hint_left = 0.0
	elif _van.player_input_enabled and not _van.freeze:
		_hint_left -= delta
	_instrument.set_hint(_hint_left > 0.0 and _van.player_input_enabled, InputDevice.gamepad)
