extends RefCounted
## Peças dos efeitos visuais (WP-04B): malhas low-poly, materiais de desenho e emissores.
## Todo material de processo sai de um dos três moldes de movimento e depois só muda números. Assim
## existem poucos shaders, todos vistos no preparo gráfico, e trocar de superfície nunca compila.

const PUFF := preload("res://assets/effects/fx_puff.gdshader")
const SOLID := preload("res://assets/effects/fx_solid.gdshader")
const FOAM := preload("res://assets/effects/fx_foam.gdshader")
const FLAME := preload("res://assets/effects/fx_flame.gdshader")
## Nós deste grupo são desenhados uma vez pelo preparo gráfico.
const WARMUP_GROUP := &"fx_warmup"

## DRIFT: nuvem que freia e cresce. TUMBLE: pedaço que gira. DART: risco alinhado ao próprio voo.
enum Motion { DRIFT, TUMBLE, DART }


# ---------------------------------------------------------------- emissores

static func emitter(label: String, amount: int, lifetime: float, mesh: Mesh, motion_material: ParticleProcessMaterial) -> GPUParticles3D:
	var node := GPUParticles3D.new()
	node.name = label
	node.amount = amount
	node.lifetime = lifetime
	node.randomness = 0.35
	node.emitting = false
	# Emite a cada quadro desenhado: em alta velocidade, 30 por segundo deixaria buracos no rastro.
	node.fixed_fps = 0
	node.interpolate = false
	node.local_coords = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# As partículas ficam no mundo enquanto o emissor segue: a caixa precisa cobrir o rastro.
	node.visibility_aabb = AABB(Vector3(-50, -14, -50), Vector3(100, 28, 100))
	node.process_material = motion_material
	node.draw_pass_1 = mesh
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.add_to_group(WARMUP_GROUP)
	return node


