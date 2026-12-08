extends Node3D
## Central do repetidor (WP-12B), montada sobre a cena antiga (a torre e o ponto de serviço ficam):
## prédios em volta de um pátio aberto, a área de instalação do gerador atravessando a pista e os dois
## estados, sem energia e energizada. Tudo em geometria fundida; o que acende fica em nós próprios.

const Parts = preload("res://scripts/mission_parts.gd")
const Site = preload("res://scripts/serra_repeater_site.gd")
const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const Sfx = preload("res://audio/repeater_sfx.gd")
const FxKit = preload("res://scripts/fx_kit.gd")

const WALL := Color(0.62, 0.6, 0.55)
const WALL_ALT := Color(0.45, 0.48, 0.5)
const ROOF := Color(0.26, 0.28, 0.3)
const PLINTH := Color(0.34, 0.33, 0.31)
const GLASS := Color(0.09, 0.13, 0.17)
const WARM := Color(1.0, 0.82, 0.48)
const WHITE := Color(0.82, 0.83, 0.8)
const SIGNAL_RED := Color(0.72, 0.16, 0.1)
const PAD := Color(0.5, 0.48, 0.44)
const CABLE := Color(0.05, 0.05, 0.055)

## Passos da energização: 0 quadro e área, 1 a 3 torre (de baixo para cima), 4 prédios e postes.
const STEPS: int = 5
const TOWER := Vector3(9.6, 0.0, -11.2)
const SCREEN := Vector3(-8.0, 4.1, -18.5)
## Altura da tomada no quadro.
const SOCKET_HEIGHT: float = 1.05

var powered: bool = false

var _frame: Node3D
var _detail: Node3D
var _dead: Node3D
var _steps: Array[Node3D] = []
var _screen_on: Node3D
var _lines: Array[Node3D] = []
var _alert: MeshInstance3D
var _water_label: Label3D
var _water_band: MeshInstance3D
var _water_ok: bool = false
var _blink: Timer
var _guide: Node3D
var _cable: Node3D
var _hum: AudioStreamPlayer3D
var _shot_player: AudioStreamPlayer3D
var _smoke: CPUParticles3D
var _engine_body: Node3D
var _engine_time: float = 0.0


func _ready() -> void:
	_strip()
	_frame = _holder("Estrutura")
	_detail = _holder("Detalhes")
	_dead = _holder("SemEnergia")
	for i in STEPS:
		var step: Node3D = _holder("Energia%d" % i)
		step.visible = false
		_steps.append(step)
	_build_ground()
	_build_telecom()
	_build_maintenance()
	_build_power_yard()
	_build_control_room()
	_build_shed()
	_build_mast()
	_build_tower_gear()
	_build_panel()
	_build_bay()
	_build_lamps()
	_build_signs()
	for holder: Node3D in [_frame, _detail, _dead] + _steps:
		Parts.bake(holder)
	_build_screen()
	_build_sound()
	set_process(false)


# Da cena antiga ficam só a torre, o colisor dela e o ponto de serviço.
func _strip() -> void:
	var doomed: Array[Node] = []
	for child: Node in get_children():
		if child.name == &"PontoServico":
			continue
		if child.name == &"Visual":
			for part: Node in child.get_children():
				if not String(part.name).begins_with("Torre"):
					doomed.append(part)
		elif child.name == &"Colisoes":
			for part: Node in child.get_children():
				if part.name != &"Col_Torre":
					doomed.append(part)
		else:
			doomed.append(child)
	for node: Node in doomed:
		node.get_parent().remove_child(node)
		node.free()
	var marker := get_node("PontoServico") as Node3D
	marker.position = Site.BAY


# ---- Estados -------------------------------------------------------------------------------------

## Passo da energização (0 a 4); os anteriores já estão acesos.
func energize(step: int, silent: bool = false) -> void:
	powered = true
	_dead.visible = false
	for i in mini(step + 1, STEPS):
		_steps[i].visible = true
	if not silent:
		_play(Sfx.energize(), _steps[0].global_position if step == 0 else to_global(TOWER + Vector3.UP * step * 9.0), -4.0, 0.9 + step * 0.09)


## Linhas do monitor: 0 cabeçalho, 1 energia, 2 comunicação, 3 água (com o alerta piscando).
func show_line(index: int, silent: bool = false) -> void:
	_screen_on.visible = true
	for i in mini(index + 1, _lines.size()):
		_lines[i].visible = true
	if index >= 3 and _blink.is_stopped() and not _water_ok:
		_alert.visible = true
		_blink.start()
	if not silent:
		_play(Sfx.screen(), to_global(SCREEN), -3.0, 1.0 if index < 3 else 0.7)


## Água de volta (WP-12D): a última linha do monitor troca o alerta por "OPERACIONAL".
func restore_water(silent: bool = false) -> void:
	if _water_ok:
		return
	_water_ok = true
	energize(STEPS - 1, true)
	for i in _lines.size():
		show_line(i, true)
	_blink.stop()
	_alert.hide()
	_water_band.hide()
	_water_label.text = "ABASTECIMENTO DE ÁGUA: OPERACIONAL"
	_water_label.modulate = Parts.READY
	if not silent:
		_play(Sfx.screen(), to_global(SCREEN), -2.0, 1.25)


## Gerador ligado: som que só se ouve por perto, escapamento e o tremor da carroceria.
func start_engine(generator: Node3D, silent: bool = false) -> void:
	_engine_body = generator
	var at: Vector3 = generator.global_position
	_hum.global_position = at + Vector3.UP * 0.6
	_hum.play()
	_smoke.global_position = generator.global_transform * Vector3(0.5, 1.45, 0.6)
	_smoke.emitting = true
	if not silent:
		_play(Sfx.start(), at, 0.0, 1.0)
		_engine_time = 0.0
		set_process(true)


