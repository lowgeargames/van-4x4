extends SceneTree
## Confere os recursos entregues, sem chamar o gerador ou renderizar a cena.
const WORLD := preload("res://assets/environment/serra/serra_world.scn")
const Ramps := preload("res://scripts/serra_ramps.gd")
const SIDE := 101
var failures: int = 0


func _initialize() -> void:
	var world: Node = WORLD.instantiate()
	var tiles: Dictionary = {}
	for z in 5:
		for x in 5:
			var body: StaticBody3D = world.get_node("Sector_%d_%d" % [x,z])
			var mesh: ArrayMesh = body.get_node("Ground").mesh
			var collider: ConcavePolygonShape3D = body.get_node("GroundCollision").shape
			var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			check(vertices.size() == SIDE * SIDE and mesh.get_faces() == collider.get_faces(), str(body.name) + " geometria física")
			for i in vertices.size():
				vertices[i] = body.transform * vertices[i]
			tiles[Vector2i(x,z)] = vertices
			for i in SIDE:
				if x > 0:
					check(vertices[i*SIDE].is_equal_approx(tiles[Vector2i(x-1,z)][i*SIDE+SIDE-1]), "borda X")
				if z > 0:
					check(vertices[i].is_equal_approx(tiles[Vector2i(x,z-1)][(SIDE-1)*SIDE+i]), "borda Z")
	var first: Vector3 = tiles[Vector2i.ZERO][0]
	var last: Vector3 = tiles[Vector2i(4,4)][-1]
	check(Vector2(first.x, first.z) == Vector2(-500, -500) and Vector2(last.x, last.z) == Vector2(500, 500), "limites do vale")
	var circuit: Curve3D = world.get_node("Routes/Circuito").curve
	check(circuit.get_baked_length() > 2500 and circuit.get_point_position(0).is_equal_approx(circuit.get_point_position(circuit.point_count-1)), "circuito fechado em escala quilométrica")
	# Uma transição de pátio já criou um degrau no meio da estrada principal. As rampas naturais
	# (WP-11A) têm a descida da beirada de propósito mais íngreme: contam à parte, com teto próprio.
	var previous: Vector3 = circuit.sample_baked(0.0)
	var max_grade: float = 0.0
	var max_ramp_grade: float = 0.0
	for distance in range(4, ceili(circuit.get_baked_length()) + 4, 4):
		var point: Vector3 = circuit.sample_baked(minf(distance, circuit.get_baked_length()))
		var segment: Vector3 = point - previous
		var grade: float = rad_to_deg(atan2(absf(segment.y), Vector2(segment.x, segment.z).length()))
		if Ramps.reserved(Vector2(point.x, point.z)) or Ramps.reserved(Vector2(previous.x, previous.z)):
			max_ramp_grade = maxf(max_ramp_grade, grade)
		else:
			max_grade = maxf(max_grade, grade)
		previous = point
	check(max_grade <= 20.0, "inclinação do circuito em segmentos de 4 m: %.1f°" % max_grade)
	check(max_ramp_grade <= 26.0, "inclinação do circuito nas rampas naturais: %.1f°" % max_ramp_grade)
	world.free()
	print("Serra: 25 setores, 40 bordas, ", failures, " falha(s)")
	quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	if not ok:
		if failures < 10:
			push_error(label)
		failures += 1
