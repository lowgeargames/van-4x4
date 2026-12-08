extends Node
## Prepara os emissores reais antes de liberar o gameplay.
signal prepared
## Etapa real concluída, para a tela de preparo: 1 = primeiro desenho do mundo; 2 = metade dos
## emissores preparada. Só informa; não muda o preparo.
signal stage_changed(stage: int)

const VanController = preload("res://scripts/van_controller.gd")
const Kit = preload("res://scripts/fx_kit.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")
const LoadingView = preload("res://scripts/ui/loading_view.gd")
const FIRST_DRAW_TIMEOUT_MS: int = 12000
const EMITTER_TIMEOUT_MS: int = 6000
## Vida das partículas durante o preparo: uns poucos quadros desenhados já compilam tudo, e esperar
## a vida real do emissor mais longo custava uns 3 s em cada carga e reinício. Não pode ser muito
## curta: um quadro longo conta até 0,13 s e o ciclo acabaria sem ter sido desenhado.
const WARMUP_LIFETIME: float = 0.5

@export var van_path: NodePath = NodePath("../VanPrototype")
@export var particle_paths: Array[NodePath] = []
## Malhas e textos com material próprio que só entrariam na tela durante a condução (ex.: o
## espelho da represa e as instalações). São desenhados uma vez, reduzidos, atrás do painel de preparo.
@export var preview_paths: Array[NodePath] = []
## Caminhos opcionais para compatibilidade com as cenas de missão e ensaio.
@export var repair_path: NodePath = NodePath("../RepairAntenna")
@export var monitor_path: NodePath = NodePath("../StuntRewards/StuntMonitor")
@export var input_owner_path: NodePath = NodePath("../SessionController")

## Sinaliza que o carregamento liberou o gameplay, mesmo em modo headless ou após fallback.
var is_prepared: bool = false
var warmup_succeeded: bool = false

var _started: bool = false
var _van: VanController
var _was_frozen: bool
var _manages_input: bool
var _input_was_enabled: bool
var _dust: Node
var _dust_processing: bool
var _repair: Node
var _repair_active: bool
var _monitor: Node
var _monitor_active: bool
var _overlay: CanvasLayer
var _tree_preview: Node3D
var _deadline_ms: int
var _emitters: Array[GPUParticles3D] = []
var _tree_meshes: Array[Mesh] = []
var _preview_sources: Array[GeometryInstance3D] = []
var _originals: Dictionary = {}
var _pending: Dictionary = {}


func _ready() -> void:
	if _started:
		return
	_started = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_van = get_node_or_null(van_path) as VanController
	if _van != null:
		_was_frozen = _van.freeze
		_van.freeze = true
		_manages_input = get_node_or_null(input_owner_path) == null
		if _manages_input:
			_input_was_enabled = _van.player_input_enabled
			_van.set_player_input_enabled(false)
	_prepare.call_deferred()


func _prepare() -> void:
	if is_prepared or is_processing() or not is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		_finish(false)
		return

	_collect_emitters()
	if _emitters.is_empty() and _tree_meshes.is_empty():
		_finish(false)
		return

	# O ensaio já suspende esses nós no _ready. Guarde o estado depois disso.
	_repair = get_node_or_null(repair_path)
	if _repair != null and (not _repair.has_method("set_active") or not "active" in _repair):
		push_warning("VisualWarmup: o nó opcional de reparo não oferece set_active/active.")
		_repair = null
	if _repair != null:
		_repair_active = _repair.active
		_repair.set_active(false)
	_monitor = get_node_or_null(monitor_path)
	if _monitor != null:
		_monitor_active = _monitor.is_physics_processing()
		_monitor.set_physics_process(false)

	_show_overlay()
	_deadline_ms = Time.get_ticks_msec() + FIRST_DRAW_TIMEOUT_MS
	set_process(true)
	RenderingServer.frame_post_draw.connect(_start_emitters, CONNECT_ONE_SHOT)


