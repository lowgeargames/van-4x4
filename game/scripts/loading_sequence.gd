extends "res://scripts/cinematic.gd"
## Carregamento do módulo no pátio (WP-12C): com a van parada na vaga, a ponte rolante tira o módulo da
## doca e o desce sobre o bagageiro, num plano só. Movimento calculado pelo tempo, sem física; a van
## fica congelada onde parou e o gancho vai até o teto dela, esteja virada como estiver.

const Site = preload("res://scripts/serra_yard_site.gd")
const Effects = preload("res://scripts/plantao_effects.gd")

const SECONDS: float = 4.6
## Instantes: gancho na carga, içada, em cima do teto e assentada.
const GRAB: float = 0.5
const LIFTED: float = 1.3
const ARRIVED: float = 2.7
const SEATED: float = 3.6
## Altura da base do módulo durante o transporte.
const CARRY: float = 3.6
## Câmera no canto sudoeste do pátio, por dentro das paredes e abaixo da ponte.
const VIEW := [Vector3(36.9, 5.3, 15.0), Vector3(47.0, 2.4, 7.0), Vector3(38.8, 4.5, 14.0), Vector3(44.0, 2.4, 7.0), 60.0]

var _yard: Node3D
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
## Legenda quando o módulo assenta.
var _seated_text: String = "Carga pronta"


func setup(yard: Node3D, van: VanController, controller: SessionController) -> void:
	_yard = yard
	_van = van
	_controller = controller


## Começa o içamento; a missão já conferiu a posição.
func start() -> void:
	if active:
		return
	_take_over()
	_van.linear_velocity = Vector3.ZERO
	_van.angular_velocity = Vector3.ZERO
	_van.freeze = true
	_prepare()
	_yard.set_guide(false)
	_yard.set_state(1)
	_yard.hide_beacon()
	_roll([_shot(_view(), SECONDS, false, "", [[0.05, _yard.run_motor.bind(true)], [GRAB, _yard.play_clunk],
		[SEATED, _seat]])])


# De onde o módulo sai e onde ele assenta.
func _prepare() -> void:
	_from = _yard.module_rest()
	_to = _van.global_transform * Transform3D(Basis.IDENTITY, Effects.ROOF)


func _view() -> Array:
	return [_world(VIEW[0]), _world(VIEW[1]), _world(VIEW[2]), _world(VIEW[3]), VIEW[4]]


func _world(local: Vector3) -> Vector3:
	return _yard.global_position + local


func _animate(seconds: float) -> void:
	var rest: Vector3 = _yard.to_local(_from.origin)
	var roof: Vector3 = _yard.to_local(_to.origin)
	var hang: float = _yard.HANG
	if seconds < GRAB:
		_yard.set_crane(rest.x, rest.z, lerpf(_yard.PARK_HOOK, rest.y + hang, smoothstep(0.0, 1.0, seconds / GRAB)))
		return
	# Base do módulo: sobe da doca, viaja nivelado e desce no teto.
	var up: float = smoothstep(0.0, 1.0, (seconds - GRAB) / (LIFTED - GRAB))
	var across: float = smoothstep(0.0, 1.0, (seconds - LIFTED) / (ARRIVED - LIFTED))
	var down: float = smoothstep(0.0, 1.0, (seconds - ARRIVED) / (SEATED - ARRIVED))
	var at := Vector3(lerpf(rest.x, roof.x, across), lerpf(lerpf(rest.y, maxf(CARRY, roof.y + 0.8), up), roof.y, down),
		lerpf(rest.z, roof.z, across))
	if seconds < SEATED:
		var turn: Quaternion = _from.basis.get_rotation_quaternion().slerp(_to.basis.get_rotation_quaternion(), across)
		# Um balanço leve enquanto viaja.
		var sway: float = sin(seconds * 9.0) * 0.03 * sin(PI * across)
		_yard.module.global_transform = Transform3D(Basis(turn), _yard.to_global(at + Vector3(0.0, 0.0, sway)))
		_yard.set_crane(at.x, at.z, at.y + hang)
		return
	var rise: float = smoothstep(0.0, 1.0, (seconds - SEATED) / (SECONDS - SEATED))
	_yard.set_crane(roof.x, roof.z, lerpf(roof.y + hang, _yard.PARK_HOOK, rise))


# O módulo assentou: estalo, luz verde e o motor para.
func _seat() -> void:
	_yard.module.global_transform = _to
	_yard.play_clunk()
	_yard.set_state(2)
	_yard.run_motor(false)
	_caption.text = _seated_text


func _apply_final() -> void:
	_yard.set_state(2)
	_yard.run_motor(false)


# Terminada ou pulada: o módulo sai do pátio no mesmo quadro em que aparece no teto.
func _handover() -> void:
	_yard.take_module()


func _release() -> void:
	_handover()
	_yard.park_crane()
	_van.freeze = false
	super()
