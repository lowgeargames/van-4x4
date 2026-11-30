extends Control
## Faixa da pintura da LG-01 (creme, âmbar e vinho), inclinada. Assina os letreiros.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const SLANT: float = 0.55

## Quanto da faixa já foi pintado, de 0 a 1 (para entrar animada).
var reveal: float = 1.0:
	set(value):
		reveal = value
		queue_redraw()


static func create(width: float, height: float = 30.0) -> Control:
	var stripes: Control = (load("res://scripts/ui/livery.gd") as GDScript).new()
	stripes.custom_minimum_size = Vector2(width, height)
	stripes.size = stripes.custom_minimum_size
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripes.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return stripes


func _draw() -> void:
	var y: float = 0.0
	var bands: Array = [[ArcadeUi.CREAM, 0.20, 1.0], [ArcadeUi.AMBER, 0.34, 0.93], [ArcadeUi.WINE, 0.26, 0.86]]
	for band: Array in bands:
		var thickness: float = size.y * band[1]
		var length: float = size.x * band[2] * reveal
		var lean: float = thickness * SLANT
		if length > lean:
			var shift: float = (size.y - y) * SLANT
			draw_colored_polygon(PackedVector2Array([
				Vector2(shift + lean, y), Vector2(shift + length + lean, y),
				Vector2(shift + length, y + thickness), Vector2(shift, y + thickness)]), band[0])
		y += thickness + size.y * 0.1
