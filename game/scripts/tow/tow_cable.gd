extends Node3D
## Cabo de reboque arcade (WP-07). Perto de um olhal, "interact" engata; de novo, solta. O cabo é uma
## mola amortecida que só puxa, aplicada à van e ao objeto: nada é animado, tudo sai da física. Solta
## sozinho no R, na van tombada e num tranco extremo, para nada ficar preso.

signal attached(load_body: Load, front: bool)
## "reason": jogador, reposicionada, capotada, rompeu, voltou, fim.
signal released(reason: String, seconds: float, moved: float)
## O cabo acabou de esticar com força.
signal yanked(force: float)
## Puxando com força e o objeto parado: o atrito começa a ceder.
signal jammed

const Load = preload("res://scripts/tow/tow_load.gd")
const Strap = preload("res://scripts/tow/strap_visual.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const VanController = preload("res://scripts/van_controller.gd")
const VanHitch = preload("res://scripts/van_hitch.gd")

## Distância do engate ao olhal para poder prender, em metros.
const REACH: float = 3.6
## Passando mais rápido que isto, não dá para engatar.
const ATTACH_SPEED: float = 4.0
## Folga de velocidade e distância para o engate já oferecido não piscar no limite.
const KEEP_SPEED: float = 1.5
const KEEP_REACH: float = 0.4
const LENGTH_MIN: float = 3.0
## Comprimento máximo padrão (o da caçamba); cada objeto pode encurtar.
const LENGTH_MAX: float = 6.5
const SLACK: float = 0.4
## Teto de tração do olhal mais forte, para dosar o som do tranco.
const MAX_FORCE: float = 22000.0
## Pontos de tração, em coordenadas da van: onde a força age e de onde se mede o alcance. A cinta traseira
## é desenhada saindo do engate sob o para-choque (VanHitch.EYE).
const HITCH_FRONT := Vector3(0.0, 0.9, -2.2)
const HITCH_REAR := Vector3(0.0, 0.9, 2.35)
## Com o cabo frouxo, troca de engate quando o outro fica este tanto mais perto.
const HITCH_SWAP: float = 1.2
## Parte do braço de alavanca aplicada à van: a tração orienta sem dominar o volante.
const LEVER: float = 0.35
const YANK_FORCE: float = 5000.0
## Abaixo da tração que a van consegue de ré (uns 6,7 kN), para o alívio valer também aí.
const JAM_FORCE: float = 5200.0
const JAM_SPEED: float = 0.15
const JAM_TIME: float = 2.5
## Tombada por este tempo, o cabo solta.
const TIPPED_TIME: float = 0.4
const JUMP_MARGIN: float = 1.5

@export var van_path: NodePath = ^"../VanPrototype"

## A missão desliga fora da partida.
var enabled: bool = false
var load_body: Load
var hook: int = 0
var front: bool = false
var length: float = LENGTH_MIN
## Tração atual, em N.
var tension: float = 0.0
var attached_time: float = 0.0
## Caminho que o objeto percorreu preso a este engate.
var moved: float = 0.0
## Tempo seguido com o cabo frouxo.
var slack_time: float = 0.0

var _candidate: Load
var _candidate_hook: int = 0
var _candidate_front: bool = false
var _strap: Strap
var _jam: float = 0.0
var _tipped: float = 0.0
var _last_van := Vector3.ZERO
var _last_load := Vector3.ZERO
var _was_taut: bool = false
# Passos até a carga voltar para junto da van reposicionada.
var _follow: int = 0
var _clank: AudioStreamPlayer
var _thud: AudioStreamPlayer

@onready var _van: VanController = get_node_or_null(van_path) as VanController


func _ready() -> void:
	# Depois do controlador da van, que lê o R no mesmo passo.
	process_physics_priority = 60
	_strap = Strap.new()
	_strap.name = "Cinta"
	_strap.build(Color(1.0, 0.55, 0.05), Color(1.0, 0.82, 0.12), 0.11, 0.55)
	add_child(_strap)
	_strap.hide()
	_clank = AudioKit.player(self, AudioKit.sound("sfx/gameplay/metal/metal_1.wav"), &"SFX", 2)
	_thud = AudioKit.player(self, AudioKit.sound("sfx/gameplay/metal/metal_3.wav"), &"SFX", 2)
	if _van == null:
		push_error("TowCable: van_path deve apontar para a van.")
		set_physics_process(false)
		set_process(false)


func is_attached() -> bool:
	return load_body != null


## Há um olhal ao alcance para engatar agora.
func can_attach() -> bool:
	return _candidate != null


func get_warmup_node() -> GeometryInstance3D:
	return _strap.get_warmup_node()


func hitch_position(use_front: bool, smooth: bool = false) -> Vector3:
	var placed: Transform3D = _van.get_global_transform_interpolated() if smooth else _van.global_transform
	return placed * (HITCH_FRONT if use_front else HITCH_REAR)


## Engata no olhal ao alcance. Devolve falso sem candidato.
func attach() -> bool:
	if load_body != null or _candidate == null:
		return false
	load_body = _candidate
	hook = _candidate_hook
	front = _candidate_front
	var distance: float = hitch_position(front).distance_to(load_body.hook_position(hook))
	length = clampf(distance + SLACK, LENGTH_MIN, load_body.cable_length_max)
	attached_time = 0.0
	moved = 0.0
	tension = 0.0
	slack_time = 0.0
	_jam = 0.0
	_follow = 0
	_was_taut = false
	_last_load = load_body.global_position
	_candidate = null
	if not load_body.returned_home.is_connected(_on_load_returned):
		load_body.returned_home.connect(_on_load_returned)
	load_body.highlight(-1)
	_strap.show()
	_draw_strap()
	AudioKit.shot(_clank, -6.0, 1.1)
	attached.emit(load_body, front)
	return true


func release(reason: String) -> void:
	if load_body == null:
		return
	load_body.restore_friction()
	load_body = null
	tension = 0.0
	_strap.hide()
	AudioKit.shot(_clank, -10.0, 0.8)
	released.emit(reason, attached_time, moved)


func _physics_process(delta: float) -> void:
	var position_now: Vector3 = _van.global_position
	var jumped: bool = _van.is_reset_pending() or position_now.distance_to(_last_van) > _van.linear_velocity.length() * delta * 2.5 + JUMP_MARGIN
	_last_van = position_now
	if not enabled:
		_clear_candidate()
		return
	_tipped = _tipped + delta if _van.global_basis.y.y < 0.3 else 0.0
	var pressed: bool = _van.player_input_enabled and Input.is_action_just_pressed("interact")
	if load_body == null:
		_find_candidate()
		if pressed:
			attach()
		return
	if jumped and load_body.stays_hooked:
		_follow = 3
	if jumped and not load_body.stays_hooked:
		release("reposicionada")
	elif _tipped >= TIPPED_TIME and not load_body.stays_hooked:
		release("capotada")
	elif pressed:
		release("jogador")
	elif _follow > 0:
		_bring_along()
	else:
		_pull(delta)


# Espera a van assentar no lugar novo e traz a carga; se ela estiver longe, o cabo solta.
func _bring_along() -> void:
	tension = 0.0
	if _van.is_reset_pending():
		return
	_follow -= 1
	if _follow > 0:
		return
	if not load_body.follow_van(_van):
		release("reposicionada")
		return
	var distance: float = hitch_position(front).distance_to(load_body.hook_position(hook))
	length = clampf(distance + SLACK, LENGTH_MIN, load_body.cable_length_max)
	_last_load = load_body.global_position


func _process(_delta: float) -> void:
	if load_body != null:
		_draw_strap()


func _find_candidate() -> void:
	var keeping: bool = _candidate != null
	var best: float = REACH + (KEEP_REACH if keeping else 0.0)
	var found: Load = null
	var found_hook: int = 0
	var found_front: bool = false
	var limit: float = ATTACH_SPEED + (KEEP_SPEED if keeping else 0.0)
	if _tipped <= 0.0 and _van.linear_velocity.length() <= limit and not _van.is_reset_pending():
		for node: Node in get_tree().get_nodes_in_group(Load.GROUP):
			var body: Load = node as Load
			for i in body.hooks.size():
				var eye: Vector3 = body.hook_position(i)
				for use_front: bool in [false, true]:
					var distance: float = hitch_position(use_front).distance_to(eye)
					# O olhal precisa estar do lado de fora, virado para o engate.
					if distance < best and body.hook_facing(i).dot(hitch_position(use_front) - eye) > body.facing_limit:
						best = distance
						found = body
						found_hook = i
						found_front = use_front
	if found != _candidate:
		_clear_candidate()
	_candidate = found
	_candidate_hook = found_hook
	_candidate_front = found_front
	if _candidate != null:
		_candidate.highlight(_candidate_hook)


func _clear_candidate() -> void:
	if is_instance_valid(_candidate):
		_candidate.highlight(-1)
	_candidate = null


func _pull(delta: float) -> void:
	attached_time += delta
	var eye: Vector3 = load_body.hook_position(hook)
	var step: Vector3 = load_body.global_position - _last_load
	_last_load = load_body.global_position
	moved += Vector2(step.x, step.z).length()
	var hitch: Vector3 = hitch_position(front)
	var distance: float = hitch.distance_to(eye)
	# Frouxo, o cabo passa para o engate que está virado para o objeto.
	if distance < length:
		var other: float = hitch_position(not front).distance_to(eye)
		if other < distance - HITCH_SWAP:
			front = not front
			hitch = hitch_position(front)
			distance = other
	if distance > length + load_body.cable_snap:
		release("rompeu")
		return
	tension = 0.0
	if distance > length:
		var along: Vector3 = (eye - hitch) / distance
		var van_center: Vector3 = _van.global_transform * _van.center_of_mass
		var van_speed: Vector3 = _van.linear_velocity + _van.angular_velocity.cross(hitch - van_center)
		var load_speed: Vector3 = load_body.linear_velocity + load_body.angular_velocity.cross(eye - load_body.global_position)
		var parting: float = (load_speed - van_speed).dot(along)
		tension = clampf((distance - length) * load_body.cable_stiffness + parting * load_body.cable_damping, 0.0, load_body.cable_force)
		var pull: Vector3 = along * tension
		# Quase só no plano: o cabo não ergue nem enterra a van.
		var on_van := Vector3(pull.x, pull.y * 0.2, pull.z)
		_van.apply_force(on_van, van_center.lerp(hitch, LEVER) - _van.global_position)
		load_body.apply_force(Vector3(-pull.x, -pull.y * load_body.lift_share, -pull.z), eye - load_body.global_position)
	var taut: bool = tension > YANK_FORCE
	if taut and not _was_taut and slack_time > 0.2:
		AudioKit.shot(_thud, linear_to_db(clampf(tension / MAX_FORCE, 0.25, 1.0)) - 3.0, 0.7)
		yanked.emit(tension)
	_was_taut = taut
	slack_time = slack_time + delta if tension <= 0.0 else 0.0
	_watch_jam(delta)


# Puxando forte com o objeto parado, o atrito cede; voltando a andar, ele se recompõe.
func _watch_jam(delta: float) -> void:
	var speed: float = Vector2(load_body.linear_velocity.x, load_body.linear_velocity.z).length()
	if speed > 1.0:
		load_body.restore_friction()
		_jam = 0.0
	elif tension > JAM_FORCE and speed < JAM_SPEED:
		_jam += delta
		if _jam >= JAM_TIME:
			_jam = 0.0
			load_body.ease_friction()
			jammed.emit()
	else:
		_jam = maxf(0.0, _jam - delta * 0.5)


func _draw_strap() -> void:
	var from: Vector3 = hitch_position(front, true) if front else _van.get_global_transform_interpolated() * VanHitch.EYE
	var to: Vector3 = load_body.hook_position(hook, true)
	# A folga vem dos pontos de tração, para a cinta esticar junto com a física.
	var distance: float = hitch_position(front, true).distance_to(to)
	var spare: float = maxf(0.0, length - distance)
	# Barriga aproximada de uma corda com a sobra disponível.
	# Saindo baixo, a folga deita no chão em vez de afundar nele.
	_strap.draw_between(from, to, minf(sqrt(0.375 * distance * spare), 1.2), Strap.FLOOR_DROP if front else 0.25)


func _on_load_returned() -> void:
	release("voltou")
