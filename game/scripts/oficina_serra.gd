extends Node3D
## Composição ambiental da oficina (WP-03C): modelos Kenney City/Factory sobre o pátio da Serra.
## A cena é gerada por tools/art/build_oficina_scene.gd. Aqui se ajustam a aparência (um material
## por colormap) e o custo: peças pequenas somem à distância e não projetam sombra.

const LOOK := preload("res://assets/environment/serra/shaders/serra_workshop.gdshader")


func _ready() -> void:
	var materials: Dictionary = {}
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		for surface in mesh_node.mesh.get_surface_count():
			var source := mesh_node.mesh.surface_get_material(surface) as BaseMaterial3D
			if source == null or source.albedo_texture == null:
				continue
			var texture: Texture2D = source.albedo_texture
			if not materials.has(texture):
				var look := ShaderMaterial.new()
				look.shader = LOOK
				look.set_shader_parameter("tex", texture)
				materials[texture] = look
			mesh_node.set_surface_override_material(surface, materials[texture])
		var size: Vector3 = mesh_node.get_aabb().size * mesh_node.global_transform.basis.get_scale()
		if maxf(size.x, maxf(size.y, size.z)) < 3.2:
			mesh_node.visibility_range_end = 170.0
			mesh_node.visibility_range_end_margin = 10.0
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
