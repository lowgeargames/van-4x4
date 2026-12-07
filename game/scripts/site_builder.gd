extends Node3D
## Peças de construção das instalações remontadas por código (complexo industrial e captação): prédios,
## portas, cercas, placas e colisores. Quem estende cria "_frame" (peças grandes, com sombra) e
## "_detail", e os funde ao terminar.

const Parts = preload("res://scripts/mission_parts.gd")
const ArcadeUi = preload("res://scripts/arcade_ui.gd")

const SHEET_DARK := Color(0.34, 0.37, 0.4)
const ROOF := Color(0.24, 0.26, 0.29)
const CREAM := Color(0.7, 0.67, 0.58)
const PAD := Color(0.5, 0.48, 0.44)
const GLASS := Color(0.09, 0.13, 0.17)
const INSIDE := Color(0.045, 0.05, 0.06)
const PAINT := Color(0.9, 0.68, 0.1)

var _frame: Node3D
var _detail: Node3D


# Da cena antiga ficam só o corpo de colisão (vazio) e o ponto de serviço, que muda de lugar.
func _strip(service: Vector3) -> void:
	var doomed: Array[Node] = []
	for child: Node in get_children():
		if child.name == &"Colisoes":
			doomed.append_array(child.get_children())
		elif child.name != &"PontoServico":
			doomed.append(child)
	for node: Node in doomed:
		node.get_parent().remove_child(node)
		node.free()
	(get_node("PontoServico") as Node3D).position = service
	set_meta("keep_out", [])


# Colisor com nome, no corpo que veio da cena antiga (o equipamento do ponto de serviço).
func _named_collider(title: String, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.name = title
	collider.shape = shape
	collider.position = center
	get_node("Colisoes").add_child(collider)


func _speaker(stream: AudioStream, volume: float, reach: float = 70.0) -> AudioStreamPlayer3D:
	var node := AudioStreamPlayer3D.new()
	node.stream = stream
	node.bus = &"SFX"
	node.volume_db = volume
	node.unit_size = 10.0
	node.max_distance = reach
	add_child(node)
	return node


func _holder(title: String) -> Node3D:
	var node := Node3D.new()
	node.name = title
	add_child(node)
	return node


func _box(holder: Node3D, center: Vector3, size: Vector3, color: Color, glow: float = 0.0, yaw: float = 0.0, shadow: bool = false) -> void:
	Parts.box(holder, center, size, color, glow, Vector3(0.0, yaw, 0.0), shadow)


func _cylinder(holder: Node3D, center: Vector3, radius: float, height: float, color: Color, turn: Vector3 = Vector3.ZERO, sides: int = 10) -> void:
	var node: MeshInstance3D = Parts.visual(Parts.cylinder_mesh(radius, height, color, sides), center, turn)
	if radius > 1.0:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(node)


# Tronco de cone (funis e coberturas dos silos e tanques).
func _cone(holder: Node3D, center: Vector3, bottom: float, top: float, height: float, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 14
	shape.rings = 0
	holder.add_child(Parts.visual(Parts._painted(shape, color, 0.0), center))


# Barra entre dois pontos (tubos, cabos e treliça).
func _rod(holder: Node3D, from: Vector3, to: Vector3, radius: float, color: Color, sides: int = 6) -> void:
	var along: Vector3 = to - from
	var node: MeshInstance3D = Parts.visual(Parts.cylinder_mesh(radius, along.length(), color, sides), (from + to) * 0.5)
	node.basis = Basis(Quaternion(Vector3.UP, along.normalized()))
	holder.add_child(node)


func _solid(center: Vector3, size: Vector3, yaw: float = 0.0, thin: bool = false, friction: float = 1.0) -> void:
	Parts.collider(self, center, size, thin, friction).rotation.y = yaw


# Colisor cilíndrico: um de caixa em volta de um reservatório deixaria parede invisível nos cantos.
func _solid_round(center: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var node := CollisionShape3D.new()
	node.shape = shape
	var body := StaticBody3D.new()
	body.position = center
	body.add_child(node)
	add_child(body)


# Corpo de um prédio de chapa: paredes, rodapé de concreto, nervuras e o colisor.
func _shell(center: Vector3, size: Vector3, color: Color) -> void:
	_box(_frame, center + Vector3.UP * size.y * 0.5, size, color, 0.0, 0.0, true)
	_box(_frame, center + Vector3.UP * 0.45, Vector3(size.x + 0.16, 0.9, size.z + 0.16), PAD.darkened(0.3))
	var dark: Color = color.darkened(0.18)
	for i in int(size.x / 2.0) + 1:
		var x: float = -size.x * 0.5 + size.x * i / float(int(size.x / 2.0))
		for side: float in [-1.0, 1.0]:
			_box(_detail, center + Vector3(x, size.y * 0.5 + 0.4, side * (size.z * 0.5 + 0.04)), Vector3(0.14, size.y - 0.8, 0.08), dark)
	for i in int(size.z / 2.0) + 1:
		var z: float = -size.z * 0.5 + size.z * i / float(int(size.z / 2.0))
		for side: float in [-1.0, 1.0]:
			_box(_detail, center + Vector3(side * (size.x * 0.5 + 0.04), size.y * 0.5 + 0.4, z), Vector3(0.08, size.y - 0.8, 0.14), dark)
	_solid(center + Vector3.UP * size.y * 0.5, Vector3(size.x + 0.2, size.y, size.z + 0.2))


# Portão de enrolar voltado para +z; "open" levanta a folha e mostra o escuro de dentro.
func _roll_door(foot: Vector3, width: float, height: float, open: float) -> void:
	_box(_detail, foot + Vector3(0.0, height * 0.5, 0.1), Vector3(width, height, 0.06), INSIDE)
	var drop: float = height * (1.0 - open)
	_box(_detail, foot + Vector3(0.0, height - drop * 0.5, 0.16), Vector3(width - 0.1, drop, 0.06), SHEET_DARK)
	for i in int(drop / 0.45):
		_box(_detail, foot + Vector3(0.0, height - 0.3 - i * 0.45, 0.2), Vector3(width - 0.1, 0.05, 0.04), Parts.STEEL)
	for side: float in [-1.0, 1.0]:
		for i in 11:
			_box(_detail, foot + Vector3(side * (width * 0.5 + 0.18), 0.23 + i * 0.45, 0.14), Vector3(0.3, 0.45, 0.14),
				PAINT if i % 2 == 0 else Parts.DARK)
	_box(_detail, foot + Vector3(0.0, height + 0.18, 0.16), Vector3(width + 0.7, 0.36, 0.2), ROOF)


func _person_door(foot: Vector3, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, foot + out * Vector3(0, 1.15, 0.12), Vector3(1.2, 2.3, 0.06), ROOF, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0, 1.1, 0.16), Vector3(1.0, 2.15, 0.05), Parts.RUST, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0.32, 1.05, 0.2), Vector3(0.08, 0.2, 0.05), CREAM, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0, 2.5, 0.45), Vector3(1.6, 0.1, 0.7), ROOF, 0.0, yaw)


