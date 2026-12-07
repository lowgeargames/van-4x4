extends RefCounted
## Modelo da carretinha do gerador LG (WP-12A): geometria própria low-poly, cores nos vértices e o material
## das instalações. A carroceria vira uma malha só; as quatro rodas dividem outra.
## Origem do corpo a 0,70 m do chão, no meio do chassi; a lança aponta para -Z.

const Parts = preload("res://scripts/mission_parts.gd")

const WHEEL_RADIUS: float = 0.38

const YELLOW := Color(0.95, 0.66, 0.05)
const YELLOW_LIGHT := Color(0.99, 0.72, 0.09)
const YELLOW_DARK := Color(0.66, 0.44, 0.04)
const CHASSIS := Color(0.115, 0.12, 0.135)
const BLACK := Color(0.045, 0.045, 0.05)
const RUBBER := Color(0.065, 0.065, 0.07)
const METAL := Color(0.52, 0.54, 0.57)
const STEEL := Color(0.27, 0.29, 0.31)
const CREAM := Color(0.96, 0.92, 0.8)
const RED := Color(0.82, 0.09, 0.05)
const AMBER := Color(1.0, 0.55, 0.05)
const GREEN := Color(0.2, 0.95, 0.35)
const SCREEN := Color(0.1, 0.5, 0.55)
const MUD := Color(0.29, 0.19, 0.1)


static func _box(to: Node3D, at: Vector3, size: Vector3, color: Color, turn: Vector3 = Vector3.ZERO, glow: float = 0.0, shadow: bool = false) -> void:
	Parts.box(to, at, size, color, glow, turn, shadow)


# Cilindro ao longo de um eixo (0 = X, 1 = Y, 2 = Z).
static func _round(to: Node3D, at: Vector3, radius: float, length: float, color: Color, axis: int = 1, sides: int = 12) -> void:
	var turn := Vector3.ZERO
	if axis == 0:
		turn = Vector3(0, 0, PI * 0.5)
	elif axis == 2:
		turn = Vector3(PI * 0.5, 0, 0)
	to.add_child(Parts.visual(Parts.cylinder_mesh(radius, length, color, sides), at, turn))


# Barra entre dois pontos no plano horizontal.
static func _beam(to: Node3D, from: Vector3, end: Vector3, thickness: float, color: Color) -> void:
	var way: Vector3 = end - from
	_box(to, (from + end) * 0.5, Vector3(thickness, thickness, way.length()), color, Vector3(0, atan2(way.x, way.z), 0), 0.0, true)


## Carroceria, chassi, lança e todos os detalhes fixos.
static func body() -> Node3D:
	var node := Node3D.new()
	node.name = "Casco"
	_chassis(node)
	_cabinet(node)
	for side: float in [-1.0, 1.0]:
		_side(node, side)
		_fender(node, side)
	_front_and_rear(node)
	_roof(node)
	_extras(node)
	Parts.bake(node)
	return node