func _collect_emitters() -> void:
	if not particle_paths.is_empty():
		for path in particle_paths:
			_add_emitter(get_node_or_null(path))
	# Descoberta restrita aos componentes que já fornecem árvores destrutíveis.
	for nature in get_parent().find_children("*", "Node3D", true, false):
		if not nature.has_signal("tree_broken"):
			continue
		if particle_paths.is_empty():
			_add_emitter(nature.get_node_or_null("BreakFragments"))
			_add_emitter(nature.get_node_or_null("BreakFragments/Leaves"))
		if "tree_bindings" in nature:
			for binding in nature.tree_bindings:
				var visual := nature.get_node_or_null(binding.path) as MultiMeshInstance3D
				if visual != null and visual.multimesh != null:
					var mesh: Mesh = visual.multimesh.mesh
					if mesh != null and not _tree_meshes.has(mesh):
						_tree_meshes.append(mesh)
	for path in preview_paths:
		var source := get_node_or_null(path) as GeometryInstance3D
		if source is Label3D or (source is MeshInstance3D and (source as MeshInstance3D).mesh != null):
			_preview_sources.append(source)
	# Efeitos criados em execução (rodas, escapamento, água e árvores) se anunciam por grupo.
	for node: Node in get_tree().get_nodes_in_group(Kit.WARMUP_GROUP):
		if not get_parent().is_ancestor_of(node):
			continue
		if node is MeshInstance3D or node is CPUParticles3D:
			_preview_sources.append(node)
		else:
			_add_emitter(node)


func _add_emitter(node: Node) -> void:
	if node is GPUParticles3D and not _emitters.has(node):
		_emitters.append(node)


func _show_overlay() -> void:
	# Vindo do menu ou de um reinício, a tela de preparo já está na frente.
	if LoadingScreen.is_active():
		return
	_overlay = CanvasLayer.new()
	_overlay.layer = 100
	add_child(_overlay)
	var view := LoadingView.new()
	_overlay.add_child(view)
	stage_changed.connect(view.step)


