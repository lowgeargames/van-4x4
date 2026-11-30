extends Control
## Menu principal da Demo v0.1: Jogar, Controles, Créditos e Sair.
## A interface é montada aqui para reaproveitar o tema de arcade_ui.gd.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuBackdrop = preload("res://scripts/menu_backdrop.gd")
const AudioSettings = preload("res://scripts/audio_settings.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const UiAudio = preload("res://audio/ui_audio.gd")

## Entrada principal: o plantão de abastecimento na Serra.
const SHIFT_SCENE := "res://scenes/serra_plantao.tscn"
const EXPLORATION_SCENE := "res://scenes/serra_exploration.tscn"
## Circuito de quatro serviços, mantido como referência até os serviços chegarem à Serra.
const GAME_SESSION_SCENE := "res://scenes/game_session.tscn"
const VERSION_TEXT := "DEMO v0.1"

## Linhas da tela de controles: [ação, teclado, controle Xbox].
## Cada linha corresponde a uma ação real do Input Map (project.godot).
const CONTROLS: Array = [
	["ACELERAR", "W", "RT"],
	["FREAR / RÉ", "S", "LT"],
	["DIREÇÃO", "A / D", "Analógico esquerdo"],
	["FREIO DE MÃO", "ESPAÇO", "B"],
	["TURBO", "SHIFT", "A"],
	["REPARAR (SEGURAR)", "E", "X"],
	["RESETAR VAN", "R", "Y"],
	["PAUSAR", "ESC", "START"],
]

## Seções dos créditos. Só entram atribuições verificáveis em arquivos do repositório.
## Atribuições de áudio: texto de game/audio/CREDITS.md (a CC BY 3.0 é obrigatória).
const CREDITS: Array = [
	{
		"title": "DESENVOLVIMENTO",
		"lines": ["Low Gear Games", "Projeto acadêmico, UFPel"],
	},
	{
		"title": "TECNOLOGIA",
		"lines": ["Godot Engine {godot}", "Jolt Physics"],
	},
	{
		"title": "ARTE",
		"lines": [
			"Stylized Nature MegaKit [Standard], por Quaternius (CC0 1.0)",
			"Fonte Barlow Condensed Bold, © 2017 The Barlow Project Authors (SIL OFL 1.1)",
			"Textura de detalhe do terreno gerada por IA (imagegen)",
		],
	},
	{
		"title": "ÁUDIO · MOTOR V8",
		"lines": [
			"\"Acceleration sounds of Ford V8 5 Liter engine\", por noiseloop (freesound.org/people/noiseloop/sounds/455926), licença CC BY 3.0 (creativecommons.org/licenses/by/3.0). Modificado para o Van 4x4: trecho recortado, altura normalizada, filtrado, equalizado, em loop e convertido para mono; altura e volume também variam em tempo real no jogo.",
			"\"Ford Mustang Engine (1985)\", por lmbubec (publicado como CC0 no Freesound). A cópia usada foi obtida no Pixabay. Modificado: trecho recortado, em loop, filtrado e nivelado.",
			"\"Muscle Car Revving\", por FlaxGod (freesound.org/people/FlaxGod/sounds/653226), CC0. Modificado: trecho recortado, equalizado e nivelado.",
			"As gravações de Mustang 1985 e Ford V8 também servem de matéria-prima ao motor atual, recortadas explosão a explosão e misturadas a síntese própria.",
		],
	},
	{
		"title": "ÁUDIO · EFEITOS E AMBIENTE",
		"lines": [
			"\"Swimming pool splash.wav\", por mlteenie (freesound.org/s/656434), licença CC BY 4.0 (creativecommons.org/licenses/by/4.0). Modificado: recortado, com altura alterada e misturado a sons sintetizados.",
			"Freesound, CC0: Kinoton (campo), hargissssound (pássaros), magnuswaker (batida), Johnnyfarmer e Rickplayer (metal), Mateusz_Chenc (barril), el_boss (árvore), DeltaCode (caixas) e boynet (recompensa e moedas).",
			"Pixabay Content License, misturados no som do turbo: Alex_Jauk (lança-chamas), strexet (nitro) e Mozfoo (foguete).",
			"Demais efeitos, motor, interface e plantão: síntese própria do projeto.",
		],
	},
]

var _menu_root: MarginContainer
var _menu_column: VBoxContainer
var _panel: PanelContainer
var _panel_body: VBoxContainer
var _panel_back: Button
var _play_button: Button
var _controls_button: Button
var _credits_button: Button
var _audio_button: Button
var _panel_focus: Control
var _opener: Button
var _starting: bool = false
var _opening_label: Label


func _ready() -> void:
	# Garante um menu sempre ativo, venha ele de uma pausa ou de um fim de sessão.
	get_tree().paused = false
	AudioSettings.load_and_apply()
	theme = ArcadeUi.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ambience()
	_build_backdrop()
	_build_menu()
	_build_panel()
	_play_button.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _panel.visible:
		_close_panel()
		_cancel_sound()
		get_viewport().set_input_as_handled()


func _cancel_sound() -> void:
	var sounds: Node = UiAudio.get_instance()
	if sounds != null:
		sounds.cancel()


# Fim de tarde na serra atrás do menu: o mesmo campo e pássaros do jogo, bem baixos.
func _build_ambience() -> void:
	for pair: Array in [["ambience/countryside.wav", -12.0], ["ambience/birds.wav", -17.0]]:
		var player: AudioStreamPlayer = AudioKit.player(self, AudioKit.loop(pair[0]), &"Ambient")
		player.volume_db = pair[1]
		player.play(randf() * player.stream.get_length())


func _build_backdrop() -> void:
	var backdrop := MenuBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)