## Estado final de uma vez (cinematográfica pulada ou retorno ao jogo).
func power_up_now(generator: Node3D) -> void:
	energize(STEPS - 1, true)
	for i in _lines.size():
		show_line(i, true)
	start_engine(generator, true)


# A carroceria treme na partida e assenta num balanço mínimo.
func _process(delta: float) -> void:
	_engine_time += delta
	if _engine_body == null:
		set_process(false)
		return
	var visual: Node3D = _engine_body.visual_body
	var strength: float = 0.022 * (1.0 - smoothstep(0.9, 2.4, _engine_time))
	visual.position = Vector3(sin(_engine_time * 91.0), sin(_engine_time * 123.0), 0.0) * strength
	if _engine_time > 2.4:
		visual.position = Vector3.ZERO
		set_process(false)


## Contorno aceso da vaga enquanto o gerador está sendo trazido.
func set_guide(active: bool) -> void:
	_guide.visible = active


## Cabo de força do gerador até a tomada do quadro, depois da conexão.
func show_cable(from: Vector3) -> void:
	if _cable != null:
		return
	_cable = _holder("CaboDeForca")
	var start: Vector3 = to_local(from)
	var end: Vector3 = _socket_local()
	var out: Vector3 = _panel_basis().z
	var path: Array[Vector3] = [start, Vector3(start.x, 0.07, start.z).lerp(end + out * 0.9, 0.25), Vector3(end.x, 0.07, end.z) + out * 0.8, end + out * 0.28, end]
	for i in path.size() - 1:
		_rod(_cable, path[i], path[i + 1], 0.065, CABLE)
		_box(_cable, path[i + 1], Vector3(0.15, 0.15, 0.15), CABLE)
	_box(_cable, end + out * 0.08, Vector3(0.34, 0.34, 0.2), Parts.YELLOW, 0.0, _panel_yaw())
	Parts.bake(_cable)


## Saída de força na lateral do gerador voltada para o quadro.
func generator_outlet(generator: Node3D) -> Vector3:
	var panel: Vector3 = to_global(Site.PANEL)
	var side: float = signf((generator.global_transform.affine_inverse() * panel).x)
	return generator.global_transform * Vector3(0.78 * (side if side != 0.0 else 1.0), 0.35, 0.3)


# ---- Área de instalação --------------------------------------------------------------------------

## Posição em relação à vaga: x = de lado, y = ao longo dela.
func bay_offset(world_position: Vector3) -> Vector2:
	var offset: Vector3 = world_position - to_global(Site.BAY)
	var forward: Vector2 = Site.BAY_FORWARD.normalized()
	var flat := Vector2(offset.x, offset.z)
	return Vector2(flat.dot(Vector2(-forward.y, forward.x)), flat.dot(forward))


## Pose de instalação, no sentido mais próximo do que o gerador já está.
func bay_pose(current: Transform3D) -> Transform3D:
	var forward := Vector3(Site.BAY_FORWARD.x, 0.0, Site.BAY_FORWARD.y).normalized()
	if forward.dot(-current.basis.z) < 0.0:
		forward = -forward
	var at: Vector3 = to_global(Site.BAY)
	at.y = current.origin.y
	return Transform3D(Basis.looking_at(forward), at)


## Câmeras da cinematográfica: [de, alvo, até, alvo final, abertura]. "avoid" é onde a van está: o plano
## do gerador troca de lado para ela não tampar a conexão.
func shot(id: String, avoid: Vector3 = Vector3.INF) -> Array:
	var views := {
		"torre": [Vector3(-8.0, 4.5, 10.0), TOWER + Vector3.UP * 8.0, Vector3(-17.0, 13.0, 21.0), TOWER + Vector3.UP * 27.0, 62.0],
		"monitor": [SCREEN + Vector3(1.6, -0.3, 10.0), SCREEN, SCREEN + Vector3(0.0, -0.1, 8.2), SCREEN, 46.0],
	}
	var view: Array = views.get(id, [])
	if id == "gerador":
		var target := Vector3(-3.4, 0.9, -3.8)
		var chosen := Vector3.ZERO
		var best: float = -1.0
		for eye: Vector3 in [Vector3(2.6, 3.4, 3.4), Vector3(-10.4, 3.4, 1.6), Vector3(-9.6, 3.4, -8.4), Vector3(3.8, 3.4, -8.6)]:
			var room: float = 99.0
			if avoid.is_finite():
				var local: Vector3 = to_local(avoid)
				var near: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(local.x, local.z), Vector2(eye.x, eye.z), Vector2(target.x, target.z).lerp(Vector2(eye.x, eye.z), 0.3))
				room = near.distance_to(Vector2(local.x, local.z))
			if room > best:
				best = room
				chosen = eye
			if room > 3.6:
				break
		view = [chosen, target, chosen.lerp(target, 0.2), target, 55.0]
	return [to_global(view[0]), to_global(view[1]), to_global(view[2]), to_global(view[3]), view[4]]


func panel_position() -> Vector3:
	return to_global(Site.PANEL + Vector3.UP * 1.0)


func play_plug() -> void:
	_play(Sfx.plug(), panel_position(), 0.0, 1.0)


# ---- Construção ----------------------------------------------------------------------------------

