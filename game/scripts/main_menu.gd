extends Control
## Menu principal: Jogar, Controles, Exibição, Áudio, Créditos e Sair sobre uma foto da van na Serra,
## tirada na própria Godot por tools/art/build_menu_backdrop.gd (o menu não carrega o mundo).

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuItem = preload("res://scripts/ui/menu_item.gd")
const MenuPage = preload("res://scripts/ui/menu_page.gd")
const Livery = preload("res://scripts/ui/livery.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const AudioSettings = preload("res://scripts/audio_settings.gd")
const DisplaySettings = preload("res://scripts/display_settings.gd")
const AudioKit = preload("res://audio/audio_kit.gd")
const UiAudio = preload("res://audio/ui_audio.gd")
const Music = preload("res://audio/music_director.gd")

const BACKDROP: Texture2D = preload("res://assets/ui/menu/serra_van.webp")
const STUDIO_LOGO: Texture2D = preload("res://assets/ui/brand/low_gear_games.png")
## A experiência da demo; as demais cenas continuam no projeto, fora da interface pública.
const GAME_SCENE := "res://scenes/serra_plantao.tscn"
const VERSION_TEXT := "VERSÃO 1.0"
const MARGIN: float = 132.0
## Onde a van está na foto e onde deve ficar na tela quando há corte, em frações.
const VAN_IN_PHOTO := Vector2(0.72, 0.62)
const VAN_ON_SCREEN: float = 0.68
## Aproximação lenta da foto, em direção à van.
const DRIFT_SCALE: float = 1.05
const DRIFT_TIME: float = 26.0

var _home: Control
var _pages: Dictionary = {}
var _page: Control
var _openers: Dictionary = {}
var _play_button: Button
## Foto e aproximação em Node2D: a Godot arredonda Controls ao pixel, e o zoom lento andava aos saltos.
var _backdrop: Node2D
var _photo: Sprite2D
var _page_shade: Control
var _transition: Tween
var _starting: bool = false


func _ready() -> void:
	# Garante um menu sempre ativo, venha ele de uma pausa ou de um fim de sessão.
	get_tree().paused = false
	DisplaySettings.start(get_tree())
	AudioSettings.load_and_apply()
	Music.menu()
	theme = ArcadeUi.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group(InputDevice.CURSOR_GROUP)
	_build_ambience()
	_build_backdrop()
	_build_home()
	_build_pages()
	_build_signature()
	_fade_in()
	_play_button.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _page != null:
		_close_page()
		var sounds: Node = UiAudio.get_instance()
		if sounds != null:
			sounds.cancel()
		get_viewport().set_input_as_handled()


# Fim de tarde na serra atrás do menu: o mesmo campo e pássaros do jogo, bem baixos.
func _build_ambience() -> void:
	for pair: Array in [["ambience/countryside.wav", -12.0], ["ambience/birds.wav", -17.0]]:
		var player: AudioStreamPlayer = AudioKit.player(self, AudioKit.loop(pair[0]), &"Ambient")
		player.volume_db = pair[1]
		player.play(randf() * player.stream.get_length())


func _build_backdrop() -> void:
	_backdrop = Node2D.new()
	# Movido pelo tween a cada quadro, não pela física: interpolar só atrasaria o passo.
	_backdrop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_backdrop)
	_photo = Sprite2D.new()
	_photo.texture = BACKDROP
	_photo.centered = false
	# O nó de fora fica sobre a van: a aproximação parte dela.
	_photo.offset = -BACKDROP.get_size() * VAN_IN_PHOTO
	# Mipmaps: a foto não cintila reduzida durante a aproximação.
	_photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_backdrop.add_child(_photo)
	resized.connect(_frame_backdrop)
	_frame_backdrop()
	var drift := create_tween().set_loops()
	drift.tween_property(_backdrop, "scale", Vector2.ONE * DRIFT_SCALE, DRIFT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(_backdrop, "scale", Vector2.ONE, DRIFT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# A mata à esquerda escurece um pouco para o letreiro e as opções.
	var shade := ArcadeUi.make_shade(Vector2(0, 0), Vector2(1, 0),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.8), Color(ArcadeUi.GRAPHITE, 0.5), Color(ArcadeUi.GRAPHITE, 0.0)]),
		PackedFloat32Array([0.0, 0.3, 0.62]))
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	# Véu extra enquanto uma página está aberta.
	_page_shade = ArcadeUi.make_shade(Vector2(0, 0), Vector2(1, 0),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.82), Color(ArcadeUi.GRAPHITE, 0.74), Color(ArcadeUi.GRAPHITE, 0.0)]),
		PackedFloat32Array([0.0, 0.52, 0.82]))
	_page_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page_shade.modulate.a = 0.0
	add_child(_page_shade)


