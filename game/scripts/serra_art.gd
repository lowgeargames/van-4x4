extends Node
## Camada artística da Serra da Represa (WP-03C).
## Aplicada sobre o serra_world.scn pronto, sem reescrevê-lo: troca materiais de terreno, serra distante, água
## e vegetação por shaders compartilhados e chama o detalhamento de margens (serra_dressing.gd).
## Cada bloco pode ser desligado no Inspetor; com todos desligados a cena volta ao visual do WP-03B.

const Dressing := preload("res://scripts/serra_dressing.gd")
const Ramps := preload("res://scripts/serra_ramps.gd")
const Drift := preload("res://scripts/serra_drift.gd")
const Swamp := preload("res://scripts/serra_swamp.gd")
const Repeater := preload("res://scripts/serra_repeater.gd")
const Yard = preload("res://scripts/serra_yard.gd")
const Intake = preload("res://scripts/serra_intake.gd")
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
@export var installations: bool = true
@export_category("Janela de visão")
@export var van_path: NodePath = ^"../VanPrototype"
## Dissolve copas, troncos e pedras que ficam entre a câmera e a van (0 desliga).
@export_range(0.0, 1.0) var see_through: float = 1.0

# Instalações geradas por tools/art/build_serra_installations.gd, cada uma sobre o seu pátio.
const SITES := {
	"Captacao": "res://scenes/world/captacao_serra.tscn",
	"Repetidor": "res://scenes/world/repetidor_serra.tscn",
	"PatioIndustrial": "res://scenes/world/patio_industrial_serra.tscn",
}

# Parâmetros do serra_foliage.gdshader por tipo de folhagem. Cores em sRGB, como no Inspetor.
const FOLIAGE := {
	"pine": {
		"use_alpha": true, "detail": 0.0, "grad": 0.0, "autumn": 0.2, "wind": 0.011,
		"green_a": Color(0.13, 0.28, 0.18), "green_b": Color(0.18, 0.34, 0.19), "green_c": Color(0.26, 0.38, 0.20),
		"fall_a": Color(0.74, 0.58, 0.22), "fall_b": Color(0.66, 0.43, 0.18), "fall_c": Color(0.50, 0.35, 0.16),
	},
	"broad": {
		"use_alpha": true, "detail": 0.0, "grad": 0.0, "autumn": 0.45, "wind": 0.011,
		"green_a": Color(0.25, 0.41, 0.19), "green_b": Color(0.34, 0.48, 0.21), "green_c": Color(0.46, 0.52, 0.23),
		"fall_a": Color(0.82, 0.64, 0.24), "fall_b": Color(0.80, 0.46, 0.18), "fall_c": Color(0.68, 0.29, 0.14),
	},
	"plant": {
		"use_alpha": true, "detail": 0.7, "tex_mean": 0.457, "grad": 0.6, "base_dark": 0.6, "autumn": 0.2, "wind": 0.05,
		"green_a": Color(0.24, 0.39, 0.17), "green_b": Color(0.33, 0.47, 0.19), "green_c": Color(0.43, 0.50, 0.21),
		"fall_a": Color(0.72, 0.57, 0.23), "fall_b": Color(0.68, 0.41, 0.16), "fall_c": Color(0.54, 0.30, 0.14),
	},
	"grass": {
		"use_alpha": false, "detail": 0.5, "tex_mean": 0.885, "grad": 1.0, "base_dark": 0.55, "autumn": 0.45, "wind": 0.07,
		"green_a": Color(0.34, 0.47, 0.20), "green_b": Color(0.45, 0.53, 0.23), "green_c": Color(0.56, 0.55, 0.26),
		"fall_a": Color(0.74, 0.61, 0.29), "fall_b": Color(0.72, 0.50, 0.22), "fall_c": Color(0.60, 0.38, 0.18),
	},
}