func _build_ground() -> void:
	for slab: Array in [[Vector3(-10, 0, -22), Vector2(21, 12)], [Vector3(18, 0, -17.5), Vector2(13, 12)],
			[Vector3(28.5, 0, -15), Vector2(7, 19)], [Vector3(-12, 0, 13.5), Vector2(11, 9)], [Vector3(12, 0, 16), Vector2(13.4, 9.4)]]:
		_box(_detail, slab[0] + Vector3.UP * 0.012, Vector3(slab[1].x, 0.025, slab[1].y), PAD)
	# Canaletas dos cabos: tampas rentes ao chão, do quadro até os prédios e a torre.
	for run: Array in [[Vector3(-2, 0, -8.4), Vector3(-2, 0, -18.4)], [Vector3(-2, 0, -12), Vector3(6.4, 0, -11.2)],
			[Vector3(12.8, 0, -11.2), Vector3(25.2, 0, -11.2)]]:
		var from: Vector3 = run[0]
		var to: Vector3 = run[1]
		var along: Vector3 = to - from
		var count: int = ceili(along.length() / 1.1)
		for i in count:
			_box(_detail, from + along * ((i + 0.5) / count) + Vector3.UP * 0.032, Vector3(0.55, 0.02, 0.95), Parts.STEEL if i % 2 == 0 else ROOF, 0.0, atan2(along.x, along.z))


func _build_telecom() -> void:
	var center := Vector3(-10, 0, -23)
	_building(center, Vector3(18, 7.6, 9), WALL)
	var south := Vector3(center.x, 0, center.z + 4.5)
	_door(Vector3(-17.2, 0, south.z), 0.0)
	for x: float in [-14.4, -2.8]:
		_window(Vector3(x, 1.9, south.z), 0.0, Vector2(1.8, 1.3))
	for x: float in [-17.2, -14.4, -2.8]:
		_window(Vector3(x, 5.4, south.z), 0.0, Vector2(1.8, 1.3))
	for z: float in [-25.2, -21.2]:
		for y: float in [1.9, 5.4]:
			_window(Vector3(center.x - 9.0, y, z), -PI * 0.5, Vector2(1.8, 1.3))
	# Cobertura: parabólicas, hastes e condensadoras.
	_dish(Vector3(-15.5, 9.2, -23.5), 1.5, 0.5)
	_dish(Vector3(-4.0, 8.9, -24.5), 1.0, -0.7)
	for x: float in [-11.0, -9.4, -7.8]:
		_cylinder(_detail, Vector3(x, 9.6, -25.0), 0.05, 3.2, Parts.STEEL)
		_box(_detail, Vector3(x, 10.9, -25.0), Vector3(0.7, 0.06, 0.06), WHITE)
	for x: float in [-13.0, -7.0, -4.6]:
		_box(_frame, Vector3(x, 8.4, -21.4), Vector3(1.5, 0.75, 1.2), WALL_ALT)
		_cylinder(_detail, Vector3(x, 8.82, -21.4), 0.42, 0.08, Parts.DARK)
	_sign(Vector3(-10.4, 6.95, south.z + 0.06), 0.0, "CENTRAL DE TELECOMUNICAÇÕES", 0.0042, false)


func _build_maintenance() -> void:
	var center := Vector3(18, 0, -18)
	_building(center, Vector3(11, 5.4, 9), WALL_ALT)
	var face: float = center.z + 4.5
	# Portão de enrolar com a moldura zebrada.
	_box(_frame, Vector3(16.5, 1.85, face + 0.04), Vector3(4.4, 3.7, 0.08), ROOF)
	for i in 8:
		_box(_detail, Vector3(16.5, 0.45 + i * 0.42, face + 0.1), Vector3(4.3, 0.05, 0.04), Parts.STEEL)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			_box(_detail, Vector3(16.5 + side * 2.4, 0.21 + i * 0.42, face + 0.06), Vector3(0.28, 0.42, 0.1), Parts.YELLOW if i % 2 == 0 else Parts.DARK)
	_door(Vector3(21.6, 0, face), 0.0)
	_window(Vector3(23.5, 2.0, -18.0), PI * 0.5, Vector2(2.6, 1.2))
	for x: float in [14.6, 18.0, 21.4]:
		_box(_frame, Vector3(x, 5.95, -19.5), Vector3(1.3, 0.6, 2.2), WALL)
	_dish(Vector3(13.8, 6.6, -15.0), 0.8, 1.1)
	_sign(Vector3(16.5, 4.45, face + 0.07), 0.0, "MANUTENÇÃO ELÉTRICA", 0.004, true)


