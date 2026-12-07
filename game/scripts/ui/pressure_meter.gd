extends Control
## Leitura complementar da pressurização (WP-12D), na borda direita: a faixa de pressão com as três
## zonas, o ponteiro e quanto falta estabilizar. Repete o manômetro do mundo; não o substitui.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const Pump = preload("res://scripts/pump_challenge.gd")
const Parts = preload("res://scripts/mission_parts.gd")

const BAR := Vector2(38.0, 300.0)
const PANEL := Vector2(176.0, 438.0)

var pump: Pump


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	offset_left = -PANEL.x - 36.0
	offset_right = -36.0
	offset_top = -PANEL.y * 0.5
	offset_bottom = PANEL.y * 0.5


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, PANEL), ArcadeUi.INK)
	_text("PRESSÃO", 34.0, 26, ArcadeUi.CREAM)
	var corner := Vector2(34.0, 52.0)
	# Zonas, de baixo para cima: pouca, certa e demais.
	for zone: Array in [[0.0, Pump.BAND.x, Parts.WATER_LIGHT], [Pump.BAND.x, Pump.BAND.y, Parts.READY], [Pump.BAND.y, 1.0, Parts.FAULT]]:
		var green: bool = is_equal_approx(zone[0], Pump.BAND.x)
		var color: Color = zone[2]
		draw_rect(Rect2(corner.x, corner.y + BAR.y * (1.0 - zone[1]), BAR.x, BAR.y * (zone[1] - zone[0])),
			color if green else color.darkened(0.45))
	var level: float = corner.y + BAR.y * (1.0 - clampf(pump.pressure, 0.0, 1.0))
	draw_rect(Rect2(corner.x - 8.0, level - 3.0, BAR.x + 16.0, 6.0), ArcadeUi.CREAM)
	var word: String = "BOA" if pump.is_in_band() else ("ALTA" if pump.pressure > Pump.BAND.y else "BAIXA")
	var tone: Color = Parts.READY if pump.is_in_band() else (Parts.FAULT if pump.pressure > Pump.BAND.y else Parts.WATER_LIGHT)
	draw_string(ArcadeUi.STRONG, Vector2(corner.x + BAR.x + 18.0, level + 9.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 26, tone)
	# Estabilização: enche com a pressão na faixa.
	_text("ESTABILIDADE", 386.0, 21, ArcadeUi.CREAM_DIM)
	var track := Rect2(18.0, 400.0, PANEL.x - 36.0, 18.0)
	draw_rect(track, ArcadeUi.GRAPHITE)
	draw_rect(Rect2(track.position, Vector2(track.size.x * pump.progress, track.size.y)), Parts.READY)


func _text(text: String, baseline: float, font_size: int, color: Color) -> void:
	draw_string(ArcadeUi.STRONG, Vector2(0.0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, PANEL.x, font_size, color)
