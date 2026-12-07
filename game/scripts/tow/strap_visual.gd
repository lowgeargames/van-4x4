extends Node3D
## Cinta ou mangueira entre dois pontos: gomos que seguem uma curva, com barriga quando há folga.
## É só desenho; quem puxa é o TowCable.

const Parts = preload("res://scripts/mission_parts.gd")
const SEGMENTS: int = 14
## O gomo mais baixo fica a esta altura abaixo do olhal mais baixo, para a folga deitar no chão.
const FLOOR_DROP: float = 0.7

var _links: Array[MeshInstance3D] = []


## Cores alternadas, espessura em metros e brilho próprio.
func build(color_a: Color, color_b: Color, thickness: float, glow: float) -> void:
	var size := Vector3(thickness, thickness, 1.0)
	var meshes: Array[ArrayMesh] = [Parts.box_mesh(size, color_a, glow), Parts.box_mesh(size, color_b, glow)]
	for i in SEGMENTS:
		var link: MeshInstance3D = Parts.visual(meshes[(i >> 1) % 2], Vector3.ZERO)
		link.top_level = true
		link.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(link)
		_links.append(link)


## Representante para o preparo gráfico.
func get_warmup_node() -> GeometryInstance3D:
	return _links[0]


## "sag" é quanto o meio desce, em metros; "drop", quanto abaixo da ponta mais baixa ele pode chegar.
func draw_between(from: Vector3, to: Vector3, sag: float, drop: float = FLOOR_DROP) -> void:
	var floor_y: float = minf(from.y, to.y) - drop
	var previous: Vector3 = from
	for i in SEGMENTS:
		var t: float = float(i + 1) / SEGMENTS
		var point: Vector3 = from.lerp(to, t)
		point.y = maxf(point.y - sag * 4.0 * t * (1.0 - t), minf(floor_y, point.y))
		var along: Vector3 = point - previous
		var length: float = along.length()
		var link: MeshInstance3D = _links[i]
		link.visible = length > 0.002
		if link.visible:
			var direction: Vector3 = along / length
			var up: Vector3 = Vector3.UP if absf(direction.y) < 0.99 else Vector3.RIGHT
			var turned := Basis.looking_at(direction, up)
			turned.z *= length * 1.06
			link.global_transform = Transform3D(turned, (previous + point) * 0.5)
		previous = point
