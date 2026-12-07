extends "res://scripts/repair_antenna.gd"
## Ponto de serviço do plantão (WP-03E), posto sobre um PontoServico das instalações. Segue o
## contrato do equipamento reparável (o SessionController o trata como os do protótipo), mas não tem
## malha nem área: o volume é conferido pela posição da van, e teleporte, R e resgate não contam.

## A instalação manual parou antes do fim.
signal interrupted(reason: String)
## Ponto em duas etapas (WP-07): a instalação terminou e falta o segundo passo.
signal installed

## PASS conclui na passagem; STOP ao parar por um instante; HOLD ao parar e segurar a interação; EVENT
## só quando a missão manda (finish).
enum Kind { PASS, STOP, HOLD, EVENT }

# Folga sobre o deslocamento que a velocidade explica; além dela a van foi reposicionada.
const JUMP_MARGIN: float = 0.6
# Depois de um reposicionamento dentro do volume de parada, quanto é preciso dirigir.
const REARM_DISTANCE: float = 1.5
const HEIGHT_TOLERANCE: float = 3.5

var kind: Kind = Kind.PASS
## Volume no plano: círculo de raio "radius" ou, com "half_extents", retângulo girado "zone_yaw".
var radius: float = 3.5
var half_extents := Vector2.ZERO
var zone_yaw: float = 0.0
## Centro do volume em relação ao ponto (o marcador continua sendo o destino na tela).
var zone_offset := Vector3.ZERO
## Em duas etapas, completar a parte da van não conclui o serviço: espera finish().
var two_steps: bool = false
## Instalado e aguardando o segundo passo.
var waiting: bool = false

var _armed: bool = false
var _driven: float = 0.0
var _last_position := Vector3.ZERO
var _last_speed: float = 0.0


func set_active(enabled: bool) -> void:
	super(enabled)
	waiting = false
	_armed = false
	_driven = 0.0
	if _van != null and _van.is_inside_tree():
		_last_position = _van.global_position
		_last_speed = _van.linear_velocity.length()


func contains(point: Vector3) -> bool:
	var local: Vector3 = point - global_position - zone_offset
	if absf(local.y) > HEIGHT_TOLERANCE:
		return false
	var flat := Vector2(local.x, local.z)
	if half_extents == Vector2.ZERO:
		return flat.length() <= radius
	var turned: Vector2 = flat.rotated(zone_yaw)
	return absf(turned.x) <= half_extents.x and absf(turned.y) <= half_extents.y


func is_van_nearby() -> bool:
	return _van != null and contains(_van.global_position)


func get_horizontal_speed() -> float:
	return Vector2(_van.linear_velocity.x, _van.linear_velocity.z).length()


func _physics_process(delta: float) -> void:
	if repaired or waiting or not active:
		return
	var position_now: Vector3 = _van.global_position
	var speed: float = _van.linear_velocity.length()
	var step: float = position_now.distance_to(_last_position)
	var jumped: bool = _van.is_reset_pending() or step > maxf(speed, _last_speed) * delta * 2.0 + JUMP_MARGIN
	_last_position = position_now
	_last_speed = speed
	if jumped:
		_armed = false
		_driven = 0.0
		_cancel("a van foi reposicionada")
		return
	var inside: bool = contains(position_now)
	if not _armed:
		# Passagem exige entrar vindo de fora; parada aceita também voltar a dirigir um pouco.
		_driven += step
		_armed = not inside or kind == Kind.HOLD or (kind == Kind.STOP and _driven >= REARM_DISTANCE)
		if not _armed:
			return
	match kind:
		Kind.PASS:
			if inside:
				_complete_repair()
		Kind.STOP:
			_advance(delta, inside and get_horizontal_speed() <= stopped_speed)
		Kind.HOLD:
			var pressed: bool = _van.player_input_enabled and Input.is_action_pressed("interact")
			var stopped: bool = get_horizontal_speed() <= stopped_speed
			if inside and stopped and pressed:
				_advance(delta, true)
			elif not inside:
				_cancel("a van saiu da vaga")
			elif not stopped:
				_cancel("a van se moveu")
			else:
				_cancel("o botão foi solto")


func _advance(delta: float, holding: bool) -> void:
	if not holding:
		_repair_elapsed = 0.0
		return
	_repair_elapsed = minf(_repair_elapsed + delta, repair_duration)
	if _repair_elapsed >= repair_duration:
		_complete_repair()


func _cancel(reason: String) -> void:
	if kind == Kind.HOLD and _repair_elapsed > 0.0:
		interrupted.emit(reason)
	_repair_elapsed = 0.0


## Segundo passo cumprido (ou o acontecimento de um ponto EVENT em andamento).
func finish() -> void:
	if waiting or (kind == Kind.EVENT and active):
		_complete_repair()


# Uma conclusão só, mesmo que o evento chegue repetido.
func _complete_repair() -> void:
	if repaired:
		return
	if two_steps and not waiting:
		waiting = true
		set_physics_process(false)
		installed.emit()
		return
	waiting = false
	super()
