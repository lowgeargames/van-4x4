extends Node3D
## Pressurização da linha (WP-07): com o módulo instalado, uma mangueira liga a van à bomba e o motor
## dela faz o serviço. Acelerar sobe a pressão e aliviar derruba; manter na faixa verde por um tempo
## restabelece a água. Passando do limite, a válvula de alívio estoura e é só tentar de novo. "S" solta
## a mangueira. Tudo aparece no mundo: coluna de pressão, volante da bomba, jatos e lâmpadas.

signal engaged
## "reason": jogador, reposicionada, pronto.
signal disengaged(reason: String)
signal burst
signal completed

const Parts = preload("res://scripts/mission_parts.gd")
const Strap = preload("res://scripts/tow/strap_visual.gd")
const Kit = preload("res://scripts/fx_kit.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const VanController = preload("res://scripts/van_controller.gd")
const Hitch = preload("res://scripts/van_hitch.gd")

## Faixa verde e limite da válvula, de 0 a 1.
const BAND := Vector2(0.52, 0.84)
const LIMIT: float = 0.95
## Tempo somado na faixa para concluir; fora dela o progresso escorre devagar.
const HOLD_TIME: float = 3.0
const LEAK: float = 0.12
const RISE: float = 0.75
const TURBO_RISE: float = 1.5
const FALL: float = 0.6
const AFTER_BURST: float = 0.22
const BURST_PENALTY: float = 0.34
const BURST_PAUSE: float = 0.9
const SEGMENTS: int = 10
## Posições a partir do centro da captação.
const COUPLING := Vector3(-5.2, 0.95, -17.9)
const GAUGE := Vector3(0.8, 0.0, -18.5)
## A válvula de alívio fica no alto da coluna, onde o jato aparece inteiro.
const VALVE := Vector3(0.8, 4.55, -18.4)
const OUTLET := Vector3(8.0, 2.4, -23.2)

var pressure: float = 0.0
var progress: float = 0.0
var running: bool = false
var done: bool = false
var bursts: int = 0
## Tempo somado com a mangueira ligada.
var engaged_time: float = 0.0
## Recém-estourada: o comando não sobe a pressão por um instante.
var blowing: float = 0.0

var _van: VanController
var _over: float = 0.0
## Três trechos: da conexão da van ao chão, pelo lado dela e até o acoplamento.
var _hose: Array[Strap] = []
var _wheel: Node3D
var _pointer: Node3D
var _dim: Array[MeshInstance3D] = []
var _lit: Array[MeshInstance3D] = []
var _lamp_fault: MeshInstance3D
var _lamp_ready: MeshInstance3D
var _relief: GPUParticles3D
var _steam: GPUParticles3D
var _water: GPUParticles3D
var _foam: GPUParticles3D
var _motor: AudioStreamPlayer
var _gush: AudioStreamPlayer
var _splash: AudioStreamPlayer
var _clank: AudioStreamPlayer
var _flow: float = 0.0
## O encerramento abaixa o zumbido e a água (0 = normal).
var hush_db: float = 0.0
## Peças que nunca mudam, fundidas numa malha só.
var _fixed: Node3D


## Chamar antes de entrar na árvore.
func setup(van: VanController) -> void:
	_van = van


func _ready() -> void:
	# Volante e seta andam no _process; nada aqui é um corpo físico.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_fixed = Node3D.new()
	_fixed.name = "Fixos"
	add_child(_fixed)
	_build_gauge()
	_build_wheel()
	_build_outlet()
	Parts.bake(_fixed)
	for i in 3:
		var run := Strap.new()
		run.name = "Mangueira%d" % i
		run.build(Parts.DARK, Parts.BLUE, 0.17, 0.15)
		add_child(run)
		run.hide()
		_hose.append(run)
	_motor = AudioKit.player(self, AudioKit.loop("ambience/intake_ok.wav"), &"SFX")
	_gush = AudioKit.player(self, AudioKit.loop("loops/roll_water.wav"), &"SFX")
	_splash = AudioKit.player(self, AudioKit.sound("sfx/gameplay/agua_forte/agua_1.wav"), &"SFX")
	_clank = AudioKit.player(self, AudioKit.sound("sfx/gameplay/metal/metal_2.wav"), &"SFX", 2)
	_show_pressure()


func get_warmup_nodes() -> Array[GeometryInstance3D]:
	return [_lamp_ready, _hose[0].get_warmup_node()]


## Liga a mangueira à conexão traseira da van e a prende; o progresso anterior continua.
func engage() -> bool:
	if running or done:
		return false
	running = true
	_over = 0.0
	_van.drive_locked = true
	_draw_hose()
	AudioKit.shot(_clank, -7.0, 0.85)
	engaged.emit()
	return true


func disengage(reason: String) -> void:
	if not running:
		return
	running = false
	_van.drive_locked = false
	for run: Strap in _hose:
		run.hide()
	AudioKit.shot(_clank, -11.0, 1.15)
	disengaged.emit(reason)


func is_in_band() -> bool:
	return pressure >= BAND.x and pressure <= BAND.y


func _physics_process(delta: float) -> void:
	blowing = maxf(0.0, blowing - delta)
	var throttle: float = 0.0
	if running:
		engaged_time += delta
		if _van.is_reset_pending() or _van.global_position.distance_to(global_position + COUPLING) > 14.0:
			disengage("reposicionada")
		elif _van.player_input_enabled and Input.get_action_strength("reverse") > 0.5:
			disengage("jogador")
		elif _van.player_input_enabled and blowing <= 0.0:
			throttle = Input.get_action_strength("accelerate")
	if done:
		return
	var boost: bool = running and _van.turbo_active and throttle > 0.0
	var target: float = throttle * (1.35 if boost else 1.08)
	var rate: float = (TURBO_RISE if boost else RISE) if target > pressure else FALL
	pressure += (target - pressure) * (1.0 - exp(-rate * delta))
	if not running:
		return
	progress = clampf(progress + (delta / HOLD_TIME if is_in_band() else -delta * LEAK), 0.0, 1.0)
	_over = _over + delta if pressure >= LIMIT else 0.0
	if _over >= 0.2:
		_burst()
	elif progress >= 1.0:
		_complete()


func _process(delta: float) -> void:
	var speed: float = 9.0 if done else pressure * 11.0
	_wheel.rotate_z(-speed * delta)
	_show_pressure()
	if running:
		_draw_hose()
	var hum: float = 0.0 if done else clampf(pressure * 1.4, 0.0, 1.0)
	AudioKit.drive(_motor, hum if running or pressure > 0.1 else 0.0, -6.0 + hush_db, 0.7 + pressure * 0.75)
	_flow = move_toward(_flow, 1.0 if done else 0.0, delta * 0.8)
	AudioKit.drive(_gush, _flow if _near() else 0.0, -9.0 + hush_db, 0.8)


func _burst() -> void:
	bursts += 1
	pressure = AFTER_BURST
	progress = maxf(0.0, progress - BURST_PENALTY)
	blowing = BURST_PAUSE
	_over = 0.0
	_relief.restart()
	_steam.restart()
	AudioKit.shot(_splash, -3.0, 1.25)
	AudioKit.shot(_clank, -5.0, 0.6)
	burst.emit()


func _complete() -> void:
	done = true
	pressure = (BAND.x + BAND.y) * 0.5
	_lamp_fault.hide()
	_lamp_ready.show()
	_water.emitting = true
	_foam.emitting = true
	AudioKit.shot(_splash, -5.0, 0.8)
	disengage("pronto")
	completed.emit()


func _near() -> bool:
	return _van.global_position.distance_squared_to(global_position) < 70.0 * 70.0


# Sai sempre da conexão traseira. Com o acoplamento atrás da van, vai direto; senão, desce ao chão e
# contorna pelo lado, sem atravessar a carroceria.
func _draw_hose() -> void:
	var van: Transform3D = _van.get_global_transform_interpolated()
	var from: Vector3 = van * Hitch.NOZZLE
	# Mangueira viva: treme com a pressão.
	var to: Vector3 = global_position + COUPLING + Vector3.UP * sin(Time.get_ticks_msec() * 0.045) * 0.045 * pressure
	var local: Vector3 = van.affine_inverse() * to
	var sag: float = maxf(0.12, 0.55 - pressure * 0.5)
	var around: bool = local.z < Hitch.NOZZLE.z + 0.3
	_hose[0].visible = true
	_hose[1].visible = around
	_hose[2].visible = around
	if not around:
		_hose[0].draw_between(from, to, sag)
		return
	var side: float = -1.0 if local.x < 0.0 else 1.0
	var behind: Vector3 = van * Vector3(side * 1.45, -0.42, 3.0)
	var beside: Vector3 = van * Vector3(side * 1.65, -0.42, clampf(local.z, -1.6, 2.0))
	_hose[0].draw_between(from, behind, 0.12, 0.05)
	_hose[1].draw_between(behind, beside, sag * 0.2, 0.05)
	_hose[2].draw_between(beside, to, sag, 0.15)


func _show_pressure() -> void:
	var level: int = SEGMENTS if done else ceili(pressure * SEGMENTS - 0.15)
	for i in SEGMENTS:
		var on: bool = i < level
		_lit[i].visible = on
		_dim[i].visible = not on
	_pointer.position.y = _height(pressure)


func _height(value: float) -> float:
	return 0.9 + clampf(value, 0.0, 1.05) * SEGMENTS * 0.3


# Coluna alta ao lado da vaga: azul abaixo da faixa, verde nela e vermelho acima; a seta mostra o nível.
func _build_gauge() -> void:
	Parts.box(_fixed, GAUGE + Vector3.UP * 0.4, Vector3(0.14, 0.8, 0.14), Parts.STEEL)
	Parts.box(_fixed, GAUGE + Vector3(0.0, 2.4, -0.1), Vector3(0.96, 3.35, 0.14), Parts.DARK)
	Parts.collider(self, GAUGE + Vector3.UP * 2.05, Vector3(0.96, 4.1, 0.3))
	for i in SEGMENTS:
		var middle: float = (i + 0.5) / SEGMENTS
		var green: bool = middle >= BAND.x - 0.01 and middle <= BAND.y + 0.04
		var red: bool = middle > BAND.y + 0.04
		var color: Color = Parts.READY if green else (Parts.FAULT if red else Parts.WATER_LIGHT)
		var center: Vector3 = GAUGE + Vector3(0.0, _height(middle), 0.02)
		_dim.append(Parts.box(self, center, Vector3(0.66, 0.23, 0.1), color * (0.42 if green or red else 0.24), 0.12 if green else 0.0))
		_lit.append(Parts.box(self, center, Vector3(0.7, 0.25, 0.14), color, 1.5))
	# Colchetes fixos marcando a faixa certa.
	for value: float in [BAND.x, BAND.y]:
		Parts.box(_fixed, GAUGE + Vector3(-0.58, _height(value), 0.06), Vector3(0.3, 0.07, 0.12), Parts.READY, 1.2)
	_pointer = Node3D.new()
	_pointer.position = GAUGE
	add_child(_pointer)
	Parts.box(_pointer, Vector3(0.62, 0.0, 0.1), Vector3(0.34, 0.12, 0.12), Parts.AMBER, 1.4)
	Parts.box(_pointer, Vector3(0.44, 0.0, 0.1), Vector3(0.16, 0.16, 0.12), Parts.AMBER, 1.4, Vector3(0.0, 0.0, PI * 0.25))
	Parts.bake(_pointer)
	_lamp_fault = Parts.box(self, GAUGE + Vector3(0.0, 4.35, -0.05), Vector3(0.34, 0.34, 0.34), Parts.FAULT, 1.0)
	_lamp_ready = Parts.box(self, GAUGE + Vector3(0.0, 4.4, -0.05), Vector3(0.52, 0.52, 0.52), Parts.READY, 1.6)
	_lamp_ready.hide()


# Volante na frente da bomba principal, onde a mangueira entra: gira com a pressão.
func _build_wheel() -> void:
	_wheel = Node3D.new()
	_wheel.position = COUPLING
	add_child(_wheel)
	for i in 10:
		var angle: float = TAU * i / 10.0
		Parts.box(_wheel, Vector3(cos(angle), sin(angle), 0.0) * 0.56, Vector3(0.12, 0.38, 0.14), Parts.STEEL, 0.0,
			Vector3(0.0, 0.0, angle))
	for i in 3:
		Parts.box(_wheel, Vector3.ZERO, Vector3(1.04, 0.09, 0.08), Parts.AMBER, 0.25, Vector3(0.0, 0.0, PI * i / 3.0))
	Parts.box(_wheel, Vector3(0.0, 0.0, 0.08), Vector3(0.22, 0.22, 0.16), Parts.DARK)
	Parts.bake(_wheel)


# Saída de água ao lado do reservatório e a válvula de alívio, com os jatos de cada uma.
func _build_outlet() -> void:
	Parts.box(_fixed, Vector3(OUTLET.x + 0.55, OUTLET.y * 0.5, OUTLET.z - 0.2), Vector3(0.2, OUTLET.y, 0.2), Parts.BLUE)
	Parts.box(_fixed, OUTLET + Vector3(0.22, 0.0, -0.1), Vector3(0.8, 0.26, 0.26), Parts.BLUE, 0.0, Vector3(0.0, 0.45, 0.0))
	Parts.collider(self, Vector3(OUTLET.x + 0.55, OUTLET.y * 0.5, OUTLET.z - 0.2), Vector3(0.24, OUTLET.y, 0.24))
	_water = _jet("Agua", 90, 0.85, Vector3(-0.8, 0.25, 0.55), 9.0, Vector2(3.6, 4.6), Color(0.62, 0.86, 1.0, 0.95))
	_water.position = OUTLET
	var spray: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
	spray.emission_box_extents = Vector3(0.7, 0.05, 0.5)
	spray.direction = Vector3(0.0, 1.0, 0.0)
	spray.spread = 60.0
	spray.initial_velocity_min = 0.6
	spray.initial_velocity_max = 1.8
	spray.gravity = Vector3(0.0, -2.0, 0.0)
	spray.scale_min = 0.5
	spray.scale_max = 1.1
	spray.color = Color(0.85, 0.95, 1.0, 0.7)
	_foam = Kit.emitter("Respingo", 26, 0.8, Kit.puff_mesh(), spray)
	_foam.position = OUTLET + Vector3(-2.2, -1.85, 1.5)
	add_child(_foam)
	_relief = _jet("Alivio", 70, 0.9, Vector3(0.0, 1.0, 0.25), 14.0, Vector2(6.0, 10.0), Color(0.75, 0.92, 1.0, 1.0))
	_relief.position = VALVE
	_relief.one_shot = true
	_relief.explosiveness = 0.7
	var cloud: ParticleProcessMaterial = Kit.process(Kit.Motion.DRIFT)
	cloud.emission_box_extents = Vector3(0.2, 0.1, 0.2)
	cloud.direction = Vector3(0.0, 1.0, 0.2)
	cloud.spread = 35.0
	cloud.initial_velocity_min = 2.0
	cloud.initial_velocity_max = 5.0
	cloud.gravity = Vector3(0.0, 0.8, 0.0)
	cloud.scale_min = 1.2
	cloud.scale_max = 2.6
	cloud.color = Color(0.95, 0.96, 0.98, 0.8)
	_steam = Kit.emitter("Vapor", 20, 1.3, Kit.puff_mesh(), cloud)
	_steam.position = VALVE
	_steam.one_shot = true
	_steam.explosiveness = 0.85
	add_child(_steam)


func _jet(label: String, amount: int, lifetime: float, direction: Vector3, spread: float, speed: Vector2, color: Color) -> GPUParticles3D:
	var motion: ParticleProcessMaterial = Kit.process(Kit.Motion.DART)
	motion.emission_box_extents = Vector3(0.08, 0.06, 0.08)
	motion.direction = direction
	motion.spread = spread
	motion.initial_velocity_min = speed.x
	motion.initial_velocity_max = speed.y
	motion.gravity = Vector3(0.0, -9.8, 0.0)
	motion.scale_min = 0.45
	motion.scale_max = 0.95
	motion.color = color
	var node: GPUParticles3D = Kit.emitter(label, amount, lifetime, Kit.streak_mesh(0.9), motion)
	add_child(node)
	return node
