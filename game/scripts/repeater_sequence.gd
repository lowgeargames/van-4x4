extends "res://scripts/cinematic.gd"
## Cenas do repetidor (WP-12B): aproxima do quadro para a conexão e, resolvida, mostra no próprio mundo
## o gerador pegando, a torre acendendo, o monitor acusando a falta de água, o pátio e a captação.

## Conexão abandonada: dá para tentar de novo.
signal cancelled
## Plugue encaixado (antes da cinematográfica).
signal connected

const Puzzle = preload("res://scripts/ui/power_puzzle.gd")

## Planos fora do repetidor, em metros a partir do centro de cada instalação: [de, alvo, até, alvo
## final, abertura]. O do pátio (WP-12C) vem do alto sudoeste: o complexo, a caçamba e o módulo atrás. O
## da captação (WP-12D) desce do alto sudeste até o conjunto que recebe o módulo.
const YARD_SHOT := [Vector3(-8.0, 27.0, 46.0), Vector3(36.0, 3.0, 2.0), Vector3(12.0, 15.0, 27.0), Vector3(45.0, 1.8, 7.0), 56.0]
const INTAKE_SHOT := [Vector3(18.0, 26.0, 34.0), Vector3(-9.0, 1.0, -16.0), Vector3(7.0, 12.0, 9.0), Vector3(-7.0, 2.0, -19.0), 56.0]

var puzzle: Puzzle

var _site: Node3D
var _generator: Node3D
var _yard := Vector3.ZERO
var _intake := Vector3.ZERO


func setup(site: Node3D, van: VanController, controller: SessionController, yard: Vector3, intake: Vector3) -> void:
	_site = site
	_van = van
	_controller = controller
	_yard = yard
	_intake = intake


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


func _apply_final() -> void:
	_site.power_up_now(_generator)


func _play_film() -> void:
	_roll([
		_shot(_site.shot("gerador", _van.global_position), 2.4, false, "", [[0.2, _site.start_engine.bind(_generator)], [1.35, _site.energize.bind(0)]]),
		_shot(_site.shot("torre"), 3.0, false, "", [[0.35, _site.energize.bind(1)], [0.95, _site.energize.bind(2)],
			[1.55, _site.energize.bind(3)], [2.2, _site.energize.bind(4)]]),
		_shot(_site.shot("monitor"), 3.3, false, "", [[0.35, _site.show_line.bind(0)], [0.85, _site.show_line.bind(1)],
			[1.3, _site.show_line.bind(2)], [1.9, _site.show_line.bind(3)]]),
		_shot(_placed(_yard, YARD_SHOT), 2.8, true, "Pátio industrial: há um módulo reserva", []),
		_shot(_placed(_intake, INTAKE_SHOT), 2.4, true, "Captação: é onde o módulo vai", []),
	])


func _placed(origin: Vector3, view: Array) -> Array:
	return [origin + view[0], origin + view[1], origin + view[2], origin + view[3], view[4]]
