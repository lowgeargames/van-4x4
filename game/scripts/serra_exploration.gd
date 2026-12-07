extends Node3D
## Exploração livre da Serra. O ponto de recuperação inicial é capturado pela van no próprio _ready.

const Complex = preload("res://scripts/serra_complex.gd")
const Limits = preload("res://scripts/serra_limits.gd")
const PauseMenu = preload("res://scripts/pause_menu.gd")
const Surfaces = preload("res://scripts/serra_surfaces.gd")
const VanController = preload("res://scripts/van_controller.gd")
const Ambience = preload("res://audio/serra_ambience.gd")

## Diagnóstico de autoria: mostra os nomes dos locais reservados.
@export var show_site_boards: bool = false
## Vazio = exploração livre. Com um SessionController (plantão), é ele quem comanda entrada, estado
## e motor, e a pausa passa a segui-lo.
@export var session_controller_path: NodePath

var _surfaces: Surfaces

@onready var _van: VanController = $VanPrototype


func _enter_tree() -> void:
	# O mundo é estático: interpolar a física dos seus MultiMeshes só gerava um aviso ao recarregar.
	$World.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pad: Marker3D = $World/Sites/Oficina
	var route: Curve3D = $World/Routes/Circuito.curve
	var direction: Vector3 = route.sample_baked(8.0) - route.get_point_position(0)
	var van: RigidBody3D = $VanPrototype
	# Já na altura de repouso da suspensão: nasce parada, sem o baque de um tombo.
	van.position = pad.position + Vector3.UP * 0.55
	van.rotation.y = atan2(-direction.x, -direction.z)
	# O espelho da represa só apareceria no meio do passeio, travando para compilar.
	$VisualWarmup.preview_paths = [NodePath("../World/Reservoir/Surface")] as Array[NodePath]
	# As placas "GABARITO" são marcações de autoria: ficam no mundo, fora do jogo. Além disso, o
	# primeiro texto desenhado travava o quadro.
	for board: Node3D in $World/Sites.find_children("Gabarito", "Label3D", true, false):
		board.visible = show_site_boards


func _ready() -> void:
	preload("res://scripts/audio_settings.gd").load_and_apply()
	# As instalações já existem; o preparo, adiado, ainda não leu a lista.
	for node: GeometryInstance3D in $ArtLayer.warmup_nodes:
		$VisualWarmup.preview_paths.append($VisualWarmup.get_path_to(node))
	_add_limits()
	_add_complex()
	_add_pause_menu()
	_add_ambience()
	# Pasto e rocha mudam a resistência e a aderência fora da estrada.
	_surfaces = Surfaces.new($World)
	$VanPrototype.surface_source = _surfaces
	if not session_controller_path.is_empty():
		return
	var engine: Node = $VanPrototype/VanAudio
	engine.set_vehicle($VanPrototype)
	if not $VisualWarmup.is_prepared:
		await $VisualWarmup.prepared
	engine.engine_enabled = true


# A lama (banco do vau e margem da represa) vem do piso, sem uma área de colisão por trecho. Na água
# vale a água: a zona do lago decide, e a lama só volta quando a van sai dela.
func _physics_process(_delta: float) -> void:
	if _surfaces == null:
		return
	var muddy: bool = not _van.in_water and _surfaces.mud_at(_van.global_position)
	if muddy != _van.in_mud:
		_van.in_mud = muddy


# Campo, pássaros, vento, margem da represa e a voz das instalações.
func _add_ambience() -> void:
	var ambience := Ambience.new()
	ambience.name = "SomDaSerra"
	ambience.setup($World, $VanPrototype, $VisualWarmup)
	add_child(ambience)


func _add_limits() -> void:
	var limits := Limits.new()
	limits.name = "MapLimits"
	limits.setup($World, get_node_or_null("ArtLayer"), $VanPrototype)
	add_child(limits)


# Cerca do limite sul, muretas e placas do complexo de drift (WP-11B).
func _add_complex() -> void:
	var complex := Complex.new()
	complex.name = "ComplexoDrift"
	complex.setup($World)
	add_child(complex)
	for board: Label3D in complex.signs:
		$VisualWarmup.preview_paths.append($VisualWarmup.get_path_to(board))


# A mesma pausa da sessão de serviços: Continuar, Reiniciar, Controles, Áudio e Menu principal.
func _add_pause_menu() -> void:
	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	pause.session_controller_path = NodePath("") if session_controller_path.is_empty() else NodePath("../" + String(session_controller_path))
	add_child(pause)
