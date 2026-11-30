extends Control
## A tela de preparo: fundo quase preto, uma frase de oficina e a roda girando no canto.
## Sem barra nem porcentagem: a frase muda quando uma etapa real do carregamento termina.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const WheelIcon = preload("res://scripts/ui/wheel_icon.gd")
const Prewarm = preload("res://scripts/ui/ui_prewarm.gd")

const BACKGROUND := Color("0b0908")
const STEPS: int = 3
const PHRASES: Array[String] = [
	"Desamassando a lataria…",
	"Enchendo o tanque…",
	"Calibrando os pneus…",
	"Conferindo o óleo…",
	"Apertando os parafusos…",
	"Procurando a chave 13…",
	"Regulando o carburador…",
	"Lubrificando as engrenagens…",
	"Arrumando o retrovisor…",
	"Amarrando as ferramentas…",
	"Limpando o para-brisa…",
	"Aquecendo o V8…",
	"Conferindo o estepe…",
	"Testando a buzina…",
	"Dando um jeito na suspensão…",
	"Ignorando aquele barulho estranho…",
	"Fechando a caixa de ferramentas…",
	"Preparando a velha companheira…",
	"Trocando a fita do toca-fitas…",
	"Passando arame no para-choque…",
	"Convencendo o motor de arranque…",
	"Tirando o barro do paralama…",
	"Remendando o escapamento…",
	"Procurando a tampa do radiador…",
	"Batendo no painel até a luz apagar…",
	"Soprando os fusíveis…",
	"Empurrando só um pouquinho…",
	"Contando os parafusos que sobraram…",
	"Prendendo o rack com mais uma cinta…",
	"Engraxando a porta que range…",
	"Girando a chave com carinho…",
	"Prometendo revisar semana que vem…",
]

## Frases sorteadas para este carregamento, uma por etapa.
var phrases: Array[String] = []

var _label: Label
var _step: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ArcadeUi.build_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var deck: Array[String] = PHRASES.duplicate()
	deck.shuffle()
	phrases = deck.slice(0, STEPS)
	# Desenhado primeiro: o fundo opaco cobre as letras do aquecimento.
	var prewarm := Prewarm.new()
	add_child(prewarm)
	RenderingServer.frame_post_draw.connect(prewarm.queue_free, CONNECT_ONE_SHOT)
	var background := ColorRect.new()
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var corner := HBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -84.0
	corner.offset_bottom = -68.0
	corner.offset_left = corner.offset_right
	corner.offset_top = corner.offset_bottom
	corner.add_theme_constant_override("separation", 34)
	add_child(corner)
	_label = ArcadeUi.make_label("", 30, ArcadeUi.CREAM)
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	corner.add_child(_label)
	corner.add_child(WheelIcon.create(96.0))
	step(0)


## Avança para a frase da etapa (0 a 2); etapas anteriores não voltam.
func step(index: int) -> void:
	var next: int = clampi(index, 0, STEPS - 1)
	if next <= _step:
		return
	_step = next
	_label.text = phrases[_step]


func get_step() -> int:
	return _step
