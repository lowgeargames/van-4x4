extends RefCounted
## Peças das montagens da missão (WP-07): caixas com a cor e o brilho gravados nos vértices, no
## material das instalações (já desenhado no preparo gráfico), e colisores estáticos.

const SHADER := preload("res://assets/environment/serra/shaders/serra_installation.gdshader")

const STEEL := Color(0.24, 0.26, 0.28)
const DARK := Color(0.12, 0.12, 0.13)
const CONCRETE := Color(0.56, 0.54, 0.49)
const YELLOW := Color(0.86, 0.62, 0.13)
const AMBER := Color(0.96, 0.62, 0.12)
const RUST := Color(0.62, 0.27, 0.14)
const BLUE := Color(0.16, 0.38, 0.55)
const DIM := Color(0.16, 0.22, 0.24)
const WATER_LIGHT := Color(0.25, 0.85, 1.0)
const FAULT := Color(1.0, 0.16, 0.1)
const READY := Color(0.2, 1.0, 0.35)

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_material.set_shader_parameter("use_texture", false)
	return _material


## Malha de caixa com cor por vértice; "glow" é o brilho próprio.
static func box_mesh(size: Vector3, color: Color, glow: float = 0.0) -> ArrayMesh:
	var shape := BoxMesh.new()
	shape.size = size
	return _painted(shape, color, glow)


## Cilindro de poucos lados, em pé (eixo Y).
static func cylinder_mesh(radius: float, height: float, color: Color, sides: int = 10) -> ArrayMesh:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	return _painted(shape, color, 0.0)


static func _painted(source: PrimitiveMesh, color: Color, glow: float) -> ArrayMesh:
	var arrays: Array = source.get_mesh_arrays()
	var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(color)
	var extra := PackedVector2Array()
	extra.resize(count)
	# UV2.x alto = sem poeira na base; UV2.y = brilho próprio.
	extra.fill(Vector2(10.0, glow))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = extra
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func visual(mesh: Mesh, at: Vector3, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.rotation = turn
	return node


## Caixa visível, já posta no pai. "shadow" para as peças grandes.
static func box(parent: Node3D, center: Vector3, size: Vector3, color: Color, glow: float = 0.0, turn: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var node: MeshInstance3D = visual(box_mesh(size, color, glow), center, turn)
	if shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(node)
	return node


## Funde as peças filhas diretas de "holder" que não mudam sozinhas numa malha só, para virarem
## uma chamada de desenho. Peças que acendem, apagam ou se mexem ficam em outro nó.
static func bake(holder: Node3D) -> void:
	var tool := SurfaceTool.new()
	var pieces: Array[MeshInstance3D] = []
	var shadow: bool = false
	for child: Node in holder.get_children():
		var piece := child as MeshInstance3D
		if piece != null:
			tool.append_from(piece.mesh, 0, piece.transform)
			shadow = shadow or piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			pieces.append(piece)
	if pieces.size() < 2:
		return
	var merged: MeshInstance3D = visual(tool.commit(), Vector3.ZERO)
	if shadow:
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for piece: MeshInstance3D in pieces:
		holder.remove_child(piece)
		piece.free()
	holder.add_child(merged)


## Colisor de caixa. "see_through": peças finas que não empurram a câmera.
static func collider(parent: Node3D, center: Vector3, size: Vector3, see_through: bool = true, friction: float = 1.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	if see_through:
		body.add_to_group(&"camera_ignore")
	if friction < 1.0:
		var slippery := PhysicsMaterial.new()
		slippery.friction = friction
		body.physics_material_override = slippery
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	body.position = center
	parent.add_child(body)
	return body