# Transformadores, barramento, caixas de distribuição e o tanque do óleo.
func _build_power_yard() -> void:
	for z: float in [-18.0, -11.2]:
		var at := Vector3(28.5, 0, z)
		_box(_frame, at + Vector3(0, 0.15, 0), Vector3(3.2, 0.3, 3.2), PLINTH)
		_box(_frame, at + Vector3(0, 1.55, 0), Vector3(2.2, 2.5, 2.2), WALL_ALT, 0.0, 0.0, true)
		_solid(at + Vector3(0, 1.45, 0), Vector3(2.9, 2.9, 2.9))
		for i in 7:
			for side: float in [-1.0, 1.0]:
				_box(_detail, at + Vector3(side * 1.28, 1.5, -0.9 + i * 0.3), Vector3(0.34, 1.9, 0.07), Parts.STEEL)
		_cylinder(_detail, at + Vector3(0, 3.05, 0.5), 0.36, 1.7, WALL_ALT, Vector3(PI * 0.5, 0, 0))
		for x: float in [-0.65, 0.0, 0.65]:
			_cylinder(_detail, at + Vector3(x, 3.25, -0.5), 0.09, 0.9, Parts.RUST)
			for i in 4:
				_cylinder(_detail, at + Vector3(x, 3.0 + i * 0.18, -0.5), 0.17, 0.05, WHITE)
		_box(_detail, at + Vector3(-1.12, 1.6, 0), Vector3(0.04, 0.55, 0.55), Parts.YELLOW)
	# Pórtico do barramento, ligando os transformadores ao prédio de manutenção.
	for z: float in [-21.2, -14.6, -8.0]:
		_cylinder(_detail, Vector3(31.0, 2.7, z), 0.1, 5.4, Parts.STEEL)
		_box(_detail, Vector3(30.2, 5.2, z), Vector3(1.9, 0.14, 0.14), Parts.STEEL)
		_solid(Vector3(31.0, 2.0, z), Vector3(0.3, 4.0, 0.3), 0.0, true)
	for x: float in [29.4, 30.1, 30.8]:
		_rod(_detail, Vector3(x, 5.3, -21.2), Vector3(x, 5.3, -8.0), 0.018, Parts.DARK)
		_rod(_detail, Vector3(x, 5.3, -14.6), Vector3(23.4, 4.6, -16.0 + (x - 30.1) * 2.0), 0.018, Parts.DARK)
	for z: float in [-7.4, -5.8, -4.2]:
		_box(_frame, Vector3(28.8, 0.85, z), Vector3(0.7, 1.7, 1.2), Parts.YELLOW if z < -6.0 else WALL)
		_solid(Vector3(28.8, 0.85, z), Vector3(0.7, 1.7, 1.2))
		_box(_detail, Vector3(28.43, 1.1, z), Vector3(0.03, 0.5, 0.7), Parts.DARK)
		_box(_dead, Vector3(28.4, 1.55, z), Vector3(0.04, 0.12, 0.12), Parts.FAULT, 1.4)
		_box(_steps[0], Vector3(28.4, 1.55, z), Vector3(0.04, 0.12, 0.12), Parts.READY, 0.8)
	# Tanque deitado e a tubulação até a manutenção.
	_cylinder(_frame, Vector3(27.5, 1.45, -24.0), 1.05, 4.6, WHITE, Vector3(0, 0, PI * 0.5))
	for x: float in [26.0, 29.0]:
		_box(_frame, Vector3(x, 0.35, -24.0), Vector3(0.5, 0.7, 1.7), PLINTH)
	_box(_detail, Vector3(27.5, 1.45, -22.93), Vector3(1.0, 0.45, 0.03), SIGNAL_RED)
	_solid(Vector3(27.5, 1.25, -24.0), Vector3(4.8, 2.5, 2.2))
	for y: float in [0.5, 0.82]:
		_rod(_detail, Vector3(25.2, y, -23.6), Vector3(24.3, y, -23.6), 0.09, Parts.RUST)
		_rod(_detail, Vector3(24.3, y, -23.6), Vector3(24.3, y, -20.5), 0.09, Parts.RUST)
		_rod(_detail, Vector3(24.3, y, -20.5), Vector3(23.5, y, -20.5), 0.09, Parts.RUST)


func _build_control_room() -> void:
	var center := Vector3(-12, 0, 13.5)
	_building(center, Vector3(9, 4.4, 7), WALL)
	# Janelão voltado para o pátio.
	_box(_frame, Vector3(-12, 2.55, 9.94), Vector3(7.4, 1.8, 0.1), ROOF)
	for x: float in [-14.7, -12.9, -11.1, -9.3]:
		_window(Vector3(x, 2.55, 9.9), PI, Vector2(1.62, 1.5))
	_door(Vector3(-7.5, 0, 14.0), PI * 0.5)
	_window(Vector3(-16.5, 2.4, 13.5), -PI * 0.5, Vector2(2.4, 1.3))
	_dish(Vector3(-14.5, 5.9, 15.0), 1.15, 2.6)
	_cylinder(_detail, Vector3(-9.0, 6.6, 15.5), 0.07, 3.8, Parts.STEEL)
	_box(_dead, Vector3(-9.0, 8.55, 15.5), Vector3(0.22, 0.22, 0.22), Parts.FAULT, 1.2)
	_box(_steps[4], Vector3(-9.0, 8.55, 15.5), Vector3(0.24, 0.24, 0.24), Parts.READY, 0.9)
	_sign(Vector3(-12, 3.85, 9.88), PI, "CENTRO DE MONITORAMENTO", 0.004, true)


# Galpão técnico aberto: bobinas, caixas e a bancada.
func _build_shed() -> void:
	for x: float in [6.2, 12.0, 17.8]:
		for z: float in [12.2, 19.8]:
			_box(_frame, Vector3(x, 2.0, z), Vector3(0.24, 4.0, 0.24), Parts.STEEL, 0.0, 0.0, true)
			_solid(Vector3(x, 2.0, z), Vector3(0.3, 4.0, 0.3))
	_box(_frame, Vector3(12, 4.15, 16), Vector3(12.8, 0.22, 8.8), ROOF, 0.0, 0.0, true)
	_box(_frame, Vector3(12, 4.34, 16), Vector3(12.8, 0.16, 1.4), WALL_ALT)
	_box(_frame, Vector3(12, 1.7, 19.95), Vector3(11.8, 3.4, 0.16), WALL_ALT, 0.0, 0.0, true)
	_solid(Vector3(12, 1.7, 19.95), Vector3(11.8, 3.4, 0.2))
	for at: Vector3 in [Vector3(8.0, 0.75, 17.8), Vector3(10.0, 0.75, 18.3)]:
		for side: float in [-0.42, 0.42]:
			_cylinder(_detail, at + Vector3(side, 0, 0), 0.75, 0.09, Parts.RUST, Vector3(0, 0, PI * 0.5))
		_cylinder(_detail, at, 0.42, 0.75, CABLE, Vector3(0, 0, PI * 0.5))
		_solid(at, Vector3(1.0, 1.5, 1.5))
	for at: Vector3 in [Vector3(15.8, 0.5, 18.9), Vector3(16.9, 0.5, 18.9), Vector3(16.3, 1.45, 18.9)]:
		_box(_detail, at, Vector3(0.95, 0.95, 0.95), Parts.RUST.lerp(PAD, 0.5))
	_solid(Vector3(16.35, 0.95, 18.9), Vector3(2.1, 1.9, 1.0))
	_box(_detail, Vector3(12.8, 0.95, 19.4), Vector3(2.6, 0.1, 0.8), Parts.DARK)
	for x: float in [11.65, 13.95]:
		_box(_detail, Vector3(x, 0.48, 19.4), Vector3(0.1, 0.9, 0.7), Parts.STEEL)


