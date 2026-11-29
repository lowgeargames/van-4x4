extends SceneTree
## Gera game/scenes/world/oficina_serra.tscn (composição ambiental da oficina) e confere a geometria
## contra as estradas reais do serra_world.scn. Substitui o antigo gerador em Python, que media os GLB
## sem as escalas internas (os contêineres saíam com um quarto do tamanho).
##
## Na raiz do repositório:
##   godot --headless --path game --script "$(pwd)/tools/art/build_oficina_scene.gd"
##
## Coordenadas em metros, relativas ao marcador Sites/Oficina (pátio plano de 34 x 26 m: x ±17, z ±13).
## A estrada cruza o pátio na diagonal: chega por +x/+z e sai por -x/-z, onde a van começa olhando.

const OUT := "res://scenes/world/oficina_serra.tscn"
const KITS := "res://assets/environment/serra/workshop/"
const WORLD := "res://assets/environment/serra/serra_world.scn"
const SCRIPT_PATH := "res://scripts/oficina_serra.gd"
const FONT := "res://assets/ui/fonts/BarlowCondensed-Bold.ttf"
const SOLID_CLEAR := 4.3
const LIGHT_CLEAR := 3.4
const PAD_LIMIT := Vector2(19.8, 15.0)

# [nome, kit/modelo, centro x, centro z, giro em graus, escala, altura, colide]
# As portas dos prédios Kenney ficam na face -Z: giro -90 as vira para +X, giro 180 para +Z.
const ITEMS := [
	["Garagem", "city/building-i", -13.7, 3.9, -90.0, 9.2, 0.0, true],
	["Galpao", "city/building-s", 8.6, -10.8, 180.0, 7.4, 0.0, true],
	["CaixaDagua", "city/water-tower", 17.4, -2.9, 0.0, 4.6, 0.0, true],
	["ContainerA", "city/shipping-container-a", -11.4, 12.2, 90.0, 7.4, 0.0, true],
	["ContainerB", "city/shipping-container-b", -11.2, 12.3, 95.0, 7.4, 2.58, false],
	["Reservatorio", "city/detail-tank-large", 1.6, 12.0, 0.0, 2.3, 0.0, true],
	["TanqueCombustivel", "city/detail-tank", 16.0, 3.0, 90.0, 3.6, 0.0, true],
	["Compressor", "factory/machine", -4.6, 12.8, 180.0, 1.5, 0.0, true],
	["CaixasA", "factory/box-large", 17.4, -9.6, 90.0, 1.5, 0.0, true],
	["CaixasB", "factory/box-wide", 17.4, -9.5, 70.0, 1.4, 0.83, false],
	["CaixasC", "factory/box-long", 17.5, -7.6, 105.0, 1.5, 0.0, true],
	["CaixaOficina", "factory/box-small", -6.6, 10.2, 25.0, 1.5, 0.0, true],
	["Vaga", "factory/indicator-special-area", -4.9, 6.6, 90.0, 4.4, 0.04, false],
	["FaixaA", "factory/indicator-special-lines", 5.6, -5.6, 0.0, 2.6, 0.04, false],
	["FaixaB", "factory/indicator-special-lines", 11.6, -5.6, 0.0, 2.6, 0.04, false],
	["PlacaEntrada", "factory/warning-traffic", 19.0, 5.8, -70.0, 1.6, 0.0, false],
	["PlacaSaida", "factory/warning-orange", -18.4, -5.2, 0.0, 1.5, 0.0, false],
	["Cone1", "factory/cone", 1.4, -6.2, 20.0, 2.1, 0.0, false],
	["Cone2", "factory/cone", -6.6, 9.2, 70.0, 2.1, 0.0, false],
	["Cone3", "factory/cone", 8.6, 12.6, 0.0, 2.1, 0.0, false],
	["Barreira1", "factory/structure-yellow-short", 5.4, 14.0, 90.0, 1.6, 0.0, false],
	["Barreira2", "factory/structure-yellow-short", 11.6, 14.4, 90.0, 1.6, 0.0, false],
]
# Letreiro sobre a porta da garagem, voltado para o pátio (+X): altura do centro e placa
# (largura, altura, espessura), em metros.
const SIGN_HEIGHT := 3.7
const SIGN_PLATE := Vector3(4.7, 1.15, 0.08)