static func _chassis(to: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		_box(to, Vector3(side * 0.55, -0.17, 0.02), Vector3(0.12, 0.17, 2.78), CHASSIS, Vector3.ZERO, 0.0, true)
		# Lança triangular até o engate.
		_beam(to, Vector3(side * 0.55, -0.17, -1.32), Vector3(side * 0.05, -0.15, -2.42), 0.12, CHASSIS)
		# Feixes de mola sob o chassi.
		for z: float in [-0.42, 0.46]:
			_box(to, Vector3(side * 0.55, -0.29, z), Vector3(0.09, 0.05, 0.6), STEEL)
			_box(to, Vector3(side * 0.55, -0.25, z), Vector3(0.08, 0.05, 0.36), STEEL)
	for z: float in [-1.32, -0.45, 0.45, 1.38]:
		_box(to, Vector3(0, -0.16, z), Vector3(1.22, 0.1, 0.1), CHASSIS)
	_box(to, Vector3(0, -0.05, 0.02), Vector3(1.56, 0.07, 2.8), CHASSIS, Vector3.ZERO, 0.0, true)
	for z: float in [-0.42, 0.46]:
		_round(to, Vector3(0, -0.32, z), 0.045, 1.56, STEEL, 0, 8)
	# Engate: bocal, argola e pino.
	_box(to, Vector3(0, -0.13, -2.47), Vector3(0.2, 0.17, 0.2), METAL)
	_round(to, Vector3(0, -0.13, -2.6), 0.075, 0.14, STEEL, 2, 10)
	_round(to, Vector3(0, -0.03, -2.47), 0.03, 0.1, BLACK, 1, 8)
	# Pé de apoio com sapata.
	_round(to, Vector3(0.0, -0.36, -2.08), 0.04, 0.42, METAL, 1, 8)
	_box(to, Vector3(0, -0.58, -2.08), Vector3(0.24, 0.05, 0.24), CHASSIS)
	_round(to, Vector3(0.0, -0.08, -2.08), 0.06, 0.14, RED, 1, 8)
	_box(to, Vector3(0.1, -0.01, -2.08), Vector3(0.16, 0.03, 0.03), BLACK)
	# Corrente de segurança.
	for i in 5:
		_box(to, Vector3(0.17, -0.24 - 0.055 * sin(PI * i / 4.0) * 2.0, -1.98 - i * 0.12), Vector3(0.05, 0.03, 0.1), STEEL, Vector3(0, 0, i * PI * 0.5))


static func _cabinet(to: Node3D) -> void:
	_box(to, Vector3(0, 0.06, 0.12), Vector3(1.54, 0.13, 2.34), CHASSIS, Vector3.ZERO, 0.0, true)
	_box(to, Vector3(0, 0.68, 0.12), Vector3(1.44, 1.12, 2.28), YELLOW, Vector3.ZERO, 0.0, true)
	# Chanfros do teto e cantoneiras.
	_box(to, Vector3(0, 1.27, 0.12), Vector3(1.36, 0.08, 2.22), YELLOW_LIGHT, Vector3.ZERO, 0.0, true)
	_box(to, Vector3(0, 1.33, 0.12), Vector3(1.2, 0.05, 2.06), YELLOW, Vector3.ZERO, 0.0, true)
	for x: float in [-0.715, 0.715]:
		for z: float in [-1.015, 1.255]:
			_box(to, Vector3(x, 0.68, z), Vector3(0.07, 1.12, 0.07), YELLOW_DARK)


# Duas portas de manutenção com dobradiças e puxadores, venezianas e a marca; o painel fica à direita.
static func _side(to: Node3D, side: float) -> void:
	var face: float = side * 0.727
	for door: Array in [[-0.94, 0.08], [0.15, 1.17]]:
		var from: float = door[0]
		var end: float = door[1]
		var middle: float = (from + end) * 0.5
		_box(to, Vector3(face, 0.68, middle), Vector3(0.02, 1.0, end - from + 0.04), BLACK)
		_box(to, Vector3(face + side * 0.012, 0.68, middle), Vector3(0.02, 0.96, end - from - 0.02), YELLOW_LIGHT)
		for y: float in [0.34, 1.02]:
			_box(to, Vector3(face + side * 0.03, y, from + 0.03), Vector3(0.03, 0.13, 0.05), BLACK)
		_box(to, Vector3(face + side * 0.035, 0.7, end - 0.11), Vector3(0.03, 0.13, 0.09), BLACK)
		_box(to, Vector3(face + side * 0.055, 0.7, end - 0.11), Vector3(0.015, 0.03, 0.12), METAL)
	# Venezianas baixas na porta da frente.
	_box(to, Vector3(face + side * 0.022, 0.46, -0.45), Vector3(0.01, 0.4, 0.78), BLACK)
	for i in 6:
		_box(to, Vector3(face + side * 0.036, 0.29 + i * 0.068, -0.45), Vector3(0.03, 0.028, 0.74), YELLOW_DARK, Vector3(0, 0, side * 0.5))
	_brand(to, side, face + side * 0.028, -0.45, 0.93)
	if side > 0.0:
		_panel(to, face + 0.03)
	else:
		# Entrada de ar alta na porta de trás, do lado esquerdo.
		_box(to, Vector3(face - 0.022, 0.74, 0.62), Vector3(0.01, 0.54, 0.66), BLACK)
		for i in 7:
			_box(to, Vector3(face - 0.036, 0.52 + i * 0.075, 0.62), Vector3(0.03, 0.025, 0.62), STEEL, Vector3(0, 0, -0.5))
	# Barro respingado e um arranhão.
	for splat: Array in [[-0.8, 0.12, 0.3, 0.11], [-0.35, 0.09, 0.22, 0.07], [0.35, 0.14, 0.34, 0.16], [0.82, 0.1, 0.26, 0.09], [1.05, 0.2, 0.12, 0.13], [-0.62, 0.22, 0.09, 0.08]]:
		_box(to, Vector3(face + side * 0.044, splat[1], splat[0]), Vector3(0.012, splat[3], splat[2]), MUD)
	_box(to, Vector3(face + side * 0.026, 0.95, 0.9), Vector3(0.008, 0.014, 0.3), METAL, Vector3(0.22, 0, 0))
	_box(to, Vector3(face + side * 0.026, 0.28, 0.5), Vector3(0.008, 0.012, 0.2), YELLOW_DARK, Vector3(-0.3, 0, 0))


# "LG" em blocos, legível dos dois lados, com um filete embaixo.
static func _brand(to: Node3D, side: float, x: float, z: float, y: float) -> void:
	var right: float = -side
	_box(to, Vector3(x, y, z), Vector3(0.012, 0.32, 0.62), CHASSIS)
	var letter := func(u: float, v: float, w: float, h: float) -> void:
		_box(to, Vector3(x + side * 0.012, y + v, z + right * u), Vector3(0.012, h, w), CREAM, Vector3.ZERO, 0.15)
	# L
	letter.call(-0.19, 0.0, 0.055, 0.22)
	letter.call(-0.13, -0.0825, 0.13, 0.055)
	# G
	letter.call(0.04, 0.0, 0.055, 0.22)
	letter.call(0.12, 0.0825, 0.15, 0.055)
	letter.call(0.12, -0.0825, 0.15, 0.055)
	letter.call(0.175, -0.04, 0.05, 0.09)
	letter.call(0.14, -0.005, 0.09, 0.045)
	_box(to, Vector3(x + side * 0.012, y - 0.2, z), Vector3(0.012, 0.035, 0.62), AMBER, Vector3.ZERO, 0.1)


static func _panel(to: Node3D, x: float) -> void:
	_box(to, Vector3(x, 0.83, 0.62), Vector3(0.03, 0.46, 0.62), CHASSIS)
	_box(to, Vector3(x + 0.018, 0.9, 0.5), Vector3(0.012, 0.2, 0.28), SCREEN, Vector3.ZERO, 0.7)
	for i in 3:
		_box(to, Vector3(x + 0.025, 0.9 + (i - 1) * 0.075, 0.46), Vector3(0.006, 0.018, 0.16 - i * 0.03), CREAM, Vector3.ZERO, 0.5)
	for i in 3:
		_round(to, Vector3(x + 0.024, 0.97 - i * 0.1, 0.82), 0.03, 0.025, [GREEN, AMBER, RED][i], 0, 8)
		_box(to, Vector3(x + 0.04, 0.97 - i * 0.1, 0.82), Vector3(0.012, 0.036, 0.036), [GREEN, AMBER, RED][i], Vector3.ZERO, 1.1 if i == 0 else 0.35)
	for i in 4:
		_round(to, Vector3(x + 0.024, 0.69, 0.42 + i * 0.1), 0.026, 0.025, METAL, 0, 8)
	# Botão de parada de emergência.
	_round(to, Vector3(x + 0.02, 0.69, 0.84), 0.062, 0.012, YELLOW_LIGHT, 0, 10)
	_round(to, Vector3(x + 0.045, 0.69, 0.84), 0.042, 0.05, RED, 0, 10)
	_box(to, Vector3(x + 0.012, 1.09, 0.62), Vector3(0.05, 0.03, 0.68), BLACK, Vector3(0, 0, -0.35))


static func _fender(to: Node3D, side: float) -> void:
	var x: float = side * 0.87
	_box(to, Vector3(x, 0.14, 0.02), Vector3(0.32, 0.045, 1.34), CHASSIS, Vector3.ZERO, 0.0, true)
	_box(to, Vector3(x, 0.02, -0.8), Vector3(0.32, 0.045, 0.38), CHASSIS, Vector3(-0.7, 0, 0), 0.0, true)
	_box(to, Vector3(x, 0.02, 0.84), Vector3(0.32, 0.045, 0.38), CHASSIS, Vector3(0.7, 0, 0), 0.0, true)
	_box(to, Vector3(side * 1.035, 0.145, 0.02), Vector3(0.02, 0.07, 1.34), STEEL)
	for z: float in [-0.7, 0.74]:
		_box(to, Vector3(side * 0.75, 0.08, z), Vector3(0.12, 0.05, 0.07), CHASSIS)
	_box(to, Vector3(side * 1.04, 0.13, -0.5), Vector3(0.012, 0.05, 0.12), AMBER, Vector3.ZERO, 0.4)
	_box(to, Vector3(x, 0.17, 0.5), Vector3(0.24, 0.016, 0.22), MUD)


static func _front_and_rear(to: Node3D) -> void:
	# Radiador na frente, atrás de grade.
	_box(to, Vector3(0, 0.68, -1.04), Vector3(1.16, 0.92, 0.04), BLACK)
	for i in 9:
		_box(to, Vector3(0, 0.28 + i * 0.1, -1.07), Vector3(1.12, 0.032, 0.035), STEEL)
	for x: float in [-0.38, 0.0, 0.38]:
		_box(to, Vector3(x, 0.68, -1.085), Vector3(0.035, 0.9, 0.02), CHASSIS)
	# Caixa de ferramentas na lança.
	_box(to, Vector3(0, 0.17, -1.35), Vector3(1.04, 0.34, 0.46), CHASSIS, Vector3.ZERO, 0.0, true)
	_box(to, Vector3(0, 0.355, -1.35), Vector3(1.08, 0.04, 0.5), BLACK)
	for x: float in [-0.3, 0.3]:
		_box(to, Vector3(x, 0.28, -1.59), Vector3(0.07, 0.08, 0.025), METAL)
	# Traseira: saída de ar, tomadas e o conector do cabo de força.
	_box(to, Vector3(0, 0.95, 1.27), Vector3(1.1, 0.4, 0.03), BLACK)
	for i in 5:
		_box(to, Vector3(0, 0.8 + i * 0.075, 1.29), Vector3(1.06, 0.026, 0.035), YELLOW_DARK, Vector3(0.45, 0, 0))
	_box(to, Vector3(-0.26, 0.44, 1.28), Vector3(0.56, 0.38, 0.035), CHASSIS)
	for i in 3:
		_round(to, Vector3(-0.43 + i * 0.17, 0.4, 1.31), 0.055, 0.04, METAL, 2, 10)
		_round(to, Vector3(-0.43 + i * 0.17, 0.4, 1.335), 0.032, 0.02, BLACK, 2, 8)
		_box(to, Vector3(-0.43 + i * 0.17, 0.55, 1.305), Vector3(0.05, 0.035, 0.012), [GREEN, GREEN, AMBER][i], Vector3.ZERO, 0.8)
	_round(to, Vector3(0.32, 0.42, 1.31), 0.12, 0.08, RED, 2, 12)
	_round(to, Vector3(0.32, 0.42, 1.36), 0.075, 0.05, BLACK, 2, 10)
	# Para-choque, lanternas, refletivos e placa.
	_box(to, Vector3(0, -0.18, 1.46), Vector3(1.66, 0.11, 0.09), CHASSIS, Vector3.ZERO, 0.0, true)
	for side: float in [-1.0, 1.0]:
		_box(to, Vector3(side * 0.67, -0.17, 1.52), Vector3(0.22, 0.12, 0.04), BLACK)
		_box(to, Vector3(side * 0.7, -0.17, 1.545), Vector3(0.12, 0.09, 0.02), RED, Vector3.ZERO, 0.75)
		_box(to, Vector3(side * 0.6, -0.17, 1.545), Vector3(0.06, 0.09, 0.02), AMBER, Vector3.ZERO, 0.6)
		for i in 4:
			_box(to, Vector3(side * (0.16 + i * 0.09), -0.18, 1.51), Vector3(0.045, 0.07, 0.012), RED if i % 2 == 0 else CREAM, Vector3.ZERO, 0.2)
	_box(to, Vector3(0, -0.18, 1.515), Vector3(0.2, 0.09, 0.012), CREAM)


static func _roof(to: Node3D) -> void:
	# Escapamento com curva e tampa.
	_round(to, Vector3(-0.36, 1.45, -0.55), 0.085, 0.24, STEEL, 1, 10)
	_round(to, Vector3(-0.36, 1.58, -0.55), 0.06, 0.1, BLACK, 1, 10)
	_box(to, Vector3(-0.36, 1.66, -0.52), Vector3(0.17, 0.025, 0.17), METAL, Vector3(-0.35, 0, 0))
	_box(to, Vector3(-0.36, 1.37, -0.55), Vector3(0.28, 0.02, 0.28), CHASSIS)
	# Olhais de içamento, tampa do tanque e respiro.
	for z: float in [-0.7, 0.94]:
		_box(to, Vector3(0.3, 1.39, z), Vector3(0.05, 0.08, 0.2), CHASSIS)
		_box(to, Vector3(0.3, 1.44, z), Vector3(0.05, 0.03, 0.12), BLACK)
	_round(to, Vector3(0.28, 1.375, 0.2), 0.09, 0.05, BLACK, 1, 10)
	_box(to, Vector3(-0.1, 1.37, 0.62), Vector3(0.6, 0.015, 0.5), YELLOW_DARK)
	# Giroflex apagado.
	_round(to, Vector3(0.42, 1.4, -0.82), 0.07, 0.05, CHASSIS, 1, 10)
	_round(to, Vector3(0.42, 1.46, -0.82), 0.055, 0.08, AMBER, 1, 10)


static func _extras(to: Node3D) -> void:
	# Extintor no canto traseiro direito.
	_box(to, Vector3(0.76, 0.28, 1.1), Vector3(0.06, 0.06, 0.2), CHASSIS)
	_round(to, Vector3(0.85, 0.4, 1.1), 0.09, 0.44, RED, 1, 12)
	_round(to, Vector3(0.85, 0.65, 1.1), 0.045, 0.07, BLACK, 1, 8)
	_box(to, Vector3(0.85, 0.7, 1.06), Vector3(0.04, 0.03, 0.14), BLACK)
	_box(to, Vector3(0.94, 0.42, 1.1), Vector3(0.012, 0.16, 0.09), CREAM)
	# Cabo de força enrolado no outro canto.
	for i in 10:
		var angle: float = TAU * i / 10.0
		_box(to, Vector3(-0.78, 0.56 + sin(angle) * 0.2, 0.98 + cos(angle) * 0.2), Vector3(0.07, 0.05, 0.15), BLACK, Vector3(PI * 0.5 - angle, 0, 0))
	_box(to, Vector3(-0.75, 0.77, 0.98), Vector3(0.1, 0.07, 0.1), METAL)


## Roda: pneu com gomos, aro, cubo e porcas, em torno do eixo X.
static func wheel() -> ArrayMesh:
	var node := Node3D.new()
	_round(node, Vector3.ZERO, WHEEL_RADIUS - 0.025, 0.24, RUBBER, 0, 16)
	_round(node, Vector3.ZERO, WHEEL_RADIUS - 0.09, 0.27, BLACK, 0, 16)
	for i in 14:
		var angle: float = TAU * i / 14.0
		_box(node, Vector3(0, sin(angle), cos(angle)) * (WHEEL_RADIUS - 0.025), Vector3(0.22, 0.06, 0.09), RUBBER, Vector3(PI * 0.5 - angle, 0, 0))
	_round(node, Vector3.ZERO, 0.215, 0.285, METAL, 0, 14)
	_round(node, Vector3.ZERO, 0.165, 0.295, STEEL, 0, 14)
	_round(node, Vector3.ZERO, 0.075, 0.37, METAL, 0, 10)
	_round(node, Vector3.ZERO, 0.035, 0.4, BLACK, 0, 8)
	for i in 5:
		var angle: float = TAU * i / 5.0
		_box(node, Vector3(0, sin(angle), cos(angle)) * 0.125, Vector3(0.325, 0.034, 0.034), BLACK, Vector3(-angle, 0, 0))
	Parts.bake(node)
	var mesh: ArrayMesh = (node.get_child(0) as MeshInstance3D).mesh
	node.free()
	return mesh