# Antena auxiliar treliçada, ao sul.
func _build_mast() -> void:
	var base := Vector3(-3.0, 0, 19.0)
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.45, 0.45]:
			_rod(_frame, base + Vector3(x, 0, z), base + Vector3(x * 0.35, 12.0, z * 0.35), 0.06, Parts.STEEL)
	for i in 6:
		var half: float = lerpf(0.45, 0.16, i / 6.0)
		for side: float in [-half, half]:
			_rod(_detail, base + Vector3(-half, 1.0 + i * 2.0, side), base + Vector3(half, 1.0 + i * 2.0, side), 0.025, Parts.STEEL)
			_rod(_detail, base + Vector3(side, 1.0 + i * 2.0, -half), base + Vector3(side, 1.0 + i * 2.0, half), 0.025, Parts.STEEL)
	_dish(base + Vector3(0, 9.0, -0.5), 0.75, PI)
	_cylinder(_detail, base + Vector3(0, 13.0, 0), 0.04, 2.0, WHITE)
	_solid(base + Vector3.UP * 3.0, Vector3(1.0, 6.0, 1.0))
	_box(_dead, base + Vector3(0, 14.1, 0), Vector3(0.2, 0.2, 0.2), Parts.FAULT, 1.0)
	_box(_steps[4], base + Vector3(0, 14.1, 0), Vector3(0.24, 0.24, 0.24), Parts.FAULT, 2.4)


# Painéis e parabólicas da torre; as luzes de sinalização acendem de baixo para cima.
func _build_tower_gear() -> void:
	for panel: Array in [[0.0, Vector3(0, 0, 1)], [PI * 0.5, Vector3(1, 0, 0)], [PI, Vector3(0, 0, -1)], [-PI * 0.5, Vector3(-1, 0, 0)]]:
		var out: Vector3 = panel[1]
		_box(_detail, TOWER + out * 2.2 + Vector3.UP * 33.6, Vector3(0.55, 2.2, 0.14), WHITE, 0.0, panel[0])
		_box(_detail, TOWER + out * 2.0 + Vector3.UP * 27.5, Vector3(0.5, 1.8, 0.12), SIGNAL_RED, 0.0, panel[0])
	_dish(TOWER + Vector3(-2.5, 20.0, 1.2), 1.1, -1.0)
	_dish(TOWER + Vector3(2.4, 24.0, 1.4), 0.9, 0.9)
	_box(_dead, TOWER + Vector3.UP * 38.2, Vector3(0.4, 0.4, 0.4), Parts.FAULT, 1.2)
	var rings: Array[float] = [10.0, 20.5, 31.0]
	var widths: Array[float] = [2.35, 2.35, 1.9]
	for i in rings.size():
		var half: float = widths[i]
		for x: float in [-half, half]:
			for z: float in [-half, half]:
				_box(_detail, TOWER + Vector3(x, rings[i], z), Vector3(0.34, 0.34, 0.34), Parts.DARK)
				_box(_steps[1 + i], TOWER + Vector3(x, rings[i], z) * 1.0, Vector3(0.52, 0.52, 0.52), Parts.READY if i < 2 else WARM, 0.9)
		for side: float in [-half, half]:
			_box(_steps[1 + i], TOWER + Vector3(0, rings[i], side), Vector3(half * 2.0, 0.09, 0.09), WARM, 1.6)
			_box(_steps[1 + i], TOWER + Vector3(side, rings[i], 0), Vector3(0.09, 0.09, half * 2.0), WARM, 1.6)
	_box(_steps[3], TOWER + Vector3.UP * 38.3, Vector3(0.85, 0.85, 0.85), Parts.FAULT, 3.0)
	_box(_steps[3], TOWER + Vector3.UP * 39.1, Vector3(0.32, 0.7, 0.32), WHITE, 2.4)


