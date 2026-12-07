extends RefCounted
## Leitura da van para o áudio, feita uma vez por passo de física e partilhada pelos componentes.
## Só lê o que o controlador e as partículas já calculam: nenhuma consulta física nova.

## Pisos, na ordem de van_surface_particles.Ground.
enum Ground { DIRT, GRASS, ROCK, MUD, WATER, ASPHALT }

var velocity := Vector3.ZERO
var previous_velocity := Vector3.ZERO
var spin := Vector3.ZERO
var previous_spin := Vector3.ZERO
## Velocidade horizontal e velocidade ao longo do nariz (negativa = de ré), em m/s.
var speed: float = 0.0
var forward_speed: float = 0.0
var side_speed: float = 0.0
var throttle: float = 0.0
var handbrake: bool = false
var grounded: bool = true
var air_time: float = 0.0
## Tempo com menos de duas rodas apoiadas (no ar, de lado ou de teto): o motor gira solto.
var free_time: float = 0.0
## Maior velocidade de queda desde que saiu do chão; zera depois do toque.
var fall_speed: float = 0.0
## Preenchidos só no passo em que a van volta a tocar o chão.
var landed_after: float = 0.0
var landed_speed: float = 0.0
var body_contacts: int = 0
var up_y: float = 1.0
## Componente vertical do nariz: positivo subindo.
var slope: float = 0.0
var in_mud: bool = false
var in_water: bool = false
var turbo: bool = false
## Fração das rodas sobre cada piso (0 no ar).
var ground_share := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
## Verdadeiro no passo em que a van foi reposicionada (R, resgate, teleporte).
var jumped: bool = false

var _position := Vector3.ZERO
var _primed: bool = false
var _particles: Node = null


func reset() -> void:
	_primed = false
	_particles = null


func read(van: RigidBody3D, delta: float) -> void:
	var position_now: Vector3 = van.global_position
	previous_velocity = velocity if _primed else van.linear_velocity
	velocity = van.linear_velocity
	previous_spin = spin if _primed else van.angular_velocity
	spin = van.angular_velocity
	var budget: float = maxf(3.0, maxf(velocity.length(), previous_velocity.length()) * delta * 2.5)
	jumped = _primed and position_now.distance_to(_position) > budget
	jumped = jumped or (van.has_method("is_reset_pending") and van.is_reset_pending())
	_position = position_now
	_primed = true
	var basis: Basis = van.global_basis
	speed = Vector2(velocity.x, velocity.z).length()
	forward_speed = velocity.dot(-basis.z)
	side_speed = velocity.dot(basis.x)
	up_y = basis.y.y
	slope = -basis.z.y
	var live: bool = van.get("player_input_enabled") != false
	throttle = Input.get_axis("reverse", "accelerate") if live else 0.0
	handbrake = live and Input.is_action_pressed("handbrake")
	in_mud = van.get("in_mud") == true
	in_water = van.get("in_water") == true
	turbo = van.get("turbo_active") == true
	var contacts: int = int(van.get("ground_contacts")) if "ground_contacts" in van else 4
	body_contacts = van.get_contact_count()
	grounded = contacts >= 2
	landed_after = 0.0
	landed_speed = 0.0
	free_time = 0.0 if grounded or jumped else free_time + delta
	if jumped:
		previous_velocity = velocity
		previous_spin = spin
		air_time = 0.0
		fall_speed = 0.0
	elif contacts == 0 and body_contacts == 0:
		air_time += delta
		fall_speed = maxf(fall_speed, -velocity.y)
	else:
		if air_time > 0.0:
			landed_after = air_time
			landed_speed = fall_speed
		air_time = 0.0
		fall_speed = 0.0
	_read_ground(van, contacts)


func _read_ground(van: RigidBody3D, contacts: int) -> void:
	ground_share.fill(0.0)
	if _particles == null:
		_particles = van.get_node_or_null("SurfaceParticles")
	if _particles != null:
		# O piso sob cada roda já é identificado pelas partículas (-1 = no ar).
		for ground: int in _particles.wheel_ground:
			if ground >= 0:
				ground_share[ground] += 0.25
		return
	if contacts > 0:
		var kind: int = Ground.WATER if in_water else (Ground.MUD if in_mud else Ground.DIRT)
		ground_share[kind] = contacts / 4.0
