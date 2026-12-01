extends RefCounted
## Trajetória da apresentação da van, usada pela própria câmera de condução (camera_follow.gd):
## começa à esquerda, passa pela frente e pela direita e termina exatamente na pose de condução.
## Tudo é medido em torno da van (azimute a partir da traseira, positivo para a direita dela).
## A distância é conferida contra o cenário antes de começar, para não atravessar nada.

const DURATION: float = 5.6
## Reinício: só o último quarto de volta, pela direita.
const SHORT_DURATION: float = 2.2
## Tempo para chegar à traseira quando o jogador pula.
const SKIP_DURATION: float = 0.5
## Poses ao longo da volta: [azimute em graus, distância, altura da lente, altura olhada, abertura].
const KEYS: Array = [
	[270.0, 7.0, 1.55, 0.85, 50.0],
	[225.0, 6.7, 1.25, 0.85, 47.0],
	[180.0, 6.4, 1.05, 0.9, 44.0],
	[135.0, 6.6, 1.35, 0.85, 47.0],
	[90.0, 7.0, 1.9, 0.85, 52.0],
	[0.0, 7.8, 3.4, 0.9, 66.0],
]
## Parte do percurso em que a pose passa a ser a da câmera de condução.
const HANDOFF_START: float = 0.6
## A lente nunca chega mais perto que isto do centro da van (a carroceria tem uns 2,4 m).
const MIN_RADIUS: float = 4.2
const WALL_GAP: float = 0.7
const GROUND_GAP: float = 0.55
const SAMPLES: int = 54
const FOCUS_HEIGHT: float = 0.9

var _origin := Vector3.ZERO
var _yaw: float = 0.0
var _start_azimuth: float = 270.0
var _duration: float = DURATION
var _time: float = 0.0
## Distância e altura extra permitidas em cada azimute amostrado, de 0 a 270 graus.
var _radius := PackedFloat32Array()
var _raise := PackedFloat32Array()
## Pose atual (azimute, distância, altura), guardada para o salto até a traseira.
var _pose := Vector3.ZERO
var _look_basis := Basis.IDENTITY
var _fov: float = 50.0
var _skip_time: float = -1.0
var _skip_from: Dictionary = {}


## "ignored" são os corpos que não bloqueiam a lente (a própria van).
func setup(space: PhysicsDirectSpaceState3D, van: Transform3D, ignored: Array[RID], short: bool) -> void:
	_origin = van.origin
	var forward := Vector3(-van.basis.z.x, 0.0, -van.basis.z.z).normalized()
	_yaw = atan2(-forward.x, -forward.z)
	_start_azimuth = 90.0 if short else KEYS[0][0]
	_duration = SHORT_DURATION if short else DURATION
	_time = 0.0
	_skip_time = -1.0
	_survey(space, ignored)


func get_duration() -> float:
	return _duration


## Fração do percurso já feita, de 0 a 1.
func get_progress() -> float:
	return clampf(_time / _duration, 0.0, 1.0)


func get_azimuth() -> float:
	return _pose.x


func skip() -> void:
	if _skip_time >= 0.0 or is_done():
		return
	_skip_time = 0.0
	_skip_from = {"pose": _pose, "basis": _look_basis, "fov": _fov}


func is_done() -> bool:
	return _skip_time >= SKIP_DURATION or (_skip_time < 0.0 and _time >= _duration)


## Avança e devolve [transformação, abertura] da lente. "rig" é a pose de condução deste quadro:
## no fim, a resposta é exatamente ela.
func advance(delta: float, rig: Transform3D, rig_fov: float) -> Array:
	var rig_pose: Vector3 = _to_pose(rig.origin)
	var weight: float
	var pose: Vector3
	var basis: Basis
	var fov: float
	if _skip_time >= 0.0:
		_skip_time = minf(_skip_time + delta, SKIP_DURATION)
		weight = smoothstep(0.0, 1.0, _skip_time / SKIP_DURATION)
		var from: Vector3 = _skip_from.pose
		# Pelo lado mais curto, sem cruzar a van.
		var turn: float = wrapf(rig_pose.x - from.x, -180.0, 180.0)
		pose = Vector3(from.x + turn * weight, lerpf(from.y, rig_pose.y, weight), lerpf(from.z, rig_pose.z, weight))
		basis = (_skip_from.basis as Basis).slerp(rig.basis.orthonormalized(), weight)
		fov = lerpf(_skip_from.fov, rig_fov, weight)
	else:
		_time = minf(_time + delta, _duration)
		var x: float = _time / _duration
		# Sai e chega devagar, sem parar no meio.
		var u: float = lerpf(x, smoothstep(0.0, 1.0, x), 0.7)
		weight = smoothstep(HANDOFF_START, 1.0, u)
		var end_azimuth: float = wrapf(rig_pose.x, -90.0, 270.0)
		var azimuth: float = lerpf(_start_azimuth, end_azimuth, u)
		var key: Array = _key_at(azimuth)
		var radius: float = minf(key[1], _sample(_radius, azimuth))
		var height: float = float(key[2]) + _sample(_raise, azimuth)
		pose = Vector3(azimuth, lerpf(radius, rig_pose.y, weight), lerpf(height, rig_pose.z, weight))
		var eye: Vector3 = _to_world(pose)
		var look := Basis.looking_at(_origin + Vector3.UP * float(key[3]) - eye)
		basis = look.slerp(rig.basis.orthonormalized(), weight)
		fov = lerpf(key[4], rig_fov, weight)
	_pose = pose
	_look_basis = basis
	_fov = fov
	if is_done():
		return [rig, rig_fov]
	return [Transform3D(basis, _to_world(pose)), fov]


