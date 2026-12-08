extends Node3D
## Exploração livre da Serra. O ponto de recuperação inicial é capturado pela van no próprio _ready.

const Complex = preload("res://scripts/serra_complex.gd")
const Limits = preload("res://scripts/serra_limits.gd")
const PauseMenu = preload("res://scripts/pause_menu.gd")
const Surfaces = preload("res://scripts/serra_surfaces.gd")
const VanController = preload("res://scripts/van_controller.gd")
const Ambience = preload("res://audio/serra_ambience.gd")
const SwampScenery = preload("res://scripts/serra_swamp_scenery.gd")
const RepeaterSite = preload("res://scripts/serra_repeater_site.gd")
const YardSite = preload("res://scripts/serra_yard_site.gd")
const IntakeSite = preload("res://scripts/serra_intake_site.gd")
const TrailerRig = preload("res://scripts/tow/trailer_rig.gd")
const DisplaySettings = preload("res://scripts/display_settings.gd")
# Sem sombra, o Compatibility soma o Sol de outro jeito e a cena escurece; estes ganhos devolvem o tom
# do nível com sombra (calibrados nos enquadramentos de comparação do WP-13.3).
const UNSHADOWED_SUN := 3.8
const UNSHADOWED_FOG := 1.3

## Diagnóstico de autoria: mostra os nomes dos locais reservados.
@export var show_site_boards: bool = false
## Vazio = exploração livre. Com um SessionController (plantão), é ele quem comanda entrada, estado
## e motor, e a pausa passa a segui-lo.
@export var session_controller_path: NodePath

var _surfaces: Surfaces
var _swamp: SwampScenery
# Árvores que fazem sombra na cena aprovada; os presets leves só desligam a sombra delas.
var _tree_visuals: Array[GeometryInstance3D] = []
var _sun_energy: float

@onready var _van: VanController = $VanPrototype


func _enter_tree() -> void:
	# Pântano (WP-12A): terreno e horizonte entram antes do ArtLayer.
	_swamp = SwampScenery.new()
	_swamp.name = "Pantano"
	add_child(_swamp)
	_swamp.attach_terrain($World)
	# Platô da central do repetidor (WP-12B), também antes de quem lê o terreno.
	RepeaterSite.flatten($World)
	# Platô do complexo industrial (WP-12C).
	YardSite.flatten($World)
	# Pátio da captação (WP-12D).
	IntakeSite.flatten($World)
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
	_add_swamp()
	_add_complex()
	_add_pause_menu()
	_add_ambience()
	# Pasto e rocha mudam a resistência e a aderência fora da estrada.
	_surfaces = Surfaces.new($World)
	_surfaces.swamp = _swamp
	$VanPrototype.surface_source = _surfaces
	# O gerador atolado vale para os dois modos; no plantão, o cabo é o da missão.
	_add_trailer(session_controller_path.is_empty())
	# Antes do preparo gráfico (adiado), que assim compila o que o preset realmente desenha.
	_add_graphics()
	if not session_controller_path.is_empty():
		return
	var engine: Node = $VanPrototype/VanAudio
	engine.set_vehicle($VanPrototype)
	if not $VisualWarmup.is_prepared:
		await $VisualWarmup.prepared
	engine.engine_enabled = true


# Qualidade gráfica: a parte que depende da cena. O resto (escala, LOD, atlas) é do DisplaySettings.
func _add_graphics() -> void:
	_sun_energy = $Sun.light_energy
	for node: Node in find_children("*", "MultiMeshInstance3D", true, false):
		var visual := node as MultiMeshInstance3D
		var label := String(visual.name)
		if (label.begins_with("Pine") or label.begins_with("CommonTree")) and visual.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			_tree_visuals.append(visual)
	add_to_group(DisplaySettings.GRAPHICS_GROUP)
	apply_graphics(DisplaySettings.current if not DisplaySettings.current.is_empty() else DisplaySettings.defaults())


## Chamado também pela página Exibição, com a partida pausada.
func apply_graphics(settings: Dictionary) -> void:
	var sun: DirectionalLight3D = $Sun
	var shadows: Dictionary = DisplaySettings.SHADOWS.get(settings.shadows, {})
	sun.shadow_enabled = not shadows.is_empty()
	sun.light_energy = _sun_energy * (1.0 if sun.shadow_enabled else UNSHADOWED_SUN)
	# O ambiente é a cópia feita pelo pântano: não fica gravado no recurso da cena.
	$Environment.environment.fog_light_energy = 1.0 if sun.shadow_enabled else UNSHADOWED_FOG
	if sun.shadow_enabled:
		sun.directional_shadow_mode = shadows.mode
		sun.directional_shadow_max_distance = shadows.distance
	var casting := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if settings.tree_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for visual: GeometryInstance3D in _tree_visuals:
		visual.cast_shadow = casting
	$ArtLayer.set_simple_terrain(settings.terrain == "simple")


# A lama (banco do vau e margem da represa) vem do piso, sem uma área de colisão por trecho. Na água
# vale a água: a zona do lago decide, e a lama só volta quando a van sai dela.
func _physics_process(_delta: float) -> void:
	if _surfaces == null:
		return
	_swamp.update_water(_van)
	_swamp.update_air(_van.global_position)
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
	limits.swamp = _swamp
	add_child(limits)


# Água, árvores mortas e placas do pântano (o terreno já entrou no _enter_tree).
func _add_swamp() -> void:
	_swamp.dress($ArtLayer, $TreeCollisions, $Environment, $MapLimits.ground_height)
	for node: GeometryInstance3D in _swamp.warmup_nodes:
		$VisualWarmup.preview_paths.append($VisualWarmup.get_path_to(node))


# A carretinha do gerador, atolada no pântano (com o próprio cabo só na exploração livre).
func _add_trailer(standalone: bool) -> void:
	var rig := TrailerRig.new()
	rig.name = "Carretinha"
	rig.setup($VanPrototype, _surfaces, $MapLimits, $VisualWarmup, standalone)
	add_child(rig)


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
