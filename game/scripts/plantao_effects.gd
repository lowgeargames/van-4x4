extends Node3D
## Resposta do mundo ao plantão (WP-03E): sinal no repetidor, módulo na vaga do pátio e o
## manômetro da captação, que enche durante a instalação e fica aceso. Usa o shader das
## instalações (cor por vértice, já preparado no aquecimento), sem alterar materiais compartilhados
## nem regerar cenas.

const SHADER := preload("res://assets/environment/serra/shaders/serra_installation.gdshader")
const STEEL := Color(0.24, 0.26, 0.28)
const CONCRETE := Color(0.56, 0.54, 0.49)
const YELLOW := Color(0.86, 0.62, 0.13)
const DIM := Color(0.16, 0.22, 0.24)
const WATER_LIGHT := Color(0.25, 0.85, 1.0)
const FAULT := Color(1.0, 0.16, 0.1)
const READY := Color(0.2, 1.0, 0.35)
const SEGMENTS: int = 8
# Tempo para o manômetro completar sozinho depois da instalação.
const SURGE_TIME: float = 1.2

var _material: ShaderMaterial
var _repeater_fault: MeshInstance3D
var _repeater_ready: MeshInstance3D
var _module: Node3D
var _segments_off: Array[MeshInstance3D] = []
var _segments_on: Array[MeshInstance3D] = []
var _pump_fault: MeshInstance3D
var _pump_ready: MeshInstance3D
var _pressure: float = 0.0
var _restored: bool = false


## Cria as peças junto dos três marcadores. As posições são relativas a cada vaga de serviço.
func build(repeater: Vector3, yard: Vector3, intake: Vector3) -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("use_texture", false)
	# Repetidor: poste com lâmpada ao lado do quadro.
	var post: Vector3 = repeater + Vector3(-1.2, 0.0, -2.9)
	_post(post, 3.0)
	_repeater_fault = _box(post + Vector3.UP * 3.15, Vector3(0.36, 0.36, 0.36), FAULT, 0.9)
	_repeater_ready = _box(post + Vector3.UP * 3.15, Vector3(0.46, 0.46, 0.46), READY, 1.6)
	_repeater_ready.hide()
	# Pátio: bancada com o módulo reserva, que some quando embarca.
	var stand: Vector3 = yard + Vector3(1.9, 0.0, 2.5)
	_box(stand + Vector3.UP * 0.4, Vector3(0.9, 0.8, 0.9), CONCRETE, 0.0)
	_collider(stand + Vector3.UP * 0.4, Vector3(0.9, 0.8, 0.9))
	_module = Node3D.new()
	add_child(_module)
	_module.add_child(_mesh(stand + Vector3.UP * 1.1, Vector3(0.7, 0.55, 0.6), YELLOW, 0.25))
	_module.add_child(_mesh(stand + Vector3.UP * 1.2, Vector3(0.74, 0.1, 0.64), WATER_LIGHT, 1.2))
	# A haste com luz aparece por cima da van: some junto quando o módulo embarca.
	_module.add_child(_mesh(stand + Vector3.UP * 2.15, Vector3(0.08, 1.6, 0.08), STEEL, 0.0))
	_module.add_child(_mesh(stand + Vector3.UP * 3.1, Vector3(0.42, 0.42, 0.42), WATER_LIGHT, 1.5))
	# Captação: manômetro de oito marcas com lâmpada no topo, à direita da vaga.
	var gauge: Vector3 = intake + Vector3(3.3, 0.0, -2.4)
	_post(gauge, 0.8)
	_box(gauge + Vector3(0.0, 2.1, -0.08), Vector3(0.86, 2.7, 0.14), STEEL, 0.0)
	_collider(gauge + Vector3(0.0, 1.75, 0.0), Vector3(0.86, 3.5, 0.3))
	for i in SEGMENTS:
		var center: Vector3 = gauge + Vector3(0.0, 0.98 + i * 0.3, 0.02)
		_segments_off.append(_box(center, Vector3(0.62, 0.22, 0.1), DIM, 0.0))
		var lit: MeshInstance3D = _box(center, Vector3(0.64, 0.23, 0.13), WATER_LIGHT, 1.4)
		lit.hide()
		_segments_on.append(lit)
	_pump_fault = _box(gauge + Vector3(0.0, 3.7, -0.05), Vector3(0.34, 0.34, 0.34), FAULT, 0.9)
	_pump_ready = _box(gauge + Vector3(0.0, 3.75, -0.05), Vector3(0.52, 0.52, 0.52), READY, 1.6)
	_pump_ready.hide()
	set_process(false)


## Um representante para o preparo gráfico.
func get_warmup_node() -> GeometryInstance3D:
	return _pump_fault


func show_diagnosis() -> void:
	_repeater_fault.hide()
	_repeater_ready.show()


func load_module() -> void:
	_module.hide()


## Marcas acesas conforme o andamento da instalação (0 a 1).
func set_install_progress(ratio: float) -> void:
	if not _restored:
		_set_pressure(ratio * 0.5)


func restore_supply() -> void:
	_restored = true
	set_process(true)


func is_restored() -> bool:
	return _restored and _pump_ready.visible


func get_lit_segments() -> int:
	return _segments_on.filter(func(segment: MeshInstance3D) -> bool: return segment.visible).size()


func _process(delta: float) -> void:
	_set_pressure(minf(_pressure + delta / SURGE_TIME, 1.0))
	if _pressure >= 1.0:
		_pump_fault.hide()
		_pump_ready.show()
		set_process(false)


func _set_pressure(ratio: float) -> void:
	_pressure = ratio
	var lit: int = floori(ratio * SEGMENTS + 0.001)
	for i in SEGMENTS:
		_segments_on[i].visible = i < lit
		_segments_off[i].visible = i >= lit


func _post(base: Vector3, height: float) -> void:
	_box(base + Vector3.UP * height * 0.5, Vector3(0.14, height, 0.14), STEEL, 0.0)
	_collider(base + Vector3.UP * height * 0.5, Vector3(0.2, height, 0.2))


func _box(center: Vector3, size: Vector3, color: Color, glow: float) -> MeshInstance3D:
	var visual: MeshInstance3D = _mesh(center, size, color, glow)
	add_child(visual)
	return visual


# Caixa com a cor e o brilho gravados nos vértices, como as malhas geradas das instalações.
func _mesh(center: Vector3, size: Vector3, color: Color, glow: float) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var arrays: Array = box.get_mesh_arrays()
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
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.position = center
	return visual


# Peças finas não empurram a câmera.
func _collider(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.add_to_group(&"camera_ignore")
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.position = center
	add_child(body)
