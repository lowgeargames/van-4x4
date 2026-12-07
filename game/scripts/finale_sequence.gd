extends "res://scripts/cinematic.gd"
## Encerramento do plantão (WP-12D), "A Serra volta a funcionar": o manômetro no verde, as bombas
## arrancando, o monitor do repetidor sem a falha e a LG-01 na saída da captação, diante do reservatório.
## As estatísticas já foram fechadas na pressão estabilizada; o relatório abre quando isto termina.

## Planos em metros a partir do centro da captação. O último afasta e sobe por trás da van.
const FAREWELL := [Vector3(7.0, 2.7, 3.2), Vector3(18.0, 1.4, -5.0), Vector3(-1.0, 7.6, 10.0), Vector3(18.0, 1.6, -7.0), 56.0]
## Onde a LG-01 espera o último plano: na saída do pátio, de frente para o reservatório.
const PARK := Vector3(13.5, 0.55, -2.4)
const PARK_HEADING := Vector3(1.0, 0.0, -0.42)
const PRESSURE := [Vector3(4.6, 4.0, -10.8), Vector3(-1.4, 2.4, -18.6), Vector3(3.4, 3.7, -12.4), Vector3(-1.0, 2.5, -18.6), 52.0]
const PLANT := [Vector3(21.0, 13.0, -3.0), Vector3(6.0, 1.0, -21.0), Vector3(11.0, 15.0, 7.0), Vector3(-1.0, 2.0, -23.0), 56.0]

## Há um encerramento por mostrar (o controlador espera por ele antes do relatório).
var pending: bool = false

var _intake: Node3D
var _repeater: Node3D


func setup(intake: Node3D, repeater: Node3D, van: VanController, controller: SessionController) -> void:
	_intake = intake
	_repeater = repeater
	_van = van
	_controller = controller


## Marca o encerramento e o começa no fim do quadro, depois de o controlador fechar a partida.
func queue() -> void:
	if pending:
		return
	pending = true
	_start.call_deferred()


func _start() -> void:
	_take_over()
	_van.linear_velocity = Vector3.ZERO
	_van.angular_velocity = Vector3.ZERO
	_van.freeze = true
	_roll([
		_shot(_placed(PRESSURE), 1.7, false, "Pressão estabilizada", [[0.15, _intake.play_confirm]]),
		_shot(_placed(PLANT), 2.8, false, "Bombas em operação", [[0.35, _intake.operate]]),
		_shot(_repeater.shot("monitor"), 2.8, true, "", [[0.9, _repeater.restore_water], [2.3, _park_van]]),
		_shot(_placed(FAREWELL), 3.8, true, "A Serra volta a funcionar", []),
	])


# Enquanto o monitor está em cena (nada disto conta como direção: a partida já fechou).
func _park_van() -> void:
	_van.global_transform = Transform3D(Basis.looking_at(PARK_HEADING.normalized()), _intake.global_position + PARK)
	_van.reset_physics_interpolation()


func _placed(view: Array) -> Array:
	var origin: Vector3 = _intake.global_position
	return [origin + view[0], origin + view[1], origin + view[2], origin + view[3], view[4]]


func _apply_final() -> void:
	_intake.operate(true)
	_repeater.restore_water(true)
	_park_van()
	var view: Array = _placed(FAREWELL)
	_camera.fov = view[4]
	_camera.look_at_from_position(view[2], view[3], Vector3.UP)


# O último quadro fica atrás do relatório: a câmera, os painéis e as façanhas não voltam.
func _release() -> void:
	pending = false
	active = false


# O comando que pula não pode apertar um botão do relatório no mesmo instante.
func _input(event: InputEvent) -> void:
	var was_playing: bool = playing
	super(event)
	if was_playing and not playing:
		get_viewport().set_input_as_handled()