func _window(center: Vector3, yaw: float, size: Vector2) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.1), Vector3(size.x + 0.18, size.y + 0.18, 0.07), ROOF, 0.0, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.145), Vector3(size.x, size.y, 0.03), GLASS, 0.0, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.17), Vector3(0.07, size.y, 0.03), ROOF, 0.0, yaw)


# Faixas amarelas e pretas num pilar.
func _stripes(foot: Vector3, width: float, count: int) -> void:
	for i in count:
		_box(_detail, foot + Vector3.UP * (0.22 + i * 0.44), Vector3(width, 0.44, width), PAINT if i % 2 == 0 else Parts.DARK)


func _bollard(at: Vector3) -> void:
	_stripes(at, 0.34, 3)
	_solid(at + Vector3.UP * 0.66, Vector3(0.36, 1.32, 0.36), 0.0, true)


func _fence(from: Vector3, to: Vector3) -> void:
	var along: Vector3 = to - from
	var length: float = along.length()
	var count: int = maxi(1, ceili(length / 2.6))
	var yaw: float = atan2(along.x, along.z)
	for i in count + 1:
		_box(_detail, from + along * (float(i) / count) + Vector3.UP * 0.9, Vector3(0.12, 1.8, 0.12), Parts.STEEL, 0.0, yaw)
	for y: float in [0.45, 1.05, 1.65]:
		_box(_detail, from + along * 0.5 + Vector3.UP * y, Vector3(0.05, 0.07, length), Parts.STEEL, 0.0, yaw)
	_solid(from + along * 0.5 + Vector3.UP * 0.9, Vector3(0.2, 1.8, length), yaw, true, 0.05)


func _arrow(at: Vector3, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, at + out * Vector3(0, 0.016, -0.4), Vector3(0.45, 0.03, 2.2), PAINT, 0.0, yaw)
	for side: float in [-1.0, 1.0]:
		_box(_detail, at + out * Vector3(side * 0.48, 0.018, 0.62), Vector3(0.4, 0.03, 1.5), PAINT, 0.0, yaw - side * 0.72)


# Poste de iluminação com o refletor aceso por material (sem luz dinâmica).
func _lamp_post(at: Vector3) -> void:
	_cylinder(_frame, at + Vector3.UP * 5.5, 0.14, 11.0, Parts.STEEL)
	_box(_detail, at + Vector3.UP * 11.1, Vector3(1.4, 0.4, 0.6), Parts.DARK)
	_box(_detail, at + Vector3(0.0, 10.86, 0.0), Vector3(1.2, 0.1, 0.45), Color(1.0, 0.9, 0.65), 1.1)
	_solid(at + Vector3.UP * 1.8, Vector3(0.34, 3.6, 0.34), 0.0, true)


func _sign(center: Vector3, yaw: float, text: String, pixel: float, board: bool) -> void:
	var out := Basis(Vector3.UP, yaw)
	if board:
		var size := Vector3(text.length() * 96.0 * pixel * 0.5 + 0.4, 96.0 * pixel * 1.2 + 0.18, 0.08)
		_box(_detail, center - out * Vector3(0, 0, 0.05), size, PAINT, 0.0, yaw)
		_box(_detail, center - out * Vector3(0, 0, 0.03), size - Vector3(0.1, 0.1, 0.02), Color(0.1, 0.11, 0.12), 0.0, yaw)
	var label := Label3D.new()
	label.text = text
	label.font = ArcadeUi.STRONG
	label.font_size = 96
	label.outline_size = 0
	label.pixel_size = pixel
	label.modulate = Color(0.96, 0.93, 0.82)
	label.double_sided = false
	label.position = center + out * Vector3(0, 0, 0.03)
	label.rotation.y = yaw
	label.visibility_range_end = 160.0
	add_child(label)
