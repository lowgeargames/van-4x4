extends Node
## Camada artística da Serra da Represa (WP-03C).
## Aplicada sobre o serra_world.scn pronto, sem reescrevê-lo: troca materiais de terreno, serra distante, água
## e vegetação por shaders compartilhados e chama o detalhamento de margens (serra_dressing.gd).
## Cada bloco pode ser desligado no Inspetor; com todos desligados a cena volta ao visual do WP-03B.

const Dressing := preload("res://scripts/serra_dressing.gd")
const SHADERS := "res://assets/environment/serra/shaders/"
const TEXTURES := "res://assets/environment/serra/textures/"
const QUATERNIUS := "res://assets/environment/quaternius_nature/"

@export var world_path: NodePath = ^"../World"
@export var workshop_path: NodePath = ^"../Oficina"
@export var terrain_materials: bool = true
@export var water_material: bool = true
@export var vegetation_materials: bool = true
@export var tree_variety: bool = true
@export var roadside_dressing: bool = true

# Parâmetros do serra_foliage.gdshader por tipo de folhagem. Cores em sRGB, como no Inspetor.
const FOLIAGE := {
	"pine": {
		"use_alpha": true, "detail": 0.0, "grad": 0.0, "autumn": 0.35, "wind": 0.011,
		"green_a": Color(0.15, 0.34, 0.17), "green_b": Color(0.21, 0.42, 0.18), "green_c": Color(0.30, 0.45, 0.20),
		"fall_a": Color(0.90, 0.68, 0.20), "fall_b": Color(0.84, 0.52, 0.16), "fall_c": Color(0.64, 0.42, 0.14),
	},
	"broad": {
		"use_alpha": true, "detail": 0.0, "grad": 0.0, "autumn": 0.6, "wind": 0.011,
		"green_a": Color(0.31, 0.53, 0.19), "green_b": Color(0.42, 0.61, 0.21), "green_c": Color(0.53, 0.62, 0.21),
		"fall_a": Color(0.92, 0.76, 0.24), "fall_b": Color(0.93, 0.52, 0.16), "fall_c": Color(0.82, 0.30, 0.12),
	},
	"plant": {
		"use_alpha": true, "detail": 0.7, "tex_mean": 0.457, "grad": 0.6, "base_dark": 0.6, "autumn": 0.3, "wind": 0.05,
		"green_a": Color(0.26, 0.48, 0.17), "green_b": Color(0.36, 0.58, 0.19), "green_c": Color(0.48, 0.60, 0.20),
		"fall_a": Color(0.86, 0.68, 0.22), "fall_b": Color(0.80, 0.46, 0.15), "fall_c": Color(0.66, 0.34, 0.13),
	},
	"grass": {
		"use_alpha": false, "detail": 0.5, "tex_mean": 0.885, "grad": 1.0, "base_dark": 0.5, "autumn": 0.55, "wind": 0.07,
		"green_a": Color(0.36, 0.60, 0.19), "green_b": Color(0.48, 0.66, 0.21), "green_c": Color(0.62, 0.66, 0.24),
		"fall_a": Color(0.88, 0.70, 0.25), "fall_b": Color(0.90, 0.56, 0.18), "fall_c": Color(0.78, 0.40, 0.14),
	},
}

var world: Node3D
var _raw: Dictionary = {}
var _styled: Dictionary = {}
var _foliage_shader: Shader
var _bark_shader: Shader
var _rock_shader: Shader


func _ready() -> void:
	world = get_node_or_null(world_path) as Node3D
	if world == null:
		push_error("SerraArt: mundo não encontrado em " + str(world_path))
		return
	_foliage_shader = load(SHADERS + "serra_foliage.gdshader") as Shader
	_bark_shader = load(SHADERS + "serra_bark.gdshader") as Shader
	_rock_shader = load(SHADERS + "serra_rock.gdshader") as Shader
	if terrain_materials:
		_style_terrain()
	if water_material:
		_style_water()
	if vegetation_materials:
		_style_existing_vegetation()
	var dressing := Dressing.new()
	if tree_variety:
		dressing.replace_trees(self, world)
	if roadside_dressing:
		dressing.dress_roads(self, world)
	_place_workshop()


