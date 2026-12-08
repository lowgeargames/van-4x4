extends VBoxContainer
## Página secundária (controles, exibição, áudio ou créditos), mostrada no lugar da lista de opções
## no menu principal e na pausa. Montada uma vez; abrir e fechar só alterna a visibilidade.

## O jogador pediu para voltar (pelo botão; ESC e B são tratados pelo dono da tela).
signal back_requested

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuItem = preload("res://scripts/ui/menu_item.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")
const AudioSettings = preload("res://scripts/audio_settings.gd")
const DisplayPanel = preload("res://scripts/ui/display_panel.gd")

const CONTROLS: StringName = &"controles"
const DISPLAY: StringName = &"exibicao"
const AUDIO: StringName = &"audio"
const CREDITS_PAGE: StringName = &"creditos"
const TITLES: Dictionary = {CONTROLS: "Controles", DISPLAY: "Exibição", AUDIO: "Áudio", CREDITS_PAGE: "Créditos"}
## Ordem das páginas no menu principal.
const MENU_ORDER: Array[StringName] = [CONTROLS, DISPLAY, AUDIO, CREDITS_PAGE]
const SCROLL_SPEED: float = 620.0

## Linhas da tela de controles: [o que faz, ação do Input Map]. Só comandos que existem no jogo.
const BINDINGS: Array = [
	["Acelerar", &"accelerate"],
	["Frear e dar ré", &"reverse"],
	["Virar", &"steer"],
	["Girar no ar e desvirar", &"steer"],
	["Freio de mão", &"handbrake"],
	["Turbo", &"turbo"],
	["Cabo, bomba e instalar", &"interact"],
	["Reposicionar a van", &"reset_vehicle"],
	["Pausar", &"pause"],
]

## Só entram atribuições verificáveis em arquivos do repositório.
## Atribuições de áudio: texto de game/audio/CREDITS.md (a CC BY 3.0 é obrigatória).
const CREDITS: Array = [
	{
		"title": "Desenvolvimento",
		"lines": ["Low Gear Games", "Projeto acadêmico, UFPel"],
	},
	{
		"title": "Tecnologia",
		"lines": ["Godot Engine {godot}", "Jolt Physics"],
	},
	{
		"title": "Arte",
		"lines": [
			"Stylized Nature MegaKit [Standard], por Quaternius (CC0 1.0)",
			"Fonte Barlow e Barlow Condensed, © 2017 The Barlow Project Authors (SIL OFL 1.1)",
			"Fonte Shrikhand, © 2015 Jonny Pinhorn (SIL OFL 1.1)",
			"Textura de detalhe do terreno gerada por IA (imagegen)",
		],
	},
	{
		"title": "Áudio: motor V8",
		"lines": [
			"\"Acceleration sounds of Ford V8 5 Liter engine\", por noiseloop (freesound.org/people/noiseloop/sounds/455926), licença CC BY 3.0 (creativecommons.org/licenses/by/3.0). Modificado para o Van 4x4: trecho recortado, altura normalizada, filtrado, equalizado, em loop e convertido para mono; altura e volume também variam em tempo real no jogo.",
			"\"Ford Mustang Engine (1985)\", por lmbubec (publicado como CC0 no Freesound). A cópia usada foi obtida no Pixabay. Modificado: trecho recortado, em loop, filtrado e nivelado.",
			"\"Muscle Car Revving\", por FlaxGod (freesound.org/people/FlaxGod/sounds/653226), CC0. Modificado: trecho recortado, equalizado e nivelado.",
			"As gravações de Mustang 1985 e Ford V8 também servem de matéria-prima ao motor atual, recortadas explosão a explosão e misturadas a síntese própria.",
		],
	},
	{
		"title": "Áudio: efeitos e ambiente",
		"lines": [
			"\"Swimming pool splash.wav\", por mlteenie (freesound.org/s/656434), licença CC BY 4.0 (creativecommons.org/licenses/by/4.0). Modificado: recortado, com altura alterada e misturado a sons sintetizados.",
			"Freesound, CC0: Kinoton (campo), hargissssound (pássaros), magnuswaker (batida), Johnnyfarmer e Rickplayer (metal), Mateusz_Chenc (barril), el_boss (árvore), DeltaCode (caixas) e boynet (recompensa e moedas).",
			"Pixabay Content License, misturados no som do turbo: Alex_Jauk (lança-chamas), strexet (nitro) e Mozfoo (foguete).",
			"Demais efeitos, motor, interface e plantão: síntese própria do projeto.",
		],
	},
	{
		"title": "Música",
		"lines": [
			"\"Take the Lead\", \"Cool Rock\" e \"Sax, Rock, and Roll\", por Kevin MacLeod (incompetech.com), licença CC BY 4.0 (creativecommons.org/licenses/by/4.0).",
			"\"Texas Techno\", \"Dirt Road Traveler\", \"Skinny Leonard\", \"Heading West\", \"Bustin Loose W Lead\" e \"Nickel Rock\", por Jason Shaw (audionautix.com), licença CC BY 4.0 (creativecommons.org/licenses/by/4.0).",
			"\"Playful Saxophone Dance Beats\", de StockTune (stocktune.com): faixa gerada por IA, declarada de domínio público pela fonte.",
			"Arquivos sem alteração; o volume é ajustado durante o jogo.",
		],
	},
]

