extends Node
## Prepara os emissores reais antes de liberar o gameplay.
signal prepared

const VanController = preload("res://scripts/van_controller.gd")
const FIRST_DRAW_TIMEOUT_MS: int = 12000
const EMITTER_TIMEOUT_MS: int = 6000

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
var _variant_queue: Array = []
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
	elif _van != null:
		_add_emitter(_van.get_node_or_null("SurfaceParticles/RearLeft"))
		_add_emitter(_van.get_node_or_null("SurfaceParticles/RearRight"))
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


func _add_emitter(node: Node) -> void:
	if node is GPUParticles3D and not _emitters.has(node):
		_emitters.append(node)


func _show_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 100
	add_child(_overlay)
	var background := ColorRect.new()
	background.color = Color(0.04, 0.055, 0.065, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(background)
	var label := Label.new()
	label.text = "PREPARANDO TERRENO..."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.25))
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(label)


func _start_emitters() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		push_warning("VisualWarmup: nenhuma câmera ativa para preparar os emissores.")
		_finish(false)
		return
	_dust = _van.get_node_or_null("SurfaceParticles") if is_instance_valid(_van) else null
	if _dust != null:
		_dust_processing = _dust.is_processing()
		_dust.set_process(false)
		if _dust.has_method("apply_surface_for_warmup"):
			_dust.apply_surface_for_warmup(0, false)
	# Guarde todas as transformações locais antes de mover o emissor pai das folhas.
	for emitter in _emitters:
		if not is_instance_valid(emitter):
			continue
		var callback := _on_emitter_finished.bind(emitter)
		_originals[emitter] = {
			"transform": emitter.transform, "ratio": emitter.amount_ratio,
			"one_shot": emitter.one_shot, "emitting": emitter.emitting,
			"callback": callback,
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
		emitter.global_position = origin + camera.global_basis.x * (i * 0.3)
		emitter.amount_ratio = 1.0
		emitter.one_shot = true
		emitter.emitting = true
		emitter.restart(true)
	# Lama e água usam outro material e malha do mesmo emissor: preparam-se em passes seguintes.
	if _dust != null and _dust.has_method("apply_surface_for_warmup"):
		_variant_queue = [[1, false], [2, false], [2, true]]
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
	_pass_done()


func _pass_done() -> void:
	if not _pending.is_empty() or _tree_preview != null:
		return
	if not _start_next_surface_variant():
		_finish(true)


func _start_next_surface_variant() -> bool:
	if _variant_queue.is_empty() or not is_instance_valid(_dust):
		return false
	var variant: Array = _variant_queue.pop_front()
	_dust.apply_surface_for_warmup(variant[0], variant[1])
	_deadline_ms = Time.get_ticks_msec() + EMITTER_TIMEOUT_MS
	for node_name in ["RearLeft", "RearRight"]:
		var emitter := _dust.get_node_or_null(node_name) as GPUParticles3D
		if emitter == null or not _originals.has(emitter):
			continue
		emitter.finished.connect(_originals[emitter].callback, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		_pending[emitter] = str(emitter.get_path())
		emitter.emitting = true
		emitter.restart(true)
	if _pending.is_empty():
		return _start_next_surface_variant()
	return true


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
	_variant_queue.clear()
	for emitter in _originals:
		if not is_instance_valid(emitter):
			continue
		var state: Dictionary = _originals[emitter]
		if emitter.finished.is_connected(state.callback):
			emitter.finished.disconnect(state.callback)
		# No fallback, descarta a emissão ainda ativa antes de liberar a tela.
		if _pending.has(emitter):
			emitter.restart(true)
		emitter.transform = state.transform
		emitter.amount_ratio = state.ratio
		emitter.one_shot = state.one_shot
		emitter.emitting = state.emitting
	_originals.clear()
	_pending.clear()
	_emitters.clear()
	if is_instance_valid(_dust):
		if _dust.has_method("release_warmup_surface"):
			_dust.release_warmup_surface()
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
