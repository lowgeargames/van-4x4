extends Node3D
## Resposta do mundo ao plantão (WP-03E, revisto no WP-07): a lâmpada do repetidor e o módulo no teto
## da van durante a travessia. A baia do pátio e a bomba da captação têm as próprias peças
## (patio_bay.gd e pump_challenge.gd).

const Parts = preload("res://scripts/mission_parts.gd")
## Apoio do módulo no teto, em coordenadas da van.
const ROOF := Vector3(0.0, 1.5, 0.75)

var _repeater_fault: MeshInstance3D
var _repeater_ready: MeshInstance3D
var _cargo: Node3D
var _van: Node3D


## O repetidor ganha um poste com lâmpada ao lado do quadro.
func build(repeater: Vector3, van: Node3D) -> void:
	_van = van
	var post: Vector3 = repeater + Vector3(-1.2, 0.0, -2.9)
	Parts.box(self, post + Vector3.UP * 1.5, Vector3(0.14, 3.0, 0.14), Parts.STEEL)
	Parts.collider(self, post + Vector3.UP * 1.5, Vector3(0.2, 3.0, 0.2))
	_repeater_fault = Parts.box(self, post + Vector3.UP * 3.15, Vector3(0.36, 0.36, 0.36), Parts.FAULT, 0.9)
	_repeater_ready = Parts.box(self, post + Vector3.UP * 3.15, Vector3(0.46, 0.46, 0.46), Parts.READY, 1.6)
	_repeater_ready.hide()


## Um representante para o preparo gráfico.
func get_warmup_node() -> GeometryInstance3D:
	return _repeater_fault


func show_diagnosis() -> void:
	_repeater_fault.hide()
	_repeater_ready.show()


func is_diagnosed() -> bool:
	return _repeater_ready.visible


## O módulo vai amarrado no teto até a captação.
func load_module() -> void:
	if _cargo != null:
		return
	_cargo = Node3D.new()
	_cargo.name = "ModuloNoTeto"
	_van.add_child(_cargo)
	_cargo.position = ROOF
	Parts.box(_cargo, Vector3(0.0, 0.31, 0.0), Vector3(0.8, 0.55, 0.62), Parts.YELLOW, 0.3, Vector3(0.0, PI * 0.5, 0.0), true)
	Parts.box(_cargo, Vector3(0.0, 0.42, 0.0), Vector3(0.66, 0.1, 0.84), Parts.WATER_LIGHT, 1.2)
	for z: float in [-0.24, 0.24]:
		Parts.box(_cargo, Vector3(0.0, 0.32, z), Vector3(1.0, 0.62, 0.07), Parts.DARK)
	Parts.box(_cargo, Vector3(0.0, 0.02, 0.0), Vector3(1.3, 0.1, 1.0), Parts.STEEL)
	Parts.bake(_cargo)


func unload_module() -> void:
	if _cargo != null:
		_cargo.queue_free()
		_cargo = null


func carries_module() -> bool:
	return _cargo != null