# Quadro de entrada de força, com a tomada voltada para a vaga.
func _build_panel() -> void:
	var basis_panel: Basis = _panel_basis()
	var yaw: float = _panel_yaw()
	var at := func(x: float, y: float, z: float) -> Vector3: return Site.PANEL + basis_panel * Vector3(x, y, z)
	_box(_frame, at.call(0, 0.1, 0), Vector3(4.2, 0.2, 1.5), PLINTH, 0.0, yaw)
	_box(_frame, at.call(0, 1.35, 0), Vector3(3.6, 2.3, 0.85), WALL_ALT, 0.0, yaw, true)
	_box(_frame, at.call(0, 2.57, 0.05), Vector3(3.8, 0.14, 1.05), Parts.YELLOW, 0.0, yaw)
	# O quadro é o equipamento do ponto de serviço.
	var cabinet: StaticBody3D = Parts.collider(get_node("Colisoes") as Node3D, Site.PANEL + Vector3.UP * 1.3, Vector3(3.7, 2.6, 0.95), false)
	cabinet.name = "Col_QuadroTransmissao"
	cabinet.rotation.y = yaw
	for x: float in [-1.2, 1.2]:
		_box(_detail, at.call(x, 1.3, 0.44), Vector3(1.0, 1.9, 0.03), WALL, 0.0, yaw)
		_box(_detail, at.call(x + 0.35, 1.25, 0.47), Vector3(0.08, 0.3, 0.03), Parts.DARK, 0.0, yaw)
		_box(_detail, at.call(x, 1.95, 0.46), Vector3(0.55, 0.32, 0.02), Parts.YELLOW, 0.0, yaw)
		for i in 3:
			_box(_dead, at.call(x - 0.24 + i * 0.24, 0.62, 0.47), Vector3(0.1, 0.1, 0.03), Parts.FAULT, 1.4 if i == 0 else 0.0, yaw)
			_box(_steps[0], at.call(x - 0.24 + i * 0.24, 0.62, 0.47), Vector3(0.12, 0.12, 0.04), Parts.READY, 0.9, yaw)
	# Tomada industrial: aro amarelo e o miolo escuro.
	_box(_detail, at.call(0, SOCKET_HEIGHT, 0.45), Vector3(0.52, 0.52, 0.05), Parts.YELLOW, 0.0, yaw)
	_box(_detail, at.call(0, SOCKET_HEIGHT, 0.49), Vector3(0.34, 0.34, 0.05), Parts.DARK, 0.0, yaw)
	_box(_dead, at.call(0, 1.62, 0.47), Vector3(0.22, 0.22, 0.05), Parts.FAULT, 1.8, yaw)
	_box(_steps[0], at.call(0, 1.62, 0.47), Vector3(0.26, 0.26, 0.06), Parts.READY, 1.0, yaw)
	_sign(at.call(0, 2.22, 0.5), yaw, "ENTRADA DE FORÇA", 0.0036, true)


# Vaga pintada atravessando a pista: contorno, faixas nas pontas, balizas rentes ao chão e a placa.
func _build_bay() -> void:
	var forward := Vector3(Site.BAY_FORWARD.x, 0.0, Site.BAY_FORWARD.y).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var yaw: float = atan2(forward.x, forward.z)
	var half: Vector2 = Site.BAY_HALF
	var at := func(x: float, y: float, z: float) -> Vector3: return Site.BAY + right * x + forward * z + Vector3.UP * y
	_guide = _holder("GuiaDaVaga")
	_guide.visible = false
	_box(_detail, at.call(0, 0.008, 0), Vector3(half.x * 2.0, 0.016, half.y * 2.0), PAD.darkened(0.25), 0.0, yaw)
	for side: float in [-half.x, half.x]:
		_box(_detail, at.call(side, 0.022, 0), Vector3(0.22, 0.02, half.y * 2.0 + 0.22), Parts.YELLOW, 0.0, yaw)
		_box(_guide, at.call(side, 0.045, 0), Vector3(0.26, 0.02, half.y * 2.0 + 0.26), Parts.AMBER, 1.5, yaw)
	for end: float in [-half.y, half.y]:
		_box(_detail, at.call(0, 0.022, end), Vector3(half.x * 2.0, 0.02, 0.22), Parts.YELLOW, 0.0, yaw)
		_box(_guide, at.call(0, 0.045, end), Vector3(half.x * 2.0, 0.02, 0.26), Parts.AMBER, 1.5, yaw)
		for i in roundi((half.x * 2.0 - 0.2) / 0.8):
			_box(_detail, at.call(-half.x + 0.55 + i * 0.8, 0.024, end - signf(end) * 0.7), Vector3(0.24, 0.02, 1.0), Parts.YELLOW, 0.0, yaw + 0.7)
	for x: float in [-half.x, half.x]:
		for z: float in [-half.y, 0.0, half.y]:
			_box(_dead, at.call(x, 0.07, z), Vector3(0.28, 0.1, 0.28), Parts.FAULT, 0.8, yaw)
			_box(_steps[0], at.call(x, 0.07, z), Vector3(0.28, 0.1, 0.28), Parts.READY, 0.8, yaw)
	var post: Vector3 = Site.PANEL + _panel_basis() * Vector3(4.7, 0, 0.1)
	for x: float in [-0.9, 0.9]:
		_cylinder(_detail, post + _panel_basis() * Vector3(x, 1.0, -0.18), 0.06, 2.0, Parts.STEEL)
	_sign(post + Vector3.UP * 2.3, _panel_yaw(), "ÁREA DE INSTALAÇÃO\nGERADOR", 0.0045, true)
	_solid(post + Vector3.UP * 1.2, Vector3(1.9, 2.4, 0.15), _panel_yaw(), true)
	Parts.bake(_guide)


func _build_lamps() -> void:
	for at: Vector3 in [Vector3(-19, 0, -1), Vector3(5, 0, -5), Vector3(18.5, 0, -1), Vector3(-4, 0, 8), Vector3(22, 0, 13), Vector3(-22.5, 0, -22)]:
		_cylinder(_detail, at + Vector3.UP * 2.8, 0.09, 5.6, Parts.STEEL)
		_box(_detail, at + Vector3(0, 5.65, 0), Vector3(0.75, 0.18, 0.45), Parts.DARK)
		_box(_steps[4], at + Vector3(0, 5.52, 0), Vector3(0.62, 0.1, 0.36), WARM, 2.4)
		_solid(at + Vector3.UP * 1.5, Vector3(0.24, 3.0, 0.24), 0.0, true)


func _build_signs() -> void:
	for place: Array in [[Vector3(-22.5, 0, -4.5), -PI * 0.5 - 0.4], [Vector3(31.0, 0, 0.5), PI * 0.5 - 0.2]]:
		var basis_sign := Basis(Vector3.UP, place[1])
		for x: float in [-1.7, 1.7]:
			_cylinder(_detail, place[0] + basis_sign * Vector3(x, 1.5, -0.24), 0.1, 3.0, Parts.STEEL)
			_solid(place[0] + basis_sign * Vector3(x, 1.5, -0.24), Vector3(0.28, 3.0, 0.28), 0.0, true)
		_sign(place[0] + Vector3.UP * 3.2, place[1], "REPETIDOR DA SERRA\nENERGIA · COMUNICAÇÃO", 0.0065, true)