var kind: StringName = CONTROLS
## Quem recebe o foco ao abrir.
var first_focus: Control
var back_button: Button
## Só na página Exibição.
var display_panel: VBoxContainer

var _scroll: ScrollContainer


static func create(page_kind: StringName) -> VBoxContainer:
	var page: VBoxContainer = (load("res://scripts/ui/menu_page.gd") as GDScript).new()
	page.kind = page_kind
	page._build()
	return page


func _build() -> void:
	add_theme_constant_override("separation", 18)
	add_child(ArcadeUi.make_title(TITLES[kind], 76))
	match kind:
		CONTROLS:
			_build_controls()
		DISPLAY:
			display_panel = DisplayPanel.new()
			add_child(display_panel)
			first_focus = display_panel.first_row()
		AUDIO:
			first_focus = AudioSettings.add_volume_rows(self)
		CREDITS_PAGE:
			_build_credits()
	back_button = MenuItem.create("Voltar", 38)
	back_button.pressed.connect(func() -> void: back_requested.emit())
	add_child(back_button)
	if first_focus == null:
		first_focus = back_button


func _ready() -> void:
	# A engine liga o _process ao entrar na árvore: só os créditos precisam dele.
	set_process(_scroll != null)


func focus_first() -> void:
	if _scroll != null:
		_scroll.scroll_vertical = 0
	if display_panel != null:
		display_panel.refresh()
	first_focus.grab_focus()


# Os créditos rolam com o direcional ou as setas, sem sair do botão Voltar.
func _process(delta: float) -> void:
	if is_visible_in_tree():
		var axis: float = Input.get_axis("ui_up", "ui_down")
		if not is_zero_approx(axis):
			_scroll.scroll_vertical += roundi(axis * SCROLL_SPEED * delta)


func _build_controls() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 44)
	grid.add_theme_constant_override("v_separation", 12)
	add_child(grid)
	for header: String in ["", "Teclado", "Controle Xbox"]:
		grid.add_child(ArcadeUi.make_label(header, 24, ArcadeUi.AMBER, ArcadeUi.STRONG))
	for row: Array in BINDINGS:
		grid.add_child(ArcadeUi.make_label(row[0], 30))
		grid.add_child(KeyChip.for_action(row[1], false))
		grid.add_child(KeyChip.for_action(row[1], true))


func _build_credits() -> void:
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(760.0, 600.0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	_scroll.add_child(content)
	var version: Dictionary = Engine.get_version_info()
	var godot_version := "%d.%d.%d" % [version.major, version.minor, version.patch]
	for section: Dictionary in CREDITS:
		content.add_child(ArcadeUi.make_label(section.title, 28, ArcadeUi.AMBER, ArcadeUi.STRONG))
		for line: String in section.lines:
			var label := ArcadeUi.make_label(line.format({"godot": godot_version}), 24)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = 720.0
			content.add_child(label)
		var gap := Control.new()
		gap.custom_minimum_size.y = 14.0
		content.add_child(gap)
