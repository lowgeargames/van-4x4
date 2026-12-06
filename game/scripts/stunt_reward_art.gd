extends Control
## Geometria 2D barata das façanhas: o losango de nota (o mesmo do marcador) e doze riscos de
## celebração.
const ArcadeUi = preload("res://scripts/arcade_ui.gd")

## 0 = nota (losango); 1 = explosão de riscos.
@export var kind: int = 0
## Brilho por trás da nota, para combos de nível alto (0 apagado).
var glow: float = 0.0:
	set(value):
		if not is_equal_approx(glow, value):
			glow = value
			queue_redraw()
var origin := Vector2.ZERO:
	set(value):
		origin = value
		queue_redraw()

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	if kind == 0:
		var center := size * 0.5
		var radius: float = minf(size.x, size.y) * 0.46
		if glow > 0.0:
			ArcadeUi.draw_diamond(self, center, radius * (1.25 + 0.2 * glow), Color(ArcadeUi.AMBER_LIGHT, 0.2 * minf(glow, 1.5)))
			ArcadeUi.draw_diamond(self, center, radius * 1.12, Color(ArcadeUi.AMBER_LIGHT, 0.45 * minf(glow, 1.5)))
		ArcadeUi.draw_diamond(self, center + Vector2(3, 4), radius, ArcadeUi.WINE_DEEP)
		ArcadeUi.draw_diamond(self, center, radius, ArcadeUi.AMBER)
		ArcadeUi.draw_diamond(self, center, radius * 0.4, ArcadeUi.CREAM)
	else:
		for i in 12:
			var direction := Vector2.from_angle(i * TAU / 12.0)
			draw_line(origin + direction * 44.0, origin + direction * (58.0 if i % 2 == 0 else 52.0), ArcadeUi.AMBER if i % 2 == 0 else ArcadeUi.CREAM, 3.0, true)