func _initialize() -> void:
	var root_node := Node3D.new()
	root_node.name = "OficinaSerra"
	root_node.set_script(load(SCRIPT_PATH))
	var body := StaticBody3D.new()
	body.name = "Colisoes"
	var footprints: Array = []
	var garage_front := Vector3.ZERO
	for item: Array in ITEMS:
		var model: Node3D = (load(KITS + String(item[1]) + ".glb") as PackedScene).instantiate()
		var box: AABB = _bounds(model)
		var size: float = item[5]
		var basis := Basis(Vector3.UP, deg_to_rad(item[4]))
		var middle: Vector3 = basis * (Vector3(box.get_center().x, 0.0, box.get_center().z) * size)
		model.transform = Transform3D(basis.scaled(Vector3.ONE * size), Vector3(item[2], item[6], item[3]) - middle)
		model.name = item[0]
		root_node.add_child(model)
		model.owner = root_node
		var points: PackedVector2Array = []
		for ix in 5:
			for iz in 5:
				var q: Vector3 = model.transform * (box.position + box.size * Vector3(ix / 4.0, 0.0, iz / 4.0))
				points.append(Vector2(q.x, q.z))
		var rect := Rect2(points[0], Vector2.ZERO)
		for p in points:
			rect = rect.expand(p)
		footprints.append({"name": item[0], "points": points, "rect": rect, "solid": item[7], "y": item[6], "top": item[6] + box.end.y * size})
		if item[0] == "Garagem":
			garage_front = _facade_anchor(model)
		if item[7]:
			var shape := BoxShape3D.new()
			shape.size = box.size * size
			var collider := CollisionShape3D.new()
			collider.name = "Col_" + String(item[0])
			collider.shape = shape
			collider.transform = Transform3D(basis, model.transform * box.get_center())
			body.add_child(collider)
	# Placa pintada presa à fachada, centrada na cumeeira, com o texto logo à frente.
	var facing := Basis(Vector3.UP, PI * 0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.25, 0.12, 0.085)
	paint.roughness = 1.0
	paint.metallic_specular = 0.0
	var plate := BoxMesh.new()
	plate.size = SIGN_PLATE
	plate.material = paint
	var board := MeshInstance3D.new()
	board.name = "PlacaLetreiro"
	board.mesh = plate
	board.transform = Transform3D(facing, garage_front + Vector3(SIGN_PLATE.z * 0.5, SIGN_HEIGHT, 0.0))
	root_node.add_child(board)
	board.owner = root_node
	var sign_label := Label3D.new()
	sign_label.name = "Letreiro"
	sign_label.text = "OFICINA 4X4"
	sign_label.font = load(FONT)
	sign_label.font_size = 96
	sign_label.outline_size = 0
	sign_label.pixel_size = 0.0098
	sign_label.double_sided = false
	sign_label.modulate = Color(0.95, 0.85, 0.6)
	sign_label.transform = Transform3D(facing, garage_front + Vector3(SIGN_PLATE.z + 0.01, SIGN_HEIGHT, 0.0))
	root_node.add_child(sign_label)
	sign_label.owner = root_node
	root_node.add_child(body)
	body.owner = root_node
	for collider: Node in body.get_children():
		collider.owner = root_node

	var problems: Array[String] = _verify(footprints)
	var packed := PackedScene.new()
	var error: Error = packed.pack(root_node)
	if error == OK:
		error = ResourceSaver.save(packed, OUT)
	root_node.free()
	print("cena: ", OUT, " | ", ITEMS.size(), " itens | ", error_string(error))
	for f: Dictionary in footprints:
		var r: Rect2 = f.rect
		print("  %-18s x[%6.1f,%6.1f] z[%6.1f,%6.1f] topo %.1f m" % [f.name, r.position.x, r.end.x, r.position.y, r.end.y, f.top])
	if problems.is_empty():
		print("verificacoes ok (distancia das estradas, patio, sobreposicao)")
	for problem in problems:
		print("PROBLEMA: ", problem)
	quit(0 if error == OK and problems.is_empty() else 1)


