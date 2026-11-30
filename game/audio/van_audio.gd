extends Node
## Todo o som da LG-01 (WP-05): motor V8, turbo, rodagem, vento e pancadas. Só observa a van, uma
## leitura por passo de física, e liga os sinais que a cena já tem. Filho da van; o vínculo é feito
## com set_vehicle(), como no motor anterior, e engine_enabled liga e desliga tudo com fade.

const VanState = preload("res://audio/van_state.gd")
const Engine8 = preload("res://audio/v8_engine.gd")
const Turbo = preload("res://audio/van_turbo_audio.gd")
const Surface = preload("res://audio/van_surface_audio.gd")
const Impacts = preload("res://audio/van_impact_audio.gd")

## Liga o som da van (motor, turbo, rodagem). Desligar apaga com fade.
@export var engine_enabled: bool = false
@export_range(0.5, 12.0) var fade_rate: float = 4.0

var vehicle: RigidBody3D
## 0 mudo a 1 presente.
var presence: float = 0.0
var state := VanState.new()
var engine: Engine8
var turbo: Turbo
var surfaces: Surface
var impacts: Impacts
var sfx: GameplaySfx


func _ready() -> void:
	# Depois do controlador da van e antes do controlador da sessão.
	process_physics_priority = 160
	sfx = GameplaySfx.new()
	sfx.name = "Efeitos"
	add_child(sfx)
	engine = Engine8.new()
	engine.name = "Motor"
	add_child(engine)
	turbo = Turbo.new()
	turbo.name = "Turbo"
	add_child(turbo)
	surfaces = Surface.new()
	surfaces.name = "Rodagem"
	surfaces.sfx = sfx
	add_child(surfaces)
	impacts = Impacts.new()
	impacts.name = "Pancadas"
	impacts.sfx = sfx
	add_child(impacts)
	set_physics_process(vehicle != null)


func set_vehicle(van: Node3D) -> void:
	vehicle = van as RigidBody3D
	state.reset()
	if is_node_ready():
		engine.reset()
		turbo.stop()
		surfaces.stop()
		impacts.stop()
		set_physics_process(vehicle != null)
	if vehicle != null:
		_connect_scene.call_deferred()


# Árvores, objetos soltos e água: ligações com o que existir na cena.
func _connect_scene() -> void:
	if not is_inside_tree() or vehicle == null:
		return
	var scene: Node = vehicle.get_parent()
	for source: Node in scene.find_children("*", "Node3D", true, false):
		if source.has_signal("tree_broken") and not source.tree_broken.is_connected(_on_tree_broken):
			source.tree_broken.connect(_on_tree_broken)
	var tracker: Node = scene.get_node_or_null("PropImpactTracker")
	if tracker != null and not tracker.prop_hit.is_connected(impacts.prop_hit):
		tracker.prop_hit.connect(impacts.prop_hit)
	for splash: Node in get_tree().get_nodes_in_group(&"water_splash"):
		if not splash.splash_triggered.is_connected(_on_splash):
			splash.splash_triggered.connect(_on_splash)


func _on_tree_broken(index: int, impact_speed: float) -> void:
	if presence > 0.2:
		impacts.tree_broken(index, impact_speed, vehicle)


func _on_splash(impact_speed: float, strength: float) -> void:
	if presence > 0.2:
		impacts.water_impact(impact_speed, strength, vehicle)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(vehicle):
		vehicle = null
		set_physics_process(false)
		return
	presence = move_toward(presence, 1.0 if engine_enabled else 0.0, fade_rate * delta)
	state.read(vehicle, delta)
	engine.step(state, delta, presence)
	turbo.step(state, delta, presence)
	surfaces.step(state, vehicle, delta, presence)
	impacts.step(state, vehicle, delta, presence)


## Valores para a bancada e os testes; não altera nada.
func get_debug_state() -> Dictionary:
	return {
		"has_vehicle": vehicle != null, "presence": presence, "rpm": engine.rpm, "load": engine.engine_load,
		"gear": engine.gear + 1, "turbo": turbo.active, "ground": surfaces.gains.duplicate(),
		"skid": surfaces.skid_gain, "spin": surfaces.spin_gain, "wind": surfaces.wind_gain,
		"impacts": impacts.counts.duplicate(),
	}