var world: Node3D
## Um nó de cada material novo das instalações, para o preparo gráfico desenhar antes de liberar a van.
var warmup_nodes: Array[GeometryInstance3D] = []
## Áreas (X/Z do mundo) ocupadas pelas instalações; a vegetação criada em execução não nasce nelas.
var keep_out: Array[Rect2] = []
var _raw: Dictionary = {}
var _styled: Dictionary = {}
var _foliage_shader: Shader
var _bark_shader: Shader
var _rock_shader: Shader
var _noise: ImageTexture
var _terrain_material: ShaderMaterial
# Os dois shaders do terreno ficam guardados: sem uma referência, o que sai de uso é descartado e
# recompilado na volta (mais de 1 s ao trocar de qualidade).
static var _full_terrain: Shader
static var _simple_terrain: Shader
# Materiais que abrem a janela de visão e a van que ela acompanha.
var _see_materials: Array[ShaderMaterial] = []
var _van: Node3D
var _focus := Vector3(INF, INF, INF)


# Ruído sem emendas partilhado por terreno, serra distante e água. Semente fixa: igual em toda máquina.
func _noise_texture() -> ImageTexture:
	if _noise == null:
		var source := FastNoiseLite.new()
		source.seed = 4109
		source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		source.frequency = 0.016
		source.fractal_octaves = 4
		var image: Image = source.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_noise = ImageTexture.create_from_image(image)
	return _noise


func _ready() -> void:
	set_process(false)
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
	if installations:
		_place_installations()
	# As rampas moldadas no terreno e as estruturas metálicas ficam livres de capim, moitas e pedras.
	keep_out.append_array(Ramps.keep_out_areas())
	var dressing := Dressing.new()
	dressing.keep_out = keep_out
	if tree_variety:
		dressing.replace_trees(self, world)
	if roadside_dressing:
		dressing.dress_roads(self, world)
	_place_workshop()
	_van = get_node_or_null(van_path) as Node3D
	set_process(_van != null)


func _process(_delta: float) -> void:
	var focus: Vector3 = _van.get_global_transform_interpolated().origin + Vector3.UP * 0.5
	# Parada, não há o que atualizar.
	if focus.distance_squared_to(_focus) < 0.01:
		return
	_focus = focus
	var value := Vector4(focus.x, focus.y, focus.z, see_through)
	for material: ShaderMaterial in _see_materials:
		material.set_shader_parameter("see_focus", value)


func _style_terrain() -> void:
	var material := ShaderMaterial.new()
	_full_terrain = load(SHADERS + "serra_terrain.gdshader") as Shader
	material.shader = _full_terrain
	_terrain_material = material
	for layer: String in ["grass", "forest", "road", "gravel", "mud", "rock_ground", "rock_face"]:
		material.set_shader_parameter("tex_" + layer, load(TEXTURES + layer + ".jpg"))
	material.set_shader_parameter("tex_noise", _noise_texture())
	material.set_shader_parameter("pass_a", PackedVector2Array(Swamp.APPROACHES[0]))
	material.set_shader_parameter("pass_b", PackedVector2Array(Swamp.APPROACHES[1]))
	material.set_shader_parameter("tex_drift", ImageTexture.create_from_image(Drift.mask()))
	material.set_shader_parameter("drift_rect", Vector4(Drift.MASK_ORIGIN.x, Drift.MASK_ORIGIN.y, Drift.MASK_SIZE.x, Drift.MASK_SIZE.y))
	material.set_shader_parameter("drift_mouths", Vector4(Drift.ACCESS[0][0].x, Drift.ACCESS[0][0].y, Drift.ACCESS[1][0].x, Drift.ACCESS[1][0].y))
	for child: Node in world.get_children():
		if child is StaticBody3D and String(child.name).begins_with("Sector_"):
			var ground := child.get_node_or_null("Ground") as MeshInstance3D
			if ground != null:
				ground.material_override = material
	var ridge := world.get_node_or_null("Horizon") as MeshInstance3D
	if ridge != null:
		var ridge_material := ShaderMaterial.new()
		ridge_material.shader = load(SHADERS + "serra_ridge.gdshader") as Shader
		ridge_material.set_shader_parameter("tex_noise", _noise_texture())
		ridge.material_override = ridge_material


## Troca o shader do terreno (preset gráfico). Os parâmetros ficam no material.
func set_simple_terrain(simple: bool) -> void:
	if _terrain_material == null:
		return
	if simple and _simple_terrain == null:
		_simple_terrain = Shader.new()
		_simple_terrain.code = _full_terrain.code.replace("shader_type spatial;", "shader_type spatial;\n#define SIMPLE")
	_terrain_material.shader = _simple_terrain if simple else _full_terrain


