extends Control
## Créditos do encerramento (WP-12E.2): sobem soltos sobre o fundo, na coluna da direita, surgindo e
## sumindo nas bordas, e param no agradecimento. As atribuições são as mesmas da página Créditos do menu.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const Livery = preload("res://scripts/ui/livery.gd")
const MenuPage = preload("res://scripts/ui/menu_page.gd")
const STUDIO_LOGO: Texture2D = preload("res://assets/ui/brand/low_gear_games.png")

const WIDTH: float = 470.0
const SPEED: float = 46.0
## Altura em que o texto surge e some.
const FADE: float = 150.0
## O primeiro quadro já mostra a assinatura, nesta fração da coluna.
const START_AT: float = 0.34
const CLOSING := "Nenhuma van foi permanentemente danificada durante este plantão."
const THANKS := "Obrigado por jogar!"
const FADE_SHADER := "shader_type canvas_item;
uniform float top = 0.0;
uniform float bottom = 1080.0;
uniform float fade = 150.0;
varying float height;
void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}
void fragment() {
	COLOR.a *= smoothstep(top, top + fade, height) * (1.0 - smoothstep(bottom - fade, bottom, height));
}"

## Um só para o processo: cada Shader novo recompilava no primeiro desenho e travava os resultados.
static var _fade_shader: Shader

var running: bool = false
var started: bool = false

## Quem anda é um Node2D: a Godot arredonda Controls ao pixel e a subida andaria aos saltos.
var _mover: Node2D
var _content: VBoxContainer
var _thanks: Label
var _material := ShaderMaterial.new()
var _offset: float = 0.0


func _init() -> void:
	custom_minimum_size.x = WIDTH
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fade_shader == null:
		_fade_shader = Shader.new()
		_fade_shader.code = FADE_SHADER
	_material.shader = _fade_shader
	_material.set_shader_parameter("fade", FADE)
	_mover = Node2D.new()
	_mover.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_mover)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 6)
	_content.custom_minimum_size.x = WIDTH
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mover.add_child(_content)
	_build()
	set_process(false)


## Do começo.
func start() -> void:
	started = true
	running = true
	_offset = _height() * START_AT
	_mover.modulate.a = 0.0
	_mover.show()
	_place()
	set_process(true)


## Parado e opaco no começo: o preparo desenha a coluna uma vez, atrás do painel.
func preview(height: float) -> void:
	size = Vector2(WIDTH, height)
	start()
	set_process(false)
	_mover.modulate.a = 1.0


## Vai direto ao agradecimento.
func finish() -> void:
	started = true
	_mover.show()
	_mover.modulate.a = 1.0
	_offset = _end_offset()
	_place()
	running = false
	set_process(false)


func clear() -> void:
	_mover.hide()
	started = false
	running = false
	set_process(false)


func get_all_text() -> String:
	var lines: PackedStringArray = []
	for node: Node in _content.get_children():
		if node is Label:
			lines.append(node.text)
	return "\n".join(lines)


func _process(delta: float) -> void:
	_mover.modulate.a = minf(1.0, _mover.modulate.a + delta / 1.2)
	_offset = maxf(_offset - SPEED * delta, _end_offset())
	_place()
	if is_equal_approx(_offset, _end_offset()) and _mover.modulate.a >= 1.0:
		running = false
		set_process(false)


func _height() -> float:
	return size.y if size.y > 0.0 else 1000.0


func _place() -> void:
	_mover.position = Vector2(0.0, _offset)
	_material.set_shader_parameter("top", global_position.y)
	_material.set_shader_parameter("bottom", global_position.y + _height())


# Para com o agradecimento no meio da coluna.
func _end_offset() -> float:
	return _height() * 0.55 - (_thanks.position.y + _thanks.size.y * 0.5)


func _build() -> void:
	var logo := TextureRect.new()
	logo.texture = STUDIO_LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 150.0
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_add(logo)
	_line("LOW GEAR GAMES", 24, ArcadeUi.AMBER, ArcadeUi.STRONG)
	_gap(10.0)
	_line("Van 4x4", 66, ArcadeUi.CREAM, ArcadeUi.DISPLAY)
	_stripes()
	_gap(52.0)
	_heading("Desenvolvimento")
	_line("Luciano Ludwig Heling", 36, ArcadeUi.CREAM, ArcadeUi.STRONG)
	_line("Game Design · Programação · Modelagem", 22, ArcadeUi.CREAM_DIM)
	_gap(52.0)
	_line("Universidade Federal de Pelotas — UFPel", 22, ArcadeUi.CREAM, ArcadeUi.STRONG)
	_line("Ciência da Computação", 22, ArcadeUi.CREAM_DIM)
	_line("Jogos Digitais", 22, ArcadeUi.CREAM_DIM)
	_gap(52.0)
	_line("Desenvolvido com Godot Engine", 24, ArcadeUi.CREAM, ArcadeUi.STRONG)
	_gap(76.0)
	var version: Dictionary = Engine.get_version_info()
	var godot_version := "%d.%d.%d" % [version.major, version.minor, version.patch]
	# A primeira seção da página do menu é o estúdio, já apresentado acima.
	for section: Dictionary in MenuPage.CREDITS.slice(1):
		_heading(section.title)
		for text: String in section.lines:
			# O nome da licença não se parte no fim da linha.
			_line(text.format({"godot": godot_version}).replace("SIL OFL 1.1", "SIL OFL 1.1"), 20, ArcadeUi.CREAM_DIM)
			_gap(6.0)
		_gap(46.0)
	_gap(70.0)
	_stripes()
	_gap(30.0)
	_line(CLOSING, 30, ArcadeUi.CREAM, ArcadeUi.STRONG)
	_gap(60.0)
	_thanks = _line(THANKS, 44, ArcadeUi.AMBER_LIGHT, ArcadeUi.DISPLAY)


func _add(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.material = _material
	_content.add_child(node)


# Cabeçalho de seção: um traço curto âmbar e o nome em maiúsculas.
func _heading(text: String) -> void:
	var rule := ColorRect.new()
	rule.color = ArcadeUi.AMBER
	rule.custom_minimum_size = Vector2(46.0, 3.0)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_add(rule)
	_gap(4.0)
	_line(text.to_upper(), 20, ArcadeUi.AMBER, ArcadeUi.STRONG)
	_gap(6.0)


# A pintura da LG-01, pequena e centrada, abre e fecha os créditos.
func _stripes() -> void:
	var stripes: Control = Livery.create(190.0, 15.0)
	stripes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_add(stripes)


func _line(text: String, font_size: int, color: Color, font: Font = null) -> Label:
	var label := ArcadeUi.make_label(text, font_size, color, font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH
	_add(label)
	return label


func _gap(height: float) -> void:
	var space := Control.new()
	space.custom_minimum_size.y = height
	_add(space)
