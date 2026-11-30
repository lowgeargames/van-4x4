extends SceneTree
## Fotografa o fundo do menu principal na própria Serra: a van num mirante sobre a represa, ao
## entardecer. Só a foto muda a luz; o mundo jogável não é alterado nem salvo. Precisa de janela.
##   godot --path game --audio-driver Dummy --script <caminho absoluto deste arquivo>
## Argumento opcional (depois de --): arquivo de saída. Padrão: res://assets/ui/menu/serra_van.webp

const OUTPUT := "res://assets/ui/menu/serra_van.webp"
const SIZE := Vector2i(2560, 1440)
## Desenhado maior e reduzido, para alisar bordas e folhagem.
const RENDER := Vector2i(3840, 2160)

# Ponto da câmera, alvo da vista (a represa) e pose da van em relação à câmera.
const SPOT := Vector2(-218.0, -250.0)
const TARGET := Vector2(130.0, 8.0)
const VAN_TURN: float = 50.0
const VAN_DISTANCE: float = 8.2
const VAN_SIDE: float = 2.6
const CAMERA_RISE: float = 1.7
const CAMERA_FOV: float = 42.0
const STEERING: float = 22.0

var _scene: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("build_menu_backdrop: precisa de janela.")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var output: String = args[0] if not args.is_empty() else OUTPUT
	_scene = (load("res://scenes/serra_exploration.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene
	var warmup: Node = _scene.get_node("VisualWarmup")
	while not warmup.is_prepared:
		await process_frame
	var ahead := Vector3(TARGET.x - SPOT.x, 0.0, TARGET.y - SPOT.y).normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	var van: RigidBody3D = await _park(ahead, right)
	_light(ahead, right)
	var viewport := SubViewport.new()
	viewport.size = RENDER
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.world_3d = _scene.get_world_3d()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.fov = CAMERA_FOV
	camera.far = 1700.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	viewport.add_child(camera)
	var middle: Vector3 = van.global_position - van.global_basis.y * 0.74
	var eye := _ground(Vector3(SPOT.x, 0.0, SPOT.y), van)
	camera.global_position = Vector3(SPOT.x, maxf(eye.y, middle.y) + CAMERA_RISE, SPOT.y)
	camera.look_at(middle + Vector3.UP * 1.7 - right * (VAN_DISTANCE * 0.34))
	camera.current = true
	# A mesma vista na câmera da janela, para as distâncias de visibilidade valerem.
	var main_camera: Camera3D = _scene.get_node("CameraRig/FollowCamera")
	main_camera.global_transform = camera.global_transform
	main_camera.fov = CAMERA_FOV
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var error: Error = image.save_webp(output, true, 0.9)
	print("fundo do menu: ", output, " ", error_string(error))
	quit(0 if error == OK else 1)


# Deixa a van assentar na suspensão antes de congelar, com as rodas da frente esterçadas.
func _park(ahead: Vector3, right: Vector3) -> RigidBody3D:
	for path in ["DrivingHUD", "StuntRewards", "PauseMenu"]:
		var layer: Node = _scene.get_node_or_null(path)
		if layer != null:
			layer.visible = false
	var rig: Node = _scene.get_node("CameraRig")
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	var main_camera: Camera3D = rig.get_node("FollowCamera")
	main_camera.top_level = true
	main_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var van: RigidBody3D = _scene.get_node("VanPrototype")
	van.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var center := Vector3(SPOT.x, 0.0, SPOT.y) + ahead * VAN_DISTANCE + right * VAN_SIDE
	var nose := (-ahead).rotated(Vector3.UP, deg_to_rad(-VAN_TURN))
	var side := nose.cross(Vector3.UP).normalized()
	var wheels: Array[Vector3] = []
	for offset: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		wheels.append(_ground(center + side * offset.x * 1.05 + nose * offset.y * 1.6, van))
	var middle := (wheels[0] + wheels[1] + wheels[2] + wheels[3]) / 4.0
	var forward := ((wheels[0] + wheels[1]) - (wheels[2] + wheels[3])).normalized()
	var across := ((wheels[1] + wheels[3]) - (wheels[0] + wheels[2])).normalized()
	var up := across.cross(forward).normalized()
	if up.y < 0.0:
		up = -up
	van.global_transform = Transform3D(Basis.looking_at(forward, up), middle + up)
	van.linear_velocity = Vector3.ZERO
	van.angular_velocity = Vector3.ZERO
	van.set_player_input_enabled(false)
	van.sleeping = false
	for i in 150:
		await physics_frame
	van.freeze = true
	van.process_mode = Node.PROCESS_MODE_DISABLED
	for wheel: String in ["WheelFrontLeft", "WheelFrontRight"]:
		(van.get_node(wheel + "/WheelVisual") as Node3D).rotation.y = deg_to_rad(STEERING)
	return van


# Sol baixo atrás da câmera, à esquerda, pegando a frente e o flanco visíveis.
func _light(ahead: Vector3, right: Vector3) -> void:
	var sun: DirectionalLight3D = _scene.get_node("Sun")
	sun.directional_shadow_max_distance = 220.0
	var to_sun := (-ahead * 0.55 - right * 0.75 + Vector3.UP * 0.42).normalized()
	sun.look_at_from_position(Vector3.ZERO, -to_sun, Vector3.UP)
	sun.light_color = Color(1.0, 0.76, 0.5)
	sun.light_energy = 0.88
	var env: Environment = (_scene.get_node("Environment") as WorldEnvironment).environment
	env.ambient_light_color = Color(0.66, 0.66, 0.82)
	env.ambient_light_energy = 0.72
	env.fog_light_color = Color(0.86, 0.69, 0.64)
	env.fog_density = 0.0011
	var sky: ShaderMaterial = env.sky.sky_material
	sky.set_shader_parameter("sun_dir", (ahead * 0.86 + right * 0.3 + Vector3.UP * 0.12).normalized())
	sky.set_shader_parameter("top_color", Color(0.24, 0.36, 0.62))
	sky.set_shader_parameter("mid_color", Color(0.72, 0.66, 0.76))
	sky.set_shader_parameter("horizon_color", Color(1.0, 0.76, 0.52))
	sky.set_shader_parameter("cloud_color", Color(1.0, 0.86, 0.7))
	sky.set_shader_parameter("cloud_shadow", Color(0.62, 0.5, 0.64))


func _ground(at: Vector3, van: RigidBody3D) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 400.0, at.z), Vector3(at.x, -10.0, at.z))
	query.exclude = [van.get_rid()]
	var hit := _scene.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else at
