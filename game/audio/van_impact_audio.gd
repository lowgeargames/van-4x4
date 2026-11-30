extends Node
## Pancadas da van: pousos, carroceria contra o chão, pedras e instalações, raspagem, entrada na
## água, árvores e objetos soltos. Só lê contatos e sinais que o jogo já produz.

const Kit = preload("res://audio/audio_kit.gd")
const VanState = preload("res://audio/van_state.gd")

## Árvores derrubadas dentro deste intervalo contam como sequência.
const TREE_COMBO_WINDOW: float = 1.5
## Escala pentatônica (razões) dos toques de madeira de uma sequência.
const STEPS: Array[float] = [1.0, 1.1225, 1.2599, 1.4983, 1.6818, 2.0, 2.2449, 2.5198]

## Queda (m/s) a partir da qual o pouso soa leve, firme e brutal.
@export var landing_speeds := Vector3(2.8, 6.0, 10.5)
## Tranco num passo (m/s) que conta como pancada de carroceria: mudança de velocidade somada à do
## giro, que é onde um capotamento aparece.
@export_range(1.0, 8.0, 0.1) var hit_speed: float = 2.4
@export_range(0.0, 2.0, 0.05) var spin_weight: float = 0.7
@export_range(0.05, 1.0, 0.01) var hit_cooldown: float = 0.16
@export_range(-30.0, 0.0) var scrape_db: float = -10.0

var sfx: Node3D
## Contadores para diagnóstico e testes.
var counts: Dictionary = {"landing": 0, "hit": 0, "tree": 0, "splash": 0, "prop": 0}
var tree_combo: int = 0

var _cooldown: float = 0.0
var _crowd: float = 0.0
var _tree_clock: float = 99.0
var _scrape: AudioStreamPlayer
var _scrape_gain: float = 0.0
var _barrel: AudioStreamPlayer3D
var _barrel_prop: Node3D
var _barrel_time: float = 0.0


func _ready() -> void:
	_scrape = Kit.player(self, Kit.loop("loops/scrape.wav"), &"SFX")
	_barrel = AudioStreamPlayer3D.new()
	_barrel.stream = Kit.loop("loops/barrel.wav")
	_barrel.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	_barrel.unit_size = 9.0
	_barrel.max_distance = 80.0
	add_child(_barrel)


func reset() -> void:
	_scrape_gain = 0.0
	_cooldown = 0.3
	_crowd = 0.0


func stop() -> void:
	reset()
	_scrape.stop()
	_barrel.stop()
	_barrel_prop = null


