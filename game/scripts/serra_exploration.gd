extends Node3D
## O ponto de recuperação inicial é capturado pela van no próprio _ready.

func _enter_tree() -> void:
	var pad: Marker3D = $World/Sites/Oficina
	var route: Curve3D = $World/Routes/Circuito.curve
	var direction: Vector3 = route.sample_baked(8.0) - route.get_point_position(0)
	var van: RigidBody3D = $VanPrototype
	van.position = pad.position + Vector3.UP * 1.3
	van.rotation.y = atan2(-direction.x, -direction.z)


func _ready() -> void:
	preload("res://scripts/audio_settings.gd").load_and_apply()
	var engine: Node = $VanPrototype/VanEngineAudio
	engine.set_vehicle($VanPrototype)
	if not $VisualWarmup.is_prepared:
		await $VisualWarmup.prepared
	engine.engine_enabled = true
