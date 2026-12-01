extends Node
## Sons de interface (WP-05): foco, confirmar, voltar, pausa, retomada, reinício e resultados. Um
## único nó sob a raiz, instalado pelo tema da interface, atravessa as trocas de cena e observa os
## botões que entram na árvore. Nenhuma tela precisa chamar nada.

const Kit = preload("res://audio/audio_kit.gd")

const BACK_TEXTS: Array[String] = ["VOLTAR", "MENU", "MENU PRINCIPAL", "SAIR"]
const RESTART_TEXTS: Array[String] = ["REINICIAR", "REPETIR PLANTÃO", "JOGAR NOVAMENTE"]
## Foco recebido logo depois de abrir uma tela ou de um clique não é navegação.
const QUIET_TIME: float = 0.16
## Intervalo mínimo entre dois sons de navegação: varrer os botões com o mouse ou segurar a seta
## não vira metralhadora.
const NAV_INTERVAL: float = 0.12
## Voltar ao mesmo controle dentro deste tempo (mouse na borda, mouse e depois foco) não repete.
const NAV_SAME: float = 0.6

static var _instance: Node

## Últimos sons tocados, para os testes.
var played: Array[String] = []

var _voices: Dictionary = {}
var _quiet: float = QUIET_TIME
var _paused: bool = false
var _slider_wait: float = 0.0
var _nav_wait: float = 0.0
var _nav_target: int = 0
var _nav_age: float = 0.0


## Cria o nó na primeira chamada; as seguintes não fazem nada.
static func install() -> void:
	if is_instance_valid(_instance):
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or Engine.is_editor_hint():
		return
	_instance = (load("res://audio/ui_audio.gd") as GDScript).new()
	_instance.name = "UiAudio"
	tree.root.add_child.call_deferred(_instance)


static func get_instance() -> Node:
	return _instance if is_instance_valid(_instance) else null


## Para todos os players antes de sair: o motor de áudio solta os sons e nada fica pendurado.
static func silence_all(tree: SceneTree) -> void:
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for node: Node in tree.root.find_children("*", kind, true, false):
			node.call("stop")


## Saída do jogo pelos botões: silencia, espera o motor de áudio e encerra.
static func quit_game(tree: SceneTree) -> void:
	silence_all(tree)
	await tree.create_timer(0.15, true, false, true).timeout
	tree.quit()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key: String in ["focus", "confirm", "back", "pause", "resume", "restart", "results", "slider"]:
		# A navegação nunca se empilha.
		_voices[key] = Kit.player(self, Kit.sound("ui/%s.wav" % key), &"UI", 1 if key in ["focus", "slider"] else 2)
	get_tree().node_added.connect(_watch)
	for node: Node in get_tree().root.find_children("*", "Control", true, false):
		_watch(node)


func play(key: String) -> void:
	# Antes de o nó entrar na árvore (primeiro quadro do jogo) ainda não há vozes.
	if not _voices.has(key):
		return
	played.append(key)
	if played.size() > 32:
		played.pop_front()
	Kit.shot(_voices[key], 0.0)


## Voltar ou cancelar sem botão (ESC ou B fechando um painel).
func cancel() -> void:
	_quiet = QUIET_TIME
	play("back")


func _process(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)
	_slider_wait = maxf(0.0, _slider_wait - delta)
	_nav_wait = maxf(0.0, _nav_wait - delta)
	_nav_age += delta
	if get_tree().paused != _paused:
		_paused = get_tree().paused
		# Reiniciar ou sair já deram o próprio som antes de soltar a pausa.
		if _paused:
			play("pause")
			_quiet = QUIET_TIME
		elif _quiet <= 0.0 or played.is_empty() or not played[-1] in ["restart", "back"]:
			play("resume")


func _watch(node: Node) -> void:
	if node is BaseButton:
		_quiet = QUIET_TIME
		node.focus_entered.connect(_on_focus.bind(node))
		node.mouse_entered.connect(_on_hover.bind(node))
		node.pressed.connect(_on_pressed.bind(node))
	elif node is Slider:
		node.focus_entered.connect(_on_focus.bind(node))
		node.mouse_entered.connect(_on_hover.bind(node))
		node.value_changed.connect(_on_slider)


# Teclado e controle: o foco muda. Clique do mouse também dá foco, mas aí quem soa é a confirmação.
func _on_focus(control: Control) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_navigate(control)


# Mouse: passar por cima. O controle que já tem o foco não soa de novo.
func _on_hover(control: Control) -> void:
	if not control.has_focus():
		_navigate(control)


# Um só caminho para mouse, teclado e controle.
func _navigate(control: Control) -> void:
	if _quiet > 0.0 or (control is BaseButton and (control as BaseButton).disabled):
		return
	var id: int = control.get_instance_id()
	if _nav_wait > 0.0 or (id == _nav_target and _nav_age < NAV_SAME):
		return
	_nav_wait = NAV_INTERVAL
	_nav_target = id
	_nav_age = 0.0
	play("focus")


func _on_pressed(button: BaseButton) -> void:
	# Linhas de opção soam pela troca do valor.
	if button.has_meta(&"quiet_press"):
		return
	# As telas escrevem em caixa baixa; as listas daqui valem para qualquer grafia.
	var text: String = (button as Button).text.to_upper() if button is Button else ""
	_quiet = QUIET_TIME
	if text in RESTART_TEXTS:
		play("restart")
	elif text in BACK_TEXTS:
		play("back")
	elif text != "CONTINUAR":
		play("confirm")


func _on_slider(_value: float) -> void:
	if _slider_wait <= 0.0 and _quiet <= 0.0:
		_slider_wait = 0.07
		play("slider")
