extends Node3D
## Composição ambiental da oficina (WP-03C): modelos Kenney City/Factory sobre o pátio da Serra.
## A cena é gerada por tools/art/build_oficina_scene.py. Aqui só se ajusta o custo: peças pequenas
## somem à distância e não projetam sombra. Prédios e tanques mantêm sombra e visibilidade total.


func _ready() -> void:
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var size: Vector3 = mesh_node.get_aabb().size * mesh_node.global_transform.basis.get_scale()
		if maxf(size.x, maxf(size.y, size.z)) < 3.2:
			mesh_node.visibility_range_end = 170.0
			mesh_node.visibility_range_end_margin = 10.0
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
