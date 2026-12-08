extends Control
## Rasteriza, atrás do painel de preparo, as letras que o HUD, a pausa, as façanhas e os
## resultados vão usar: o primeiro texto de cada tamanho não pode travar a condução.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const EndingCredits = preload("res://scripts/ui/ending_credits.gd")
const GLYPHS := "ABCDEFGHIJKLMNOPQRSTUVWXYZÁÂÃÉÊÍÓÔÕÚÇ abcdefghijklmnopqrstuvwxyzáàâãéêíóôõúç 0123456789 .,:;!?-–·…×+%/'\"()"
## Tamanhos usados durante a partida: [fonte, tamanho, contorno]. Os rótulos têm contorno na sombra.
const DISPLAY_SIZES: Array[int] = [40, 52, 56, 64, 76, 88, 92, 112, 118, 132]
const TEXT_SIZES: Array[int] = [22, 24, 28, 30, 32]
const STRONG_SIZES: Array[int] = [20, 22, 24, 26, 28, 30, 32, 34, 36, 40, 42, 58]
const ITEM_SIZES: Array[int] = [38, 42, 58]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Os créditos têm shader próprio, que só seria compilado no relatório final.
	var credits := EndingCredits.new()
	add_child(credits)
	credits.preview(1000.0)


func _draw() -> void:
	for font_size: int in DISPLAY_SIZES:
		_line(ArcadeUi.DISPLAY, font_size, 0)
	for font_size: int in TEXT_SIZES:
		_line(ArcadeUi.TEXT, font_size, 4)
	for font_size: int in STRONG_SIZES:
		_line(ArcadeUi.STRONG, font_size, 4)
	for font_size: int in ITEM_SIZES:
		_line(ArcadeUi.STRONG, font_size, 6)


func _line(font: Font, font_size: int, outline: int) -> void:
	var at := Vector2(0.0, font_size)
	if outline > 0:
		draw_string_outline(font, at, GLYPHS, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color.BLACK)
	draw_string(font, at, GLYPHS, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.BLACK)