func _build_menu() -> void:
	var margin := MarginContainer.new()
	_menu_root = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	_menu_column = VBoxContainer.new()
	# Os botões ficam na largura pedida e deixam a ilustração visível à direita.
	_menu_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_menu_column.add_theme_constant_override("separation", 14)
	margin.add_child(_menu_column)

	_menu_column.add_child(ArcadeUi.make_label("LOW GEAR GAMES", 34, ArcadeUi.YELLOW))
	_menu_column.add_child(ArcadeUi.make_label("VAN 4x4", 160, ArcadeUi.IVORY))
	_menu_column.add_child(ArcadeUi.make_label("OFICINA ARCADE · SERVIÇO 24/7", 34, ArcadeUi.MUTED))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 20.0)
	_menu_column.add_child(spacer)

	_play_button = ArcadeUi.make_button("PLANTÃO DA SERRA", true, 520.0)
	_play_button.pressed.connect(_start.bind(SHIFT_SCENE))
	_menu_column.add_child(_play_button)
	var explore_button := ArcadeUi.make_button("EXPLORAR A SERRA", false, 520.0)
	explore_button.pressed.connect(_start.bind(EXPLORATION_SCENE))
	_menu_column.add_child(explore_button)
	var prototype_button := ArcadeUi.make_button("PROTÓTIPO DE SERVIÇOS", false, 520.0)
	prototype_button.pressed.connect(_start.bind(GAME_SESSION_SCENE))
	_menu_column.add_child(prototype_button)
	_controls_button = ArcadeUi.make_button("CONTROLES")
	_controls_button.pressed.connect(_open_panel.bind(_controls_button, "CONTROLES", _fill_controls))
	_menu_column.add_child(_controls_button)
	_audio_button = ArcadeUi.make_button("ÁUDIO")
	_audio_button.pressed.connect(_open_panel.bind(_audio_button, "ÁUDIO", _fill_audio))
	_menu_column.add_child(_audio_button)
	_credits_button = ArcadeUi.make_button("CRÉDITOS")
	_credits_button.pressed.connect(_open_panel.bind(_credits_button, "CRÉDITOS", _fill_credits))
	_menu_column.add_child(_credits_button)
	var quit_button := ArcadeUi.make_button("SAIR")
	quit_button.pressed.connect(_on_quit_pressed)
	_menu_column.add_child(quit_button)

	_opening_label = ArcadeUi.make_label("ABRINDO...", 34, ArcadeUi.ORANGE)
	_opening_label.visible = false
	_menu_column.add_child(_opening_label)

	var version := ArcadeUi.make_label(VERSION_TEXT, 28, ArcadeUi.MUTED)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_left = -240.0
	version.offset_top = -90.0
	version.offset_right = -60.0
	version.offset_bottom = -50.0
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(version)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 90.0
	_panel.offset_top = 70.0
	_panel.offset_right = -740.0
	_panel.offset_bottom = -90.0
	add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	_panel.add_child(margin)
	_panel_body = VBoxContainer.new()
	_panel_body.add_theme_constant_override("separation", 12)
	margin.add_child(_panel_body)


func _open_panel(opener: Button, title: String, fill: Callable) -> void:
	_opener = opener
	for child in _panel_body.get_children():
		_panel_body.remove_child(child)
		child.queue_free()
	_panel_body.add_child(ArcadeUi.make_label(title, 64, ArcadeUi.YELLOW))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel_body.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	var first_control: Variant = fill.call(content)
	_panel_back = ArcadeUi.make_button("VOLTAR")
	_panel_back.pressed.connect(_close_panel)
	_panel_body.add_child(_panel_back)
	_menu_root.visible = false
	_panel.visible = true
	_panel_focus = first_control if first_control is Control else _panel_back
	_panel_focus.grab_focus.call_deferred()


func _close_panel() -> void:
	if _opener == _audio_button:
		AudioSettings.save()
	_panel.visible = false
	_menu_root.visible = true
	if is_instance_valid(_opener):
		_opener.grab_focus.call_deferred()


func _fill_controls(content: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 36)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for header in ["AÇÃO", "TECLADO", "CONTROLE XBOX"]:
		grid.add_child(ArcadeUi.make_label(header, 26, ArcadeUi.MUTED))
	for row in CONTROLS:
		grid.add_child(ArcadeUi.make_label(row[0], 32))
		grid.add_child(ArcadeUi.make_label(row[1], 32, ArcadeUi.YELLOW))
		grid.add_child(ArcadeUi.make_label(row[2], 32, ArcadeUi.MINT))


func _fill_audio(content: VBoxContainer) -> Control:
	return AudioSettings.add_volume_rows(content)


func _fill_credits(content: VBoxContainer) -> void:
	var version: Dictionary = Engine.get_version_info()
	var godot_version := "%d.%d.%d" % [version.major, version.minor, version.patch]
	for section in CREDITS:
		content.add_child(ArcadeUi.make_label(section.title, 28, ArcadeUi.ORANGE))
		for line in section.lines:
			var label := ArcadeUi.make_label(String(line).format({"godot": godot_version}), 30)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = 600.0
			content.add_child(label)


func _start(scene_path: String) -> void:
	if _starting:
		return
	_starting = true
	# A Serra leva um instante para montar: o botão confirma o clique antes do quadro parado.
	_opening_label.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("MainMenu: não foi possível abrir %s: %s" % [scene_path, error_string(error)])
		_opening_label.visible = false
		_starting = false


func _on_quit_pressed() -> void:
	UiAudio.quit_game(get_tree())