# Pose (azimute em graus, distância horizontal, altura sobre a van) de um ponto do mundo.
func _to_pose(point: Vector3) -> Vector3:
	var local: Vector3 = (point - _origin).rotated(Vector3.UP, -_yaw)
	return Vector3(rad_to_deg(atan2(local.x, local.z)), Vector2(local.x, local.z).length(), local.y)


func _to_world(pose: Vector3) -> Vector3:
	var angle: float = deg_to_rad(pose.x)
	return _origin + Vector3(sin(angle) * pose.y, pose.z, cos(angle) * pose.y).rotated(Vector3.UP, _yaw)


# Interpolação suave entre as poses vizinhas (a lista vai do maior azimute para o menor).
func _key_at(azimuth: float) -> Array:
	for i in KEYS.size() - 1:
		var high: Array = KEYS[i]
		var low: Array = KEYS[i + 1]
		if azimuth >= low[0] or i == KEYS.size() - 2:
			var t: float = clampf((high[0] - azimuth) / (high[0] - low[0]), 0.0, 1.0)
			var out: Array = [azimuth]
			for k in range(1, 5):
				out.append(lerpf(high[k], low[k], t))
			return out
	return KEYS[0]


# Quanto cabe em cada direção: se algo sólido encurta demais, a lente sobe para passar por cima.
func _survey(space: PhysicsDirectSpaceState3D, ignored: Array[RID]) -> void:
	_radius.resize(SAMPLES + 1)
	_raise.resize(SAMPLES + 1)
	var query := PhysicsRayQueryParameters3D.new()
	query.exclude = ignored
	var focus: Vector3 = _origin + Vector3.UP * FOCUS_HEIGHT
	for i in SAMPLES + 1:
		var azimuth: float = 270.0 * i / SAMPLES
		var key: Array = _key_at(azimuth)
		var radius: float = key[1]
		var raise: float = 0.0
		for attempt in 5:
			radius = key[1]
			# Três raios: o centro e uma folga de cada lado, para quinas.
			for side: float in [-6.0, 0.0, 6.0]:
				var eye: Vector3 = _to_world(Vector3(azimuth + side, float(key[1]) + WALL_GAP, float(key[2]) + raise))
				query.from = focus
				query.to = eye
				var hit: Dictionary = space.intersect_ray(query)
				if not hit.is_empty():
					var share: float = focus.distance_to(hit.position) / focus.distance_to(eye)
					radius = minf(radius, (float(key[1]) + WALL_GAP) * share - WALL_GAP)
			if radius >= MIN_RADIUS:
				break
			raise += 0.8
		radius = maxf(radius, MIN_RADIUS)
		# Nunca rente ao chão.
		var spot: Vector3 = _to_world(Vector3(azimuth, radius, 0.0))
		query.from = spot + Vector3.UP * 12.0
		query.to = spot + Vector3.DOWN * 12.0
		var ground: Dictionary = space.intersect_ray(query)
		if not ground.is_empty() and ground.position.y < _origin.y + float(key[2]) + raise + 2.0:
			raise = maxf(raise, ground.position.y + GROUND_GAP - _origin.y - float(key[2]))
		_radius[i] = radius
		_raise[i] = raise
	_soften(_radius, true)
	_soften(_raise, false)


# Alarga cada aperto aos vizinhos e depois suaviza, sem trancos na trajetória.
func _soften(values: PackedFloat32Array, keep_low: bool) -> void:
	var spread: PackedFloat32Array = values.duplicate()
	for i in values.size():
		for k in range(maxi(0, i - 4), mini(values.size(), i + 5)):
			spread[i] = minf(spread[i], values[k]) if keep_low else maxf(spread[i], values[k])
	for i in values.size():
		var sum: float = 0.0
		var count: int = 0
		for k in range(maxi(0, i - 3), mini(values.size(), i + 4)):
			sum += spread[k]
			count += 1
		values[i] = sum / count


func _sample(values: PackedFloat32Array, azimuth: float) -> float:
	var at: float = clampf(azimuth / 270.0, 0.0, 1.0) * SAMPLES
	var i: int = mini(floori(at), SAMPLES - 1)
	return lerpf(values[i], values[i + 1], at - i)
