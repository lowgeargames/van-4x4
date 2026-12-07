extends Node3D
## Resposta do mundo ao plantão (WP-03E, revisto no WP-07 e no WP-12B): o módulo no teto da van durante a
## travessia. O repetidor, a baia do pátio e a bomba da captação têm as próprias peças.

const Parts = preload("res://scripts/mission_parts.gd")
## Apoio do módulo no teto, em coordenadas da van.
const ROOF := Vector3(0.0, 1.5, 0.75)

var _cargo: Node3D
var _van: Node3D


func build(van: Node3D) -> void:
	_van = van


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