func _style_terrain() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "serra_terrain.gdshader") as Shader
	for layer: String in ["grass", "forest", "road", "gravel", "mud", "rock_ground", "rock_face"]:
		material.set_shader_parameter("tex_" + layer, load(TEXTURES + layer + ".jpg"))
	for child: Node in world.get_children():
		if child is StaticBody3D and String(child.name).begins_with("Sector_"):
			var ground := child.get_node_or_null("Ground") as MeshInstance3D
			if ground != null:
				ground.material_override = material
	var ridge := world.get_node_or_null("Horizon") as MeshInstance3D
	if ridge != null:
		var ridge_material := ShaderMaterial.new()
		ridge_material.shader = load(SHADERS + "serra_ridge.gdshader") as Shader
		ridge.material_override = ridge_material


func _style_water() -> void:
	var surface := world.get_node_or_null("Reservoir/Surface") as MeshInstance3D
	if surface == null:
		push_warning("SerraArt: Reservoir/Surface não encontrado; água mantida.")
		return
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "serra_water.gdshader") as Shader
	surface.material_override = material


func _style_existing_vegetation() -> void:
	var forest := world.get_node_or_null("Forest")
	if forest == null:
		return
	for cell: Node in forest.get_children():
		for child: Node in cell.get_children():
			var multi := child as MultiMeshInstance3D
			if multi == null or multi.multimesh == null:
				continue
			var mesh: Mesh = styled_mesh(String(multi.name).trim_suffix("_Contact"))
			if mesh != null:
				multi.multimesh.mesh = mesh


## Malha crua do modelo: .res do projeto quando existe, senão a malha do glTF importado.
func raw_mesh(model: String) -> Mesh:
	if _raw.has(model):
		return _raw[model]
	var mesh: Mesh = null
	var native: String = QUATERNIUS + "meshes/" + model + ".res"
	if ResourceLoader.exists(native):
		mesh = load(native) as Mesh
	else:
		var packed := load(QUATERNIUS + model + ".gltf") as PackedScene
		if packed != null:
			var scene: Node = packed.instantiate()
			var found: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
			if not found.is_empty():
				mesh = (found[0] as MeshInstance3D).mesh
			scene.free()
	if mesh == null:
		push_warning("SerraArt: modelo sem malha: " + model)
	_raw[model] = mesh
	return mesh


## Cópia da malha com os materiais do pack trocados pelos shaders da Serra. O recurso original não é alterado.
func styled_mesh(model: String) -> Mesh:
	if _styled.has(model):
		return _styled[model]
	var source: Mesh = raw_mesh(model)
	if source == null:
		return null
	var mesh: Mesh = source.duplicate() as Mesh
	var box: AABB = mesh.get_aabb()
	for i in mesh.get_surface_count():
		var replacement: Material = _material_for(mesh.surface_get_material(i), box)
		if replacement != null:
			mesh.surface_set_material(i, replacement)
	_styled[model] = mesh
	return mesh


func _material_for(source: Material, box: AABB) -> Material:
	var base := source as BaseMaterial3D
	if base == null:
		return null
	var kind: String = String(source.resource_name)
	var texture: Texture2D = base.albedo_texture
	if kind.begins_with("Bark"):
		var bark := ShaderMaterial.new()
		bark.shader = _bark_shader
		bark.set_shader_parameter("tex", texture)
		bark.set_shader_parameter("mesh_height", box.size.y)
		bark.set_shader_parameter("wind", 0.011)
		return bark
	if kind == "Rocks" or kind == "PathRocks":
		var rock := ShaderMaterial.new()
		rock.shader = _rock_shader
		rock.set_shader_parameter("tex", texture)
		rock.set_shader_parameter("mesh_min_y", box.position.y)
		rock.set_shader_parameter("mesh_height", box.size.y)
		return rock
	var preset: String = ""
	match kind:
		"Leaves_Pine":
			preset = "pine"
		"Leaves_NormalTree", "Leaves_TwistedTree":
			preset = "broad"
		"Leaves":
			preset = "plant"
		"Grass":
			preset = "grass"
	if preset.is_empty():
		return null
	var leaf := ShaderMaterial.new()
	leaf.shader = _foliage_shader
	leaf.set_shader_parameter("tex", texture)
	leaf.set_shader_parameter("mesh_height", box.size.y)
	var values: Dictionary = FOLIAGE[preset]
	for key: String in values:
		leaf.set_shader_parameter(key, values[key])
	return leaf


## A oficina é uma composição separada; aqui ela é posta sobre o gabarito do pátio, que deixa de ser exibido.
func _place_workshop() -> void:
	var marker := world.get_node_or_null("Sites/Oficina") as Marker3D
	var workshop := get_node_or_null(workshop_path) as Node3D
	if marker == null or workshop == null:
		return
	workshop.global_position = marker.global_position
	var board := marker.get_node_or_null("Gabarito") as Node3D
	if board != null:
		board.visible = false
