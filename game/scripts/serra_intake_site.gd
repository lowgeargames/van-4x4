extends RefCounted
## Captação da serra (WP-12D): fonte única da área, das medidas da estação de manutenção e do
## nivelamento. O terreno é nivelado na carga só em volta das instalações; as três estradas e a margem
## do reservatório (com o lamaçal) ficam como estavam.

const YardSite = preload("res://scripts/serra_yard_site.gd")

## Centro (o marcador do mundo) e cota do platô. Tudo abaixo é relativo a ele; o reservatório fica a leste.
const CENTER := Vector2(16.0, 103.0)
const LEVEL: float = 41.6
const OUTLINE := [Vector2(-52, -40), Vector2(14, -40), Vector2(22, -30), Vector2(22, 18), Vector2(10, 36),
	Vector2(-40, 36), Vector2(-52, 20)]
const MARGIN: float = 14.0
## A partir daqui para leste nada muda (margem, lama e água).
const SHORE_X: float = 38.0
## Tubulação que desce até a tomada d'água.
const INTAKE_PIPE := [Vector3(16, 0.8, -25), Vector3(20, 0.8, -30), Vector3(26, 0.3, -31.5), Vector3(32, -2.3, -32.5),
	Vector3(38, -4.2, -33), Vector3(45, -6.0, -33)]

## Vaga de manutenção: a van para ali virada para qualquer lado.
const BAY := Vector3(-8.0, 0.0, -11.0)
const BAY_RADIUS: float = 4.8
const BAY_HALF := Vector2(3.4, 4.2)
## Berço do módulo no conjunto de bombeamento, atrás da vaga.
const SOCKET := Vector3(-8.0, 1.13, -19.5)
const SKID_SIZE := Vector3(6.0, 1.1, 2.6)
## Face da frente do conjunto: o batente da van começa aqui.
const SKID_FRONT: float = -17.6
## Pórtico de manutenção.
const GANTRY_WEST: float = -15.0
const GANTRY_EAST: float = -2.6
const GANTRY_NORTH: float = -22.0
const GANTRY_SOUTH: float = -6.0
const RAIL_HEIGHT: float = 7.2


static func place(local: Vector3) -> Vector3:
	return Vector3(CENTER.x + local.x, LEVEL + local.y, CENTER.y + local.z)


## Sem árvores, pedras nem capim ali (mais folga no lado aterrado e ao longo da tubulação).
static func reserved(p: Vector2, margin: float = 0.0) -> bool:
	if p.distance_squared_to(CENTER) > 90.0 * 90.0:
		return false
	var local: Vector2 = p - CENTER
	if local.x < SHORE_X + 12.0 and local.distance_to(Geometry2D.get_closest_point_to_segment(local, Vector2(20, -30), Vector2(48, -33))) < 3.5 + margin:
		return true
	return YardSite.outline_distance(local, OUTLINE) < (11.0 if local.x > 8.0 and local.y < -16.0 else 5.0) + margin


static func flatten(world: Node3D) -> void:
	var keep: Array = YardSite.route_segments(world, CENTER, ["Vale", "Vau", "Contorno"])
	# A margem inteira como um trecho protegido, com a transição terminando antes dela.
	var shore: float = SHORE_X + 22.0
	keep.append([CENTER + Vector2(shore, -90.0), CENTER + Vector2(shore, 70.0), 22.0, 4.0])
	YardSite.level_ground(world, CENTER, LEVEL, OUTLINE, MARGIN, keep)