# Monitor na fachada: apagado até a energia chegar; as linhas aparecem uma a uma.
func _build_screen() -> void:
	var body: Node3D = _holder("Monitor")
	_box(body, SCREEN + Vector3(0, 0, 0.1), Vector3(7.6, 4.4, 0.2), Parts.DARK)
	_box(body, SCREEN + Vector3(0, 0, 0.205), Vector3(7.2, 4.0, 0.02), Color(0.035, 0.045, 0.055))
	_box(body, SCREEN + Vector3(0, 2.34, 0.25), Vector3(7.6, 0.2, 0.5), Parts.STEEL)
	Parts.bake(body)
	_screen_on = _holder("MonitorAceso")
	_screen_on.visible = false
	_box(_screen_on, SCREEN + Vector3(0, 0, 0.22), Vector3(7.2, 4.0, 0.02), Color(0.02, 0.09, 0.14), 0.7)
	_box(_screen_on, SCREEN + Vector3(0, 0.95, 0.235), Vector3(6.6, 0.05, 0.01), Color(0.3, 0.75, 0.95), 1.4)
	var texts: Array = [
		["CENTRAL DE MONITORAMENTO DA SERRA", 1.38, 0.0031, Color(0.72, 0.92, 1.0)],
		["ENERGIA: OPERACIONAL", 0.42, 0.0036, Parts.READY],
		["COMUNICAÇÃO: OPERACIONAL", -0.32, 0.0036, Parts.READY],
		["ABASTECIMENTO DE ÁGUA: FALHA", -1.3, 0.0037, Color(1.0, 0.95, 0.9)],
	]
	for i in texts.size():
		var line: Node3D = _holder("Linha%d" % i)
		line.visible = false
		line.add_child(_label(SCREEN + Vector3(0, texts[i][1], 0.275), 0.0, texts[i][0], texts[i][2], texts[i][3]))
		_lines.append(line)
	# A tarja vermelha fica sempre; o que pisca é o brilho por cima dela.
	_water_label = _lines[3].get_child(0) as Label3D
	_water_band = Parts.box(_lines[3], SCREEN + Vector3(0, -1.3, 0.238), Vector3(6.4, 0.72, 0.01), Parts.FAULT, 0.35)
	_alert = Parts.box(_lines[3], SCREEN + Vector3(0, -1.3, 0.25), Vector3(6.4, 0.72, 0.01), Parts.FAULT, 1.1)
	_alert.visible = false
	_blink = Timer.new()
	_blink.wait_time = 0.55
	_blink.timeout.connect(func() -> void: _alert.visible = not _alert.visible)
	add_child(_blink)


func _build_sound() -> void:
	_hum = _speaker(Sfx.hum(), -9.0, 4.0, 42.0)
	_shot_player = _speaker(null, 0.0, 14.0, 90.0)
	_shot_player.max_polyphony = 3
	_smoke = CPUParticles3D.new()
	_smoke.emitting = false
	_smoke.amount = 9
	_smoke.lifetime = 1.6
	_smoke.local_coords = false
	var puff := SphereMesh.new()
	puff.radius = 0.1
	puff.height = 0.2
	puff.radial_segments = 6
	puff.rings = 3
	_smoke.mesh = puff
	var haze := StandardMaterial3D.new()
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(0.55, 0.55, 0.55, 0.2)
	_smoke.material_override = haze
	_smoke.direction = Vector3.UP
	_smoke.spread = 14.0
	_smoke.gravity = Vector3(0.25, 0.4, 0.0)
	_smoke.initial_velocity_min = 0.5
	_smoke.initial_velocity_max = 0.9
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.5
	_smoke.visibility_range_end = 90.0
	# O preparo desenha uma cópia: sem isso a primeira fumaça travava a cinematográfica.
	_smoke.add_to_group(FxKit.WARMUP_GROUP)
	add_child(_smoke)


func _speaker(stream: AudioStream, volume: float, size: float, reach: float) -> AudioStreamPlayer3D:
	var node := AudioStreamPlayer3D.new()
	node.stream = stream
	node.bus = &"SFX"
	node.volume_db = volume
	node.unit_size = size
	node.max_distance = reach
	add_child(node)
	return node


# Um som de cada vez no ponto pedido; na cinematográfica o ouvinte é a câmera.
func _play(stream: AudioStream, at: Vector3, volume: float, pitch: float) -> void:
	_shot_player.global_position = at
	_shot_player.stream = stream
	_shot_player.volume_db = volume
	_shot_player.pitch_scale = pitch
	_shot_player.play()


# ---- Peças ---------------------------------------------------------------------------------------

func _holder(title: String) -> Node3D:
	var node := Node3D.new()
	node.name = title
	add_child(node)
	return node


func _panel_yaw() -> float:
	var normal := Vector2(-Site.BAY_FORWARD.y, Site.BAY_FORWARD.x).normalized()
	return atan2(normal.x, normal.y)


func _panel_basis() -> Basis:
	return Basis(Vector3.UP, _panel_yaw())


func _socket_local() -> Vector3:
	return Site.PANEL + _panel_basis() * Vector3(0, SOCKET_HEIGHT, 0.5)


func _box(holder: Node3D, center: Vector3, size: Vector3, color: Color, glow: float = 0.0, yaw: float = 0.0, shadow: bool = false) -> void:
	Parts.box(holder, center, size, color, glow, Vector3(0.0, yaw, 0.0), shadow)


func _cylinder(holder: Node3D, center: Vector3, radius: float, height: float, color: Color, turn: Vector3 = Vector3.ZERO) -> void:
	holder.add_child(Parts.visual(Parts.cylinder_mesh(radius, height, color, 8), center, turn))