## Material de processo. A direção é local ao emissor: +Y para cima, +Z para onde jogar.
static func process(motion: Motion) -> ParticleProcessMaterial:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(0.08, 0.03, 0.08)
	material.direction = Vector3(0.0, 0.5, 1.0)
	material.spread = 30.0
	material.initial_velocity_min = 1.0
	material.initial_velocity_max = 2.0
	material.gravity = Vector3(0.0, -9.0, 0.0)
	material.scale_min = 0.8
	material.scale_max = 1.2
	material.color = Color.WHITE
	# Entra de leve, some no fim; cada partícula sorteia um tom um pouco mais claro ou escuro.
	material.color_ramp = _ramp([0.0, 0.08, 0.6, 1.0], [Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	material.color_initial_ramp = _ramp([0.0, 1.0], [Color(0.78, 0.78, 0.78), Color(1.12, 1.12, 1.12)])
	match motion:
		Motion.DRIFT:
			material.scale_curve = _curve([Vector2(0.0, 0.35), Vector2(0.25, 0.75), Vector2(1.0, 1.35)])
			material.angle_min = -180.0
			material.angle_max = 180.0
			material.damping_min = 1.2
			material.damping_max = 2.4
		Motion.TUMBLE:
			material.scale_curve = _curve([Vector2(0.0, 1.0), Vector2(0.7, 1.0), Vector2(1.0, 0.25)])
			material.angle_min = -180.0
			material.angle_max = 180.0
			material.angular_velocity_min = -520.0
			material.angular_velocity_max = 520.0
		Motion.DART:
			material.scale_curve = _curve([Vector2(0.0, 0.5), Vector2(0.2, 1.1), Vector2(1.0, 0.3)])
			material.particle_flag_align_y = true
	return material


static func _ramp(offsets: Array, colors: Array) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = 64
	return texture


static func _curve(points: Array) -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = 1.5
	for point: Vector2 in points:
		curve.add_point(point)
	var texture := CurveTexture.new()
	texture.curve = curve
	texture.width = 64
	return texture


# ---------------------------------------------------------------- malhas

static func _material(shader: Shader, priority: int = 0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	return material


## Quadrado de 1 m para a nuvem.
static func puff_mesh() -> Mesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	mesh.material = _material(PUFF, 1)
	return mesh


## Quadrado de 1 m para a espuma; o shader o deita na água.
static func foam_mesh() -> Mesh:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE
	mesh.material = _material(FOAM, 1)
	return mesh


## Torrão ou pedrisco: octaedro torto, cerca de 1 m (o material de processo dá o tamanho).
static func chunk_mesh(shade: float = 0.68) -> Mesh:
	var tips := [Vector3(0.55, 0.02, 0.05), Vector3(-0.45, 0.08, -0.05), Vector3(0.06, 0.4, -0.08), Vector3(-0.05, -0.36, 0.04), Vector3(0.1, 0.05, 0.5), Vector3(-0.12, -0.04, -0.42)]
	return _shaded(_octahedron(tips), shade)


## Gota ou jato no eixo Y: cabeça redonda à frente do voo e cauda que afina, para ler como líquido.
## "shade" é o brilho do lado sem sol: baixo no barro, alto na água e nas faíscas.
static func streak_mesh(shade: float = 0.68) -> Mesh:
	# (posição no eixo, raio)
	var profile := [Vector2(-0.58, 0.0), Vector2(-0.24, 0.05), Vector2(0.06, 0.13), Vector2(0.24, 0.12), Vector2(0.36, 0.0)]
	var corners: Array = []
	for i in 5:
		for k in profile.size() - 1:
			var ring: Array = []
			for pair: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var point: Vector2 = profile[pair[1]]
				ring.append(Vector3(cos(TAU * pair[0] / 5.0) * point.y, point.x, sin(TAU * pair[0] / 5.0) * point.y))
			if profile[k].y > 0.0:
				corners.append_array([ring[0], ring[1], ring[2]])
			if profile[k + 1].y > 0.0:
				corners.append_array([ring[0], ring[2], ring[3]])
	return _shaded(_triangles(corners), shade)


## Raminho: três folhas pontudas em leque, para as copas não soltarem losangos soltos.
static func foliage_mesh() -> Mesh:
	var corners: Array = []
	for leaf: Array in [[0.0, 0.0, 1.0], [2.2, 0.12, 0.8], [-2.0, -0.1, 0.72]]:
		var turn := Basis(Vector3.BACK, leaf[0]) * Basis(Vector3.RIGHT, leaf[1] * 3.0)
		var points: Array = []
		for p: Vector3 in [Vector3(0, 0, 0), Vector3(0.17, 0.16, 0.04), Vector3(0.13, 0.4, 0.03), Vector3(0, 0.6, 0), Vector3(-0.13, 0.38, 0.0), Vector3(-0.16, 0.15, -0.02)]:
			points.append(turn * (p * float(leaf[2])))
		for k in range(1, points.size() - 1):
			corners.append_array([points[0], points[k], points[k + 1]])
	return _shaded(_triangles(corners), 0.8)


static func _shaded(mesh: Mesh, shade: float) -> Mesh:
	(mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("shade_floor", shade)
	return mesh


## Lasca de madeira: comprida, fina e pontuda.
static func splinter_mesh() -> Mesh:
	var tips := [Vector3(0.1, 0.0, 0.02), Vector3(-0.08, 0.04, 0.0), Vector3(0.03, 0.62, 0.0), Vector3(-0.02, -0.45, 0.02), Vector3(0.0, 0.02, 0.05), Vector3(0.02, -0.02, -0.05)]
	return _octahedron(tips)


## Folha ou talo de capim: duas faces planas em losango.
static func leaf_mesh(width: float = 0.55) -> Mesh:
	var points := [Vector3(0, -0.5, 0), Vector3(width * 0.5, -0.05, 0.06), Vector3(0, 0.5, 0), Vector3(-width * 0.5, 0.05, -0.04)]
	return _triangles([points[0], points[1], points[2], points[0], points[2], points[3]])


static func _octahedron(t: Array) -> Mesh:
	var corners: Array = []
	for x in 2:
		for y in 2:
			for z in 2:
				corners.append_array([t[x], t[2 + y], t[4 + z]])
	return _triangles(corners)


static func _triangles(corners: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector3.ZERO
	for corner: Vector3 in corners:
		middle += corner / corners.size()
	for i in range(0, corners.size(), 3):
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[i + 1]
		var c: Vector3 = corners[i + 2]
		var cross: Vector3 = (b - a).cross(c - a)
		# Face externa em sentido horário, com a normal apontando para fora.
		if cross.dot((a + b + c) / 3.0 - middle) > 0.0:
			var swap: Vector3 = b
			b = c
			c = swap
			cross = -cross
		var normal: Vector3 = -cross.normalized()
		for corner: Vector3 in [a, b, c]:
			tool.set_color(Color.WHITE)
			tool.set_normal(normal)
			tool.add_vertex(corner)
	var mesh: ArrayMesh = tool.commit()
	mesh.surface_set_material(0, _material(SOLID))
	return mesh


## Chama de comprimento 1 ao longo de +Z, com seção em estrela e línguas abertas para os lados.
static func flame_mesh(radius: float, sides: int, tongues: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Perfil: (posição no comprimento, raio relativo): estreita na boca, barriga e ponta.
	var profile := [Vector2(0.0, 0.32), Vector2(0.13, 0.85), Vector2(0.32, 1.0), Vector2(0.58, 0.68), Vector2(0.8, 0.34), Vector2(1.0, 0.0)]
	for i in sides:
		for k in profile.size() - 1:
			var corners: Array = []
			for pair: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var point: Vector2 = profile[pair[1]]
				var angle: float = TAU * pair[0] / sides
				var star: float = 1.0 if (pair[0] % sides) % 2 == 0 else 0.58
				var reach: float = radius * point.y * (star if pair[1] > 0 else 1.0)
				corners.append([Vector3(cos(angle) * reach, sin(angle) * reach, point.x), Vector2(float(pair[0]) / sides, point.x)])
			for index in [0, 1, 2, 0, 2, 3]:
				tool.set_uv(corners[index][1])
				tool.add_vertex(corners[index][0])
	for i in tongues:
		var angle: float = TAU * (i + 0.35) / tongues
		var out := Vector3(cos(angle), sin(angle), 0.0)
		var across := Vector3(-sin(angle), cos(angle), 0.0) * radius * 0.45
		var root: Vector3 = out * radius * 0.45 + Vector3(0, 0, 0.1)
		var tip: Vector3 = out * radius * 1.8 + Vector3(0, 0, 0.66)
		for corner: Array in [[root + across, 0.1], [tip, 0.82], [root - across, 0.1]]:
			tool.set_uv(Vector2((i + 0.35) / tongues, corner[1]))
			tool.add_vertex(corner[0])
	return tool.commit()