func _style_water() -> void:
	var surface := world.get_node_or_null("Reservoir/Surface") as MeshInstance3D
	if surface == null:
		push_warning("SerraArt: Reservoir/Surface não encontrado; água mantida.")
		return
	var material := ShaderMaterial.new()
	material.shader = load(SHADERS + "serra_water.gdshader") as Shader
	material.set_shader_parameter("tex_noise", _noise_texture())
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
	if model.ends_with(Dressing.GOLD):
		return _golden_mesh(model)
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


# Variante dos marcos de referência: mesma árvore, copa sempre outonal.
func _golden_mesh(model: String) -> Mesh:
	var base: Mesh = styled_mesh(model.trim_suffix(Dressing.GOLD))
	if base == null:
		return null
	var mesh: Mesh = base.duplicate() as Mesh
	for i in mesh.get_surface_count():
		var leaf := mesh.surface_get_material(i) as ShaderMaterial
		if leaf != null and leaf.shader == _foliage_shader:
			var gold := leaf.duplicate() as ShaderMaterial
			gold.set_shader_parameter("autumn_force", 0.92)
			mesh.surface_set_material(i, gold)
			_see_materials.append(gold)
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
		_see_materials.append(bark)
		return bark
	if kind == "Mushrooms":
		# Mesmo shader dos troncos, parado. O material padrão do pack só compilaria quando o primeiro
		# cogumelo entrasse no alcance, travando a condução por cerca de um segundo.
		var cap := ShaderMaterial.new()
		cap.shader = _bark_shader
		cap.set_shader_parameter("tex", texture)
		cap.set_shader_parameter("tint", Color(0.9, 0.86, 0.8))
		cap.set_shader_parameter("wind", 0.0)
		_see_materials.append(cap)
		return cap
	if kind == "Rocks" or kind == "PathRocks":
		var rock := ShaderMaterial.new()
		rock.shader = _rock_shader
		rock.set_shader_parameter("tex", texture)
		rock.set_shader_parameter("mesh_min_y", box.position.y)
		rock.set_shader_parameter("mesh_height", box.size.y)
		_see_materials.append(rock)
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
	_see_materials.append(leaf)
	return leaf


func _place_installations() -> void:
	# Filho deste nó (sem transformação própria): as posições abaixo já são globais.
	var holder := Node3D.new()
	holder.name = "Instalacoes"
	add_child(holder)
	var seen: Dictionary = {}
	for site: String in SITES:
		var marker := world.get_node_or_null("Sites/" + site) as Marker3D
		var packed := load(SITES[site]) as PackedScene
		if marker == null or packed == null:
			push_warning("SerraArt: instalação não colocada: " + site)
			continue
		var place := packed.instantiate() as Node3D
		place.name = site
		place.position = marker.global_position
		# Repetidor (WP-12B), pátio (WP-12C) e captação (WP-12D) são remontados por código sobre as cenas antigas.
		if site == "Repetidor":
			place.set_script(Repeater)
		elif site == "PatioIndustrial":
			place.set_script(Yard)
		elif site == "Captacao":
			place.set_script(Intake)
		holder.add_child(place)
		for area: Rect2 in place.get_meta("keep_out", []):
			keep_out.append(Rect2(area.position + Vector2(marker.global_position.x, marker.global_position.z), area.size))
		_collect_warmup(place, seen)


# Um representante por programa gráfico: material próprio (com e sem sombra) e o texto das placas.
func _collect_warmup(place: Node3D, seen: Dictionary) -> void:
	for node: Node in place.find_children("*", "GeometryInstance3D", true, false):
		var visual := node as GeometryInstance3D
		var key: Array = ["texto"]
		var mesh_node := visual as MeshInstance3D
		if mesh_node != null:
			# O programa gráfico é do shader quando houver; senão, do próprio material.
			var program: Resource = mesh_node.material_override
			if program is ShaderMaterial:
				program = (program as ShaderMaterial).shader
			key = [program, mesh_node.cast_shadow]
		if not seen.has(key):
			seen[key] = true
			warmup_nodes.append(visual)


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