# Ponto da parede frontal (+X) sob a cumeeira. A caixa do modelo não serve: arbusto, cano e
# beiral deslocam o centro e a frente.
func _facade_anchor(model: Node3D) -> Vector3:
	var points: PackedVector3Array = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var local := Transform3D.IDENTITY
		var walk: Node = mesh_node
		while walk != model:
			local = (walk as Node3D).transform * local
			walk = walk.get_parent()
		for surface in mesh_node.mesh.get_surface_count():
			for v: Vector3 in mesh_node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				points.append(model.transform * local * v)
	# Cumeeira: média dos vértices do telhado mais alto, ignorando chaminés estreitas (as duas
	# águas se encontram na faixa de 0,4 m abaixo do topo com maior extensão em X).
	var top := -INF
	var front := -INF
	var back := INF
	for p in points:
		front = maxf(front, p.x)
		back = minf(back, p.x)
	for p in points:
		if p.x > front - 1.2:
			top = maxf(top, p.y)
	var ridge_z := 0.0
	var count := 0
	for p in points:
		if p.x > front - 1.2 and p.y > top - 0.15:
			ridge_z += p.z
			count += 1
	ridge_z /= maxi(count, 1)
	# Parede: a face triangular mais recuada que o beiral, medida na altura da placa.
	var wall := -INF
	var histogram := {}
	for p in points:
		if absf(p.z - ridge_z) < SIGN_PLATE.x * 0.5 and absf(p.y - SIGN_HEIGHT) < 1.2 and p.x > front - 2.0:
			var key := snappedf(p.x, 0.05)
			histogram[key] = histogram.get(key, 0) + 1
	for key: float in histogram:
		wall = maxf(wall, key)
	if wall == -INF:
		wall = front
	print("  fachada: cumeeira z=%.2f parede x=%.2f beiral x=%.2f candidatos=%s" % [ridge_z, wall, front, str(histogram.keys())])
	return Vector3(wall, 0.0, ridge_z)


func _bounds(model: Node3D) -> AABB:
	var total := AABB()
	var first := true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var local := Transform3D.IDENTITY
		var walk: Node = mesh_node
		while walk != model:
			local = (walk as Node3D).transform * local
			walk = walk.get_parent()
		var box: AABB = local * mesh_node.get_aabb()
		total = box if first else total.merge(box)
		first = false
	return total


func _verify(footprints: Array) -> Array[String]:
	var problems: Array[String] = []
	var world: Node3D = (load(WORLD) as PackedScene).instantiate()
	var pad: Vector3 = (world.get_node("Sites/Oficina") as Node3D).position
	var road: PackedVector2Array = []
	for path: Node in world.get_node("Routes").get_children():
		for p: Vector3 in (path as Path3D).curve.get_baked_points():
			if Vector2(p.x - pad.x, p.z - pad.z).length() < 40.0:
				road.append(Vector2(p.x - pad.x, p.z - pad.z))
	world.free()
	for f: Dictionary in footprints:
		var nearest: float = INF
		for p: Vector2 in f.points:
			if absf(p.x) > PAD_LIMIT.x or absf(p.y) > PAD_LIMIT.y:
				problems.append("%s: fora do patio em (%.1f, %.1f)" % [f.name, p.x, p.y])
				break
		for p: Vector2 in f.points:
			for q in road:
				nearest = minf(nearest, p.distance_to(q))
		# Marcações no chão podem ficar junto da estrada.
		var flat: bool = f.top - f.y < 0.1
		var need: float = 0.0 if flat else (SOLID_CLEAR if f.solid else LIGHT_CLEAR)
		if f.y < 1.0 and nearest < need:
			problems.append("%s: %.1f m do eixo da estrada (minimo %.1f)" % [f.name, nearest, need])
	var solid: Array = footprints.filter(func(f: Dictionary) -> bool: return f.solid and f.y == 0.0)
	for i in solid.size():
		for j in range(i + 1, solid.size()):
			if (solid[i].rect as Rect2).intersects(solid[j].rect):
				problems.append("sobreposicao: %s x %s" % [solid[i].name, solid[j].name])
	return problems
