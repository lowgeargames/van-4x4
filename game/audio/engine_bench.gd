extends Control
## Bancada de áudio da van (F6): os mesmos comandos alimentam o motor novo ou o anterior, para
## comparar de ouvido e calibrar. Nada do jogo é usado: a "van" daqui é só um punhado de valores.
## W acelera, S freia/ré, ESPAÇO voo, T turbo, M lama, U subida, TAB troca o motor, 1 teste automático.

const Engine8 = preload("res://audio/v8_engine.gd")
const Turbo = preload("res://audio/van_turbo_audio.gd")
const Surface = preload("res://audio/van_surface_audio.gd")
const VanState = preload("res://audio/van_state.gd")
const OldEngine = preload("res://audio/van_engine_audio.tscn")

## Valores que o motor anterior lê de um veículo.
class FakeVan:
	extends Node3D
	var linear_velocity := Vector3.ZERO
	var max_speed: float = 26.4
	var turbo_active: bool = false
	var ground_contacts: int = 4
	var player_input_enabled: bool = true
	var in_mud: bool = false
	var in_water: bool = false
	var throttle_input: float = 0.0

## Teste automático: [segundos, acelerador, voo, turbo, lama, subida].
const SCRIPT_STEPS: Array = [
	[3.0, 0.0, false, false, false, false], [8.0, 1.0, false, false, false, false], [3.0, 0.0, false, false, false, false],
	[3.0, 1.0, false, true, false, false], [2.0, 1.0, true, false, false, false], [4.0, 1.0, false, false, false, true],
	[4.0, 1.0, false, false, true, false], [4.0, -1.0, false, false, false, false],
]

var _state := VanState.new()
var _engine: Engine8
var _turbo: Turbo
var _surfaces: Surface
var _old: Node3D
var _van := FakeVan.new()
var _label: Label
var _use_old: bool = false
var _speed: float = 0.0
var _auto: float = -1.0
var _toggles: Dictionary = {KEY_SPACE: false, KEY_T: false, KEY_M: false, KEY_U: false}


func _ready() -> void:
	_engine = Engine8.new()
	add_child(_engine)
	_turbo = Turbo.new()
	add_child(_turbo)
	_surfaces = Surface.new()
	add_child(_surfaces)
	add_child(_van)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2, 6)
	add_child(camera)
	_old = OldEngine.instantiate()
	add_child(_old)
	_old.set_vehicle(_van)
	_old.engine_enabled = false
	var column := VBoxContainer.new()
	column.position = Vector2(60, 40)
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 28)
	column.add_child(_label)
	for row: Array in [["volume_db", -24.0, 0.0], ["unload_db", 0.0, 12.0], ["launch_rpm", 1200.0, 3800.0], ["climb_rpm", 0.0, 2200.0],
			["rise_rate", 2.0, 20.0], ["fall_rate", 1.0, 12.0], ["air_rpm", 2500.0, 5200.0]]:
		_add_slider(column, row[0], row[1], row[2])


func _add_slider(parent: Control, property: String, from: float, to: float) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var title := Label.new()
	title.custom_minimum_size.x = 320.0
	line.add_child(title)
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = 0.1 if to - from < 50.0 else 10.0
	slider.value = _engine.get(property)
	slider.custom_minimum_size = Vector2(520, 28)
	slider.focus_mode = Control.FOCUS_NONE
	line.add_child(slider)
	var show_value := func(value: float) -> void:
		_engine.set(property, value)
		title.text = "%s = %.1f" % [property, value]
	slider.value_changed.connect(show_value)
	show_value.call(slider.value)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	var key: int = (event as InputEventKey).physical_keycode
	if key in _toggles:
		_toggles[key] = not _toggles[key]
	elif key == KEY_TAB:
		_use_old = not _use_old
	elif key == KEY_1:
		_auto = 0.0 if _auto < 0.0 else -1.0
		_speed = 0.0


func _physics_process(delta: float) -> void:
	var throttle: float = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	var air: bool = _toggles[KEY_SPACE]
	var turbo: bool = _toggles[KEY_T]
	var mud: bool = _toggles[KEY_M]
	var hill: bool = _toggles[KEY_U]
	if _auto >= 0.0:
		_auto += delta
		var left: float = _auto
		var found: bool = false
		for step: Array in SCRIPT_STEPS:
			if left < step[0]:
				throttle = step[1]
				air = step[2]
				turbo = step[3]
				mud = step[4]
				hill = step[5]
				found = true
				break
			left -= step[0]
		if not found:
			_auto = -1.0
	# Física de brinquedo, com o ritmo da van real.
	var top: float = (8.0 if throttle < 0.0 else (6.0 if mud else (14.0 if hill else (38.0 if turbo else 26.4))))
	if not air:
		var goal: float = top * throttle
		var rate: float = 9.0 if absf(goal) > absf(_speed) else (12.0 if throttle * _speed < 0.0 else 3.0)
		_speed = move_toward(_speed, goal, rate * delta * (1.0 - 0.6 * smoothstep(0.5, 1.0, absf(_speed) / top)))
	_state.speed = absf(_speed)
	_state.forward_speed = _speed
	_state.velocity = Vector3(0, 0, -_speed)
	_state.throttle = throttle
	_state.turbo = turbo and throttle > 0.0 and not air
	_state.air_time = _state.air_time + delta if air else 0.0
	_state.free_time = _state.air_time
	_state.slope = 0.35 if hill else 0.0
	_state.ground_share.fill(0.0)
	if not air:
		_state.ground_share[VanState.Ground.MUD if mud else VanState.Ground.DIRT] = 1.0
	_van.linear_velocity = _state.velocity
	_van.throttle_input = throttle
	_van.turbo_active = _state.turbo
	_van.ground_contacts = 0 if air else 4
	_van.in_mud = mud
	_old.engine_enabled = _use_old
	_engine.step(_state, delta, 0.0 if _use_old else 1.0)
	_turbo.step(_state, delta, 0.0 if _use_old else 1.0)
	_surfaces.step(_state, _van, delta, 0.0 if _use_old else 1.0)
	_label.text = "BANCADA DE ÁUDIO · motor %s (TAB)%s\n%.0f km/h · acelerador %+.0f · %.0f rpm · marcha %s · carga %.2f\nW/S  ·  ESPAÇO voo: %s  ·  T turbo: %s  ·  M lama: %s  ·  U subida: %s  ·  1 teste automático" % [
		"ANTERIOR" if _use_old else "NOVO", "  ·  TESTE AUTOMÁTICO" if _auto >= 0.0 else "", absf(_speed) * 3.6, throttle, _engine.rpm,
		"R" if _engine.gear < 0 else str(_engine.gear + 1), _engine.engine_load, "sim" if air else "não", "sim" if turbo else "não",
		"sim" if mud else "não", "sim" if hill else "não"]
