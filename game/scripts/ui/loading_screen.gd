extends CanvasLayer
## Troca para uma cena de jogo atrás da tela de preparo. Atravessa a troca (fica sob a raiz) e
## acompanha as etapas reais: recursos e primeiro desenho do mundo, malhas das árvores e partículas.
## Não acrescenta espera: sai assim que o VisualWarmup da cena libera.

const LoadingView = preload("res://scripts/ui/loading_view.gd")
const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"
const FADE_OUT: float = 0.35

static var _current: CanvasLayer
## Verdadeiro quando a cena em curso veio de um reinício (a apresentação encurta).
static var restarted: bool = false
## Instante (ms desde a abertura do jogo) da última troca pedida; 0 sem troca. Medição de carga.
static var requested_msec: int = 0

var _path: String = ""
var _view: Control
var _done: bool = false


static func is_active() -> bool:
	return is_instance_valid(_current) and not _current._done


## Ainda há algo da tela de preparo na frente, mesmo que esteja saindo.
static func is_covering() -> bool:
	return is_instance_valid(_current)


static func change_scene(tree: SceneTree, path: String, again: bool = false) -> void:
	if is_active():
		return
	restarted = again
	requested_msec = Time.get_ticks_msec()
	var loader: CanvasLayer = (load("res://scripts/ui/loading_screen.gd") as GDScript).new()
	loader.name = "LoadingScreen"
	loader._path = path
	_current = loader
	tree.root.add_child(loader)


## Recomeça a cena atual passando pela mesma tela.
static func restart(tree: SceneTree) -> void:
	if tree.current_scene != null:
		change_scene(tree, tree.current_scene.scene_file_path, true)


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = LoadingView.new()
	add_child(_view)
	_run.call_deferred()


func _run() -> void:
	var tree: SceneTree = get_tree()
	# A cena que sai para de receber comandos e de tocar sons.
	if tree.current_scene != null:
		tree.current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	var error: Error = ResourceLoader.load_threaded_request(_path, "PackedScene")
	if error != OK:
		_fail("não foi possível pedir %s: %s" % [_path, error_string(error)])
		return
	while ResourceLoader.load_threaded_get_status(_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	var packed := ResourceLoader.load_threaded_get(_path) as PackedScene
	if packed == null:
		_fail("não foi possível carregar " + _path)
		return
	# Um quadro com a tela desenhada antes da montagem, que ocupa a thread principal.
	await tree.process_frame
	error = tree.change_scene_to_packed(packed)
	if error != OK:
		_fail("não foi possível abrir %s: %s" % [_path, error_string(error)])
		return
	await tree.scene_changed
	var warmup: Node = tree.current_scene.get_node_or_null("VisualWarmup")
	if warmup != null and not warmup.is_prepared:
		warmup.stage_changed.connect(_view.step)
		await warmup.prepared
	_finish()


func _finish() -> void:
	_done = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_property(_view, "modulate:a", 0.0, FADE_OUT)
	tween.tween_callback(queue_free)


func _fail(reason: String) -> void:
	push_error("LoadingScreen: " + reason)
	_done = true
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	queue_free()
