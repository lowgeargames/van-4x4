extends Node
## Dicas de condução (WP-12E): recuperação, guincho, salto, freio de mão e turbo, cada uma quando serve,
## uma vez por partida, na linha de recado sob o objetivo. Só observa; quem filtra o momento é a missão.

const Drift = preload("res://scripts/serra_drift.gd")
const Ramps = preload("res://scripts/serra_ramps.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const VanController = preload("res://scripts/van_controller.gd")

## Direção livre antes da dica do turbo (a instrução inicial vem primeiro).
const TURBO_AFTER: float = 9.0
## Folga entre duas dicas.
const GAP: float = 10.0
const FLIPPED_TIME: float = 1.5
const WINCH_REACH: float = 14.0
## Trecho antes da beirada em que a rampa é anunciada, e meia largura dele.
const RAMP_FAR: float = 45.0
const RAMP_NEAR: float = 10.0
const RAMP_SIDE: float = 8.0

var mission: Node
var van: VanController

var _driving: float = 0.0
var _wait: float = 0.0
var _flipped: float = 0.0
var _turbo_used: bool = false


func _physics_process(delta: float) -> void:
	_turbo_used = _turbo_used or van.turbo_active
	if not mission.music_driving():
		return
	_driving += delta
	_wait = maxf(0.0, _wait - delta)
	var speed: float = van.linear_velocity.length()
	_flipped = _flipped + delta if van.global_basis.y.y < 0.35 and speed < 3.0 else 0.0
	if _wait > 0.0:
		return
	if _recovery() or _winch() or _ramp() or _handbrake(speed) or _turbo(speed):
		_wait = GAP


func _recovery() -> bool:
	return _flipped >= FLIPPED_TIME and mission.tip("capotada", "Capotou? Aperte %s para desvirar a van." % _key("R", "Y"))


# Só no primeiro reboque; na caçamba o complexo já tem a própria dica.
func _winch() -> bool:
	if mission.get_current_service() != "gerador" or mission.generator == null or mission.cable.is_attached():
		return false
	if van.global_position.distance_to(mission.generator.global_position) > WINCH_REACH:
		return false
	return mission.tip("guincho", "A van tem guincho: encoste no olhal amarelo e aperte %s." % _key("E", "X"))


func _ramp() -> bool:
	var at := Vector2(van.global_position.x, van.global_position.z)
	var motion := Vector2(van.linear_velocity.x, van.linear_velocity.z)
	for spec: Dictionary in Ramps.SPECS + Ramps.STRUCTURES:
		var turn: float = deg_to_rad(spec.yaw)
		var forward := Vector2(sin(turn), cos(turn))
		var offset: Vector2 = at - (spec.pos as Vector2)
		var along: float = offset.dot(forward)
		if along < -RAMP_FAR or along > -RAMP_NEAR or absf(offset.cross(forward)) > RAMP_SIDE or motion.dot(forward) < 6.0:
			continue
		return mission.tip("salto", "Rampa à frente: com o turbo (%s) o salto vai mais longe." % _key("Shift", "A"))
	return false


func _handbrake(speed: float) -> bool:
	var at := Vector2(van.global_position.x, van.global_position.z)
	if speed < 7.0 or at.y < 225.0 or Drift.sdf(at) > 0.0:
		return false
	return mission.tip("drift", "Pista de drift: vire e puxe o freio de mão (%s)." % _key("Espaço", "B"))


func _turbo(speed: float) -> bool:
	if _turbo_used or _driving < TURBO_AFTER or speed < 4.0:
		return false
	return mission.tip("turbo", "Segure %s para usar o turbo." % _key("Shift", "A"))


func _key(keyboard: String, gamepad: String) -> String:
	return gamepad if InputDevice.gamepad else keyboard