# Cobre a tela sem esticar e, quando precisa cortar, corta de modo a manter a van à vista.
func _frame_backdrop() -> void:
	var art: Vector2 = BACKDROP.get_size()
	var fill: float = maxf(size.x / art.x, size.y / art.y)
	var covered: Vector2 = art * fill
	var corner := Vector2(clampf(size.x * VAN_ON_SCREEN - covered.x * VAN_IN_PHOTO.x, size.x - covered.x, 0.0),
		(size.y - covered.y) * 0.5)
	_photo.scale = Vector2.ONE * fill
	_backdrop.position = corner + covered * VAN_IN_PHOTO


func _build_home() -> void:
	_home = Control.new()
	_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_home)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.position = Vector2(MARGIN, 96.0)
	# A faixa sobe até encostar na base do letreiro.
	column.add_theme_constant_override("separation", -22)
	_home.add_child(column)
	var title := HBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", 38)
	title.add_child(ArcadeUi.make_title("Van", 168))
	title.add_child(ArcadeUi.make_title("4x4", 168, ArcadeUi.AMBER))
	column.add_child(title)
	column.add_child(Livery.create(560.0, 34.0))
	var gap := Control.new()
	gap.custom_minimum_size.y = 112.0
	column.add_child(gap)
	var list := VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 8)
	column.add_child(list)
	_play_button = _add_item(list, "Jogar", 68)
	_play_button.pressed.connect(_start)
	for kind: StringName in MenuPage.MENU_ORDER:
		var item: Button = _add_item(list, MenuPage.TITLES[kind])
		item.pressed.connect(_open_page.bind(kind))
		_openers[kind] = item
	_add_item(list, "Sair").pressed.connect(_on_quit_pressed)


func _add_item(list: Control, label: String, font_size: int = 44) -> Button:
	var item: Button = MenuItem.create(label, font_size)
	list.add_child(item)
	return item


func _build_pages() -> void:
	for kind: StringName in MenuPage.MENU_ORDER:
		var page: VBoxContainer = MenuPage.create(kind)
		page.position = Vector2(MARGIN, 110.0)
		page.visible = false
		page.back_requested.connect(_close_page)
		add_child(page)
		_pages[kind] = page


# Assinatura do estúdio e versão, discretas nos cantos de baixo.
func _build_signature() -> void:
	var logo := TextureRect.new()
	logo.texture = STUDIO_LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.modulate.a = 0.9
	logo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	logo.offset_left = -214.0
	logo.offset_top = -174.0
	logo.offset_right = -48.0
	logo.offset_bottom = -46.0
	add_child(logo)
	var version := ArcadeUi.make_label(VERSION_TEXT, 22, Color(ArcadeUi.CREAM, 0.75))
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left = MARGIN + 4.0
	version.offset_top = -58.0
	version.offset_right = MARGIN + 240.0
	version.offset_bottom = -26.0
	add_child(version)


func _fade_in() -> void:
	var cover := ColorRect.new()
	cover.color = ArcadeUi.GRAPHITE
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	var tween := create_tween()
	tween.tween_property(cover, "color:a", 0.0, 0.5)
	tween.tween_callback(cover.queue_free)


func _open_page(kind: StringName) -> void:
	_page = _pages[kind]
	_home.visible = false
	_page.visible = true
	_slide_in(_page, 1.0)
	_page.focus_first.call_deferred()


func _close_page() -> void:
	var kind: StringName = _page.kind
	if kind == MenuPage.AUDIO:
		AudioSettings.save()
	_page.visible = false
	_page = null
	_home.visible = true
	_slide_in(_home, 0.0)
	_openers[kind].grab_focus.call_deferred()


func _slide_in(target: Control, shade: float) -> void:
	if _transition != null and _transition.is_valid():
		_transition.kill()
	var rest: float = 0.0 if target == _home else MARGIN
	target.modulate.a = 0.0
	target.position.x = rest - 28.0
	_transition = create_tween().set_parallel(true)
	_transition.tween_property(target, "modulate:a", 1.0, 0.18)
	_transition.tween_property(target, "position:x", rest, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_transition.tween_property(_page_shade, "modulate:a", shade, 0.24)


func _start() -> void:
	if _starting:
		return
	_starting = true
	LoadingScreen.change_scene(get_tree(), GAME_SCENE)


func _on_quit_pressed() -> void:
	UiAudio.quit_game(get_tree())
