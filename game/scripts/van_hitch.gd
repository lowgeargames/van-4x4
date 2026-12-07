extends Node3D
## Engate traseiro da LG-01 (WP-12A.1): suporte e argola sob o para-choque. É só desenho: EYE é de onde o
## cabo sai, para qualquer carga. A tração continua em TowCable.HITCH_REAR, para o reboque não mudar.

const Parts = preload("res://scripts/mission_parts.gd")
## Centro da argola, em coordenadas da van.
const EYE := Vector3(0.0, -0.19, 2.53)


func _ready() -> void:
	var graphite := Color(0.16, 0.17, 0.19)
	var steel := Color(0.34, 0.35, 0.38)
	# Travessa sob o para-choque, pendurada por duas chapas que sobem até ele.
	Parts.box(self, Vector3(0.0, -0.17, 2.28), Vector3(0.42, 0.07, 0.12), graphite, 0.0, Vector3.ZERO, true)
	for side: float in [-0.15, 0.15]:
		Parts.box(self, Vector3(side, -0.06, 2.2), Vector3(0.07, 0.24, 0.09), graphite, 0.0, Vector3.ZERO, true)
	# Lança curta, pino e argola.
	Parts.box(self, Vector3(0.0, -0.19, 2.39), Vector3(0.13, 0.08, 0.16), graphite, 0.0, Vector3.ZERO, true)
	Parts.box(self, Vector3(0.0, -0.14, 2.42), Vector3(0.05, 0.04, 0.05), steel)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.09
	ring.rings = 12
	ring.ring_segments = 6
	add_child(Parts.visual(Parts._painted(ring, steel, 0.0), EYE))
	Parts.bake(self)