func step(state: VanState, van: RigidBody3D, delta: float, presence: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_crowd = maxf(0.0, _crowd - delta * 1.8)
	_tree_clock += delta
	_update_barrel(delta)
	if state.jumped:
		reset()
		_scrape.stop()
		return
	var landed: bool = false
	if state.landed_after >= 0.22 and presence > 0.5:
		landed = _land(state, van)
	var change: float = (state.velocity - state.previous_velocity).length() + (state.spin - state.previous_spin).length() * spin_weight
	if not landed and state.body_contacts > 0 and change >= hit_speed and _cooldown <= 0.0 and presence > 0.5:
		_hit(state, van, change)
	var rubbing: float = 0.0
	if state.body_contacts > 0 and (not state.grounded or state.up_y < 0.6):
		rubbing = smoothstep(1.5, 14.0, state.velocity.length())
	_scrape_gain = Kit.approach(_scrape_gain, rubbing, 18.0 if rubbing > _scrape_gain else 9.0, delta)
	Kit.drive(_scrape, _scrape_gain * presence, scrape_db, 0.75 + 0.5 * _scrape_gain)


func _land(state: VanState, van: Node3D) -> bool:
	var fall: float = state.landed_speed
	if fall < landing_speeds.x or sfx == null:
		return false
	var level: int = 0
	var intensity: float = smoothstep(landing_speeds.x, landing_speeds.y, fall)
	if fall >= landing_speeds.z:
		level = 2
		intensity = smoothstep(landing_speeds.z - 3.0, landing_speeds.z + 7.0, fall)
	elif fall >= landing_speeds.y:
		level = 1
		intensity = smoothstep(landing_speeds.y - 2.0, landing_speeds.z, fall)
	if sfx.play_landing(van.global_position, level, 0.45 + 0.55 * intensity):
		counts.landing += 1
	# Caiu de lado ou de teto: a lataria entra junto.
	if state.up_y < 0.5:
		sfx.play_event("body", van.global_position, 0.6 + 0.4 * intensity)
	_cooldown = hit_cooldown
	return true


func _hit(state: VanState, van: RigidBody3D, change: float) -> void:
	if sfx == null:
		return
	var intensity: float = smoothstep(hit_speed, 13.0, change)
	# Capotando, só as pancadas mais fortes passam, para não virar uma sequência sem fim.
	if _crowd > 2.0 and intensity < 0.25 * (_crowd - 1.0):
		return
	var event: String = _material(van)
	if sfx.play_event(event, van.global_position, 0.35 + 0.65 * intensity):
		counts.hit += 1
		_crowd += 1.0
		_cooldown = hit_cooldown
		if event != "body" and (state.up_y < 0.5 or intensity > 0.75):
			sfx.play_event("body", van.global_position, intensity)
		if intensity > 0.92 and randf() < 0.45:
			sfx.play_event("boing", van.global_position, 0.8)


# Material pelo primeiro corpo tocado: instalação soa metal, rocha soa pedra, o resto é lataria.
func _material(van: RigidBody3D) -> String:
	var body_state: PhysicsDirectBodyState3D = PhysicsServer3D.body_get_direct_state(van.get_rid())
	if body_state == null:
		return "body"
	for i in body_state.get_contact_count():
		var collider := body_state.get_contact_collider_object(i) as Node
		if collider == null:
			continue
		if collider is RigidBody3D:
			return "metal"
		var parent_name: String = String(collider.get_parent().name) if collider.get_parent() != null else ""
		if String(collider.name).begins_with("Sector_") or parent_name.begins_with("Sector_"):
			var point: Vector3 = body_state.get_contact_collider_position(i)
			var source: Variant = van.get("surface_source")
			return "rock" if source != null and source.surface_at(point) == VanState.Ground.ROCK else "body"
		var path: String = String(collider.get_path())
		if "Rock" in path or "Pedra" in path:
			return "rock"
		return "metal"
	return "body"


func tree_broken(_index: int, impact_speed: float, van: Node3D) -> void:
	if sfx == null:
		return
	tree_combo = tree_combo + 1 if _tree_clock <= TREE_COMBO_WINDOW else 1
	_tree_clock = 0.0
	counts.tree += 1
	var strength: float = smoothstep(7.0, 28.0, impact_speed)
	sfx.play_event("tree_break", van.global_position, 0.6 + 0.4 * strength)
	sfx.play_event("wood_leaves", van.global_position, 0.5 + 0.5 * strength)
	# Toque de madeira que sobe a cada árvore da sequência; a cada quinta, uma mola.
	sfx.play_event("tree_toc", van.global_position, 0.65, STEPS[mini(tree_combo - 1, STEPS.size() - 1)])
	if tree_combo % 5 == 0:
		sfx.play_event("boing", van.global_position, 0.85)


func prop_hit(instance_id: int, category: String, approach_speed: float) -> void:
	var prop := instance_from_id(instance_id) as Node3D
	if prop == null or sfx == null:
		return
	counts.prop += 1
	sfx.play_impact(category, prop.global_position, 0.4 + 0.6 * smoothstep(3.0, 18.0, approach_speed))
	if category == "barrel":
		_barrel_prop = prop
		_barrel_time = 3.0


func water_impact(_impact_speed: float, strength: float, van: Node3D) -> void:
	if sfx == null:
		return
	counts.splash += 1
	if strength > 0.35:
		sfx.play_event("splash_big", van.global_position, strength)
	else:
		sfx.play_event("splash_small", van.global_position, 0.5 + strength)


# O barril atingido continua rolando: o som o acompanha enquanto ele se move.
func _update_barrel(delta: float) -> void:
	if _barrel_prop == null:
		return
	_barrel_time -= delta
	var body := _barrel_prop as RigidBody3D
	var speed: float = body.linear_velocity.length() if is_instance_valid(body) else 0.0
	if _barrel_time <= 0.0 or speed < 0.4:
		_barrel.stop()
		_barrel_prop = null
		return
	_barrel.global_position = body.global_position
	_barrel.volume_db = -14.0 + linear_to_db(clampf(speed / 7.0, 0.05, 1.0)) * 0.7 + minf(_barrel_time - 1.0, 0.0) * 12.0
	_barrel.pitch_scale = clampf(0.75 + speed / 16.0, 0.7, 1.4)
	if not _barrel.playing:
		_barrel.play()