func _start_emitters() -> void:
	stage_changed.emit(1)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		push_warning("VisualWarmup: nenhuma câmera ativa para preparar os emissores.")
		_finish(false)
		return
	_dust = _van.get_node_or_null("SurfaceParticles") if is_instance_valid(_van) else null
	if _dust != null:
		_dust_processing = _dust.is_processing()
		_dust.set_process(false)
	# Guarde todas as transformações locais antes de mover o emissor pai das folhas.
	for emitter in _emitters:
		if not is_instance_valid(emitter):
			continue
		var callback := _on_emitter_finished.bind(emitter)
		_originals[emitter] = {
			"transform": emitter.transform, "ratio": emitter.amount_ratio,
			"one_shot": emitter.one_shot, "emitting": emitter.emitting,
			"visible": emitter.visible, "callback": callback, "lifetime": emitter.lifetime,
		}
		_pending[emitter] = str(emitter.get_path())
		# A Godot encerra o ciclo depois de emitir finished. Só rearme após a notificação.
		emitter.finished.connect(callback, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	if _pending.is_empty() and _tree_meshes.is_empty() and _preview_sources.is_empty():
		_finish(false)
		return
	# Use relógio monotônico: o delta do primeiro desenho pode vir acumulado.
	_deadline_ms = Time.get_ticks_msec() + EMITTER_TIMEOUT_MS
	var origin := camera.global_position - camera.global_basis.z * 6.0
	for i in _emitters.size():
		var emitter := _emitters[i]
		if not is_instance_valid(emitter):
			continue
		# Dentro do frustum, atrás do painel opaco, com o material original.
		emitter.global_position = origin + camera.global_basis.x * ((i % 12) - 5.5) * 0.3
		emitter.visible = true
		emitter.amount_ratio = 1.0
		emitter.one_shot = true
		emitter.lifetime = minf(emitter.lifetime, WARMUP_LIFETIME)
		emitter.emitting = true
		emitter.restart(true)
	_draw_tree_meshes(camera)


func _draw_tree_meshes(camera: Camera3D) -> void:
	if _tree_meshes.is_empty() and _preview_sources.is_empty():
		return
	# A queda usa MeshInstance3D, que tem uma variante gráfica diferente do MultiMesh.
	_tree_preview = Node3D.new()
	add_child(_tree_preview)
	var origin := camera.global_position - camera.global_basis.z * 10.0
	for i in _tree_meshes.size():
		var preview := MeshInstance3D.new()
		preview.mesh = _tree_meshes[i]
		_tree_preview.add_child(preview)
		var offset: float = (i - (_tree_meshes.size() - 1) * 0.5) * 1.5
		preview.global_position = origin + camera.global_basis.x * offset - preview.mesh.get_aabb().get_center()
	for source in _preview_sources:
		if source is CPUParticles3D:
			_draw_cpu_particles(source as CPUParticles3D, origin)
			continue
		var preview: GeometryInstance3D
		if source is Label3D:
			preview = source.duplicate() as Label3D
		else:
			var copy := MeshInstance3D.new()
			copy.mesh = (source as MeshInstance3D).mesh
			preview = copy
		preview.material_override = source.material_override
		preview.cast_shadow = source.cast_shadow
		preview.visibility_range_begin = 0.0
		preview.visibility_range_end = 0.0
		_tree_preview.add_child(preview)
		# Cabe inteiro diante da câmera, qualquer que seja o tamanho original.
		var box: AABB = source.get_aabb()
		var shrink: float = 1.0 / maxf(box.get_longest_axis_size(), 1.0)
		# O texto só desenha de frente; as malhas mantêm a orientação de sempre.
		var turn: Basis = camera.global_basis if source is Label3D else Basis.IDENTITY
		preview.global_transform = Transform3D(turn.scaled(Vector3.ONE * shrink), origin - turn * box.get_center() * shrink)
	RenderingServer.frame_post_draw.connect(_on_tree_meshes_drawn, CONNECT_ONE_SHOT)


## Partículas de CPU têm variante gráfica própria. Desenha uma cópia já cheia: o emissor original
## não é tocado e continua desligado.
func _draw_cpu_particles(source: CPUParticles3D, origin: Vector3) -> void:
	var copy := source.duplicate() as CPUParticles3D
	copy.visibility_range_end = 0.0
	copy.preprocess = copy.lifetime
	_tree_preview.add_child(copy)
	copy.global_position = origin
	copy.emitting = true


func _on_tree_meshes_drawn() -> void:
	_remove_tree_preview()
	# Desenhar as prévias compila programas gráficos: o prazo dos emissores conta a partir daqui.
	_deadline_ms = Time.get_ticks_msec() + EMITTER_TIMEOUT_MS
	_pass_done()


func _remove_tree_preview() -> void:
	if RenderingServer.frame_post_draw.is_connected(_on_tree_meshes_drawn):
		RenderingServer.frame_post_draw.disconnect(_on_tree_meshes_drawn)
	if is_instance_valid(_tree_preview):
		_tree_preview.hide()
		_tree_preview.queue_free()
		_tree_preview = null


func _on_emitter_finished(emitter: GPUParticles3D) -> void:
	if is_prepared or not is_inside_tree():
		return
	_pending.erase(emitter)
	if _pending.size() * 2 <= _originals.size():
		stage_changed.emit(2)
	_pass_done()


func _pass_done() -> void:
	if _pending.is_empty() and _tree_preview == null:
		_finish(true)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() < _deadline_ms:
		return
	if _tree_preview != null and _pending.is_empty():
		push_warning("VisualWarmup: tempo limite ao aguardar o desenho das malhas de queda.")
	elif _pending.is_empty():
		push_warning("VisualWarmup: tempo limite ao aguardar o primeiro quadro.")
	else:
		push_warning("VisualWarmup: emissores não concluídos no tempo limite: " + ", ".join(_pending.values()))
	_finish(false)


func _finish(succeeded: bool) -> void:
	if is_prepared:
		return
	is_prepared = true
	warmup_succeeded = succeeded
	_restore()
	prepared.emit()


func _restore() -> void:
	set_process(false)
	if RenderingServer.frame_post_draw.is_connected(_start_emitters):
		RenderingServer.frame_post_draw.disconnect(_start_emitters)
	_remove_tree_preview()
	_tree_meshes.clear()
	_preview_sources.clear()
	for emitter in _originals:
		if not is_instance_valid(emitter):
			continue
		var state: Dictionary = _originals[emitter]
		if emitter.finished.is_connected(state.callback):
			emitter.finished.disconnect(state.callback)
		# Descarta o que sobrou da emissão do preparo antes de liberar a tela.
		emitter.restart(true)
		emitter.lifetime = state.lifetime
		emitter.transform = state.transform
		emitter.amount_ratio = state.ratio
		emitter.one_shot = state.one_shot
		emitter.emitting = state.emitting
		emitter.visible = state.visible
	_originals.clear()
	_pending.clear()
	_emitters.clear()
	if is_instance_valid(_dust):
		_dust.set_process(_dust_processing)
	if is_instance_valid(_repair):
		_repair.set_active(_repair_active)
	if is_instance_valid(_monitor):
		_monitor.set_physics_process(_monitor_active)
	if is_instance_valid(_overlay):
		_overlay.hide()
		_overlay.queue_free()
		_overlay = null
	if is_instance_valid(_van):
		_van.freeze = _was_frozen
		if _manages_input:
			_van.set_player_input_enabled(_input_was_enabled)


func _exit_tree() -> void:
	if not is_prepared:
		_restore()