# Barra fina entre dois pontos (cabos, tubos e treliça).
func _rod(holder: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var along: Vector3 = to - from
	if along.length() < 0.01:
		return
	var node: MeshInstance3D = Parts.visual(Parts.cylinder_mesh(radius, along.length(), color, 6), (from + to) * 0.5)
	node.basis = Basis(Quaternion(Vector3.UP, along.normalized()))
	holder.add_child(node)


func _solid(center: Vector3, size: Vector3, yaw: float = 0.0, thin: bool = false) -> void:
	Parts.collider(self, center, size, thin).rotation.y = yaw


func _building(center: Vector3, size: Vector3, color: Color) -> void:
	_box(_frame, center + Vector3.UP * size.y * 0.5, size, color, 0.0, 0.0, true)
	_box(_frame, center + Vector3.UP * 0.3, Vector3(size.x + 0.16, 0.6, size.z + 0.16), PLINTH)
	_box(_frame, center + Vector3.UP * (size.y + 0.12), Vector3(size.x + 0.5, 0.24, size.z + 0.5), ROOF, 0.0, 0.0, true)
	for side: float in [-1.0, 1.0]:
		_box(_frame, center + Vector3(0, size.y + 0.42, side * (size.z * 0.5 + 0.15)), Vector3(size.x + 0.5, 0.36, 0.2), color)
		_box(_frame, center + Vector3(side * (size.x * 0.5 + 0.15), size.y + 0.42, 0), Vector3(0.2, 0.36, size.z + 0.5), color)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(_detail, center + Vector3(x * (size.x * 0.5 + 0.04), size.y * 0.5, z * (size.z * 0.5 + 0.04)), Vector3(0.24, size.y, 0.24), ROOF)
	_solid(center + Vector3.UP * (size.y * 0.5 + 0.2), Vector3(size.x + 0.2, size.y + 0.4, size.z + 0.2))


func _door(foot: Vector3, yaw: float) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, foot + out * Vector3(0, 1.25, 0.04), Vector3(1.55, 2.5, 0.08), ROOF, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0, 1.2, 0.09), Vector3(1.3, 2.32, 0.05), Parts.RUST, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0.42, 1.12, 0.13), Vector3(0.08, 0.22, 0.05), WHITE, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0, 2.72, 0.35), Vector3(1.9, 0.12, 0.7), ROOF, 0.0, yaw)
	_box(_detail, foot + out * Vector3(0, 0.06, 0.45), Vector3(1.9, 0.12, 0.9), PAD, 0.0, yaw)


# Vidro escuro sem energia; com ela, aceso por dentro.
func _window(center: Vector3, yaw: float, size: Vector2) -> void:
	var out := Basis(Vector3.UP, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.035), Vector3(size.x + 0.18, size.y + 0.18, 0.07), ROOF, 0.0, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.08), Vector3(size.x, size.y, 0.03), GLASS, 0.0, yaw)
	_box(_detail, center + out * Vector3(0, 0, 0.11), Vector3(0.07, size.y, 0.03), ROOF, 0.0, yaw)
	for side: float in [-0.25, 0.25]:
		_box(_steps[4], center + out * Vector3(side * size.x, 0, 0.1), Vector3(size.x * 0.44, size.y * 0.9, 0.02), WARM, 0.3, yaw)
	_box(_detail, center + out * Vector3(0, -size.y * 0.5 - 0.14, 0.12), Vector3(size.x + 0.3, 0.09, 0.2), PAD, 0.0, yaw)


func _dish(at: Vector3, radius: float, yaw: float) -> void:
	var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5 - 0.25)
	var turn: Vector3 = tilt.get_euler()
	_cylinder(_detail, at, radius, 0.1, WHITE, turn)
	_cylinder(_detail, at + tilt * Vector3(0, 0.1, 0), radius * 0.7, 0.1, WALL, turn)
	_rod(_detail, at, at + tilt * Vector3(0, radius * 0.85, 0), 0.035, Parts.DARK)
	_cylinder(_detail, at + Vector3.DOWN * (radius * 0.5 + 0.35), 0.07, radius + 0.7, Parts.STEEL)


func _sign(center: Vector3, yaw: float, text: String, pixel: float, board: bool) -> void:
	var out := Basis(Vector3.UP, yaw)
	if board:
		var lines: PackedStringArray = text.split("\n")
		var longest: int = 0
		for line: String in lines:
			longest = maxi(longest, line.length())
		var size := Vector3(longest * 96.0 * pixel * 0.56 + 0.35, lines.size() * 96.0 * pixel * 1.2 + 0.22, 0.08)
		_box(_detail, center - out * Vector3(0, 0, 0.05), size, Parts.YELLOW, 0.0, yaw)
		_box(_detail, center - out * Vector3(0, 0, 0.03), size - Vector3(0.1, 0.1, 0.02), Color(0.1, 0.11, 0.12), 0.0, yaw)
		_box(_detail, center - out * Vector3(0, 0, 0.09), size - Vector3(0.1, 0.1, 0.06), Color(0.1, 0.11, 0.12), 0.0, yaw)
	var label: Label3D = _label(center + out * Vector3(0, 0, 0.03), yaw, text, pixel, Color(0.96, 0.93, 0.82) if board else Color(0.16, 0.17, 0.19))
	add_child(label)


func _label(at: Vector3, yaw: float, text: String, pixel: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = ArcadeUi.STRONG
	label.font_size = 96
	label.outline_size = 0
	label.pixel_size = pixel
	label.modulate = color
	label.double_sided = false
	label.position = at
	label.rotation.y = yaw
	label.visibility_range_end = 140.0
	return label
