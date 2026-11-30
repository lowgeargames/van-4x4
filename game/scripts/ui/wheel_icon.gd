extends Control
## A roda da LG-01 vista de frente, girando: pneu gordo com garras, roda de aço creme com seis
## furos e calota cromada, como na malha de tools/art/build_van_meshes.gd.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const RUBBER := Color("352c25")
const SIDEWALL := Color("55483d")
const CHROME := Color("d6d1c6")
const HOLE := Color("120e0c")
const LUGS: int = 14
const TURNS_PER_SECOND: float = 0.75
## Um quadro longo do carregamento não faz a roda saltar.
const MAX_STEP: float = 1.0 / 30.0


static func create(diameter: float) -> Control:
	var wheel: Control = (load("res://scripts/ui/wheel_icon.gd") as GDScript).new()
	wheel.custom_minimum_size = Vector2.ONE * diameter
	wheel.size = wheel.custom_minimum_size
	wheel.pivot_offset = wheel.size * 0.5
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return wheel


func _process(delta: float) -> void:
	rotation = fmod(rotation + minf(delta, MAX_STEP) * TAU * TURNS_PER_SECOND, TAU)


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = size.x * 0.46
	for i in LUGS:
		var angle: float = TAU * i / LUGS
		draw_colored_polygon(PackedVector2Array([
			center + Vector2.from_angle(angle - 0.15) * radius * 0.96,
			center + Vector2.from_angle(angle - 0.11) * radius * 1.09,
			center + Vector2.from_angle(angle + 0.11) * radius * 1.09,
			center + Vector2.from_angle(angle + 0.15) * radius * 0.96]), SIDEWALL)
	_disc(center, radius, RUBBER)
	draw_circle(center, radius * 0.82, SIDEWALL, false, radius * 0.05, true)
	_disc(center, radius * 0.6, CHROME)
	_disc(center, radius * 0.52, ArcadeUi.CREAM)
	for i in 6:
		_disc(center + Vector2.from_angle(TAU * i / 6.0) * radius * 0.34, radius * 0.085, HOLE)
	_disc(center, radius * 0.19, CHROME)
	_disc(center, radius * 0.08, ArcadeUi.AMBER)


func _disc(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, color, true, -1.0, true)
