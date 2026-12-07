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
	_cargo = module_model()
	_cargo.name = "ModuloNoTeto"
	_van.add_child(_cargo)
	_cargo.position = ROOF


## O módulo de reposição, com a base no zero: o mesmo na doca do pátio, no gancho e no teto.
static func module_model() -> Node3D:
	var node := Node3D.new()
	Parts.box(node, Vector3(0.0, 0.4, 0.0), Vector3(0.74, 0.66, 0.96), Parts.YELLOW, 0.3, Vector3.ZERO, true)
	Parts.box(node, Vector3(0.0, 0.52, 0.0), Vector3(0.78, 0.12, 1.0), Parts.WATER_LIGHT, 1.2)
	for z: float in [-0.28, 0.28]:
		Parts.box(node, Vector3(0.0, 0.41, z), Vector3(1.2, 0.72, 0.08), Parts.DARK)
	Parts.box(node, Vector3(0.0, 0.03, 0.0), Vector3(1.5, 0.12, 1.18), Parts.STEEL)
	Parts.box(node, Vector3(0.0, 0.79, 0.0), Vector3(0.34, 0.12, 0.34), Parts.STEEL)
	Parts.box(node, Vector3(0.0, 0.87, 0.0), Vector3(0.5, 0.06, 0.1), Parts.RUST)
	Parts.bake(node)
	return node


func unload_module() -> void:
	if _cargo != null:
		_cargo.queue_free()
		_cargo = null


func carries_module() -> bool:
	return _cargo != null
